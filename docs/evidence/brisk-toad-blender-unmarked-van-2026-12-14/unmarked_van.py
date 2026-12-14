"""Models the unmarked van, an old cargo van with a long hood, and renders it in the game's eight directions.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python unmarked_van.py -- --out DIR

Its body is its own and not the delivery van's. The camera, the light, the steps of color, the lines, the cut into body
and wheels and the long shadow are those of the delivery van and the police car (`van.py`, brisk-toad), run from their
own folders; nothing of them is copied.

A door slides on either side, since the game lets the man out on her side, whichever that is. Under DIR there are:

- `shut/`: the van with both doors shut, and its shadow;
- `wheel_1/` and `wheel_2/`: the same with its wheels rolled on by a third and by two thirds of the way from one hole in
  the steel to the next;
- `right/` and `left/`: that side's door open, in the directions that show that side, and from the front and behind;
- `slide_1/` to `slide_4/`: the right door on its way, heading east, for the clip.

In each, `unmarked_van_<direction>_body.png`, `_wheels.png` and the two put together, and the same finer in `large/`.
"""

import argparse
import functools
import itertools
import math
import sys
import types
from pathlib import Path

import bmesh
import bpy

sys.dont_write_bytecode = True
DELIVERY = Path(__file__).resolve().parent.parent / "brisk-toad-blender-delivery-van-2026-12-14"
sys.path.insert(0, str(DELIVERY))

import van  # noqa: E402

car = van.car

# The van's measures in the game's pixels, the nose toward +x and its right side at negative y. With its bumpers and the
# line round it it is 46 long, and 26 wide from flank to flank, as today's is (`unmarked_van.svg` and
# `unmarked_van_front.svg`).
NOSE, HALF, BUMPER = 21.8, 12.6, 0.8
SILL, EAVES, ROOF = car.SILL, 18.5, 20.1
LEAN = 0.06  # how much narrower the sides get with each pixel of height
# The hood's front edge and the foot and the top of the windshield: how far along, and how high.
LIP, FOOT, TOP = (NOSE - 1.1, 10.3), (NOSE - 9.4, 11.7), (NOSE - 14.6, EAVES)
WHEEL, AXLES = 4.7, (13.9, -13.6)
PROUD, CLEAR = 0.15, 0.1  # how far a tire stands out of the side, and the arch's air over it (busy-koala's closed arch)
# The sliding door, along and up, its air all round, and how far it goes out and then back.
DOOR, AIR, OUT, BACK = ((-8.3, 1.8), (6.6, 17.5)), 0.4, 1.7, 10.8
CAB_DOOR = (2.8, 10.0)
# The room: from the rear doors to the bulkhead behind the seats, the walls from the middle, the floor and the ceiling.
REAR_END, BULKHEAD, WALL, FLOOR, CEILING = 1.2 - NOSE, 2.4, 10.7, 6.5, 17.8

# From `art/events/unmarked_van*.svg`: the paint, the roof, the glass, the dark sill, the lamps.
PAINT, TOPSIDE, GLASS, SIDE_GLASS, BLACK = "4d525a", "5a5f68", "2f3742", "191b21", "221f28"
HEADLAMP, TAIL_LAMP, HOLLOW = "c9c0ab", "84403a", "17151a"
# Its age: rust, a flap from another van, steel gone dull.
RUST, OTHER_PAINT, MARKER = "5f463b", "5a5d60", "8f7440"
RIBBED, RIDGE, LINING, VINYL, SILL_PLATE = "77726c", "8a857e", "5c6068", "6e5646", "83868d"
# How much of its color a thing in the room keeps, by how far in from the open door it is.
DAYLIGHT = ((0.0, 0.50), (3.2, 0.41), (7.0, 0.33), (11.5, 0.27), (17.0, 0.22))

RIGHT, LEFT = -1.0, 1.0
STONE = (1.9, 1.5, 1.0)  # how much longer a dent is along the van, and across it, than it is high
FOLD = 0.5  # how broad the line of a fold is
HOLES, STEPS = 5, 3
SLIDES = (0.1, 0.35, 0.6, 0.85)

