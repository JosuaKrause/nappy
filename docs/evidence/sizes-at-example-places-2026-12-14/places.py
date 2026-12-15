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

SIZES = {"1.00": "Vehicles as today", "1.25": "25% larger", "1.90": "Real size beside people"}
BETWEEN = {"1.50": "One and a half times as large"}
# The sidewalk and the lane, in pixels, and what that is in words.
STREETS = {
    "today": (64, 32, "Street as today: a sidewalk for three people side by side"),
    "road": (64, 64, "Road twice as wide, sidewalk as today"),
    "both": (96, 64, "Road twice as wide, and a sidewalk for five people side by side"),
    "half": (64, 48, "Road one and a half times as wide, sidewalk as today"),
    # The road of these three is the ground of two cars side by side and the yellow line: 46.7 + 4 + 46.7, three tiles.
    "N": (64, 48, "Sidewalk as today", "Real-size vehicles; road for two cars and the yellow line"),
    # A street that runs across as it is today, since the ground of two cars and the line is 64 deep there; one that
    # runs up has N's road (`widths_up()`).
    "Q": (64, 32, "Street running across as today", "Real-size vehicles; wider road only on streets running up"),
    "K": (80, 48, "Sidewalk 25% wider", "Real-size vehicles; road for two cars and the yellow line"),
    "L": (96, 48, "Sidewalk one and a half times as wide", "Real-size vehicles; road for two cars and the yellow line"),
}
WIDE = ("today", "road", "both")
LETTERS = dict(zip(((street, size) for street in WIDE for size in SIZES), "ABCDEFGHI", strict=True))
LETTERS["half", "1.50"] = "J"
FOOTPRINT = ("N", "Q", "K", "L")
LETTERS |= {(letter, "1.90"): letter for letter in FOOTPRINT}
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
# How far from the curb the side of a parked vehicle is on every page here, whatever the composer's own pages have.
base.OFF_THE_CURB = 4.0


class Widths(base.Widths):
    """A street with a house of two tiles on its far side, roof over wall, so that a truck has room."""

    def __init__(self, sidewalk, lane, house=2 * TILE):
        super().__init__(sidewalk, lane)
        more = house - self.house
        for name in ("house", "curb", "middle", "far_curb", "far_house", "whole"):
            setattr(self, name, getattr(self, name) + more)
        self.lanes = tuple(v + more for v in self.lanes)


def widths_up(street):
    """The sidewalk and the lane of a street that runs up."""
    return STREETS["N" if street == "Q" else street][:2]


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


def ice_cream(models, houses, street, size):
    """The ice cream truck at the curb, somebody at its window, two who come for it, and the parent on her way."""
    widths = Widths(*STREETS[street][:2])
    truck, car = (base.Vehicle(models, size, name) for name in ("ice_cream_van", "car"))
    made = across(houses, widths, 8, doors=(2,))
    spot = base.parked_there(made, truck, "south", 146, "east")
    front = spot[1] + truck.near("east")
    made.stands((spot[0] - 8 * truck.size, front + 5), "north")
    made.stands((spot[0] + base.MEASURES["ice_cream_van"]["front"] * truck.size + 14, front), "west")
    made.parent((24, widths.far_curb + 46), "east")
    base.drives(made, car, 0, 190, "west", police.GREY)
    base.drives(made, car, 1, 50, "east", police.GREEN)
    made.walks((112, widths.house + 24), "east", 1, OTHER_COAT)
    return made.drawn()


def repair(models, houses, street, size):
    """The repair van with its worker in the manhole at the curb of a street that runs up, the parent coming along."""
    widths = base.Widths(*widths_up(street))
    van, car = (base.Vehicle(models, size, name) for name in ("repair_van_fits", "car"))
    made = base.upward(houses, widths, 9)
    base.parked_there(made, van, "east", 160, "north")
    made.parent((widths.far_house - 16, 262), "north")
    made.walks((widths.far_house - 16, 40), "south", 2, OTHER_COAT)
    made.walks((widths.house + 22, 200), "north", 5)
    base.drives(made, car, 0, 120, "south", police.BROWN)
    base.drives(made, car, 1, 250, "north", police.GREEN)
    return made.drawn()


