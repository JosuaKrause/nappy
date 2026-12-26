"""Models the unmarked van at the mail truck's scale and renders it in the game's eight directions.

    blender --background --factory-startup --python unmarked_van.py -- --out DIR

Run by Blender, with nothing installed beside it. The people and the houses are 25 pixels a metre and so is the van: a
unit here is a pixel of the game. Its nose is toward +x and its left side at positive y. It is the old cargo van the
player said yes to (`brisk-toad-blender-unmarked-van-2026-12-14`): low, a hood in front of its windshield, no window
behind the cab, two plain doors at the back, a door that slides on either side, and nothing written on it. `--open`
slides one side's door back, on the room behind it, and `--step` rolls its wheels on by a third of the way from one
spoke to the next.

The camera, the light, the steps of color, the lines, the way a body is cut and the long shadow are the mail truck's
(`mail_truck.py`, brisk-toad), and the pieces that follow a leaning side, the dents and the light in the room those of
the van before (`unmarked_van.py`, brisk-toad), run from their own folders.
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
old = van.police.script(EVIDENCE / "brisk-toad-blender-unmarked-van-2026-12-14" / "unmarked_van.py", "old_van")
flat, METRE = mail.flat, mail.METRE
RIGHT, LEFT, BLOCK, rectangle = old.RIGHT, old.LEFT, old.BLOCK, old.rectangle

# Its measures. The bumpers reach from -69 to 69: 138 pixels, 5.52 m. It is 52 wide, 2.08 m, and 58 high, 2.32 m.
NOSE, REAR, BUMPER, HALF = 67.0, -67.0, 2.0, 26.0
SILL, SHOULDER, EAVES, ROOF = 10.6, 30.0, 54.0, 58.0
LEAN = 0.06  # how much narrower the sides get with each pixel of height over the shoulder
LIP, FOOT, TOP = (NOSE - 2.6, 31.4), (43.0, 36.4), (31.0, EAVES)  # the hood's front edge; the windshield, foot and top
AXLES, WHEEL = (47.0, -43.0), 9.6
# The sliding door, along and up. A person is 44 high and bends his head to go through it.
DOOR, DOOR_UP = (-17.0, 9.0), (13.0, 52.0)
SLIDE, OUT = 27.4, 3.0  # how far the door goes back along the side, and out of it
CAB_DOOR, CAB_UP = (11.6, 34.6), (13.0, 52.0)
REAR_DOOR = (20.4, 13.4, 52.0)  # half as wide as both, their foot and their top
ROOM_END, BULKHEAD, WALL, FLOOR, CEILING = REAR + 2.4, 10.0, 22.4, 14.4, 53.4
MIRROR = 4.4

# The colors of the van before.
PAINT, TOPSIDE, GLASS, SIDE_GLASS, BLACK = old.PAINT, old.TOPSIDE, old.GLASS, old.SIDE_GLASS, old.BLACK
HEADLAMP, TAIL_LAMP, HOLLOW = old.HEADLAMP, old.TAIL_LAMP, old.HOLLOW
BEAD, STEEL, BUMPERS, GLINT = "50555e", "6b6e75", "4b4d54", "3b4552"
SPOKE, RIM, GAP = "73767e", "4f4d56", "131117"  # the muted wheel of busy-koala
SPOKES, STEPS = 5, 3

CANVASES = van.headings(side=(144, 84, 0), aslant=(148, 146, 2), end=(66, 144, 2))
SHOWS = {
    "right": ("east", "south-east", "north-east", "south", "north"),
    "left": ("west", "south-west", "north-west", "south", "north"),
}


def half_at(up):
    """Half its width at a height: upright to the shoulder, and from there on narrower."""
    return HALF - LEAN * max(0.0, up - SHOULDER)


mail.HIGH = ROOF  # `settled()` draws no line on a fold this high
old.HALF, old.WHEEL, old.half_at = HALF, WHEEL, half_at
old.DAYLIGHT = tuple((deep * HALF / 12.6, share) for deep, share in old.DAYLIGHT)


def sheet(made, name, side, along, up, stuff, proud, deep=0.4, shift=(0.0, 0.0)):
    """A plate that lies on a side all the way up, bent where the side starts to lean."""
    levels = sorted({*up, *([SHOULDER] if up[0] < SHOULDER < up[1] else [])})
    points = [
        (x + shift[0], side * (half_at(z) + shift[1] + lift), z)
        for lift in (-deep, proud)
        for x in along
        for z in levels
    ]
    n, faces = len(levels), []
    for k in range(n - 1):
        a, b, c, d = k, n + k, 2 * n + k, 3 * n + k
        faces += [(a, a + 1, b + 1, b), (c, c + 1, d + 1, d), (a, a + 1, c + 1, c), (b, b + 1, d + 1, d)]
    faces += [(0, n, 3 * n, 2 * n), (n - 1, 2 * n - 1, 4 * n - 1, 3 * n - 1)]
    return made.solid(name, points, faces, stuff)


def pressed(made, target, side, along, up, deep=0.8, shift=(0.0, 0.0)):
    """A panel pressed into the sheet, with an edge that slants in: steel where another van has a window."""
    points = [
        (x + shift[0], side * (half_at(z) + shift[1] + lift), z)
        for lift, inset in ((1.0, -1.1), (-deep, 1.1))
        for x, z in rectangle(along, up, inset)
    ]
    made.cut(target, made.solid("pressing", points, BLOCK, made.paint))


def lathe(made, name, at, out, profile, stuff, sides=40):
    """A round thing on an end of the van, 1 its nose and -1 its tail."""
    points, faces = old.turned(at[1:], lambda far, y, z: (at[0] + out * far, y, z), profile, sides)
    return made.solid(name, points, faces, stuff)


# ------------------------------------------------------------------------------- the outside ---


def shell(made):
    """One skin from the sill to the eaves: upright behind, and in front the nose, the long hood and the windshield; and
    everything open cut out of it."""

    def ring(front, up, inset=0.0):
        return car.plan(front, REAR + inset, half_at(up) - inset, 2.6, up)

    rings = [ring(NOSE - 1.2, SILL, 0.8), ring(NOSE, SILL + 2.4), ring(NOSE - 0.6, 29.6), ring(*LIP), ring(*FOOT)]
    body = car.loft("body", [*rings, ring(*TOP)], made.paint, made.root)
    for x, side in itertools.product(AXLES, (RIGHT, LEFT)):
        well = car.disc("well", x, side * 12.0, side * (HALF + 3.0), WHEEL, WHEEL + 1.0, flat(car.TYRE), made.root)
        made.cut(body, well)
    for side in (RIGHT, LEFT):
        edge = (DOOR[0] - 0.7, DOOR[1] + 0.7), (DOOR_UP[0] - 0.7, DOOR_UP[1] + 0.7)
        made.cut(body, sheet(made, "doorway", side, *edge, flat(BLACK), 2.0, 4.0))
    wide, low, top = REAR_DOOR
    made.cut(body, made.box("rear_way", (REAR - 3.0, -wide, low), (REAR + 1.4, wide, top), flat(BLACK)))
    made.cut(body, made.box("grille", (NOSE - 3.6, -14.0, 18.0), (NOSE + 2.0, 14.0, 27.4), flat(HOLLOW)))
    if made.opened:
        room(made, body)
    mail.settled(body)
    # What is cut from here on has no line round it.
    pane = [shield(*at, lift) for lift in (-0.8, 1.6) for at in ((-1, 0.07), (1, 0.07), (1, 0.93), (-1, 0.93))]
    made.cut(body, made.solid("windshield", pane, BLOCK, flat(GLASS)))
    for side in (RIGHT, LEFT):
        window = [(14.2, 38.4), (33.0, 38.4), (27.4, 50.2), (14.2, 50.2)]
        made.cut(body, made.slab("window", side, window, flat(SIDE_GLASS), 2.0, 0.8))
        for along in ((-64.4, -43.4), (-40.2, -20.0)):
            pressed(made, body, side, along, (39.4, 50.4))
        rail = made.plate("rail", side, (REAR + 1.6, DOOR[0] - 0.8), (34.6, 36.4), made.line, 1.0, 0.8)
        made.cut(body, rail)
    # Where it has been hit: a blank panel and the fender on the right; the cab's door and the tail on the left.
    for at, side, broad, deep in (
        ((-55.0, 25.0), RIGHT, 5.0, 1.1),
        ((59.0, 24.4), RIGHT, 3.6, 0.9),
        ((21.0, 24.0), LEFT, 4.4, 1.1),
        ((-60.0, 26.0), LEFT, 3.6, 0.9),
    ):
        made.dent(body, (at[0], side * half_at(at[1]), at[1]), (0.0, side, 0.0), broad, deep)


def shield(across, up, lift=0.0):
    """A point on the windshield: -1 to 1 across it, 0 to 1 up it, `lift` out of it."""
    x, z = (a + (b - a) * up for a, b in zip(FOOT, TOP, strict=True))
    return x + 0.83 * lift, across * (half_at(z) - 3.4), z + 0.56 * lift


def hood(along, across, lift):
    """A point on the hood: 0 at the windshield and 1 at its front edge."""
    x, z = (a + (b - a) * along for a, b in zip(FOOT, LIP, strict=True))
    return x, across, z + lift


def roof(made):
    """The roof, crowned: three sheets with a joint between two, the beads that stiffen them, and the gutters."""
    edge = half_at(EAVES)
    crown = [
        car.plan(TOP[0] - back, REAR + inset, edge - inset, 2.4, up)
        for back, inset, up in ((-0.5, -0.2, EAVES - 0.2), (-0.5, -0.2, EAVES + 1.6), (3.0, 3.4, ROOF))
    ]
    van.unlined(car.loft("roof", crown, car.material("roof", TOPSIDE), made.root))
    for low, far in ((-59.0, -36.0), (-31.0, -8.0), (-3.0, 20.0)):
        for y in (-15.0, -9.0, -3.0, 3.0, 9.0, 15.0):
            made.box("bead", (low, y - 0.6, ROOF - 0.1), (far, y + 0.6, ROOF + 0.4), flat(BEAD))
    for x in (-33.5, -5.5):
        made.box("roof_joint", (x - 0.4, 3.6 - edge, ROOF - 0.2), (x + 0.4, edge - 3.6, ROOF + 0.1), flat("454a52"))
    for side in (RIGHT, LEFT):
        made.across("gutter", side, (REAR + 1.4, edge - 0.3, EAVES - 0.8), (TOP[0], edge + 0.5, EAVES + 0.2), made.line)


def wheels(made):
    """Each a tire with a rim, five muted spokes and a hub standing in it, as the police car has them."""
    inside, ring = 0.75 * WHEEL, 1.1
    parts = (
        ("wheel", [(0.1, -8.0), (WHEEL, -8.0), (WHEEL, 0.0), (inside, 0.0), (inside, -2.0)], car.TYRE),
        ("hub", [(inside, -1.8), (0.1, -1.8)], GAP),
        ("hub", [(inside, 0.1), (inside - ring, 0.1), (inside - ring, -1.6)], RIM),
        ("hub", [(2.0, -1.6), (2.0, 0.2), (0.1, 0.2)], SPOKE),
    )
    for x, side in itertools.product(AXLES, (LEFT, RIGHT)):
        for name, profile, code in parts:
            made.on_axle(name, x, side, [(reach, out - 0.4) for reach, out in profile], flat(code), 48)
        for n in range(SPOKES):
            # Seen with the nose to the right, a wheel that rolls forward turns clockwise.
            angle = math.radians(78.0 if x > 0 else 90.0) + n * math.tau / SPOKES - made.rolled
            c, s = math.cos(angle), math.sin(angle)
            arm = [(0.0, -1.0), (inside - 0.5, -1.35), (inside - 0.5, 1.35), (0.0, 1.0)]
            outline = [(x + a * c - w * s, WHEEL + a * s + w * c) for a, w in arm]
            mail.prism("hub", outline, side * (HALF - 1.6), side * (HALF - 0.5), flat(SPOKE), made.root)


def front(made):
    """The hood with its gaps, its crease and the slot the air goes in by, the wipers, the grille, the round lamps and
    the markers beside them."""
    steel, dark = car.material("trim", STEEL), flat(BLACK)

    def strip(name, spots, stuff, lift=0.14):
        made.solid(name, [hood(*spot, up) for up in (-0.5, lift) for spot in spots], BLOCK, stuff)

    for side in (RIGHT, LEFT):
        strip("hood_gap", [(0.1, side * 20.6), (0.97, side * 20.0), (0.97, side * 19.2), (0.1, side * 19.8)], made.line)
    strip("cowl", [(0.03, -18.0), (0.12, -18.0), (0.12, 18.0), (0.03, 18.0)], dark)
    ridge = [hood(0.2, -2.6, 0.0), hood(0.2, 2.6, 0.0), hood(0.95, 2.0, 0.0), hood(0.95, -2.0, 0.0)]
    top = [hood(0.26, 0.0, 0.9), hood(0.92, 0.0, 0.8)]
    made.solid("ridge", [*ridge, *top], [(0, 1, 2, 3), (1, 2, 5, 4), (3, 0, 4, 5), (0, 1, 4), (2, 3, 5)], made.paint)
    for start, wide in ((-0.62, 0.2), (-0.34, 0.08)):  # light on the glass
        streak = [(start, 0.09), (start + wide, 0.09), (start + wide + 0.26, 0.91), (start + 0.26, 0.91)]
        van.unlined(car.pane("glint", [shield(*at, -0.7) for at in streak], flat(GLINT), made.root, 0.05))
    for across in (-0.04, 0.74):
        arm = [shield(across, 0.06, 0.2), shield(across - 0.62, 0.3, 0.2)]
        arm += [(x - 0.4, y, z + 0.8) for x, y, z in reversed(arm)]
        made.solid("wiper", arm, [(0, 1, 2, 3)], dark)
    for low in (19.8, 23.4):
        made.box("bar", (NOSE - 1.6, -14.0, low), (NOSE - 0.8, 14.0, low + 1.2), steel)
    for side in (RIGHT, LEFT):
        at = (NOSE - 0.3, side * 19.4, 22.8)
        lathe(made, "bezel", at, 1.0, [(4.2, -0.6), (4.2, 0.5), (3.3, 0.3), (3.2, -0.4)], steel)
        lathe(made, "lens", at, 1.0, [(3.2, -0.2), (2.2, 0.4), (0.0, 0.6)], flat(HEADLAMP))
        made.plate("marker", side, (NOSE - 7.4, NOSE - 3.4), (26.0, 28.2), flat(old.MARKER), 0.4)


def ends(made):
    """The bumpers, and the rear: two doors of plain steel with their hinges, the tall lamps, a blank plate, the
    exhaust."""
    steel, dark, (wide, low, top) = car.material("bumper", BUMPERS), flat(BLACK), REAR_DOOR
    for x, out in ((NOSE, 1.0), (REAR, -1.0)):
        near, far = sorted((x - out * 3.0, x + out * BUMPER))
        made.box("bumper", (near, 0.6 - HALF, 9.4), (far, HALF - 0.6, 14.0), steel)
        for side in (RIGHT, LEFT):
            near, far = sorted((x - out * 7.6, x - out * 0.6))
            made.across("bumper_end", side, (near, HALF - 2.0, 9.6), (far, HALF + 0.3, 13.8), steel)
    lamp = half_at(33.0)
    for side in (RIGHT, LEFT):
        y0, y1 = sorted((side * 0.4, side * (wide - 0.8)))
        door = made.box("rear_door", (REAR - 0.1, y0, low + 0.8), (REAR + 1.4, y1, top - 0.8), made.paint)
        for up in ((37.4, 49.4), (16.6, 33.0)):  # the upper ones are where the windows would be
            points = [
                (x, side * y, z)
                for x, inset in ((REAR - 1.0, -1.1), (REAR + 0.7, 1.1))
                for y, z in rectangle((3.4, 17.0), up, inset)
            ]
            made.cut(door, made.solid("rear_pressing", points, BLOCK, made.paint))
        for z in (17.0, 34.0, 47.6):
            made.across("hinge", side, (REAR - 0.9, wide - 3.0, z), (REAR + 0.4, wide + 1.4, z + 2.0), dark)
        made.across("lamp_housing", side, (REAR - 0.5, 22.4, 20.4), (REAR + 3.2, lamp + 0.3, 33.8), dark)
        made.across("tail_lamp", side, (REAR - 0.9, 23.0, 21.4), (REAR + 2.6, lamp + 0.6, 32.8), flat(TAIL_LAMP))
        if side == LEFT:
            made.dent(door, (REAR - 0.1, 10.0, 35.2), (-1.0, 0.0, 0.0), 3.2, 0.8)
    made.box("rear_handle", (REAR - 1.2, 1.6, 34.2), (REAR, 6.4, 36.0), dark)
    # The plate in its frame, under its own dirt: nothing on it.
    made.box("plate_frame", (REAR - 0.6, -16.4, 20.6), (REAR + 0.8, -4.6, 27.0), dark)
    made.box("number_plate", (REAR - 0.8, -15.8, 21.2), (REAR - 0.4, -5.2, 26.4), flat("7d776b"))
    made.rod("exhaust", (REAR + 12.0, 16.0, 7.6), (REAR - 0.6, 16.0, 7.6), 2.2, flat("3a3236"))


def flanks(made):
    """What is on both sides: the cab's door, the sill, the mirror, the crease along the side, the joint of the blank
    sheets; and the rust, which is not the same on both."""
    dark, clear = flat(BLACK), WHEEL + 1.4
    (x0, x1), (z0, z1) = CAB_DOOR, CAB_UP
    for side in (RIGHT, LEFT):
        for along in (
            (AXLES[1] + clear, AXLES[0] - clear),
            (REAR + 7.8, AXLES[1] - clear),
            (AXLES[0] + clear, NOSE - 7.8),
        ):
            made.plate("skirt", side, along, (SILL, 12.4), dark, 0.2, 1.0)
        # The gap round the cab's door, whose front edge leans with the windshield from the window up.
        sheet(made, "door_gap", side, (x0, x0 + 0.8), (z0, z1), made.line, 0.14)
        sheet(made, "door_gap", side, (x1 - 0.8, x1), (z0, 38.0), made.line, 0.14)
        lean = [(x1 - 0.8, 38.0), (x1, 38.0), (28.8, z1), (28.0, z1)]
        made.slab("door_gap", side, lean, made.line, 0.14)
        made.plate("door_gap", side, (x0, 28.8), (z1 - 0.8, z1), made.line, 0.14)
        made.plate("door_gap", side, (x0, x1), (z0, z0 + 0.8), made.line, 0.14)
        made.plate("handle", side, (x0 + 2.0, x0 + 6.4), (34.4, 36.2), dark, 0.9)
        for along in ((REAR + 3.0, DOOR[0] - 1.4), (x0 + 1.4, x1 - 1.4), (x1 + 0.8, LIP[0] - 2.0)):
            made.plate("crease", side, along, (28.8, 29.8), made.paint, 0.6)
        made.plate("joint", side, (-42.2, -41.5), (37.4, EAVES - 1.2), made.line, 0.12)
        # The mirror on its two arms, before the window's front edge.
        near = half_at(44.0) + 0.9
        made.across("mirror", side, (36.0, near, 39.6), (38.0, HALF + MIRROR, 50.4), dark)
        for z in (41.0, 48.0):
            made.across("mirror_arm", side, (32.6, half_at(z) - 2.0, z), (36.6, near + 1.0, z + 1.0), dark)
    for side, corners in (
        (RIGHT, ((-31.4, 18.4), (-30.6, 14.6), (-29.4, 12.4), (-24.6, 12.4), (-27.4, 14.4), (-29.2, 16.8))),
        (RIGHT, ((14.0, 12.4), (24.0, 12.4), (21.0, 14.4), (16.4, 14.0))),
        (RIGHT, ((-63.6, 14.0), (-57.4, 14.0), (-59.6, 16.0), (-62.4, 15.6))),
        (LEFT, ((30.0, 12.4), (34.4, 12.4), (35.6, 16.6), (33.0, 15.0))),
        (LEFT, ((-31.4, 18.0), (-30.8, 14.4), (-29.8, 12.4), (-26.0, 12.4), (-28.8, 15.0))),
        (LEFT, ((-64.0, 14.0), (-57.0, 14.0), (-58.2, 17.0), (-62.6, 16.0))),
    ):
        made.slab("rust", side, corners, flat(old.RUST), 0.12)
    made.plate("filler_flap", LEFT, (-37.0, -31.4), (30.6, 34.0), car.material("flap", old.OTHER_PAINT), 0.2)


def side_door(made, side):
    """One side's door in its opening, or slid back along the side, with its pressed panel and its handle."""
    shift = (-SLIDE, OUT) if made.opened == side else (0.0, 0.0)
    (x0, x1), (z0, z1) = DOOR, DOOR_UP
    door = sheet(made, "door", side, DOOR, DOOR_UP, made.paint, 0.0, 1.8, shift)
    pressed(made, door, side, (x0 + 2.6, x1 - 2.6), (39.4, 50.0), shift=shift)
    if side == LEFT:
        at = (x0 + 9.0 + shift[0], side * (HALF + shift[1]), 21.4)
        made.dent(door, at, (0.0, side, 0.0), 3.4, 0.8)
    made.plate("door_crease", side, (x0 + 1.0, x1 - 1.0), (28.8, 29.8), made.paint, 0.6, shift=shift)
    made.plate("door_handle", side, (x1 - 7.0, x1 - 2.4), (34.4, 36.2), flat(BLACK), 0.9, shift=shift)
    if made.opened == side:
        for along in ((x0 - 0.5, x0), (x1, x1 + 0.5)):
            sheet(made, "door_edge", side, along, (z0, z1), made.line, 0.1, 1.8, shift)
        x = x1 - SLIDE  # the arm that holds it to the sill
        made.across("door_arm", side, (x - 2.0, HALF - 1.0, 14.0), (x, HALF + OUT, 15.4), flat(BLACK))


