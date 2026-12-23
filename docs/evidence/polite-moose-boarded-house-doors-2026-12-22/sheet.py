"""Lays the boarded house doors on a wall at the game's size and four times enlarged in hard pixels: each whole door
above the same one boarded up, then with one sheet on it and with two, and beside them a window boarded up.

    uv run --with pillow python docs/evidence/polite-moose-boarded-house-doors-2026-12-22/sheet.py --doors DIR --out FILE

DIR has the boarded doors, `boarded.py`'s or `art/illustrated/house-fronts` itself, which has the rest.
"""

import argparse
from pathlib import Path

from PIL import Image

PICTURES = Path(__file__).resolve().parents[3] / "art/illustrated/house-fronts"
BAY, TALL, TIMES = 64, 100, 4
BRICK = (150, 92, 74)
# The ground points of a door, a window and a sheet on their pictures (`places.json`), and where the sheets hang.
DOOR, WINDOW, SHEET = (0, 84), (0, 66), (16, 54)
ON_A_DOOR, LOWER, UPPER = 5, 21, -1


def tile(parts):
    """A bay of wall with `parts` on it, each a picture, its ground point and where that lies in the bay."""
    wall = Image.new("RGBA", (BAY, TALL), (*BRICK, 255))
    for picture, foot, (x, y) in parts:
        wall.alpha_composite(picture, (max(0, x - foot[0]), max(0, TALL - 12 + y - foot[1])))
    return wall


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--doors", type=Path, default=PICTURES, help="the folder with the boarded doors")
    parser.add_argument("--out", type=Path, required=True, help="the picture to write")
    options = parser.parse_args()

    def of(name, folder=PICTURES):
        return Image.open(folder / f"{name}.png").convert("RGBA")

    rules, leader = of("poster_rules"), of("poster_leader")
    columns = []
    for which in ("green", "black", "blue", "steel"):
        shut = (of(f"door_{which}_boarded", options.doors), DOOR, (0, 0))
        columns.append(
            [
                tile([(of(f"door_{which}"), DOOR, (0, 0))]),
                tile([shut]),
                tile([shut, (rules, SHEET, (32, ON_A_DOOR))]),
                tile([shut, (leader, SHEET, (32, LOWER)), (leader, SHEET, (32, UPPER))]),
            ]
        )
    given_up = (of("window_boarded_bars"), WINDOW, (0, 0))
    columns.append(
        [
            tile([(of("window_dark_plant_bars"), WINDOW, (0, 0))]),
            tile([given_up]),
            tile([given_up, (rules, SHEET, (32, 0))]),
            tile([given_up]),
        ]
    )
    sheet = Image.new("RGBA", (BAY * len(columns), TALL * 4))
    for x, column in enumerate(columns):
        for y, wall in enumerate(column):
            sheet.paste(wall, (x * BAY, y * TALL))
    whole = Image.new("RGB", (sheet.width * (TIMES + 1) + 16, sheet.height * TIMES), (40, 40, 44))
    whole.paste(sheet.convert("RGB"), (0, 0))
    whole.paste(sheet.convert("RGB").resize((sheet.width * TIMES, sheet.height * TIMES), 0), (sheet.width + 16, 0))
    whole.save(options.out, optimize=True)


if __name__ == "__main__":
    main()
