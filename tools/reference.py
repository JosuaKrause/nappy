#!/usr/bin/env python3
"""Bring a real-world photo or video into docs/reference/, shrunk and stripped.

Run it through the wrapper, which owns the environment:

    tools/reference.sh <file-or-directory>...
    tools/reference.sh --style <file-or-directory>...   # into docs/style-references/ instead
    tools/reference.sh --cover 410,220,36,48 <file>      # cover a face or a plate on the way in
    tools/reference.sh --cover 410,220,36,48 docs/reference/<file>   # ... or on a file already there
    tools/reference.sh --cut 3-9.5 --crop 400,0,600,1080 <video>     # a stretch of a video, cropped

Three things happen to everything that goes in, and each of them is the point:

*   **It is shrunk to fit inside 1280x720, aspect ratio kept.** That is the game's own design
    box, so a reference sits beside a screenshot at the same scale. Nothing is ever enlarged --
    a small source stays small rather than being blown up to look like more detail than it has.
*   **Every scrap of metadata is dropped.** A phone photo carries GPS coordinates, a device
    serial, a timestamp and often a name, none of which is reference material and all of which
    is published the moment the repository is. There is no flag to keep it.
*   **A video also loses its sound and most of its frames** -- 15fps, no audio track -- because
    what a video is here is a motion reference, and the audio is the half most likely to have
    recorded somebody who did not agree to be recorded.

A fourth is asked of the person importing, never done by the script: **a face or a license plate
that could be recognized is covered** (`--cover`, below), because the repository is public.

*   **A cover is a rectangle in the output's own pixels** -- the pixels of the shrunk file, which
    for a file already in the folder is the file itself. Its pixels are averaged down to a 3x3
    grid of flat blocks and the file is written once, so nothing of what was under it survives in
    the output and no copy of the original is kept beside it. A blur is never used: it can be
    undone far enough to read. For a video the rectangle takes a start and an end time in seconds
    (`X,Y,W,H@START-END`) and may move in a straight line between two places
    (`X,Y,W,H@START-END:X2,Y2`, the corner at X,Y at START and at X2,Y2 at END), and it covers
    only while it is on. Several `--cover` may be given for one file.

*   **A video can be cut and cropped on the way in**: `--cut START-END` keeps only that stretch of
    the source (seconds in the source), and `--crop X,Y,W,H` keeps only that rectangle of the
    source's pixels (a photo takes `--crop` too), both before the shrink. A cover's times are
    then the cut clip's own, from 0, and its pixels the cropped and shrunk output's. A cover
    that follows a head is several covers one after another, each moving between two places.

*   **What would do nothing is refused, before any file is written or replaced**: a cover that
    reaches outside the output, a cover whose seconds hold no frame of it, and a cut that leaves no
    frame. A cut that reaches past the end of the source keeps what there is and says how long that is.

*   **A file already in the folder is covered under its own name**, its extension included: a
    `.jpeg` stays a `.jpeg`.

Failure is loud on purpose: a missing input, an unreadable file, an ffmpeg that is not there, or
an output that did not appear all stop the run with a non-zero exit rather than being skipped
quietly. A pass that silently converted nothing looks exactly like a pass that worked.
"""

from __future__ import annotations

import argparse
import io
import math
import re
import shutil
import subprocess
import sys
import tempfile
from dataclasses import dataclass
from pathlib import Path

from PIL import Image, ImageOps

try:  # An iPhone photo is HEIC, and Pillow cannot open one without this.
    from pillow_heif import register_heif_opener

    register_heif_opener()
    HEIF = True
except ImportError:  # pragma: no cover - the wrapper installs it; a bare run may not have it.
    HEIF = False

REPO = Path(__file__).resolve().parent.parent
REFERENCE_FOLDER = REPO / "docs" / "reference"
# The approved illustration-style references illustrated-png draws from -- flat, no subfolders,
# see docs/style-references/README.md. --style routes the same shrink-and-strip pass here instead.
STYLE_FOLDER = REPO / "docs" / "style-references"

# The game's own design box -- see src/ui/screen_orientation.gd, which authors every screen
# against 1280x720. A reference that fits the same box can be held up against a screenshot.
MAX_SIZE = (1280, 720)

# Quality for the JPEG a photo becomes. 88 is where re-encoding a downscaled photograph stops
# being visible by eye and the file is still a few hundred KB rather than a few MB, which is
# what makes committing one reasonable.
JPEG_QUALITY = 88

