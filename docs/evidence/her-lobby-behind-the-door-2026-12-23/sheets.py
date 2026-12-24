"""Lays pictures of the running game side by side: her door as it was and with the lobby behind it.

    uv run python sheets.py --before FOLDER --now FOLDER --out FOLDER

The two folders have the numbered pictures of `tests/probes/day_start_frames.gd`, one start of the same day each, with the
old and the new pictures of the door installed. Every sheet has the old one on the left and the new one on the right, above as
large as on the screen of the game (1280 by 720) and below three times as large, in hard pixels.
"""

import argparse
from pathlib import Path

from PIL import Image

HERE = (560, 195, 720, 345)  # the door and the first of the steps, on the screen
SHEETS = {"1-the-open-door": 20, "2-she-comes-through-it": 76, "3-she-stands-before-it": 100}
GAP, PAPER = 8, "#e9e4da"


def sheet(before, now, number):
    pair = [Image.open(folder / f"frame-{number:05d}.jpg").convert("RGB").crop(HERE) for folder in (before, now)]
    wide, high = pair[0].size
    made = Image.new("RGB", (6 * wide + 3 * GAP, 4 * high + 3 * GAP), PAPER)
    for k, one in enumerate(pair):
        x = GAP + k * (3 * wide + GAP)
        made.paste(one, (x + wide, GAP))
        made.paste(one.resize((3 * wide, 3 * high), Image.Resampling.NEAREST), (x, high + 2 * GAP))
    return made


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    for name in ("before", "now", "out"):
        parser.add_argument(f"--{name}", type=Path, required=True)
    options = parser.parse_args()
    for name, number in SHEETS.items():
        sheet(options.before, options.now, number).save(options.out / f"{name}.png", optimize=True)


if __name__ == "__main__":
    main()
