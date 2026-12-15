"""Models the army truck, a six-wheeled cargo truck with a hood and a canvas top, and renders it in eight directions.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python army_truck.py -- --out DIR

The camera, the light, the lines, the cut into body and wheels and the long shadow are those of the delivery van and the
police car (`van.py`, brisk-toad), and the way a thing is put together from boxes, bars and turned skins is the unmarked
van's (`unmarked_van.py`, brisk-toad). They are run from their own folders and nothing of them is copied.

Under DIR there are `still/`, the truck and its shadow, and `wheel_1/` and `wheel_2/`, the same with its wheels rolled
on by a third and by two thirds of the way from one hole in the steel to the next. In each,
`army_truck_<direction>_body.png`, `_wheels.png` and the two put together, and the same finer in `large/`.
"""

import argparse
import functools
import itertools
import math
import sys
import types
from pathlib import Path

import bpy
from mathutils import Vector

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(EVIDENCE / "brisk-toad-blender-delivery-van-2026-12-14"))

import van  # noqa: E402

car = van.car
unmarked = van.police.script(
    EVIDENCE / "brisk-toad-blender-unmarked-van-2026-12-14" / "unmarked_van.py", "unmarked_van"
)
flat, turned, RIGHT, LEFT = unmarked.flat, unmarked.turned, unmarked.RIGHT, unmarked.LEFT

# The truck's measures in the game's pixels, the nose toward +x and its right side at negative y. With its bumper and
# its hooks it is 56 long, and 26 wide, as today's is (`army_truck.svg`, `army_truck_front.svg`), on today's axles.
NOSE, TAIL, HALF = 28.0, -28.0, 13.0
WHEEL, AXLES = 6.0, (18.0, -4.0, -18.0)
# The bed: its front end, its floor, the top of its drop sides.
BED, DECK, RAIL = 3.0, 12.4, 16.6
# The canvas: where it hangs to, where its walls bend into the arch, its top; how far it stands from the middle, and how
# much it sags between two hoops.
HEM, EAVES, TOP, CANVAS, SAG = 15.9, 23.4, 27.4, 12.7, 0.55
HOOPS = tuple(TAIL + 0.9 + (BED - TAIL - 1.5) * n / 5 for n in range(6))
# The cab: its back, its front at the cowl, half its width, its floor, the sill of its windows, the edge of its roof.
CAB, COWL, CAB_HALF, CAB_LOW, BELT, CAB_EAVES, CAB_TOP = 7.2, 16.6, 11.2, 7.6, 15.6, 20.2, 21.4
# The hood's front end and half its width there, and half the bumper's, which leaves the front tires to be seen.
GRILLE, HOOD_HALF, BUMPER = 26.0, 6.4, 9.2

# From `art/events/army_truck*.svg`: the canvas from above and from the side, the cab, the dark under it, the windows,
# the lamps.
CLOTH, PAINT, STRAP, DARK = "75825a", "5f6b47", "4a5438", "221f28"
GLASS, HEADLAMP, TAIL_LAMP = "2f3742", "e8ddc8", "c4503c"
HOLLOW, STEEL, ROPE, CABLE, RUBBER, RIM = "17151a", "6b6f66", "8a8577", "514e48", "2b282d", "515c3e"
# In the bed: the cloth from below, the boards, the hoops.
LINING, BOARDS, SEATS, HOOP = "66714f", "6f624c", "b09a70", "7c8468"
# How much of its color a thing in the bed keeps, by how far in from the open rear it is.
DAYLIGHT = ((0.0, 0.74), (4.0, 0.62), (9.0, 0.46), (14.0, 0.33), (20.0, 0.24))
# A surface's share of its color by how squarely it faces the light, as today's drawing has the cloth's and the paint's.
CLOTH_TONES = [(-1.0, 0.70), (0.20, 0.82), (0.80, 1.0)]
PAINT_TONES = [(-1.0, 0.70), (0.20, 0.785), (0.80, 1.0)]
HOLES, STEPS, LUGS = 5, 3, 15

CANVASES = van.headings(side=(62, 42, 2), aslant=(62, 60, 4), end=(34, 62, 4))


def toned(name, code, tones):
    """A material of flat steps with shares of its own."""
    kept, car.TONES = car.TONES, tones
    made = car.material(name, code)
    car.TONES = kept
    return made