# A slug that is still a camera's own filename rather than a subject: `pxl-20260907-205519546`,
# `img-4821`, `dsc01234`, `dscf0007`, `p1010042`, `20260907-142233`. Matched loosely on purpose --
# a false positive costs one printed reminder, a false negative commits a timestamp.
CAMERA_STEM = re.compile(r"^(pxl|img|dsc|dscf|dji|gopr|p\d{3})[-_]?\d|^\d{6,8}[-_]\d{4,}")

# What a file in the two folders may be. One of these is covered under its own name; anything else
# is an import, which becomes a .jpg, a .png or an .mp4.
COVERED_IN_PLACE = {".jpg", ".jpeg", ".png", ".mp4"}

STILLS = {".jpg", ".jpeg", ".png", ".webp", ".tif", ".tiff", ".bmp", ".heic", ".heif"}
VIDEOS = {".mp4", ".mov", ".m4v", ".avi", ".mkv", ".webm"}

# Constant Rate Factor for the H.264 a video becomes: lower is better and bigger, 28 is a
# visibly-fine motion reference at a fraction of a phone capture's size.
VIDEO_CRF = "28"
VIDEO_FPS = "15"


# A cover averages its rectangle down to this many flat blocks a side -- nine blocks in all, far
# too few for a face or the characters of a plate to survive, and flat so that there is nothing
# soft to undo.
COVER_BLOCKS = 3

# A cover's times are written with three decimals and a frame's are not (frame 1 is at 1/15 s),
# so a cover is on for a frame this near its times too. Both the check that a cover meets a frame
# and the ffmpeg filter that draws it read the times through `Cover.window`, so they cannot differ.
COVER_SLACK = 0.001

COVER_SYNTAX = re.compile(
    r"^(\d+),(\d+),(\d+),(\d+)"  # X,Y,W,H
    r"(?:@(\d+(?:\.\d+)?)-(\d+(?:\.\d+)?))?"  # @START-END, seconds, a video's
    r"(?::(\d+),(\d+))?$"  # :X2,Y2, where the corner is at END
)


@dataclass(frozen=True)
class Cover:
    """One rectangle to cover, in the output's own pixels."""

    x: int
    y: int
    width: int
    height: int
    start: float | None = None
    end: float | None = None
    to: tuple[int, int] | None = None

    @property
    def timed(self) -> bool:
        return self.start is not None

    def inside(self, size: tuple[int, int]) -> bool:
        """Whether every place the rectangle is (both ends of a moving one) lies inside `size`."""
        corners = [(self.x, self.y)] + ([self.to] if self.to is not None else [])
        return all(x + self.width <= size[0] and y + self.height <= size[1] for x, y in corners)

    def window(self) -> tuple[float, float]:
        """The seconds, ends included, in which a frame is under a timed cover: its times, widened by `COVER_SLACK`."""
        if self.start is None or self.end is None:
            raise ValueError("an untimed cover has no window")
        return self.start - COVER_SLACK, self.end + COVER_SLACK

    def occurs(self, frames: int) -> bool:
        """Whether any of a video's `frames` frames (`VIDEO_FPS` of them a second, from 0) is under it."""
        if not self.timed:
            return frames > 0
        low, high = self.window()
        first = max(0, math.ceil(low * int(VIDEO_FPS) - 1e-9))
        return first < frames and first / int(VIDEO_FPS) <= high + 1e-9


def parse_cut(text: str) -> tuple[float, float]:
    """`START-END`, seconds into a video's source."""
    match = re.match(r"^(\d+(?:\.\d+)?)-(\d+(?:\.\d+)?)$", text)
    if match is None or not float(match.group(1)) < float(match.group(2)):
        raise argparse.ArgumentTypeError(f"not a stretch: {text!r} (START-END in seconds, START before END)")
    return float(match.group(1)), float(match.group(2))


def parse_crop(text: str) -> tuple[int, int, int, int]:
    """`X,Y,W,H`, the source's own pixels."""
    match = re.match(r"^(\d+),(\d+),(\d+),(\d+)$", text)
    if match is None or int(match.group(3)) < 2 or int(match.group(4)) < 2:
        raise argparse.ArgumentTypeError(f"not a crop: {text!r} (X,Y,W,H, at least 2x2)")
    x, y, w, h = (int(match.group(i)) for i in range(1, 5))
    return x, y, w, h


