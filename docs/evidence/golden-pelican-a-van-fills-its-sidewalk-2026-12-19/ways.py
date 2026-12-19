"""Puts one junction together in each way a parked van could fill its sidewalk, with all else the same.

    uv run python ways.py [--out DIR] [--only NAME ...]

Run from the repository root. The fronts are those of `azure-lynx-all-the-fronts-2026-12-19`, the streets' tiles, the
people and the vehicles as they are planned those of `sandy-penguin-the-corner-at-peoples-scale-2026-12-14` and the
folders it loads; `models/` beside this file has the vehicles `deeper.py` made. A picture is put together at two pixels
for each pixel of the game, the size on screen.
"""

import argparse
import importlib.util
import sys
from dataclasses import dataclass
from pathlib import Path

from PIL import Image, ImageDraw

sys.dont_write_bytecode = True
FOLDER = Path(__file__).resolve().parent
FRONTS = FOLDER.parent / "azure-lynx-all-the-fronts-2026-12-19"
spec = importlib.util.spec_from_file_location("fronts_sheets", FRONTS / "sheets.py")
fronts = importlib.util.module_from_spec(spec)
spec.loader.exec_module(fronts)
sheet, kit, TILE, ZOOM = fronts.sheet, fronts.kit, fronts.TILE, fronts.ZOOM
base, police = sheet.base, sheet.police

SIZE = (640, 480)
LINE = 208  # where the houses end and the street running across begins
UP = sheet.Band(320, 384, 480, 544)  # the street running up
PARTS = fronts.Parts(FRONTS / "renders", None)


@dataclass(frozen=True)
class Way:
    """One way: the widths of the street running across, and which vehicles stand on it."""

    words: str
    walk: int = 64
    road: int = 64
    deep: bool = False

    @property
    def across(self):
        road, far = LINE + self.walk, LINE + self.walk + self.road
        return sheet.Band(LINE, road, far, far + self.walk)

    @property
    def lanes(self):
        return self.across.road + self.road // 4, self.across.road + 3 * self.road // 4

    def vehicle(self, name):
        return base.Vehicle((FOLDER if self.deep else base.FOLDER) / "models", sheet.REAL, name)


WAYS = {
    "0-as-planned": Way("0   As planned now"),
    "c-one-scale": Way("C   Vans and cars drawn deeper, every road equally wide", road=96, deep=True),
}


# ---------------------------------------------------------------------------------- the ground ---


def tile(name):
    made = Image.open(sheet.PARTS / f"{name}.png").convert("RGBA")
    return made


def fill(made, what, box, origin=None):
    """Lays a tile over a box, its corner at `origin` or at the box's own."""
    piece, (x0, y0, x1, y1) = tile(what) if isinstance(what, str) else what, box
    ox, oy = origin or (x0, y0)
    part = Image.new("RGBA", (x1 - x0, y1 - y0))
    for x in range((ox - x0) % TILE - TILE, part.width, TILE):
        for y in range((oy - y0) % TILE - TILE, part.height, TILE):
            kit.lay(part, piece, (x, y))
    made.paste(part, (x0, y0))


def ground(way):
    """The two streets and their junction. A sidewalk of a tile and a half has half a tile of paving and its curb."""
    made = Image.new("RGBA", SIZE)
    (wide, high), up, down = SIZE, UP, way.across
    fill(made, "paving", (0, 0, wide, high), (0, LINE))
    fill(made, "curb_e", (up.road - TILE, 0, up.road, high), (up.road, LINE))
    fill(made, "curb_w", (up.far_walk, 0, up.far_walk + TILE, high), (up.far_walk, LINE))
    fill(made, "road", (up.road, 0, up.far_walk, high), (up.road, LINE))
    fill(made, "road_line_middle", (up.road + TILE, 0, up.road + 2 * TILE, high), (up.road, LINE))
    fill(made, "paving", (0, down.begins, wide, down.road), (0, down.road))
    fill(made, "paving", (0, down.far_walk, wide, down.ends), (0, down.far_walk))
    fill(made, "curb_s", (0, down.road - TILE, wide, down.road))
    fill(made, "curb_n", (0, down.far_walk, wide, down.far_walk + TILE))
    fill(made, "road", (0, down.road, wide, down.far_walk))
    if way.road == 3 * TILE:
        line = tile("road_line_middle").transpose(Image.Transpose.ROTATE_90)
        fill(made, line, (0, down.road + TILE, wide, down.road + 2 * TILE))
    else:
        fill(made, "road_line_s", (0, down.road, wide, down.road + TILE))
        fill(made, "road_line_n", (0, down.road + TILE, wide, down.far_walk))
    for x0, x1 in ((up.begins, up.road), (up.far_walk, up.ends)):  # the box: its corners, its crosswalks, its middle
        fill(made, "crosswalk_across", (x0, down.road, x1, down.far_walk))
        fill(made, "paving", (x0, down.begins, x1, down.road), (x0, down.road))
        fill(made, "paving", (x0, down.far_walk, x1, down.ends))
    for y0, y1 in ((down.begins, down.road), (down.far_walk, down.ends)):
        fill(made, "crosswalk_up", (up.road, y0, up.far_walk, y1))
    fill(made, "road", (up.road, down.road, up.far_walk, down.far_walk))
    scene = made.resize((wide * ZOOM, high * ZOOM), kit.HARD)
    lots = [(-TILE, -TILE, up.begins, LINE), (up.ends, -TILE, wide + TILE, LINE)]
    lots += [(-TILE, down.ends, up.begins, high + TILE), (up.ends, down.ends, wide + TILE, high + TILE)]
    sheet.Shade(SIZE).under(lots, (0, LINE % TILE)).fall(scene)
    return scene


