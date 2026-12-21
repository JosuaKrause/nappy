"""Models the riot van of the night raid, a heavy van with bars over every window, in the game's eight directions.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python riot_van.py -- --out DIR

Its body is its own. The camera, the light, the steps of color, the lines, the cut into body and wheels and the long
shadow are those of the delivery van and the police car, and the tools that cut, press and turn a piece are those of the
unmarked van (brisk-toad), all run from their own folders; nothing of them is copied.

Under DIR there are:

- `shut/`: the van as the raid parks it, and its long shadow;
- `right/` and `left/`: that side's door slid open on the room behind it, in the directions that show that side, and
  from the front and behind;
- `lamps/`: the van as it is parked, with a bar of blue lamps on its roof, which today's drawing does not have;
- `mesh/`: the same with a fine mesh for the bars, heading east, the way that was tried first.

In each, `riot_van_<direction>_body.png`, `_wheels.png` and the two put together, and the same finer in `large/`.
"""

import argparse
import functools
import itertools
import math
import sys
import types
from pathlib import Path

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
UNMARKED = EVIDENCE / "brisk-toad-blender-unmarked-van-2026-12-14" / "unmarked_van.py"


def unmarked_van():
    """The unmarked van's script as a module, without its closing call of its own `main()`."""
    module = types.ModuleType("unmarked_van")
    module.__file__ = str(UNMARKED)
    sys.modules[module.__name__] = module
    exec(compile(UNMARKED.read_text(encoding="utf-8").removesuffix("main()\n"), str(UNMARKED), "exec"), module.__dict__)
    return module


tools = unmarked_van()
van, car, flat = tools.van, tools.car, tools.flat
RIGHT, LEFT, BLOCK = tools.RIGHT, tools.LEFT, tools.BLOCK

# The van's measures in the game's pixels, the nose toward +x and its right side at negative y. With its ram and its
# rear step it is 50 long, with its running boards 30 wide, and its axles stand 13 from its middle, as today's
# (`riot_van.svg`, `riot_van_front.svg`).
NOSE, REAR, HALF = 21.2, -23.8, 13.0
SILL, SHOULDER, EAVES, ROOF = 4.0, 13.0, 23.6, 25.4
LEAN = 0.09  # how much narrower the sides get with each pixel of height over the shoulder
LIP, FOOT, TOP = (NOSE - 0.7, 14.0), (NOSE - 5.4, 15.0), (NOSE - 8.4, EAVES)
WHEEL, AXLES = 5.7, (13.0, -13.0)
# The side's windows as far as their cages reach, along and up: the cab's, the side door's and the long one behind it.
# Every bar is a pixel wide and fills one column of the picture seen from the side.
CAB_WINDOW, DOOR_WINDOW, REAR_WINDOW = (7.0, 14.0), (-4.0, 3.0), (-21.0, -8.0)
WINDOW_UP = (15.2, 21.8)
CAB_DOOR, DOOR, DOOR_UP = (5.9, 15.4), (-5.4, 4.4), (6.6, 22.4)
AIR, OUT, BACK = 0.4, 2.3, 11.4  # the air round the sliding door, and how far it goes out and then back
BULKHEAD, ROOM_END, WALL, FLOOR, CEILING = 5.0, 1.2 + REAR, 11.0, 6.8, 22.6

# From `art/events/riot_van*.svg`: the paint, the roof, the doors, the glass, the bars, the sill, the lamps, the grille.
PAINT, TOPSIDE, DOORS, GLASS, BARS, BLACK = "39414f", "48515f", "2f3641", "1d222b", "7a8494", "221f28"
HEADLAMP, TAIL_LAMP, LOUVER, HOLLOW = "e8ddc8", "c4503c", "8a95a4", "17151a"
STEEL, FRAME, RAIL, FLARE, BLUE = "4a4d57", "565e6c", "2a303a", "363d49", "4a7fc4"
LINING, FLOORING, RIDGE, SEAT, TUBE = "5c6068", "77726c", "8a857e", "8a6450", "9a9da4"