# -------------------------------------------------------------------------------- the inside ---


def room(made, body):
    """The room behind the cab: a floor of ridged steel, the ribs of the walls, the boxes over the wheels, and a bench
    against the bulkhead, clear of both doors. Nothing and nobody is in it. The daylight lies on the floor by the sill
    and fades inward."""
    side = made.opened
    lining, floor, ridge, vinyl, plate = (
        old.by_daylight(name, code, side)
        for name, code in (
            ("lining", old.LINING),
            ("floor", old.RIBBED),
            ("ridge", old.RIDGE),
            ("vinyl", old.VINYL),
            ("sill_plate", old.SILL_PLATE),
        )
    )
    made.cut(body, made.box("room", (ROOM_END, -WALL, FLOOR), (BULKHEAD, WALL, CEILING), lining))
    made.box("floor", (ROOM_END, -WALL, FLOOR - 0.4), (BULKHEAD, WALL, FLOOR + 0.1), floor)
    for n in range(8):
        y = -18.2 + 5.2 * n
        made.box("floor_ridge", (ROOM_END, y - 0.8, FLOOR), (BULKHEAD, y + 0.8, FLOOR + 0.8), ridge)
    for wall in (RIGHT, LEFT):
        for x in (-60.0, -50.0, -40.0, -30.0, -20.0):
            made.across("rib", wall, (x - 0.8, WALL - 1.6, FLOOR), (x + 0.8, WALL + 0.1, CEILING), ridge)
        low, far = (AXLES[1] - 11.4, WALL - 8.0, FLOOR - 0.2), (AXLES[1] + 11.4, WALL + 0.1, 22.0)
        made.across("wheel_box", wall, low, far, floor)
        if wall != side:  # the inside of the shut door, with its frame
            for (a, b), (low, far) in (
                ((DOOR[0], DOOR[0] + 1.8), DOOR_UP),
                ((DOOR[1] - 1.8, DOOR[1]), DOOR_UP),
                (DOOR, (33.0, 35.0)),
            ):
                made.across("door_frame", wall, (a, WALL - 0.4, max(low, FLOOR)), (b, WALL + 0.6, far), ridge)
    # The bench: a seat and a back of worn vinyl on a steel frame, for two.
    made.box("seat", (1.0, -11.5, FLOOR + 9.0), (BULKHEAD, 11.5, FLOOR + 11.4), vinyl)
    made.box("seat_back", (BULKHEAD - 2.0, -11.5, FLOOR + 13.0), (BULKHEAD + 0.1, 11.5, FLOOR + 25.0), vinyl)
    for y in (-10.4, 0.0, 10.4):
        made.box("bench_leg", (1.6, y - 0.6, FLOOR), (2.8, y + 0.6, FLOOR + 9.0), ridge)
    # The sill of the open door, worn bright.
    made.plate("step", side, (DOOR[0] - 0.7, DOOR[1] + 0.7), (DOOR_UP[0] - 0.7, FLOOR + 0.2), plate, -0.2, 3.8)


