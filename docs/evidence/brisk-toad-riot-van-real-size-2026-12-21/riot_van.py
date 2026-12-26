"""Models the riot van at the mail truck's scale and renders it in the game's eight directions.

    blender --background --factory-startup --python riot_van.py -- --out DIR

Run by Blender, with nothing installed beside it. The people and the houses are 25 pixels a metre and so is the van: a
unit here is a pixel of the game. Its nose is toward +x and its left side at positive y. It is the van the player said
yes to (`brisk-toad-blender-riot-van-2026-12-14`): dark, a cage over every window, a ram in front, no lamps on its roof,
its doors shut. `--open` slides its right door back, on the room behind it.

The camera, the light, the steps of color, the lines, the way a body is cut and the long shadow are the mail truck's
(`mail_truck.py`, brisk-toad), and the pieces that follow a leaning side the unmarked van's (`unmarked_van.py`,
brisk-toad), run from their own folders.
"""

import argparse
import functools
import itertools
import json
import math
import sys
from pathlib import Path

import bpy

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(EVIDENCE / "brisk-toad-blender-delivery-van-2026-12-14"))

import van  # noqa: E402

car = van.car
mail = van.police.script(EVIDENCE / "brisk-toad-a-mail-truck-2026-12-19" / "mail_truck.py", "mail_truck")
tools = van.police.script(EVIDENCE / "brisk-toad-blender-unmarked-van-2026-12-14" / "unmarked_van.py", "unmarked_van")
flat, METRE, HALF = mail.flat, mail.METRE, mail.HALF  # as wide as the mail truck's box: 54.4 pixels, 2.18 m
RIGHT, LEFT, BLOCK = tools.RIGHT, tools.LEFT, tools.BLOCK

# Its measures. The ram and the step behind reach from -74 to 74: 148 pixels, 5.92 m. It is 69 high, 2.76 m.
NOSE, REAR, RAM, STEP_END = 66.4, -70.4, 74.0, -74.0
SILL, SHOULDER, EAVES, ROOF = 10.6, 36.0, 64.4, 69.0
LEAN = 0.07  # how much narrower the sides get with each pixel of height over the shoulder
LIP, FOOT, TOP = (NOSE - 1.0, 37.4), (53.6, 41.0), (45.6, EAVES)  # the hood's front edge; the windshield, foot and top
AXLES, WHEEL = (45.0, -41.0), 10.6
FLOOR, CEILING, WALL = 16.0, 64.0, 23.4  # the room inside: 1.92 m high, for somebody with a helmet on
BULKHEAD, ROOM_END = 16.0, REAR + 1.4
# The sliding door stands about the van's middle, where the game puts the men it lets out.
DOOR, DOOR_UP = (-12.0, 12.0), (14.0, 63.0)
CAB_DOOR, CAB_UP = (19.0, 41.6), (14.0, 61.0)
REAR_DOOR = (22.4, 14.6, 62.0)  # half as wide as both, their foot and their top
SLIDE, OUT = 24.6, 4.2  # how far the door goes back, and out, clear of the cage it passes
# The windows as far as their cages reach. Each is 17 wide: a frame, three bars a pixel wide, 3 between them.
CAB_WINDOW, DOOR_WINDOW, LONG_WINDOWS = (22.0, 39.0), (-9.0, 8.0), ((-38.0, -21.0), (-64.0, -47.0))
WINDOW_UP = (40.0, 57.0)
BARS_AT = (4.0, 8.0, 12.0)
MIRROR = 3.4

# The colors of the van before, which are those of `art/events/riot_van*.svg`: the paint, the roof, the doors, the
# glass, the bars, the sill, the lamps, the grille.
PAINT, TOPSIDE, DOORS, GLASS, BARS, BLACK = "39414f", "48515f", "2f3641", "1d222b", "7a8494", "221f28"
HEADLAMP, TAIL_LAMP, LOUVER, HOLLOW, AMBER = "e8ddc8", "c4503c", "8a95a4", "17151a", "8f7440"
STEEL, FRAME, RAIL, FLARE, SEAM = "4a4d57", "565e6c", "2a303a", "363d49", "2b2730"
LINING, FLOORING, RIDGE, SEAT, TUBE = "5c6068", "77726c", "8a857e", "8a6450", "9a9da4"

