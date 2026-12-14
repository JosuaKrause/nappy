"""Models the sewer crew's repair van with the site it works at, and renders it.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python sewer_van.py -- --out DIR

The van is a cab with a box behind it, after the player's photo of a repair van at a manhole
(`docs/reference/repair-van-at-manhole-01.jpg`), in the gray-green and the cream of today's drawing. It stands with the
site (`work_site.py` beside this file) at the rear end of its left side: the game shows that side on a street from west
to east, the van heading west, and its rear on one from north to south. It is one model turned, and not two layouts.

The camera, the light, the steps of color, the lines and the long shadow are those of the delivery van (`van.py`,
brisk-toad) and the scripts it runs, run from their own folders.

Under DIR, `van/` has `sewer_van_<direction>.png` at the game's size, finer ones in `large/`, the long shadows in
`shadow/` and `report.json`; `site/` has the same of the site with no van, `work_site_<direction>.png`. The game
shows west and north; the other six are rendered for the sheet of the model alone.
"""

import argparse
import functools
import json
import math
import sys
import types
from pathlib import Path

import bpy
from mathutils import Euler, Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))

import work_site as site  # noqa: E402

van, car, flat, shade = site.van, site.car, site.flat, site.shade

# From `art/events/repair_van_sewer.svg`: the paint, the roof, the cream of its stripe and its lamps, the dark skirt,
# the glass, the red lamps and the amber ones, the reel's plate, its hose and its axle.
PAINT, ROOF, CREAM, SKIRT, GLASS = "858a70", "9aa08a", "e8ddc8", "221f28", "2f3742"
TAIL_LAMP, BLINKER, PLATE, HOSE, AXLE = "c4503c", "e8b64a", "58524d", "4a4e56", "8a95a4"
GLINT, TRIM, STEEL = "556779", "6f745d", "6a6570"

# The van's place under the root: where its middle line and its rear are. The site's place is the middle of the hole.
MIDDLE, REAR = -9.4, -12.4
SITE = (-11.8, 10.2, 0.0)
# Its measures. The box is wider and higher than the cab, as the photo's is.
NOSE, HALF, CAB_HALF, BOX_END = 22.8, 10.8, 10.0, 11.0
SILL, DECK, HIGH, CAB_HIGH = car.SILL, 7.4, 24.0, 19.6
# The hood's edge and the foot and the top of the windshield: how far along, and how high.
LIP, FOOT, TOP = (22.0, 10.2), (18.2, 12.0), (14.2, 18.6)
WHEEL, AXLES = 4.6, (16.6, -4.6)
# The bay in the left side that the reel stands in, and the room behind the rear doors.
BAY, BAY_DEEP = ((0.9, 10.4), (6.0, 18.2)), 5.6
WALL, CEILING, BULKHEAD = 9.2, 21.4, 0.4
LEFT, RIGHT = 1.0, -1.0

# (canvas width, canvas height, empty rows under the drawing).
CANVASES = van.headings(side=(48, 50, 0), aslant=(62, 60, 0), end=(46, 47, 0))
# From the front the open door behind stands higher than anything does from the rear.
CANVASES["south"] = (-90.0, 46, 52, 0)


class Van(site.Place):
    """The van in the making. Its left is at +y, `out` is counted from its middle line."""

    def plate(self, name, side, along, up, stuff, proud=0.14, deep=0.4, half=HALF, lined=False):
        """A flat thing on one side."""
        near, far = sorted((side * (half - deep), side * (half + proud)))
        return self.box(name, (along[0], near, up[0]), (along[1], far, up[1]), stuff, lined)

    def seam(self, side, along, up, wide=0.55, half=HALF):
        (x0, x1), (z0, z1) = along, up
        line = flat(car.LINE_INSIDE)
        for spot in (((x0, x0 + wide), up), ((x1 - wide, x1), up), (along, (z0, z0 + wide)), (along, (z1 - wide, z1))):
            self.plate("seam", side, *spot, line, proud=0.08, half=half)

    def loft(self, name, rings, stuff, lined=True):
        made = car.loft(name, [[self.to @ p for p in ring] for ring in rings], stuff, self.root)
        return made if lined else van.unlined(made)