# (canvas width, canvas height, empty rows under the drawing).
CANVASES = van.headings(side=(50, 34, 0), aslant=(56, 50, 1), end=(34, 50, 2))
SHOWS = {
    "right": ("east", "south-east", "north-east", "south", "north"),
    "left": ("west", "south-west", "north-west", "south", "north"),
}
# The faces of anything with a bottom of four corners and a top of four.
BLOCK = [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]


def half_at(up):
    """Half the van's width at a height: upright below, and from there on narrower."""
    return HALF - LEAN * max(0.0, up - 4.2)


def flat(code):
    return car.material(code, code, flat=True)


def rectangle(along, up, inset=0.0):
    (x0, x1), (z0, z1) = along, up
    return [(x0 + inset, z0 + inset), (x1 - inset, z0 + inset), (x1 - inset, z1 - inset), (x0 + inset, z1 - inset)]


def turned(middle, place, profile, sides):
    """The points and faces of a skin turned round an axle: `profile` gives radius and distance out along the axle, and
    `place` makes a point of the van from that distance and where it is round `middle`."""
    points, faces = [], []
    for radius, out in profile:
        for n in range(sides):
            turn = math.tau * n / sides
            points.append(place(out, middle[0] + radius * math.cos(turn), middle[1] + radius * math.sin(turn)))
    for ring in range(len(profile) - 1):
        a, b = ring * sides, (ring + 1) * sides
        faces += [(a + n, a + (n + 1) % sides, b + (n + 1) % sides, b + n) for n in range(sides)]
    return points, faces


class Build:
    """The van in the making: its root, its paint, and the pieces that know how its side leans."""

    def __init__(self, opened, slid, rolled):
        """`opened` is the side whose door is open or none, `slid` how much of its way it has gone, `rolled` the wheels'
        turn in radians."""
        bpy.data.collections.new(car.UNLINED)
        self.root = bpy.data.objects.new("van", None)
        bpy.context.collection.objects.link(self.root)
        self.opened, self.slid, self.rolled = opened, slid, rolled
        self.paint, self.line = car.material("paint", PAINT), flat(car.LINE_INSIDE)

    def box(self, name, low, high, stuff, lined=False):
        return car.box(name, low, high, stuff, self.root, lined)

    def solid(self, name, points, faces, stuff, lined=False):
        return car.add(name, points, faces, stuff, self.root, lined)

    def slab(self, name, side, corners, stuff, proud, deep=0.4, lined=False, shift=(0.0, 0.0)):
        """A plate with these corners (along, up) in the plane of one side, from `deep` under it to `proud` over it."""
        count = len(corners)
        points = [
            (x + shift[0], side * (half_at(z) + shift[1] + lift), z) for lift in (-deep, proud) for x, z in corners
        ]
        faces = [tuple(range(count)), tuple(range(count, 2 * count))]
        faces += [(n, (n + 1) % count, count + (n + 1) % count, count + n) for n in range(count)]
        return self.solid(name, points, faces, stuff, lined)

    def plate(self, name, side, along, up, stuff, proud, deep=0.4, **more):
        return self.slab(name, side, rectangle(along, up), stuff, proud, deep, **more)

    def across(self, name, side, low, far, stuff):
        """A box between two distances from the middle on one side: `low` and `far` are (along, out, up)."""
        near, wide = sorted((side * low[1], side * far[1]))
        return self.box(name, (low[0], near, low[2]), (far[0], wide, far[2]), stuff)

    def cut(self, target, cutter):
        """Takes a piece out of another, which wears the piece's color where it was cut. Pieces that only cut are called
        an arch: the scripts this one runs show every other."""
        cutter.name = f"arch_{cutter.name}"
        cutter.hide_render = True
        taken = target.modifiers.new(cutter.name, "BOOLEAN")
        taken.operation, taken.solver, taken.object = "DIFFERENCE", "EXACT", cutter
        taken.material_mode = "TRANSFER"

    def gap(self, target, side, along, up, wide=0.55, deep=0.5):
        """The gap round a door that is shut: a groove."""
        (x0, x1), (z0, z1) = along, up
        for spot in (((x0, x0 + wide), up), ((x1 - wide, x1), up), (along, (z0, z0 + wide)), (along, (z1 - wide, z1))):
            self.cut(target, self.plate("gap", side, *spot, self.line, 1.0, deep))

    def pressed(self, target, side, along, up, deep=0.45, shift=(0.0, 0.0)):
        """A panel pressed into the sheet, with its slanting edge: steel where another van has a window."""
        points = [
            (x + shift[0], side * (half_at(z) + shift[1] + lift), z)
            for lift, inset in ((0.8, -0.6), (-deep, 0.75))
            for x, z in rectangle(along, up, inset)
        ]
        self.cut(target, self.solid("pressing", points, BLOCK, self.paint))

    def dent(self, target, at, out, broad, deep):
        """A dent: what a smooth stone, twice as long as it is high, takes out of the sheet. `at` is on the sheet and
        `out` the way out of it. Without its smooth shade the stone's small faces show as a jagged figure."""
        radius = (broad**2 + deep**2) / (2.0 * deep)
        work, mesh = bmesh.new(), bpy.data.meshes.new("dent")
        bmesh.ops.create_icosphere(work, subdivisions=5, radius=radius)
        bmesh.ops.scale(
            work, verts=work.verts, vec=[1.0 if abs(o) > 0.5 else w for o, w in zip(out, STONE, strict=True)]
        )
        for side in work.faces:
            side.smooth = True
        bmesh.ops.translate(work, verts=work.verts, vec=[a + o * (radius - deep) for a, o in zip(at, out, strict=True)])
        work.to_mesh(mesh)
        work.free()
        mesh.materials.append(self.paint)
        ball = bpy.data.objects.new("dent", mesh)
        ball.parent = self.root
        bpy.context.collection.objects.link(ball)
        self.cut(target, ball)

    def rod(self, name, start, end, thick, stuff):
        """A square bar between two points."""
        axis = [abs(b - a) for a, b in zip(start, end, strict=True)]
        one, two = (n for n in range(3) if n != axis.index(max(axis)))
        points = []
        for at in (start, end):
            for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                point = list(at)
                point[one] += a * thick / 2.0
                point[two] += b * thick / 2.0
                points.append(tuple(point))
        return self.solid(name, points, BLOCK, stuff)

    def on_axle(self, name, x, side, profile, stuff, sides=40):
        """A skin turned round an axle, its distances counted out of the van's side."""
        made = turned((x, WHEEL), lambda out, a, b: (a, side * (HALF + out), b), profile, sides)
        return self.solid(name, *made, stuff)


