"""Models the sewer crew's repair van at the mail truck's scale, with its work site, in the game's eight directions.

    blender --background --factory-startup --python repair_van.py -- --out DIR

Run by Blender, with nothing installed beside it. The people and the houses are 25 pixels a metre and so is the van: a
unit here is a pixel of the game. Its nose is toward +x and its left side at positive y. It is a van's cab with a tall
box behind it that a person stands in, after `docs/reference/repair-van-at-manhole-01.jpg`; behind its open rear is the
work site (`work_site.py` beside this file), or in front of its nose. The spot it stands on is the middle of all that
is in the picture.

Under DIR there is a folder for each of `MODELS`: the van with the site behind it, in eight directions; with the site in
front of its nose, heading south, where the van would hide it; and the van and the site each by itself, in the four
directions a parked vehicle has.

`shell()` is the van with nothing of a crew in or on it but its paint: the cable crew's and the power crew's vans are to
be made from it, each with its own things in the bay, the room and on the roof, as `sewer()` puts the sewer crew's.

The camera, the light, the steps of color, the lines, the way a body is cut and the long shadow are the mail truck's
(`mail_truck.py`, brisk-toad), and the spokes the crowd car's (`wheels.py`, busy-koala), run from their own folders.
"""

import argparse
import functools
import json
import math
import sys
import types
from dataclasses import dataclass
from pathlib import Path

import bpy

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))

import work_site as site  # noqa: E402

van, car, flat, shade = site.van, site.car, site.flat, site.shade
mail = van.police.script(site.EVIDENCE / "brisk-toad-a-mail-truck-2026-12-19" / "mail_truck.py", "mail_truck")
piece, on_side = mail.piece, mail.on_side
METRE, HALF = mail.METRE, mail.HALF  # as wide as the mail truck's box: 54.4 pixels, 2.18 m
LEFT, RIGHT = 1.0, -1.0

# Its measures. The van is 138 pixels over its bumpers, 5.52 m, and with the site behind it 196.
NOSE = 93.5
TAIL = NOSE - 138.0  # the edge of the step at its rear
BACK, BOX_FRONT = TAIL + 2.6, 42.0  # the box
SILL, EAVES, HIGH = 10.6, 70.6, 75.0
CAB_HALF, SNOUT, TIP, CAB_HIGH = 24.8, 23.6, NOSE - 2.4, 55.0
FOOT, TOP, HOOD, BROW, HOOD_FRONT = 74.0, 64.0, 37.6, 52.0, 31.0  # the windshield and the hood
AXLES, WHEEL = (77.5, -13.0), 10.0
DOOR, DOOR_FOOT, DOOR_TOP = (44.6, 65.5), 13.0, 51.0  # the cab's door
CAB = (43.6, 69.0, CAB_HALF - 1.4, 14.0, 51.0)  # the room in the cab: from, to, half as wide, floor, ceiling
FLOOR, CEILING, WALL, BULKHEAD = 16.0, 66.0, HALF - 1.6, 6.0  # the room in the box, 2 m high
REAR = (21.0, 63.0)  # half as wide as the opening at the rear, and its top
BAY, BAY_UP = (11.0, 37.0), (25.0, 54.0)  # the bay for the big reel, open on both sides
MIRROR = 6.0  # how far a mirror stands out of the cab

GLASS, GLINT, BLACK, STEEL = "2f3742", "7d93a6", "221f28", "8a95a4"
HEADLAMP, WALLS, BOARDS, SEAT = "e8ddc8", "6c715d", "8a8172", "4a4650"
RED, AMBER = "c4503c", "e8b64a"


@dataclass(frozen=True)
class Paint:
    """A crew's colors: the body, the edge of its roof, the flat of it, its stripe and its trim."""

    body: str
    edge: str
    deck: str
    stripe: str
    trim: str


# From `art/events/repair_van_sewer.svg`: the paint, the roof, the cream of its stripe.
SEWER = Paint("858a70", "9aa08a", "8f957e", "e8ddc8", "6f745d")
PLATE, HOSE, REEL_HOSE = "58524d", "4a4e56", "33323a"  # its reel, the suction hose and the thinner one

CANVASES = van.headings(side=(200, 104, 0), aslant=(190, 190, 0), end=(72, 192, 0))

mail.HIGH = HIGH  # `settled()` draws no line on a fold this high
mail.FOOT, mail.TOP, mail.HOOD, mail.BROW, mail.HALF = FOOT, TOP, HOOD, BROW, CAB_HALF  # `windshield()` and `glass()`
mail.CABIN = mail.CABIN | {"floor": GLASS}
mail.WINDOWS = (((DOOR[0] + 3.0, 37.4), (70.6, 37.4), (63.8, 49.6), (DOOR[0] + 3.0, 49.6)),)


def spokes():
    """The script of the wheels with spokes, without the two lines that run it."""
    path = site.EVIDENCE / "busy-koala-wheels-with-spokes-2026-12-14" / "wheels.py"
    made = types.ModuleType("wheels")
    made.__file__ = str(path)
    sys.modules["wheels"] = made
    text = path.read_text(encoding="utf-8").removesuffix("options = arguments()\nmain()\n")
    exec(compile(text, str(path), "exec"), made.__dict__)
    made.on_a_pixel = lambda *_: 0.0
    return made


wheels = spokes()

