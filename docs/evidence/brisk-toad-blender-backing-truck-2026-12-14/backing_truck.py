"""Models the truck that backs across a sidewalk into a yard, and renders it in the game's eight directions.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python backing_truck.py -- --out DIR

It is a heavy box truck: a cab that stands over its engine, a gap, and a ribbed cargo box on a frame, with two axles at
the rear on double wheels. Its body is its own. The camera, the light, the steps of color, the lines, the cut into body
and wheels and the long shadow are those of the delivery van (`van.py`, brisk-toad), and the tools that turn a bar or a
wheel and cut a hollow are the fire truck's (`fire_truck.py`), run from their own folders; nothing of them is copied.

Under DIR there are `plain/`, the truck, and `stripes/`, the same with red and white bars on its rear, which today's
drawing does not have. In each, `backing_truck_<direction>_body.png`, `_wheels.png` and the two put together, the same
finer in `large/`, and the long shadow in `shadow/`.
"""

import argparse
import functools
import itertools
import math
import sys
import types
from pathlib import Path

sys.dont_write_bytecode = True
FIRE_TRUCK = Path(__file__).resolve().parent.parent / "brisk-toad-fire-truck-real-2026-12-14" / "fire_truck.py"


def fire_truck():
    """The fire truck's script as a module, without its closing call of its own `main()`."""
    module = types.ModuleType("fire_truck")
    module.__file__ = str(FIRE_TRUCK)
    sys.modules[module.__name__] = module
    source = FIRE_TRUCK.read_text(encoding="utf-8").removesuffix("main()\n")
    exec(compile(source, str(FIRE_TRUCK), "exec"), module.__dict__)
    return module


tools = fire_truck()
van, car, rod, turned, pocket = tools.van, tools.car, tools.rod, tools.turned, tools.pocket
LEFT, RIGHT = tools.LEFT, tools.RIGHT

# The truck's measures in the game's pixels, its nose toward +x and its right side at negative y. With the line round it
# it is as long as today's (`lorry.svg`), and its box as wide (`lorry_front.svg`).
NOSE, TAIL, HALF, CAB_HALF = 28.0, -28.6, 13.0, 12.2
CAB_BACK, BOX_FRONT = 15.0, 13.4
# The heights of the box's floor and roof, the cab's roof and its door's sill.
FLOOR, TOP, CAB_TOP, BELT = 12.4, 34.6, 27.0, 15.4
WHEEL, FRONT_AXLE, REAR_AXLES = 5.4, 20.6, (-8.6, -20.2)
GUARD = WHEEL + 0.8  # the mudguards' radius
SIDE_LAMP = (-1.6, 1.2)
POST = 1.7  # how broad the posts at the box's corners are

# Today's colors, from `art/events/lorry*.svg`: the cab, the box, its frame, its roof, the frame under it, the black of
# the rear bar, the glass, the lamps.
RED, SHEET, FRAME, ROOF, STEEL, BLACK = "c4503c", "6b7a8c", "8a97a8", "a8b4c2", "3b3f4a", "221f28"
GLASS, SIDE_GLASS, WHITE_LAMP, RED_LAMP = "2f3742", "8a97a8", "f3ead6", "c4503c"
# What today's drawing has no color for.
DARK_RED, SEAM, GLINT, AMBER = "9a3d2f", "55616f", "5d7083", "d99a3a"
BRIGHT, TANK, RUBBER, PLATE = "c3cad2", "98a2ae", "1b191f", "b9b2a4"
DISC, HOLLOW, STRIPE_RED, STRIPE_WHITE = "5f626a", "17151a", "c4402e", "ece5d8"

# (canvas width, canvas height, empty rows under the drawing). The side's is today's.
CANVASES = van.headings(side=(62, 46, 0), aslant=(66, 68, 2), end=(34, 68, 2))


def flat(code):
    return car.material(code, code, flat=True)


