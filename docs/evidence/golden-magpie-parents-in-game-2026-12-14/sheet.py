"""Lays the game's own pictures of the parents and the stroller together as the game draws them.

    uv run python sheet.py --out sheet.png

Run from the repository root. A block of rows for each parent: standing, two pictures of the walk and two of the
run, each in the eight directions from east round by south. Enlarged three times in hard pixels.
"""

import argparse
import json
from pathlib import Path

from pictures import SEEN_FROM_AN_END as ENDS
from pictures import rolled
from PIL import Image

PICTURES = Path("art/illustrated")
ROWS = [("stand_{}", 0), ("walk_{}_1", 1), ("walk_{}_5", 2), ("run_{}_2", 1), ("run_{}_6", 0)]
CELL = (84, 66)
TIMES = 3


def main():
    parser = argparse.ArgumentParser(
        prog="sheet.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the PNG to write")
    options = parser.parse_args()
    places = json.loads((Path(__file__).resolve().parent / "pictures.json").read_text())["stroller's place"]
    parents = ("mother", "father")
    sheet = Image.new("RGBA", (CELL[0] * len(places), CELL[1] * len(ROWS) * len(parents)), (139, 132, 120, 255))
    for block, parent in enumerate(parents):
        for row, (name, wheels) in enumerate(ROWS):
            for column, (way, place) in enumerate(places.items()):
                figure = Image.open(PICTURES / parent / f"{name.format(way)}.png")
                stroller = Image.open(PICTURES / "stroller" / f"{list(rolled(way))[-1 if way in ENDS else wheels]}.png")
                ground = (
                    CELL[0] * column + CELL[0] // 2 - place[0] // 2,
                    CELL[1] * (block * len(ROWS) + row) + 52 - place[1] // 2,
                )
                parts = [(figure, ground, 6), (stroller, (ground[0] + place[0], ground[1] + place[1]), 7)]
                for picture, at, below in reversed(parts) if "north" in way else parts:
                    sheet.alpha_composite(picture, (at[0] - picture.width // 2, at[1] + below - picture.height))
    sheet.resize((sheet.width * TIMES, sheet.height * TIMES), Image.Resampling.NEAREST).save(options.out, optimize=True)


if __name__ == "__main__":
    main()
