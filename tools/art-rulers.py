#!/usr/bin/env python3
"""Puts rulers in asset units around a rendered picture, so a position is read off it, not guessed.

The picture is an SVG rendered at a scale (tools/svg-preview.sh renders it and calls this). With
--svg the labels are the SVG's own user coordinates: its viewBox origin is the first tick and its
viewBox size against its width and height says how many pixels a unit is, so a position read off
the ruler is the coordinate to write in the file. Without --svg a unit is `scale` pixels and the
origin 0 (the right reading for a viewBox that starts at 0,0 and is as large as the width and
height). The output is the picture over a neutral flat background (so transparency is
readable) inside a margin that carries a ruler
along the top and the left edge: a labelled tick at every nice step, small ticks between, and
with --grid a faint line across the picture at each labelled step. The picture's own pixels are
never covered by a ruler.

  tools/art-rulers.py --scale 3 --grid --svg art/ui/tap.svg tap@3x.png tap@3x-rulers.webp
"""

from __future__ import annotations

import argparse
import math
import re
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

import evidence_picture
from PIL import Image, ImageDraw, ImageFont

MARGIN_LEFT = 44
MARGIN_TOP = 24
MIN_LABEL_GAP = 36
"""Pixels between two labelled ticks, at the least, so labels never touch."""
STEPS = (1, 2, 5)
INK = (20, 20, 20, 255)
PAPER = (236, 236, 236, 255)


def tick_step(scale: float) -> int:
    """The smallest 1/2/5 x 10^n number of asset units whose ticks are MIN_LABEL_GAP pixels apart."""
    magnitude = 1
    while True:
        for base in STEPS:
            step = base * magnitude
            if step * scale >= MIN_LABEL_GAP:
                return step
        magnitude *= 10


def minor_step(step: int, scale: float) -> int | None:
    """The unit between small ticks, a fifth or a half of the labelled step, or None if too dense."""
    for divisor in (5, 2):
        if step % divisor == 0 and step // divisor * scale >= 6:
            return step // divisor
    return None


def with_rulers(
    picture: Image.Image,
    scale: float,
    background: tuple[int, int, int],
    grid: bool,
    origin: tuple[float, float] = (0.0, 0.0),
    scale_y: float | None = None,
) -> Image.Image:
    """The ruled sheet: margin, rulers, and the picture composited over the background.

    `scale` is pixels per unit along x and `scale_y` along y (the same when None); `origin` is the
    coordinate of the picture's top left corner, so the labels read the units of the SVG's own file.
    """
    width, height = picture.size
    per_unit_y = scale if scale_y is None else scale_y
    sheet = Image.new("RGBA", (MARGIN_LEFT + width, MARGIN_TOP + height), PAPER)
    ground = Image.new("RGBA", (width, height), (*background, 255))
    ground.alpha_composite(picture.convert("RGBA"))
    sheet.paste(ground, (MARGIN_LEFT, MARGIN_TOP))
    draw = ImageDraw.Draw(sheet, "RGBA")
    font = ImageFont.load_default(11)
    step = tick_step(min(scale, per_unit_y))
    small = minor_step(step, min(scale, per_unit_y))
    for axis, length, per_unit, start in (("x", width, scale, origin[0]), ("y", height, per_unit_y, origin[1])):
        labelled_at: list[int] = []
        for unit in range(math.ceil(start), math.floor(start + length / per_unit) + 1):
            offset = round((unit - start) * per_unit)
            if offset > length:
                break
            labelled = unit % step == 0
            if not labelled and not (small and unit % small == 0):
                continue
            size = 10 if labelled else 4
            if labelled:
                labelled_at.append(offset)
            if axis == "x":
                at = MARGIN_LEFT + offset
                draw.line((at, MARGIN_TOP - size, at, MARGIN_TOP - 1), fill=INK)
                if labelled:
                    draw.text((at + 2, 1), str(unit), fill=INK, font=font)
                    if grid:
                        draw.line((at, MARGIN_TOP, at, MARGIN_TOP + height), fill=(0, 0, 0, 70))
            else:
                at = MARGIN_TOP + offset
                draw.line((MARGIN_LEFT - size, at, MARGIN_LEFT - 1, at), fill=INK)
                if labelled:
                    draw.text((2, at + 1), str(unit), fill=INK, font=font)
                    if grid:
                        draw.line((MARGIN_LEFT, at, MARGIN_LEFT + width, at), fill=(0, 0, 0, 70))
        # A small picture can have no labelled step inside it: its edges are labelled instead, the far
        # one only when it is a label gap away from the near one, so two labels never overprint.
        for offset, value in ((0, start), (length, start + length / per_unit)):
            if any(abs(offset - other) < MIN_LABEL_GAP for other in labelled_at):
                continue
            text = f"{value:.2f}".rstrip("0").rstrip(".")
            at = min(offset, length - 1)
            wide = int(draw.textlength(text, font=font))
            labelled_at.append(offset)
            if axis == "x":
                draw.line((MARGIN_LEFT + at, MARGIN_TOP - 10, MARGIN_LEFT + at, MARGIN_TOP - 1), fill=INK)
                draw.text(
                    (MARGIN_LEFT + at + 2 if offset == 0 else MARGIN_LEFT + at - wide - 2, 1), text, fill=INK, font=font
                )
            else:
                draw.line((MARGIN_LEFT - 10, MARGIN_TOP + at, MARGIN_LEFT - 1, MARGIN_TOP + at), fill=INK)
                draw.text((2, MARGIN_TOP + at + 1 if offset == 0 else MARGIN_TOP + at - 13), text, fill=INK, font=font)
    return sheet


