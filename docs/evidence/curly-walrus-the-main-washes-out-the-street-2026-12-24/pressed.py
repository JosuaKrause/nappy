"""Lays the eight pictures of the probe with `PRESSED=1` into one sheet, each cut round her, in the running game's own
pixels at twice their size.

    uv run pressed.py --shots DIR --out FILE.webp
"""

import argparse
from pathlib import Path

from PIL import Image

# What is cut out of each window of 1280 by 720: the left and the upper edge.
CUTS = {
    "across-upper": (520, 200),
    "across-lower": (520, 200),
    "up": (470, 230),
    "up-from-above": (470, 170),
    "paved-across-upper": (520, 200),
    "paved-across-lower": (520, 200),
    "paved-up": (470, 230),
    "paved-up-from-above": (470, 170),
}
SIZE = (340, 310)
GAP = 6


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--shots", type=Path, required=True, help="the folder the probe wrote its pictures to")
    parser.add_argument("--out", type=Path, required=True, help="the sheet, a .webp")
    options = parser.parse_args()
    sheet = Image.new("RGB", (4 * SIZE[0] + 3 * GAP, 2 * SIZE[1] + GAP), "white")
    for n, (name, (left, top)) in enumerate(CUTS.items()):
        with Image.open(options.shots / f"{name}-pressed-0000.png") as shot:
            part = shot.convert("RGB").crop((left, top, left + SIZE[0], top + SIZE[1]))
        sheet.paste(part, (n % 4 * (SIZE[0] + GAP), n // 4 * (SIZE[1] + GAP)))
    sheet.save(options.out, lossless=True, method=6)


if __name__ == "__main__":
    main()