def parse_cover(text: str) -> Cover:
    """`X,Y,W,H`, `X,Y,W,H@START-END` or `X,Y,W,H@START-END:X2,Y2` -- see the module docstring."""
    match = COVER_SYNTAX.match(text)
    if match is None:
        raise argparse.ArgumentTypeError(f"not a cover: {text!r} (X,Y,W,H[@START-END[:X2,Y2]])")
    x, y, width, height = (int(match.group(i)) for i in range(1, 5))
    if width < 1 or height < 1:
        raise argparse.ArgumentTypeError(f"a cover needs a width and a height of at least 1: {text!r}")
    start = float(match.group(5)) if match.group(5) is not None else None
    end = float(match.group(6)) if match.group(6) is not None else None
    if start is not None and end is not None and not start < end:
        raise argparse.ArgumentTypeError(f"a cover's start must be before its end: {text!r}")
    to = (int(match.group(7)), int(match.group(8))) if match.group(7) is not None else None
    if to is not None and start is None:
        raise argparse.ArgumentTypeError(f"a cover that moves needs a start and an end time: {text!r}")
    return Cover(x, y, width, height, start, end, to)


def cover_image(image: Image.Image, cover: Cover) -> None:
    """Replace the rectangle of `image` by `COVER_BLOCKS` x `COVER_BLOCKS` flat blocks, in place."""
    box = (cover.x, cover.y, cover.x + cover.width, cover.y + cover.height)
    blocks = image.crop(box).resize(
        (min(COVER_BLOCKS, cover.width), min(COVER_BLOCKS, cover.height)), Image.Resampling.BOX
    )
    image.paste(blocks.resize((cover.width, cover.height), Image.Resampling.NEAREST), box)


def cover_filters(covers: list[Cover]) -> str:
    """The ffmpeg filter graph that covers a video's rectangles, from `[v0]` to `[v<N>]`.

    Each rectangle is cut out of the frame, averaged to the flat blocks and laid back over the
    frame where it is, while it is on. A moving one is cut out and laid back at the same place
    on every frame, so the blocks follow what is under them.
    """

    def position(cover: Cover) -> tuple[str, str]:
        if cover.to is None:
            return str(cover.x), str(cover.y)
        progress = f"clip((t-{cover.start})/({cover.end}-{cover.start}),0,1)"
        return (
            f"round({cover.x}+({cover.to[0]}-{cover.x})*{progress})",
            f"round({cover.y}+({cover.to[1]}-{cover.y})*{progress})",
        )

    parts = []
    for index, cover in enumerate(covers):
        x, y = position(cover)
        blocks = f"{min(COVER_BLOCKS, cover.width)}:{min(COVER_BLOCKS, cover.height)}"
        cut = f"crop={cover.width}:{cover.height}:x='{x}':y='{y}'"
        flat = f"scale={blocks}:flags=area,scale={cover.width}:{cover.height}:flags=neighbor"
        low, high = cover.window() if cover.timed else (0.0, 0.0)
        on = f":enable='between(t,{low:.4f},{high:.4f})'" if cover.timed else ""
        parts.append(
            f"[v{index}]split[a{index}][b{index}];[b{index}]{cut},{flat}[c{index}];"
            f"[a{index}][c{index}]overlay=x='{x}':y='{y}':eval=frame{on}[v{index + 1}]"
        )
    return ";".join(parts)


def slugify(stem: str) -> str:
    """`IMG_4821 (2).HEIC` -> `img-4821-2`. Names reach a URL and a shell eventually."""
    slug = re.sub(r"[^a-z0-9]+", "-", stem.lower()).strip("-")
    return slug or "reference"


def fitted(size: tuple[int, int]) -> tuple[int, int]:
    """`size` scaled to fit inside `MAX_SIZE`, aspect ratio kept, never enlarged."""
    width, height = size
    scale = min(MAX_SIZE[0] / width, MAX_SIZE[1] / height, 1.0)
    return max(1, round(width * scale)), max(1, round(height * scale))


