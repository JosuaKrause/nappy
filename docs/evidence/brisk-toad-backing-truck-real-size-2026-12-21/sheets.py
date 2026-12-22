"""Lays the truck that backs into a yard beside her and the mail truck, into a wall and into a gate on a street, seen
from behind, and in its eight directions.

    uv run python sheets.py --evidence DIR --parts DIR [--models DIR] [--out DIR] [--only SHEET]

Run from the repository root; the README makes the two folders. The streets, the vehicles and the people are drawn by
`crossing.py` of the mail truck's folder (brisk-toad) and the folders that loads. The truck's pictures are in `models/`.
The gate and the yard are drawn here and are a proposal: the game has neither. It prints where the truck stands, and
stops when its nose is over the middle of the road.
"""

import argparse
import json
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.dont_write_bytecode = True
FOLDER = Path(__file__).resolve().parent
sys.path.insert(0, str(FOLDER.parent / "brisk-toad-a-mail-truck-2026-12-19"))
import crossing  # noqa: E402

NEW, MAIL = "backing_truck", crossing.TRUCK
PEOPLE = Path("art/illustrated")
PAPER, INK = "#f2efe8", "#1c1b1a"
IN_THE_WALL = 32  # how much of the truck is behind the wall's line, in the game's pixels
# The street of `street.png`: how high it is, where the houses' fronts stand, the middle of the truck. It is the plain
# part of the mail truck's street running up, `PLAIN` rows of it, laid again and again: three of its yellow lines.
HIGH, LINE, SPOT, PLAIN, LEFT = 360, 500, 196, 144, 96
YARD = (SPOT - 38, SPOT + 34)  # the gate's two sides


class Streets(crossing.Streets):
    """The mail truck's streets, with this truck on them."""

    models = FOLDER

    def vehicle(self, name, parked=True):
        if name == NEW:
            return self.base.Vehicle(self.models / "models", "1.00", name)
        return super().vehicle(name, parked)


# --------------------------------------------------------------------------------- on a street ---


def roofs(streets, scene, x, top, foot):
    """The flat of a roof from one row to another, with its edge all round, as wide as the block."""
    if foot <= top:
        return
    one = streets.chosen.fronts.roof(320)
    zoom = streets.chosen.ZOOM
    big = one.resize((one.width * zoom, one.height * zoom), streets.kit.HARD)
    edge, high = 12 * zoom, (foot - top) * zoom
    made, at = Image.new("RGBA", (big.width, high)), edge
    made.paste(big.crop((0, 0, big.width, edge)), (0, 0))
    middle = big.crop((0, edge, big.width, big.height - edge))
    while at < high:
        made.paste(middle, (0, at))
        at += middle.height
    if top > 0:
        ImageDraw.Draw(made).line((0, 0, made.width, 0), "#332e33", zoom)
    scene.paste(made, (x * zoom, top * zoom))


def houses(streets, scene, parts, gate):
    """The houses on both sides, over whatever stands in their walls. With a gate, the west one is two, with the yard
    between them."""
    fronts, up = streets.chosen.fronts, streets.up
    for x, color, yard in ((0, "straw", gate), (up.ends, "clay", False)):
        south = fronts.House(parts, 5, 3, color)
        south.row("dark_plant door_green shop_bread - dark_flowers")
        south.row("lit_lamp dark_plant dark_drawn lit_books dark_cooler", 1)
        south.row("dark_cat lit_kitchen dark_plant dark_drawn lit_blind", 2)
        roofs(streets, scene, x, YARD[1] if yard else 0, LINE - south.high)
        south.stand(scene, (x, LINE))