CANVASES = van.headings(side=(152, 92, 0), aslant=(154, 156, 2), end=(66, 156, 2))


def half_at(up):
    """Half its width at a height: upright to the shoulder, and from there on narrower."""
    return HALF - LEAN * max(0.0, up - SHOULDER)


mail.HIGH = ROOF  # `settled()` draws no line on a fold this high
tools.HALF, tools.WHEEL, tools.half_at = HALF, WHEEL, half_at


def on_flank(side, shift=(0.0, 0.0)):
    """Places a point on one side: along it, up it and out of it."""
    return lambda x, z, lift: (x + shift[0], side * (half_at(z) + shift[1] + lift), z)


def behind(across, up, lift):
    return REAR - lift, across, up


def block(made, name, place, along, up, lift, stuff):
    """A box on a face of the van: `place(along, up, lift)` gives a point of that face and how far it stands off it."""
    return made.solid(name, [place(*at, out) for out in lift for at in tools.rectangle(along, up)], BLOCK, stuff)


def sheet(made, name, side, along, up, stuff, proud, deep=0.4, shift=(0.0, 0.0)):
    """A plate that lies on a side all the way up, bent where the side starts to lean."""
    levels = sorted({*up, *([SHOULDER] if up[0] < SHOULDER < up[1] else [])})
    outline = [(along[0], z) for z in levels], [(along[1], z) for z in levels]
    points = [on_flank(side, shift)(x, z, lift) for lift in (-deep, proud) for edge in outline for x, z in edge]
    n, faces = len(levels), []
    for k in range(n - 1):
        a, b, c, d = k, n + k, 2 * n + k, 3 * n + k
        faces += [(a, a + 1, b + 1, b), (c, c + 1, d + 1, d), (a, a + 1, c + 1, c), (b, b + 1, d + 1, d)]
    faces += [(0, n, 3 * n, 2 * n), (n - 1, 2 * n - 1, 4 * n - 1, 3 * n - 1)]
    return made.solid(name, points, faces, stuff)


def cage(made, place, along, up, starts, lift=(1.0, 2.2), wide=1.0):
    """A frame that stands off a window on four stubs, and upright bars so wide, given by where each starts."""
    (x0, x1), (z0, z1) = along, up
    for spot in (((x0, x0 + 1.0), up), ((x1 - 1.0, x1), up), (along, (z0, z0 + 1.4)), (along, (z1 - 1.4, z1))):
        block(made, "cage", place, *spot, lift, flat(FRAME))
    for x in starts:
        block(made, "cage_bar", place, (x, x + wide), (z0 + 0.4, z1 - 0.4), (lift[1] - 0.9, lift[1] + 0.05), made.bars)
    for x, z in itertools.product((x0 + 0.2, x1 - 1.4), (z0 + 0.2, z1 - 1.4)):
        block(made, "cage_stub", place, (x, x + 1.2), (z, z + 1.2), (-0.4, lift[0] + 0.1), flat(BLACK))


def barred_window(made, body, side, along, shift=(0.0, 0.0)):
    """A window set into a side with its cage over it. `body` is what it is cut out of."""
    place = on_flank(side, shift)
    pane = [place(x, z, lift) for lift in (-1.0, 1.6) for x, z in tools.rectangle(along, WINDOW_UP, 1.0)]
    made.cut(body, made.solid("window", pane, BLOCK, flat(GLASS)))
    cage(made, place, along, WINDOW_UP, [along[0] + x for x in BARS_AT])


# ------------------------------------------------------------------------------- the outside ---