# (canvas width, canvas height, empty rows under the drawing): today's own canvases, but for the two ends',
# which are 2 wider for an open door.
CANVASES = van.headings(side=(54, 38, 0), aslant=(56, 50, 0), end=(36, 50, 1))
SHOWS = tools.SHOWS


def half_at(up):
    """Half the van's width at a height: upright to the shoulder, and from there on narrower."""
    return HALF - LEAN * max(0.0, up - SHOULDER)


# The unmarked van's tools read the measures of the van they work on from their own file.
tools.HALF, tools.WHEEL, tools.half_at = HALF, WHEEL, half_at


def block(made, name, place, along, up, lift, stuff):
    """A box on a face of the van: `place(along, up, lift)` gives a point of that face and how far it stands off it."""
    corners = [(along[0], up[0]), (along[1], up[0]), (along[1], up[1]), (along[0], up[1])]
    return made.solid(name, [place(*at, out) for out in lift for at in corners], BLOCK, stuff)


def cage(made, place, along, up, uprights, lift=(0.5, 1.1)):
    """A cage over a window: a frame standing off the sheet on four stubs, and upright bars, given by their two edges,
    or in their place the wires of a fine mesh."""
    (x0, x1), (z0, z1) = along, up
    edge, thin, wide = flat(FRAME), (lift[1] - 0.45, lift[1] - 0.1), 0.7 if made.mesh else 0.9
    for spot in (((x0, x0 + wide), up), ((x1 - wide, x1), up), (along, (z0, z0 + wide)), (along, (z1 - wide, z1))):
        block(made, "cage", place, *spot, lift, edge)
    for edges in wires(up) if made.mesh else ():
        block(made, "cage_bar", place, (x0 + 0.2, x1 - 0.2), edges, thin, made.bars)
    for edges in wires(along) if made.mesh else uprights:
        block(made, "cage_bar", place, edges, (z0 + 0.2, z1 - 0.2), (lift[1] - 0.35, lift[1]), made.bars)
    for x, z in itertools.product((x0 + 0.1, x1 - 0.9), (z0 + 0.1, z1 - 0.9)):
        block(made, "cage_stub", place, (x, x + 0.8), (z, z + 0.8), (-0.3, lift[0] + 0.1), flat(BLACK))


def bars(*starts):
    """Upright bars a pixel wide, by where each starts."""
    return [(start, start + 1.0) for start in starts]


def wires(along, step=1.4, wide=0.35):
    """The wires of a fine mesh."""
    count = round((along[1] - along[0]) / step)
    return [(along[0] + step * n - wide / 2.0, along[0] + step * n + wide / 2.0) for n in range(1, count)]


def on_flank(side, shift=(0.0, 0.0)):
    """Places a point on one side of the van."""
    return lambda x, z, lift: (x + shift[0], side * (half_at(z) + shift[1] + lift), z)


def barred_window(made, body, side, along, uprights, shift=(0.0, 0.0)):
    """A window set into the side with its cage over it. `body` is what it is cut out of."""
    place = on_flank(side, shift)
    glass = [place(x, z, lift) for lift in (-0.6, 1.0) for x, z in tools.rectangle(along, WINDOW_UP, 0.5)]
    made.cut(body, made.solid("window", glass, BLOCK, flat(GLASS)))
    cage(made, place, along, WINDOW_UP, uprights)


# ---------------------------------------------------------------- the outside ---