def bodies(made):
    """The box and the cab, each one skin, and what is cut into them: the room, the bay and the arches."""
    paint, roof = car.material("paint", PAINT), car.material("roof", ROOF)

    def ring(front, rear, half, height, corner=0.8):
        return car.plan(front, rear, half, corner, height)

    box = made.loft(
        "body",
        [
            ring(BOX_END, REAR, HALF, SILL),
            ring(BOX_END, REAR, HALF, HIGH - 0.7),
            ring(BOX_END - 0.5, REAR + 0.5, HALF - 0.5, HIGH),
        ],
        paint,
        lined=False,
    )  # fmt: skip
    cab = made.loft(
        "cabin",
        [
            ring(NOSE - 0.5, 6.0, CAB_HALF - 0.4, SILL, 1.5),
            ring(NOSE, 6.0, CAB_HALF, SILL + 1.4, 1.5),
            ring(NOSE - 0.3, 6.0, CAB_HALF, LIP[1] - 1.2, 1.5),
            ring(LIP[0], 6.0, CAB_HALF - 0.2, LIP[1], 1.5),
            ring(FOOT[0], 6.0, CAB_HALF - 0.2, FOOT[1], 1.5),
            ring(TOP[0], 6.0, CAB_HALF - 0.9, TOP[1], 1.5),
        ],
        paint,
        lined=False,
    )
    folds(made)
    made.loft(
        "cab_roof",
        [ring(TOP[0], 6.0, CAB_HALF - 0.9, TOP[1] - 0.1, 1.5), ring(TOP[0] - 1.2, 6.0, CAB_HALF - 1.8, CAB_HIGH, 1.5)],
        roof,
        lined=False,
    )
    made.cut(box, made.box("room", (REAR - 2.0, -WALL, DECK), (BULKHEAD, WALL, CEILING), flat(HOLLOW_FAR)))
    (x0, x1), (z0, z1) = BAY
    made.cut(box, made.box("bay", (x0, HALF - BAY_DEEP, z0), (x1, HALF + 2.0, z1), flat("4f5445")))
    tire = flat(car.TYRE)
    for x in AXLES:
        for side in (LEFT, RIGHT):
            well = made.on_axle(
                "well", (x, side * (HALF - 4.0), WHEEL), (0, side, 0), [(WHEEL + 0.5, 0.0), (WHEEL + 0.5, 7.0)], tire
            )
            made.cut(box, well)
            made.cut(cab, well)
            wheel(made, x, side)
    made.box("underbody", (REAR + 1.6, -8.0, 1.9), (NOSE - 2.0, 8.0, SILL + 0.2), flat(site.HOLLOW))


def folds(made):
    """The line where one face of the van meets the next, as thin bars: the line tool draws every edge of what is cut
    into the sheet, and at the game's size that leaves no paint to see."""
    line = flat(car.LINE_INSIDE)
    for side in (LEFT, RIGHT):
        y = side * (HALF - 0.15)
        for x in (REAR + 0.15, BOX_END - 0.15):
            made.pipe("fold", [(x, y, SILL + 0.6), (x, y, HIGH - 0.6)], 0.28, line, sides=8)
        made.pipe(
            "fold",
            [(REAR, side * (HALF - 0.05), HIGH - 0.6), (BOX_END, side * (HALF - 0.05), HIGH - 0.6)],
            0.22,
            line,
            sides=8,
        )
        spots = (
            (NOSE - 0.8, CAB_HALF - 0.3, LIP[1] - 1.0),
            (FOOT[0], CAB_HALF - 0.45, FOOT[1]),
            (TOP[0], CAB_HALF - 1.1, TOP[1]),
            (BOX_END, CAB_HALF - 1.0, TOP[1]),
        )
        made.pipe("fold", [(x, side * y, z) for x, y, z in spots], 0.28, line, sides=8)
    for x, z, wide in (
        (LIP[0] + 0.1, LIP[1], CAB_HALF - 2.0),
        (FOOT[0], FOOT[1], CAB_HALF - 1.6),
        (TOP[0], TOP[1], CAB_HALF - 2.2),
    ):
        made.pipe("fold", [(x, -wide, z), (x, wide, z)], 0.22, line, sides=8)


