"""Lays the pictures of two runs of one scene side by side, the first run left, for cut.py to make a clip of.

    uv run python beside.py --left DIR --right DIR --out DIR --from N --to N --box LEFT TOP RIGHT BOTTOM
"""

import argparse
from pathlib import Path

from PIL import Image

GAP = 6


def main() -> None:
    parser = argparse.ArgumentParser(prog="beside.py", description=__doc__)
    parser.formatter_class = argparse.RawDescriptionHelpFormatter
    parser.add_argument("--left", type=Path, required=True, help="the first run's folder with f00000000.png and on")
    parser.add_argument("--right", type=Path, required=True, help="the second run's")
    parser.add_argument("--out", type=Path, required=True, help="the folder to write, its pictures numbered as theirs")
    parser.add_argument("--from", type=int, required=True, dest="first", help="the first picture")
    parser.add_argument("--to", type=int, required=True, help="the picture to stop before")
    parser.add_argument("--box", type=int, nargs=4, required=True, help="the part of the screen that is kept")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    for number in range(options.first, options.to, 3):
        name = f"f{number:08d}.png"
        halves = [Image.open(run / name).convert("RGB").crop(options.box) for run in (options.left, options.right)]
        both = Image.new("RGB", (halves[0].width * 2 + GAP, halves[0].height), "white")
        both.paste(halves[0], (0, 0))
        both.paste(halves[1], (halves[0].width + GAP, 0))
        both.save(options.out / name)


main()
