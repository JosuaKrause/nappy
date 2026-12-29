#!/usr/bin/env python3
"""Writes a picture kept as evidence in the format the evidence rules ask for.

A still is WebP of quality 90; `--png` keeps a PNG where something reads the pixels exactly. `--crop`
cuts to what is to be seen. A moving source is written as a clip, a destination ending `.clip.webp`,
with all its frames and their times, or is refused. What is written holds the pixels, the times and a
color profile only where the colors need it: camera data, a place, XMP and comments are left out and
named, and a picture its camera data says is turned is turned first. The caps by kind are
`tools/check_evidence_folders.py`'s, and a picture over its cap is written with a warning, since the
folder's check is what fails it.

tools/shot.sh writes its stills through this, tools/clip.py its clips and tools/art-rulers.py its
ruled sheets.

  tools/evidence_picture.py --crop 320,180,640,360 frame.png docs/evidence/<folder>/door.webp
"""

from __future__ import annotations

import argparse
import itertools
import sys
from pathlib import Path

import check_evidence_folders
import lib_picture_metadata
from PIL import Image, ImageOps

QUALITY = 90
RULES = "The rules for a picture kept as evidence: .claude/skills/session-captures/SKILL.md"

Box = tuple[int, int, int, int]


def parse_crop(text: str) -> Box:
    """`X,Y,W,H` in pixels of the source as (x, y, width, height); the width and height are positive."""
    try:
        x, y, width, height = (int(part) for part in text.split(","))
    except ValueError as error:
        raise argparse.ArgumentTypeError(f"not X,Y,W,H in whole pixels: {text!r}") from error
    if x < 0 or y < 0 or width < 1 or height < 1:
        raise argparse.ArgumentTypeError(f"X and Y are 0 or more, W and H 1 or more: {text!r}")
    return (x, y, width, height)


def cropped(image: Image.Image, crop: Box | None) -> Image.Image:
    """The part of `image` that `crop` names, or all of it; a box that leaves the picture is a ValueError."""
    if crop is None:
        return image
    x, y, width, height = crop
    if x + width > image.width or y + height > image.height:
        raise ValueError(f"the crop {x},{y},{width},{height} leaves the {image.width}x{image.height} picture")
    return image.crop((x, y, x + width, y + height))


def needed_profile(image: Image.Image) -> bytes | None:
    """The color profile `image` carries when its colors need it, else None.

    A needed profile of a picture that is not RGB is a ValueError: WebP holds RGB, which it does not fit.
    """
    icc = image.info.get("icc_profile")
    if not icc or not lib_picture_metadata.profile_is_needed(icc):
        return None
    if image.mode not in ("RGB", "RGBA", "P"):
        raise ValueError(f"its colors need a profile for {image.mode} pixels: convert it to sRGB first")
    return bytes(icc)


def bare(image: Image.Image) -> Image.Image:
    """A copy of `image` that holds its pixels and nothing a writer would copy along with them."""
    copy = image.copy()
    copy.info = {"transparency": image.info["transparency"]} if "transparency" in image.info else {}
    return copy


def save_still(image: Image.Image, destination: Path) -> None:
    """Writes `image` as the format `destination`'s name says: WebP (lossy, QUALITY) or PNG (exact)."""
    suffix = destination.suffix.lower()
    icc = needed_profile(image)
    profile = {"icc_profile": icc} if icc else {}
    if suffix == ".webp":
        bare(image).save(destination, "WEBP", quality=QUALITY, method=6, **profile)
    elif suffix == ".png":
        bare(image).save(destination, "PNG", optimize=True, **profile)
    else:
        raise ValueError(f"a still is written as .webp or .png, not {destination.name}")


def clip_times(path: Path) -> list[int]:
    """The milliseconds each frame of the animated picture at `path` is shown."""
    times = []
    with Image.open(path) as opened:
        for index in range(getattr(opened, "n_frames", 1)):
            opened.seek(index)
            opened.load()
            times.append(int(opened.info.get("duration") or 0))
    return times


def save_clip(frames: list[Image.Image], durations_ms: list[int], destination: Path, icc: bytes | None = None) -> None:
    """Writes `frames`, each shown for its milliseconds, as an animated WebP that loops.

    Every frame keeps its time: frames that are the same picture in a row are one frame shown as long as
    them all, and where the lossy writer would fold two that differ into one, the clip is written lossless.
    Frames that are all one picture, or that no setting keeps apart, are a ValueError and leave no file.
    """
    pictures: list[Image.Image] = []
    times: list[int] = []
    for frame, duration in zip(frames, durations_ms, strict=True):
        if pictures and frame.mode == pictures[-1].mode and frame.tobytes() == pictures[-1].tobytes():
            times[-1] += duration
        else:
            pictures.append(bare(frame))
            times.append(duration)
    if len(pictures) < 2:
        raise ValueError("nothing moves, every frame is the same picture: write it as a still")
    profile = {"icc_profile": icc} if icc else {}
    for lossless in (False, True):
        pictures[0].save(
            destination,
            "WEBP",
            save_all=True,
            append_images=pictures[1:],
            duration=times,
            loop=0,
            quality=QUALITY,
            method=4,
            minimize_size=True,
            lossless=lossless,
            **profile,
        )
        if clip_times(destination) == times:
            return
    destination.unlink()
    raise ValueError("its frames and their times are not kept by the WebP writer")