def build(opened=None, step=0):
    """Builds the van and hands back its root, which carries its heading. `opened` is the side whose door is open."""
    made = old.Build(opened, 1.0, math.tau / SPOKES * step / STEPS)
    made.root.name = "unmarked van"
    for part in (shell, roof, wheels, front, ends, flanks):
        part(made)
    for side in (RIGHT, LEFT):
        side_door(made, side)
    made.box("underbody", (REAR + 4.0, -14.0, 5.6), (NOSE - 4.0, 14.0, SILL + 0.4), flat(HOLLOW))
    return made.root


def owners(scene, root, path, marks):
    """`owners()` of `parts.py` for a body that is cut by things of other colors: every color of a piece is marked and
    not only its first, or the bluish ones would go into the picture of the wheels."""
    worn = {thing: list(thing.data.materials) for thing in root.children}
    for thing, stuffs in worn.items():
        for n in range(len(stuffs)):
            thing.data.materials[n] = marks[van.cut.part_of(thing)]
    seen, np = van.cut.render(scene, path, lines=False), van.cut.np
    for thing, stuffs in worn.items():
        for n, stuff in enumerate(stuffs):
            thing.data.materials[n] = stuff
    return np.where(seen[..., 3] > 0.5, np.argmax(seen[..., :3], axis=2) + 1, van.cut.NOBODY)