def wheel(made, x, side):
    """A tire, and in it a dished steel wheel with holes round it and its hub."""
    half = (CAB_HALF if x > 6.0 else HALF) + 0.25
    at, out = (x, side * half, WHEEL), (0.0, side, 0.0)
    rubber = [(0.0, -3.2), (WHEEL, -3.2), (WHEEL, -0.4), (WHEEL - 0.4, 0.0), (3.1, 0.0), (2.9, -0.7)]
    made.on_axle("wheel", at, out, rubber, flat(car.TYRE))
    dish = [(2.95, 0.0), (2.7, -0.45), (2.0, -0.55), (1.3, -0.1), (1.1, 0.05), (0.0, 0.05)]
    made.on_axle("hub.dish", at, out, dish, car.material("steel", STEEL), closed=False)
    for n in range(5):
        turn = math.radians(90.0) + math.tau * n / 5
        middle = (x + 2.25 * math.cos(turn), side * (half - 0.42), WHEEL + 2.25 * math.sin(turn))
        made.on_axle("hub.hole", middle, out, [(0.5, 0.0), (0.5, 0.08)], flat(site.HOLLOW), sides=10)


def roof(made):
    """The roof of the box: a raised edge, ribs, the vent of the photo's van, a beacon, and two sewer pipes."""
    top, edge, rib = car.material("top", ROOF), flat("aab09a"), flat("868c76")
    rear, front, half = REAR + 0.5, BOX_END - 0.5, HALF - 0.5
    made.box("deck", (rear, -half, HIGH - 0.1), (front, half, HIGH + 0.05), top)
    for low, far in (
        ((rear, -half), (front, 1.0 - half)),
        ((rear, half - 1.0), (front, half)),
        ((rear, -half), (rear + 1.0, half)),
        ((front - 1.0, -half), (front, half)),
    ):
        made.box("rim", (*low, HIGH), (*far, HIGH + 0.5), edge)
    for x in (-7.0, -0.8, 5.4):
        made.box("rib", (x - 0.4, 1.0 - half, HIGH), (x + 0.4, half - 1.0, HIGH + 0.15), rib)
    # The vent: a low hood with its slots to the rear.
    vent = car.material("vent", "b7baa6")
    hood = [car.plan(-1.8, -8.6, 8.0, 1.2, HIGH + up) for up in (0.0, 1.0)]
    made.loft("vent", [*hood, car.plan(-3.0, -7.0, 6.8, 1.2, HIGH + 2.4)], vent, lined=False)
    # Two lengths of sewer pipe on two bearers, their wider ends to the rear, where one looks into them.
    bearer, clay = flat(TRIM), car.material("clay", "8c7263")
    for x in (REAR + 5.0, BOX_END - 3.5):
        made.box("bearer", (x - 0.5, -9.8, HIGH), (x + 0.5, -2.8, HIGH + 1.0), bearer)
    for y in (-8.1, -3.9):
        tail, head, z = REAR + 0.4, BOX_END + 0.8, HIGH + 2.4
        bore = [(1.75, 0.0), (1.75, 2.2), (1.35, 2.8), (1.35, head - tail), (0.9, head - tail)]
        made.on_axle("sewer_pipe", (tail, y, z), (1, 0, 0), bore, clay, closed=False, sides=28)
        made.on_axle(
            "sewer_bore",
            (tail, y, z),
            (1, 0, 0),
            [(1.75, 0.0), (1.2, 0.0), (1.0, 3.0), (0.0, 3.0)],
            flat(site.HOLLOW),
            closed=False,
            sides=28,
        )
    made.turned_up("beacon_foot", (BOX_END - 2.6, 5.0), [(1.7, HIGH), (1.7, HIGH + 0.7)], bearer, sides=20)
    made.turned_up(
        "beacon",
        (BOX_END - 2.6, 5.0),
        [(1.4, HIGH + 0.7), (1.4, HIGH + 2.3), (0.7, HIGH + 2.9)],
        flat("c98a3c"),
        sides=20,
    )


