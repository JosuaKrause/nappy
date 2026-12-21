"""Draws houses that are deep enough to live in, and the blocks they need.

    uv run python deeper.py --today DIR [--out DIR] [--only NAME ...]

Run from the repository root. `--today` holds the game's drawings of today as `tools/svg-preview.sh --scale 1` writes them
(the README has the command). Every part is that of `sandy-penguin-the-ground-2026-12-19` and the folders its `town.py`
names, and the ground of a block of any depth is that of `curly-marmot-blocks-less-deep-2026-12-21`; both are run from there
and changed in nothing. No picture is ever scaled.
"""

import argparse
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.dont_write_bytecode = True
FOLDER = Path(__file__).resolve().parent
sys.path.insert(0, str(FOLDER.parent / "curly-marmot-blocks-less-deep-2026-12-21"))

import less_deep  # noqa: E402
from less_deep import GROUND, sheets, town  # noqa: E402
from town import BAY, EAST, SOUTH, TILE, fronts, kit  # noqa: E402

ROW_M, CAP_ROWS = 25 * 0.6428, 7.04  # rows a metre of ground takes, and rows of a roof that are its raised far edge
WALL_M = 0.3  # an outer wall, taken from the two sides


def metres(roof):
    """How deep the house under a roof of so many rows is, from the outside of one wall to that of the other: the model of
    the far edge (`roof.py` of `quiet-gecko-roofs-and-water-tower-2026-12-19`) stands 7 rows higher than the wall's head."""
    return (roof - CAP_ROWS) / ROW_M


class Town(less_deep.Town):
    """The four blocks round a crossing, `deep` pixels from north to south. `over` is how far her roof goes on past her lot,
    over the sidewalk behind it."""

    def __init__(self, parts, renders, deep, over=0):
        super().__init__(parts, renders, deep)
        self.over = over

    def her_home(self, view):
        parts, deep = self.parts, self.deep
        hers = fronts.House(parts.fronts, 5, 3, "clay").row("lit_lamp dark_plant her_door_shut dark_drawn dark_flowers")
        hers.row("dark_plant lit_kitchen dark_drawn dark_flowers lit_lamp", 1)
        hers.row("lit_books dark_cat dark_plant lit_blind dark_drawn", 2)
        roof = deep - 64 - hers.high
        things = [("chimney", 60, 48), ("skylight_long", 220, 40)]
        if roof >= 128:  # the chimney stays at the front, the skylight over the stairs goes to the middle
            things = [("chimney", 60, 60), ("skylight_long", 220, roof // 2 + 14)]
        view.houses(parts, 0, (hers, EAST, 64, deep + self.over, [(n, x, y + self.over) for n, x, y in things]))
        for name, x in (("her_garden_west", EAST), ("her_garden_east", EAST + 3 * BAY)):
            view.stand(parts.fronts.part(name), (x, 0), parts.fronts.table[name]["foot"])
        view.cast(parts.fronts.table["shadow"], EAST, 0, town.HER_FRONT)


class Alone(Town):
    """Her home alone on its block, with somebody walking as near behind it as the wall lets her."""

    def build(self, view):
        view.opens((0, -1), (128, self.deep - 64, 192, self.deep))
        view.shade((EAST, self.north, 608, -64), but=town.HER_FRONT)
        self.her_home(view)

    def furnish(self, view):
        view.tree("street_acacia", 590, 57)

    def plant(self, view):
        pass

    def fill(self, view):
        view.her(EAST + 190, self.north - 14)  # `Tuning.PLAYER_BODY_RADIUS`


def sheet(rows, path, foot=None):
    """Pictures in rows, each with its words under it, the first line larger. The pictures of a row stand on one line."""
    gap, line = 24, 34
    high = [max(p.height for p, _w in row) + line * max(len(w) for _p, w in row) + 18 for row in rows]
    wide = max(sum(p.width + gap for p, _w in row) for row in rows) + gap
    made = Image.new("RGB", (wide, sum(high) + gap * (len(rows) + 1) + (line * len(foot) if foot else 0)), kit.PAPER)
    pen, y = ImageDraw.Draw(made), gap
    for row, tall in zip(rows, high, strict=True):
        x, base = gap, y + max(p.height for p, _w in row)
        for picture, words in row:
            made.paste(picture.convert("RGB"), (x, base - picture.height))
            for k, text in enumerate(words):
                kit.writer(28 if k == 0 else 23)(pen, (x + 2, base + 24 + line * k), text, "lm")
            x += picture.width + gap
        y += tall + gap
    for k, text in enumerate(foot or ()):
        kit.writer(23)(pen, (gap + 2, y + line * k), text, "lm")
    kit.keep(made, path)


def home(parts, out):
    row = []
    for letter, roof, over, holds in (
        ("A", 64, 0, "One room and no hallway."),
        ("B", 96, 0, "A room and a hallway."),
        ("C", 128, 0, "A room, a hallway and a small room."),
        ("D", 160, 0, "A room to each side of a hallway."),
        ("E", 128, 16, "Her shoes and the wheels are behind the roof."),
        ("F", 128, 32, "Her legs and half the stroller are behind it."),
    ):
        deep = 64 + 192 + roof
        view = Alone(parts, GROUND / "renders", deep, over=over).view((264, -deep - 58), (368, deep + 130))
        view.her(364, 44)
        size = f"roof {roof}, block {deep // TILE} tiles ({deep})" + (", the new streets" if roof == 64 else "")
        if over:
            size = f"as C, and the roof goes on {over} over the sidewalk"
        row.append((view.drawn(), (f"{letter}. House {metres(roof + over):.1f} m deep", size, holds)))
    sheet([row[:3], row[3:]], out / "her-home-deeper.png")


PAGES = {"home": home}


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--today", type=Path, required=True, help="the game's drawings as svg-preview.sh writes them")
    parser.add_argument("--out", type=Path, default=FOLDER, help="the folder the pictures go to")
    parser.add_argument("--only", nargs="*", choices=PAGES, help="these pages alone")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    parts = town.Parts(options.today, GROUND / "renders")
    for name, build in PAGES.items():
        if options.only is None or name in options.only:
            build(parts, options.out)


if __name__ == "__main__":
    main()