# ---------------------------------------------------------------- the outside ---


def shell(made):
    """One skin from the sill to the eaves: upright behind, and in front the nose, the long hood and the windshield."""

    def ring(front, up, inset=0.0):
        return car.plan(front, inset - NOSE, half_at(up) - inset, 1.1, up)

    rings = [ring(NOSE - 0.5, SILL, 0.4), ring(NOSE, 4.2), ring(NOSE - 0.2, 9.6), ring(*LIP), ring(*FOOT), ring(*TOP)]
    # Blender's line tool draws every edge of what is cut into the sheet, which at the game's size leaves no paint to
    # see. So the sheet has no lines of its own, and the folds that matter are drawn as thin bars.
    body = van.unlined(car.loft("body", rings, made.paint, made.root))
    for side in (RIGHT, LEFT):
        corners = [(x, side * (half_at(z) - 0.1), z) for x, z in ((NOSE - 0.8, LIP[1]), (FOOT[0], FOOT[1]), TOP)]
        for start, end in itertools.pairwise(corners):
            made.rod("fold", start, end, FOLD, made.line)
        for x, high in ((NOSE - 0.4, LIP[1] - 0.4), (0.4 - NOSE, EAVES)):
            made.rod("fold", (x, side * (HALF - 0.5), 4.4), (x, side * (half_at(high) - 0.5), high), FOLD, made.line)
    made.rod("fold", (LIP[0] + 0.1, 1.6 - HALF, LIP[1]), (LIP[0] + 0.1, HALF - 1.6, LIP[1]), FOLD, made.line)
    # The roof, crowned, with the beads that stiffen it and the gutter along either edge.
    edge = half_at(EAVES)
    crown = [
        car.plan(TOP[0] - back, inset - NOSE, edge - inset, 1.1, up)
        for back, inset, up in ((0.0, 0.0, EAVES - 0.1), (0.9, 0.9, EAVES + 1.0), (2.6, 3.0, ROOF))
    ]
    van.unlined(car.loft("roof", crown, car.material("roof", TOPSIDE), made.root))
    for y in (-6.4, -3.2, 0.0, 3.2, 6.4):
        made.box("bead", (4.2 - NOSE, y - 0.35, ROOF - 0.1), (TOP[0] - 3.6, y + 0.35, ROOF + 0.35), flat("50555e"))
    for side in (RIGHT, LEFT):
        low, far = (0.8 - NOSE, edge - 0.3, EAVES - 0.5), (TOP[0] - 0.2, edge + 0.4, EAVES + 0.1)
        made.across("gutter", side, low, far, made.line)
    return body