def cab(made):
    """The cab: its windshield with a streak of light, the doors with their windows, the mirrors, the lamps."""
    glass, glint, dark, trim = flat(GLASS), flat(GLINT), flat(SKIRT), flat(TRIM)

    def shield(across, up, lift=0.0):
        """A point on the windshield: -1 to 1 across it, 0 to 1 up it."""
        x, z = (a + (b - a) * up for a, b in zip(FOOT, TOP, strict=True))
        return x + 0.88 * lift, across * (CAB_HALF - 2.0), z + 0.47 * lift

    def pane(name, corners, stuff):
        made.solid(name, corners, [tuple(range(len(corners)))], stuff)

    pane("windshield", [shield(*at, 0.12) for at in ((-1, 0.06), (1, 0.06), (1, 0.95), (-1, 0.95))], glass)
    pane("glint", [shield(*at, 0.18) for at in ((-0.7, 0.06), (-0.35, 0.06), (0.1, 0.95), (-0.25, 0.95))], glint)
    for side in (LEFT, RIGHT):
        y = side * (CAB_HALF - 0.05)
        top = side * (CAB_HALF - 0.75)
        pane("door_window", [(11.9, y, 12.6), (16.9, y, 12.6), (14.4, top, 17.8), (11.9, top, 17.8)], glass)
        streak = [(12.6, y, 12.9), (13.6, y, 12.9), (13.9, top, 16.8), (12.9, top, 16.8)]
        pane("door_glint", [(a, b + side * 0.06, c) for a, b, c in streak], glint)
        made.plate("cab_stripe", side, (BOX_END, NOSE - 1.6), (9.6, 10.8), flat(CREAM), half=CAB_HALF, proud=0.1)
        made.plate("cab_handle", side, (12.0, 13.6), (11.2, 11.9), dark, half=CAB_HALF, proud=0.35)
        near, far = sorted((side * CAB_HALF, side * (CAB_HALF + 1.6)))
        made.box("mirror", (16.6, near, 12.4), (17.6, far, 15.6), flat(car.TYRE))
        for low, high, stuff, deep in ((6.0, 8.2, CREAM, 1.2), (8.2, 9.4, BLINKER, 1.8)):
            y0, y1 = sorted((side * (CAB_HALF - 3.4), side * (CAB_HALF + 0.12)))
            made.box("lamp", (NOSE - deep, y0, low), (NOSE + 0.1, y1, high), flat(stuff))
    made.box("grille", (NOSE - 1.0, -5.6, 6.0), (NOSE + 0.08, 5.6, 8.8), dark)
    for low in (6.7, 7.8):
        made.box("grille_bar", (NOSE - 0.9, -5.6, low), (NOSE + 0.2, 5.6, low + 0.4), trim)
    made.box("bumper", (NOSE - 1.6, -CAB_HALF, SILL), (NOSE + 0.5, CAB_HALF, SILL + 2.3), dark)
    ridge = [(LIP[0] - 0.2, 0.0, LIP[1] + 0.3), (FOOT[0] + 0.3, 0.0, FOOT[1] + 0.3)]
    made.pipe("hood_line", ridge, 0.25, trim)


def flanks(made):
    """The two sides of the box: the cream stripe, the skirt, and the lockers with their louvers."""
    dark, cream, trim = flat(SKIRT), flat(CREAM), flat(TRIM)
    (x0, x1), (z0, z1) = BAY
    for side in (LEFT, RIGHT):
        made.plate("skirt", side, (AXLES[1] + 5.2, BOX_END), (SILL, 5.2), dark)
        made.plate("skirt", side, (REAR, AXLES[1] - 5.2), (SILL, 5.2), dark)
        made.plate("top_edge", side, (REAR + 0.5, BOX_END - 0.5), (HIGH - 2.2, HIGH - 1.3), flat(ROOF))
        # The stripe stops at the bay.
        for along in ((REAR + 0.4, x0 - 0.6), (x1 + 0.2, BOX_END)) if side == LEFT else ((REAR + 0.4, BOX_END),):
            made.plate("stripe", side, along, (12.0, 13.4), cream, proud=0.2)
        # A locker over the rear wheel, its door with louvers and a handle.
        locker = (-10.8, -0.8) if side == LEFT else (-10.8, 9.0)
        made.seam(side, locker, (14.4, 20.8))
        for z in (17.4, 18.9):
            made.plate("louver", side, (locker[0] + 1.6, locker[1] - 1.6), (z, z + 0.6), trim, proud=0.3)
        made.plate("locker_handle", side, (locker[1] - 3.2, locker[1] - 1.6), (15.6, 16.6), dark, proud=0.4)
    # The frame round the bay, and the sill the hose runs out over.
    light = flat(ROOF)
    for along, up in (
        ((x0 - 0.5, x0 + 0.3), (z0 - 0.5, z1 + 0.5)),
        ((x1 - 0.3, x1 + 0.4), (z0 - 0.5, z1 + 0.5)),
        ((x0, x1), (z1 - 0.2, z1 + 0.5)),
        ((x0, x1), (z0 - 0.5, z0 + 0.3)),
    ):
        made.plate("bay_frame", LEFT, along, up, light, proud=0.25)