# ------------------------------------------------------------------------------ the shell ---


def body(root, paint):
    """The box and the cab, each one skin, and everything open cut out of them."""
    color, tire = car.material("paint", paint.body), flat(car.TYRE)

    def ring(front, rear, half, height, corner=1.5):
        return car.plan(front, rear, half, corner, height)

    rings = [(BOX_FRONT, BACK, HALF, z) for z in (SILL, EAVES)]
    box = car.loft("body", [ring(*one) for one in rings], color, root)
    inside = BOX_FRONT - 3.0
    rings = [
        ring(TIP - 1.2, inside, SNOUT - 0.8, SILL + 1.0, 3.4),
        ring(TIP, inside, SNOUT, SILL + 3.0, 3.4),
        ring(TIP, inside, SNOUT, HOOD_FRONT - 1.8, 3.4),
        ring(TIP - 2.0, inside, SNOUT - 0.4, HOOD_FRONT, 3.4),
        ring(FOOT, inside, CAB_HALF, HOOD, 2.4),
        ring(TOP, inside, CAB_HALF - 1.4, BROW, 2.4),
        ring(TOP - 3.4, inside, CAB_HALF - 3.0, CAB_HIGH, 2.4),
    ]
    cab = car.loft("body", rings, color, root)
    for x in AXLES:
        half = CAB_HALF if x > BOX_FRONT else HALF
        mail.cut([box, cab], car.disc("arch", x, -HALF - 3.0, HALF + 3.0, WHEEL, WHEEL + 1.7, tire, root))
        car.disc("well", x, 7.0 - half, half - 7.0, WHEEL + 1.6, WHEEL + 1.5, tire, root, lined=False)
        for side in (LEFT, RIGHT):
            car.disc("wheel", x, side * (half - 7.0), side * (half - 0.5), WHEEL, WHEEL, tire, root, lined=False)
    for side in (LEFT, RIGHT):  # the second tire of the pair on either side at the rear
        car.disc("twin", AXLES[1], side * (HALF - 15.0), side * (HALF - 8.4), WHEEL, WHEEL, tire, root, lined=False)

    def hollow(name, low, high, code):
        return car.box(f"arch_{name}", low, high, flat(code), root, False)

    mail.cut([box], hollow("room", (BACK + 1.6, -WALL, FLOOR), (BULKHEAD, WALL, CEILING), shade(WALLS, 0.3)))
    mail.cut([box], hollow("rear", (BACK - 3.0, -REAR[0], FLOOR), (BACK + 2.4, REAR[0], REAR[1]), paint.trim))
    low, high = (BAY[0], -HALF - 3.0, BAY_UP[0]), (BAY[1], HALF + 3.0, BAY_UP[1])
    mail.cut([box], hollow("bay", low, high, shade(paint.trim, 0.55)))
    back, front, half, floor, ceiling = CAB
    mail.cut([cab], hollow("cab", (back, -half, floor), (front, half, ceiling), mail.CABIN["back"]))
    glass = [(TOP - 6.0, HOOD + 0.8), (80.0, HOOD + 0.8), (80.0, BROW - 0.8), (TOP - 6.0, BROW - 0.8)]
    mail.cut([cab], mail.prism("arch_shield", glass, 2.6 - CAB_HALF, CAB_HALF - 2.6, flat(GLASS), root))
    for side in (LEFT, RIGHT):
        near, far = side * (CAB_HALF - 3.0), side * (CAB_HALF + 3.0)
        mail.cut([cab], mail.prism("arch_window", mail.WINDOWS[0], near, far, flat(GLASS), root))
    for skin in (box, cab):
        mail.settled(skin)
    piece("underbody", (BACK + 4.0, -14.0, 5.0), (NOSE - 6.0, 14.0, SILL + 0.4), BLACK, root)


def roof(root, paint):
    """The rounded edge of the box with its four corner caps, the flat of it with its seams, the white air unit and the
    hooded vent of the photo's van, and an amber beacon."""
    edge, white = car.material("roof edge", paint.edge), car.material("unit", "d9d8cc")
    rings = [
        car.plan(BOX_FRONT + out, BACK - out, HALF + out, 1.9, up)
        for out, up in ((0.2, EAVES), (0.7, EAVES + 0.8), (0.7, HIGH - 2.2), (-0.4, HIGH - 0.7), (-2.0, HIGH))
    ]
    van.unlined(car.loft("roof", rings, edge, root))
    deck = car.plan(BOX_FRONT - 3.4, BACK + 3.4, HALF - 3.4, 2.4, HIGH + 0.05)
    car.add("deck", deck, [tuple(range(len(deck)))], car.material("deck", paint.deck), root, lined=False)
    for x in (-20.0, 1.0, 22.0):
        piece("deck_seam", (x - 0.5, 3.4 - HALF, HIGH), (x + 0.5, HALF - 3.4, HIGH + 0.1), paint.trim, root)
    x0, x1, y0, y1 = -14.0, 12.0, 3.0, 21.0  # the air unit, 1.04 by 0.72 m, on its dark seat
    middle, half = (y0 + y1) / 2.0, (y1 - y0) / 2.0

    def rounded(front, rear, wide, corner, up):
        return [(p.x, p.y + middle, p.z) for p in car.plan(front, rear, wide, corner, up)]

    seat = rounded(x1 + 0.9, x0 - 0.9, half + 0.9, 2.2, HIGH + 0.15)
    car.add("unit_seat", seat, [tuple(range(len(seat)))], flat(car.LINE_INSIDE), root, lined=False)
    steps = ((0, 0, 0, 0), (0.4, 0.2, 0, 3.6), (3.0, 1.6, 1.4, 6.0), (6.0, 4.0, 3.4, 6.8))
    unit = [rounded(x1 - a, x0 + b, half - c, 2.4, HIGH + up) for a, b, c, up in steps]
    van.unlined(car.loft("unit", unit, white, root))
    for n in range(4):
        piece(
            "unit_slot", (x0 + 6.0 + 3.2 * n, 7.0, HIGH + 6.7), (x0 + 7.4 + 3.2 * n, 17.0, HIGH + 7.0), "8d8d84", root
        )
    turned = site.Place(root)
    turned.upright("beacon_foot", (BOX_FRONT - 7.0, 12.0), [(3.0, HIGH), (3.0, HIGH + 1.4)], flat(BLACK), sides=24)
    profile = [(2.5, HIGH + 1.4), (2.5, HIGH + 4.4), (1.6, HIGH + 5.6), (0.4, HIGH + 5.9)]
    turned.upright("beacon", (BOX_FRONT - 7.0, 12.0), profile, flat("e0a13c"), sides=24)


