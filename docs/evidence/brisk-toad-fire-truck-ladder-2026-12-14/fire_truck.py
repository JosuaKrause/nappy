"""Models the fire truck in Blender and renders it in the game's eight directions, body and wheels apart.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python fire_truck.py -- --out DIR

How a vehicle is rendered, cut into its body and its wheels, lined and shaded, and how its long shadow is pressed, is
`van.py` of the delivery van (brisk-toad), which runs the police car's and the crowd car's scripts from their folders.
Here are the fire truck's measures, its paint and its parts. Nothing of those scripts is copied. `--lamp blue` gives the
bar on the cab the blue of today's lamp, and `--railing` the long ladder the sides of one of the tries.
"""

import argparse
import itertools
import sys
import types
from dataclasses import dataclass, replace
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "brisk-toad-blender-delivery-van-2026-12-14"))

import van  # noqa: E402

car = van.car

# Today's measures on the ground, from `art/events/fire_engine*.svg`: 58 long, 26 wide, axles 16 from its middle. Its
# nose is toward +x and its right side at negative y.
NOSE, HALF, AXLE, WHEEL, SILL = 29.0, 13.0, 16.0, 5.6, 2.8
CAB, PANEL = 9.0, 0.0  # where the cab ends, and where the silver panel behind it does
BELT, ROOF, DECK, BOX = 14.6, 26.0, 19.6, 21.0  # the heights of the cab's white, the cab, the panel and the box
SIDES = types.SimpleNamespace(nose=NOSE, half=HALF)
PROUD = types.SimpleNamespace(nose=NOSE + 0.15, half=HALF + 0.15)  # for a lamp that stands out of its housing

# Today's red on an upright side and on the roof, its amber, its blue, its gray and its black, and white for the cab.
# An upright side comes out at 0.957 of its paint in the side view.
RED, DARK_RED, WHITE = "cd543f", "a03c2c", "ece8e0"
AMBER, SILVER, SEAM, STEEL, SKIRT = "e8b64a", "b4bcc6", "7c8694", "c3cad2", "221f28"
BED, GLASS, WOOD, HOSE = "454a55", "2f3742", "a0683c", "2b2830"
HEADLAMP, TAIL_LAMP, HOUSING = "f6ead0", "ff6a48", "3a2226"
STEEL_INSIDE, RUNG = "8f98a4", "7c8694"  # the ladder's railings toward the rungs, and the rungs
LAMPS = {"red": "e0301e", "blue": "4a7fc4"}

RIGHT, LEFT = -1.0, 1.0
# (canvas width, canvas height, empty rows under the drawing).
CANVASES = van.headings(side=(64, 42, 0), aslant=(66, 62, 2), end=(34, 64, 2))


def flat(name, code):
    return car.material(name, code, flat=True)


def skin(name, front, rear, half, low, high, stuff, root, corner=1.2, lean=0.0):
    """An upright box with cut corners. `lean` is how far its front is set back at the top."""
    return car.loft(
        name,
        [car.plan(front - back, rear, half, corner, z) for z, back in ((low, 0.0), (high, lean))],
        stuff,
        root,
    )


def arches(body, root, tire):
    """Cuts the wheels' arches through the body, dark inside, as the van's are."""
    for x in (AXLE, -AXLE):
        arch = car.disc("arch", x, -HALF - 2.0, HALF + 2.0, WHEEL, WHEEL + 0.7, tire, root)
        opening = body.modifiers.new("arch", "BOOLEAN")
        opening.operation, opening.solver, opening.object = "DIFFERENCE", "EXACT", arch
        opening.material_mode = "TRANSFER"
        arch.hide_render = True


def wheels(root, tire, hub):
    for x in (AXLE, -AXLE):
        car.disc("well", x, 3.6 - HALF, HALF - 3.6, WHEEL, WHEEL + 0.6, tire, root, lined=False)
        for side in (LEFT, RIGHT):
            inside, outside = side * (HALF - 3.6), side * (HALF + 0.9)
            car.disc("wheel", x, inside, outside, WHEEL, WHEEL, tire, root, lined=False)
            car.disc("hub", x, outside, outside + side * 0.1, WHEEL, WHEEL * 0.45, hub, root, lined=False)