def arch(across, shrink=0.0):
    """A point of the canvas's cross-section, as (out, up): 0 at the right hem, 1 at the left. `shrink` is how much
    further in it lies."""
    half, top, low = CANVAS - shrink, TOP - shrink, EAVES
    wall = 0.2
    if across < wall:
        return -half, HEM + (low - HEM) * across / wall
    if across > 1.0 - wall:
        return half, HEM + (low - HEM) * (1.0 - across) / wall
    turn = math.pi * (across - wall) / (1.0 - 2.0 * wall)
    c, s = math.cos(turn), math.sin(turn)
    return -half * math.copysign(abs(c) ** 0.62, c), low + (top - low) * max(0.0, s) ** 0.8


class Build(unmarked.Build):
    """The truck in the making: its root, its paints, and the pieces every part of it is made of."""

    def __init__(self, rolled):
        bpy.data.collections.new(car.UNLINED)
        self.root = bpy.data.objects.new("army_truck", None)
        bpy.context.collection.objects.link(self.root)
        self.rolled = rolled
        self.paint = toned("paint", PAINT, PAINT_TONES)
        self.cloth = toned("cloth", CLOTH, CLOTH_TONES)
        self.line, self.dark, self.hollow = flat(car.LINE_INSIDE), flat(DARK), flat(HOLLOW)
        self.steel = car.material("steel", STEEL)

    def tube(self, name, points, radius, stuff, sides=8):
        """A round bar along a line of points."""
        points = [Vector(p) for p in points]
        spots, faces, one = [], [], None
        for n, at in enumerate(points):
            way = (points[min(n + 1, len(points) - 1)] - points[max(n - 1, 0)]).normalized()
            one = way.orthogonal().normalized() if one is None else (one - way * one.dot(way)).normalized()
            two = way.cross(one)
            for k in range(sides):
                turn = math.tau * k / sides
                spots.append(at + one * (radius * math.cos(turn)) + two * (radius * math.sin(turn)))
        for n in range(len(points) - 1):
            a, b = n * sides, (n + 1) * sides
            faces += [(a + k, a + (k + 1) % sides, b + (k + 1) % sides, b + k) for k in range(sides)]
        faces += [tuple(range(sides)), tuple(range(len(spots) - sides, len(spots)))]
        return self.smooth(self.solid(name, spots, faces, stuff))

    def smooth(self, made):
        for side in made.data.polygons:
            side.use_smooth = True
        return made

    def bent(self, name, outline, across, stuff, thick=0.7, lined=False):
        """A plate bent along a line of (along, up), from one distance across to another."""
        y0, y1 = sorted(across)
        under = [(x, z - thick) for x, z in outline]
        ring = [*outline, *reversed(under)]
        count = len(ring)
        points = [(x, y, z) for y in (y0, y1) for x, z in ring]
        faces = [(n, (n + 1) % count, count + (n + 1) % count, count + n) for n in range(count)]
        half = len(outline)
        for base in (0, count):
            faces += [(base + n, base + n + 1, base + count - 2 - n, base + count - 1 - n) for n in range(half - 1)]
        return self.solid(name, points, faces, stuff, lined)

    def cloth_shell(self, name, along, shrink, stuff, span=(0.0, 1.0), lined=False, sags=True, fine=0.45):
        """The canvas, or a band of it, as one skin over the hoops. `shrink` is how far in it lies."""
        count, rounds = max(1, round((along[1] - along[0]) / fine)), 44
        points = []
        for n in range(count + 1):
            x = along[0] + (along[1] - along[0]) * n / count
            for k in range(rounds + 1):
                across = span[0] + (span[1] - span[0]) * k / rounds
                out, up = arch(across, shrink + (self.sag(x) if sags else 0.0))
                points.append((x, out, up))
        wide = rounds + 1
        faces = [
            (n * wide + k, n * wide + k + 1, (n + 1) * wide + k + 1, (n + 1) * wide + k)
            for n in range(count)
            for k in range(rounds)
        ]
        return self.smooth(self.solid(name, points, faces, stuff, lined))

    def sag(self, x):
        """How far in the cloth lies between the two hoops next to `x`."""
        for one, two in itertools.pairwise(HOOPS):
            if one <= x <= two:
                return SAG * math.sin(math.pi * (x - one) / (two - one))
        return 0.0

    def both(self, name, low, far, stuff, lined=False):
        """The same box on either side: `low` and `far` are (along, out, up)."""
        for side in (RIGHT, LEFT):
            made = self.across(name, side, low, far, stuff)
            if lined:
                bpy.data.collections[car.UNLINED].objects.unlink(made)


