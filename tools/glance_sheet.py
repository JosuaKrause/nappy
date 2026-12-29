#!/usr/bin/env python3
"""Lays out a small picture as a glance on a phone gives it: sharp, small and blurred beside each other.

A small picture (a thought bubble, a badge, a button's icon) is judged by the last two, not by the first (**cues**,
"A small picture is judged small and blurred"). Each picture handed in is written alone, once per ground:

- **sharp**: as handed in.
- **small**: scaled down to the pixels of the smallest phone, one for each CSS px of a screen `SMALL_PHONE` high, and
  enlarged again with hard edges, so that every pixel is seen. A real phone gives it two or three times as many each
  way, so what reads here reads there.
- **blurred**: a Gaussian blur of `BLUR` CSS px on a phone `PHONE` high. It is the weakest at which the arrow on the
  crosswalk's bars, the picture a player could not read, loses its head and the bars run into one gray, while the man
  who shouts, which they found fine, still stands there as a man (the record of leafy-chipmunk).
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

from evidence_picture import over_cap_note, save_still
from PIL import Image, ImageFilter

# How high the screen of the phone is that a picture is rendered for, in CSS px, and that of the smallest one, both held
# across. The game's picture fills the height of either.
PHONE = 390
SMALL_PHONE = 360
# The blur that stands for a glance, in CSS px of the phone.
BLUR = 2.0
# A plain light ground and a plain dark one.
GROUNDS = ("e4dfd3", "33323a")
MARGIN = 6


def parse_ground(text: str) -> str:
    value = text.removeprefix("#").lower()
    if len(value) != 6 or any(letter not in "0123456789abcdef" for letter in value):
        raise argparse.ArgumentTypeError(f"a ground is six hex digits, got: {text}")
    return value


def parse_positive(text: str) -> float:
    try:
        value = float(text)
    except ValueError:
        value = 0.0
    if not 0 < value < 100:
        raise argparse.ArgumentTypeError(f"must be a number above 0 and under 100, got: {text}")
    return value


def on_ground(picture: Image.Image, ground: str, margin: int) -> Image.Image:
    """The picture alone on the plain ground, with `margin` px of it on every side."""
    sheet = Image.new("RGBA", (picture.width + 2 * margin, picture.height + 2 * margin), f"#{ground}")
    sheet.alpha_composite(picture.convert("RGBA"), (margin, margin))
    return sheet.convert("RGB")


def small(picture: Image.Image, scale: float) -> Image.Image:
    """The picture in the smallest phone's pixels, enlarged to its own size again with hard edges."""
    share = SMALL_PHONE / PHONE / scale
    size = (max(1, round(picture.width * share)), max(1, round(picture.height * share)))
    return picture.resize(size, Image.Resampling.BOX).resize(picture.size, Image.Resampling.NEAREST)


def blurred(picture: Image.Image, scale: float, blur: float = BLUR) -> Image.Image:
    return picture.filter(ImageFilter.GaussianBlur(blur * scale))


def sheet_of(picture: Image.Image, scale: float, grounds: tuple[str, ...], gray: bool) -> Image.Image:
    """One row per ground: the picture sharp, small and blurred, and with `gray` the last two without color."""
    rows: list[list[Image.Image]] = []
    for ground in grounds:
        sharp = on_ground(picture, ground, round(MARGIN * scale))
        row = [sharp, small(sharp, scale), blurred(sharp, scale)]
        if gray:
            row += [cell.convert("L").convert("RGB") for cell in row[1:]]
        rows.append(row)
    width, height = rows[0][0].size
    sheet = Image.new("RGB", (width * len(rows[0]), height * len(rows)))
    for y, row in enumerate(rows):
        for x, cell in enumerate(row):
            sheet.paste(cell, (x * width, y * height))
    return sheet


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        prog="tools/glance_sheet.py",
        description="Writes each small picture as DIR/<name>.webp, alone and as a glance on a phone gives it: sharp, "
        "in the pixels of the smallest phone, and blurred, beside each other, once on each plain ground.",
        epilog="example: tools/svg-preview.sh --out raw --scale 3.25 art/ui/tap.svg && "
        "uv run python tools/glance_sheet.py --out sheets 'raw/tap@3.25x.png'",
        allow_abbrev=False,
    )
    parser.add_argument("pictures", nargs="+", type=Path, metavar="PICTURE", help="a still with alpha, PNG or WebP")
    parser.add_argument("--out", required=True, type=Path, metavar="DIR", help="where the sheets are written")
    parser.add_argument(
        "--scale",
        type=parse_positive,
        default=3.0,
        metavar="N",
        help=f"pixels of the picture per CSS px of a phone {PHONE} CSS px high (3). One world px of the game is "
        "13/12 of a CSS px there, so a picture of 3.25 px per world px has 3",
    )
    parser.add_argument(
        "--ground",
        action="append",
        type=parse_ground,
        metavar="HEX",
        help=f"a plain ground, repeatable ({' and '.join(GROUNDS)})",
    )
    parser.add_argument("--gray", action="store_true", help="add the small and the blurred one without color")
    return parser


def main(argv: list[str] | None = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)
    names = [path.stem.partition("@")[0] for path in args.pictures]
    if len(set(names)) != len(names):
        parser.error("two pictures with one name would write one sheet")
    for path in args.pictures:
        if not path.is_file():
            parser.error(f"{path}: no such file")
    args.out.mkdir(parents=True, exist_ok=True)
    for name, path in zip(names, args.pictures, strict=True):
        try:
            with Image.open(path) as opened:
                sheet = sheet_of(opened.convert("RGBA"), args.scale, tuple(args.ground or GROUNDS), args.gray)
        except OSError as error:
            print(f"glance_sheet: {path}: {error}", file=sys.stderr)
            return 1
        target = args.out / f"{name}.webp"
        save_still(sheet, target)
        print(f"wrote {target} ({sheet.width}x{sheet.height}, {target.stat().st_size:,} bytes)")
        note = over_cap_note(target)
        if note:
            print(note, file=sys.stderr)
    return 0


if __name__ == "__main__":
    sys.exit(main())