def cab(root, lamp):
    """Red below and white above, with a split windshield, two windows a side, the grille, the lamps and the bar."""
    white, red = car.material("white", WHITE), car.material("cab_red", RED)
    glass, silver, skirt = flat("glass", GLASS), flat("silver", SILVER), flat("skirt", SKIRT)
    lower = skin("body", NOSE, CAB, HALF, SILL, BELT, red, root, corner=1.6)
    skin("cabin", NOSE, CAB, HALF, BELT, ROOF, white, root, corner=1.6, lean=1.2)

    def front(y, z):
        return NOSE - 1.2 * (z - BELT) / (ROOF - BELT), y, z

    low, high = BELT + 1.2, ROOF - 2.4
    for side in (LEFT, RIGHT):
        near, far = side * 0.9, side * (HALF - 2.2)
        van.unlined(
            car.pane(
                "windshield", [front(near, low), front(far, low), front(far, high), front(near, high)], glass, root
            )
        )
        for x0, x1 in ((19.6, 26.4), (11.2, 17.4)):
            y = side * (HALF + 0.02)
            car.pane("door_window", [(x0, y, low), (x1, y, low), (x1, y, high), (x0, y, high)], glass, root)
        van.corner_lamp(SIDES, root, 1.0, side, (5.6, 8.8), 1.2, 4.0, flat("headlamp", HEADLAMP))
    car.box("grille", (NOSE - 0.3, -6.6, 5.4), (NOSE + 0.2, 6.6, 12.2), silver, root, lined=False)
    for z in (7.2, 9.6):
        car.box("grille_bar", (NOSE, -6.6, z), (NOSE + 0.3, 6.6, z + 1.2), flat("seam", SEAM), root, lined=False)
    car.box("bumper", (NOSE - 2.0, -HALF, SILL), (NOSE + 0.2, HALF, SILL + 2.4), skirt, root, lined=False)
    car.box("lamp_foot", (20.2, -10.6, ROOF), (25.4, 10.6, ROOF + 0.6), skirt, root, lined=False)
    car.box("lamp_bar", (20.6, -10.2, ROOF + 0.6), (25.0, 10.2, ROOF + 3.0), lamp, root, lined=False)
    return lower


def panel(root):
    """The silver pump panel between the cab and the box, with its dials, and the hose reel on it."""
    silver, seam = car.material("panel", SILVER), flat("dials", SEAM)
    car.box("pump", (PANEL, 0.5 - HALF, SILL), (CAB, HALF - 0.5, DECK), silver, root)
    for side in (LEFT, RIGHT):
        for x in (2.0, 5.4):
            van.on_side(SIDES, root, "dial", side, (x, x + 1.8), (14.2, 16.4), seam, proud=-0.2)
        van.on_side(SIDES, root, "valves", side, (1.8, 7.4), (7.0, 9.0), seam, proud=-0.2)


