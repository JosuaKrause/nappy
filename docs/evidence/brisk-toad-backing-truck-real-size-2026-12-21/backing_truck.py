"""Models the truck that backs into a yard at the mail truck's scale and renders it in the game's eight directions.

    blender --background --factory-startup --python backing_truck.py -- --out DIR

Run by Blender, with nothing installed beside it. The people and the houses are 25 pixels a metre and so is the truck:
a unit here is a pixel of the game. Its nose is toward +x and its left side, where the driver sits, at positive y.

It is the heavy box truck of `brisk-toad-blender-backing-truck-2026-12-14` (pull request #2328) modelled anew at this
size and no enlarged picture of it: a red cab that stands over its engine, a gap, a gray-blue ribbed box on a frame,
two axles at the rear on double wheels, rear doors on lock bars and lit reversing lights. The cuts, the lines, the glass
and the camera are the mail truck's (`mail_truck.py`, brisk-toad), the windows, the round bars and the hollows the
fire truck's (`fire_truck.py`, a-larger-fire-truck). All run from their own folders.
"""

import argparse
import itertools
import json
import math
import sys
import types
from pathlib import Path

import bpy

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent


def script(folder, name, called):
    """Another vehicle's script as a module, without its closing call of its own `main()`."""
    path = EVIDENCE / folder / f"{name}.py"
    module = types.ModuleType(called)
    module.__file__ = str(path)
    sys.modules[called] = module
    exec(compile(path.read_text(encoding="utf-8").removesuffix("main()\n"), str(path), "exec"), module.__dict__)
    return module


fire = script("brisk-toad-a-larger-fire-truck-2026-12-21", "fire_truck", "larger_fire_truck")
mail, van, car = fire.mail, fire.van, fire.car
piece, prism, flat, rod, turned, on_side = fire.piece, fire.prism, fire.flat, fire.rod, fire.turned, fire.on_side
METRE, LEFT, RIGHT = 25.0, 1.0, -1.0

# Its measures. The bumper reaches to 88 and the locks of the rear doors to -88: 176 pixels, 7.04 m.
NOSE, TAIL, HALF, CAB_HALF = 88.0, -88.0, 28.0, 26.4
# The cab: its face behind the bumper, its back, its foot, the sill of its windows, its roof.
FACE, CAB, SILL, BELT, ROOF, LEAN = 84.8, 44.0, 17.0, 45.0, 70.0, 3.4
ROOM = (46.0, 81.6, CAB_HALF - 1.6, 30.0, 67.0)  # inside the cab: from, to, half as wide, its floor, its ceiling
WINDOW_UP, WINDOW = (47.4, 63.4), (59.6, 78.0)
DOOR, DOOR_UP = (57.0, 80.4), (28.6, 66.0)
# The box: its two ends, the foot of its rails, its floor, its top.
END, FRONT, LOW, FLOOR, TOP = -87.0, 40.0, 28.0, 31.0, 82.0
POST, RIBS = 3.6, 12
# So far from the tail that all three axles stand clear of a wall that has the last 32 pixels of the truck in it.
AXLES, WHEEL = (57.6, -13.4, -42.0), 12.5
GUARD = WHEEL + 1.7
HOLES = 5
MIRROR = 4.4  # how far a mirror stands out of the cab
LAMPS = ((33.4, 38.6, "tail_lamp"), (40.6, 48.6, "reversing_lamp"), (68.4, 76.4, "reversing_lamp"))
SIDE_LAMP = ((3.0, 9.4), (21.0, 26.6))

# The colors of the first model, which has them from today's drawing (`art/events/lorry*.svg`).
RED, SHEET, FRAME, DECK, STEEL, BLACK = "c4503c", "6b7a8c", "8a97a8", "a8b4c2", "3b3f4a", "221f28"
DARK_RED, SEAM, AMBER, BRIGHT, TANK = "9a3d2f", "55616f", "d99a3a", "c3cad2", "98a2ae"
RUBBER, PLATE, DISC, HOLLOW, RED_LAMP, LIT = "1b191f", "b9b2a4", "5f626a", "17151a", "c4503c", "fff3d2"
LINE = car.LINE_INSIDE

