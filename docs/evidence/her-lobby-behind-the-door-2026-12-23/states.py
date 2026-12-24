"""Lays the eight pictures of her door side by side, those before the lobby in the upper of each two rows.

    uv run python states.py --before FOLDER --now art/illustrated/house-fronts --out FOLDER

Each picture is three times as large as on the screen of the game, in hard pixels, on a wall of one color.
"""

import argparse
from pathlib import Path

from PIL import Image

STATES = ("shut", "open", "sealed", "sealed_open")
WALL, LARGER = {"": "#75604f", "_dark": "#4d4640"}, 6


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    for name in ("before", "now", "out"):
        parser.add_argument(f"--{name}", type=Path, required=True)
    options = parser.parse_args()
    for light, end in (("lit", ""), ("power-out", "_dark")):
        made = Image.new("RGBA", (4 * 68, 2 * 84), WALL[end])
        for row, folder in enumerate((options.before, options.now)):
            for k, state in enumerate(STATES):
                door = Image.open(folder / f"her_door_{state}{end}.png").convert("RGBA")
                made.alpha_composite(door.crop((0, 12, 64, 94)), (k * 68 + 2, row * 84 + 1))
        made = made.resize((made.width * LARGER, made.height * LARGER), Image.Resampling.NEAREST)
        made.convert("RGB").save(options.out / f"4-the-door-{light}.png", optimize=True)


if __name__ == "__main__":
    main()