def arches_and_wheels(made, body):
    """The wheels: a tire, and in it a steel wheel with no cap, dished, with holes round it and its hub."""
    tire, steel, hole = flat(car.TYRE), car.material("steel", "484a51"), flat(HOLLOW)
    rubber = [(0.0, -3.4), (WHEEL, -3.4), (WHEEL, PROUD - 0.5), (WHEEL - 0.4, PROUD), (3.2, PROUD), (3.0, -0.7)]
    dish = [(3.05, PROUD + 0.03), (2.8, -0.45), (2.1, -0.55), (1.35, -0.1), (1.15, PROUD), (0.0, PROUD)]
    nut = [(0.55, PROUD + 0.02), (0.5, PROUD + 0.1), (0.0, PROUD + 0.1)]
    for x in AXLES:
        for side in (RIGHT, LEFT):
            out = side * (HALF + 2.0)
            made.cut(body, car.disc("well", x, side * 8.9, out, WHEEL, WHEEL + CLEAR, tire, made.root, lined=False))
            made.on_axle("wheel", x, side, rubber, tire)
            made.on_axle("hub.dish", x, side, dish, steel)
            for n in range(HOLES):
                # Seen with the nose to the right a wheel that rolls forward turns clockwise.
                turn = math.radians(90.0) + math.tau * n / HOLES - made.rolled
                points = []
                for radius, deep, off in ((2.75, 0.32, -0.3), (2.75, 0.32, 0.3), (1.75, 0.22, 0.3), (1.75, 0.22, -0.3)):
                    a = turn + off
                    points.append((x + radius * math.cos(a), side * (HALF - deep), WHEEL + radius * math.sin(a)))
                made.solid("hub.hole", points, [(0, 1, 2, 3)], hole)
            made.on_axle("hub.nut", x, side, nut, hole, 12)


def face(made, body):
    """The front: the hood's gaps, the windshield in its frame with the wipers, the grille, the round lamps."""
    steel, dark = car.material("trim", "6b6e75"), flat(BLACK)

    def hood(along, across, lift):
        """A point on the hood: 0 at the windshield and 1 at its front edge."""
        x, z = (a + (b - a) * along for a, b in zip(FOOT, LIP, strict=True))
        return x, across, z + lift

    def groove(name, spots):
        points = [hood(*spot, lift) for lift in (-0.5, 0.6) for spot in spots]
        made.cut(body, made.solid(name, points, BLOCK, made.line))

    for side in (RIGHT, LEFT):
        groove("hood_gap", [(0.1, side * 9.6), (0.97, side * 9.6), (0.97, side * 9.05), (0.1, side * 9.05)])
    # The slot the air goes in by, under the windshield, and a crease down the middle of the hood.
    groove("cowl", [(0.02, -8.6), (0.1, -8.6), (0.1, 8.6), (0.02, 8.6)])
    ridge = [hood(0.16, -0.9, 0.0), hood(0.16, 0.9, 0.0), hood(0.95, 0.7, 0.0), hood(0.95, -0.7, 0.0)]
    top = [hood(0.2, 0.0, 0.45), hood(0.93, 0.0, 0.4)]
    made.solid("ridge", [*ridge, *top], [(0, 1, 2, 3), (1, 2, 5, 4), (3, 0, 4, 5), (0, 1, 4), (2, 3, 5)], made.paint)

    def shield(across, up, lift=0.0):
        """A point on the windshield: -1 to 1 across it, 0 to 1 up it, `lift` out of it."""
        x, z = (a + (b - a) * up for a, b in zip(FOOT, TOP, strict=True))
        return x + 0.81 * lift, across * (half_at(z) - 1.9), z + 0.59 * lift

    corners = ((-1, 0.07), (1, 0.07), (1, 0.93), (-1, 0.93))
    pane = [shield(*at, lift) for lift in (-0.35, 0.8) for at in corners]
    made.cut(body, made.solid("windshield", pane, BLOCK, flat(GLASS)))
    for across in (-0.12, 0.62):
        arm = [shield(across, 0.06, 0.1), shield(across - 0.62, 0.3, 0.1)]
        arm += [(x - 0.2, y, z + 0.35) for x, y, z in reversed(arm)]
        made.solid("wiper", arm, [(0, 1, 2, 3)], dark)
    # The grille is a hole in the nose with two bars in it.
    made.cut(body, made.box("grille", (NOSE - 1.4, -6.6, 6.2), (NOSE + 1.0, 6.6, 9.2), flat(HOLLOW)))
    for low in (6.9, 8.05):
        made.box("bar", (NOSE - 0.7, -6.6, low), (NOSE - 0.2, 6.6, low + 0.55), steel)
    for side in (RIGHT, LEFT):
        for name, profile, stuff in (
            ("bezel", [(2.0, -0.5), (2.0, 0.2), (1.55, 0.1), (1.5, -0.2)], steel),
            ("lens", [(1.5, -0.1), (1.0, 0.15), (0.0, 0.25)], flat(HEADLAMP)),
        ):
            made.solid(name, *turned((side * 9.0, 7.6), lambda out, y, z: (NOSE + out, y, z), profile, 24), stuff)
        made.plate("marker", side, (NOSE - 2.6, NOSE - 0.9), (9.2, 10.0), flat(MARKER), 0.2)