def yard(streets, scene, parts):
    """The yard behind the gate: the back of the house north of it, its ground, and the gate's posts and leaf."""
    zoom, wall, (top, foot) = streets.chosen.ZOOM, streets.up.begins, YARD
    pen = ImageDraw.Draw(scene)

    def fill(x0, y0, x1, y1, code):
        pen.rectangle((x0 * zoom, y0 * zoom, x1 * zoom - 1, y1 * zoom - 1), code)

    fill(0, top, wall, foot, "#6d675f")
    for x in range(wall - 40, 0, -40):  # slabs of concrete
        fill(x, top, x + 1, foot, "#5d5851")
    fill(0, (top + foot) // 2, wall, (top + foot) // 2 + 1, "#5d5851")
    fill(0, top, wall, top + 10, "#565149")  # the wall's shade
    back = streets.chosen.fronts.House(parts, 5, 3, "straw", pipes="e")
    back.row("dark_drawn - dark_plant - -").row("dark_drawn lit_kitchen dark_cat - -", 1)
    back.row("lit_blind dark_drawn dark_plant - -", 2)
    roofs(streets, scene, 0, 0, top - back.high)
    back.stand(scene, (0, top))
    fill(wall - 3, top, wall, foot, "#4b4640")  # the rail the gate shuts on
    fill(wall - 2, top, wall - 1, foot, "#8d8f94")


def gate(streets, scene, north):
    """One side of the open gate: a leaf of steel bars swung in along the wall, and the post it hangs on."""
    zoom, wall = streets.chosen.ZOOM, streets.up.begins
    pen, row = ImageDraw.Draw(scene), YARD[0] + 2 if north else YARD[1] + 2

    def fill(x0, y0, x1, y1, code):
        pen.rectangle((x0 * zoom, y0 * zoom, x1 * zoom - 1, y1 * zoom - 1), code)

    if north:
        left, high = wall - 62, 44
        for x in range(left, wall - 8, 5):
            fill(x, row - high, x + 2, row, "#39434c")
        for y in (row - high, row - high // 2, row - 5):
            fill(left, y, wall - 6, y + 3, "#4a5660")
    high = 52  # the post, 2.7 m, of brick with a cap of stone
    fill(wall - 9, row - high, wall + 3, row, "#7a5243")
    for y in range(row - high, row, 5):
        fill(wall - 9, y, wall + 3, y + 1, "#64423a")
    fill(wall - 11, row - high - 7, wall + 5, row - high, "#b3a892")
    fill(wall - 11, row - high - 1, wall + 5, row - high + 1, "#8b8172")
    fill(wall + 2, row - high, wall + 3, row, "#4a322c")


def mother(streets, street, at, frame):
    """Her with the stroller, going north, as `PushingFigure` draws the two."""
    kit = streets.kit

    def draw(scene):
        her = Image.open(PEOPLE / f"mother/walk_north_{frame}.png").convert("RGBA")
        pram = Image.open(PEOPLE / "stroller/north.png").convert("RGBA")
        kit.oval(scene, at, kit.HIS_SHADOW)
        kit.oval(scene, (at[0], at[1] - 13), kit.STROLLER_SHADOW)
        kit.stand(scene, pram, (at[0], at[1] - 6), (pram.width / 2, pram.height))
        kit.stand(scene, her, (at[0], at[1] + 6), (her.width / 2, her.height))

    street.things.append((at[1], draw))


def standing(streets, with_gate):
    """The truck heading east out of the west wall, its nose at the middle of the road, with her coming up to it, the
    mail truck parked across the street and the traffic."""
    chosen, up = streets.chosen, streets.up
    parts = chosen.fronts.Parts(streets.fronts / "renders", None)
    long = json.loads((streets.models / "measures.json").read_text())["long"]
    middle, nose = up.begins - IN_THE_WALL + long / 2, up.begins - IN_THE_WALL + long
    if not with_gate:
        half = (up.road + up.far_walk) / 2
        print(f"{IN_THE_WALL} in the wall, {up.road - up.begins} on the sidewalk, {nose - up.road:.0f} on the road, "
              f"{half - nose:.0f} to its middle")  # fmt: skip
        if nose > half:
            raise SystemExit("it stands in the oncoming half")
    laid, zoom = chosen.ground(streets.ground), chosen.ZOOM
    scene = Image.new("RGBA", (laid.width, HIGH * zoom))
    for top in range(0, HIGH, PLAIN):
        scene.paste(laid.crop((0, 0, laid.width, PLAIN * zoom)), (0, top * zoom))
    if with_gate:
        yard(streets, scene, parts)
        gate(streets, scene, True)
    street, police = streets.base.Street(scene, None), chosen.police
    street.vehicle(streets.vehicle(NEW), (middle, SPOT), "east")
    street.vehicle(streets.vehicle(MAIL), ((up.far_walk + up.ends) / 2, 150), "north")
    street.vehicle(streets.vehicle("car"), (up.road + 32, 60), "south", police.BROWN)
    street.vehicle(streets.vehicle("car"), (up.far_walk - 32, 312), "north", police.GREY)
    mother(streets, street, (up.begins + 42, 290), 2)
    street.walks((up.begins + 24, 66), "south", 2, chosen.sheet.places.OTHER_COAT)
    street.walks((up.far_walk + 46, 330), "north", 5)
    scene = street.drawn()
    houses(streets, scene, parts, with_gate)
    if with_gate:
        gate(streets, scene, False)
    return scene.convert("RGB").crop((LEFT * zoom, 0, (LEFT + 640) * zoom, HIGH * zoom))


def street(streets, out):
    streets.kit.keep(standing(streets, False), out / "street.png")


def with_gate(streets, out):
    streets.kit.keep(standing(streets, True), out / "street-with-a-gate.png")


# -------------------------------------------------------------------------------- side by side ---


def larger(streets, scene, times):
    """A scene, which has two pixels for one of the game's, so many times as large, in hard pixels."""
    return scene.convert("RGB").resize((scene.width * times, scene.height * times), streets.kit.HARD)


def row(streets, columns, way, high):
    """What stands side by side on the road, all on one line and at one scale."""
    scene, x = crossing.on_road(streets, (sum(one[2] for one in columns), high)), 0
    for _words, one, room in columns:
        middle, foot = x + room / 2 + (8 if one else 4), high - 30
        if one:
            one.draw(scene, (middle, foot - one.near(way)), way)
        else:
            made = Image.open(PEOPLE / f"mother/run_{way}_0.png").convert("RGBA")
            made = made.crop(made.getchannel("A").getbbox())
            streets.kit.stand(scene, made, (middle, foot), (made.width / 2, made.height))
        x += room
    return scene


def page(columns, rows, times):
    """The rows under each other, with the words over them."""
    head, scale = 60, 2 * times
    made = Image.new("RGB", (rows[0].width, head + sum(one.height for one in rows)), PAPER)
    pen, x, y = ImageDraw.Draw(made), 0, head
    for words, one, room in columns:
        pen.text((x + (room / 2 + (8 if one else 4)) * scale, 14), words, INK, font_size=32, anchor="ma")
        x += room * scale
    for one in rows:
        made.paste(one, (0, y))
        y += one.height
    return made


def beside(streets, out):
    """Her, the mail truck, the one from before and the new one, heading east and heading north."""
    old = streets.base.Vehicle(streets.models / "models", "1.90", NEW)
    columns = [("Her", None, 32), ("The mail truck", streets.vehicle(MAIL), 176), ("Before", old, 128)]
    columns.append(("Now", streets.vehicle(NEW), 196))
    rows = [larger(streets, row(streets, columns, *one), 2) for one in (("east", 140), ("north", 212))]
    streets.kit.keep(page(columns, rows, 2), out / "beside.png")


def side(streets, out):
    """The side view beside her and the mail truck: three times as large, and under it as large as on the screen."""
    columns = [("Her", None, 40), ("The mail truck", streets.vehicle(MAIL), 180), ("Now", streets.vehicle(NEW), 200)]
    scene = row(streets, columns, "east", 140)
    whole = page(columns, [larger(streets, scene, 3)], 3)
    made = Image.new("RGB", (whole.width, whole.height + scene.height + 20), PAPER)
    made.paste(whole, (0, 0))
    made.paste(scene.convert("RGB"), (0, whole.height + 20))
    streets.kit.keep(made, out / "side.png")


def behind(streets, out):
    """Its tail straight from behind and aslant, four pixels for one, with somebody of the game by the doors."""
    scene, one = crossing.on_road(streets, (352, 224)), streets.vehicle(NEW)
    down, spot = streets.base.DOWN, 122
    street = streets.base.Street(scene, None)
    for x, way, clear in ((72, "north", (44.0, 100.0)), (232, "north-east", (-74.0, 84.0))):
        street.vehicle(one, (x, spot), way)
        street.stands((x + clear[0], spot + clear[1] * down), "north")
    streets.kit.keep(larger(streets, street.drawn(), 2), out / "behind.png")


def directions(streets, out):
    """The eight directions, three times as large as on the screen, each with its shadow."""
    cell, times = (216, 244), 3
    ways = ("east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east")
    scene, one = crossing.on_road(streets, (4 * cell[0], 2 * cell[1])), streets.vehicle(NEW)
    for n, way in enumerate(ways):
        x, y = (n % 4 + 0.5) * cell[0] + 14, (n // 4 + 1) * cell[1] - 48
        one.draw(scene, (x, y - one.near(way)), way)
    large = scene.resize((scene.width * times // 2, scene.height * times // 2), streets.kit.HARD)
    streets.kit.keep(large.convert("RGB"), out / "eight-directions.png")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sheets = {"side": side, "beside": beside, "behind": behind, "street": street, "gate": with_gate}
    sheets["directions"] = directions
    parser.add_argument("--evidence", type=Path, required=True, help="the copy of docs/evidence")
    parser.add_argument("--parts", type=Path, required=True, help="the folder of the ground and the fronts")
    parser.add_argument("--models", type=Path, default=FOLDER, help="the folder `models/` is in (this one)")
    parser.add_argument("--out", type=Path, default=FOLDER, help="the folder the pictures go to (this one)")
    parser.add_argument("--only", action="append", choices=tuple(sheets), help="one sheet (repeatable; all)")
    options = parser.parse_args()
    Streets.models = options.models.resolve()
    streets = Streets(options.evidence.resolve(), options.parts.resolve())
    for name in options.only or sheets:
        sheets[name](streets, options.out)


if __name__ == "__main__":
    main()