def measures():
    """What it covers and how high it is, read off the model in pixels of the game, 25 to a metre."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    spots = [
        (part.name.split(".")[0], vertex.co)
        for part in build().children
        if part.type == "MESH" and not part.name.startswith("arch")
        for vertex in part.data.vertices
    ]

    def span(axis, only=()):
        at = [spot[axis] for name, spot in spots if not only or name in only]
        return round(max(at) - min(at), 1)

    wide, low, top = REAR_DOOR
    return {
        "a metre": METRE,
        "footprint, long and wide, over the bumpers and its box": [span(0), round(2 * HALF, 1)],
        "wide over its tires": span(1, ("wheel",)),
        "wide over its mirrors": span(1),
        "high, to the roof": ROOF,
        "the sliding door, wide and high": [DOOR[1] - DOOR[0], DOOR_UP[1] - DOOR_UP[0]],
        "its way in, over the floor": [DOOR[1] - DOOR[0], round(DOOR_UP[1] - FLOOR, 1)],
        "how far it stands out when open": OUT,
        "the door's middle from the van's middle": sum(DOOR) / 2,
        "the floor over the ground": FLOOR,
        "the room inside, long, wide and high": [round(a, 1) for a in (BULKHEAD - ROOM_END, 2 * WALL, CEILING - FLOOR)],
        "the cab's door, wide and high": [round(CAB_DOOR[1] - CAB_DOOR[0], 1), CAB_UP[1] - CAB_UP[0]],
        "the two rear doors, wide and high": [2 * wide, round(top - low, 1)],
        "the hood, long, and its front edge over the ground": [round(NOSE - FOOT[0], 1), LIP[1]],
        "from axle to axle": AXLES[0] - AXLES[1],
        "a wheel, high": 2 * WHEEL,
    }


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="unmarked_van.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--view", action="append", choices=tuple(CANVASES), help="one direction (repeatable; all)")
    parser.add_argument("--open", choices=tuple(SHOWS), help="this side's door slid back, in the views that show it")
    parser.add_argument("--step", type=int, choices=range(STEPS), default=0, help="how far its wheels have rolled (0)")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size it is rendered at (16)")
    parser.add_argument("--blend", type=Path, help="also save the scene as this .blend file")
    options = parser.parse_args(given)
    canvases = {way: CANVASES[way] for way in options.view or SHOWS.get(options.open, CANVASES)}
    made = functools.partial(build, {"right": RIGHT, "left": LEFT}.get(options.open), options.step)
    press = mail.sized()
    car.set_up = mail.lined(car.set_up)
    van.cut.owners = owners
    van.police.long_shadows = lambda out: press.shadows(van.police, made, {way: (way, False) for way in canvases}, out)
    van.render("unmarked_van", made, canvases, options)
    (options.out / "measures.json").write_text(json.dumps(measures(), indent=1) + "\n", encoding="utf-8")


main()