def length_of(text: str | None) -> float | None:
    """An SVG length attribute as a number of user units (a plain number or px), else None."""
    if text is None:
        return None
    match = re.fullmatch(r"\s*([0-9]*\.?[0-9]+)\s*(px)?\s*", text)
    return float(match.group(1)) if match else None


def frame_of(svg: Path, scale: float) -> tuple[tuple[float, float], float, float]:
    """The ruler's origin (the viewBox's corner) and pixels per user unit along x and y.

    Godot renders the SVG's width by height at `scale`; the viewBox maps its user units onto that
    box, so a unit is scale * width / viewBox width pixels. With no viewBox a user unit is one
    pixel of the unscaled render.
    """
    root = ET.parse(svg).getroot()
    box = root.get("viewBox")
    if box is None:
        return (0.0, 0.0), scale, scale
    numbers = [float(word) for word in re.split(r"[\s,]+", box.strip())]
    if len(numbers) != 4 or numbers[2] <= 0 or numbers[3] <= 0:
        raise ValueError(f"viewBox {box!r} is not four numbers with a positive size")
    width = length_of(root.get("width")) or numbers[2]
    height = length_of(root.get("height")) or numbers[3]
    return (numbers[0], numbers[1]), scale * width / numbers[2], scale * height / numbers[3]


def unreadable(path: Path) -> str | None:
    """Why the file is not an image Pillow can read in full, or None when it is one."""
    try:
        with Image.open(path) as image:
            image.load()
    except (OSError, SyntaxError, ValueError) as error:
        return str(error)
    return None


def parse_colour(text: str) -> tuple[int, int, int]:
    word = text.lstrip("#")
    if len(word) != 6 or any(c not in "0123456789abcdefABCDEF" for c in word):
        raise argparse.ArgumentTypeError(f"not a six-digit hex colour: {text!r}")
    return int(word[0:2], 16), int(word[2:4], 16), int(word[4:6], 16)


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description=__doc__,
        allow_abbrev=False,
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog="example: tools/art-rulers.py --scale 3 --grid sprite@3x.png sprite@3x-rulers.webp",
    )
    parser.add_argument("source", type=Path, help="the rendered PNG")
    parser.add_argument("destination", type=Path, help="the .webp or .png to write (a new file; never the source)")
    parser.add_argument("--scale", type=float, required=True, help="pixels per asset unit the picture was rendered at")
    parser.add_argument("--svg", type=Path, help="the SVG the picture was rendered from: label its user coordinates")
    parser.add_argument("--grid", action="store_true", help="a faint line across the picture at each labelled step")
    parser.add_argument(
        "--background", type=parse_colour, default=(138, 138, 138), help="hex colour under transparency"
    )
    return parser


def main(argv: list[str] | None = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)
    problems = []
    if args.scale <= 0:
        problems.append("--scale must be positive")
    if not args.source.is_file():
        problems.append(f"{args.source}: no such file")
    elif (why := unreadable(args.source)) is not None:
        problems.append(f"{args.source}: not a readable image ({why})")
    frame = ((0.0, 0.0), args.scale, args.scale)
    if args.svg is not None:
        try:
            frame = frame_of(args.svg, args.scale)
        except (OSError, ET.ParseError, ValueError) as error:
            problems.append(f"{args.svg}: cannot read its viewBox ({error})")
    if args.destination.resolve() == args.source.resolve():
        problems.append("the destination is the source: write the ruled picture to a new file")
    if args.destination.suffix.lower() not in (".webp", ".png"):
        problems.append(f"{args.destination}: the ruled picture is written as .webp or .png")
    if problems:
        print("\n".join(problems), file=sys.stderr)
        parser.print_usage(sys.stderr)
        return 2
    with Image.open(args.source) as picture:
        sheet = with_rulers(picture, frame[1], args.background, args.grid, frame[0], frame[2])
    args.destination.parent.mkdir(parents=True, exist_ok=True)
    evidence_picture.save_still(sheet, args.destination)
    print(f"{args.destination}: {sheet.width}x{sheet.height}, a tick every {tick_step(min(frame[1], frame[2]))} units")
    return 0


if __name__ == "__main__":
    sys.exit(main())
