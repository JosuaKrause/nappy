"""Puts each house's picture from before the change beside the one from now, and cuts the close view out of the
three-floor house. `python compose.py BEFORE AFTER`: the folders `ladder_shot.gd` wrote, pictures go beside this file."""

import sys
from pathlib import Path

from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent
GAP, BAR = 16, 24
HOUSES = ("two-floors", "three-floors", "two-escapes")
CLOSE = (210, 190, 440, 390)  # the top landing and the roof's edge over it, in the three-floor picture


def beside(pictures: list[Image.Image]) -> Image.Image:
    wide = sum(p.width for p in pictures) + GAP
    page = Image.new("RGB", (wide, pictures[0].height + BAR), (30, 30, 30))
    draw = ImageDraw.Draw(page)
    x = 0
    for said, picture in zip(("Before", "Now"), pictures):
        draw.text((x + 8, 6), said, fill=(235, 235, 235))
        page.paste(picture, (x, BAR))
        x += picture.width + GAP
    return page


def main() -> None:
    before, after = Path(sys.argv[1]), Path(sys.argv[2])
    for name in HOUSES:
        beside([Image.open(f / f"{name}.png").convert("RGB") for f in (before, after)]).save(
            HERE / f"{name}.png", optimize=True
        )
    close = [Image.open(f / "three-floors.png").convert("RGB").crop(CLOSE) for f in (before, after)]
    beside([c.resize((c.width * 3, c.height * 3), Image.NEAREST) for c in close]).save(HERE / "close.png", optimize=True)


if __name__ == "__main__":
    main()