def flanks(root, paint):
    """On both sides alike: the stripe, the rub rail, the window over the rear wheel, the locker with its louvers and
    the long drawer with their round latches, the bay's frame, the lamps, and the cab's door and mirror."""
    for side in (LEFT, RIGHT):
        for along in ((BACK + 0.6, BAY[0] - 1.4), (BAY[1] + 1.4, BOX_FRONT - 0.6)):
            on_side("stripe", side, along, (44.0, 47.2), paint.stripe, root, 0.12)
        on_side("cab_stripe", side, (BOX_FRONT + 0.4, TIP - 4.6), (27.2, 29.8), paint.stripe, root, 0.35, SNOUT + 0.9)
        on_side("eave", side, (BACK + 0.6, BOX_FRONT - 0.6), (EAVES - 0.9, EAVES), car.LINE_INSIDE, root, 0.12)
        for low, high, code, out in ((24.4, 26.2, paint.edge, 1.1), (23.4, 24.4, shade(paint.body, 0.62), 0.14)):
            on_side("rail", side, (-26.2, BAY[0] - 2.6), (low, high), code, root, out)
        window(root, side, (-37.4, -14.0), (51.0, 64.6))
        locker(root, side, (-39.6, -27.4), (13.4, 42.0), paint, louvers=True)
        locker(root, side, (2.4, 38.0), (12.6, 21.8), paint, louvers=False)
        (x0, x1), (z0, z1) = BAY, BAY_UP
        for along, up in (
            ((x0 - 1.3, x0), (z0 - 1.3, z1 + 1.3)),
            ((x1, x1 + 1.3), (z0 - 1.3, z1 + 1.3)),
            ((x0, x1), (z1, z1 + 1.3)),
            ((x0, x1), (z0 - 1.3, z0)),
        ):
            on_side("bay_frame", side, along, up, paint.edge, root, 0.6)
        on_side("bay_roll", side, (x0, x1), (z1 - 2.6, z1), paint.trim, root, 0.0)  # its shutter, rolled up
        for x, code in ((BACK + 3.0, RED), (BOX_FRONT - 3.6, AMBER)):
            on_side("edge_lamp", side, (x - 1.3, x + 1.3), (EAVES + 0.6, EAVES + 2.4), code, root, 1.0)
        cab_door(root, side, paint)


def window(root, side, along, up):
    """The sliding window of the photo's van: a black frame, two panes and a streak of light on each."""
    (x0, x1), (z0, z1) = along, up
    on_side("window_frame", side, along, up, BLACK, root, 0.5)
    middle = (x0 + x1) / 2.0
    for a, b in ((x0 + 1.2, middle - 0.5), (middle + 0.5, x1 - 1.2)):
        on_side("window", side, (a, b), (z0 + 1.2, z1 - 1.2), GLASS, root, 0.6)
        streak = [(a + 1.6, z0 + 1.6), (a + 3.4, z0 + 1.6), (a + 7.6, z1 - 1.6), (a + 5.8, z1 - 1.6)]
        points = [(x, side * (HALF + 0.7), z) for x, z in streak]
        car.add("glint", points, [(0, 1, 2, 3)], flat("556779"), root, lined=False)


def locker(root, side, along, up, paint, louvers):
    """A door in the side with the gap round it, round latches, and louvers over and under when it has them."""
    (x0, x1), (z0, z1) = along, up
    on_side("locker_gap", side, along, up, car.LINE_INSIDE, root, 0.12)
    on_side("locker", side, (x0 + 0.8, x1 - 0.8), (z0 + 0.8, z1 - 0.8), paint.body, root, 0.3)
    spots = [((x0 + x1) / 2.0, (z0 + z1) / 2.0)] if louvers else [(x0 + 8.0, 17.2), (x1 - 8.0, 17.2)]
    latch = site.Place(root)
    for x, z in spots:
        for radius, code, out in ((2.3, BLACK, 0.5), (1.7, "c4c8c4", 0.8)):
            latch.on_axle("latch", (x, side * HALF, z), (0, side, 0), [(radius, 0.0), (radius, out)], flat(code), 24)
    if louvers:
        for z in (z0 + 4.0, z0 + 6.4, z1 - 7.4, z1 - 5.0):
            on_side("louver", side, (x0 + 2.8, x1 - 2.8), (z, z + 1.0), shade(paint.body, 0.62), root, 0.45)