def shell(made):
    """One skin from the sill to the eaves with a short blunt hood, and everything open cut out of it."""

    def ring(front, up, inset=0.0):
        return car.plan(front, REAR + inset, half_at(up) - inset, 2.4, up)

    rings = [ring(NOSE - 1.2, SILL, 0.8), ring(NOSE, SILL + 3.0), ring(NOSE, 33.6), ring(*LIP), ring(*FOOT), ring(*TOP)]
    body = car.loft("body", rings, made.paint, made.root)
    tire = flat(car.TYRE)
    for x in AXLES:
        for side in (RIGHT, LEFT):
            made.cut(body, car.disc("well", x, side * 12.0, side * (HALF + 3.0), WHEEL, WHEEL + 1.6, tire, made.root))
    for side in (RIGHT, LEFT):
        edge = (DOOR[0] - 0.8, DOOR[1] + 0.8), (DOOR_UP[0] - 0.8, DOOR_UP[1] + 0.4)
        made.cut(body, made.plate("doorway", side, *edge, flat(BLACK), 2.0, 4.0))
    wide, low, top = REAR_DOOR
    made.cut(body, made.box("rear_way", (REAR - 3.0, -wide, low), (REAR + 1.6, wide, top), flat(BLACK)))
    made.cut(body, made.box("grille", (NOSE - 3.0, -14.6, 21.0), (NOSE + 2.0, 14.6, 32.6), flat(HOLLOW)))
    if made.opened:
        room(made, body)
    mail.settled(body)
    # What is cut from here on has no line round it: behind a cage it would be one line too many.
    for side in (RIGHT, LEFT):
        for along in (CAB_WINDOW, *LONG_WINDOWS):
            barred_window(made, body, side, along)
        near, far = sorted((side * 0.7, side * 21.0))
        pane = [shield(*at, lift) for lift in (-0.8, 1.6) for at in tools.rectangle((near, far), (1.2, SLOPE - 1.0))]
        made.cut(body, made.solid("windshield", pane, BLOCK, flat(GLASS)))


SLOPE = math.hypot(TOP[0] - FOOT[0], TOP[1] - FOOT[1])
WAY = (TOP[0] - FOOT[0]) / SLOPE, (TOP[1] - FOOT[1]) / SLOPE


def shield(across, up, lift):
    """A point on the windshield: pixels across it, pixels up it from its foot, and how far out of it."""
    return FOOT[0] + WAY[0] * up + WAY[1] * lift, across, FOOT[1] + WAY[1] * up - WAY[0] * lift


def roof(made):
    """The armored roof: a plate with its edge, the seams and rivets of its sheets, a hatch a person fits through, two
    vents and a visor. It has no lamps."""
    edge, topside, dark = half_at(EAVES), car.material("roof", TOPSIDE), flat(BLACK)
    crown = [
        car.plan(TOP[0] - back, REAR + inset, edge - inset, 2.4, up)
        for back, inset, up in ((-0.6, -0.2, EAVES - 0.2), (-0.6, -0.2, EAVES + 2.0), (2.6, 3.4, ROOF))
    ]
    van.unlined(car.loft("roof", crown, topside, made.root))
    for side in (RIGHT, LEFT):
        made.across("gutter", side, (REAR + 1.4, edge - 0.3, EAVES - 0.8), (TOP[0], edge + 0.5, EAVES + 0.2), made.line)
    for x in (-46.0, -18.0, 24.0):
        made.box("roof_seam", (x - 0.4, 3.6 - edge, ROOF - 0.2), (x + 0.4, edge - 3.6, ROOF + 0.1), flat(SEAM))
        for y in range(-20, 21, 5):
            made.box("rivet", (x + 1.4, y - 0.4, ROOF), (x + 2.2, y + 0.4, ROOF + 0.3), flat(STEEL))
    x0, x1, half = -8.0, 12.0, 10.0  # the hatch, 0.80 m each way
    made.box("hatch_rim", (x0 - 1.5, -half - 1.6, ROOF - 0.1), (x1 + 1.5, half + 1.6, ROOF + 0.5), flat(SEAM))
    made.box("hatch", (x0, -half, ROOF), (x1, half, ROOF + 1.6), topside)
    made.box("hatch_plate", (x0 + 3.0, 3.0 - half, ROOF + 1.6), (x1 - 3.0, half - 3.0, ROOF + 2.0), flat("414a57"))
    for y in (-6.0, 6.0):
        made.box("hatch_hinge", (x0 - 2.4, y - 1.4, ROOF), (x0 + 1.0, y + 1.4, ROOF + 2.4), flat(STEEL))
    made.box("hatch_handle", (x1 - 2.2, -2.6, ROOF + 1.6), (x1 - 1.2, 2.6, ROOF + 2.6), dark)
    for y in (-11.0, 11.0):
        made.box("vent", (-62.0, y - 5.0, ROOF - 0.1), (-52.0, y + 5.0, ROOF + 1.8), car.material("vent", STEEL))
        for x in (-61.0, -58.0, -55.0):
            made.box("vent_slot", (x, y - 4.0, ROOF + 1.6), (x + 1.2, y + 4.0, ROOF + 1.9), dark)
    low, far = TOP[0] - 1.0, TOP[0] + 4.6
    points = [(x, y, z) for z in (EAVES - 0.4, EAVES + 1.0) for x, y in ((low, 0), (far, 0), (far, 1), (low, 1))]
    spots = [(x, (edge - 2.6) * (2 * y - 1), z - (1.4 if x == far else 0.0)) for x, y, z in points]
    made.solid("visor", spots, BLOCK, topside)