# What the fire truck's cab takes for its own is this one's.
fire.FACE, fire.BELT, fire.ROOF, fire.LEAN, fire.HALF, fire.CAB = FACE, BELT, ROOF, LEAN, CAB_HALF, CAB
fire.ROOM, fire.WINDOW_UP, fire.WINDOWS = ROOM, WINDOW_UP, (WINDOW,)

# (canvas width, canvas height, empty rows under the drawing).
CANVASES = van.headings(side=(180, 104, 0), aslant=(174, 178, 2), end=(68, 184, 2))


def block(name, along, across, up, stuff, root):
    """A block with no lines of its own between two lengths, two distances from the middle and two heights."""
    low, high = zip(*(sorted(pair) for pair in (along, across, up)), strict=True)
    return car.box(name, low, high, flat(stuff) if isinstance(stuff, str) else stuff, root, lined=False)


def beside(name, side, along, out, up, stuff, root):
    """A block on one side, `out` from the middle."""
    return block(name, along, (side * out[0], side * out[1]), up, stuff, root)


def arc(name, x, side, out, radius, stuff, turn, root):
    """Part of a ring round an axle, between two angles in degrees counted from the front over the top."""
    steps, points = 20, []
    for r, y in itertools.product(radius, out):
        for n in range(steps + 1):
            a = math.radians(turn[0] + (turn[1] - turn[0]) * n / steps)
            points.append((x + r * math.cos(a), side * y, WHEEL + r * math.sin(a)))
    row, faces = steps + 1, []
    for a, b in ((0, 1), (2, 3), (0, 2), (1, 3)):
        faces += [(a * row + n, a * row + n + 1, b * row + n + 1, b * row + n) for n in range(steps)]
    faces += [(0, row, 3 * row, 2 * row), (steps, row + steps, 3 * row + steps, 2 * row + steps)]
    return car.add(name, points, faces, stuff, root, lined=False)


# ------------------------------------------------------------------------------------- the cab ---


def cab(root):
    """The cab over its engine: hollow behind its glass, a blunt face that leans back over the windshield, the grille
    and the arch over the front wheel cut into it."""

    def ring(z, inset=0.0):
        return car.plan(fire.face(z) - inset, CAB + inset, CAB_HALF - inset, 2.6, z)

    paint = car.material("cab_red", RED)
    rings = [ring(SILL), ring(BELT), ring(ROOF - 2.0), ring(ROOF, 1.8)]
    skin = car.loft("cabin", rings, paint, root)
    strip = [car.plan(fire.face(z) + 0.1, CAB - 0.1, CAB_HALF + 0.1, 2.6, z) for z in (ROOF - 2.7, ROOF - 2.0)]
    van.unlined(car.loft("eave", strip, flat(LINE), root))
    back, front, half, floor, ceiling = ROOM
    cuts = [car.box("arch_room", (back, -half, floor), (front, half, ceiling), flat(fire.CUT), root, False)]
    low, high = WINDOW_UP
    shield = [(74.0, low), (90.0, low), (90.0, high + 1.6), (74.0, high + 1.6)]
    cuts.append(prism("arch_shield", shield, -23.4, 23.4, flat(fire.CUT), root))
    for side in (LEFT, RIGHT):
        outline = [(WINDOW[0], low), (WINDOW[1], low), (WINDOW[1], high), (WINDOW[0], high)]
        near, far = side * (CAB_HALF - 3.0), side * (CAB_HALF + 3.0)
        cuts.append(prism("arch_window", outline, near, far, flat(fire.CUT), root))
    tire = flat(car.TYRE)
    cuts.append(car.disc("arch", AXLES[0], -HALF - 3.0, HALF + 3.0, WHEEL, GUARD, tire, root))
    for cutter in cuts:
        mail.cut([skin], cutter)
    fire.hollow(skin, (FACE - 2.4, -16.0, 24.0), (FACE + 2.0, 16.0, 38.0), root)
    mail.settled(skin)
    car.disc("well", AXLES[0], 9.0 - HALF, HALF - 9.0, WHEEL + 1.0, WHEEL + 1.4, tire, root, lined=False)