# ------------------------------------------------------------------ the wheels ---


def wheels(made):
    """Six wheels, the rear ones double: a tire with its lugs, and in it a dished steel wheel in the truck's paint,
    with five holes round it and its hub."""
    tire, lug, rim = flat(car.TYRE), flat(RUBBER), toned("rim", RIM, PAINT_TONES)
    for n, x in enumerate(AXLES):
        for side in (RIGHT, LEFT):
            skins = [(HALF - 3.6, HALF)] if n == 0 else [(HALF - 3.4, HALF), (HALF - 7.2, HALF - 4.0)]
            for inner, outer in skins:

                def place(out, along, up, side=side):
                    return along, side * out, up

                low = WHEEL - 0.45
                profile = [(0.0, inner), (low - 0.4, inner), (low, inner + 0.5), (low, outer - 0.5)]
                profile += [(low - 0.5, outer), (3.9, outer), (3.8, inner + 0.6), (0.0, inner + 0.6)]
                made.solid("wheel", *turned((x, WHEEL), place, profile, 45), tire)
                for k in range(LUGS):
                    for start, end, off in ((inner + 0.1, (inner + outer) / 2, 0.0), ((inner + outer) / 2, outer, 0.5)):
                        turn = math.tau * (k + off) / LUGS - made.rolled
                        points = []
                        for radius in (low - 0.7, WHEEL):
                            for a, b in ((start, -0.12), (end, -0.12), (end, 0.12), (start, 0.12)):
                                points.append(
                                    place(a, x + radius * math.cos(turn + b), WHEEL + radius * math.sin(turn + b))
                                )
                        made.solid("wheel.lug", points, unmarked.BLOCK, lug)
            # The steel: the front one bulges out, the rear ones lie deep, as the outer one of a pair does.
            deep = 0.35 if n == 0 else 0.8
            dish = [(3.75, HALF + 0.05), (3.35, HALF + 0.05), (3.1, HALF - deep), (1.6, HALF - deep)]
            dish += [(1.3, HALF + 0.1), (0.0, HALF + 0.15)]
            made.solid("hub.dish", *turned((x, WHEEL), place, dish, 40), rim)
            for k in range(HOLES):
                turn = math.radians(90.0 if n else 78.0) + math.tau * k / HOLES - made.rolled
                points = []
                for radius, off in ((3.15, -0.34), (3.15, 0.34), (1.85, 0.36), (1.85, -0.36)):
                    a = turn + off
                    points.append(place(HALF - deep + 0.06, x + radius * math.cos(a), WHEEL + radius * math.sin(a)))
                made.solid("hub.hole", points, [(0, 1, 2, 3)], made.hollow)
            made.solid("hub.cap", *turned((x, WHEEL), place, [(0.7, HALF + 0.16), (0.0, HALF + 0.2)], 12), made.dark)


# ------------------------------------------------------------------- the frame ---


