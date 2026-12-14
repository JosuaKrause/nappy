"""Models the fire truck in Blender and renders it in the game's eight directions, body and wheels apart.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python fire_truck.py -- --out DIR

How a vehicle is rendered, cut into its body and its wheels, lined and shaded, and how its long shadow is pressed, is
`van.py` of the delivery van (brisk-toad), which runs the police car's and the crowd car's scripts from their folders.
Here are the fire truck's measures, its paint and its parts. Nothing of those scripts is copied. `--lamp blue` gives the
bar on the cab the blue of today's lamp.

What the photos of real fire trucks added is in `ADDED`, and each can be left out by itself (`--without`) or be the only
one there (`--just`). With `--just nothing` it is the truck as it stood before them. What was tried and is not on the
truck is in `TRIED` (`--also`). `--bars` is how many slanted bars a
side of the ladder has, and `--slide` how far each of its sections is slid out of the one round it.
"""

import argparse
import itertools
import math
import sys
import types
from dataclasses import dataclass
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

# The paint of what the photos added. The ladder's whites stand for its steel and for the two grays under it.
WHITE_STEEL, WHITE_STEEL_INSIDE, WHITE_STEEL_RUNG = "eceff2", "9aa3ae", "5d6570"
STRIPE, SHUTTER, SLAT = "efe6d4", "bcc3cb", "98a1ac"
MAT, CHROME, NUT, TUB, LIP, YELLOW = "8b929b", "bac1c9", "6a4a48", "9ca5b0", "d8dde2", "e2b93c"

ADDED = {
    "basket": "the basket over the tail, with the ladder turned round and its turntable behind the cab",
    "nested": "the ladder in three sections, each lying inside the next",
    "white": "the ladder's rails white",
    "axles": "two axles at the rear",
    "stripes": "a white stripe between two amber ones",
    "roof": "the gray mats and the white box on the cab's roof",
    "gear": "two white floodlights and a yellow roll of hose on the box",
    "hubs": "bright hubs",
    "tail": "an amber band across the silver end",
}
TRIED = {
    "shutters": "silver roller shutters on the left side, above the stripes",
    "lamps": "a red lamp on each front corner of the cab's roof",
    "fenders": "a silver edge round each wheel's arch",
}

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


def axles(added):
    """Where the axles stand: today's two, or the rear one as a pair about the same spot."""
    return (AXLE, PAIR[0], PAIR[1]) if "axles" in added else (AXLE, -AXLE)


def arches(body, root, tire, added):
    """Cuts the wheels' arches through the body, dark inside, as the van's are."""
    for x in axles(added):
        arch = car.disc("arch", x, -HALF - 2.0, HALF + 2.0, WHEEL, WHEEL + 0.7, tire, root)
        opening = body.modifiers.new("arch", "BOOLEAN")
        opening.operation, opening.solver, opening.object = "DIFFERENCE", "EXACT", arch
        opening.material_mode = "TRANSFER"
        arch.hide_render = True


def fenders(root, added):
    """A thin silver edge round the upper half of each arch."""
    silver, low, high = flat("fender", CHROME), WHEEL + 0.6, WHEEL + 1.5
    for x, side in itertools.product(axles(added), (LEFT, RIGHT)):
        turns = [math.pi * n / 16 for n in range(17)]
        rim = [(x + r * math.cos(t), side * (HALF + 0.05), WHEEL + r * math.sin(t)) for r in (low, high) for t in turns]
        faces = [(n, n + 1, 18 + n, 17 + n) for n in range(16)]
        car.add("fender", rim, faces, silver, root, lined=False)


def wheels(root, tire, hub, added):
    bright, nut = "hubs" in added, flat("nut", NUT)
    for x in axles(added):
        car.disc("well", x, 3.6 - HALF, HALF - 3.6, WHEEL, WHEEL + 0.6, tire, root, lined=False)
        for side in (LEFT, RIGHT):
            inside, outside = side * (HALF - 3.6), side * (HALF + 0.9)
            car.disc("wheel", x, inside, outside, WHEEL, WHEEL, tire, root, lined=False)
            car.disc("hub", x, outside, outside + side * 0.1, WHEEL, WHEEL * 0.45, hub, root, lined=False)
            if bright:
                car.disc("hub", x, outside, outside + side * 0.2, WHEEL, WHEEL * 0.16, nut, root, lined=False)