def crosswalk(models, houses, street, size):
    """A crosswalk over a street that runs up, beside a junction: cars in both lanes and people who wait."""
    widths, rows = base.Widths(*widths_up(street)), 6
    car = base.Vehicle(models, size, "car")
    made = base.upward(houses, widths, rows)
    top, low = rows * TILE, rows * TILE + widths.sidewalk
    scene = Image.new("RGBA", (widths.whole, low + TILE))
    tiles = {name: Image.open(police.ART / f"tiles/{name}.png").convert("RGBA") for name in GROUND}
    for x in range(0, widths.whole, 16):
        on_the_road = widths.curb <= x < widths.far_curb
        beside = widths.house <= x < widths.far_house
        for y in range(top, scene.height, 16):
            if y >= low:
                name = "crossing_h" if beside and not on_the_road else "road"
            elif on_the_road:
                name = "crossing_v"
            else:
                name = "sidewalk" if beside or y < low - TILE else "sidewalk_kerb_s"
            # The stripes and the stones are laid from the edge of their own part of the street.
            from_x = widths.curb if on_the_road else widths.house if x < widths.curb else widths.far_curb
            from_y = low if y >= low else low - TILE if name == "sidewalk_kerb_s" else top
            corner = ((x - from_x) % TILE, (y - from_y) % TILE)
            kit.lay(scene, tiles[name].crop((*corner, corner[0] + 16, corner[1] + 16)), (x, y))
    whole = scene.resize((scene.width * ZOOM, scene.height * ZOOM), kit.HARD)
    whole.alpha_composite(made.scene)
    made.scene = whole
    for x in (0, widths.far_house):  # the houses' fronts, toward the other street
        for name, paint in (("wall", base.BRICK), ("wall_base", None)):
            kit.stand(whole, base.house_tile(houses, name, paint), (x, top - TILE), (0, 0))
    middle = top + widths.sidewalk / 2
    # The two of them pass each other, so that the room each has in its lane shows.
    base.drives(made, car, 0, top - 18, "south", police.GREY)
    base.drives(made, car, 1, top - 6, "north", police.BROWN)
    made.parent((widths.curb - 46, middle + 2), "east")
    made.stands((widths.far_curb + 12, middle + 2), "west")
    made.stands((widths.far_curb + 36, middle + 12), "west")
    made.walks((widths.far_curb + 32, 96), "south", 2, OTHER_COAT)
    return made.drawn()


GROUND = ("road", "crossing_h", "crossing_v", "sidewalk", "sidewalk_kerb_s")


def at_the_door(models, houses, street, size):
    """A police car at the curb before a house's door, somebody between the two, somebody beside the car's hood."""
    widths = Widths(*STREETS[street][:2])
    patrol, car = (base.Vehicle(models, size, name) for name in ("police_car", "car"))
    made = across(houses, widths, 8, doors=(4,))
    spot = base.parked_there(made, patrol, "north", 144, "west")
    made.stands((144, widths.house + 8), "south")
    made.stands((spot[0] - base.MEASURES["police_car"]["front"] * patrol.size - 12, spot[1] + 4), "east")
    made.parent((242, widths.house + 22), "west")
    base.drives(made, car, 0, 206, "west", police.BROWN)
    base.drives(made, car, 1, 84, "east", police.GREEN)
    made.walks((190, widths.far_curb + 36), "west", 1, OTHER_COAT)
    return made.drawn()


def drawn(place, models, houses, street, size):
    """A place at one choice. In N, K and L a vehicle drives in the middle of its lane by the ground between its near
    and its far tires, whatever its roof covers behind it; in the others it is where the game draws it."""
    base.UNDER_THE_LANE = 0.0 if street in FOOTPRINT else 6.4
    # At Q a truck stands 8 in from the curb of a street running across, which shuts a sidewalk of 64 at real size.
    base.OFF_THE_CURB = 8.0 if street == "Q" else 4.0
    return place(models, houses, street, size)


def truck_and_cars(models, houses, street, size):
    """The delivery truck at the curb and two cars that pass each other, somebody behind one of them at the curb."""
    widths = Widths(*STREETS[street][:2])
    truck, car = (base.Vehicle(models, size, name) for name in ("delivery_truck", "car"))
    made = across(houses, widths, 9, doors=(6,))
    spot = base.parked_there(made, truck, "north", 150, "west")
    made.parent((26, widths.house + 24), "east")
    made.stands((spot[0] + base.MEASURES["delivery_truck"]["rear"] * truck.size + 13, spot[1] + 3), "west")
    base.drives(made, car, 0, 222, "west", police.GREEN)
    base.drives(made, car, 1, 150, "east", police.BROWN)
    made.stands((252, widths.curb - 9), "south")
    made.walks((60, widths.far_curb + 30), "east", 1, OTHER_COAT)
    made.walks((226, widths.far_curb + 40), "west", 5)
    return made.drawn()


def repair_behind(models, houses, street, size):
    """The repair van at real size on a street that runs up, its hole behind it, and the parent coming up to it."""
    widths = base.Widths(*widths_up(street))
    van = base.Vehicle(FOLDER / "models", size, "repair_van_behind")
    van.name, car = "repair_van", base.Vehicle(models, size, "car")
    made = base.upward(houses, widths, 9)
    side = 10.8 * van.size  # the van's half width, without its site (`HALF` of its script)
    made.vehicle(van, (widths.far_curb + 4 + side, 120), "north")
    made.parent((widths.far_house - 18, 262), "north")
    made.walks((widths.house + 22, 200), "north", 5)
    base.drives(made, car, 0, 70, "south", police.BROWN)
    base.drives(made, car, 1, 232, "north", police.GREEN)
    return made.drawn()