def cab_door(root, side, paint):
    """The gap round the cab's door, its handle and the mirror on its two arms."""
    (x0, x1), line = DOOR, car.LINE_INSIDE

    def lean(z):  # the cab's side comes in over the hood's height
        return CAB_HALF - 1.4 * max(0.0, z - HOOD) / (BROW - HOOD)

    on_side("door_gap", side, (x0, x0 + 0.8), (DOOR_FOOT, HOOD), line, root, 0.12, CAB_HALF)
    on_side("door_gap", side, (x1 - 0.8, x1), (WHEEL + 13.4, HOOD - 1.0), line, root, 0.12, CAB_HALF)
    on_side("door_gap", side, (x0, x1 - 4.0), (DOOR_FOOT, DOOR_FOOT + 0.8), line, root, 0.12, CAB_HALF - 0.3)
    on_side("door_handle", side, (x0 + 2.4, x0 + 6.0), (31.8, 33.6), BLACK, root, 0.7, CAB_HALF)
    on_side("skirt", side, (BOX_FRONT + 0.4, 64.0), (SILL, SILL + 2.2), BLACK, root, 0.14, CAB_HALF - 0.4)
    piece("step", (x0 + 1.0, side * 16.0, 7.6), (x1 - 3.0, side * (CAB_HALF - 0.2), 10.0), BLACK, root)
    near, far = side * (CAB_HALF + 2.0), side * (CAB_HALF + MIRROR)
    piece("mirror", (68.0, near, 37.5), (70.0, far, 48.5), BLACK, root)
    for z in (38.6, 46.4):
        piece("mirror_arm", (67.6, side * (lean(z) - 1.0), z), (69.2, near + side, z + 1.0), BLACK, root)
    streak = [(49.6, 38.0), (53.0, 38.0), (60.4, 49.0), (57.0, 49.0)]
    points = [(x, side * (CAB_HALF - 0.3), z) for x, z in streak]
    car.add("glint", points, [(0, 1, 2, 3)], flat(GLINT), root, lined=False)


def front(root, paint):
    """The hood's edges, the grille, the lamps, the bumper, the wipers, the streaks on the windshield and the seats."""
    for side in (LEFT, RIGHT):
        lid = [(TIP - 3.0, 18.6, HOOD_FRONT + 0.1), (TIP - 3.0, 19.4, HOOD_FRONT + 0.1)]
        lid += [(FOOT + 0.8, 21.6, HOOD + 0.1), (FOOT + 0.8, 20.8, HOOD + 0.1)]
        lid = [(x, side * y, z) for x, y, z in lid]
        van.unlined(car.pane("lid", lid, flat(paint.trim), root, 0.1))
        piece("headlamp", (TIP - 1.6, side * 13.2, 18.6), (TIP + 0.5, side * 21.0, 24.6), HEADLAMP, root)
        piece("blinker", (TIP - 4.4, side * 20.4, 18.6), (TIP - 0.6, side * (SNOUT + 0.3), 24.6), AMBER, root)
        start = side * 0.5 - 0.3
        streak = [(start, 0.04), (start + 0.16, 0.04), (start + 0.42, 0.96), (start + 0.26, 0.96)]
        van.unlined(car.pane("glint", [mail.windshield(*at) for at in streak], flat(GLINT), root, 0.02))
        x, _, z = mail.windshield(0.0, 0.0, 0.3)
        arm = [(x, side * 4.0, z), (x, side * 5.0, z)]
        x, _, z = mail.windshield(0.0, 0.4, 0.3)
        arm += [(x, side * 14.4, z), (x, side * 13.4, z)]
        car.add("wiper", arm, [(0, 1, 2, 3)], flat(BLACK), root, lined=False)
        piece("seat", (47.0, side * 6.0, 25.0), (57.0, side * 18.0, 28.6), SEAT, root)
        piece("seat", (45.6, side * 6.4, 28.6), (48.6, side * 17.6, 47.0), SEAT, root)
        piece(
            "cab_lamp", (TOP - 3.6, side * 14.0, CAB_HIGH - 0.4), (TOP - 1.4, side * 17.0, CAB_HIGH + 0.9), AMBER, root
        )
    piece("bulkhead", (CAB[0] - 0.2, -CAB[2], CAB[3]), (CAB[0] + 0.1, CAB[2], CAB[4]), mail.CABIN["back"], root)
    piece("dashboard", (65.0, 0.8 - CAB[2], CAB[3]), (69.6, CAB[2] - 0.8, 35.0), mail.CABIN["dash"], root)
    ring = []
    for reach in (5.4, 4.2):
        for a in (math.tau * i / 24 for i in range(24)):
            ring.append(
                (62.4 - 0.75 * reach * math.sin(a), 12.0 + reach * math.cos(a), 37.4 + 0.66 * reach * math.sin(a))
            )
    faces = [(i, (i + 1) % 24, 24 + (i + 1) % 24, 24 + i) for i in range(24)]
    car.add("steering", ring, faces, flat(mail.CABIN["wheel"]), root, lined=False)
    piece("grille", (TIP - 1.0, -12.4, 17.4), (TIP + 0.3, 12.4, 25.4), BLACK, root)
    for z in (19.0, 21.4, 23.6):
        piece("slat", (TIP, -11.6, z), (TIP + 0.6, 11.6, z + 0.9), STEEL, root)
    piece("bumper", (NOSE - 3.4, 1.0 - SNOUT, 9.4), (NOSE, SNOUT - 1.0, 14.4), BLACK, root)
    piece("bumper_side", (NOSE - 8.0, 1.2 - SNOUT, 9.4), (NOSE - 3.0, SNOUT - 1.2, 14.0), BLACK, root)