def frame(made):
    """What the truck stands on: two beams, the axles with their springs and gear, the tank, the box and the hooks."""
    under = flat("1d1b20")
    for side in (RIGHT, LEFT):
        made.across("beam", side, (TAIL + 1.2, 3.6, 8.4), (NOSE - 1.0, 5.0, 11.0), made.dark)
        for x in AXLES:
            # A pack of springs, thickest in the middle.
            for n, long in enumerate((5.4, 4.0, 2.6)):
                made.across("spring", side, (x - long, 5.2, 7.6 - 0.6 * n), (x + long, 6.2, 8.1 - 0.6 * n), under)
        # The flap behind the rear wheels, short, so that the tires are seen standing on the road from behind.
        made.across("mud_flap", side, (TAIL + 2.4, HALF - 6.6, 8.8), (TAIL + 2.8, HALF - 0.4, DECK - 2.0), made.dark)
    for x in (-27.0, -11.0, 1.0, 12.0):
        made.box("cross_beam", (x - 0.6, -5.0, 8.8), (x + 0.6, 5.0, 10.8), made.dark)
    for x in AXLES:
        made.tube("axle", [(x, -9.0, WHEEL), (x, 9.0, WHEEL)], 1.0, under)
        gear = [(0.0, -2.4), (1.6, -2.0), (2.6, 0.0), (1.6, 2.0), (0.0, 2.4)]
        made.solid("gear", *turned((x, WHEEL), lambda out, a, b: (a, out + 1.2, b), gear, 16), under)
    made.tube("shaft", [(AXLES[2], 1.2, WHEEL), (AXLES[0], 1.2, WHEEL + 1.0)], 0.6, under)
    # The right side between the wheels: the tank, round, in two straps, with its cap.
    tank = [(2.7, 3.4), (2.95, 3.8), (2.95, 10.6), (2.7, 11.0), (0.0, 11.0)]
    made.smooth(
        made.solid(
            "tank",
            *turned((-9.9, 8.1), lambda out, a, b: (out, a, b), [(0.0, 3.4), *tank], 24),
            made.paint,
        )
    )
    for x in (5.2, 9.2):
        made.solid(
            "tank_strap",
            *turned((-9.9, 8.1), lambda out, a, b: (out, a, b), [(3.1, x - 0.35), (3.1, x + 0.35)], 24),
            made.dark,
        )
    # The left side: the box of the batteries with its lid, and a can of fuel in its rack.
    made.box("battery_box", (3.6, 7.4, 5.6), (7.8, 12.6, 10.0), made.paint)
    made.box("battery_lid", (3.4, 7.2, 10.0), (8.0, 12.8, 10.5), made.paint)
    made.box("battery_catch", (5.3, 12.6, 8.8), (6.1, 12.9, 10.2), made.dark)
    can(made, (8.6, 11.0), (9.6, 12.4), 5.4)
    # The step up to either door.
    made.both("step", (CAB + 0.6, CAB_HALF - 0.4, 6.4), (COWL - 4.4, HALF - 0.1, 7.0), made.dark)


def can(made, along, across, low):
    """A jerrycan: a flat can with a pressed cross-bar, three handles and a spout."""
    (x0, x1), (y0, y1) = along, across
    made.box("can", (x0, y0, low), (x1, y1, low + 4.2), made.paint)
    made.box("can_rim", (x0 + 0.3, y0 - 0.1, low + 1.9), (x1 - 0.3, y1 + 0.1, low + 2.2), made.dark)
    for x in (x0 + 0.4, (x0 + x1) / 2, x1 - 0.4):
        made.box("can_handle", (x - 0.15, y0 + 0.2, low + 4.2), (x + 0.15, y1 - 0.2, low + 4.8), made.dark)


def hook(made, x, y, up, out):
    """A shackle to tow by: a bent bar that stands out of the frame."""
    ring = [(x, y - 0.9, up), (x + out * 0.8, y - 0.8, up - 0.2), (x + out * 1.1, y, up - 0.3)]
    ring += [(x + out * 0.8, y + 0.8, up - 0.2), (x, y + 0.9, up)]
    made.tube("shackle", ring, 0.32, made.steel)


# ------------------------------------------------------------ the nose and the cab ---


