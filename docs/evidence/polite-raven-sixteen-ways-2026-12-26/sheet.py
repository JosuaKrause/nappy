"""Lays the game's pictures of one parent and the stroller together in all sixteen ways, as the game draws them.

    uv run python sheet.py --parent mother|father --out sheet.webp [--ways WAY ...] [--times N]

Run from the repository root. Two blocks of eight ways, from east round by south, and in each a row standing, two of the
walk and two of the run; or only the named ways. The stroller's places are read from `PushingFigure.STROLLER_PLACES`.
"""

import argparse
import re
import sys
from pathlib import Path

from PIL import Image

sys.dont_write_bytecode = True
sys.path.insert(0, "tools")
from evidence_picture import save_still  # noqa: E402

PICTURES = Path("art/illustrated")
ROWS = (("stand_{}", 0), ("walk_{}_4", 1), ("walk_{}_20", 2), ("run_{}_2", 1), ("run_{}_6", 0))
CELL = (84, 64)
STREET = (139, 132, 120, 255)


def ways():
    named = re.search(r"const WAYS.*?= \[(.*?)\]", Path("src/visuals/sixteen_direction.gd").read_text(), re.S)
    placed = re.search(r"const STROLLER_PLACES.*?= \[(.*?)\]", Path("src/player/pushing_figure.gd").read_text(), re.S)
    assert named and placed
    places = [(int(float(x)), int(float(y))) for x, y in re.findall(r"Vector2\((\S+), (\S+)\)", placed[1])]
    return dict(zip(re.findall(r'"(.*?)"', named[1]), places, strict=True))


def pair(parent, way, place, pose, wheels):
    """Parent and stroller on one ground, the farther drawn first."""
    made = Image.new("RGBA", CELL, STREET)
    ground = CELL[0] // 2 - place[0] // 2, 50 - place[1] // 2
    rolled = way if wheels == 0 or way in ("south", "north") else f"{way}_{wheels}"
    parts = [
        (PICTURES / parent / f"{pose.format(way)}.png", ground, 6),
        (PICTURES / "stroller" / f"{rolled}.png", (ground[0] + place[0], ground[1] + place[1]), 7),
    ]
    for path, at, below in reversed(parts) if place[1] < -2 else parts:
        picture = Image.open(path).convert("RGBA")
        made.alpha_composite(picture, (at[0] - picture.width // 2, at[1] + below - picture.height))
    return made


def main():
    parser = argparse.ArgumentParser(
        prog="sheet.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--parent", choices=("mother", "father"), required=True)
    parser.add_argument("--out", type=Path, required=True, help="the WebP to write")
    parser.add_argument("--ways", nargs="+", help="these ways alone, in one block")
    parser.add_argument("--times", type=int, default=2, help="how often each pixel is enlarged (2)")
    options = parser.parse_args()
    places = ways()
    shown = options.ways or list(places)
    blocks = [shown[at : at + 8] for at in range(0, len(shown), 8)]
    sheet = Image.new("RGBA", (CELL[0] * len(blocks[0]), CELL[1] * len(ROWS) * len(blocks)), STREET)
    for block, columns in enumerate(blocks):
        for column, way in enumerate(columns):
            for row, (pose, wheels) in enumerate(ROWS):
                at = (CELL[0] * column, CELL[1] * (block * len(ROWS) + row))
                sheet.paste(pair(options.parent, way, places[way], pose, wheels), at)
    size = (sheet.width * options.times, sheet.height * options.times)
    save_still(sheet.convert("RGB").resize(size, Image.Resampling.NEAREST), options.out)


if __name__ == "__main__":
    main()