class Truck:
    """The truck in the making."""

    def __init__(self, stripes):
        car.bpy.data.collections.new(car.UNLINED)
        self.root = car.bpy.data.objects.new("truck", None)
        car.bpy.context.collection.objects.link(self.root)
        self.stripes = stripes

    def box(self, name, along, across, up, stuff, lined=False):
        """A block between two lengths, two distances from the middle and two heights, each pair in any order."""
        low, high = zip(*(sorted(pair) for pair in (along, across, up)), strict=True)
        return car.box(name, low, high, stuff, self.root, lined)

    def beside(self, name, side, along, out, up, stuff):
        """A block on one side, `out` from the middle."""
        return self.box(name, along, (side * out[0], side * out[1]), up, stuff)

    def rod(self, name, start, end, radius, stuff, sides=14):
        return rod(name, start, end, radius, stuff, self.root, sides)


# -------------------------------------------------------------------- the cab ---


def cab(made):
    """The cab over the engine: a blunt front that leans back over the windshield, the doors over the front wheels."""
    root, red, dark = made.root, car.material("cab_red", RED), flat(BLACK)
    rings = [
        car.plan(front, CAB_BACK + inset, CAB_HALF - inset, corner, up)
        for front, inset, corner, up in (
            (NOSE - 0.6, 0.0, 1.5, 4.6),
            (NOSE, 0.0, 1.5, 6.0),
            (NOSE, 0.0, 1.5, BELT),
            (NOSE - 1.5, 0.0, 1.5, 25.2),
            (NOSE - 2.6, 0.9, 1.6, CAB_TOP),
        )
    ]
    body = car.loft("cabin", rings, red, root)
    # The arch over the front wheel goes through from side to side, dark inside, with a lip on the sheet round it.
    arch = car.disc("arch", FRONT_AXLE, -HALF - 2.0, HALF + 2.0, WHEEL, GUARD, flat(RUBBER), root)
    opening = body.modifiers.new("arch", "BOOLEAN")
    opening.operation, opening.solver, opening.object = "DIFFERENCE", "EXACT", arch
    opening.material_mode = "TRANSFER"
    arch.hide_render = True
    car.disc("well", FRONT_AXLE, 4.0 - HALF, HALF - 4.0, WHEEL, GUARD - 0.1, flat(RUBBER), root, lined=False)
    for side in (LEFT, RIGHT):
        arc(made, "fender", FRONT_AXLE, side, (CAB_HALF - 0.4, CAB_HALF + 0.4), (GUARD, GUARD + 0.8), dark, (4, 176))
    glass(made, body)
    front(made, body)
    doors(made)
    # The roof: a hatch, a beam along each edge, and the lamps on its brow.
    made.box("hatch", (18.2, 22.6), (-3.4, 3.4), (CAB_TOP - 0.1, CAB_TOP + 0.5), flat(DARK_RED))
    for y in (-8.0, 8.0):
        made.box("roof_bead", (CAB_BACK + 1.4, NOSE - 4.6), (y - 0.5, y + 0.5), (CAB_TOP - 0.1, CAB_TOP + 0.3), red)
    for y in (-8.4, 0.0, 8.4):
        made.box("brow_lamp", (NOSE - 4.0, NOSE - 2.4), (y - 0.9, y + 0.9), (CAB_TOP - 0.6, CAB_TOP + 0.5), flat(AMBER))
    # Behind it, the pipe the engine breathes through on the left, and the exhaust standing up on the right.
    middle = (CAB_BACK + BOX_FRONT) / 2.0
    made.rod("intake", (middle, 9.6, 8.0), (middle, 9.6, 29.4), 0.75, dark)
    made.box("intake_head", (middle - 0.9, middle + 1.5), (8.4, 10.8), (29.2, 31.4), dark)
    made.rod("stack", (middle, -10.4, 8.0), (middle, -10.4, 30.6), 0.75, car.material("stack", TANK))
    made.rod("stack_mouth", (middle, -10.4, 30.6), (middle, -10.4, 30.7), 0.5, flat(HOLLOW))