def reel(made, middle, out, radius, wide, hose, rim):
    """A reel: an axle, two spoked plates with a rim of the color `rim`, and the hose wound between them in rounds."""
    plate, spoke, wound, axle = (
        car.material("rim", rim),
        car.material("plate", PLATE),
        car.material("wound", hose),
        flat(AXLE),
    )
    made.on_axle("reel_hub", middle, out, [(1.5, -wide), (1.5, wide + 0.5), (0.9, wide + 0.9)], axle, sides=24)
    profile = []
    for layer in range(3):
        step = 2.0 * (wide - 0.4) / 3.0
        start = 0.4 - wide + step * layer
        profile += [(radius - 1.3, start), (radius - 0.7, start + step * 0.5)]
    made.on_axle("reel_hose", middle, out, [*profile, (radius - 1.3, wide - 0.4)], wound, sides=36)
    for far in (-wide, wide):
        ring = [
            (radius, far - 0.3),
            (radius, far + 0.3),
            (radius - 1.2, far + 0.3),
            (radius - 1.2, far - 0.3),
            (radius, far - 0.3),
        ]
        made.on_axle("reel_plate", middle, out, ring, plate, closed=False, sides=40)
    # The face: the hose shows behind the spokes that carry the outer ring.
    made.on_axle("reel_face", middle, out, [(radius - 1.0, wide - 0.5), (radius - 1.0, wide - 0.3)], wound, sides=36)
    way, at = Vector(out).normalized(), Vector(middle)
    side = way.cross(Vector((0, 0, 1)))
    for n in range(3):
        turn = math.pi * n / 3 + 0.3
        arm = (side * math.cos(turn) + Vector((0, 0, math.sin(turn)))) * (radius - 0.8)
        made.pipe("reel_spoke", [at + way * wide - arm, at + way * wide + arm], 0.4, spoke, sides=8)


def bay(made):
    """The big reel in its bay on the left side, on a stand, and the bay's lamp."""
    (x0, x1), (z0, z1) = BAY
    middle = ((x0 + x1) / 2.0, HALF - 2.4, (z0 + z1) / 2.0)
    reel(made, middle, (0, 1, 0), 5.2, 1.7, "6b645c", "2a2226")
    for x in (x0 + 1.2, x1 - 1.2):
        made.pipe("stand", [(x, HALF - 4.6, z0), (middle[0], HALF - 4.6, middle[2])], 0.5, flat(AXLE), sides=8)


# How much of its color a thing in the room keeps, by how far in from the rear it stands.
HOLLOW_FAR = "17161a"
BOARDS, LINING, SHELF, SHELF_EDGE = "8a8172", "6c715d", "5b5f50", "9aa08a"