def shell(made):
    """One skin from the sill to the eaves, with a short blunt nose, and over it the armored roof."""

    def ring(front, up, inset=0.0):
        return car.plan(front, REAR + inset, half_at(up) - inset, 1.2, up)

    rings = [ring(NOSE - 0.5, SILL, 0.4), ring(NOSE, 5.4), ring(NOSE, 12.4), ring(*LIP), ring(*FOOT), ring(*TOP)]
    body = van.unlined(car.loft("body", rings, made.paint, made.root))
    for side in (RIGHT, LEFT):
        corners = [(x, side * (half_at(z) - 0.1), z) for x, z in ((NOSE - 0.6, 12.4), LIP, FOOT, TOP)]
        for start, end in itertools.pairwise(corners):
            made.rod("fold", start, end, 0.5, made.line)
        for x, high in ((NOSE - 0.5, 12.4), (REAR + 0.5, EAVES)):
            made.rod("fold", (x, side * (HALF - 0.6), 5.0), (x, side * (half_at(high) - 0.6), high), 0.5, made.line)
        # The rail that takes the knocks, all along the side but for the doors.
        for along in ((REAR + 0.4, DOOR[0] - 0.9), (CAB_DOOR[1] + 0.4, NOSE - 0.8)):
            made.plate("rail", side, along, (11.4, 12.6), flat(RAIL), 0.4)
    made.rod("fold", (LIP[0], 1.5 - HALF, LIP[1]), (LIP[0], HALF - 1.5, LIP[1]), 0.5, made.line)
    roof(made)
    return body


def roof(made):
    """The roof's plate, its edge standing up all round, a hatch with its lid and hinges, vents, and a visor."""
    edge, topside, dark = half_at(EAVES), car.material("roof", TOPSIDE), flat(BLACK)
    crown = [
        car.plan(TOP[0] - back, REAR + inset, edge - inset, 1.2, up)
        for back, inset, up in ((-0.5, -0.1, EAVES - 0.2), (-0.5, -0.1, EAVES + 0.7), (1.2, 1.4, ROOF))
    ]
    van.unlined(car.loft("roof", crown, topside, made.root))
    for side in (RIGHT, LEFT):
        made.across("gutter", side, (REAR + 0.6, edge - 0.2, EAVES - 0.5), (TOP[0], edge + 0.4, EAVES), made.line)
    # The seams of the plates, and the rivets along them.
    for x in (-12.6, 8.4):
        made.box("roof_seam", (x - 0.3, 1.6 - edge, ROOF - 0.2), (x + 0.3, edge - 1.6, ROOF + 0.08), made.line)
        for y in range(-9, 10, 3):
            made.box("rivet", (x + 0.7, y - 0.25, ROOF), (x + 1.2, y + 0.25, ROOF + 0.2), flat(STEEL))
    # The hatch.
    made.box("hatch_rim", (-6.2, -5.0, ROOF - 0.1), (3.2, 5.0, ROOF + 0.35), made.line)
    made.box("hatch", (-5.4, -3.8, ROOF), (2.4, 3.8, ROOF + 0.6), topside)
    for y in (-2.6, 2.6):
        made.box("hatch_hinge", (-6.8, y - 0.7, ROOF), (-5.0, y + 0.7, ROOF + 1.2), flat(STEEL))
    made.box("hatch_handle", (0.6, -1.2, ROOF + 0.6), (1.2, 1.2, ROOF + 1.2), dark)
    for y in (-5.2, 5.2):
        made.box("vent", (-19.6, y - 2.2, ROOF - 0.1), (-15.2, y + 2.2, ROOF + 0.9), car.material("vent", STEEL))
        for n in range(3):
            x = -18.9 + 1.4 * n
            made.box("vent_slot", (x, y - 1.8, ROOF + 0.8), (x + 0.6, y + 1.8, ROOF + 0.95), dark)
    # The visor over the windshield.
    low, far = TOP[0] - 0.6, TOP[0] + 2.2
    points = [(x, y, z) for z in (EAVES - 0.2, EAVES + 0.6) for x, y in ((low, 0), (far, 0), (far, 1), (low, 1))]
    spots = [(x, (edge - 1.4) * (2 * y - 1), z - (0.5 if x == far else 0.0)) for x, y, z in points]
    made.solid("visor", spots, BLOCK, topside)


def lamps(made):
    """The bar of lamps that today's drawing does not have: two blue ones on a dark foot, over the cab."""
    made.box("bar", (6.6, -9.2, ROOF - 0.1), (10.2, 9.2, ROOF + 0.7), flat(BLACK))
    for side in (RIGHT, LEFT):
        low, far = (6.8, 1.2, ROOF + 0.7), (10.0, 9.0, ROOF + 2.5)
        made.across("lamp", side, low, far, car.material("blue", BLUE))


