"""Puts the caged windows in their four colorings beside plain barred windows, and on a house front each.

    uv run python ways_sheet.py --ways DIR [--out DIR]

Run from the root of the repository. `--ways` is the folder `ways.py` rendered into; the coloring that is installed is
read from `art/illustrated/house-fronts/`, as is every part a coloring does not change. It writes `bars-four-ways.png`,
each cage in each coloring on three walls, three times as large and at the game's size, and `bars-four-ways-fronts.png`,
a house front of five bays in each coloring, twice as large and at the game's size. Nothing is a capture of the game.
"""

import argparse
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))

import sheet  # noqa: E402

HERE = Path(__file__).resolve().parent
BAY, TALL = sheet.BAY, 70  # a window's piece of wall
WALLS = (sheet.RED, sheet.YELLOW, sheet.BROWN)  # red, sand and brown brick
# Each coloring: the folder of `ways.py` it is read from, its two lines of heading, and the plain barred windows that
# stand west and east of the cage.
WAYS = (
    (None, "A: as installed", "Gray bars, white machine.", ("window_dark_cat_bars", None)),
    ("b", "B: weathered machine", "Gray bars, darker machine.", ("window_dark_cat_bars", None)),
    ("c", "C: black cages", "Black cage bars, white machine; other bars stay gray.", ("window_dark_cat_bars", None)),
    ("d", "D: black bars everywhere", "Cages and barred windows black (dark and lit shown).",
     ("window_dark_cat_bars", "window_lit_lamp_bars")),
)  # fmt: skip


def windows(parts, kind, color, plain, times):
    """A plain barred window, the caged one of `kind`, and a second plain one where `plain` has it, on one wall."""
    names = [plain[0], f"window_dark_cooler_{kind}", *([plain[1]] if plain[1] else [])]
    brick = sheet.tinted(parts.picture("bricks"), color)
    wall = Image.new("RGBA", (len(names) * BAY, TALL))
    for x in range(0, wall.width, brick.width):
        sheet.lay(wall, brick.crop((0, 0, min(brick.width, wall.width - x), TALL)), x, 0)
    for bay, name in enumerate(names):
        sheet.lay(wall, parts.picture(name), bay * BAY, 0)
    return wall.resize((wall.width * times, wall.height * times), Image.Resampling.NEAREST).convert("RGB")


def grid(colorings):
    """The cages in rows and the colorings in columns: each wall three times as large, and beside it at its size."""
    head, font = ImageFont.load_default(size=20), ImageFont.load_default(size=15)
    wide = [(3 * BAY if plain[1] else 2 * BAY) * 4 + 8 for _f, _t, _l, plain in WAYS]
    high = len(WALLS) * (3 * TALL + 8)
    made = Image.new("RGB", (sum(wide) + 28 * len(wide), 62 + len(sheet.KINDS) * (high + 34)), sheet.PAPER)
    draw = ImageDraw.Draw(made)
    for column, (parts, (_folder, title, line, plain)) in enumerate(zip(colorings, WAYS, strict=True)):
        x = 16 + sum(wide[:column]) + 28 * column
        draw.text((x, 8), title, fill=sheet.INK, font=head)
        draw.text((x, 36), line, fill=sheet.INK, font=font)
        for row, (kind, name) in enumerate(sheet.KINDS):
            y = 62 + row * (high + 34)
            draw.text((x, y + 6), name[0].upper() + name[1:], fill=sheet.INK, font=font)
            for n, color in enumerate(WALLS):
                large, small = (windows(parts, kind, color, plain, times) for times in (3, 1))
                made.paste(large, (x, y + 28 + n * (3 * TALL + 8)))
                made.paste(small, (x + large.width + 8, y + 28 + n * (3 * TALL + 8)))
    return made


def house(parts):
    """A front of five bays: the three cages, a dark barred window and a lit one between them."""
    bays = [
        sheet.cooled("box", upper=("dark", None)),
        ("window_lit_lamp_bars", "window_dark_plant", "window_lit_kitchen"),
        sheet.cooled("mesh", upper=(None, None)),
        ("window_dark_cat_bars", "window_lit_books", "window_dark_drawn"),
        sheet.cooled("belly", upper=(None, None)),
    ]
    return sheet.front(parts, sheet.RED, bays, [])


def fronts(colorings):
    """Each coloring's house front, twice as large over the same at the game's size."""
    head = ImageFont.load_default(size=20)
    pictures = [house(parts) for parts in colorings]
    wide, high = pictures[0].size
    made = Image.new("RGB", (len(pictures) * (2 * wide + 24) + 8, 40 + 3 * high + 24), sheet.PAPER)
    draw = ImageDraw.Draw(made)
    for column, (picture, (_folder, title, _line, _plain)) in enumerate(zip(pictures, WAYS, strict=True)):
        x = 16 + column * (2 * wide + 24)
        draw.text((x, 8), title, fill=sheet.INK, font=head)
        large = picture.resize((2 * wide, 2 * high), Image.Resampling.NEAREST)
        made.paste(large.convert("RGB"), (x, 40))
        made.paste(picture.convert("RGB"), (x, 40 + large.height + 12))
    return made


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--ways", type=Path, required=True, help="the folder `ways.py` rendered into")
    parser.add_argument("--out", type=Path, default=HERE, help="the folder the sheets go to")
    options = parser.parse_args()
    colorings = [sheet.Parts(options.ways / folder if folder else None) for folder, *_rest in WAYS]
    options.out.mkdir(parents=True, exist_ok=True)
    grid(colorings).save(options.out / "bars-four-ways.png", optimize=True)
    fronts(colorings).save(options.out / "bars-four-ways-fronts.png", optimize=True)


if __name__ == "__main__":
    main()