def convert_still(
    source: Path,
    destination_stem: Path,
    covers: list[Cover],
    crop: tuple[int, int, int, int] | None = None,
    in_place: bool = False,
) -> Path:
    with Image.open(source) as opened:
        opened.load()
        # `getchannel` would raise; `mode` is the cheap question. Alpha survives as PNG because
        # a cut-out reference with a transparent background is a different thing from a photo.
        has_alpha = opened.mode in ("RGBA", "LA") or "transparency" in opened.info
        # `exif_transpose` applies the orientation tag and then it is safe to throw the tag away
        # -- otherwise stripping metadata silently rotates every phone photo.
        image = ImageOps.exif_transpose(opened).convert("RGBA" if has_alpha else "RGB")
        if crop is not None:
            x, y, w, h = crop
            if x + w > image.size[0] or y + h > image.size[1]:
                raise ValueError(f"the crop reaches outside the source, {image.size[0]}x{image.size[1]} pixels")
            image = image.crop((x, y, x + w, y + h))
        target = fitted(image.size)
        if target != image.size:
            image = image.resize(target, Image.Resampling.LANCZOS)
        for cover in covers:
            if cover.timed:
                raise ValueError("a start and an end time belong to a video's cover, not a photo's")
            if not cover.inside(image.size):
                raise ValueError(f"a cover reaches outside the output, {image.size[0]}x{image.size[1]} pixels")
        # The covers are laid on the output's own pixels, and the file is encoded once, below.
        for cover in covers:
            cover_image(image, cover)
        # A fresh image object carries none of the source's `info` dict, which is where EXIF,
        # ICC, XMP and PNG text chunks all live. Copying the pixels is the strip.
        clean = Image.frombytes(image.mode, image.size, image.tobytes())
        out = source if in_place else destination_stem.with_suffix(".png" if has_alpha else ".jpg")
        if out.suffix.lower() == ".png":
            clean.save(out, format="PNG", optimize=True)
        else:
            clean.save(out, format="JPEG", quality=JPEG_QUALITY, optimize=True, progressive=True)
    return out


def output_size(source: Path, fit: str) -> tuple[int, int]:
    """The pixels a video's frames have once `fit` has run: one frame, decoded and measured."""
    first = subprocess.run(
        [
            "ffmpeg",
            "-hide_banner",
            "-loglevel",
            "error",
            "-i",
            str(source),
            "-vf",
            fit,
            "-frames:v",
            "1",
            "-f",
            "image2pipe",
            "-c:v",
            "bmp",
            "-",
        ],
        check=True,
        capture_output=True,
    )
    with Image.open(io.BytesIO(first.stdout)) as frame:
        return frame.size


def frame_count(video: Path) -> int:
    """How many frames `video` holds, counted; none for a file ffmpeg wrote without a picture."""
    counted = subprocess.run(
        [
            "ffprobe",
            "-v",
            "error",
            "-select_streams",
            "v:0",
            "-count_packets",
            "-show_entries",
            "stream=nb_read_packets",
            "-of",
            "default=nokey=1:noprint_wrappers=1",
            str(video),
        ],
        check=False,
        capture_output=True,
        text=True,
    ).stdout.strip()
    return int(counted) if counted.isdigit() else 0