def arches_and_wheels(made, body):
    """The wheels, steel ones of a truck with round holes and a heavy hub, in arches with a flare over each."""
    tire, steel, hole = flat(car.TYRE), car.material("steel", "504e57"), flat(HOLLOW)
    proud = tools.PROUD
    rubber = [(0.0, -4.2), (WHEEL, -4.2), (WHEEL, proud - 0.7), (WHEEL - 0.6, proud), (3.7, proud), (3.5, -0.9)]
    dish = [(3.55, proud + 0.03), (3.3, -0.5), (2.5, -0.6), (1.6, -0.1), (1.4, proud + 0.1), (0.0, proud + 0.1)]
    cap = [(1.0, proud + 0.1), (0.8, proud + 0.45), (0.0, proud + 0.55)]
    for x, side in itertools.product(AXLES, (RIGHT, LEFT)):
        out = side * (HALF + 2.0)
        clear = WHEEL + tools.CLEAR
        made.cut(body, car.disc("well", x, side * 8.4, out, WHEEL, clear, tire, made.root, lined=False))
        made.on_axle("wheel", x, side, rubber, tire)
        made.on_axle("hub.dish", x, side, dish, steel)
        made.on_axle("hub.cap", x, side, cap, flat("35333b"), 16)
        for n in range(tools.HOLES):
            middle = math.radians(90.0) + math.tau * n / tools.HOLES
            ring = [math.tau * a / 10 for a in range(10)]
            at = [
                (2.45 * math.cos(middle) + 0.75 * math.cos(a), 2.45 * math.sin(middle) + 0.75 * math.sin(a))
                for a in ring
            ]
            spots = [(x + a, side * (HALF - 0.36), WHEEL + b) for a, b in at]
            made.solid("hub.hole", spots, [tuple(range(10))], hole)
            nut = middle + math.tau / tools.HOLES / 2.0
            a, b = x + 1.75 * math.cos(nut), WHEEL + 1.75 * math.sin(nut)
            made.across("hub.nut", side, (a - 0.2, HALF - 0.2, b - 0.2), (a + 0.2, HALF + 0.2, b + 0.2), flat(STEEL))
        # The blocks of the tread, where they come round the shoulder of the tire.
        for n in range(20):
            turn = math.tau * n / 20
            points = []
            for lift in (proud - 0.9, proud + 0.05):
                for radius, off in (
                    (WHEEL - 1.1, -0.07),
                    (WHEEL - 0.05, -0.07),
                    (WHEEL - 0.05, 0.07),
                    (WHEEL - 1.1, 0.07),
                ):
                    a = turn + off
                    points.append((x + radius * math.cos(a), side * (HALF + lift), WHEEL + radius * math.sin(a)))
            made.solid("wheel.tread", points, BLOCK, flat("34313a"))
        flare(made, x, side)


def flare(made, x, side):
    """The steel lip over a wheel, from the sill up and round and down again."""
    count, inner, outer = 18, WHEEL + 0.1, WHEEL + 1.0
    low = math.asin((SILL + 0.3 - WHEEL) / outer)
    points, faces = [], []
    for n in range(count + 1):
        turn = low + (math.pi - 2.0 * low) * n / count
        for radius, lift in ((inner, -0.5), (inner, 0.55), (outer, 0.55), (outer, -0.5)):
            points.append((x + radius * math.cos(turn), side * (HALF + lift), WHEEL + radius * math.sin(turn)))
    for n in range(count):
        a, b = 4 * n, 4 * n + 4
        faces += [(a + k, a + (k + 1) % 4, b + (k + 1) % 4, b + k) for k in range(4)]
    made.solid(
        "flare", points, [*faces, (0, 1, 2, 3), tuple(4 * count + k for k in range(4))], car.material("flare", FLARE)
    )