def nose(made):
    """The hood over its engine, the grille behind its guard, the fenders over the wheels, the lamps, the bumper
    with the winch behind it."""

    def ring(x, half, top, corner):
        """Half round the hood at one place: upright sides and rounded shoulders."""
        spots = [(half, 10.4), (half, top - corner), (half - 0.3 * corner, top - 0.3 * corner), (half - corner, top)]
        spots += [(half * 0.5, top + 0.25), (0.0, top + 0.35)]
        return [Vector((x, y, z)) for y, z in spots] + [Vector((x, -y, z)) for y, z in reversed(spots[:-1])]

    rings = [ring(COWL + 0.4, 7.6, 16.3, 1.6), ring(21.0, 7.1, 15.8, 1.6), ring(GRILLE, HOOD_HALF, 14.9, 1.5)]
    car.loft("hood", rings, made.paint, made.root)
    made.bent("hood_ridge", [(COWL + 0.8, 16.9), (21.0, 16.45), (GRILLE - 0.1, 15.5)], (-0.35, 0.35), made.paint)
    for side in (RIGHT, LEFT):
        # The slots the heat goes out by, and the catch of the hood.
        for n in range(4):
            x = 18.0 + 1.7 * n
            made.across("hood_slot", side, (x, 6.9, 12.9), (x + 0.7, 7.45 - 0.08 * n, 14.2), flat("3a4230"))
    # The grille: a dark hollow with upright bars standing in it, and the guard before it.
    made.box("grille", (GRILLE - 0.2, -5.4, 9.4), (GRILLE + 0.1, 5.4, 14.0), made.hollow)
    for n in range(7):
        y = -4.8 + 1.6 * n
        made.box("grille_bar", (GRILLE - 0.1, y - 0.36, 9.4), (GRILLE + 0.5, y + 0.36, 14.0), made.paint)
    for side in (RIGHT, LEFT):
        # The fender: flat over the wheel, bent down before and behind it.
        fender = [(COWL - 5.0, 8.4), (COWL - 4.0, 12.2), (COWL - 2.6, 13.4), (22.4, 13.4), (24.6, 12.4), (25.4, 10.0)]
        made.bent("fender", fender, (side * 6.6, side * (HALF + 0.1)), made.paint, 0.7, lined=True)
        made.across("fender_wall", side, (COWL - 3.6, 6.4, 6.6), (24.4, 7.0, 12.8), made.hollow)
        # The lamp on its foot, in a ring of its own.
        for name, profile, stuff in (
            ("lamp_shell", [(0.0, -1.5), (1.4, -1.2), (2.0, 0.0), (2.0, 0.5), (1.7, 0.5), (1.65, 0.1)], made.paint),
            ("lens", [(1.65, 0.15), (1.0, 0.4), (0.0, 0.5)], flat(HEADLAMP)),
        ):
            made.solid(name, *turned((side * 9.6, 11.6), lambda out, y, z: (25.9 + out, y, z), profile, 24), stuff)
        hook(made, NOSE - 0.9, side * 5.0, 8.9, 1.0)
    made.box("bumper", (NOSE - 1.5, -BUMPER, 7.6), (NOSE - 0.8, BUMPER, 10.0), made.dark)
    for z in (7.6, 9.5):
        made.box("bumper_lip", (NOSE - 1.5, -BUMPER, z), (NOSE - 0.5, BUMPER, z + 0.5), made.dark)
    # The winch, its drum wound with cable.
    made.tube("winch", [(NOSE - 1.9, -3.4, 10.0), (NOSE - 1.9, 3.4, 10.0)], 0.9, flat(CABLE), 12)
    for y in (-3.8, 3.8):
        made.tube("winch_end", [(NOSE - 1.9, y - 0.4, 10.0), (NOSE - 1.9, y + 0.4, 10.0)], 1.3, made.dark, 12)


def cab(made):
    """The cab: a steel box with its doors, the posts of its windows with the glass standing back between them, the
    upright windshield in two halves, the roof, and the mirrors on their arms."""
    glass = flat(GLASS)
    body = [
        car.plan(COWL, CAB, CAB_HALF, 0.9, CAB_LOW),
        car.plan(COWL, CAB, CAB_HALF, 0.9, BELT - 0.6),
        car.plan(COWL - 0.3, CAB + 0.2, CAB_HALF - 0.4, 0.9, BELT),
    ]
    car.loft("cab", body, made.paint, made.root)
    half, front = CAB_HALF - 0.6, COWL - 1.2
    made.box("glass", (CAB + 0.9, 0.7 - half, BELT - 0.2), (front - 0.6, half - 0.7, CAB_EAVES), glass)
    for side in (RIGHT, LEFT):
        # Posts at the corners and at the middle of the windshield, and the frame of the door's window.
        for x0, x1 in ((CAB + 0.3, CAB + 1.5), (front - 1.1, front)):
            made.across("post", side, (x0, half - 1.1, BELT - 0.2), (x1, half, CAB_EAVES), made.paint)
        made.across(
            "post", side, (front - 4.3, half - 0.8, BELT - 0.2), (front - 3.8, half - 0.2, CAB_EAVES), made.paint
        )
        made.across("sash", side, (CAB + 0.3, half - 0.8, CAB_EAVES - 0.6), (front, half, CAB_EAVES), made.paint)
        # The gap round the door, its hinges and its handle.
        for low, far in (
            ((CAB + 1.2, CAB_HALF - 0.3, CAB_LOW + 1.0), (CAB + 1.7, CAB_HALF + 0.06, BELT - 0.7)),
            ((front - 0.7, CAB_HALF - 0.3, CAB_LOW + 1.0), (front - 0.2, CAB_HALF + 0.06, BELT - 0.7)),
            ((CAB + 1.2, CAB_HALF - 0.3, CAB_LOW + 1.0), (front - 0.2, CAB_HALF + 0.06, CAB_LOW + 1.5)),
        ):
            made.across("door_gap", side, low, far, made.line)
        made.across("handle", side, (CAB + 2.2, CAB_HALF - 0.1, 13.2), (CAB + 3.9, CAB_HALF + 0.4, 13.8), made.dark)
        for z in (10.2, 13.4):
            made.across("hinge", side, (front - 0.9, CAB_HALF, z), (front + 0.1, CAB_HALF + 0.3, z + 0.8), made.dark)
        arm = [(front - 0.2, side * half, 18.8), (front + 0.4, side * (half + 1.6), 18.8)]
        made.tube("mirror_arm", arm, 0.2, made.dark, 6)
        made.tube("mirror_arm", [(x, y, z - 2.6) for x, y, z in arm], 0.2, made.dark, 6)
        made.across("mirror", side, (front, half + 1.3, 15.6), (front + 0.6, half + 3.0, 19.4), made.dark)
    made.box("post", (front - 0.8, -0.4, BELT), (front - 0.1, 0.4, CAB_EAVES), made.paint)
    made.box("sill", (front - 0.9, -half, BELT - 0.3), (front + 0.1, half, BELT + 0.5), made.paint)
    made.box("header", (front - 0.9, -half, CAB_EAVES - 0.7), (front + 0.1, half, CAB_EAVES), made.paint)
    for y in (-5.6, 5.0):
        wiper = [(front + 0.1, y, BELT + 0.6), (front + 0.15, y + 3.4, BELT + 2.6)]
        made.tube("wiper", wiper, 0.16, made.dark, 4)
    roof = [
        car.plan(front + 0.5, CAB, half + 0.3, 0.9, CAB_EAVES),
        car.plan(front + 0.5, CAB, half + 0.3, 0.9, CAB_EAVES + 0.5),
        car.plan(front - 0.8, CAB + 1.0, half - 1.2, 0.9, CAB_TOP),
    ]
    car.loft("cab_roof", roof, made.paint, made.root)
    for y in (-5.6, 0.0, 5.6):
        made.box("roof_rib", (CAB + 1.8, y - 0.35, CAB_TOP - 0.1), (front - 1.6, y + 0.35, CAB_TOP + 0.3), made.paint)


