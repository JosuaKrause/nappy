"""Compose the jolly-panda review sheet: the waterfront today and the two fittings, A and B.

Usage: python -I compose-review-sheet.py TODAY.png RAIL.png BOLLARDS.png OUT.png

Each input is a 1280x720 still from tools/shot.sh at play scale (zoom 2, so a world pixel is two
screen pixels), seed 4242, --spawn edge:s --invincible, the same framing in all three. The sheet
crops the same band of each (the promenade's last sidewalk row, the bulkhead and the water below it,
left of the debug readout and above the touch hint), stacks them and writes a label over each.
"""

import sys

from PIL import Image, ImageDraw, ImageFont

CROP = (0, 330, 940, 515)
LABELS = [
    "Today: the promenade ends at a course of stone, then water",
    "A (built): a guard rail along the bulkhead, lanterns in its line",
    "B: mooring bollards along the bulkhead, the same lanterns",
]
BAND = 34


def main() -> None:
    if len(sys.argv) != 5:
        sys.exit(__doc__)
    shots = [Image.open(path).convert("RGB").crop(CROP) for path in sys.argv[1:4]]
    width = CROP[2] - CROP[0]
    height = CROP[3] - CROP[1]
    sheet = Image.new("RGB", (width, (height + BAND) * len(shots)), (34, 31, 40))
    draw = ImageDraw.Draw(sheet)
    font = ImageFont.load_default(size=20)
    for index, (shot, label) in enumerate(zip(shots, LABELS, strict=True)):
        top = index * (height + BAND)
        draw.text((10, top + 6), label, fill=(239, 233, 221), font=font)
        sheet.paste(shot, (0, top + BAND))
    sheet.save(sys.argv[4], optimize=True)


if __name__ == "__main__":
    main()