def face(made, body):
    """The front: the windshield behind its bars, the hood, the grille, the lamps in their guards, and the ram."""
    dark, steel = flat(BLACK), car.material("trim", STEEL)
    slope = math.hypot(TOP[0] - FOOT[0], TOP[1] - FOOT[1])
    way = (TOP[0] - FOOT[0]) / slope, (TOP[1] - FOOT[1]) / slope

    def shield(across, up, lift):
        """A point on the windshield: pixels across it, pixels up it from its foot, and how far out of it."""
        return FOOT[0] + way[0] * up + way[1] * lift, across, FOOT[1] + way[1] * up - way[0] * lift

    for side in (RIGHT, LEFT):
        near, far = sorted((side * 0.35, side * 10.4))
        pane = [shield(*at, lift) for lift in (-0.5, 1.0) for at in tools.rectangle((near, far), (0.9, slope - 0.5))]
        made.cut(body, made.solid("windshield", pane, BLOCK, flat(GLASS)))
    across, up = (-11.0, 11.0), (0.5, slope - 0.4)
    cage(made, shield, across, up, bars(-8.0, -5.0, -2.0, 1.0, 4.0, 7.0), (1.1, 1.8))
    # The hood: its gap, two rows of slots for the air, and the hinges of the cage above it.
    for side in (RIGHT, LEFT):
        for back, high in ((3.4, 14.8), (1.9, 14.5)):
            made.across("hood_slot", side, (LIP[0] - back, 2.4, 14.0), (LIP[0] - back + 0.8, 8.0, high), dark)
    # The grille is a hole in the nose with bars in it.
    made.cut(body, made.box("grille", (NOSE - 1.6, -5.6, 7.6), (NOSE + 1.0, 5.6, 12.0), flat(HOLLOW)))
    for low in (8.0, 9.4, 10.8):
        made.box("louver", (NOSE - 1.0, -5.6, low), (NOSE - 0.2, 5.6, low + 0.75), flat(LOUVER))
    for side in (RIGHT, LEFT):
        made.across("lamp_housing", side, (NOSE - 1.0, 6.8, 7.8), (NOSE + 0.4, 11.4, 11.6), dark)
        made.across("lens", side, (NOSE - 0.8, 7.4, 8.4), (NOSE + 0.6, 10.8, 11.0), flat(HEADLAMP))
        made.across("lamp_guard", side, (NOSE + 0.9, 9.0, 8.0), (NOSE + 1.2, 9.3, 11.4), dark)
        made.plate("marker", side, (NOSE - 2.6, NOSE - 1.0), (9.0, 10.2), flat("8f7440"), 0.2)
        # The frame the ram hangs on.
        made.across("ram_arm", side, (NOSE - 1.0, 6.0, 4.4), (NOSE + 2.0, 7.4, 6.6), dark)
        # Its two uprights, braced back to the nose.
        made.across("ram_post", side, (NOSE + 2.1, 4.9, 6.2), (NOSE + 3.1, 6.1, 12.9), steel)
        made.rod("ram_brace", (NOSE + 2.6, side * 5.5, 12.4), (NOSE - 0.2, side * 5.5, 12.4), 0.8, steel)
    # The ram: a beam of steel with its edge forward and its ends swept back, and a tube across the uprights.
    wing, tip, low, high = 8.4, 12.9, 3.4, 7.4
    plan = [(NOSE + 1.2, -wing), (NOSE - 1.2, -tip), (NOSE + 0.6, -tip), (NOSE + 3.2, -wing)]
    plan += [(NOSE + 3.2, wing), (NOSE + 0.6, tip), (NOSE - 1.2, tip), (NOSE + 1.2, wing)]
    points = [(x, y, low) for x, y in plan] + [(x, y, high) for x, y in plan]
    rim = [(n, (n + 1) % 8, 8 + (n + 1) % 8, 8 + n) for n in range(8)]
    level = [(0, 1, 2, 3), (0, 3, 4, 7), (4, 5, 6, 7)]
    made.solid("ram", points, [*rim, *level, *(tuple(8 + n for n in side) for side in level)], steel)
    made.box("ram_edge", (NOSE + 3.0, -wing, 5.0), (NOSE + 3.5, wing, 5.9), dark)
    made.box("ram_tube", (NOSE + 2.1, -8.2, 12.2), (NOSE + 3.1, 8.2, 13.1), steel)