def rear(root, paint):
    """The opening with its door rolled up under the roof, the lamps round either corner, the sill and the step."""
    wide, top = REAR
    for n in range(2):
        z = top - 2.2 - 2.4 * n
        piece("rolled", (BACK + 0.4, -wide, z), (BACK + 2.6, wide, z + 2.0), (paint.edge, paint.trim)[n], root)
    piece("pull", (BACK + 0.0, -4.0, top - 5.6), (BACK + 1.0, 4.0, top - 4.6), BLACK, root)
    for side in (LEFT, RIGHT):
        for low, high, code in ((27.6, 35.6, RED), (36.2, 41.0, AMBER)):
            piece("rear_lamp", (BACK - 0.5, side * 23.0, low), (BACK + 3.4, side * (HALF + 0.5), high), code, root)
        piece("frame", (BACK - 0.2, side * wide, FLOOR), (BACK + 0.4, side * (wide + 1.0), top + 1.0), paint.edge, root)
        piece("grip", (BACK - 1.3, side * 23.6, 45.0), (BACK - 0.3, side * 24.6, 56.0), STEEL, root)
        piece(
            "stripe",
            (BACK - 0.12, side * (wide + 1.2), 44.0),
            (BACK + 0.4, side * (HALF - 0.8), 47.2),
            paint.stripe,
            root,
        )
    piece("frame", (BACK - 0.2, -wide - 1.0, top), (BACK + 0.4, wide + 1.0, top + 1.0), paint.edge, root)
    for y in (-5.0, 0.0, 5.0):
        piece("top_lamp", (BACK - 0.6, y - 1.4, 66.4), (BACK + 0.4, y + 1.4, 68.2), RED, root)
    piece("sill", (BACK - 0.5, -wide, FLOOR - 1.2), (BACK + 2.6, wide, FLOOR + 0.1), "aab09a", root)
    piece("bumper", (TAIL, 0.6 - HALF, 7.6), (BACK + 2.0, HALF - 0.6, 12.0), BLACK, root)
    piece("tread", (TAIL + 0.4, 1.8 - HALF, 12.0), (BACK - 0.2, HALF - 1.8, 12.3), STEEL, root)


def dim(code, x, up=0.0):
    """A color as it looks so far in from the rear and so high over the floor: the daylight fades."""
    far = min(1.0, max(0.0, (x - BACK) / (BULKHEAD - BACK)))
    return shade(code, (0.34 + 0.62 * (1.0 - far) ** 1.4) * (1.0 - 0.35 * up / (CEILING - FLOOR)))


def stored(name, low, high, code, root):
    """A box in the room, in short lengths that get darker toward the front, with a lighter top."""
    (x0, y0, z0), (x1, y1, z1) = low, high
    count = max(1, round((x1 - x0) / 6.0))
    for n in range(count):
        a, b = (x0 + (x1 - x0) * k / count for k in (n, n + 1))
        piece(name, (a, y0, z0), (b, y1, z1 - 0.4), shade(dim(code, a, z0 - FLOOR), 0.86), root)
        piece(name, (a, y0, z1 - 0.4), (b, y1, z1), dim(code, a, z0 - FLOOR), root)


def room(root):
    """The empty room: its boarded floor, its ribbed walls and the wall to the bay."""
    count = 8
    long = (BULKHEAD - BACK - 1.6) / count
    for n in range(count):
        a, b = BACK + 1.6 + long * n, BACK + 1.6 + long * (n + 1)
        piece("floor", (a, -WALL, FLOOR - 0.3), (b, WALL, FLOOR + 0.1), dim(BOARDS, a), root)
        for y in range(-20, 21, 8):
            piece("floor_gap", (a, y - 0.3, FLOOR), (b, y + 0.3, FLOOR + 0.16), dim(BOARDS, a + 14.0), root)
        for side in (LEFT, RIGHT):
            for k in range(3):
                low, high = (FLOOR + (CEILING - FLOOR) * at / 3.0 for at in (k, k + 1))
                code = shade(dim(WALLS, a, low - FLOOR), 0.9 if n % 2 else 1.0)
                piece("lining", (a, side * (WALL - 0.3), low), (b, side * (WALL + 0.1), high), code, root)
    piece("bulkhead", (BULKHEAD - 0.4, -WALL, FLOOR), (BULKHEAD + 0.1, WALL, CEILING), dim(WALLS, BULKHEAD), root)