def arc(made, name, x, side, out, radius, stuff, turn):
    """Part of a ring round an axle, between two angles in degrees counted from the front over the top."""
    steps = 18
    points = []
    for r, y in itertools.product(radius, out):
        for n in range(steps + 1):
            a = math.radians(turn[0] + (turn[1] - turn[0]) * n / steps)
            points.append((x + r * math.cos(a), side * y, WHEEL + r * math.sin(a)))
    row = steps + 1
    faces = []
    for a, b in ((0, 1), (2, 3), (0, 2), (1, 3)):
        faces += [(a * row + n, a * row + n + 1, b * row + n + 1, b * row + n) for n in range(steps)]
    faces += [(0, row, 3 * row, 2 * row), (steps, row + steps, 3 * row + steps, 2 * row + steps)]
    return car.add(name, points, faces, stuff, made.root, lined=False)


def glass(made, body):
    """The windshield and the windows of the doors, each set into the sheet in a dark frame, with the wipers."""
    root, dark, pane = made.root, flat(BLACK), flat(GLASS)
    low, high = BELT + 1.0, 24.6
    pocket(body, (NOSE - 2.2, -10.4, low), (NOSE + 1.0, 10.4, high), root)
    made.box("windshield", (NOSE - 2.3, NOSE - 2.0), (-10.4, 10.4), (low, high), pane)
    for start, wide in ((-6.4, 2.6), (-2.6, 1.0)):
        x = NOSE - 1.95
        streak = [(x, start, low), (x, start + wide, low), (x, start + wide + 3.4, high), (x, start + 3.4, high)]
        car.add("streak", streak, [(0, 1, 2, 3)], flat(GLINT), root, lined=False)
    for y in (-5.6, 3.6):
        made.rod("wiper", (NOSE - 1.2, y, low + 0.2), (NOSE - 1.5, y + 4.6, low + 2.6), 0.2, dark, 6)
    # The visor over it stands out on two brackets.
    made.box("visor", (NOSE - 1.9, NOSE + 0.5), (-10.8, 10.8), (24.7, 25.5), flat(DARK_RED))
    for side in (LEFT, RIGHT):
        near, far = sorted((side * (CAB_HALF - 0.7), side * (CAB_HALF + 1.0)))
        pocket(body, (17.6, near, low), (25.4, far, high - 0.2), root)
        made.beside("window_frame", side, (17.6, 25.4), (CAB_HALF - 0.8, CAB_HALF - 0.6), (low, high - 0.2), dark)
        made.beside(
            "door_window",
            side,
            (18.5, 24.6),
            (CAB_HALF - 0.6, CAB_HALF - 0.4),
            (low + 0.9, high - 1.1),
            flat(SIDE_GLASS),
        )


def front(made, body):
    """The grille with its bars, the bumper with the lamps set into it, and the steps at its corners."""
    root, steel, dark = made.root, flat(STEEL), flat(HOLLOW)
    pocket(body, (NOSE - 1.2, -7.6, 8.8), (NOSE + 1.0, 7.6, 14.2), root)
    made.box("grille", (NOSE - 1.3, NOSE - 1.1), (-7.6, 7.6), (8.8, 14.2), dark)
    for up in (9.8, 12.2):
        made.box("grille_bar", (NOSE - 1.1, NOSE - 0.7), (-7.6, 7.6), (up, up + 0.7), flat(FRAME))
    made.box("bumper", (NOSE - 2.4, NOSE + 0.6), (-CAB_HALF - 0.2, CAB_HALF + 0.2), (3.4, 8.2), steel)
    made.box("bumper_slot", (NOSE + 0.5, NOSE + 0.7), (-5.0, 5.0), (4.4, 5.4), dark)
    made.box("front_plate", (NOSE + 0.6, NOSE + 0.8), (-2.6, 2.6), (6.0, 7.6), flat(PLATE))
    for side in (LEFT, RIGHT):
        made.beside("lamp_housing", side, (NOSE - 1.6, NOSE + 0.75), (7.6, CAB_HALF + 0.35), (4.9, 8.0), flat(BLACK))
        made.beside("headlamp", side, (NOSE - 1.2, NOSE + 0.95), (8.1, CAB_HALF + 0.5), (5.3, 7.7), flat(WHITE_LAMP))
        made.beside(
            "blinker", side, (NOSE - 2.2, NOSE + 0.2), (CAB_HALF - 1.9, CAB_HALF + 0.3), (9.2, 11.4), flat(AMBER)
        )
        made.beside("step", side, (NOSE - 2.2, NOSE - 0.2), (CAB_HALF - 1.0, CAB_HALF + 0.35), (3.6, 4.4), flat(SEAM))