def ends(made, body):
    """The bumpers, and the rear: two doors of plain steel with their hinges, the lamps, a blank plate, the exhaust."""
    steel, dark, rear = car.material("bumper", "4b4d54"), flat(BLACK), -NOSE
    for x, out in ((NOSE, 1.0), (rear, -1.0)):
        low, far = sorted((x - out * 1.6, x + out * BUMPER))
        made.box("bumper", (low, 0.3 - HALF, 3.5), (far, HALF - 0.3, 5.3), steel)
        for side in (RIGHT, LEFT):
            a, b = sorted((x - out * 3.2, x - out * 0.2))
            made.across("bumper_end", side, (a, HALF - 1.0, 3.6), (b, HALF + 0.1, 5.2), steel)

    def groove(name, across, up):
        y0, y1 = sorted(across)
        made.cut(body, made.box(name, (rear - 1.0, y0, up[0]), (rear + 0.5, y1, up[1]), made.line))

    groove("rear_gap", (-0.3, 0.3), (5.8, 17.8))
    groove("rear_gap", (-9.6, 9.6), (5.8, 6.35))
    groove("rear_gap", (-9.6, 9.6), (17.4, 17.9))
    for side in (RIGHT, LEFT):
        groove("rear_gap", (side * 9.1, side * 9.65), (5.8, 17.9))
        for up in ((12.8, 16.8), (7.4, 11.6)):
            # A pressed panel in each half of each door; the upper ones are where the windows would be.
            points = [
                (x, side * y, z)
                for x, inset in ((rear - 0.8, -0.6), (rear + 0.45, 0.75))
                for y, z in rectangle((1.5, 8.0), up, inset)
            ]
            made.cut(body, made.solid("rear_pressing", points, BLOCK, made.paint))
        for low in (8.2, 15.2):
            made.across("hinge", side, (rear - 0.45, 8.6, low), (rear + 0.2, 10.4, low + 1.0), dark)
        # A tall lamp in its housing, set in the corner.
        made.across("lamp_housing", side, (rear - 0.2, 10.0, 7.4), (rear + 1.6, HALF + 0.1, 12.0), dark)
        made.across("tail_lamp", side, (rear - 0.35, 10.3, 7.9), (rear + 1.3, HALF + 0.2, 11.5), flat(TAIL_LAMP))
    made.box("rear_handle", (rear - 0.5, 0.6, 11.5), (rear, 2.8, 12.3), dark)
    # The plate in its recess, under its own dirt: nothing on it.
    made.cut(body, made.box("plate_recess", (rear - 1.0, -7.0, 6.9), (rear + 0.5, -2.2, 9.1), dark))
    made.box("number_plate", (rear - 0.1, -6.7, 7.1), (rear + 0.4, -2.5, 8.9), flat("7d776b"))
    made.rod("exhaust", (rear + 5.0, 7.2, 2.9), (rear + 1.0, 7.2, 2.9), 1.1, flat("3a3236"))


