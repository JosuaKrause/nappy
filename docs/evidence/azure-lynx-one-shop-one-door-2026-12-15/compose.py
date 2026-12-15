"""Puts the pictures together from the renders of `fronts.py` and `rough.py`.

    uv run python compose.py [--renders DIR] [--out DIR]

Run from the repository root. The street, the people, the shadows and the ground are those of `sheet.py` in the folder
`sandy-penguin-the-corner-at-peoples-scale-2026-12-14`, run from there.
"""

import argparse
import importlib.util
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.dont_write_bytecode = True
FOLDER = Path(__file__).resolve().parent
CORNER = FOLDER.parent / "sandy-penguin-the-corner-at-peoples-scale-2026-12-14" / "sheet.py"
spec = importlib.util.spec_from_file_location("corner_sheet", CORNER)
sheet = importlib.util.module_from_spec(spec)
spec.loader.exec_module(sheet)
kit, base, TILE, ZOOM = sheet.kit, sheet.base, sheet.TILE, sheet.ZOOM

FOOT = 14  # the rows of sidewalk under a front in its render
MARGIN, WORDS = 16, 40


def opened(folder, name):
    return Image.open(folder / f"{name}.png").convert("RGBA")


def larger(picture, times):
    return picture.resize((picture.width * times, picture.height * times), kit.HARD)


def page(rows, path):
    """Rows of pictures, each picture with its words under it."""
    wide = max(sum(p.width for p, _w in row) + MARGIN * (len(row) - 1) for row in rows) + 2 * MARGIN
    high = MARGIN + sum(max(p.height for p, _w in row) + WORDS for row in rows)
    made = Image.new("RGB", (wide, high), kit.PAPER)
    pen, y = ImageDraw.Draw(made), MARGIN
    for row in rows:
        x, tall = MARGIN, max(p.height for p, _w in row)
        for picture, words in row:
            made.paste(picture.convert("RGB"), (x, y))
            kit.writer(22)(pen, (x + 2, y + picture.height + WORDS // 2), words, "lm")
            x += picture.width + MARGIN
        y += tall + WORDS
    kit.keep(made, path)


def ground(size):
    """The planned city's sidewalk, the house's shade on all that shows of it."""
    made, tile = Image.new("RGBA", size), opened(sheet.PARTS, "paving")
    for x in range(0, size[0], TILE):
        for y in range(size[1] - FOOT, size[1], TILE):
            kit.lay(made, tile, (x, y))
    made.alpha_composite(Image.new("RGBA", size, (0, 0, 0, round(sheet.SHADE * 255))))
    return made


def standing(renders, name):
    """A front on its piece of sidewalk, at the game's size."""
    front = opened(renders, name)
    made = ground(front.size)
    if (renders / f"{name}_glow.png").exists():
        made.alpha_composite(opened(renders, f"{name}_glow"))
    made.alpha_composite(front)
    return made


class Corner:
    """The piece of the planned corner with the bread shop and the house door, its two lower floors."""

    WALL, ROAD = 384, 448  # the rows the house and its sidewalk end on
    PIECE = (0, 258, 256, 500)
    DOOR = 224  # the middle of the house door
    BEFORE = 62  # the rows of sidewalk under this front's render, for the light that falls on them

    def __init__(self, renders, modelled):
        size = (384, 600)
        across = sheet.Band(self.WALL, self.ROAD, self.ROAD + 64, self.ROAD + 128)
        scene = sheet.ground(size, (0, 0), [], [across], sheet.PLANNED, sheet.PARTS)
        sheet.Shade(size).under([(-64, 0, 448, self.WALL)], (0, 0)).fall(scene)
        sheet.put(scene, "shops", (0, self.WALL))
        if modelled:
            for name in ("front_glow", "front"):
                made = opened(renders, name)
                kit.stand(scene, made, (0, self.WALL + self.BEFORE), (0, made.height))
        street = base.Street(scene, None)
        sheet.man(street, "father", (self.DOOR, self.WALL + 4), 6.0)
        street.stands((166, self.WALL + 36), "south")
        street.parent((62, self.WALL + 42), "east")
        scene = street.drawn()
        self.picture = scene.crop(tuple(v * ZOOM for v in self.PIECE))


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--renders", type=Path, default=FOLDER / "renders", help="what fronts.py and rough.py made")
    parser.add_argument("--out", type=Path, default=FOLDER, help="the folder the pictures go to")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    renders = options.renders
    for name in ("shop", "door"):
        small = larger(standing(renders, name), ZOOM)
        page(
            [
                [(opened(renders, f"{name}_fine"), "Eight times as large, finer than the game draws it.")],
                [(small, "As large as on the screen.")],
            ],
            options.out / f"{name}.png",
        )
    page(
        [
            [(larger(standing(renders, f"rough_{name}"), 4), "Rough"), (larger(standing(renders, name), 4), "New")]
            for name in ("shop", "door")
        ],
        options.out / "rough-and-new.png",
    )
    page(
        [[(Corner(renders, False).picture, "Rough"), (Corner(renders, True).picture, "New")]],
        options.out / "on-the-street.png",
    )


if __name__ == "__main__":
    main()