def rear(made, body):
    """Behind: two doors with a barred window each, their hinges and bolt, the lamps, a blank plate and a step."""
    dark, steel = flat(BLACK), car.material("trim", STEEL)

    def back(across, up, lift):
        return REAR - lift, across, up

    doors = made.box("rear_doors", (REAR - 0.3, -10.4, 6.4), (REAR + 0.6, 10.4, 22.6), car.material("doors", DOORS))
    for side in (RIGHT, LEFT):
        along = tuple(sorted((side * 1.0, side * 10.0)))
        glass = [back(*at, lift) for lift in (-0.5, 1.0) for at in tools.rectangle(along, WINDOW_UP, 0.5)]
        for piece in (doors, body):
            made.cut(piece, made.solid("rear_window", glass, BLOCK, flat(GLASS)))
        cage(made, back, along, WINDOW_UP, bars(*((4.0, 6.0) if side == LEFT else (-5.0, -7.0))), (0.8, 1.4))
        for low in (8.0, 13.2):
            made.across("hinge", side, (REAR - 0.8, 9.4, low), (REAR + 0.2, 11.4, low + 1.0), dark)
        made.across("lamp_housing", side, (REAR - 0.4, 10.9, 7.0), (REAR + 1.6, HALF + 0.1, 12.2), dark)
        made.across("tail_lamp", side, (REAR - 0.6, 11.1, 7.6), (REAR + 1.3, HALF + 0.2, 11.6), flat(TAIL_LAMP))
        # The bolt that shuts each door: a rod from top to bottom, with its handle.
        made.across("bolt", side, (REAR - 0.8, 0.5, 6.6), (REAR - 0.3, 0.9, 15.0), steel)
    made.box("rear_seam", (REAR - 0.4, -0.25, 6.4), (REAR + 0.2, 0.25, 22.6), made.line)
    made.box("rear_handle", (REAR - 1.2, 0.6, 12.0), (REAR - 0.6, 3.2, 12.8), dark)
    made.box("number_plate", (REAR - 0.6, -7.4, 8.6), (REAR - 0.2, -3.0, 10.6), flat("7d776b"))
    # The step across the back, with the teeth that keep a boot from slipping.
    made.box("rear_step", (REAR - 1.2, 0.6 - HALF, 3.6), (REAR + 1.6, HALF - 0.6, 5.6), steel)
    for n in range(9):
        y = -11.2 + 2.6 * n
        made.box("tooth", (REAR - 1.0, y, 5.5), (REAR - 0.1, y + 1.4, 5.8), dark)
    made.rod("exhaust", (REAR + 5.0, 7.2, 3.2), (REAR + 0.2, 7.2, 3.2), 1.2, flat("3a3236"))