def behind_the_cab(made):
    """In the gap between the cab and the bed: the spare wheel upright on the left, the exhaust on the right,
    no higher than the cab, so that it does not stick out over it from the front."""
    x, y, z = (BED + CAB) / 2.0, 5.4, 14.6
    tire = [(0.0, -1.3), (5.2, -1.3), (5.8, -0.8), (5.8, 0.8), (5.2, 1.3), (3.8, 1.3), (3.6, 0.8), (0.0, 0.8)]
    made.solid("spare", *turned((y, z), lambda out, a, b: (x + out, a, b), tire, 36), flat(car.TYRE))
    rim = toned("spare_rim", RIM, PAINT_TONES)
    made.solid(
        "spare_rim", *turned((y, z), lambda out, a, b: (x + out, a, b), [(3.6, 0.9), (2.4, 0.4), (0.0, 0.4)], 24), rim
    )
    made.box("spare_rack", (x - 1.5, -0.8, 8.8), (x + 1.5, 11.4, 9.4), made.dark)
    pipe = [(x, -8.6, 9.0), (x, -8.6, 16.6), (x - 0.8, -8.6, 17.4)]
    made.tube("exhaust", pipe, 0.55, flat("3a3236"), 10)
    made.tube("heat_shield", [(x, -8.6, 10.4), (x, -8.6, 15.6)], 0.95, made.steel, 12)


# -------------------------------------------------------------------- the bed ---


def by_depth(name, code):
    """A color that gets darker, in steps, the further a thing stands in from the open rear: the unmarked van's, which
    goes by how far in from its side door a thing is, turned to go along the truck."""
    unmarked.DAYLIGHT = DAYLIGHT
    made = unmarked.by_daylight(name, code, LEFT)
    nodes, links = made.node_tree.nodes, made.node_tree.links
    apart = next(node for node in nodes if node.type == "SEPXYZ")
    far = next(node for node in nodes if node.type == "MAP_RANGE" and node.inputs["Value"].links[0].from_node == apart)
    links.new(apart.outputs["X"], far.inputs["Value"])
    far.inputs["From Min"].default_value, far.inputs["From Max"].default_value = TAIL, TAIL + 2.0 * unmarked.HALF
    return made


