"""Compose the south water wall's two review pictures from tools/shot.sh stills.

Usage:
  python -I compose-sheets.py wall BEFORE_EDGE AFTER_EDGE BEFORE_CORNER AFTER_CORNER OUT.png
  python -I compose-sheets.py cells CELLS_48.png CELLS_32.png CELLS_24.png OUT.png

Each input is a 1280x720 still at play scale (zoom 2, so a world pixel is two screen pixels),
seed 4242, --invincible, taken 3 s in, so the touch hint still stands over the middle of the
water and the HUD's meters over its left side. The crops keep clear of both.

wall:  the promenade's last row, the bulkhead row and the water below it, left of the touch hint
       (x 0 to 360, y 330 to 580), before and after, at the bridge (--spawn edge:s) and at the
       south-west corner (--spawn corner:sw), lettered and labelled.
cells: the water alone (x 300 to 650, y 565 to 720), right of the meters, below the touch hint,
       west of the bridge, one panel per cell size side by side, lettered and labelled.
"""

import sys

from PIL import Image, ImageDraw, ImageFont

WALL_CROP = (0, 330, 360, 580)
CELLS_CROP = (300, 565, 650, 720)
BAND = 30
GAP = 8
INK = (239, 233, 221)
GROUND = (34, 31, 40)
WALL_LABELS = [
    "Bridge, before: stone, then water",
    "Bridge, after: the sea wall",
    "Corner, before",
    "Corner, after",
]
CELL_LABELS = [
    "A: 48 px cells (before)",
    "B: 32 px cells",
    "C: 24 px cells (built)",
]


def _label(draw: ImageDraw.ImageDraw, at: tuple[int, int], text: str) -> None:
    draw.text(at, text, fill=INK, font=ImageFont.load_default(size=18))


def wall(paths: list[str], out: str) -> None:
    shots = [Image.open(path).convert("RGB").crop(WALL_CROP) for path in paths]
    width = WALL_CROP[2] - WALL_CROP[0]
    height = WALL_CROP[3] - WALL_CROP[1]
    sheet = Image.new("RGB", (width * 2 + GAP, (height + BAND) * 2), GROUND)
    draw = ImageDraw.Draw(sheet)
    for index, (shot, label) in enumerate(zip(shots, WALL_LABELS, strict=True)):
        left = (index % 2) * (width + GAP)
        top = (index // 2) * (height + BAND)
        _label(draw, (left + 8, top + 5), label)
        sheet.paste(shot, (left, top + BAND))
    sheet.save(out, optimize=True)


def cells(paths: list[str], out: str) -> None:
    shots = [Image.open(path).convert("RGB").crop(CELLS_CROP) for path in paths]
    width = CELLS_CROP[2] - CELLS_CROP[0]
    height = CELLS_CROP[3] - CELLS_CROP[1]
    sheet = Image.new("RGB", ((width + GAP) * len(shots) - GAP, height + BAND), GROUND)
    draw = ImageDraw.Draw(sheet)
    for index, (shot, label) in enumerate(zip(shots, CELL_LABELS, strict=True)):
        left = index * (width + GAP)
        _label(draw, (left + 8, 5), label)
        sheet.paste(shot, (left, BAND))
    sheet.save(out, optimize=True)


def main() -> None:
    if len(sys.argv) == 7 and sys.argv[1] == "wall":
        wall(sys.argv[2:6], sys.argv[6])
    elif len(sys.argv) == 6 and sys.argv[1] == "cells":
        cells(sys.argv[2:5], sys.argv[5])
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