def convert_video(
    source: Path,
    destination_stem: Path,
    covers: list[Cover],
    crop: tuple[int, int, int, int] | None = None,
    cut: tuple[float, float] | None = None,
) -> Path:
    if shutil.which("ffmpeg") is None or shutil.which("ffprobe") is None:
        raise RuntimeError("ffmpeg and ffprobe are not both on PATH, and a video reference needs them")
    out = destination_stem.with_suffix(".mp4")
    # -map_metadata -1 drops the container's metadata; -an drops the audio track outright rather
    # than muting it; the scale filter is the same fit-inside-the-box rule the stills get, with
    # trunc(.../2)*2 keeping each side even, which H.264 requires.
    #
    # Two scale passes rather than one. `min(iw,W)`/`min(ih,H)` rather than a bare W:H,
    # because `force_original_aspect_ratio=decrease` on its own still *enlarges* a source
    # smaller than the box, which is the one thing the size rule says never to do; and the
    # second pass rounds both sides down to even numbers, which H.264 requires. The
    # `force_divisible_by` option does that in one pass and is not in every ffmpeg build --
    # it is missing from the one this was written against, which failed loudly and is why
    # there are two passes.
    fit = (
        f"scale='min(iw,{MAX_SIZE[0]})':'min(ih,{MAX_SIZE[1]})'"
        ":force_original_aspect_ratio=decrease,scale=trunc(iw/2)*2:trunc(ih/2)*2"
    )
    # The covers come after the fit, so their rectangles are in the output's own pixels. The
    # result is written beside nothing: a temporary folder holds it until it replaces `out`, so
    # a file covered in place is never left half written and no uncovered copy is kept.
    if crop is not None:
        # ffmpeg moves a crop that does not fit to where it does, so a photo's refusal is made here too.
        whole = output_size(source, "null")
        if crop[0] + crop[2] > whole[0] or crop[1] + crop[3] > whole[1]:
            raise ValueError(f"the crop reaches outside the source, {whole[0]}x{whole[1]} pixels")
        fit = f"crop={crop[2]}:{crop[3]}:{crop[0]}:{crop[1]}," + fit
    # `start_time=0` fills in the frames of a source whose picture starts after its sound (or its
    # zero), so that frame k is at k/15 s when the covers are laid.
    # The frame rate comes before the covers too, so a cover's seconds are those of the frames the
    # output has, and whether any of them falls in its times can be asked exactly.
    graph = f"[0:v]fps={VIDEO_FPS}:start_time=0,{fit},format=yuv420p[v0]"
    if covers:
        # A rectangle outside the frame would overlay nothing and say nothing, so the frame the
        # fit leaves is asked for first and every rectangle is held against it.
        size = output_size(source, fit)
        for cover in covers:
            if not cover.inside(size):
                raise ValueError(f"a cover reaches outside the output, {size[0]}x{size[1]} pixels")
        graph += ";" + cover_filters(covers)
    with tempfile.TemporaryDirectory() as scratch:
        written = Path(scratch) / out.name
        command = [
            "ffmpeg",
            "-hide_banner",
            "-loglevel",
            "error",
            "-y",
            *(["-ss", str(cut[0])] if cut is not None else []),
            "-i",
            str(source),
            "-map_metadata",
            "-1",
            "-an",
            "-filter_complex",
            graph,
            "-map",
            f"[v{len(covers)}]",
            # The stretch's length is asked of the output, not the input: a source with a variable
            # frame rate gives an input-side limit a few frames more than it names.
            *(["-t", str(round(cut[1] - cut[0], 6))] if cut is not None else []),
            "-r",
            VIDEO_FPS,
            "-c:v",
            "libx264",
            "-preset",
            "slow",
            "-crf",
            VIDEO_CRF,
            "-pix_fmt",
            "yuv420p",
            "-movflags",
            "+faststart",
            str(written),
        ]
        subprocess.run(command, check=True)
        # Asked of the file just made, before it replaces anything: ffmpeg calls an empty stretch a
        # success, and lays a cover that is never on over nothing without a word.
        frames = frame_count(written)
        if frames == 0:
            raise ValueError(
                "no frame is left" + (f": the cut {cut[0]:g}-{cut[1]:g} is past the source's end" if cut else "")
            )
        length = frames / int(VIDEO_FPS)
        for cover in covers:
            if not cover.occurs(frames):
                raise ValueError(
                    f"the cover at {cover.start:g}-{cover.end:g} s is never on: the output is {length:.2f} s long"
                )
        # Two frames of slack, since a stretch may begin and end between two frames.
        if cut is not None and length < cut[1] - cut[0] - 2 / int(VIDEO_FPS):
            print(f"  note: the source ends inside the cut, which keeps {length:.2f} of {cut[1] - cut[0]:.2f} s")
        shutil.move(str(written), out)
    return out