def flanks(made, body):
    """What is on both sides: the cab's door with its blacked-out window, the sill, the mirror, the pressed panels, the
    rail the door slides on, the doorway, and the dents and the rust, which are not the same on both."""
    dark = flat(BLACK)
    (x0, x1), (z0, z1) = DOOR
    for side in (RIGHT, LEFT):
        for along in ((AXLES[1] + 5.0, AXLES[0] - 5.0), (0.9 - NOSE, AXLES[1] - 5.0)):
            made.plate("skirt", side, along, (SILL, 5.0), dark, 0.1, 0.6)
        made.gap(body, side, CAB_DOOR, (5.4, 17.9))
        window = [(CAB_DOOR[0] + 1.2, 12.4), (CAB_DOOR[1] + 0.2, 12.4), (7.2, 17.2), (CAB_DOOR[0] + 1.2, 17.2)]
        made.cut(body, made.slab("window", side, window, flat(SIDE_GLASS), 1.0, 0.4))
        made.plate("handle", side, (CAB_DOOR[0] + 0.9, CAB_DOOR[0] + 2.7), (11.2, 12.0), dark, 0.45)
        # The mirror on its two arms.
        stands = half_at(14.0)
        for up in (12.8, 15.6):
            made.rod("mirror_arm", (9.4, side * half_at(up), up), (10.6, side * (stands + 1.5), up), 0.4, dark)
        made.across("mirror", side, (10.2, stands + 0.9, 12.3), (11.0, stands + 2.5, 16.1), dark)
        # Plain steel where a window would be, and the rail under it.
        made.pressed(body, side, (1.2 - NOSE, x0 - 1.8), (12.6, 17.0), 0.3)
        made.cut(body, made.plate("rail", side, (1.0 - NOSE, x0 - 0.2), (11.4, 12.2), made.line, 1.0, 0.45))
        made.plate("crease", side, (1.0 - NOSE, x0 - 1.2), (10.4, 10.75), made.paint, 0.3)
        doorway = (x0 - AIR, x1 + AIR), (z0 - AIR, z1 + AIR)
        made.cut(body, made.plate("doorway", side, *doorway, flat("2a272e"), 1.0, 3.0))
    # Where it has been hit: the blank panel and the fender on the right; the cab's door, the tail and a rear door on
    # the left.
    made.dent(body, (-15.5, -half_at(14.8), 14.8), (0.0, -1.0, 0.0), 2.0, 0.7)
    made.dent(body, (19.4, -half_at(8.0), 8.0), (0.0, -1.0, 0.0), 1.5, 0.6)
    made.dent(body, (6.4, half_at(8.6), 8.6), (0.0, 1.0, 0.0), 1.9, 0.7)
    made.dent(body, (-19.6, half_at(8.4), 8.4), (0.0, 1.0, 0.0), 1.5, 0.6)
    made.dent(body, (-NOSE, 4.6, 9.2), (-1.0, 0.0, 0.0), 1.6, 0.6)
    # Rust along the arches and the foot of the doors.
    for side, corners in (
        (RIGHT, ((-9.4, 7.7), (-8.9, 6.1), (-8.1, 5.1), (-7.4, 5.1), (-8.2, 6.8))),
        (RIGHT, ((3.6, 5.1), (6.6, 5.1), (5.2, 5.9))),
        (LEFT, ((8.2, 5.1), (9.0, 5.1), (9.5, 7.2), (8.7, 6.4))),
        (LEFT, ((-20.6, 5.1), (-18.7, 5.1), (-19.0, 6.2), (-20.2, 5.8))),
    ):
        made.slab("rust", side, corners, flat(RUST), 0.12)
    made.plate("filler_flap", LEFT, (-11.6, -10.0), (8.9, 10.2), car.material("flap", OTHER_PAINT), 0.15)