def glass(root):
    """The panes, with a wiper before each half of the windshield and the visor over it on its brackets."""
    clear, (low, high) = mail.one_way(mail.CABIN["floor"]), WINDOW_UP

    def pane(corners, outward):
        made = car.add("pane", corners, [(0, 1, 2, 3)], clear, root, lined=False)
        if made.data.polygons[0].normal.dot(outward) < 0.0:
            made.data.flip_normals()

    def shield(across, up, lift=0.0):
        z = low + (high + 1.6 - low) * up
        return fire.face(z) - 0.9 + lift, across, z

    pane([shield(-23.6, -0.03), shield(23.6, -0.03), shield(23.6, 1.03), shield(-23.6, 1.03)], (1.0, 0.0, 0.0))
    for start, wide in ((-17.0, 5.0), (-9.4, 1.8), (9.0, 3.6)):
        streak = [shield(start, 0.04, 0.15), shield(start + wide, 0.04, 0.15)]
        streak += [shield(start + wide + 7.0, 0.96, 0.15), shield(start + 7.0, 0.96, 0.15)]
        car.add("glint", streak, [(0, 1, 2, 3)], flat(mail.GLINT), root, lined=False)
    for side in (LEFT, RIGHT):
        y, (x0, x1) = side * (CAB_HALF - 0.8), WINDOW
        ends = ((x0 - 0.3, low - 0.3), (x1 + 0.3, low - 0.3), (x1 + 0.3, high + 0.3), (x0 - 0.3, high + 0.3))
        pane([(x, y, z) for x, z in ends], (0.0, side, 0.0))
        y = side * (CAB_HALF - 0.6)
        ends = ((x0 + 2.0, low + 0.6), (x0 + 5.0, low + 0.6), (x0 + 11.0, high - 0.6), (x0 + 8.0, high - 0.6))
        car.add("glint", [(x, y, z) for x, z in ends], [(0, 1, 2, 3)], flat(mail.GLINT), root, lined=False)
        rod(
            "wiper",
            shield(side * 11.0 - 6.0, 0.02, 1.4),
            shield(side * 11.0 + 5.0, 0.44, 1.4),
            0.4,
            flat(BLACK),
            root,
            6,
        )
    x = fire.face(high + 1.6)
    block("visor", (x - 1.0, x + 3.4), (-24.0, 24.0), (high + 1.8, high + 3.2), DARK_RED, root)


def inside(root):
    """Two seats with the engine's cover between them, the dash and the steering wheel."""
    paint, floor = mail.CABIN, ROOM[3]
    block("cover", (48.0, 75.0), (-7.0, 7.0), (floor, floor + 11.0), paint["dash"], root)
    block("dash", (75.6, 80.0), (-24.0, 24.0), (floor, floor + 14.0), paint["dash"], root)
    for y in (-16.0, 16.0):
        block("seat", (55.0, 66.0), (y - 5.0, y + 5.0), (floor, floor + 9.0), paint["seat"], root)
        block("seat", (55.0, 58.0), (y - 5.0, y + 5.0), (floor + 9.0, floor + 28.0), paint["seat"], root)
    middle, ring = (72.4, 16.0, floor + 15.0), []
    for reach in (5.6, 4.3):
        for i in range(24):
            a, b = reach * math.cos(math.tau * i / 24), reach * math.sin(math.tau * i / 24)
            ring.append((middle[0] - 0.75 * b, middle[1] + a, middle[2] + 0.66 * b))
    faces = [(i, (i + 1) % 24, 24 + (i + 1) % 24, 24 + i) for i in range(24)]
    car.add("steering", ring, faces, flat(paint["wheel"]), root, lined=False)