def wheels(made):
    """A truck's steel wheels with five round holes and a heavy hub, under a steel lip."""
    tire, steel, hole = flat(car.TYRE), car.material("steel", "504e57"), flat(HOLLOW)
    proud = -0.3
    rubber = [(0.0, -8.0), (WHEEL, -8.0), (WHEEL, proud - 1.4), (WHEEL - 1.2, proud), (6.9, proud), (6.5, -1.8)]
    dish = [(6.6, proud + 0.05), (6.2, -1.2), (4.7, -1.4), (3.0, -0.5), (2.7, proud + 0.2), (0.0, proud + 0.2)]
    cap = [(1.9, proud + 0.2), (1.5, proud + 0.8), (0.0, proud + 0.9)]
    for x, side in itertools.product(AXLES, (RIGHT, LEFT)):
        made.on_axle("wheel", x, side, rubber, tire)
        made.on_axle("hub.dish", x, side, dish, steel)
        made.on_axle("hub.cap", x, side, cap, flat("35333b"), 20)
        for n in range(5):
            middle = math.radians(90.0) + math.tau * n / 5
            rim = [math.tau * a / 14 for a in range(14)]
            at = [
                (4.6 * math.cos(middle) + 1.35 * math.cos(a), 4.6 * math.sin(middle) + 1.35 * math.sin(a)) for a in rim
            ]
            spots = [(x + a, side * (HALF - 0.9), WHEEL + b) for a, b in at]
            made.solid("hub.hole", spots, [tuple(range(14))], hole)
        for n in range(24):  # the blocks of the tread, where they come round the shoulder of the tire
            turn, points = math.tau * n / 24, []
            for lift, (radius, off) in itertools.product(
                (proud - 1.8, proud + 0.05),
                ((WHEEL - 1.9, -0.06), (WHEEL - 0.05, -0.06), (WHEEL - 0.05, 0.06), (WHEEL - 1.9, 0.06)),
            ):
                a = turn + off
                points.append((x + radius * math.cos(a), side * (HALF + lift), WHEEL + radius * math.sin(a)))
            made.solid("wheel.tread", points, BLOCK, flat("34313a"))
        lip(made, x, side)


def lip(made, x, side):
    """The steel lip over a wheel, from the sill up and round and down again."""
    count, inner, outer = 24, WHEEL + 1.4, WHEEL + 3.2
    points, faces = [], []
    for n in range(count + 1):
        turn = math.pi * n / count
        for radius, lift in ((inner, -0.8), (inner, 1.0), (outer, 1.0), (outer, -0.8)):
            points.append((x + radius * math.cos(turn), side * (HALF + lift), WHEEL + radius * math.sin(turn)))
    for n in range(count):
        a, b = 4 * n, 4 * n + 4
        faces += [(a + k, a + (k + 1) % 4, b + (k + 1) % 4, b + k) for k in range(4)]
    ends = [(0, 1, 2, 3), tuple(4 * count + k for k in range(4))]
    made.solid("flare", points, [*faces, *ends], car.material("flare", FLARE))