def doors(made):
    """On each side the seam of the door, its handle, the rail to pull oneself up by, and the mirrors on their arms."""
    seam, dark, bright = flat(DARK_RED), flat(BLACK), car.material("bright", BRIGHT)
    for side in (LEFT, RIGHT):
        for along, up in (((16.6, 17.0), (12.2, 24.8)), ((26.0, 26.4), (8.6, BELT))):
            made.beside("door_seam", side, along, (CAB_HALF - 0.3, CAB_HALF + 0.08), up, seam)
        made.beside("handle", side, (17.8, 19.8), (CAB_HALF, CAB_HALF + 0.5), (13.4, 14.1), dark)
        out = side * (CAB_HALF + 0.6)
        made.rod("grab_rail", (15.6, out, 9.0), (15.6, out, 22.6), 0.3, bright)
        for up in (23.4, 17.0):
            made.rod(
                "mirror_arm", (NOSE - 2.0, side * (CAB_HALF - 0.6), up), (NOSE - 0.8, side * 13.9, up), 0.3, dark, 8
            )
        made.beside("mirror", side, (NOSE - 1.5, NOSE - 0.1), (13.1, 14.9), (16.4, 24.0), dark)
        for up in ((16.9, 18.9), (19.5, 23.5)):
            made.beside("mirror_glass", side, (NOSE - 1.65, NOSE - 1.45), (13.4, 14.6), up, bright)


# -------------------------------------------------------------------- the box ---


def cargo_box(made):
    """The box on its frame: a sheet with ribs between its rails and its corner posts, and the bows of its roof."""
    sheet, frame = car.material("sheet", SHEET), car.material("frame", FRAME)
    roof, seam = car.material("roof", ROOF), flat(SEAM)
    body = car.box("body", (TAIL + 0.6, 0.4 - HALF, FLOOR), (BOX_FRONT, HALF - 0.4, TOP - 0.4), sheet, made.root)
    for side in (LEFT, RIGHT):
        for up in ((FLOOR - 0.1, FLOOR + 1.8), (TOP - 2.0, TOP)):
            made.beside("rail", side, (TAIL, BOX_FRONT + 0.2), (HALF - 0.9, HALF), up, frame)
        for x in (TAIL, BOX_FRONT + 0.2 - POST):
            made.beside("post", side, (x, x + POST), (HALF - 1.6, HALF), (FLOOR, TOP), frame)
        count, start, end = 6, TAIL + POST, BOX_FRONT + 0.2 - POST
        for n in range(1, count + 1):
            x = start + (end - start) * n / (count + 1)
            made.beside("rib", side, (x - 0.5, x + 0.5), (HALF - 0.6, HALF - 0.05), (FLOOR + 1.6, TOP - 1.8), frame)
        # The castings the corners are held at.
        for x, up in itertools.product((TAIL - 0.1, BOX_FRONT - 1.3), (FLOOR - 0.15, TOP - 1.5)):
            made.beside("casting", side, (x, x + 1.6), (HALF - 1.4, HALF + 0.1), (up, up + 1.6), seam)
    # The wall over the cab.
    for y in (-6.4, 0.0, 6.4):
        made.box("rib", (BOX_FRONT - 0.2, BOX_FRONT + 0.3), (y - 0.5, y + 0.5), (FLOOR, TOP - 1.6), frame)
    made.box("rail", (BOX_FRONT - 0.6, BOX_FRONT + 0.3), (-HALF, HALF), (TOP - 1.8, TOP), frame)
    # The roof lies a little under its rails, with a bow across it over every other rib.
    made.box("roof", (TAIL + 0.6, BOX_FRONT), (0.8 - HALF, HALF - 0.8), (TOP - 1.0, TOP - 0.3), roof)
    for n in range(1, 6):
        x = TAIL + (BOX_FRONT - TAIL) * n / 6.0
        made.box("bow", (x - 0.5, x + 0.5), (0.9 - HALF, HALF - 0.9), (TOP - 0.4, TOP - 0.1), frame)
    return body