def sliding_door(made, side):
    """The door of one side, in its opening or on its way back along the rail, with a pressed panel and its handle."""
    along, up = DOOR
    # It comes out of the opening on the first tenth of its way, and goes back along the side on the rest.
    gone = made.slid if made.opened == side else 0.0
    shift = (-BACK * max(0.0, gone - 0.1) / 0.9, OUT * min(1.0, gone / 0.1))
    door = made.plate("door", side, along, up, made.paint, 0.0, 1.1, shift=shift)
    if gone:
        edge = (along[0] - 0.4, along[1] + 0.4), (up[0] - 0.4, up[1] + 0.4)
        made.plate("door_seal", side, *edge, made.line, -0.5, 1.0, shift=shift)
    made.pressed(door, side, (along[0] + 1.0, along[1] - 1.0), (12.6, up[1] - 0.6), 0.3, shift=shift)
    if side == LEFT:
        at = (along[0] + 4.0 + shift[0], side * (half_at(9.0) + shift[1]), 9.0)
        made.dent(door, at, (0.0, side, 0.0), 1.3, 0.4)
    dark = flat(BLACK)
    made.plate("door_handle", side, (along[1] - 2.8, along[1] - 0.9), (11.2, 12.0), dark, 0.45, shift=shift)
    made.plate("door_crease", side, (along[0] + 0.5, along[1] - 0.5), (10.4, 10.75), made.paint, 0.3, shift=shift)
    if gone == 0.0:
        # What the groove round a shut door lets one see: its rubber, and not the room.
        made.plate("rubber", side, (along[0] - 1.0, along[1] + 0.5), (up[0] - 1.0, up[1] + 1.0), dark, -1.2, 1.5)
    else:
        # The arm that holds the open door to the sill.
        x, out = along[1] - 0.8 + shift[0], half_at(6.0)
        made.rod("door_arm", (x, side * out, 5.9), (x, side * (out + shift[1]), 5.9), 0.7, dark)


# ---------------------------------------------------------------- the room ---


def by_daylight(name, code, side):
    """A color that gets darker, in steps, the further a thing stands in from the door of that side."""
    made = car.material(name, code)
    nodes, links = made.node_tree.nodes, made.node_tree.links
    glow = next(node for node in nodes if node.type == "EMISSION")
    toned = glow.inputs["Color"].links[0].from_socket
    where, apart = nodes.new("ShaderNodeTexCoord"), nodes.new("ShaderNodeSeparateXYZ")
    links.new(where.outputs["Object"], apart.inputs[0])
    far = nodes.new("ShaderNodeMapRange")
    far.inputs["From Min"].default_value, far.inputs["From Max"].default_value = side * HALF, -side * HALF
    links.new(apart.outputs["Y"], far.inputs["Value"])
    ramp = nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.interpolation = "CONSTANT"
    while len(ramp.color_ramp.elements) < len(DAYLIGHT):
        ramp.color_ramp.elements.new(0.5)
    for element, (start, share) in zip(ramp.color_ramp.elements, DAYLIGHT, strict=True):
        element.position = start / (2.0 * HALF)
        element.color = car.linear(f"{round(255 * share):02x}" * 3)
    links.new(far.outputs["Result"], ramp.inputs["Fac"])
    both = nodes.new("ShaderNodeVectorMath")
    both.operation = "MULTIPLY"
    links.new(toned, both.inputs[0])
    links.new(ramp.outputs["Color"], both.inputs[1])
    links.new(both.outputs[0], glow.inputs["Color"])
    return made