def sources(paths: list[Path]) -> list[Path]:
    found: list[Path] = []
    for path in paths:
        if not path.exists():
            raise FileNotFoundError(f"no such file or directory: {path}")
        if path.is_dir():
            found.extend(sorted(p for p in path.rglob("*") if p.is_file()))
        else:
            found.append(path)
    keep = [p for p in found if p.suffix.lower() in STILLS | VIDEOS]
    skipped = [p for p in found if p not in keep]
    for path in skipped:
        print(f"  skipped (not a photo or a video): {path.name}")
    if not keep:
        raise RuntimeError("nothing to convert -- no photos or videos among the given paths")
    return keep


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("paths", nargs="+", type=Path, help="photos, videos, or directories of them")
    parser.add_argument("--force", action="store_true", help="overwrite an existing file of the same name")
    parser.add_argument(
        "--style",
        action="store_true",
        help="place the result in docs/style-references/ instead of docs/reference/",
    )
    parser.add_argument(
        "--cover",
        action="append",
        default=[],
        type=parse_cover,
        metavar="X,Y,W,H[@START-END[:X2,Y2]]",
        help="cover a face or a license plate: a rectangle in the output's own pixels, averaged to flat "
        "blocks; for a video, the seconds it is on and, after a colon, where its corner is at the end. "
        "Repeatable; takes exactly one file, and one already in the folder is covered in place",
    )
    parser.add_argument(
        "--cut",
        type=parse_cut,
        metavar="START-END",
        help="a video only: keep the stretch from START to END seconds of the source, and a cover's times "
        "count from the start of that stretch",
    )
    parser.add_argument(
        "--crop",
        type=parse_crop,
        metavar="X,Y,W,H",
        help="keep only this rectangle of the source's own pixels, before the shrink",
    )
    args = parser.parse_args()
    covers: list[Cover] = args.cover
    crop: tuple[int, int, int, int] | None = args.crop
    cut: tuple[float, float] | None = args.cut
    if (covers or crop or cut) and (len(args.paths) != 1 or args.paths[0].is_dir()):
        parser.error(
            "--cover, --cut and --crop take exactly one file, since they are in that file's own pixels and seconds"
        )
    if (crop or cut) and args.paths[0].resolve().parent == (STYLE_FOLDER if args.style else REFERENCE_FOLDER).resolve():
        parser.error("--cut and --crop are for an import: a file already in the folder keeps its own picture")
    if cut and args.paths[0].suffix.lower() not in VIDEOS:
        parser.error("--cut is for a video")

    folder = STYLE_FOLDER if args.style else REFERENCE_FOLDER
    dest = folder.relative_to(REPO).as_posix()
    folder.mkdir(parents=True, exist_ok=True)

    failures = 0
    for source in sources(args.paths):
        # A file already in the folder, given with a cover, is covered where it lies.
        in_place = bool(covers) and source.resolve().parent == folder.resolve()
        stem = source.with_suffix("") if in_place else folder / slugify(source.stem)
        existing = [p for p in (stem.with_suffix(s) for s in sorted(COVERED_IN_PLACE)) if p.exists()]
        if existing and not args.force and not in_place:
            print(f"  refused (already there, use --force): {existing[0].name}")
            failures += 1
            continue
        try:
            if in_place and source.suffix not in COVERED_IN_PLACE:
                raise ValueError(f"only {', '.join(sorted(COVERED_IN_PLACE))} are covered in place")
            if source.suffix.lower() in VIDEOS:
                out = convert_video(source, stem, covers, crop, cut)
            else:
                if source.suffix.lower() in (".heic", ".heif") and not HEIF:
                    raise RuntimeError("pillow-heif is not installed, so a HEIC cannot be read")
                out = convert_still(source, stem, covers, crop, in_place)
        except Exception as error:
            print(f"  FAILED {source.name}: {error}")
            failures += 1
            continue
        # The verification the dedicated tools give for free: an output that is not there, or is
        # empty, is a conversion that did not happen however clean the command looked.
        if not out.exists() or out.stat().st_size == 0:
            print(f"  FAILED {source.name}: wrote nothing to {out.name}")
            failures += 1
            continue
        before = source.stat().st_size / 1e6
        after = out.stat().st_size / 1e6
        print(f"  {source.name} -> {dest}/{out.name}  ({before:.1f}MB -> {after:.1f}MB)")

    # The one thing this script cannot do for you, said out loud rather than left in a rule
    # somebody has to remember. A camera stem is frequently the capture timestamp -- Google's
    # `PXL_YYYYMMDD_HHMMSSsss` is UTC to the millisecond -- so committing one puts back, in the
    # filename, the `DateTime` the pass above just stripped out of the EXIF.
    camera_named = sorted(
        p.name for p in folder.iterdir() if p.suffix.lower() in COVERED_IN_PLACE and CAMERA_STEM.match(p.stem)
    )
    if camera_named:
        print(f"\n{len(camera_named)} file(s) still carry a camera stem, e.g. {camera_named[0]}")
        print(
            "  Rename them <subject>-<detail>-NN before committing -- a stem like "
            "`pxl-20260907-205519546` is the capture time, which is the metadata this pass "
            "exists to remove. See .claude/skills/reference-photos/SKILL.md."
        )

    if failures:
        print(f"{failures} failed", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
