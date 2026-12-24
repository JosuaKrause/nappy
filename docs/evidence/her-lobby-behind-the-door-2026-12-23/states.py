"""Lays the four states of her door side by side, lit and with the power out.

    uv run python states.py --doors art/illustrated/house-fronts --out FOLDER

Each picture is three times as large as on the screen of the game, in hard pixels, on a wall of one color.
"""

import argparse
from pathlib import Path

from PIL import Image

STATES = ("shut", "open", "sealed", "sealed_open")
WALL, LARGER = {"": "#75604f", "_dark": "#4d4640"}, 6


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    for name in ("doors", "out"):
        parser.add_argument(f"--{name}", type=Path, required=True)
    options = parser.parse_args()
    for light, end in (("lit", ""), ("power-out", "_dark")):
        made = Image.new("RGBA", (4 * 68, 84), WALL[end])
        for k, state in enumerate(STATES):
            door = Image.open(options.doors / f"her_door_{state}{end}.png").convert("RGBA")
            made.alpha_composite(door.crop((0, 12, 64, 94)), (k * 68 + 2, 1))
        made = made.resize((made.width * LARGER, made.height * LARGER), Image.Resampling.NEAREST)
        made.convert("RGB").save(options.out / f"the-door-{light}.png", optimize=True)


if __name__ == "__main__":
    main()