def doors(root):
    """On each side the door over the front of the wheel, its handle and the rails to pull oneself up by, two steps
    ahead of the wheel, the fender, and the mirrors on their arms."""
    bright, dark = car.material("bright", BRIGHT), flat(BLACK)
    for side in (LEFT, RIGHT):
        fire.frame("door", side, DOOR, DOOR_UP, LINE, root)
        on_side("handle", side, (DOOR[0] + 2.0, DOOR[0] + 6.4), (39.6, 41.6), BLACK, root, 0.9, CAB_HALF)
        for x in (DOOR[0] - 3.4, DOOR[1] + 1.6):
            y = side * (CAB_HALF + 1.2)
            rod("rail", (x, y, 34.0), (x, y, 58.0), 0.6, bright, root)
            for z in (34.6, 57.4):
                rod("rail", (x, side * (CAB_HALF - 0.4), z), (x, y, z), 0.5, bright, root)
        # The steps are let into the corner between the wheel and the bumper, a foot's length each.
        for z in (12.4, 21.4):
            beside("step", side, (73.4, 82.4), (CAB_HALF - 6.0, CAB_HALF + 0.5), (z, z + 1.8), BRIGHT, root)
        beside("step_back", side, (73.2, 82.6), (CAB_HALF - 6.6, CAB_HALF + 0.14), (14.2, 27.0), HOLLOW, root)
        out = (CAB_HALF - 0.6, CAB_HALF + 0.9)
        arc("fender", AXLES[0], side, out, (GUARD, GUARD + 1.5), dark, (0, 180), root)
        near, far = CAB_HALF + 1.2, CAB_HALF + MIRROR
        for low, high in ((44.0, 50.4), (51.6, 63.0)):
            beside("mirror", side, (81.0, 83.2), (near, far), (low, high), BLACK, root)
            beside("mirror_glass", side, (80.7, 81.0), (near + 0.4, far - 0.4), (low + 0.8, high - 0.8), BRIGHT, root)
        for z in (45.6, 60.4):
            beside("mirror_arm", side, (79.0, 82.4), (CAB_HALF - 2.0, near + 1.0), (z, z + 1.1), BLACK, root)


def front(root):
    """The grille with its bars, the deep bumper with the lamps set into it and the turn lamps at the corners."""
    block("grille_back", (FACE - 2.4, FACE - 2.2), (-16.0, 16.0), (24.0, 38.0), HOLLOW, root)
    for z in (25.6, 30.2, 34.8):
        block("grille_bar", (FACE - 0.8, FACE + 0.2), (-16.0, 16.0), (z, z + 1.8), FRAME, root)
    steel = car.material("bumper", STEEL)
    van.unlined(car.loft("bumper", [car.plan(NOSE, FACE - 5.0, HALF - 1.2, 2.4, z) for z in (9.4, 21.4)], steel, root))
    block("bumper_slot", (NOSE - 0.4, NOSE + 0.02), (-11.0, 11.0), (11.2, 13.8), HOLLOW, root)
    block("front_plate", (NOSE - 0.4, NOSE + 0.02), (-6.0, 6.0), (15.0, 19.0), PLATE, root)
    for side in (LEFT, RIGHT):
        beside("housing", side, (NOSE - 3.0, NOSE + 0.01), (14.0, 24.4), (12.4, 19.6), BLACK, root)
        beside("headlamp", side, (NOSE - 2.0, NOSE + 0.03), (14.8, 21.0), (13.2, 18.8), mail.HEADLAMP, root)
        beside("blinker", side, (NOSE - 2.0, NOSE + 0.03), (21.6, 23.8), (13.2, 18.8), AMBER, root)
        beside("blinker", side, (FACE - 4.6, FACE + 0.3), (CAB_HALF - 3.8, CAB_HALF + 0.4), (30.0, 34.4), AMBER, root)