def box(root):
    """The red box behind: the doors of its lockers, the hoses along its edges, the wooden ladder on its right."""
    red, dark, hose = car.material("box_red", RED), flat("door", DARK_RED), flat("hose", HOSE)
    made = skin("body", PANEL, -NOSE, HALF, SILL, BOX, red, root)
    car.box(
        "bed", (2.4 - NOSE, 3.4 - HALF, BOX - 0.2), (PANEL - 1.0, HALF - 3.4, BOX + 0.1), flat("bed", "b64436"), root
    )
    for side in (LEFT, RIGHT):
        near, far = sorted((side * (HALF - 2.6), side * (HALF - 0.4)))
        car.box("hose", (1.6 - NOSE, near, BOX), (PANEL - 1.2, far, BOX + 1.4), hose, root, lined=False)
    for side in (LEFT, RIGHT):
        van.on_side(SIDES, root, "locker", side, (-9.0, -1.2), (4.6, 11.2), dark)
    van.on_side(SIDES, root, "locker", LEFT, (-27.0, -15.4), (15.2, 19.2), dark)
    van.on_side(SIDES, root, "locker", LEFT, (-13.4, -1.8), (15.2, 19.2), dark)
    # The wooden ladder hangs on edge before a dark rack, so that its rungs show.
    wood = flat("wood", WOOD)
    van.on_side(SIDES, root, "rack", RIGHT, (-27.6, -1.2), (15.7, 20.8), flat("rack", HOUSING))
    for z in (15.7, 19.5):
        van.on_side(SIDES, root, "wood", RIGHT, (-27.6, -1.2), (z, z + 1.3), wood, proud=0.5)
    for n in range(7):
        x = -27.6 + n * 4.15
        van.on_side(SIDES, root, "wood", RIGHT, (x, x + 1.5), (15.7, 20.8), wood, proud=0.5)
    # The end: a silver panel in a red frame, with the brake lamps in dark housings outside it.
    silver, seam = flat("end_silver", SILVER), flat("end_seam", SEAM)
    car.box("end", (-NOSE - 0.1, 5.0 - HALF, 5.6), (0.3 - NOSE, HALF - 5.0, 18.0), silver, root, lined=False)
    for z in (8.4, 11.6, 14.8):
        car.box("end_seam", (-NOSE - 0.2, 5.0 - HALF, z), (-NOSE, HALF - 5.0, z + 0.9), seam, root, lined=False)
    for side in (LEFT, RIGHT):
        van.corner_lamp(SIDES, root, -1.0, side, (5.8, 11.4), 1.4, 4.0, flat("housing", HOUSING))
        van.corner_lamp(PROUD, root, -1.0, side, (6.8, 10.4), 1.4, 3.6, flat("tail_lamp", TAIL_LAMP))
    car.box(
        "bumper", (-NOSE - 0.2, -HALF, SILL), (2.0 - NOSE, HALF, SILL + 2.4), flat("skirt", SKIRT), root, lined=False
    )
    return made


@dataclass(frozen=True)
class Railing:
    """The two sides of the long ladder: how high they stand, and the slanted bars of each."""

    height: float
    bars: int
    bar: float  # how wide a bar is, along the ladder
    two: bool = False  # a lower, narrower ladder comes out of the first one halfway, as on the toy


# `open` is the truck's; the others are the tries it was picked from.
RAILINGS = {
    "open": Railing(6.2, 6, 1.5),
    "low": Railing(4.2, 6, 1.5),
    "close": Railing(6.2, 10, 1.2),
    "two": Railing(6.2, 6, 1.5, two=True),
}
REAR, FRONT, LYING, WIDE = -27.6, 17.6, ROOF + 1.1, 5.25  # the ladder's ends, its underside and half its width
FOOT, TOP, THICK = 1.0, 0.7, 1.0  # a railing's rail at the foot and at the top, and how thick it is across
SLOPE = 5.0  # the last of a railing comes down to its foot, short of the bar on the cab


def slab(outline, near, far, root):
    """An upright plate along the ladder, its outline as (along, up): light, and darker on the face at `near`, toward
    the rungs. That face is what shows of the railing behind, so the two sides do not run together. It is an object of
    its own, since a vehicle is cut into body and wheels by each object's first material (`owners()` of `parts.py`)."""
    count = len(outline)
    points = [(x, y, z) for y in (near, far) for x, z in outline]
    inner, outer = tuple(range(count)), tuple(range(count, 2 * count))
    edges = [(i, (i + 1) % count, count + (i + 1) % count, count + i) for i in range(count)]
    car.add("rail", points, [outer, *edges], flat("steel", STEEL), root, lined=False)
    car.add("rail_inside", points[:count], [inner], flat("steel_inside", STEEL_INSIDE), root, lined=False)