def houses(scene):
    """The fronts north of the street running across: a bread shop with its door, house doors, and a cafe."""
    west = fronts.House(PARTS, 5, 3, "straw")
    west.row("lit_bars door_green shop_bread - dark_flowers")
    west.row("lit_lamp dark_plant dark_drawn lit_books dark_cooler", 1)
    west.row("dark_cat lit_kitchen dark_plant dark_drawn lit_blind", 2)
    east = fronts.House(PARTS, 5, 3, "clay")
    east.row("door_blue shop_cafe - dark_bars lit_flowers")
    east.row("dark_plant lit_kitchen dark_cat dark_flowers lit_lamp", 1).row(
        "lit_books dark_drawn lit_lamp lit_blind dark_drawn", 2
    )
    for house, x in ((west, 0), (east, UP.ends)):
        over = fronts.roof(house.wide)
        kit.stand(scene, over, (x, LINE - house.high), (0, over.height))
        house.stand(scene, (x, LINE))


def southern_roofs(scene, way):
    for x in (0, UP.ends):
        made = fronts.roof(320)
        kit.stand(scene, made, (x, way.across.ends), (0, 0))


# ------------------------------------------------------------------------------- who is there ---


def filled(way):
    scene, down = ground(way), way.across
    houses(scene)
    street = base.Street(scene, None)
    car, van = way.vehicle("car"), way.vehicle("delivery_van")
    near, far = down.begins + way.walk // 2, down.far_walk + way.walk // 2
    street.vehicle(van, (210, near), "west")
    street.vehicle(van, (UP.begins + 32, 112), "north")
    street.vehicle(car, (58, way.lanes[0]), "west", police.GREEN)
    street.vehicle(car, (118, way.lanes[1]), "east", police.BROWN)
    street.vehicle(car, (UP.road + 72, 108), "north", police.GREY)
    fronts.parent(street, (76, near + way.walk // 4 - 4), 2)
    street.walks((46, near - way.walk // 4 + 2), "west", 5, sheet.places.OTHER_COAT)
    street.stands((270, near + 4), "west")
    street.walks((UP.begins + 32, 198), "north", 2)
    street.walks((UP.far_walk + 34, 120), "south", 1, sheet.places.OTHER_COAT)
    street.walks((250, far + 6), "east", 3)
    scene = street.drawn()
    southern_roofs(scene, way)
    return scene


# --------------------------------------------------------------------------------- the pages ---


def page(rows, path):
    """Pictures one under the other, each under its words, large enough for a phone."""
    margin, head = 20, 66
    made = Image.new(
        "RGB", (rows[0][0].width + 2 * margin, margin + sum(s.height + head for s, _w in rows)), kit.PAPER
    )
    pen, y = ImageDraw.Draw(made), 0
    for scene, words in rows:
        kit.writer(36)(pen, (margin + 2, y + head // 2 + 4), words, "lm")
        made.paste(scene.convert("RGB"), (margin, y + head))
        y += scene.height + head
    kit.keep(made, path)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, default=FOLDER, help="the folder the pictures go to")
    options = parser.parse_args()
    page([(filled(way), way.words) for way in WAYS.values()], options.out / "0-and-c.png")


if __name__ == "__main__":
    main()
