"""Puts the same places in the city side by side, with the vehicles at three sizes and the streets at three widths.

    uv run python places.py --houses DIR --out DIR [--only NAME]

Run from the repository root. The vehicles at their sizes, and the composer that stands them on a street, are those of
`how-big-the-vehicles-are-2026-12-14`, which is run from its folder; `--houses` is the folder its README makes.
`people/` has the parent and the stroller modelled in Blender. A scene is put together at two pixels for each pixel of
a picture, the size on screen, and is never enlarged or made smaller. A letter over a picture is one choice, a size of
the vehicles with a width of the street, and is the same choice on every page.
"""

import argparse
import importlib.util
from pathlib import Path

from PIL import Image, ImageDraw

FOLDER = Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location(
    "sizes_compose", FOLDER.parent / "how-big-the-vehicles-are-2026-12-14" / "compose.py"
)
base = importlib.util.module_from_spec(spec)
spec.loader.exec_module(base)
police, kit, TILE, ZOOM, OTHER_COAT = base.police, base.kit, base.TILE, base.ZOOM, base.OTHER_COAT

SIZES = {"1.00": "Vehicles as today", "1.25": "A quarter larger", "1.90": "True size beside people"}
# The sidewalk and the lane, in pixels, and what that is in words.
STREETS = {
    "today": (64, 32, "Street as today: a sidewalk for three people side by side"),
    "road": (64, 64, "Road twice as wide, sidewalk as today"),
    "both": (96, 64, "Road twice as wide, and a sidewalk for five people side by side"),
}
LETTERS = {
    (street, size): "ABCDEFGHI"[3 * row + column]
    for row, street in enumerate(STREETS)
    for column, size in enumerate(SIZES)
}
# Where the stroller stands before the parent, and how far under their ground point the pictures of both end, as
# `PushingFigure` has them on the branch that brings the modelled parents into the game.
AHEAD = {"east": (28.0, 0.0), "south": (0.0, 12.0), "west": (-28.0, 0.0), "north": (0.0, -12.0)}
UNDER_PARENT, UNDER_STROLLER = 6.0, 7.0


def parent(scene, at, way):
    """The modelled mother pushing the stroller."""
    here = (at[0] + AHEAD[way][0], at[1] + AHEAD[way][1])
    kit.oval(scene, at, kit.HIS_SHADOW)
    kit.oval(scene, here, kit.STROLLER_SHADOW)
    drawings = [("mother", at, UNDER_PARENT), ("stroller", here, UNDER_STROLLER)]
    for name, foot, under in drawings[::-1] if way == "north" else drawings:
        made = Image.open(FOLDER / "people" / f"{name}_{way}.png").convert("RGBA")
        kit.stand(scene, made, (foot[0], foot[1] + under), (made.width / 2, made.height))


base.parent = parent


class Widths(base.Widths):
    """A street with a house of two tiles on its far side, roof over wall, so that a truck has room."""

    def __init__(self, sidewalk, lane, house=2 * TILE):
        super().__init__(sidewalk, lane)
        more = house - self.house
        for name in ("house", "curb", "middle", "far_curb", "far_house", "whole"):
            setattr(self, name, getattr(self, name) + more)
        self.lanes = tuple(v + more for v in self.lanes)


def house_row(made, houses, columns, doors=()):
    """The house on the far side of a street that runs across, its doors at the columns named."""
    foot = made.widths.house
    for column in range(columns):
        x = column * TILE
        kit.stand(made.scene, base.house_tile(houses, "roof", base.ROOFS), (x, foot - 2 * TILE), (0, 0))
        kit.stand(made.scene, base.house_tile(houses, "wall", base.BRICK), (x, foot - TILE), (0, 0))
        kit.stand(made.scene, base.house_tile(houses, "wall_base"), (x, foot - TILE), (0, 0))
        if column in doors:
            kit.stand(made.scene, base.house_tile(houses, "entrance_door"), (x + 16, foot), (16, 32))


def across(houses, widths, columns, doors=()):
    """A street from west to east: the house's roof and wall, the street, and the roofs of the near side."""
    made = base.Street(base.paved(widths.bands("sn", "sn"), columns * TILE, True), widths)
    house_row(made, houses, columns, doors)
    for column in range(columns):
        for name, paint in (("roof", base.ROOFS), ("roof_edge_n", None)):
            kit.stand(made.scene, base.house_tile(houses, name, paint), (column * TILE, widths.far_house), (0, 0))
    return made


# ------------------------------------------------------------------------------------ the places ---


def delivery(models, houses, street, size):
    """The delivery truck at the curb, the parent coming along the sidewalk toward it, a car in each lane."""
    widths = Widths(*STREETS[street][:2])
    truck, car = (base.Vehicle(models, size, name) for name in ("delivery_truck", "car"))
    made = across(houses, widths, 8, doors=(5,))
    spot = base.parked_there(made, truck, "north", 138, "west")
    made.parent((26, widths.house + 24), "east")
    made.stands((spot[0] + base.MEASURES["delivery_truck"]["rear"] * truck.size + 13, spot[1] + 3), "west")
    base.drives(made, car, 0, 66, "west", police.GREEN)
    base.drives(made, car, 1, 178, "east", police.BROWN)
    made.walks((66, widths.far_curb + 32), "east", 1, OTHER_COAT)
    made.walks((104, widths.far_curb + 44), "west", 5)
    return made.drawn()


PLACES = {"one-place-every-size": delivery}


# ------------------------------------------------------------------------------------- the pages ---


def grid(models, houses, place, streets=tuple(STREETS), sizes=tuple(SIZES)):
    """One place at each size of the vehicles, side by side, and at each width of the street, one under the other."""
    rows = [[PLACES[place](models, houses, street, size) for size in sizes] for street in streets]
    gap, top, head = 14, 48, 42
    wide = rows[0][0].width
    page = Image.new(
        "RGB", (len(sizes) * (wide + gap) + gap, top + sum(head + r[0].height + gap for r in rows)), kit.PAPER
    )
    pen = ImageDraw.Draw(page)
    for column, size in enumerate(sizes):
        kit.writer(34)(pen, (gap + column * (wide + gap) + wide // 2, 6), SIZES[size], "ma")
    y = top
    for street, row in zip(streets, rows, strict=True):
        kit.writer(28, kit.SOFT)(pen, (gap, y + 4), STREETS[street][2])
        for column, (size, made) in enumerate(zip(sizes, row, strict=True)):
            x = gap + column * (wide + gap)
            page.paste(made.convert("RGB"), (x, y + head))
            pen.rectangle((x, y + head, x + 45, y + head + 45), kit.PAPER)
            kit.writer(38)(pen, (x + 22, y + head + 22), LETTERS[street, size], "mm")
        y += head + row[0].height + gap
    return page


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--models", type=Path, default=base.FOLDER / "models", help="the vehicles at their sizes")
    parser.add_argument("--houses", type=Path, required=True, help="the building tiles at 1x")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--only", choices=PLACES, help="one place alone")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    for place in [options.only] if options.only else PLACES:
        kit.keep(grid(options.models, options.houses, place), options.out / f"{place}.png")


if __name__ == "__main__":
    main()