def front(made):
    """The cage over the windshield, the hood, the grille, the lamps in their guards, and the ram."""
    dark, steel = flat(BLACK), car.material("trim", STEEL)
    # From the side these bars lie slanted, one close over the other: only a few broad ones stay apart there.
    cage(made, shield, (-22.0, 22.0), (0.6, SLOPE - 0.4), (-16, -6, 4, 14), (2.0, 3.4), 2.0)
    for side in (RIGHT, LEFT):
        for x in (NOSE - 8.6, NOSE - 5.0):  # two rows of slots in the hood
            z = LIP[1] + (FOOT[1] - LIP[1]) * (LIP[0] - x) / (LIP[0] - FOOT[0])
            made.across("hood_slot", side, (x, 4.0, z - 1.0), (x + 1.5, 17.0, z + 0.25), dark)
        made.across("lamp_housing", side, (NOSE - 2.0, 16.4, 21.4), (NOSE + 0.8, 25.6, 31.6), dark)
        made.across("lens", side, (NOSE - 1.6, 17.6, 22.8), (NOSE + 1.2, 24.4, 30.2), flat(HEADLAMP))
        made.across("lamp_guard", side, (NOSE + 1.2, 20.6, 21.8), (NOSE + 1.9, 21.4, 31.2), dark)
        made.plate("marker", side, (NOSE - 7.0, NOSE - 3.6), (25.6, 28.2), flat(AMBER), 0.5)
        made.across("ram_arm", side, (NOSE - 2.0, 11.0, 11.0), (NOSE + 4.0, 14.4, 15.0), dark)
        made.across("ram_post", side, (NOSE + 4.2, 12.2, 17.0), (NOSE + 6.4, 14.8, 35.4), steel)
        made.rod("ram_brace", (NOSE + 5.2, side * 13.5, 34.0), (NOSE - 0.6, side * 13.5, 34.0), 1.8, steel)
    for low in (22.4, 25.2, 28.0, 30.8):
        made.box("louver", (NOSE - 1.8, -14.6, low), (NOSE - 0.4, 14.6, low + 1.4), flat(LOUVER))
    # The ram: a beam of steel with its ends swept back, and a tube across its two uprights.
    wing, tip, low, high = 18.0, HALF - 0.2, 8.4, 19.0
    plan = [(NOSE + 1.6, -wing), (NOSE - 3.4, -tip), (NOSE + 1.0, -tip), (RAM - 0.6, -wing)]
    plan += [(x, -y) for x, y in reversed(plan)]
    points = [(x, y, z) for z in (low, high) for x, y in plan]
    rim = [(n, (n + 1) % 8, 8 + (n + 1) % 8, 8 + n) for n in range(8)]
    level = [(0, 1, 2, 3), (0, 3, 4, 7), (4, 5, 6, 7)]
    made.solid("ram", points, [*rim, *level, *(tuple(8 + n for n in one) for one in level)], steel)
    made.box("ram_edge", (RAM - 1.0, -wing, 12.4), (RAM, wing, 14.4), dark)
    made.box("ram_tube", (NOSE + 4.0, -20.0, 33.4), (NOSE + 6.6, 20.0, 36.0), steel)


