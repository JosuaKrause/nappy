"""Crops the same parts of three captures of one scene and sets them side by side, enlarged.

    uv run python compare.py --captures DIR --out FILE

`DIR` holds `main-road-` and `delivery-vans-` `before.png`, `trial-style.png` and `after.png`.
"""

import argparse
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

COLUMNS = [
    ("before", "Today's drawing"),
    ("trial-style", "The model, drawn as in the trial"),
    ("after", "The model, drawn as the street is (this change)"),
]
# The capture, the crop in its pixels, its place in the column and how many times it is enlarged.
CROPS = [
    ("main-road", (215, 0, 395, 490), (0, 40), 2),
    ("delivery-vans", (570, 90, 780, 380), (370, 40), 2),
    ("main-road", (530, 375, 740, 470), (370, 630), 2),
]
SIZE = (800, 1030)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--captures", type=Path, required=True, help="the folder of the six captures")
    parser.add_argument("--out", type=Path, required=True, help="the picture to write")
    options = parser.parse_args()
    page = Image.new("RGB", (SIZE[0] * len(COLUMNS), SIZE[1]), "#f2efe9")
    pen = ImageDraw.Draw(page)
    for column, (name, label) in enumerate(COLUMNS):
        left = column * SIZE[0]
        pen.text((left + 4, 6), label, font=ImageFont.load_default(24), fill="#1c1a1e")
        for scene, box, (x, y), times in CROPS:
            crop = Image.open(options.captures / f"{scene}-{name}.png").convert("RGB").crop(box)
            page.paste(crop.resize((crop.width * times, crop.height * times), Image.Resampling.NEAREST), (left + x, y))
    page.save(options.out, optimize=True)


if __name__ == "__main__":
    main()
