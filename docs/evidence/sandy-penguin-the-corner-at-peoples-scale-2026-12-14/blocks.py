"""Puts four blocks of 10 tiles round one junction, from the parts `corner.py` made and the vehicles at real size.

    uv run python blocks.py --houses DIR --out DIR

Run from the repository root, with the `--houses` that `sheet.py` beside this file takes; it stands everything on the
ground with that file's tools. `models/` has the two vehicles the other folders have no picture of, as the evidence of
the moving vehicles renders them. Where everything stands is picked by hand. It prints how much room the ground under
each parked vehicle's tires leaves on both sides, and stops when one is not in the middle of its sidewalk.
"""

import argparse
from pathlib import Path

import sheet
from PIL import Image, ImageChops
from sheet import REAL, TILE, ZOOM, Band, Shade, base, kit, part, police, put

SIZE = (1184, 1088)
BLOCK = 10 * TILE
# The western blocks begin at 160 and the eastern at 704; the northern at 128 and the southern at 640.
WEST, EAST, NORTH, SOUTH = 160, 704, 128, 640
UPS = [Band(-64, 0, 96, 160), Band(480, 544, 640, 704), Band(1024, 1088, 1184, 1248)]
ACROSSES = [Band(-64, 0, 64, 128), Band(448, 512, 576, 640), Band(960, 1024, 1088, 1152)]
WORDS = "Four blocks of 10 tiles. Every parked van stands in the middle of its sidewalk."
YELLOW = "e3a21c"  # `Palette.TAXI_PAINT`
COATS = ("6b7a8c", "7a6a52", "6f5560", "57695a", "8a7a63")
DOG_AHEAD = 30.0


class Taxi(base.Vehicle):
    """The taxi: a white body in its yellow, then its trim and its wheels."""

    def picture(self, way, paint=None):
        body, trim, wheels = (
            Image.open(self.folder / f"taxi_side_{kind}.png").convert("RGBA") for kind in ("body", "trim", "wheels_0")
        )
        made = police.crowd.tinted(body, YELLOW)
        made.alpha_composite(wheels)
        made.alpha_composite(trim)
        return made


def vehicle(name):
    if name in ("taxi", "unmarked_van"):
        return (Taxi if name == "taxi" else base.Vehicle)(sheet.FOLDER / "models", REAL, name)
    return base.Vehicle(base.FOLDER / "models", REAL, name)


# Every parked vehicle: its name, the way it faces and the spot under the middle of its footprint.
PARKED = [
    ("delivery_van", "west", (236, 480)),
    ("ice_cream_van", "east", (792, 608)),
    ("delivery_truck", "west", (386, 992)),
    ("delivery_truck", "north", (672, 262)),
    ("unmarked_van", "south", (512, 716)),
    ("delivery_van", "south", (1056, 860)),
]
DRIVING = [
    ("taxi", "east", (352, 560), None),
    ("police_car", "west", (950, 528), None),
    ("car", "north", (616, 372), police.BROWN),
    ("car", "south", (568, 800), police.GREY),
    ("car", "north", (72, 300), police.GREEN),
]
# The houses: the part, its lot as x0, y0, x1, y1, and its floors. Her yards are lots of their own.
HOUSES = [
    ("bread_shop", (160, 128, 288, 448), 2),
    ("tall_house", (352, 128, 480, 448), 3),
    ("her_house_10", (704, 128, 1024, 384), 3),
    ("rust_house", (160, 640, 288, 960), 2),
    ("court_house", (288, 640, 480, 768), 1),
    ("low_shop", (288, 832, 480, 960), 1),
]
YARDS = [(704, 384, 832, 448), (896, 384, 1024, 448)]
# What stands on the roofs, by the middle of its foot.
ROOFS = [
    ("tower_short", (240, 262)),
    ("skylight", (191, 152)),
    ("bulkhead", (430, 222)),
    ("chimney", (382, 162)),
    ("chimney", (744, 166)),
    ("skylight", (900, 160)),
    ("bulkhead", (228, 770)),
    ("chimney", (196, 690)),
    ("skylight", (410, 668)),
    ("chimney", (330, 876)),
]
TREES = [
    ("tree", (256, 80)),
    ("tree_b", (832, 80)),
    ("tree", (266, 1008)),
    ("tree", (756, 728)),
    ("tree_b", (968, 736)),
    ("tree_b", (746, 880)),
    ("tree", (976, 896)),
    ("tree", (918, 918)),
]
PITS = [at for _name, at in TREES[:3]]
BENCHES = [(760, 776), (962, 776), (800, 916)]