def moving_frames(source: Image.Image, crop: Box | None) -> tuple[list[Image.Image], list[int]]:
    """Every frame of the moving picture `source`, cropped, and the milliseconds each is shown.

    A frame with no time of its own, or one under a millisecond, is a ValueError: its time cannot be kept.
    """
    frames: list[Image.Image] = []
    ends = [0]
    elapsed = 0.0
    count = getattr(source, "n_frames", 1)
    for index in range(count):
        source.seek(index)
        source.load()
        duration = float(source.info.get("duration") or 0)
        elapsed += duration
        if round(elapsed) <= ends[-1]:
            raise ValueError(f"frame {index + 1} of {count} has no time of its own, so its times cannot be kept")
        ends.append(round(elapsed))
        frames.append(cropped(ImageOps.exif_transpose(source), crop).convert("RGBA"))
    return frames, [after - before for before, after in itertools.pairwise(ends)]


def is_moving(source: Image.Image) -> bool:
    """Whether `source` holds more than one moment. An MPO's further pictures are a camera's, of one moment."""
    return getattr(source, "n_frames", 1) > 1 and source.format != "MPO"


def over_cap_note(path: Path) -> str | None:
    """What to say of a written picture that is over the cap of its kind, or None."""
    cap = check_evidence_folders.size_cap(path.name)
    size = path.stat().st_size
    if cap is None or size <= cap:
        return None
    kind = "a clip" if check_evidence_folders.is_clip(path.name) else "a still"
    return f"{path}: {size:,} bytes, over the {cap:,}-byte cap of {kind} as evidence: crop it to what is to be seen"


def source_extras(source: Path) -> str:
    """What the source carries that the written picture does not, as far as it can be named, or ""."""
    try:
        return ", ".join(lib_picture_metadata.carried(source.read_bytes()) or [])
    except ValueError:
        return "whatever else it held, since it cannot be read through part by part"


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        prog="tools/evidence_picture.py",
        description="Writes a picture kept as evidence: WebP of quality 90, or a PNG with --png where "
        "something reads the pixels exactly. A moving picture is written to a name ending .clip.webp with all "
        "its frames and their times, or refused. Camera data, a place, XMP and comments are left out, and a "
        "color profile is kept only where the colors need it.",
        epilog="example: tools/evidence_picture.py --crop 320,180,640,360 frame.png door.webp",
        allow_abbrev=False,
    )
    parser.add_argument("source", type=Path, help="the picture to read")
    parser.add_argument("destination", type=Path, help="the file to write: .webp, or .png with --png")
    parser.add_argument("--png", action="store_true", help="write a PNG, where pixels are compared")
    parser.add_argument(
        "--crop", type=parse_crop, metavar="X,Y,W,H", help="keep this part, in pixels of the source as shown"
    )
    return parser


def main(argv: list[str] | None = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)
    wanted = ".png" if args.png else ".webp"
    if args.destination.suffix.lower() != wanted:
        parser.error(
            f"the destination must end {wanted}" + ("" if args.png else " (add --png to keep a PNG)"),
        )
    if not args.source.is_file():
        parser.error(f"{args.source}: no such file")
    if args.destination.resolve() == args.source.resolve():
        parser.error("the destination is the source: write to a new file")
    clip = check_evidence_folders.is_clip(args.destination.name)
    try:
        with Image.open(args.source) as opened:
            opened.load()
            if is_moving(opened):
                if not clip:
                    raise ValueError(
                        f"a moving picture of {getattr(opened, 'n_frames', 1)} frames: write it as a clip, a name"
                        f" ending {check_evidence_folders.CLIP_SUFFIX}"
                    )
                icc = needed_profile(opened)
                frames, durations = moving_frames(opened, args.crop)
                args.destination.parent.mkdir(parents=True, exist_ok=True)
                save_clip(frames, durations, args.destination, icc)
                size = frames[0].size
            else:
                if clip:
                    raise ValueError(
                        f"one frame is a still: give it a name that does not end {check_evidence_folders.CLIP_SUFFIX}"
                    )
                picture = cropped(ImageOps.exif_transpose(opened), args.crop)
                args.destination.parent.mkdir(parents=True, exist_ok=True)
                save_still(picture, args.destination)
                size = picture.size
        left_out = source_extras(args.source)
    except (OSError, ValueError) as error:
        print(f"evidence_picture: {args.source}: {error}", file=sys.stderr)
        return 1
    print(f"wrote {args.destination} ({size[0]}x{size[1]}, {args.destination.stat().st_size:,} bytes)")
    if left_out:
        print(f"evidence_picture: left out of {args.destination.name}: {left_out}", file=sys.stderr)
    note = over_cap_note(args.destination)
    if note:
        print(note, file=sys.stderr)
    print(RULES, file=sys.stderr)
    return 0


if __name__ == "__main__":
    sys.exit(main())