def rear(made):
    """The end that comes toward her: two doors in their frame, each with two bars that lock it top and bottom, their
    handles and hinges, the lamps in both posts, and over them the two that light the ground behind."""
    frame, sheet, seam = car.material("portal", FRAME), car.material("leaf", SHEET), flat(SEAM)
    bright, dark = car.material("lock_bar", BRIGHT), flat(BLACK)
    made.box("header", (TAIL, TAIL + 1.6), (-HALF, HALF), (TOP - 2.4, TOP), frame)
    made.box("sill", (TAIL, TAIL + 1.6), (-HALF, HALF), (FLOOR - 0.4, FLOOR + 1.5), frame)
    low, high = FLOOR + 1.5, TOP - 2.4
    for side in (LEFT, RIGHT):
        # The leaf stands a little in from its frame, with the dark of its rubber round it.
        made.beside("rubber", side, (TAIL + 0.55, TAIL + 0.8), (0.0, HALF - POST), (low, high), dark)
        made.beside("leaf", side, (TAIL + 0.35, TAIL + 0.7), (0.35, HALF - POST - 0.35), (low + 0.3, high - 0.3), sheet)
        for up in (low + 4.6, low + 9.2, low + 13.8):
            made.beside("leaf_rib", side, (TAIL + 0.2, TAIL + 0.4), (0.6, HALF - POST - 0.6), (up, up + 0.4), seam)
        for y in (2.6, 7.4):
            made.rod("lock_bar", (TAIL - 0.15, side * y, FLOOR + 0.2), (TAIL - 0.15, side * y, TOP - 0.6), 0.34, bright)
            for up in (FLOOR + 0.3, FLOOR + 6.4, TOP - 4.8, TOP - 1.4):
                made.beside("keeper", side, (TAIL - 0.5, TAIL + 0.4), (y - 0.7, y + 0.7), (up, up + 0.9), seam)
            made.beside(
                "bar_handle", side, (TAIL - 0.7, TAIL - 0.2), (y - 0.2, y + 2.9), (low + 5.6, low + 6.4), bright
            )
        for up in (low + 1.0, low + 6.0, low + 11.0, low + 15.6):
            made.beside("hinge", side, (TAIL - 0.2, TAIL + 0.4), (HALF - POST - 1.4, HALF - 0.2), (up, up + 0.9), seam)
        # The lamps go round the corner, so that the side shows them too, as today's drawing does: the red one, and the
        # two white ones that say it is in reverse.
        for name, up, stuff in (
            ("tail_lamp", (FLOOR + 1.0, FLOOR + 4.0), flat(RED_LAMP)),
            ("reversing_lamp", (FLOOR + 4.4, FLOOR + 8.4), flat(WHITE_LAMP)),
            ("reversing_lamp", (TOP - 7.0, TOP - 3.0), flat(WHITE_LAMP)),
        ):
            made.beside(
                "housing", side, (TAIL - 0.3, TAIL + 4.4), (HALF - 2.7, HALF + 0.25), (up[0] - 0.4, up[1] + 0.4), dark
            )
            made.beside(name, side, (TAIL - 0.5, TAIL + 4.0), (HALF - 2.4, HALF + 0.45), up, stuff)
    if made.stripes:
        slanted(made)


def slanted(made):
    """Red and white bars, slanted, along the bar under the rear."""
    count, reach, x, (low, high) = 8, 11.8, TAIL + 0.75, (3.9, 6.5)
    step = 2.0 * reach / count
    for n in range(count):
        y = -reach + n * step
        lean = 0.0 if n == count - 1 else 1.2
        corners = [
            (x, y, low),
            (x, y + step, low),
            (x, min(reach, y + step + lean), high),
            (x, min(reach, y + lean), high),
        ]
        car.add("stripe", corners, [(0, 1, 2, 3)], flat((STRIPE_RED, STRIPE_WHITE)[n % 2]), made.root, lined=False)


# ------------------------------------------------------------- what carries it ---