def stands(street, name, at):
    """A part that casts a shadow of its own, stood on the ground."""

    def draw(scene):
        dx, dy = sheet.TABLE[f"{name}_shadow"]["anchor"]
        police.shade(scene, part(f"{name}_shadow"), (at[0] - dx, at[1] - dy))
        put(scene, name, at)

    street.things.append((at[1], draw))


def dog_walker(street, at, way):
    """Somebody who walks a dog, the dog at the end of its lead ahead of him (`FigureLook._draw_dog_walker()`)."""
    side = -1 if way == "west" else 1
    there = (at[0] + side * DOG_AHEAD, at[1])

    def draw(scene):
        kit.oval(scene, there, (9.0, 3.6))
        base.parked.passer_by(scene, at, way, 2, COATS[4])
        dog = Image.open(police.ART / "events/dog_b.png").convert("RGBA")
        if side < 0:
            dog = dog.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        lead = Image.new("RGBA", (int(DOG_AHEAD) + 1, 24), (0, 0, 0, 0))
        for x in range(lead.width):  # slack in the middle
            t = x / DOG_AHEAD
            y = 10 * t + 12 * t * (1 - t)
            lead.putpixel((x if side > 0 else lead.width - 1 - x, round(y)), (59, 45, 50, 255))
        kit.stand(scene, lead, (at[0] + side * 4, at[1] - 18), (0 if side > 0 else lead.width, 0))
        kit.stand(scene, dog, there, (dog.width / 2, dog.height))

    street.things.append((at[1], draw))


def people(street, houses):
    street.parent((742, 484), "east")
    sheet.man(street, "father", (864, 386), 6.0)
    sheet.man(street, "policeman", (336, 468), 7.0)
    sheet.shouting(street, houses, (206, 996))
    dog_walker(street, (884, 994), "west")
    for at, way, frame, coat in (
        ((600, 478), "east", 1, 1),
        ((452, 602), "west", 5, 2),
        ((250, 618), "east", 3, 3),
        ((512, 190), "south", 2, 1),
        ((124, 560), "south", 5, 4),
        ((1054, 300), "north", 1, 0),
        ((864, 890), "north", 4, 2),
        ((424, 806), "west", 1, 3),
        ((560, 88), "west", 3, 4),
    ):
        street.walks(at, way, frame, COATS[coat])
    # Two who come for ice cream.
    street.stands((780, 634), "north")
    street.stands((849, 628), "west")


class Pass:
    """One of the two times everything is drawn: the shadows on the ground first, then what casts them. So a shadow lies
    under the houses, which are drawn between the two, and never on another thing."""

    def __init__(self, shadows):
        self.shadows = shadows

    def __enter__(self):
        self.was = kit.stand, kit.oval, police.shade
        stand, shade = kit.stand, police.shade

        def nothing(*_given):
            pass

        def shadow(scene, picture, corner):
            kit.stand = stand
            shade(scene, picture, corner)
            kit.stand = nothing

        if self.shadows:
            kit.stand, police.shade = nothing, shadow
        else:
            kit.oval = police.shade = nothing

    def __exit__(self, *_why):
        kit.stand, kit.oval, police.shade = self.was


def ground():
    """The streets, the park, the yards and what the houses shade."""
    scene = sheet.ground(SIZE, (0, 0), UPS, ACROSSES, sheet.PLANNED, sheet.PARTS)
    put(scene, "park", (EAST, SOUTH + BLOCK))
    for x0, _y0, _x1, y1 in YARDS:
        put(scene, "yard_ground_4", (x0, y1))
    put(scene, "doorstep", (YARDS[0][2], YARDS[0][3]))
    for at in PITS:
        put(scene, "tree_pit", at)
    lots = [lot for _name, lot, _floors in HOUSES]
    shade = Shade(SIZE).under([*lots, *YARDS], (0, 0))
    for yard in YARDS:  # her house's shade in her yards
        shade.under(lots, (0, 0), yard)
    shade.fall(scene)
    return scene