def flanks(made, body):
    """What is on both sides alike: the armored skirt, the cab's door, the windows, the doorway, the running board."""
    dark, steel = flat(BLACK), car.material("trim", STEEL)
    (x0, x1), (z0, z1) = DOOR, DOOR_UP
    for side in (RIGHT, LEFT):
        for along in ((AXLES[1] + 6.6, AXLES[0] - 6.6), (REAR + 0.5, AXLES[1] - 6.6), (AXLES[0] + 6.6, NOSE - 0.4)):
            made.plate("skirt", side, along, (SILL, 6.2), dark, 0.12, 0.6)
        made.gap(body, side, CAB_DOOR, (6.2, 22.4))
        barred_window(made, body, side, CAB_WINDOW, bars(9.0, 11.0))
        barred_window(made, body, side, REAR_WINDOW, bars(-18.0, -15.0, -12.0))
        made.plate("handle", side, (6.8, 8.8), (12.9, 13.8), dark, 0.5)
        # A row of bolts under the long window, where the plate is fixed on.
        for n in range(5):
            x = -20.4 + 2.8 * n
            made.plate("bolt_head", side, (x, x + 0.5), (13.6, 14.1), flat(STEEL), 0.2)
        # The mirror, as a truck's, on two arms.
        for up in (16.6, 20.4):
            made.rod("mirror_arm", (14.2, side * half_at(up), up), (15.4, side * (HALF + 1.2), up), 0.45, dark)
        made.across("mirror", side, (15.0, HALF + 0.6, 15.6), (15.9, HALF + 2.5, 21.4), dark)
        # The running board between the wheels, on its brackets, and a rung to the cab.
        made.across("board", side, (-6.2, HALF - 0.4, 3.2), (6.2, HALF + 1.8, 4.0), steel)
        for n in range(6):
            x = -5.6 + 2.1 * n
            made.across("tooth", side, (x, HALF + 0.5, 3.9), (x + 1.2, HALF + 1.4, 4.2), dark)
        for x in (-4.6, 3.8):
            made.across("bracket", side, (x, HALF - 1.0, 2.6), (x + 0.8, HALF + 1.4, 3.3), dark)
        # The rail beside the side door to hold on to.
        for up in (12.2, 18.4):
            made.plate("grab_foot", side, (-6.9, -6.2), (up, up + 0.7), dark, 0.8)
        made.rod(
            "grab",
            (-6.55, side * (half_at(12.2) + 0.8), 12.2),
            (-6.55, side * (half_at(19.0) + 0.8), 19.0),
            0.5,
            made.bars,
        )
        doorway = (x0 - AIR, x1 + AIR), (z0 - AIR, z1 + AIR)
        made.cut(body, made.plate("doorway", side, *doorway, flat("2a272e"), 1.0, 3.0))


def side_door(made, side):
    """The door of one side in its opening, or slid back along the side, with its barred window and its handle."""
    open_ = made.opened == side
    shift = (-BACK, OUT) if open_ else (0.0, 0.0)
    door = made.plate("door", side, DOOR, DOOR_UP, car.material("doors", DOORS), 0.0, 1.1, shift=shift)
    barred_window(made, door, side, DOOR_WINDOW, bars(-2.0, 0.0), shift)
    made.plate("door_rail", side, (DOOR[0] + 0.3, DOOR[1] - 0.3), (11.4, 12.6), flat(RAIL), 0.4, shift=shift)
    made.plate("door_handle", side, (1.4, 3.6), (13.2, 14.2), flat(BLACK), 0.6, shift=shift)
    made.plate("door_plate", side, (DOOR[0] + 1.2, DOOR[1] - 1.2), (7.4, 10.4), made.paint, 0.25, shift=shift)
    if open_:
        edge = (DOOR[0] - 0.3, DOOR[1] + 0.3), (DOOR_UP[0] - 0.3, DOOR_UP[1] + 0.3)
        made.plate("door_seal", side, *edge, made.line, -0.8, 0.8, shift=shift)
        x, out = DOOR[1] - 0.8 + shift[0], half_at(7.0)
        made.rod("door_arm", (x, side * out, 7.0), (x, side * (out + OUT), 7.0), 0.7, flat(BLACK))
    else:
        edge = (DOOR[0] - 0.9, DOOR[1] + 0.9), (DOOR_UP[0] - 0.9, DOOR_UP[1] + 0.9)
        made.plate("rubber", side, *edge, flat(BLACK), -1.2, 1.5)


# ---------------------------------------------------------------- the room ---