def room(made):
    """The room behind the rear doors: a boarded floor, ribbed walls, shelves, and what the crew has in it."""
    deep = BULKHEAD - REAR

    def lit(code, far, high=0.0):
        """A color so far in and so high: the daylight lies on the floor by the sill and fades."""
        share = (0.20 + 0.66 * (1.0 - min(1.0, max(0.0, far / deep))) ** 1.7) * (1.0 - 0.4 * high / (CEILING - DECK))
        return car.material(code, shade(code, share))

    def block(name, far, across, up, long, code):
        """A box so far in, cut into short lengths, each darker than the one before."""
        count = max(1, round(long / 2.4))
        for n in range(count):
            start = REAR + far + long * n / count
            low, far_end = (start, across[0], DECK + up[0]), (start + long / count, across[1], DECK + up[1])
            made.box(name, low, far_end, lit(code, far + long * n / count, up[0]))

    for n in range(5):
        x0, x1 = REAR + deep * n / 5.0, REAR + deep * (n + 1) / 5.0
        far = deep * n / 5.0
        made.box("boards", (x0, -WALL, DECK - 0.2), (x1, WALL, DECK + 0.08), lit(BOARDS, far))
        for side in (LEFT, RIGHT):
            y0, y1 = sorted((side * (WALL - 0.12), side * (WALL + 0.1)))
            for band in range(3):
                low, high = (DECK + (CEILING - DECK) * (band + up) / 3.0 for up in (0, 1))
                made.box("lining", (x0, y0, low), (x1, y1, high), lit(LINING, far, low - DECK))
    for y in (-6.0, -3.0, 0.0, 3.0, 6.0):
        made.box("board_gap", (REAR, y - 0.15, DECK), (REAR + deep * 0.6, y + 0.15, DECK + 0.14), lit(BOARDS, 6.0))
    # The second reel, for the thin hose that washes, with its face to the rear.
    reel(made, (REAR + 3.4, 3.6, DECK + 5.2), (-1, 0, 0), 4.6, 1.5, "3c3f46", "6b645e")
    for side in (LEFT, RIGHT):
        block("reel_stand", 2.6, (3.6 + side * 2.6 - 0.5, 3.6 + side * 2.6 + 0.5), (0.0, 5.2), 1.0, AXLE)
    # On the right a shelf on posts, over a toolbox; on it a pump and a bucket.
    block("shelf", 0.8, (-WALL, -3.2), (7.2, 7.9), deep - 1.2, SHELF)
    block("shelf_edge", 0.5, (-WALL, -3.2), (7.1, 8.0), 0.4, SHELF_EDGE)
    for far in (0.6, deep - 1.0):
        block("shelf_post", far, (-3.6, -3.0), (0.0, 12.0), 0.6, SHELF_EDGE)
    block("toolbox", 1.4, (-8.6, -4.4), (0.0, 3.0), 5.0, "a1493a")
    block("toolbox_lid", 1.4, (-8.6, -4.4), (3.0, 3.7), 5.0, "7d3a30")
    block("toolbox_grip", 2.8, (-7.2, -5.8), (3.7, 4.5), 1.0, AXLE)
    block("pump", 1.6, (-8.4, -5.8), (7.9, 11.2), 3.6, "6f8086")
    made.turned_up(
        "bucket",
        (REAR + 3.0, -4.6),
        [(0.9, DECK + 7.9), (1.2, DECK + 10.6), (1.0, DECK + 10.4)],
        lit("b7ad97", 2.6, 8.0),
        sides=20,
    )
    # Pipes that stand in the far corner.
    for n, (y, high) in enumerate(((-1.6, 11.6), (-0.3, 12.8), (0.9, 10.8))):
        made.pipe(
            "stock",
            [(BULKHEAD - 1.2, y, DECK), (BULKHEAD - 0.8, y + 0.2, DECK + high)],
            0.55,
            lit("a59a82", 7.0 + n),
            sides=10,
        )


def ends(made):
    """The rear: the frame of the opening, the two doors standing open, the lamps, the step and the blank plate."""
    edge, dark, paint = flat(ROOF), flat(SKIRT), car.material("leaf", PAINT)
    for side in (LEFT, RIGHT):
        y0, y1 = sorted((side * WALL, side * HALF))
        for low, high, code in ((8.4, 11.4, TAIL_LAMP), (11.4, 13.4, BLINKER)):
            made.box("tail_lamp", (REAR - 0.2, y0 + 0.1, low), (REAR + 1.4, y1 + 0.1 * side, high), flat(code))
        y0, y1 = sorted((side * 5.4, side * 8.8))
        made.box("top_lamp", (REAR - 0.14, y0, 22.0), (REAR + 0.3, y1, 23.0), flat(TAIL_LAMP))
        door(made, side, edge, dark, paint)
    made.box("sill_plate", (REAR - 0.3, -WALL, DECK - 0.8), (REAR + 0.4, WALL, DECK + 0.1), flat("aab09a"))
    made.box("step", (REAR - 1.6, 0.4 - HALF, 3.6), (REAR + 0.4, HALF - 0.4, 5.2), dark)
    made.box("step_tread", (REAR - 1.5, 1.2 - HALF, 5.2), (REAR + 0.2, HALF - 1.2, 5.4), flat("4a464f"))
    made.box("number_plate", (REAR - 0.2, 4.4, 5.5), (REAR, 8.4, 6.5), flat("b7ad97"))