def repair_across(models, houses, street, size):
    """The repair van at real size on a street that runs across, its hole beside it."""
    widths = Widths(*STREETS[street][:2])
    van, car = (base.Vehicle(models, size, name) for name in ("repair_van_fits", "car"))
    made = across(houses, widths, 9, doors=(1,))
    base.parked_there(made, van, "north", 150, "west")
    made.parent((36, widths.house + 14), "east")
    base.drives(made, car, 0, 240, "west", police.GREY)
    base.drives(made, car, 1, 70, "east", police.GREEN)
    made.walks((200, widths.far_curb + 36), "west", 5)
    return made.drawn()


AT_Q = (
    (ice_cream, "The ice cream truck"),
    (at_the_door, "A police car at a door"),
    (repair_across, "The repair van, its hole beside it"),
    (repair_behind, "On a street running up, its hole behind it"),
)


def at_q(models, houses):
    """The other places at Q, two above two."""
    cells = [drawn(place, models, houses, "Q", "1.90") for place, _words in AT_Q]
    gap, head = 16, 56
    columns = [max(cells[n].width, cells[n + 2].width) for n in (0, 1)]
    lows = [max(cells[n].height, cells[n + 1].height) for n in (0, 2)]
    page = Image.new("RGB", (sum(columns) + 3 * gap, sum(lows) + 2 * head + gap), kit.PAPER)
    pen = ImageDraw.Draw(page)
    for n, (made, (_place, words)) in enumerate(zip(cells, AT_Q, strict=True)):
        x, y = gap + (n % 2) * (columns[0] + gap), (n // 2) * (lows[0] + head)
        kit.writer(27)(pen, (x, y + 14), f"Q: {words}")
        page.paste(made.convert("RGB"), (x, y + head))
    return page


PLACES = {
    "places-at-q": at_q,
    "sidewalks-across": truck_and_cars,
    "sidewalks-up": crosswalk,
    "one-place-every-size": delivery,
    "one-place-four-sizes": delivery,
    "ice-cream-truck": ice_cream,
    "repair-van": repair,
    "crosswalk": crosswalk,
    "police-car-at-a-door": at_the_door,
}
# What the other places show, from today's to the real size.
WIDER = (("today", "1.00"), ("N", "1.90"), ("K", "1.90"), ("L", "1.90"))
FOUR = (("today", "1.00"), ("today", "1.25"), ("half", "1.50"), ("road", "1.90"))


# ------------------------------------------------------------------------------------- the pages ---


def grid(models, houses, place, streets=WIDE, sizes=tuple(SIZES)):
    """One place at each size of the vehicles, side by side, and at each width of the street, one under the other."""
    rows = [[drawn(place, models, houses, street, size) for size in sizes] for street in streets]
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


def four(models, houses, place, choices=FOUR):
    """One place at four choices, two above two."""
    cells = [drawn(place, models, houses, *choice) for choice in choices]
    gap, head = 16, 80
    columns = [max(cells[n].width, cells[n + 2].width) for n in (0, 1)]
    lows = [max(cells[n].height, cells[n + 1].height) for n in (0, 2)]
    page = Image.new("RGB", (sum(columns) + 3 * gap, sum(lows) + 2 * head + gap), kit.PAPER)
    pen = ImageDraw.Draw(page)
    for n, (made, (street, size)) in enumerate(zip(cells, choices, strict=True)):
        x, y = gap + (n % 2) * (columns[0] + gap), (n // 2) * (lows[0] + head)
        kit.writer(52)(pen, (x, y + 10), LETTERS[street, size])
        words = (
            STREETS[street][2:] if street in FOOTPRINT else ((SIZES | BETWEEN)[size], STREETS[street][2].split(":")[0])
        )
        kit.writer(27)(pen, (x + 46, y + 8), words[0])
        kit.writer(19, kit.SOFT)(pen, (x + 46, y + 46), words[1])
        page.paste(made.convert("RGB"), (x, y + head))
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
        made = PLACES[place]
        if place == "places-at-q":
            page = at_q(options.models, options.houses)
        elif place == "one-place-every-size":
            page = grid(options.models, options.houses, made)
        else:
            page = four(options.models, options.houses, made, WIDER if place.startswith("sidewalks") else FOUR)
        kit.keep(page, options.out / f"{place}.png")


if __name__ == "__main__":
    main()