def cab_roof(root):
    """A hatch, a bead along each edge and five lamps on its brow; behind the cab the pipe the engine breathes through
    on the left and the exhaust standing up on the right in its shield."""
    paint, dark = car.material("bead", RED), flat(BLACK)
    block("hatch", (54.0, 65.0), (-7.0, 7.0), (ROOF - 0.1, ROOF + 1.2), DARK_RED, root)
    for y in (-18.0, 18.0):
        block("bead", (CAB + 4.0, 74.0), (y - 0.9, y + 0.9), (ROOF - 0.1, ROOF + 0.7), paint, root)
    for y in (-20.0, -6.0, 0.0, 6.0, 20.0):
        block("brow_lamp", (75.4, 78.0), (y - 1.5, y + 1.5), (ROOF - 0.6, ROOF + 1.6), AMBER, root)
    middle = (CAB + FRONT) / 2.0
    rod("intake", (middle, 20.0, 22.0), (middle, 20.0, 74.0), 1.6, dark, root)
    block("intake_head", (middle - 1.8, middle + 3.4), (17.0, 23.0), (73.0, 78.4), dark, root)
    rod("stack", (middle, -21.4, 20.0), (middle, -21.4, 77.0), 1.3, car.material("stack", TANK), root)
    rod("stack_shield", (middle, -21.4, 34.0), (middle, -21.4, 60.0), 1.9, car.material("shield", BRIGHT), root)
    rod("stack_mouth", (middle, -21.4, 77.0), (middle, -21.4, 77.1), 0.9, flat(HOLLOW), root)


# ------------------------------------------------------------------------------------- the box ---


def cargo_box(root):
    """The box: a sheet with ribs 0.37 m apart between its rails and its corner posts, and the bows of its roof."""
    sheet, frame, deck = (
        car.material(name, code) for name, code in (("sheet", SHEET), ("frame", FRAME), ("deck", DECK))
    )
    car.box("body", (END + 1.0, 0.8 - HALF, LOW), (FRONT, HALF - 0.8, TOP - 0.8), sheet, root)
    start, end = END + POST, FRONT - POST
    for side in (LEFT, RIGHT):
        for up in ((LOW - 0.1, FLOOR + 1.2), (TOP - 3.4, TOP)):
            beside("side_rail", side, (END, FRONT + 0.3), (HALF - 1.6, HALF), up, frame, root)
        for x in (END, FRONT + 0.3 - POST):
            beside("post", side, (x, x + POST), (HALF - 3.0, HALF), (LOW, TOP), frame, root)
        for n in range(1, RIBS + 1):
            x = start + (end - start) * n / (RIBS + 1)
            beside("rib", side, (x - 1.0, x + 1.0), (HALF - 1.2, HALF - 0.1), (FLOOR + 1.0, TOP - 3.2), frame, root)
        # The castings the corners are held at.
        for x, z in itertools.product((END - 0.1, FRONT - 2.6), (LOW - 0.2, TOP - 2.9)):
            beside("casting", side, (x, x + 3.0), (HALF - 2.6, HALF + 0.12), (z, z + 3.1), SEAM, root)
    for y in (-14.0, 0.0, 14.0):  # the wall over the cab
        block("rib", (FRONT - 0.4, FRONT + 0.6), (y - 1.0, y + 1.0), (LOW, TOP - 3.0), frame, root)
    block("side_rail", (FRONT - 1.2, FRONT + 0.6), (-HALF, HALF), (TOP - 3.4, TOP), frame, root)
    # The roof lies a little under its rails, with a bow across it 0.8 m from the next.
    block("deck", (END + 1.0, FRONT), (1.5 - HALF, HALF - 1.5), (TOP - 1.6, TOP - 0.5), deck, root)
    for n in range(1, 7):
        x = END + (FRONT - END) * n / 7
        block("bow", (x - 0.9, x + 0.9), (1.7 - HALF, HALF - 1.7), (TOP - 0.7, TOP - 0.2), frame, root)