def bed(made):
    """The bed: its floor of boards on cross-beams, its drop sides on hinges and its tailgate, in pressed steel."""
    made.box("bed_edge", (TAIL + 0.6, 0.1 - HALF, DECK - 1.8), (BED, HALF - 0.1, DECK - 0.3), made.dark)
    boards, gap = by_depth("boards", BOARDS), by_depth("gap", "4a4032")
    made.box("floor", (TAIL + 0.6, 0.4 - HALF, DECK - 0.3), (BED, HALF - 0.4, DECK), gap)
    for n in range(8):
        y = -11.9 + 3.4 * n
        made.box("board", (TAIL + 0.7, y - 1.5, DECK - 0.1), (BED - 0.3, y + 1.5, DECK + 0.15), boards)
    posts = [TAIL + 0.6, (TAIL + BED) / 2.0, BED - 0.9]
    for side in (RIGHT, LEFT):
        # Two drop sides, hinged at the floor and latched to the posts between them.
        for x0, x1 in ((posts[0] + 0.9, posts[1] - 0.1), (posts[1] + 1.0, posts[2])):
            made.across("drop_side", side, (x0, HALF - 0.9, DECK - 0.4), (x1, HALF - 0.4, RAIL), made.paint)
            for z in (DECK - 0.4, RAIL - 0.8):
                made.across("side_rail", side, (x0, HALF - 0.5, z), (x1, HALF, z + 0.8), made.paint)
            for n in range(4):
                x = x0 + 0.4 + (x1 - x0 - 1.6) * n / 3
                made.across("side_rib", side, (x, HALF - 0.5, DECK), (x + 0.8, HALF - 0.05, RAIL - 0.6), made.paint)
            for x in (x0 + 2.4, x1 - 3.4):
                made.across("side_hinge", side, (x, HALF - 0.3, DECK - 1.2), (x + 1.0, HALF + 0.1, DECK), made.dark)
        for x in posts:
            made.across("bed_post", side, (x, HALF - 0.9, DECK - 0.4), (x + 0.9, HALF + 0.05, RAIL + 0.2), made.paint)
            made.across("latch", side, (x + 0.1, HALF, RAIL - 1.6), (x + 0.8, HALF + 0.3, RAIL - 0.8), made.dark)
    made.box("front_wall", (BED - 0.6, 0.4 - HALF, DECK), (BED, HALF - 0.4, RAIL + 0.4), made.paint)
    # The tailgate, shut: a pressed panel in its frame, two hooks for the hands, the chains on either side.
    made.box("tailgate", (TAIL + 0.3, 1.2 - HALF, DECK - 0.3), (TAIL + 0.8, HALF - 1.2, RAIL - 0.2), made.paint)
    for z in (DECK - 0.4, RAIL - 0.9):
        made.box("gate_rail", (TAIL, 0.6 - HALF, z), (TAIL + 0.6, HALF - 0.6, z + 0.8), made.paint)
    for n in range(5):
        y = -11.6 + 5.8 * n
        made.box("gate_rib", (TAIL + 0.05, y - 0.45, DECK), (TAIL + 0.6, y + 0.45, RAIL - 0.4), made.paint)


def benches(made):
    """The benches along both sides of the bed: two boards on folding legs, and the slats one leans against."""
    seat, leg = by_depth("seat", SEATS), by_depth("leg", STEEL)
    start, end = TAIL + 1.6, BED - 1.0
    for side in (RIGHT, LEFT):
        for y in (7.9, 9.7):
            made.across("bench", side, (start, y, 15.9), (end, y + 1.45, 16.4), seat)
        for z in (17.4, 19.2, 21.0):
            made.across("bench_back", side, (start, 11.5, z), (end, 11.9, z + 1.1), seat)
        for n in range(5):
            x = start + 1.0 + (end - start - 2.6) * n / 4
            made.across("bench_leg", side, (x, 8.1, DECK), (x + 0.6, 8.6, 15.9), leg)
            made.across("bench_arm", side, (x, 8.1, 15.5), (x + 0.6, 11.6, 15.9), leg)