def rear(made):
    """Two doors set into their frame, each with its barred window, hinges and bolt; the lamps, a blank plate and a step
    across, with the teeth that keep a boot from slipping."""
    dark, steel = flat(BLACK), car.material("trim", STEEL)
    wide, low, top = REAR_DOOR
    for side in (RIGHT, LEFT):
        y0, y1 = sorted((side * 0.5, side * (wide - 0.8)))
        door = made.box("rear_door", (REAR - 0.1, y0, low + 0.8), (REAR + 1.4, y1, top - 0.8), made.doors)
        along = (3.0, 20.0) if side == LEFT else (-20.0, -3.0)
        pane = [behind(*at, lift) for lift in (-1.0, 1.6) for at in tools.rectangle(along, WINDOW_UP, 1.0)]
        made.cut(door, made.solid("rear_window", pane, BLOCK, flat(GLASS)))
        starts = [along[0] + x if side == LEFT else along[1] - x - 1.0 for x in BARS_AT]
        cage(made, behind, along, WINDOW_UP, starts, (1.0, 2.2))
        for z in (18.0, 35.0, 59.0):
            made.across("hinge", side, (REAR - 0.9, wide - 3.6, z), (REAR + 0.4, wide + 1.6, z + 1.8), dark)
        made.across("lamp_housing", side, (REAR - 0.5, 23.2, 20.0), (REAR + 3.0, HALF + 0.2, 33.0), dark)
        made.across("tail_lamp", side, (REAR - 0.9, 23.8, 21.0), (REAR + 2.4, HALF + 0.4, 32.0), flat(TAIL_LAMP))
        made.across("bolt", side, (REAR - 1.0, 1.0, 16.0), (REAR - 0.2, 1.8, 62.0), steel)
    made.box("rear_handle", (REAR - 1.8, 2.2, 31.4), (REAR - 0.4, 8.4, 33.0), dark)
    made.box("number_plate", (REAR - 0.8, -16.6, 22.0), (REAR - 0.1, -6.6, 27.0), flat("7d776b"))
    made.box("rear_step", (STEP_END, 0.8 - HALF, 8.6), (REAR + 2.0, HALF - 0.8, 12.6), steel)
    for n in range(13):
        y = -24.6 + 3.9 * n
        made.box("tooth", (STEP_END + 0.5, y, 12.5), (REAR - 0.4, y + 2.2, 12.9), dark)
    made.rod("exhaust", (REAR + 12.0, 17.0, 8.0), (REAR + 1.0, 17.0, 8.0), 2.6, flat("3a3236"))


def flanks(made):
    """What is on both sides alike: the rail along the waist, the skirt, the joints of the plates, the cab's door, the
    mirror, the running board and what one holds on to."""
    dark, steel, seam = flat(BLACK), car.material("trim", STEEL), flat(SEAM)
    clear = WHEEL + 3.4
    for side in (RIGHT, LEFT):
        for along in ((REAR + 1.0, DOOR[0] - 1.6), (DOOR[1] + 1.6, CAB_DOOR[0] - 0.2), (CAB_DOOR[1] + 1.0, NOSE - 1.4)):
            made.plate("rail", side, along, (33.0, 35.8), flat(RAIL), 0.9)
        for along in (
            (AXLES[1] + clear, AXLES[0] - clear),
            (REAR + 1.0, AXLES[1] - clear),
            (AXLES[0] + clear, NOSE - 1),
        ):
            made.plate("skirt", side, along, (SILL, 14.0), dark, 0.2, 1.0)
        # The joints of the plates, and the bolts along the long one.
        for x in (-16.2, -44.0):
            sheet(made, "joint", side, (x, x + 0.7), (24.6 if x < -20 else SILL + 3.4, EAVES - 1.2), seam, 0.12)
        for x in range(-67, -18, 6):
            made.plate("bolt_head", side, (x, x + 1.0), (37.4, 38.4), flat(STEEL), 0.4)
        (x0, x1), (z0, z1) = CAB_DOOR, CAB_UP
        low = 24.4  # where its front edge meets the lip over the wheel
        for along, up in (
            ((x0, x0 + 0.8), (z0, z1)),
            ((x1 - 0.8, x1), (low, z1)),
            ((x0, x1), (z1 - 0.8, z1)),
            ((x0, 32.0), (z0, z0 + 0.8)),
        ):
            sheet(made, "door_gap", side, along, up, made.line, 0.14)
        made.plate("handle", side, (x0 + 2.2, x0 + 7.0), (36.6, 38.4), dark, 1.0)
        made.across("cab_step", side, (x0 + 0.6, HALF - 6.0, 8.6), (31.0, HALF + 1.6, 10.4), steel)
        for x, up in ((DOOR[0] - 3.0, (28.0, 50.0)), (x1 + 1.6, (42.0, 56.0))):  # the rails to hold on to
            for z in up:
                made.plate("grab_foot", side, (x - 0.6, x + 0.6), (z - 0.6, z + 0.6), dark, 1.6)
            sheet(made, "grab", side, (x - 0.5, x + 0.5), up, made.bars, 2.0, -1.0)
        near, far = HALF + 0.9, HALF + MIRROR
        made.across("mirror", side, (49.0, near, 43.6), (51.0, far, 56.4), dark)
        for z in (45.0, 53.6):
            made.across("mirror_arm", side, (44.0, HALF - 2.4, z), (50.0, near + 1.0, z + 1.0), dark)
        # The running board under the sliding door, on its brackets.
        made.across("board", side, (DOOR[0] - 3.6, HALF - 2.0, 8.2), (DOOR[1] + 3.6, HALF + 3.0, 10.2), steel)
        for n in range(8):
            x = DOOR[0] - 2.8 + 3.8 * n
            made.across("tooth", side, (x, HALF + 0.8, 10.0), (x + 2.2, HALF + 2.4, 10.6), dark)