def rear(root):
    """The end that comes toward her: two doors in their frame, each with two bars that lock it top and bottom, a handle
    on each bar, hinges; and the lamps, which go round the corner so that the side shows them too: the red one, and
    the two lit ones that say it is in reverse."""
    frame, leaf = car.material("portal", FRAME), car.material("leaf", SHEET)
    bright, dark = car.material("lock_bar", BRIGHT), flat(BLACK)
    block("header", (END, END + 3.0), (-HALF, HALF), (TOP - 4.4, TOP), frame, root)
    block("sill", (END, END + 3.0), (-HALF, HALF), (LOW - 0.6, FLOOR + 1.0), frame, root)
    low, high, edge = FLOOR + 1.0, TOP - 4.4, HALF - POST
    for side in (LEFT, RIGHT):
        # The leaf stands a little in from its frame, with the dark of its rubber round it.
        beside("rubber", side, (END + 0.8, END + 1.6), (0.0, edge), (low, high), dark, root)
        beside("leaf", side, (END + 0.5, END + 1.4), (0.6, edge - 0.6), (low + 0.5, high - 0.5), leaf, root)
        for z in (low + 10.6, low + 22.0, low + 33.4):
            beside("leaf_rib", side, (END + 0.2, END + 0.6), (1.2, edge - 1.2), (z, z + 0.9), SEAM, root)
        for y in (5.0, 15.4):
            rod("lock_bar", (END + 0.1, side * y, LOW + 0.4), (END + 0.1, side * y, TOP - 1.2), 0.7, bright, root)
            for z in (LOW + 0.8, low + 6.0, high - 8.0, TOP - 3.0):
                beside("keeper", side, (END - 0.8, END + 0.8), (y - 1.5, y + 1.5), (z, z + 1.8), SEAM, root)
            # A handle where a hand reaches it from the ground, 1.8 m up.
            beside("bar_handle", side, (END - 1.0, END - 0.2), (y - 0.5, y + 6.0), (45.0, 46.6), bright, root)
        for z in (low + 2.4, low + 14.0, low + 26.0, high - 4.4):
            beside("hinge", side, (END - 0.4, END + 0.8), (edge - 2.6, HALF - 0.6), (z, z + 1.9), SEAM, root)
        for z0, z1, name in LAMPS:
            beside("housing", side, (END - 0.6, END + 8.0), (HALF - 5.4, HALF + 0.35), (z0 - 0.9, z1 + 0.9), dark, root)
            code = RED_LAMP if name == "tail_lamp" else LIT
            beside(name, side, (END - 0.9, END + 7.2), (HALF - 4.7, HALF + 0.6), (z0, z1), code, root)


# --------------------------------------------------------------------------- what carries it ---


def chassis(root):
    """The two beams of the frame with the bearers of the box, the engine's dark, the axles and the shaft, the bar
    behind that keeps a car from going under, its two buffers and the flaps of rubber."""
    for side in (LEFT, RIGHT):
        beside("beam", side, (END + 2.0, 78.0), (8.0, 11.0), (18.6, LOW), STEEL, root)
        beside("flap", side, (END + 28.0, END + 28.8), (12.0, HALF - 0.6), (5.0, LOW - 1.0), RUBBER, root)
        beside("bar_arm", side, (END + 3.0, END + 5.4), (12.0, 15.0), (12.0, LOW), STEEL, root)
        beside("buffer", side, (TAIL, END + 1.0), (15.0, 21.0), (LOW - 6.6, LOW - 1.0), RUBBER, root)
        beside("reflector", side, (END + 1.6, END + 2.2), (20.0, 25.0), (12.0, 14.6), RED_LAMP, root)
    for n in range(13):
        x = END + 5.0 + n * 9.8
        block("bearer", (x - 0.9, x + 0.9), (1.6 - HALF, HALF - 1.6), (LOW - 2.6, LOW), STEEL, root)
    block("engine", (CAB - 3.0, 80.0), (-13.0, 13.0), (9.0, 20.0), HOLLOW, root)
    rod("shaft", (CAB, 0.0, 15.0), (AXLES[2], 0.0, WHEEL), 1.6, flat(STEEL), root)
    for x in AXLES:
        rod("axle", (x, 10.0 - HALF, WHEEL), (x, HALF - 10.0, WHEEL), 2.4, flat(STEEL), root)
        rod("gear", (x, -4.4, WHEEL), (x, 4.4, WHEEL), 5.2, flat(STEEL), root, 20)
    block("rear_bar", (END + 2.0, END + 4.6), (-26.4, 26.4), (10.4, 16.2), BLACK, root)
    block("rear_plate", (END + 1.4, END + 2.0), (-6.0, 6.0), (18.6, 22.6), PLATE, root)
    block("plate_holder", (END + 1.8, END + 2.6), (-7.0, 7.0), (16.0, 23.4), BLACK, root)