def room(made, body):
    """The room behind the cab: a bare floor of pressed steel, the ribs of the walls and the roof, the boxes over the
    wheels, and a bench across it against the bulkhead. Nothing and nobody is in it."""
    side = made.opened or RIGHT
    lining, floor, ridge, vinyl, plate = (
        by_daylight(name, code, side)
        for name, code in (
            ("lining", LINING),
            ("floor", RIBBED),
            ("ridge", RIDGE),
            ("vinyl", VINYL),
            ("sill_plate", SILL_PLATE),
        )
    )
    (x0, x1), (z0, z1) = DOOR
    made.cut(body, made.box("room", (REAR_END, -WALL, FLOOR), (BULKHEAD, WALL, CEILING), lining))
    made.box("floor", (REAR_END, -WALL, FLOOR - 0.3), (BULKHEAD, WALL, FLOOR + 0.1), floor)
    for n in range(6):
        y = -8.5 + 3.4 * n
        made.box("floor_ridge", (REAR_END, y - 0.55, FLOOR), (BULKHEAD, y + 0.55, FLOOR + 0.5), ridge)
    for x in (-18.4, -14.4, -10.4, -6.4, -2.4, 1.2):
        made.box("roof_bow", (x - 0.45, -WALL, CEILING - 0.8), (x + 0.45, WALL, CEILING + 0.1), lining)
        if x < x0 - 0.8:
            for wall in (RIGHT, LEFT):
                made.across("rib", wall, (x - 0.45, WALL - 0.8, FLOOR), (x + 0.45, WALL + 0.1, CEILING), ridge)
    for wall in (RIGHT, LEFT):
        low, far = (AXLES[1] - 5.3, 7.9, FLOOR - 0.2), (AXLES[1] + 5.0, WALL + 0.1, 10.2)
        made.across("wheel_box", wall, low, far, floor)
        if made.opened != wall:
            # The inside of the shut door, with its frame.
            for low, far in (((x0, z0), (x0 + 0.9, z1)), ((x1 - 0.9, z0), (x1, z1)), ((x0, 11.5), (x1, 12.4))):
                ends_at = (low[0], WALL - 0.2, low[1]), (far[0], WALL + 0.4, far[1])
                made.across("door_frame", wall, *ends_at, ridge)
    # The bench: a seat and a back of worn vinyl on a steel frame.
    made.box("seat", (-2.0, -7.4, 10.2), (BULKHEAD, 7.4, 11.3), vinyl)
    made.box("seat_back", (BULKHEAD - 0.9, -7.4, 11.3), (BULKHEAD + 0.1, 7.4, 15.8), vinyl)
    for y in (-6.6, 0.0, 6.6):
        made.box("bench_leg", (-1.7, y - 0.35, FLOOR), (-1.0, y + 0.35, 10.2), ridge)
    if made.opened:
        # The step of the open door, worn bright.
        made.plate("step", side, (x0 - AIR, x1 + AIR), (z0 - AIR - 0.1, z0 + 0.2), plate, -0.15, 1.8)


def build(opened=None, slid=1.0, rolled=0):
    """Builds the van and hands back its root, which carries its heading. `rolled` counts steps of the wheels."""
    made = Build(opened, slid, math.tau / HOLES / STEPS * rolled)
    body = shell(made)
    for part in (flanks, face, ends, room, arches_and_wheels):
        part(made, body)
    for side in (RIGHT, LEFT):
        sliding_door(made, side)
    # The dark under it, between the wheels.
    made.box("underbody", (2.0 - NOSE, -8.6, 1.9), (NOSE - 2.0, 8.6, SILL + 0.2), flat(HOLLOW))
    return made.root


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="unmarked_van.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size (16)")
    parser.add_argument("--blend", type=Path, help="also save the scene, with the right door open, as this .blend file")
    parser.add_argument("--only", action="append", help="one of the folders above (repeatable; all)")
    parser.add_argument("--view", action="append", choices=list(CANVASES), help="one direction (repeatable; all)")
    options = parser.parse_args(given)

    # From the front and from behind nothing of a wheel's turning is seen.
    turning = [name for name in CANVASES if name not in ("south", "north")]
    states = {"shut": (CANVASES, {})}
    states |= {name: (SHOWS[name], {"opened": side}) for name, side in (("right", RIGHT), ("left", LEFT))}
    states |= {f"wheel_{step}": (turning, {"rolled": step}) for step in range(1, STEPS)}
    states |= {f"slide_{n}": (["east"], {"opened": RIGHT, "slid": slid}) for n, slid in enumerate(SLIDES, 1)}
    for folder in options.only or states:
        directions, state = states[folder]
        kept = types.SimpleNamespace(out=options.out / folder, scale=options.scale, blend=None)
        if folder == "right":
            kept.blend = options.blend
        canvases = {name: CANVASES[name] for name in directions if name in (options.view or CANVASES)}
        van.render("unmarked_van", functools.partial(build, **state), canvases, kept)


main()