def side_door(made, side):
    """One side's door in its opening, or slid back along the side, with its barred window and its handle."""
    shift = (-SLIDE, OUT) if made.opened == side else (0.0, 0.0)
    door = sheet(made, "door", side, DOOR, DOOR_UP, made.doors, 0.0, 1.8, shift)
    barred_window(made, door, side, DOOR_WINDOW, shift)
    (x0, x1), (z0, z1) = DOOR, DOOR_UP
    made.plate("door_rail", side, (x0 + 0.8, x1 - 0.8), (33.0, 35.8), flat(RAIL), 0.9, shift=shift)
    made.plate("door_plate", side, (x0 + 3.0, x1 - 3.0), (17.4, 30.4), made.paint, 0.5, shift=shift)
    made.plate("door_handle", side, (x1 - 7.6, x1 - 2.4), (36.6, 38.4), flat(BLACK), 1.2, shift=shift)
    if made.opened == side:
        for along in ((x0 - 0.5, x0), (x1, x1 + 0.5)):
            sheet(made, "door_edge", side, along, (z0, z1), made.line, 0.1, 1.8, shift)
        made.across("door_arm", side, (x1 - SLIDE - 2.0, HALF - 1.0, 15.0), (x1 - SLIDE, HALF + OUT, 16.4), flat(BLACK))


# -------------------------------------------------------------------------------- the inside ---


def room(made, body):
    """The room behind the cab, seen when a door is open: a ridged floor, ribbed walls, a bench along either wall behind
    the doors with a rail to hold on to over it, and shields in a rack against the bulkhead. Nobody is in it."""
    side = made.opened

    def dim(code, deep):
        """A color as it looks so far in from the open door."""
        return flat(car.toned(code, max(0.34, 0.8 - 0.012 * deep)))

    made.cut(body, made.box("room", (ROOM_END, -WALL, FLOOR), (BULKHEAD, WALL, CEILING), dim(LINING, 30.0)))
    strips = 12
    for n in range(strips):
        y0, y1 = (2.0 * WALL * k / strips - WALL for k in (n, n + 1))
        deep = WALL - side * (y0 + y1) / 2.0
        made.box("floor", (ROOM_END, y0, FLOOR - 0.4), (BULKHEAD, y1, FLOOR + 0.1), dim(FLOORING, deep))
        made.box("floor_ridge", (ROOM_END, y0 + 1.4, FLOOR), (BULKHEAD, y0 + 2.4, FLOOR + 0.5), dim(RIDGE, deep))
    for wall in (RIGHT, LEFT):
        deep = WALL - side * wall * 18.0
        made.across("bench", wall, (ROOM_END, WALL - 10.0, 26.0), (DOOR[0] - 4.0, WALL, 28.0), dim(SEAT, deep))
        made.across("bench_back", wall, (ROOM_END, WALL - 2.0, 32.0), (DOOR[0] - 4.0, WALL, 48.0), dim(SEAT, deep))
        for x in (-60.0, -38.0, DOOR[0] - 5.4):
            made.across("bench_leg", wall, (x, WALL - 9.6, FLOOR), (x + 1.4, WALL - 8.2, 26.0), dim(TUBE, deep))
        made.rod("hand_rail", (ROOM_END, wall * 12.0, 61.0), (BULKHEAD, wall * 12.0, 61.0), 1.2, dim(TUBE, deep))
    for n in range(4):  # the shields, one behind the other
        x = BULKHEAD - 1.6 - 1.6 * n
        made.box(
            "shield", (x, -8.0 + 2.0 * n, FLOOR + 1.0), (x + 0.8, 10.0 + 2.0 * n, FLOOR + 26.0), dim(TUBE, 10.0 + 4 * n)
        )
    made.plate("sill_plate", side, DOOR, (DOOR_UP[0] - 0.8, FLOOR), flat(STEEL), -0.2, 3.8)