def between_the_axles(root):
    """What hangs on the frame: on the right the fuel tank with its straps, its cap and a step and the silencer ahead of
    it, on the left the batteries and two tanks of air; and low on either side the lamp that lights the ground along
    the truck when it is in reverse."""
    tank, dark = car.material("tank", TANK), flat(BLACK)
    middle, up, radius = -19.6, 17.0, 7.4
    rod("tank", (11.6, middle, up), (31.4, middle, up), radius, tank, root, 36)
    for x in (15.6, 27.4):
        rod("strap", (x - 0.8, middle, up), (x + 0.8, middle, up), radius + 0.3, flat(SEAM), root, 36)
    rod("tank_cap", (21.5, middle - 3.0, up + 6.2), (21.5, middle - 4.4, up + 8.4), 1.7, dark, root)
    block("silencer", (34.0, 41.6), (-26.0, -14.0), (10.0, 24.0), STEEL, root)
    for z in (12.4, 16.0, 19.6):
        block("silencer_slot", (35.0, 40.6), (-26.2, -25.8), (z, z + 1.4), HOLLOW, root)
    block("batteries", (12.0, 25.0), (14.0, 26.0), (9.6, 21.4), car.material("battery", "4d535f"), root)
    block("battery_lid", (11.6, 25.4), (13.6, 26.4), (21.4, 23.2), SEAM, root)
    for x in (15.0, 21.0):
        block("battery_clip", (x - 0.7, x + 0.7), (26.0, 26.8), (18.4, 22.6), BRIGHT, root)
    for z in (12.6, 20.0):
        rod("air_tank", (28.0, 22.6, z), (41.0, 22.6, z), 3.4, tank, root, 28)
        for x in (31.0, 38.0):
            rod("strap", (x - 0.6, 22.6, z), (x + 0.6, 22.6, z), 3.65, flat(SEAM), root, 28)
    (x0, x1), (z0, z1) = SIDE_LAMP
    for side in (LEFT, RIGHT):
        beside("lamp_arm", side, (x0 + 2.0, x1 - 2.0), (10.0, HALF - 2.0), (z1 - 2.0, LOW), dark, root)
        beside("housing", side, (x0 - 1.0, x1 + 1.0), (HALF - 3.4, HALF + 0.1), (z0 - 1.0, z1 + 1.0), dark, root)
        beside("side_lamp", side, (x0, x1), (HALF - 3.0, HALF + 0.4), (z0, z1), LIT, root)


def wheels(root):
    """A truck's steel wheels: in front one that bulges out, behind two side by side whose disc lies deep inside, with
    five round holes, a ring of nuts and the hub standing out; mudguards over the rear ones."""
    tire, disc, hole, nut = flat(car.TYRE), car.material("hub", DISC), flat(HOLLOW), flat(BRIGHT)
    face = HALF - 0.5
    for x, side in itertools.product(AXLES, (LEFT, RIGHT)):
        ahead, middle = x == AXLES[0], (x, side * face, WHEEL)

        def lathe(name, profile, stuff, middle=middle, side=side):
            turned(name, middle, "y", [(radius, side * out) for radius, out in profile], stuff, root, 48)

        rim = [(8.0, -0.8), (WHEEL - 1.0, 0.0), (WHEEL, -1.0), (WHEEL, -6.4), (WHEEL - 1.0, -7.2), (8.0, -7.2)]
        lathe("wheel", rim, tire)
        if not ahead:
            lathe("wheel.inner", [(radius, out - 8.0) for radius, out in rim], tire)
        edge, deep, seat, cap = (-0.6, -1.4, -0.4, 0.4) if ahead else (-0.8, -3.0, -3.0, 0.2)
        lathe("hub.disc", [(8.2, edge), (7.2, edge), (6.6, deep), (4.2, seat), (0.0, seat)], disc)
        lathe("hub.cap", [(2.4, seat), (2.4, cap), (1.7, cap + 0.3), (0.0, cap + 0.3)], disc)
        for n in range(HOLES):
            a = math.radians(78.0 if ahead else 90.0) + math.tau * n / HOLES
            out = side * (face + (deep + seat) / 2.0)
            at = (x + 5.4 * math.cos(a), WHEEL + 5.4 * math.sin(a))
            car.disc("hub.hole", at[0], out - side * 0.8, out + side * 0.5, at[1], 1.25, hole, root, False, 16)
        for n in range(10):
            a = math.tau * n / 10
            at = (x + 3.3 * math.cos(a), WHEEL + 3.3 * math.sin(a))
            start, end = (side * (face + seat + reach) for reach in (-0.1, 0.5))
            rod("hub.nut", (at[0], start, at[1]), (at[0], end, at[1]), 0.36, nut, root, 6)
    for side in (LEFT, RIGHT):
        for x, turn in zip(AXLES[1:], ((8, 150), (30, 172)), strict=True):
            arc("mudguard", x, side, (12.0, HALF - 0.1), (GUARD, GUARD + 0.8), flat(BLACK), turn, root)