def chassis(made):
    """The two beams of the frame with the bars across them, the engine's dark, the axles and the shaft, the bar behind
    that keeps a car from going under, and the flaps of rubber."""
    steel, dark, black = flat(STEEL), flat(HOLLOW), flat(BLACK)
    for side in (LEFT, RIGHT):
        made.beside("beam", side, (TAIL + 0.8, NOSE - 3.0), (3.8, 5.2), (7.8, FLOOR), steel)
        made.beside("flap", side, (TAIL + 2.2, TAIL + 2.5), (6.0, HALF - 0.2), (2.2, FLOOR - 1.0), flat(RUBBER))
        made.beside("bar_arm", side, (TAIL + 1.0, TAIL + 2.0), (6.4, 7.8), (5.0, FLOOR), steel)
        made.beside("buffer", side, (TAIL - 0.4, TAIL + 0.6), (7.6, 10.4), (FLOOR - 3.0, FLOOR - 0.4), flat(RUBBER))
        made.beside("reflector", side, (TAIL + 0.7, TAIL + 0.9), (9.4, 11.6), (4.6, 5.8), flat(RED_LAMP))
    for n in range(10):
        x = TAIL + 2.2 + n * 4.2
        made.box("bearer", (x - 0.45, x + 0.45), (0.8 - HALF, HALF - 0.8), (FLOOR - 1.5, FLOOR), steel)
    made.box("engine", (CAB_BACK - 1.0, NOSE - 3.0), (-6.0, 6.0), (3.4, 8.0), dark)
    made.rod("shaft", (CAB_BACK, 0.0, 6.2), (REAR_AXLES[1], 0.0, WHEEL), 0.8, steel)
    for x in (FRONT_AXLE, *REAR_AXLES):
        made.rod("axle", (x, 5.0 - HALF, WHEEL), (x, HALF - 5.0, WHEEL), 1.2, steel)
        made.rod("gear", (x, -2.0, WHEEL), (x, 2.0, WHEEL), 2.4, steel)
    made.box("rear_bar", (TAIL + 0.8, TAIL + 2.0), (-12.2, 12.2), (3.8, 6.6), black)
    made.box("rear_plate", (TAIL + 0.5, TAIL + 0.8), (-2.8, 2.8), (8.0, 9.8), flat(PLATE))
    made.box("plate_holder", (TAIL + 0.7, TAIL + 1.0), (-3.2, 3.2), (6.6, 10.2), black)


def between_the_axles(made):
    """What hangs on the frame: on the right the fuel tank with its straps, its cap and its step and behind the cab the
    silencer, on the left the batteries in their box and two tanks of air."""
    tank, strap, dark = car.material("tank", TANK), flat(SEAM), flat(BLACK)
    middle, up, radius = -9.6, 7.6, 3.3
    made.rod("tank", (-0.6, middle, up), (8.4, middle, up), radius, tank, 28)
    for x in (1.2, 6.6):
        made.rod("strap", (x - 0.35, middle, up), (x + 0.35, middle, up), radius + 0.15, strap, 28)
    made.rod("tank_cap", (3.9, -11.2, up + 2.2), (3.9, -11.9, up + 3.2), 0.8, dark)
    made.box("silencer", (9.8, 13.6), (-12.4, -6.6), (4.4, 10.6), flat(STEEL))
    for up in (5.4, 7.0, 8.6):
        made.box("silencer_slot", (10.2, 13.2), (-12.5, -12.3), (up, up + 0.7), dark)
    for side in (LEFT, RIGHT):
        # A lamp on either side that lights the ground along the truck when it is in reverse, ahead of the rear wheels.
        made.beside(
            "housing",
            side,
            (SIDE_LAMP[0] - 0.4, SIDE_LAMP[1] + 0.4),
            (HALF - 1.0, HALF + 0.2),
            (FLOOR - 0.5, FLOOR + 2.7),
            dark,
        )
        made.beside("side_lamp", side, SIDE_LAMP, (HALF - 1.0, HALF + 0.45), (FLOOR, FLOOR + 2.4), flat(WHITE_LAMP))
    battery = car.material("battery", "4d535f")
    made.box("batteries", (6.0, 13.4), (6.8, 12.6), (4.2, 10.0), battery)
    made.box("battery_lid", (5.8, 13.6), (6.6, 12.8), (10.0, 10.9), flat(SEAM))
    for x in (7.8, 11.2):
        made.box("battery_clip", (x - 0.4, x + 0.4), (12.6, 12.95), (8.4, 10.6), flat(BRIGHT))
    for y, up in ((10.6, 6.0), (10.6, 9.6)):
        made.rod("air_tank", (-1.0, y, up), (4.8, y, up), 1.7, tank, 20)
        for x in (0.2, 3.6):
            made.rod("strap", (x - 0.3, y, up), (x + 0.3, y, up), 1.85, strap, 20)