def roof(scene, lot, floors):
    """What stands on a house's roof, its shadows on the roof first."""
    here = [one for one in ROOFS if lot[0] < one[1][0] < lot[2] and lot[1] < one[1][1] < lot[3]]
    here.sort(key=lambda one: one[1][1])
    shade = Shade(SIZE)
    for name, at in here:
        shade.also(f"{name}_shadow", at)
    # A shadow ends with the roof: what passes its edge lies in the shade of the house on the ground.
    inside = Image.new("L", shade.mask.size)
    box = (lot[0] + 3, lot[1] + 3, lot[2] - 3, lot[3] - floors * 2 * TILE - 4)
    inside.paste(255, tuple(v * ZOOM for v in box))
    shade.mask = ImageChops.multiply(shade.mask, inside)
    shade.fall(scene)
    for name, at in here:
        put(scene, name, at)


def four(houses):
    scene = ground()
    street = base.Street(scene, None)
    for name, way, at in PARKED:
        street.vehicle(vehicle(name), at, way)
    for name, way, at, paint in DRIVING:
        street.vehicle(vehicle(name), at, way, paint)
    for name, at in TREES:
        stands(street, name, at)
    for at in BENCHES:
        stands(street, "bench", at)
    people(street, houses)
    with Pass(shadows=True):
        street.drawn()

    def house(name, lot, floors):
        def draw(scene):
            put(scene, name, (lot[0], lot[3]))
            roof(scene, lot, floors)

        return draw

    street.things += [(lot[3], house(name, lot, floors)) for name, lot, floors in HOUSES]
    street.things += [(y1, lambda s, x=x0, y=y1: put(s, "yard_wall_4", (x, y))) for x0, _y0, _x1, y1 in YARDS]
    with Pass(shadows=False):
        return street.drawn()


def sidewalk(at, way):
    """The two edges of the sidewalk a spot is on, across its width."""
    bands, v = (ACROSSES, at[1]) if way in ("east", "west") else (UPS, at[0])
    edges = [pair for b in bands for pair in ((b.begins, b.road), (b.far_walk, b.ends))]
    return next((low, high) for low, high in edges if low <= v < high)


def measures(name):
    """Half the width over the tires, at today's size. The unmarked van's is not in that table: its side is at 12.6 and
    a tire stands 0.15 out of it (`HALF` and `PROUD` in its model's script, `unmarked_van.py`)."""
    return base.MEASURES.get(name) or {"left": 12.75, "right": 12.75}


def rooms():
    """What each parked vehicle leaves free on both sides of the ground its tires stand on."""
    found = []
    for name, way, at in PARKED:
        one, (low, high) = vehicle(name), sidewalk(at, way)
        its = measures(name)
        wide = (its["left"] + its["right"]) * one.size
        if way in ("east", "west"):
            near = at[1] + one.near(way)  # the row the near tires stand on, read off the render
            sides = near - wide * base.DOWN - low, high - near
        else:
            sides = at[0] - wide / 2 - low, high - at[0] - wide / 2
        found.append((name, way, tuple(round(v, 1) for v in sides)))
        if abs(sides[0] - sides[1]) > 1.0:
            raise SystemExit(f"the {name} facing {way} is not in the middle of its sidewalk: {sides}")
    return found


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--houses", type=Path, required=True, help="the game's drawings at 1x")
    parser.add_argument("--out", type=Path, default=sheet.FOLDER, help="the folder the picture goes to")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    for name, way, (one, other) in rooms():
        print(f"{name} facing {way}: {one} and {other} free")
    x0, x1, low, high = sheet.Read("tower_short").inked()
    print(f"the shorter tower: {high - low} high")
    x0, x1, _low, _high = sheet.Read("tower_short").inked((57, 64))  # between two hoops
    print(f"its tank: {x1 - x0} wide")
    sheet.page([(four(options.houses), WORDS)], options.out / "8-four-blocks.png")


if __name__ == "__main__":
    main()