def build():
    """Builds the truck and hands back its root, which carries its heading."""
    bpy.data.collections.new(car.UNLINED)
    root = bpy.data.objects.new("backing_truck", None)
    bpy.context.collection.objects.link(root)
    mail.HIGH = ROOF
    for part in (cab, glass, inside, doors, front, cab_roof, cargo_box, rear, chassis, between_the_axles, wheels):
        part(root)
    return root


def measures():
    """What it covers and how high it is, read off the model in pixels of the game, 25 to a metre."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    spots = [
        (part.name.split(".")[0], vertex.co)
        for part in build().children
        if part.type == "MESH" and not part.name.startswith("arch")
        for vertex in part.data.vertices
    ]

    def reach(axis, names=None, without=()):
        at = [spot[axis] for name, spot in spots if name not in without and (names is None or name in names)]
        return min(at), max(at)

    def span(axis, names=None, without=()):
        low, high = reach(axis, names, without)
        return round(high - low, 1)

    stands_out = ("mirror", "mirror_arm", "mirror_glass")
    return {
        "a metre": METRE,
        "long": span(0),
        "wide over its box": 2 * HALF,
        "wide over its tires": span(1, ("wheel",)),
        "wide, all but its mirrors": span(1, without=stands_out),
        "wide over its mirrors": span(1),
        "high, its box": round(reach(2)[1], 1),
        "high, its cab's roof": ROOF,
        "the box, long": FRONT - END,
        "the room in the box, floor to ceiling": round(TOP - 1.6 - FLOOR, 1),
        "the box's floor over the ground": FLOOR,
        "the way in at the rear, wide and high": [2 * (HALF - POST), round(TOP - 4.4 - FLOOR - 1.0, 1)],
        "the cab's door, wide and high": [round(b - a, 1) for a, b in (DOOR, DOOR_UP)],
        "its two steps and its foot over the ground": [14.2, 23.2, DOOR_UP[0]],
        "the cab inside, high": ROOM[4] - ROOM[3],
        "a wheel, high": 2 * WHEEL,
        "from the tail to the back of the rearmost wheel": round(AXLES[2] - WHEEL - TAIL, 1),
        "from the front axle to the middle of the rear ones": round(AXLES[0] - (AXLES[1] + AXLES[2]) / 2, 1),
    }


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="backing_truck.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--view", action="append", choices=tuple(CANVASES), help="one direction (repeatable; all)")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size it is rendered at (16)")
    parser.add_argument("--blend", type=Path, help="also save the scene as this .blend file")
    options = parser.parse_args(given)
    canvases = {way: CANVASES[way] for way in options.view or CANVASES}
    press = mail.sized()
    car.set_up = mail.lined(car.set_up)
    ways = {way: (way, False) for way in canvases}
    van.police.long_shadows = lambda out: press.shadows(van.police, build, ways, out)
    van.render("backing_truck", build, canvases, options)
    (options.out / "measures.json").write_text(json.dumps(measures(), indent=1) + "\n", encoding="utf-8")


main()