def side_of_ladder(root, railing, side, half, rear, front, slope):
    """A rail along the foot, one along the top that comes down over the last `slope`, a post at the rear, and the bars
    between them, down and up in turn. Hands back where the bars meet the rails."""
    near, far, width = side * (half - THICK), side * half, railing.bar
    foot, top, bend = LYING, LYING + railing.height, front - slope
    slab([(rear, foot), (front, foot), (front, foot + FOOT), (rear, foot + FOOT)], near, far, root)
    over = [(rear, top - TOP), (bend, top - TOP), (bend, top), (rear, top)]
    if slope:
        over[2:2] = [(front, foot), (front, foot + FOOT)]
    slab(over, near, far, root)
    slab([(rear, foot), (rear + width, foot), (rear + width, top), (rear, top)], near, far, root)
    bay = (bend - rear - width) / railing.bars
    meet = [rear + width / 2 + n * bay for n in range(railing.bars + 1)]
    for n, (x0, x1) in enumerate(itertools.pairwise(meet)):
        z0, z1 = (foot, top) if n % 2 else (top, foot)
        slab([(x0, z0), (x0 + width, z0), (x1 + width, z1), (x1, z1)], near, far, root)
    return meet


def ladder(root, railing):
    """The long ladder lying on its turntable from the tail to the bar on the cab: the bed, a railing along each side,
    and a rung wherever the bars of the railings meet, so that the rungs do not cross the gaps between them."""
    car.loft(
        "turntable",
        [car.plan(-13.0, -24.0, 5.4, 2.2, z) for z in (BOX, LYING - 0.2)],
        flat("turntable", SEAM),
        root,
    )
    lengths = [(railing, WIDE, REAR, FRONT, SLOPE)]
    if railing.two:
        half, middle = railing.bars // 2, (REAR + FRONT - SLOPE) / 2
        inner = replace(railing, height=railing.height - 1.5, bars=half)
        lengths = [
            (replace(railing, bars=half), WIDE, REAR, middle, 0.0),
            (inner, WIDE - THICK, middle, FRONT, SLOPE),
        ]
    for one, half, rear, front, slope in lengths:
        car.box("ladder_bed", (rear, -half, LYING), (front, half, LYING + 0.2), flat("ladder_bed", BED), root)
        for side in (LEFT, RIGHT):
            meet = side_of_ladder(root, one, side, half, rear, front, slope)
        for x in meet:
            low, high = (x, THICK - half, LYING), (x + 1.7, half - THICK, LYING + 1.2)
            car.box("rung", low, high, flat("rung", RUNG), root, lined=False)


def stripe(root):
    """The amber stripe along both sides, over the wheels, from the cab's nose to the tail."""
    amber = flat("amber", AMBER)
    for side in (LEFT, RIGHT):
        for along in ((1.6 - NOSE, PANEL - 0.2), (CAB + 0.2, NOSE - 2.2)):
            van.on_side(SIDES, root, "stripe", side, along, (12.0, 13.9), amber)


def build(lamp="red", railing="open"):
    car.bpy.data.collections.new(car.UNLINED)
    root = car.bpy.data.objects.new("fire_truck", None)
    car.bpy.context.collection.objects.link(root)
    tire, hub = flat("tire", car.TYRE), flat("hub", car.HUB)
    front, rear = cab(root, car.material("lamp", LAMPS[lamp])), box(root)
    for body in (front, rear):
        arches(body, root, tire)
    panel(root)
    wheels(root, tire, hub)
    stripe(root)
    ladder(root, RAILINGS[railing])
    return root


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="fire_truck.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size (16)")
    parser.add_argument("--blend", type=Path, help="also save the scene as this .blend file")
    parser.add_argument("--lamp", choices=LAMPS, default="red", help="the color of the bar on the cab (red)")
    parser.add_argument("--railing", choices=RAILINGS, default="open", help="the long ladder's sides (open)")
    parser.add_argument("--only", choices=CANVASES, action="append", help="one direction (repeatable; all eight)")
    options = parser.parse_args(given)
    views = {name: view for name, view in CANVASES.items() if name in (options.only or CANVASES)}
    van.render("fire_truck", lambda: build(options.lamp, options.railing), views, options)


main()
