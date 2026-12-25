#!/usr/bin/env python3
"""Convert a gameplay burst folder into a timing-accurate animated WebP, or with --mp4 an H.264 MP4.

The burst writer stores ``burst.json`` beside its PNGs.  This tool deliberately reads the
recorded elapsed times instead of imposing a nominal frame rate: a dropped frame or a busy
desktop remains visible at the right speed in the resulting clip.

A clip is written as `<burst>.clip.webp`, the name the evidence rules read as a clip
(tools/check_evidence_folders.py); --crop cuts it to what is to be seen. --mp4 writes an MP4
beside the burst instead, to be watched and not kept as evidence.
"""

from __future__ import annotations

import argparse
import itertools
import json
import math
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path
from typing import Any

from PIL import Image

import check_evidence_folders
import evidence_picture

MAX_FRAMES = 36
SCHEMA_VERSION = 1
DEFAULT_TIMEOUT = 120


class ClipError(RuntimeError):
    """An actionable input or conversion failure."""


def error(message: str) -> ClipError:
    return ClipError(message)


def read_metadata(folder: Path, *, allow_partial: bool) -> tuple[list[tuple[Path, float]], float, float]:
    metadata_path = folder / "burst.json"
    if not metadata_path.is_file():
        raise error(f"burst metadata is missing: {metadata_path}")
    try:
        payload: Any = json.loads(metadata_path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as exc:
        raise error(f"cannot read valid JSON from {metadata_path}: {exc}") from exc
    if not isinstance(payload, dict) or payload.get("schema_version") != SCHEMA_VERSION:
        raise error(f"{metadata_path} must have schema_version {SCHEMA_VERSION}")
    status = payload.get("status")
    if status == "active":
        raise error(f"burst is still active: {folder}")
    if status not in ("complete", "completed", "cancelled", "partial"):
        raise error(f"burst status must be complete, completed, cancelled, or partial, got {status!r}")
    if status in ("cancelled", "partial") and not allow_partial:
        raise error("cancelled bursts require an explicit burst directory")
    frames = payload.get("frames")
    if not isinstance(frames, list) or not frames:
        raise error(f"{metadata_path} has no frames")
    if len(frames) > MAX_FRAMES:
        raise error(f"{metadata_path} lists {len(frames)} frames; maximum is {MAX_FRAMES}")
    try:
        duration = float(payload["duration_seconds"])
        target_fps = float(payload["target_fps"])
    except (KeyError, TypeError, ValueError) as exc:
        raise error(f"{metadata_path} needs numeric duration_seconds and target_fps") from exc
    if not math.isfinite(duration) or not math.isfinite(target_fps) or duration <= 0 or target_fps <= 0:
        raise error(f"duration_seconds and target_fps must be positive in {metadata_path}")

    result: list[tuple[Path, float]] = []
    previous = -1.0
    for index, frame in enumerate(frames, start=1):
        if not isinstance(frame, dict) or not isinstance(frame.get("file"), str):
            raise error(f"frame {index} has no filename in {metadata_path}")
        try:
            elapsed = float(frame["elapsed_seconds"])
        except (KeyError, TypeError, ValueError) as exc:
            raise error(f"frame {index} has invalid elapsed_seconds in {metadata_path}") from exc
        if not math.isfinite(elapsed) or elapsed < 0 or elapsed <= previous:
            raise error(f"frame timestamps must be strictly increasing in {metadata_path} (frame {index})")
        relative = Path(frame["file"])
        if relative.is_absolute() or ".." in relative.parts:
            raise error(f"frame {index} filename must stay inside the burst folder: {relative}")
        path = folder / relative
        if not path.is_file():
            raise error(f"frame {index} is missing: {path}")
        result.append((path, elapsed))
        previous = elapsed
    if duration <= previous:
        raise error(f"duration_seconds ({duration}) must be after the last frame ({previous})")
    return result, duration, target_fps


def concat_escape(path: Path) -> str:
    # Paths here are generated temporary basenames; staging avoids platform-specific quoting of
    # arbitrary source paths in ffconcat's single-quoted syntax.
    return str(path).replace("\\", "\\\\").replace("'", "\\'")


def make_manifest(frames: list[tuple[Path, float]], duration: float, destination: Path) -> None:
    lines = ["ffconcat version 1.0"]
    for index, (path, elapsed) in enumerate(frames):
        next_time = frames[index + 1][1] if index + 1 < len(frames) else duration
        lines.append(f"file '{concat_escape(path)}'")
        lines.append(f"duration {next_time - elapsed:.9f}")
    # concat needs the final file repeated for the final duration directive to apply.
    lines.append(f"file '{concat_escape(frames[-1][0])}'")
    destination.write_text("\n".join(lines) + "\n", encoding="utf-8")


def output_for(folder: Path, *, mp4: bool) -> Path:
    """Where the clip of the burst in `folder` is written by default: beside the folder."""
    return folder.parent / (folder.name + (".mp4" if mp4 else check_evidence_folders.CLIP_SUFFIX))


def find_pending(root: Path, *, mp4: bool = False) -> list[Path]:
    """Return unconverted completed or captured partial bursts in stable path order.

    A burst that has an MP4 is converted already, so asking for WebP does not convert it again.
    """
    pending: list[Path] = []
    for metadata in sorted(root.rglob("burst.json"), key=lambda path: str(path)):
        folder = metadata.parent
        try:
            payload: Any = json.loads(metadata.read_text(encoding="utf-8"))
        except (OSError, json.JSONDecodeError) as exc:
            print(f"clip: ignoring malformed burst metadata {metadata}: {exc}", file=sys.stderr)
            continue
        if not isinstance(payload, dict) or payload.get("schema_version") != SCHEMA_VERSION:
            print(f"clip: ignoring unsupported burst metadata {metadata}", file=sys.stderr)
            continue
        status = payload.get("status")
        if status == "active":
            continue
        if status not in ("complete", "completed", "cancelled", "partial"):
            print(f"clip: ignoring burst with unsupported status {status!r}: {metadata}", file=sys.stderr)
            continue
        frames = payload.get("frames")
        if not isinstance(frames, list) or not frames:
            print(f"clip: ignoring burst with no frames: {metadata}", file=sys.stderr)
            continue
        if output_for(folder, mp4=True).exists() or (not mp4 and output_for(folder, mp4=False).exists()):
            continue
        pending.append(folder)
    return pending


def telemetry_directory() -> Path:
    script = Path(__file__).with_name("telemetry.sh")
    try:
        result = subprocess.run([str(script), "-d"], check=True, capture_output=True, text=True, timeout=10)
    except (OSError, subprocess.SubprocessError) as exc:
        raise error(f"could not locate telemetry directory via {script}: {exc}") from exc
    path = Path(result.stdout.strip())
    if not path.is_dir():
        raise error(f"telemetry directory does not exist: {path}")
    return path


def encode_webp(
    frames: list[tuple[Path, float]], duration: float, destination: Path, crop: evidence_picture.Box | None
) -> None:
    """An animated WebP of `frames`, each shown until the next one's recorded time, the last to `duration`."""
    edges = [round(elapsed * 1000) for _, elapsed in frames] + [round(duration * 1000)]
    images = []
    for path, _ in frames:
        with Image.open(path) as opened:
            images.append(evidence_picture.cropped(opened, crop).convert("RGB"))
    lengths = [max(1, after - before) for before, after in itertools.pairwise(edges)]
    evidence_picture.save_clip(images, lengths, destination)


def encode_mp4(frames: list[tuple[Path, float]], duration: float, destination: Path, timeout: int) -> None:
    """An H.264 MP4 of `frames` through ffmpeg, with the same timing, built beside `destination`."""
    temporary = destination.parent
    manifest = temporary / "frames.ffconcat"
    # ffconcat's parser has platform-specific handling for apostrophes in quoted paths.
    # Stage symlinks with generated, plain names instead; this reads the source pixels while
    # keeping the source burst entirely untouched and makes every valid filesystem path safe.
    staged: list[tuple[Path, float]] = []
    for index, (source, elapsed) in enumerate(frames):
        link = temporary / f"frame-{index:04d}.png"
        link.symlink_to(source)
        staged.append((Path(link.name), elapsed))
    make_manifest(staged, duration, manifest)
    command = [
        "ffmpeg",
        "-hide_banner",
        "-loglevel",
        "error",
        "-nostdin",
        "-f",
        "concat",
        "-safe",
        "0",
        "-i",
        str(manifest),
        "-vsync",
        "vfr",
        "-vf",
        "pad=ceil(iw/2)*2:ceil(ih/2)*2",
        "-an",
        "-c:v",
        "libx264",
        "-pix_fmt",
        "yuv420p",
        "-movflags",
        "+faststart",
        "-y",
        str(destination),
    ]
    subprocess.run(command, check=True, timeout=timeout, cwd=temporary)


def convert(
    folder: Path,
    output: Path | None = None,
    *,
    explicit: bool = False,
    mp4: bool = False,
    crop: evidence_picture.Box | None = None,
    timeout: int = DEFAULT_TIMEOUT,
) -> Path:
    folder = folder.expanduser().resolve()
    if not folder.is_dir():
        raise error(f"burst directory does not exist: {folder}")
    frames, duration, target_fps = read_metadata(folder, allow_partial=explicit)
    del target_fps  # retained in the schema for capture context; timestamps govern playback.
    output = (output.expanduser() if output else output_for(folder, mp4=mp4)).resolve()
    suffix = ".mp4" if mp4 else check_evidence_folders.CLIP_SUFFIX
    if not output.name.lower().endswith(suffix):
        raise error(f"the output must end {suffix}: {output}")
    if output.exists():
        raise error(f"refusing to overwrite existing output: {output}")
    output.parent.mkdir(parents=True, exist_ok=True)
    if mp4 and shutil.which("ffmpeg") is None:
        raise error("ffmpeg is not on PATH")
    # Keep the temporary output beside the destination so the final hard-link is same-filesystem
    # and can publish with exclusive creation (no overwrite race).
    with tempfile.TemporaryDirectory(prefix=".nappy-clip-", dir=output.parent) as temporary:
        temporary_output = Path(temporary) / ("clip.mp4" if mp4 else "clip.webp")
        try:
            if mp4:
                encode_mp4(frames, duration, temporary_output, timeout)
            else:
                encode_webp(frames, duration, temporary_output, crop)
        except subprocess.TimeoutExpired as exc:
            raise error(f"ffmpeg timed out after {timeout}s") from exc
        except (OSError, ValueError, subprocess.CalledProcessError) as exc:
            raise error(f"could not encode {folder}: {exc}") from exc
        if not temporary_output.is_file() or temporary_output.stat().st_size == 0:
            raise error("the encoder reported success but produced no output")
        try:
            os.link(temporary_output, output)
        except FileExistsError as exc:
            raise error(f"refusing to overwrite output created during conversion: {output}") from exc
        finally:
            temporary_output.unlink(missing_ok=True)
    return output


# No edit hook sees a video being written, so the tool that writes one names its rules.
CLIP_RULES = (
    "A recording, clip or trailer stays out of the repository unless a pull request needs a short clip to show"
    " motion, and a clip kept as evidence is WebP of at most 1 MB: .claude/skills/session-captures/SKILL.md"
)


def report(output: Path) -> None:
    print(output)
    note = None if output.suffix == ".mp4" else evidence_picture.over_cap_note(output)
    if note:
        print(f"clip: {note}", file=sys.stderr)


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, allow_abbrev=False)
    parser.add_argument("burst_directory", nargs="?", type=Path)
    parser.add_argument("output", nargs="?", type=Path, help="optional output path (.clip.webp, or .mp4 with --mp4)")
    parser.add_argument("--mp4", action="store_true", help="write an MP4 to watch, in place of the WebP")
    parser.add_argument(
        "--crop",
        type=evidence_picture.parse_crop,
        metavar="X,Y,W,H",
        help="keep this part of every frame, in source pixels (not with --mp4)",
    )
    args = parser.parse_args(argv)
    if args.mp4 and args.crop:
        parser.error("--crop is for the WebP clip, not --mp4")
    try:
        if args.burst_directory is None:
            root = telemetry_directory()
            pending = find_pending(root, mp4=args.mp4)
            if not pending:
                print(f"clip: no pending bursts under {root}")
                return 0
            failures = 0
            for folder in pending:
                try:
                    report(convert(folder, explicit=True, mp4=args.mp4, crop=args.crop))
                except (ClipError, OSError) as exc:
                    failures += 1
                    print(f"clip: {folder}: {exc}", file=sys.stderr)
            if not failures:
                print(CLIP_RULES, file=sys.stderr)
            return 1 if failures else 0
        output = convert(args.burst_directory, args.output, explicit=True, mp4=args.mp4, crop=args.crop)
    except (ClipError, OSError) as exc:
        print(f"clip: {exc}", file=sys.stderr)
        return 1
    report(output)
    print(CLIP_RULES, file=sys.stderr)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