def shell(paint):
    """The van in a crew's paint with an empty bay and an empty room, and its root, which carries its heading."""
    bpy.data.collections.new(car.UNLINED)
    root = bpy.data.objects.new("repair van", None)
    bpy.context.collection.objects.link(root)
    for part in (body, flanks, roof, front, rear):
        part(root, paint)
    room(root)
    mail.glass(root)
    wheels.fit(car, None, root, wheels.DESIGNS["muted"], 0.0, 1)
    return root


# --------------------------------------------------------------------------- the sewer crew ---


def reel(root, middle, out, radius, wide, hose, faces=(1.0,)):
    """A reel: an axle, two plates with a rim and spokes, and the hose wound between them in rounds."""
    here, plate = site.Place(root), car.material("plate", PLATE)
    wound, line = car.material("wound", hose), flat(car.LINE_INSIDE)
    here.on_axle("reel_hub", middle, out, [(2.6, -wide - 0.8), (2.6, wide + 0.8)], flat(STEEL), 24)
    rounds, profile = 4, []
    for n in range(rounds):
        step = 2.0 * (wide - 0.6) / rounds
        start = 0.6 - wide + step * n
        profile += [(radius - 2.4, start), (radius - 1.4, start + step * 0.5)]
    here.on_axle("reel_hose", middle, out, [*profile, (radius - 2.4, wide - 0.6)], wound, 48)
    for far in (-wide, wide):
        ring = [(radius, -0.5), (radius, 0.5), (radius - 1.8, 0.5), (radius - 1.8, -0.5), (radius, -0.5)]
        here.on_axle("reel_plate", middle, out, [(r, far + a) for r, a in ring], plate, 48, closed=False)
    for face in faces:
        far = [(radius - 1.6, face * (wide - 0.9)), (radius - 1.6, face * (wide - 0.5))]
        here.on_axle("reel_face", middle, out, far, flat(hose), 48)
        for r in (radius - 3.6, radius - 5.6):  # the rounds of the hose, seen from the end
            ring = [(r, face * (wide - 0.4)), (r - 0.7, face * (wide - 0.4))]
            here.on_axle("reel_round", middle, out, ring, line, 48, closed=False)
        way, at = site.Vector(out).normalized(), site.Vector(middle)
        side = way.cross(site.Vector((0, 0, 1)))
        for n in range(3):
            turn = math.pi * n / 3 + math.pi / 6
            arm = (side * math.cos(turn) + site.Vector((0, 0, math.sin(turn)))) * (radius - 1.0)
            here.pipe("reel_spoke", [at + way * face * wide - arm, at + way * face * wide + arm], 0.7, plate, sides=8)


ROOM_REEL = (BACK + 8.0, 9.0, FLOOR + 13.0)  # the reel in the room, that the suction hose comes off
BAY_REEL = ((BAY[0] + BAY[1]) / 2.0, 0.0, (BAY_UP[0] + BAY_UP[1]) / 2.0 - 0.6)


def sewer(root):
    """What makes it the sewer crew's: the big reel in the bay, seen from both sides; in the room the reel of the
    suction hose, shelves with a pump, buckets and a red toolbox, and rubber boots; and two sewer pipes on the roof."""
    here = site.Place(root)
    x, _, z = BAY_REEL
    reel(root, (x, 0.0, z), (0, 1, 0), 12.4, HALF - 3.4, REEL_HOSE, faces=(1.0, -1.0))
    for side in (LEFT, RIGHT):
        for foot in (BAY[0] + 2.0, BAY[1] - 2.0):
            y = side * (HALF - 2.0)
            here.pipe("stand", [(foot, y, BAY_UP[0]), (x, y, z)], 0.8, flat(STEEL), sides=8)

    middle = ROOM_REEL
    reel(root, middle, (-1, 0, 0), 11.0, 4.0, HOSE)
    for side in (-1.0, 1.0):
        y = middle[1] + side * 11.8
        piece("reel_stand", (middle[0] - 2.0, y - 0.8, FLOOR), (middle[0] + 2.0, y + 0.8, middle[2] + 1.0), STEEL, root)
    # Shelves along the right wall, a gangway down the middle, and stock at the far end.
    x0, x1 = BACK + 5.0, BULKHEAD - 2.0
    for up in (14.0, 30.0):
        stored("shelf", (x0, -WALL, FLOOR + up), (x1, -12.6, FLOOR + up + 1.4), "9aa08a", root)
    for at in (x0, x0 + 20.0, x1 - 1.2):
        stored("shelf_post", (at, -13.6, FLOOR), (at + 1.2, -12.4, FLOOR + 44.0), "9aa08a", root)
    stored("toolbox", (x0 + 1.0, -23.0, FLOOR), (x0 + 13.0, -13.8, FLOOR + 8.4), "b04a3a", root)
    stored("toolbox_grip", (x0 + 4.0, -19.4, FLOOR + 8.4), (x0 + 10.0, -17.8, FLOOR + 10.4), STEEL, root)
    stored("pump", (x0 + 1.4, -23.0, FLOOR + 15.4), (x0 + 11.0, -15.0, FLOOR + 23.4), "6f8086", root)
    stored("crate", (x0 + 21.0, -23.6, FLOOR), (x0 + 33.0, -14.0, FLOOR + 10.0), "8c7263", root)
    stored("crate", (x0 + 1.0, -23.6, FLOOR + 31.4), (x0 + 14.0, -14.0, FLOOR + 38.0), "8c7263", root)
    for n, (at, y) in enumerate(((x0 + 15.6, -18.6), (x0 + 24.0, -18.6))):
        code = dim(("e8b64a", "b7ad97")[n], at, 15.0)
        here.upright("bucket", (at, y), [(2.6, FLOOR + 15.4), (3.4, FLOOR + 22.4), (3.0, FLOOR + 22.0)], flat(code), 24)
    for n, y in enumerate((-8.4, -4.2)):  # a pair of boots by the sill
        code = shade("4c5a4c", 1.05 - 0.1 * n)
        piece("boot", (BACK + 5.0, y - 1.5, FLOOR), (BACK + 11.0, y + 1.5, FLOOR + 2.4), code, root)
        here.upright("boot", (BACK + 9.4, y), [(1.6, FLOOR + 2.0), (1.8, FLOOR + 9.0)], flat(code), 16)
    for n, y in enumerate((-6.0, -1.4, 3.2, 8.0, 12.6)):
        top = FLOOR + 30.0 + 5.0 * (n % 3)
        here.pipe("stock", [(BULKHEAD - 6.0, y, FLOOR), (BULKHEAD - 2.0, y, top)], 1.3, flat(dim("b9ad92", -6.0)), 12)

    # Two lengths of sewer pipe on two bearers, their wider ends to the rear, where one looks into them.
    clay, dark = car.material("clay", "8c7263"), flat(site.HOLLOW)
    for at in (BACK + 20.0, BOX_FRONT - 24.0):
        piece("bearer", (at - 1.0, -25.0, HIGH), (at + 1.0, -1.4, HIGH + 1.6), BLACK, root)
    for y, tail, head in ((-20.0, BACK + 5.0, BOX_FRONT - 18.0), (-6.0, BACK + 11.0, BOX_FRONT - 12.0)):
        up = HIGH + 5.4
        long = head - tail
        outside = [(4.4, 0.0), (4.4, 6.0), (3.6, 7.0), (3.6, long), (2.6, long)]
        here.on_axle("sewer_pipe", (tail, y, up), (1, 0, 0), outside, clay, 28, closed=False)
        bore = [(4.4, 0.0), (3.2, 0.0), (2.9, 8.0), (0.0, 8.0)]
        here.on_axle("sewer_bore", (tail, y, up), (1, 0, 0), bore, dark, 28, closed=False)