def room(made, body):
    """The room behind the cab: a ridged floor, ribbed walls, the boxes over the wheels, the rails to hold on to under
    the ceiling, and down its middle a double bench, whose two rows face the two doors. Nobody and nothing is in it."""
    side = made.opened or RIGHT
    names = (("lining", LINING), ("floor", FLOORING), ("ridge", RIDGE), ("seat", SEAT), ("tube", TUBE))
    lining, floor, ridge, seat, tube = (tools.by_daylight(name, code, side) for name, code in names)
    made.cut(body, made.box("room", (ROOM_END, -WALL, FLOOR), (BULKHEAD, WALL, CEILING), lining))
    made.box("floor", (ROOM_END, -WALL, FLOOR - 0.3), (BULKHEAD, WALL, FLOOR + 0.1), floor)
    for wall in (RIGHT, LEFT):
        for y in (6.4, 8.4, 10.2):
            made.across("floor_ridge", wall, (ROOM_END, y - 0.45, FLOOR), (BULKHEAD, y + 0.45, FLOOR + 0.35), ridge)
        for x in (-21.6, -17.4, -13.2, -9.0):
            made.across("rib", wall, (x - 0.45, WALL - 0.8, FLOOR), (x + 0.45, WALL + 0.1, CEILING), ridge)
        low, far = (AXLES[1] - 6.2, 8.2, FLOOR - 0.2), (AXLES[1] + 6.0, WALL + 0.1, 12.2)
        made.across("wheel_box", wall, low, far, floor)
        made.rod("hand_rail", (ROOM_END, wall * 6.4, 21.2), (BULKHEAD, wall * 6.4, 21.2), 0.6, tube)
        # One row: the seat with its front edge, the back it leans on, and its frame.
        made.across("seat", wall, (ROOM_END + 1.4, 1.6, 11.0), (BULKHEAD - 1.0, 6.4, 12.2), seat)
        made.across("seat_back", wall, (ROOM_END + 1.4, 0.6, 12.2), (BULKHEAD - 1.0, 1.9, 18.4), seat)
        made.across("seat_edge", wall, (ROOM_END + 1.4, 6.2, 10.8), (BULKHEAD - 1.0, 6.8, 12.3), tube)
        for x in (-21.0, -15.6, -10.2, -4.8, 3.0):
            made.across("seat_leg", wall, (x - 0.35, 5.4, FLOOR), (x + 0.35, 6.2, 11.0), tube)
        # Where one man's seat ends and the next one's starts.
        for x in (-17.8, -13.8, -9.8, -5.8, -0.6):
            made.across("seat_seam", wall, (x - 0.25, 1.9, 12.1), (x + 0.25, 6.4, 12.35), lining)
            made.across("seat_seam", wall, (x - 0.25, 1.8, 12.2), (x + 0.25, 2.05, 18.4), lining)
    if made.opened:
        made.plate("sill_plate", side, (DOOR[0] - AIR, DOOR[1] + AIR), (6.1, 6.8), tube, -0.15, 1.8)


def build(opened=None, lit=False, mesh=False):
    """Builds the van and hands back its root, which carries its heading. `opened` is the side whose door is open."""
    made = tools.Build(opened, 1.0, 0.0)
    made.root.name, made.mesh = "riot van", mesh
    made.paint, made.bars = car.material("paint", PAINT), flat(BARS)
    body = shell(made)
    for part in (flanks, face, rear, room, arches_and_wheels):
        part(made, body)
    for side in (RIGHT, LEFT):
        side_door(made, side)
    if lit:
        lamps(made)
    # The dark under it, between the wheels.
    made.box("underbody", (REAR + 2.0, -8.2, 2.4), (NOSE - 2.0, 8.2, SILL + 0.2), flat(HOLLOW))
    return made.root


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="riot_van.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    states = {
        "shut": (tuple(CANVASES), {}),
        "right": (SHOWS["right"], {"opened": RIGHT}),
        "left": (SHOWS["left"], {"opened": LEFT}),
        "lamps": (("east", "south-east", "south"), {"lit": True}),
        "mesh": (("east", "south-east"), {"mesh": True}),
    }
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size (16)")
    parser.add_argument("--blend", type=Path, help="also save the scene, with the right door open, as this .blend file")
    parser.add_argument("--only", action="append", choices=list(states), help="one of the folders (repeatable; all)")
    parser.add_argument("--view", action="append", choices=list(CANVASES), help="one direction (repeatable; all)")
    options = parser.parse_args(given)
    for folder in options.only or states:
        directions, state = states[folder]
        kept = types.SimpleNamespace(out=options.out / folder, scale=options.scale, blend=None)
        if folder == "right":
            kept.blend = options.blend
        canvases = {name: CANVASES[name] for name in directions if name in (options.view or CANVASES)}
        if canvases:
            van.render("riot_van", functools.partial(build, **state), canvases, kept)


main()