def cab(root, lamp, added):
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
    for side in (LEFT, RIGHT):
        near, far = sorted((side * 8.4, side * 11.6))
        if "lamps" in added:
            car.box("corner_lamp", (26.0, near, ROOF), (27.9, far, ROOF + 1.6), lamp, root, lined=False)
        if "roof" in added:
            near, far = sorted((side * 6.6, side * 11.4))
            car.box("mat", (10.6, near, ROOF), (18.6, far, ROOF + 0.1), flat("mat", MAT), root, lined=False)
    if "roof" in added and "basket" in added:  # else the ladder lies there
        car.box("roof_box", (11.2, -5.0, ROOF), (18.0, 5.0, ROOF + 2.2), white, root)
    return lower


def panel(root):
    """The silver pump panel between the cab and the box, with its dials, and the hose reel on it."""
    silver, seam = car.material("panel", SILVER), flat("dials", SEAM)
    car.box("pump", (PANEL, 0.5 - HALF, SILL), (CAB, HALF - 0.5, DECK), silver, root)
    for side in (LEFT, RIGHT):
        for x in (2.0, 5.4):
            van.on_side(SIDES, root, "dial", side, (x, x + 1.8), (14.2, 16.4), seam, proud=-0.2)
        van.on_side(SIDES, root, "valves", side, (1.8, 7.4), (7.0, 9.0), seam, proud=-0.2)


def box(root, added):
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
        locker = (-3.4 if "axles" in added else -9.0, -1.2)
        van.on_side(SIDES, root, "locker", side, locker, (4.6, 10.2 if "stripes" in added else 11.2), dark)
    for along in ((-27.0, -15.4), (-13.4, -1.8)):
        if "shutters" in added:
            van.on_side(SIDES, root, "shutter", LEFT, along, (15.8, 19.8), flat("shutter", SHUTTER))
            van.on_side(SIDES, root, "slat", LEFT, along, (17.1, 18.4), flat("slat", SLAT), proud=0.2)
        else:
            van.on_side(SIDES, root, "locker", LEFT, along, (15.2, 19.2), dark)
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
    if "tail" in added:
        low, high = (-NOSE - 0.3, 3.0 - HALF, 15.0), (-NOSE, HALF - 3.0, 18.6)
        car.box("end_band", low, high, flat("amber_end", AMBER), root, lined=False)
        low, high = (-NOSE - 0.4, 3.0 - HALF, 16.3), (-NOSE, HALF - 3.0, 17.3)
        car.box("end_line", low, high, dark, root, lined=False)
    for side in (LEFT, RIGHT):
        van.corner_lamp(SIDES, root, -1.0, side, (5.8, 11.4), 1.4, 4.0, flat("housing", HOUSING))
        van.corner_lamp(PROUD, root, -1.0, side, (6.8, 10.4), 1.4, 3.6, flat("tail_lamp", TAIL_LAMP))
    car.box(
        "bumper", (-NOSE - 0.2, -HALF, SILL), (2.0 - NOSE, HALF, SILL + 2.4), flat("skirt", SKIRT), root, lined=False
    )
    return made


def gear(root):
    """What lies on the box beside the ladder: two white floodlights on each side, and a yellow roll of hose."""
    white, yellow = car.material("flood", WHITE), car.material("roll", YELLOW)
    for side in (LEFT, RIGHT):
        near, far = sorted((side * 6.6, side * 9.4))
        for x in (-10.4, -14.6):
            car.box("flood", (x, near, BOX), (x + 2.6, far, BOX + 2.6), white, root, lined=False)
        car.box("roll", (-19.8, near, BOX), (-16.2, far, BOX + 1.8), yellow, root, lined=False)


@dataclass(frozen=True)
class Lies:
    """How the long ladder lies: its heel on the turntable, its tip and the turntable's two ends, and how long the
    slope is in which its top rail comes down at the tip."""

    heel: float
    tip: float
    turntable: tuple
    slope: float


@dataclass(frozen=True)
class Section:
    """One ladder of those that lie in one another: half its width, how thick its railings are, its foot and its top,
    its ends along the truck, from the heel to the tip, and whether its bars and its foot are drawn."""

    half: float
    thick: float
    foot: float
    top: float
    heel: float
    tip: float
    barred: bool