def door(made, side, edge, dark, paint):
    """One leaf of the rear doors, open past the square: its skin, its frame inside, and what hangs on it."""
    # The left one stands square to the van, the right one nearly back against the side.
    long, swung = 8.9, math.radians(0.0 if side == LEFT else 175.0)
    hinge, way = Vector((REAR, side * (HALF - 0.6), 0.0)), Vector((-math.cos(swung), side * math.sin(swung), 0.0))
    out = Vector((way.y, -way.x, 0.0)) * side * -1.0  # toward the outside of the shut door
    out = out if out.y * side > 0 else -out

    def leaf(name, along, up, thick, stuff, lined=False):
        corners = [
            hinge + way * a + out * t
            for a, t in ((along[0], thick[0]), (along[1], thick[0]), (along[1], thick[1]), (along[0], thick[1]))
        ]
        points = [(p.x, p.y, z) for z in up for p in corners]
        return made.solid(
            name,
            points,
            [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)],
            stuff,
            lined,
        )

    leaf("leaf", (0.3, long), (DECK - 0.2, CEILING + 0.4), (0.0, 0.9), paint)
    leaf("leaf_edge", (long - 0.1, long + 0.15), (DECK - 0.2, CEILING + 0.4), (0.0, 0.9), edge)
    leaf("leaf_stripe", (0.3, long), (12.0, 13.4), (0.8, 1.1), flat(CREAM))
    leaf("leaf_pane", (2.0, long - 1.6), (15.2, 19.8), (-0.15, 1.05), flat(GLASS))
    leaf("leaf_tray", (1.4, long - 1.2), (9.2, 11.4), (-1.3, 0.0), flat(TRIM))
    leaf("leaf_grip", (long - 2.2, long - 1.2), (13.8, 15.4), (0.8, 1.4), dark)


def hoses(made, root):
    """The fat suction hose, off the reel in its bay, over the ground and down into the hole."""
    here, hole = site.Place(root), Vector(SITE)
    flank = MIDDLE + HALF
    path = [
        (4.2, flank - 1.4, 8.6),
        (2.6, flank + 0.9, 7.6),
        (0.6, flank + 2.4, 3.6),
        (-1.8, flank + 2.8, 1.6),
        (hole.x + 7.0, hole.y - 4.4, 1.6),
        (hole.x + 5.0, hole.y - 2.6, 1.0),
        (hole.x + 4.2, hole.y - 1.9, -3.0),
        (hole.x + 4.0, hole.y - 1.8, -9.0),
    ]
    here.pipe("suction_hose", site.smooth(path, 9), 1.45, car.material("suction", HOSE), ridge=0.3)
    # And the thin one, off the reel behind, over the sill.
    path = [
        (REAR + 3.2, MIDDLE + 7.6, DECK + 4.0),
        (REAR + 1.0, MIDDLE + 7.4, DECK + 1.6),
        (REAR - 1.4, MIDDLE + 7.8, DECK - 0.4),
        (REAR - 3.4, flank - 1.6, 2.4),
        (REAR - 3.8, flank + 0.6, 1.0),
        (hole.x - 2.4, hole.y - 6.4, 1.0),
        (hole.x - 1.8, hole.y - 5.2, -3.0),
        (hole.x - 1.7, hole.y - 5.0, -9.0),
    ]
    here.pipe("wash_hose", site.smooth(path, 9), 0.85, car.material("wash", "3c3f46"))