def hose(root, ahead):
    """The hose from the van down into the hole: the fat one off the reel in the room and over the sill, or, to a hole
    in front of the nose, the thinner one off the reel in the bay and along the van's right side."""
    here, middle = site.Place(root), ROOM_REEL
    if ahead:
        hole_x, hole_y, side = NOSE - site.MANHOLE[0], -site.MANHOLE[1], -HALF
        path = [
            (BAY_REEL[0] + 6.0, side + 2.6, BAY_REEL[2] - 9.0),
            (BAY_REEL[0] + 10.0, side - 1.0, BAY_UP[0] + 1.0),
            (BAY_REEL[0] + 14.0, side - 2.6, 9.0),
            (BAY_REEL[0] + 24.0, side - 2.8, 1.6),
            (NOSE - 20.0, side - 2.4, 1.6),
            (NOSE + 4.0, side + 2.0, 1.6),
            (hole_x - 13.0, hole_y - 6.0, 2.2),
            (hole_x - 7.6, hole_y - 3.0, 0.4),
            (hole_x - 6.4, hole_y - 2.4, -6.0),
            (hole_x - 6.0, hole_y - 2.0, -16.0),
        ]
        here.pipe("suction_hose", site.smooth(path, 9), 1.5, car.material("wash", REEL_HOSE))
        return
    hole_x, hole_y = TAIL + site.MANHOLE[0], site.MANHOLE[1]
    path = [
        (middle[0] - 3.0, middle[1] - 7.6, middle[2] + 2.0),
        (middle[0] - 5.4, middle[1] - 6.4, FLOOR + 5.0),
        (BACK - 2.0, middle[1] - 4.6, FLOOR + 1.6),
        (TAIL - 2.6, middle[1] - 3.4, 8.0),
        (hole_x + 11.4, hole_y - 2.6, 3.4),
        (hole_x + 7.4, hole_y - 1.8, 0.4),
        (hole_x + 6.0, hole_y - 1.4, -6.0),
        (hole_x + 5.6, hole_y - 1.2, -16.0),
    ]
    here.pipe("suction_hose", site.smooth(path, 9), 2.4, car.material("suction", HOSE), ridge=0.45)


# What of the van stands before something else.
STANDING = {"sewer_pipe", "beacon", "unit", "suction_hose", "mirror", "reel_plate", "toolbox", "boot", "bucket", "pump"}


@dataclass(frozen=True)
class Model:
    """What is in a picture, and the directions it is rendered in."""

    canvases: dict
    van: bool = True
    site: bool = True
    ahead: bool = False  # the site in front of the nose

    @property
    def ends(self):
        """From where to where it reaches along the van."""
        if not self.van:
            return TAIL + site.END, TAIL
        reach = -site.END if self.site else 0.0
        return (TAIL, NOSE + reach) if self.ahead else (TAIL - reach, NOSE)