PAIR = (-9.8, -21.4)  # the rear axles, when there are two
LYING, WIDE, TALL = ROOF + 1.1, 5.25, 6.2  # the ladder's underside, half its width and the height of its railings
FORWARD = Lies(-27.6, 17.6, (-13.0, -24.0), 5.0)  # its tip at the cab, short of the bar: the toy's way
BACKWARD = Lies(8.5, -21.8, (8.0, 0.6), 0.0)  # its tip at the tail, with the basket on it: the real trucks' way
FOOT, TOP, BAR = 1.0, 0.7, 1.5  # how high a railing's rail is at its foot and at its top, and a bar's width
STEP = types.SimpleNamespace(inward=0.8, up=0.6, out=1.0)  # from one section to the one inside it


def slab(outline, near, far, root, outside, inside):
    """An upright plate along the ladder, its outline as (along, up): light, and darker on the face at `near`, toward
    the rungs. That face is what shows of the railing behind, so the two sides do not run together. It is an object of
    its own, since a vehicle is cut into body and wheels by each object's first material (`owners()` of `parts.py`)."""
    count = len(outline)
    points = [(x, y, z) for y in (near, far) for x, z in outline]
    inner, outer = tuple(range(count)), tuple(range(count, 2 * count))
    edges = [(i, (i + 1) % count, count + (i + 1) % count, count + i) for i in range(count)]
    car.add("rail", points, [outer, *edges], outside, root, lined=False)
    car.add("rail_inside", points[:count], [inner], inside, root, lined=False)


def side_of_ladder(root, section, side, bars, slope, paint):
    """A rail along the foot, one along the top that comes down over the last `slope`, a post at the heel, and the bars
    between them, down and up in turn. Hands back where the bars meet the rails."""
    near, far, foot, top = side * (section.half - section.thick), side * section.half, section.foot, section.top
    ahead = math.copysign(1.0, section.tip - section.heel)
    long = abs(section.tip - section.heel)
    width = BAR if long > 40.0 and bars <= 6 else 1.3
    bend = long - slope

    def plate(outline):
        slab([(section.heel + ahead * along, up) for along, up in outline], near, far, root, *paint)

    if section.barred:
        plate([(0.0, foot), (long, foot), (long, foot + FOOT), (0.0, foot + FOOT)])
    over = [(0.0, top - TOP), (bend, top - TOP), (bend, top), (0.0, top)]
    if slope:
        over[2:2] = [(long, foot), (long, foot + FOOT)]
    plate(over)
    plate([(0.0, foot), (width, foot), (width, top), (0.0, top)])
    bay = (bend - width) / bars
    meet = [width / 2 + n * bay for n in range(bars + 1)]
    for n, (x0, x1) in enumerate(itertools.pairwise(meet)):
        z0, z1 = (foot, top) if n % 2 else (top, foot)
        if section.barred:
            plate([(x0, z0), (x0 + width, z0), (x1 + width, z1), (x1, z1)])
    return [section.heel + ahead * at for at in meet]


def sections(lies, added, slide):
    """The ladders from the outer one inward. Each is narrower than the one round it, has its top rail a little higher
    and ends a little further out. Only the outer one's bars and foot are drawn, unless the others are slid out."""
    count, ahead = 3 if "nested" in added else 1, math.copysign(1.0, lies.tip - lies.heel)
    return [
        Section(
            WIDE - n * STEP.inward,
            1.0 if count == 1 else 0.7,
            LYING,
            LYING + TALL + n * STEP.up,
            lies.heel + ahead * n * slide,
            lies.tip + ahead * (n * slide - (count - 1 - n) * STEP.out),
            n == 0 or slide > 0.0,
        )
        for n in range(count)
    ]


def ladder(root, added, bars, slide):
    """The long ladder lying on its turntable: the bed, a railing along each side of each section, and a rung wherever
    the bars of the railings meet, so that the rungs do not cross the gaps between them."""
    turned = "basket" in added
    lies = BACKWARD if turned else FORWARD
    front, rear = lies.turntable
    car.loft(
        "turntable",
        [car.plan(front, rear, 5.4, 2.2, z) for z in (DECK if turned else BOX, LYING - 0.2)],
        flat("turntable", SEAM),
        root,
    )
    steel, inside = (WHITE_STEEL, WHITE_STEEL_INSIDE) if "white" in added else (STEEL, STEEL_INSIDE)
    made = sections(lies, added, slide)
    for n, section in enumerate(made):
        paint = [flat("steel", (steel, WHITE_STEEL_INSIDE, STEEL)[n]), flat("steel_inside", inside)]
        (low, high), half, foot = sorted((section.heel, section.tip)), section.half, section.foot + 0.1 * n
        car.box("ladder_bed", (low, -half, foot), (high, half, foot + 0.2), flat("ladder_bed", BED), root)
        for side in (LEFT, RIGHT):
            meet = side_of_ladder(root, section, side, bars, lies.slope, paint)
        for x in meet:
            wide = 1.2 if turned else 1.7
            at = x if section.tip > section.heel else x - wide
            low, high = (at, section.thick - half, foot), (at + wide, half - section.thick, foot + 1.2)
            car.box("rung", low, high, flat("rung", WHITE_STEEL_RUNG if "white" in added else RUNG), root, lined=False)
    if turned:
        basket(root, made[-1].tip)