def top(made):
    """The canvas over its hoops, laced to the bed, open behind with its curtain thrown back over the top."""
    lining, hoop = by_depth("lining", LINING), by_depth("hoop", HOOP)
    along = (HOOPS[0] - 0.3, HOOPS[-1] + 0.3)
    made.cloth_shell("canvas", along, 0.0, made.cloth)
    made.cloth_shell("canvas_inside", along, 0.4, lining)
    strap = toned("strap", STRAP, [(-1.0, 0.85), (0.20, 0.92), (0.80, 1.0)])
    for n, x in enumerate(HOOPS):
        # A hoop of tube stands in the bed under the cloth, and over it goes a strap tied to the side.
        half = [arch(k / 40, 0.75) for k in range(41)]
        line = [(x, half[0][0], DECK), *((x, y, z) for y, z in half), (x, half[-1][0], DECK)]
        made.tube("hoop", line, 0.38, hoop, 8)
        if 0 < n < len(HOOPS) - 1:
            made.cloth_shell("strap", (x - 0.65, x + 0.65), -0.22, strap, sags=False)
    for side in (RIGHT, LEFT):
        for n in range(len(HOOPS) - 1):
            for share in (0.25, 0.75):
                x = HOOPS[n] + (HOOPS[n + 1] - HOOPS[n]) * share
                rope = [(x, side * (CANVAS - 0.2), HEM + 0.6), (x, side * (HALF + 0.1), HEM - 1.0)]
                made.tube("lashing", rope, 0.16, flat(ROPE), 5)
    # The end toward the cab is closed.
    edge = [arch(k / 44, 0.3) for k in range(45)]
    points = [(HOOPS[-1] + 0.2, y, z) for y, z in edge] + [(HOOPS[-1] + 0.2, 0.0, HEM)]
    made.solid("canvas_end", points, [(k, k + 1, 45) for k in range(44)], made.cloth)
    # The edge of the opening, bound and doubled, and the curtain over the top of it, held by two straps.
    for x in along:
        ring = [(x, y, z) for k in range(45) for y, z in (arch(k / 44, 0.05),)]
        made.tube("binding", ring, 0.3, made.line, 8)
    for side in (RIGHT, LEFT):
        made.across("hem", side, (along[0], CANVAS - 0.4, HEM - 0.1), (along[1], CANVAS + 0.1, HEM + 0.4), made.line)
    made.cloth_shell("curtain", (along[0] - 0.1, HOOPS[0] + 4.2), -0.2, made.cloth, (0.26, 0.74), sags=False)
    made.cloth_shell("curtain_hem", (HOOPS[0] + 3.9, HOOPS[0] + 4.5), -0.25, strap, (0.25, 0.75), sags=False)


def rear(made):
    """Under the bed's end: the lamps in their guards, the hook for a trailer, the shackles and the step."""
    for side in (RIGHT, LEFT):
        made.across("lamp_box", side, (TAIL + 0.3, 8.4, 9.5), (TAIL + 1.8, 12.4, 12.0), made.dark)
        made.across("tail_lamp", side, (TAIL + 0.1, 8.9, 9.9), (TAIL + 0.5, 11.9, 11.8), flat(TAIL_LAMP))
        hook(made, TAIL + 1.1, side * 5.0, 9.8, -1.0)
    made.box("end_beam", (TAIL + 0.9, -8.4, 9.2), (TAIL + 2.0, 8.4, 11.0), made.dark)
    made.tube("trailer_hook", [(TAIL + 1.0, 0.0, 10.0), (TAIL + 0.1, 0.0, 10.2), (TAIL, 0.0, 9.0)], 0.5, made.steel, 8)


def build(rolled=0):
    """Builds the truck and hands back its root, which carries its heading. `rolled` counts steps of the wheels."""
    made = Build(math.tau / HOLES / STEPS * rolled)
    for part in (wheels, frame, nose, cab, behind_the_cab, bed, benches, top, rear):
        part(made)
    return made.root


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="army_truck.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size (16)")
    parser.add_argument("--blend", type=Path, help="also save the scene as this .blend file")
    folders = ["still", *(f"wheel_{step}" for step in range(1, STEPS))]
    parser.add_argument("--only", action="append", choices=folders, help="one of the folders above (repeatable; all)")
    parser.add_argument("--view", action="append", choices=list(CANVASES), help="one direction (repeatable; all)")
    options = parser.parse_args(given)

    for step, folder in enumerate(folders):
        if folder not in (options.only or folders):
            continue
        # From the front and from behind nothing of a wheel's turning is seen.
        seen = [name for name in CANVASES if step == 0 or name not in ("south", "north")]
        kept = types.SimpleNamespace(out=options.out / folder, scale=options.scale, blend=None)
        if step == 0:
            kept.blend = options.blend
        canvases = {name: CANVASES[name] for name in seen if name in (options.view or CANVASES)}
        van.render("army_truck", functools.partial(build, rolled=step), canvases, kept)


main()