PARKED = ("east", "west", "south", "north")
SHORT = van.headings(side=(146, 100, 0), aslant=(0, 0, 0), end=(72, 152, 0))
ALONE = van.headings(side=(66, 66, 0), aslant=(0, 0, 0), end=(72, 66, 0))
MODELS = {
    "repair_van": Model(CANVASES),
    "repair_van_ahead": Model({"south": CANVASES["south"]}, ahead=True),
    "repair_van_alone": Model({way: SHORT[way] for way in PARKED}, site=False),
    "work_site": Model({way: ALONE[way] for way in PARKED}, van=False),
}


def build(model=MODELS["repair_van"]):
    """The sewer crew's van with its work site, or one of the two."""
    if model.van:
        root = shell(SEWER)
        sewer(root)
    else:
        bpy.data.collections.new(car.UNLINED)
        root = bpy.data.objects.new("work site", None)
        bpy.context.collection.objects.link(root)
    if model.site:
        site.build(root, NOSE if model.ahead else TAIL, model.ahead)
    if model.van and model.site:
        hose(root, model.ahead)
    site.rimmed(root, site.STANDING | STANDING)
    for mesh in {part.data for part in root.children if part.type == "MESH"}:
        mesh.transform(site.Matrix.Translation((-sum(model.ends) / 2.0, 0.0, 0.0)))
    return root


# ---------------------------------------------------------------------------- the pictures ---


def pressed_build(model):
    """The model for its shadow: nothing that is in the ground casts any."""
    root = build(model)
    for part in list(root.children):
        if part.name.startswith("shaft"):
            bpy.data.objects.remove(part)
        elif part.type == "MESH" and not part.name.startswith("arch"):
            for vertex in part.data.vertices:
                vertex.co.z = max(vertex.co.z, 0.0)
    return root


def measures():
    """What it covers and how high it is, read off the model in pixels of the game, 25 to a metre."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    spots = [
        (part.name.split(".")[0], vertex.co)
        for part in build().children
        if part.type == "MESH" and not part.name.startswith(("arch", "rim_line", *site.BELOW))
        for vertex in part.data.vertices
        if vertex.co.z >= -0.01
    ]
    middle = sum(MODELS["repair_van"].ends) / 2.0
    tail = TAIL - middle
    roofed = ("sewer_pipe", "sewer_bore", "bearer", "unit", "unit_slot", "beacon", "beacon_foot")

    def span(axis, wanted=lambda _name, _spot: True):
        at = [spot[axis] for name, spot in spots if wanted(name, spot)]
        return round(max(at) - min(at), 1)

    def of_site(name, spot):
        return spot.x < tail and name not in ("suction_hose",)

    return {
        "a metre": METRE,
        "van and site, long": span(0),
        "the van, long over its bumpers": round(NOSE - TAIL, 1),
        "the van, wide over its box": round(2 * HALF, 1),
        "the van, wide over its tires": span(1, lambda name, _spot: name == "wheel"),
        "the van, wide over its mirrors": span(1, lambda name, spot: name == "mirror"),
        "the van, high to the roof": HIGH,
        "the van, high over the pipes on it": round(HIGH + span(2, lambda name, s: name in roofed and s.z >= HIGH), 1),
        "the van's cab, high": CAB_HIGH,
        "the site, long": span(0, of_site),
        "the site, wide over its cones and feet": span(1, of_site),
        "inside the barrier, long and wide": [round(-site.POSTS[1], 1), 2 * site.POSTS_OUT],
        "the hole, across": 2 * site.HOLE,
        "the rail over it, across and high": [2 * site.RAIL, site.HOOPS[1]],
        "the cab's door, wide and high": [round(DOOR[1] - DOOR[0], 1), DOOR_TOP - DOOR_FOOT],
        "the opening at the rear, wide and high": [2 * REAR[0], REAR[1] - FLOOR],
        "the room inside, long, wide and high": [round(BULKHEAD - BACK - 1.6, 1), round(2 * WALL, 1), CEILING - FLOOR],
        "the worker over the ground, with the hat": round(
            max(spot.z for name, spot in spots if name in ("hat", "hat_ridge")), 1
        ),
        "the middle of the van in front of the spot": round((NOSE + TAIL) / 2.0 - middle, 1),
    }


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="repair_van.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--model", action="append", choices=tuple(MODELS), help="one of them (repeatable; all)")
    parser.add_argument("--view", action="append", choices=tuple(CANVASES), help="one direction (repeatable; all)")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size it is rendered at (16)")
    parser.add_argument("--blend", type=Path, help="also save the scene of `repair_van` as this .blend file")
    options = parser.parse_args(given)
    press = mail.sized()
    car.set_up = mail.lined(car.set_up)
    car.lowest_row = site.lowest_row
    for name in options.model or MODELS:
        model = MODELS[name]
        canvases = {way: canvas for way, canvas in model.canvases.items() if way in (options.view or CANVASES)}
        ways = {way: (way, False) for way in canvases}
        pressed = functools.partial(pressed_build, model)
        van.police.long_shadows = lambda out, ways=ways, pressed=pressed: press.shadows(van.police, pressed, ways, out)
        blend = options.blend if name == "repair_van" else None
        if canvases:
            into = types.SimpleNamespace(out=options.out / name, scale=options.scale, blend=blend)
            van.render(name, functools.partial(build, model), canvases, into)
    (options.out / "measures.json").write_text(json.dumps(measures(), indent=1) + "\n", encoding="utf-8")


main()