def wheels(made):
    """A truck's steel wheels: at the front one that bulges out, behind two side by side whose disc lies deep inside,
    with the hub standing out of it; round holes in the disc and nuts round the hub. Mudguards lie over the rear
    ones."""
    root, tire, disc = made.root, flat(car.TYRE), car.material("hub", DISC)
    hole, nut = flat(HOLLOW), flat(BRIGHT)
    face = HALF - 0.3
    for x, side in itertools.product((FRONT_AXLE, *REAR_AXLES), (LEFT, RIGHT)):
        front_wheel = x == FRONT_AXLE
        middle = (x, side * face, WHEEL)

        def skin(name, profile, stuff, middle=middle, side=side):
            turned(name, middle, "y", [(radius, side * out) for radius, out in profile], stuff, root, 36)

        rim = [(3.5, -0.5), (WHEEL - 0.5, 0.0), (WHEEL, -0.6), (WHEEL, -3.3), (3.5, -3.6)]
        skin("wheel", rim, tire)
        if not front_wheel:
            skin("wheel.inner", [(radius, out - 3.9) for radius, out in rim], tire)
        # How deep the disc lies at the rim, at its holes and at the nuts, and how far out the hub comes.
        edge, deep, seat, cap = (-0.5, -0.5, 0.1, 0.4) if front_wheel else (-0.4, -1.5, -1.5, 0.1)
        skin("hub.disc", [(3.6, edge), (3.15, edge), (2.9, deep), (1.9, seat), (0.0, seat)], disc)
        skin("hub.cap", [(1.1, seat), (1.1, cap), (0.8, cap + 0.2), (0.0, cap + 0.2)], disc)
        for n in range(5):
            a = math.radians(90.0) + math.tau * n / 5
            at = (x + 2.4 * math.cos(a), WHEEL + 2.4 * math.sin(a))
            out = side * (face + (deep + seat) / 2.0)
            car.disc("hub.hole", at[0], out - side * 0.3, out + side * 0.12, at[1], 0.52, hole, root, False, 14)
        for n in range(10):
            a = math.tau * n / 10
            at = (x + 1.5 * math.cos(a), WHEEL + 1.5 * math.sin(a))
            start, end = (side * (face + seat + reach) for reach in (-0.1, 0.25))
            rod("hub.nut", (at[0], start, at[1]), (at[0], end, at[1]), 0.16, nut, root, 6)
    for side in (LEFT, RIGHT):
        for x, turn in zip(REAR_AXLES, ((10, 152), (28, 170)), strict=True):
            arc(made, "mudguard", x, side, (5.6, HALF), (GUARD, GUARD + 0.5), flat(BLACK), turn)


def build(stripes=False):
    """Builds the truck and hands back its root, which carries its heading."""
    made = Truck(stripes)
    for part in (cab, cargo_box, rear, chassis, between_the_axles, wheels):
        part(made)
    return made.root


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="backing_truck.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size (16)")
    parser.add_argument("--blend", type=Path, help="also save the scene as this .blend file")
    parser.add_argument("--only", action="append", choices=("plain", "stripes"), help="one of the folders (all)")
    parser.add_argument("--view", action="append", choices=list(CANVASES), help="one direction (repeatable; all)")
    options = parser.parse_args(given)
    for folder in options.only or ("plain", "stripes"):
        blend = options.blend if folder == "plain" else None
        kept = types.SimpleNamespace(out=options.out / folder, scale=options.scale, blend=blend)
        canvases = {name: canvas for name, canvas in CANVASES.items() if name in (options.view or CANVASES)}
        van.render("backing_truck", functools.partial(build, stripes=folder == "stripes"), canvases, kept)


main()