def build(opened=None):
    """Builds the van and hands back its root, which carries its heading. `opened` is the side whose door is open."""
    made = tools.Build(opened, 1.0, 0.0)
    made.root.name = "riot van"
    made.paint, made.doors, made.bars = car.material("paint", PAINT), car.material("doors", DOORS), flat(BARS)
    for part in (shell, roof, wheels, front, rear, flanks):
        part(made)
    for side in (RIGHT, LEFT):
        side_door(made, side)
    made.box("underbody", (REAR + 4.0, -14.0, 5.6), (NOSE - 4.0, 14.0, SILL + 0.4), flat(HOLLOW))
    return made.root


def measures():
    """What it covers and how high it is, read off the model in pixels of the game, 25 to a metre."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    spots = [
        (part.name.split(".")[0], vertex.co)
        for part in build().children
        if part.type == "MESH" and not part.name.startswith("arch")
        for vertex in part.data.vertices
    ]

    def span(axis, only=(), left_out=(), under=math.inf):
        at = [s[axis] for name, s in spots if (not only or name in only) and name not in left_out and s.z < under]
        return round(max(at) - min(at), 1)

    wide, low, top = REAR_DOOR
    return {
        "a metre": METRE,
        "footprint, long and wide, over the ram, the step behind and the tires": [span(0), span(1, ("wheel",))],
        "wide over its box": round(2 * HALF, 1),
        "wide over its running boards": span(1, ("board",)),
        "wide over its mirrors": span(1),
        "high, to the roof": ROOF,
        "high, over the hatch": span(2),
        "the sliding door, wide and high": [DOOR[1] - DOOR[0], DOOR_UP[1] - DOOR_UP[0]],
        "its way in, over the floor": [DOOR[1] - DOOR[0], DOOR_UP[1] - FLOOR],
        "the cab's door, wide and high": [round(CAB_DOOR[1] - CAB_DOOR[0], 1), CAB_UP[1] - CAB_UP[0]],
        "the two rear doors, wide and high": [2 * wide, round(top - low, 1)],
        "the running board and the floor over the ground": [10.2, FLOOR],
        "the room inside, long, wide and high": [round(BULKHEAD - ROOM_END, 1), 2 * WALL, CEILING - FLOOR],
        "the door's middle from the van's middle": sum(DOOR) / 2,
    }


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="riot_van.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--view", action="append", choices=tuple(CANVASES), help="one direction (repeatable; all)")
    parser.add_argument("--open", action="store_true", help="with its right door slid back")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size it is rendered at (16)")
    parser.add_argument("--blend", type=Path, help="also save the scene as this .blend file")
    options = parser.parse_args(given)
    canvases = {way: CANVASES[way] for way in options.view or CANVASES}
    made = functools.partial(build, RIGHT if options.open else None)
    press = mail.sized()
    car.set_up = mail.lined(car.set_up)
    van.police.long_shadows = lambda out: press.shadows(van.police, made, {way: (way, False) for way in canvases}, out)
    van.render("riot_van", made, canvases, options)
    (options.out / "measures.json").write_text(json.dumps(measures(), indent=1) + "\n", encoding="utf-8")


main()