def basket(root, front):
    """The basket on the ladder's tip: a gray tub with cut corners, open and dark inside, with a light rail round it."""
    rear, half, floor, rim = front - 7.6, 7.2, 23.2, 29.4
    tub, light, dark = car.material("tub", TUB), flat("rim", LIP), flat("tub_inside", BED)

    def ring(inset, z):
        return car.plan(front - inset, rear + inset, half - inset, 2.0, z)

    car.loft("basket", [ring(0.0, floor), ring(0.0, rim - 1.2)], tub, root)
    van.unlined(car.loft("basket_rail", [ring(0.0, rim - 1.2), ring(0.0, rim)], light, root))
    van.unlined(car.loft("basket_inside", [ring(1.1, rim - 0.1), ring(1.1, rim + 0.05)], dark, root))


def stripe(root, added):
    """The stripe along both sides, from the cab's nose to the tail: amber and over the wheels, or a white one between
    two amber ones, the lowest of which the wheels' arches cut."""
    amber, rows = flat("amber", AMBER), [((12.0, 13.9), None)]
    if "stripes" in added:
        # Each is a row of the side view.
        rows = [((10.6, 11.9), amber), ((11.9, 13.2), flat("stripe", STRIPE)), ((13.2, 14.5), amber)]
    for side in (LEFT, RIGHT):
        for along in ((1.6 - NOSE, PANEL - 0.2), (CAB + 0.2, NOSE - 2.2)):
            for up, paint in rows:
                van.on_side(SIDES, root, "stripe", side, along, up, paint or amber)


def build(added, lamp="red", bars=6, slide=0.0):
    car.bpy.data.collections.new(car.UNLINED)
    root = car.bpy.data.objects.new("fire_truck", None)
    car.bpy.context.collection.objects.link(root)
    tire, hub = flat("tire", car.TYRE), flat("hub", CHROME if "hubs" in added else car.HUB)
    front, rear = cab(root, car.material("lamp", LAMPS[lamp]), added), box(root, added)
    for body in (front, rear):
        arches(body, root, tire, added)
    panel(root)
    wheels(root, tire, hub, added)
    stripe(root, added)
    if "fenders" in added:
        fenders(root, added)
    if "gear" in added:
        gear(root)
    ladder(root, added, bars, slide)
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
    parser.add_argument("--bars", type=int, default=6, help="slanted bars on each side of the long ladder (6)")
    parser.add_argument("--slide", type=float, default=0.0, help="how far each section is slid out of the next (0)")
    words = "; ".join(f"{name}, {what}" for name, what in ADDED.items())
    parser.add_argument(
        "--without", choices=ADDED, action="append", default=[], help=f"leave out (repeatable): {words}"
    )
    parser.add_argument("--just", choices=[*ADDED, "nothing"], action="append", help="add only this (repeatable)")
    words = "; ".join(f"{name}, {what}" for name, what in TRIED.items())
    parser.add_argument("--also", choices=TRIED, action="append", default=[], help=f"add (repeatable): {words}")
    parser.add_argument("--only", choices=CANVASES, action="append", help="one direction (repeatable; all eight)")
    options = parser.parse_args(given)
    views = {name: view for name, view in CANVASES.items() if name in (options.only or CANVASES)}
    added = set(options.just or ADDED) - {"nothing", *options.without} | set(options.also)
    # A ladder slid out is for the picture alone: the long shadow, built after it, has the ladder as it drives.
    slides = itertools.chain([options.slide], itertools.repeat(0.0))
    reach = 4 * math.ceil(options.slide)
    views = {name: (heading, wide + reach, high + reach, low) for name, (heading, wide, high, low) in views.items()}
    van.render("fire_truck", lambda: build(added, options.lamp, options.bars, next(slides)), views, options)


main()