def build():
    bpy.data.collections.new(car.UNLINED)
    root = bpy.data.objects.new("repair van", None)
    bpy.context.collection.objects.link(root)
    made = Van(root, (0.0, MIDDLE, 0.0))
    for part in (bodies, roof, cab, flanks, bay, room, ends):
        part(made)
    site.build(root, SITE)
    hoses(made, root)
    site.cone(site.Place(root), (-17.0, -12.2))
    site.rimmed(root, site.STANDING | {"leaf", "sewer_pipe", "vent", "beacon", "suction_hose", "wash_hose", "mirror"})
    return root


def build_site():
    """The site with no van, for the crews that have none of their own yet."""
    bpy.data.collections.new(car.UNLINED)
    root = bpy.data.objects.new("site", None)
    bpy.context.collection.objects.link(root)
    site.build(root, (SITE[0], 0.0, 0.0))
    site.rimmed(root, site.STANDING)
    return root


def ground(root):
    """Where the model stands on the ground in each direction: how far it reaches to the left, to the right and up the
    picture from its spot, in the game's pixels, taken from everything under half a pixel of height; and how far the
    furthest point of its outline, seen from straight above, is from that spot."""
    reach = {}
    for name, view in car.VIEWS.items():
        root.rotation_euler = Euler((0.0, 0.0, math.radians(view[0])))
        low = site.lowest_row(root, math.radians(car.PITCH))
        bpy.context.view_layer.update()
        graph = bpy.context.evaluated_depsgraph_get()
        spots, outline = [], []
        for part in root.children:
            if not part.name.startswith((*site.BELOW, "arch")):
                shape = part.evaluated_get(graph)
                points = [at for at in (shape.matrix_world @ v.co for v in shape.data.vertices) if at.z >= -0.01]
                outline += points
                spots += [at for at in points if at.z < 0.5]

        steep = math.sin(math.radians(car.PITCH))
        up = max(at.y for at in spots) * steep - low
        furthest = max(math.hypot(at.x, at.y * steep - low) for at in outline)
        sides = (-min(at.x for at in spots), max(at.x for at in spots), up, furthest)
        reach[name] = dict(zip(("left", "right", "up", "furthest"), (round(v, 1) for v in sides), strict=True))
    return reach


def long_shadows(made, out):
    """The long shadow in every direction, as the police car's script presses one, but each from the model turned that
    way: that script takes a western one from the eastern one mirrored, and the site stands on one side only."""
    police = van.police
    long = police.script(police.SHADOWS, "shadows")
    press = long.without_its_last_line(long.WALKER / "shadow.py", "shadow")
    press.DIRECTIONS = {name: (name, False) for name in car.VIEWS}
    model = types.SimpleNamespace(build=made, VIEWS=car.VIEWS, PITCH=car.PITCH, lowest_row=car.lowest_row)
    shapes = {f"police_{name}": shape for name, shape in long.car_shadows(press, model, long.LENGTH).items()}
    return long.render_all(press, shapes, out)


def written(name, made, canvases, options):
    """Writes the pictures of one model with its shadows, and where it meets the ground into its report."""
    van.police.long_shadows = functools.partial(long_shadows, made)
    van.render(name, made, canvases, options)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    path = options.out / "report.json"
    report = json.loads(path.read_text()) | {"ground": ground(made())}
    path.write_text(json.dumps(report, indent=1) + "\n", encoding="utf-8")


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="sewer_van.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size (16)")
    parser.add_argument("--blend", type=Path, help="also save the scene as this .blend file")
    parser.add_argument("--view", action="append", choices=list(CANVASES), help="one direction (repeatable; all)")
    options = parser.parse_args(given)
    car.lowest_row = site.lowest_row
    for name, folder, made, canvases in (
        ("sewer_van", "van", build, CANVASES),
        ("work_site", "site", build_site, {way: CANVASES[way] for way in ("west", "north")}),
    ):
        wanted = {way: canvas for way, canvas in canvases.items() if way in (options.view or canvases)}
        blend = options.blend if made == build else None
        if wanted:
            written(
                name, made, wanted, types.SimpleNamespace(out=options.out / folder, scale=options.scale, blend=blend)
            )


main()
