"""Models a fire truck larger than the mail truck and renders it in the game's eight directions.

    blender --background --factory-startup --python fire_truck.py -- --out DIR

Run by Blender, with nothing installed beside it. A unit here is a pixel of the game and 25 are a metre, as for the
people and the mail truck, so every door, wheel, step and handle is as large as a person needs it. Its nose is toward +x
and its left side, where the driver sits, at positive y.

It is the fire truck the player said yes to (`fire_truck.py` of teal-yak), modelled anew at this size and no enlarged
picture of it: the cab, the pump panel, the lockers, the hose bed, the long ladder and the red bar are its parts, and
the truck is longer by a cab with two doors a side, a third locker and more bars and rungs of the same ladder. The
ladder's rails, the round things and the bars are made by that script, the cuts, the lines and the glass by the mail
truck's (misty-lark); `van.py` (brisk-toad) renders it and `sized.py` (how-big-the-vehicles-are) presses its shadow. All
run from their own folders. `--crew` puts two firefighters in the front seats, and `--step` rolls its wheels on by
a third of the way from one spoke to the next.
"""

import argparse
import itertools
import json
import math
import os
import sys
import types
from pathlib import Path

import bpy
from mathutils import Vector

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


mail = script("brisk-toad-a-mail-truck-2026-12-19", "mail_truck", "mail_truck")
old = script("brisk-toad-fire-truck-real-2026-12-14", "fire_truck", "approved_truck")
van, car = mail.van, mail.car
piece, prism, flat, rod, turned = mail.piece, mail.prism, mail.flat, old.rod, old.turned
METRE, LEFT, RIGHT = 25.0, 1.0, -1.0
# The lamps that are on, from the environment as for the police car (`police_car.py`): the ones of the two rows on the
# cab's front corners by their number, counted as one looks at the truck's front from left to right, `m_left` and
# `m_right` in the middle, `front_left` and `front_right` over the headlamps, `rear_red` and `rear_blue` at the back,
# each the lamps of both sides, or none. The ones that shine are laid over the truck
# (`lilac-lemur-the-larger-trucks-lamps-2026-12-23`). `SIDE_LAMPS` is how many a row has: four, as on a real one, or
# two.
SHINING, SIDES = van.police.SHINING, {LEFT: "left", RIGHT: "right"}
SIDE_LAMPS = int(os.environ.get("SIDE_LAMPS", "4"))
# Where on the truck each lamp stands, by its name and its side, as `lamps` builds them; `seen` has it on the pictures.
PLACES: dict[tuple[str, float], tuple[float, float, float]] = {}
LENS = van.police.LENSES["red"]
# The glass of the lamps at the back while they are dark, which is of the color they shine in.
van.police.LENSES |= {"red glass": LENS, "blue glass": (("2a4a94", "8aa6dc"),) * 2}

# Its measures. The cab's face is behind the bumper, and the box's end before the step at the tail.
NOSE, TAIL, HALF, SILL = 92.5, -92.5, 28.0, 11.0
FACE, CAB, PANEL, END = 86.0, 14.0, -6.0, -90.0  # the cab's front, its end, the pump panel's end, the box's end
BELT, ROOF, DECK, BOX = 39.0, 73.0, 55.0, 58.0  # the cab's white starts, its roof, the panel's top, the box's top
FLOOR = 51.5  # of the open bed in the box
LEAN = 2.0  # how far the windshield leans back
AXLES, WHEEL = (50.0, -40.0, -69.5), 12.5
MIRROR = 3.0  # how far a mirror stands out of the side
FRONT_DOOR, CREW_DOOR, DOOR_UP = (65.0, 83.4), (15.6, 35.6), (15.0, 67.6)
ROOM = (17.0, 82.0, HALF - 1.6, 28.0, 69.0)  # inside the cab: from, to, half as wide, its floor, its ceiling
WINDOW_UP = (43.0, 64.6)
WINDOWS = ((67.4, 81.4), (40.2, 61.4), (18.0, 33.2))  # the front door's, the one over the wheel, the crew door's
LADDER = types.SimpleNamespace(foot=73.6, half=11.0, tall=9.4, inward=1.5, up=0.4, heel=-88.0, tip=69.6, bars=10)
STAND = (-50.0, -78.0)  # the gray box the ladder lies on

RED, DARK_RED, WHITE, LAMP = old.RED, old.DARK_RED, old.WHITE, LENS[False][0]
AMBER, STRIPE, SILVER, SEAM, CHROME = old.AMBER, old.STRIPE, old.SILVER, old.SEAM, old.CHROME
BLACK, STEEL, HOUSING, LINE = mail.BLACK, mail.STEEL, old.HOUSING, car.LINE_INSIDE
SPOKE, RIM, GAP = "73767e", "4f4d56", "131117"  # the muted wheel of busy-koala
SPOKES, STEPS = 5, 3
# What a cut into the cab leaves. `owners()` of `parts.py` tells the parts by pure red, green and blue, and a color of a
# second material that is most blue would go into the picture of the wheels.
CUT = "2a2725"

# (canvas width, canvas height, empty rows under the drawing).
CANVASES = van.headings(side=(188, 96, 0), aslant=(174, 160, 2), end=(66, 180, 2))


def on_side(name, side, along, up, code, root, proud=0.14, half=HALF):
    return mail.on_side(name, side, along, up, code, root, proud, half)


def frame(name, side, along, up, code, root, wide=0.8, proud=0.2):
    """The gap round a door."""
    (x0, x1), (z0, z1) = along, up
    for spot in (((x0, x0 + wide), up), ((x1 - wide, x1), up), (along, (z0, z0 + wide)), (along, (z1 - wide, z1))):
        on_side(name, side, *spot, code, root, proud)


def hollow(skin, low, high, root):
    """Cuts a hollow into a skin, its inside in the skin's own paint."""
    cutter = piece("arch_hollow", low, high, GAP, root)
    cutter.hide_render = True
    opening = skin.modifiers.new("hollow", "BOOLEAN")
    opening.operation, opening.solver, opening.object = "DIFFERENCE", "EXACT", cutter
    opening.material_mode = "INDEX"


def face(z):
    """How far forward the cab's front is at a height."""
    return FACE - LEAN * max(0.0, z - BELT) / (ROOF - 2.0 - BELT)


# ------------------------------------------------------------------------------------- the cab ---


def cab(root):
    """Red below and white above, hollow behind its glass, with the windows and the grille cut into it."""

    def ring(z, inset=0.0):
        return car.plan(face(z) - inset, CAB + inset, HALF - inset, 2.6, z)

    lower = car.loft("body", [ring(SILL), ring(BELT)], car.material("cab_red", RED), root)
    rings = [ring(BELT), ring(ROOF - 2.0), ring(ROOF, 1.8)]
    upper = car.loft("cabin", rings, car.material("cab_white", WHITE), root)
    strip = [car.plan(face(z) + 0.1, CAB - 0.1, HALF + 0.1, 2.6, z) for z in (ROOF - 2.7, ROOF - 2.0)]
    van.unlined(car.loft("eave", strip, flat(LINE), root))
    back, front, half, floor, ceiling = ROOM
    room = car.box("arch_room", (back, -half, floor), (front, half, ceiling), flat(CUT), root, False)
    mail.cut([lower, upper], room)
    low, high = WINDOW_UP
    for side in (LEFT, RIGHT):
        shield = [(78.0, low), (90.0, low), (90.0, high + 1.6), (78.0, high + 1.6)]
        mail.cut([upper], prism("arch_shield", shield, side * 0.9, side * 24.6, flat(CUT), root))
        for x0, x1 in WINDOWS:
            outline = [(x0, low), (x1, low), (x1, high), (x0, high)]
            near, far = side * (HALF - 3.0), side * (HALF + 3.0)
            mail.cut([upper], prism("arch_window", outline, near, far, flat(CUT), root))
    hollow(lower, (FACE - 2.4, -13.6, 18.6), (FACE + 2.0, 13.6, 36.4), root)
    return lower, upper


def glass(root):
    """A pane in each window, dark from inside, and a streak of light on some."""
    low, high = WINDOW_UP
    clear = mail.one_way(mail.CABIN["floor"])

    def pane(corners, outward):
        made = car.add("pane", corners, [(0, 1, 2, 3)], clear, root, lined=False)
        if made.data.polygons[0].normal.dot(outward) < 0.0:
            made.data.flip_normals()

    def shield(across, up, lift=0.0):
        z = low + (high + 1.6 - low) * up
        return face(z) - 0.9 + lift, across, z

    for side in (LEFT, RIGHT):
        pane([shield(side * 0.7, -0.03), shield(side * 24.8, -0.03), shield(side * 24.8, 1.03),
              shield(side * 0.7, 1.03)], (1.0, 0.0, 0.0))  # fmt: skip
        for x0, x1 in WINDOWS:
            y = side * (HALF - 0.8)
            pane([(x0 - 0.3, y, low - 0.3), (x1 + 0.3, y, low - 0.3), (x1 + 0.3, y, high + 0.3),
                  (x0 - 0.3, y, high + 0.3)], (0.0, side, 0.0))  # fmt: skip
            start, y = x0 + 1.6, side * (HALF - 0.6)
            streak = [(start, y, low + 0.6), (start + 2.4, y, low + 0.6), (start + 8.4, y, high - 0.6),
                      (start + 6.0, y, high - 0.6)]  # fmt: skip
            car.add("glint", streak, [(0, 1, 2, 3)], flat(mail.GLINT), root, lined=False)
    for start, wide in ((-21.0, 4.6), (-14.0, 1.8), (6.0, 4.6)):
        streak = [shield(start, 0.04, 0.15), shield(start + wide, 0.04, 0.15), shield(start + wide + 7.0, 0.96, 0.15),
                  shield(start + 7.0, 0.96, 0.15)]  # fmt: skip
        car.add("glint", streak, [(0, 1, 2, 3)], flat(mail.GLINT), root, lined=False)


def inside(root):
    """Two seats in front and four behind them, the engine's cover between them, the dash and the steering wheel."""
    paint, floor = mail.CABIN, ROOM[3]
    piece("cover", (36.0, -7.0, floor), (76.0, 7.0, floor + 11.0), paint["dash"], root)
    piece("dash", (77.0, -25.0, floor), (81.6, 25.0, floor + 14.0), paint["dash"], root)
    for x, spots in ((60.0, (-17.0, 17.0)), (20.0, (-19.0, -7.0, 7.0, 19.0))):
        for y in spots:
            piece("seat", (x, y - 5.0, floor), (x + 11.0, y + 5.0, floor + 9.0), paint["seat"], root)
            piece("seat", (x, y - 5.0, floor + 9.0), (x + 3.0, y + 5.0, floor + 27.0), paint["seat"], root)
    middle, ring = (74.5, 17.0, floor + 15.0), []
    for reach in (5.6, 4.3):
        for i in range(24):
            a, b = reach * math.cos(math.tau * i / 24), reach * math.sin(math.tau * i / 24)
            ring.append((middle[0] - 0.75 * b, middle[1] + a, middle[2] + 0.66 * b))
    faces = [(i, (i + 1) % 24, 24 + (i + 1) % 24, 24 + i) for i in range(24)]
    car.add("steering", ring, faces, flat(paint["wheel"]), root, lined=False)


def crew(root):
    """The driver and an officer in the front seats, in dark coats and red helmets, as dim as the cab."""
    floor = ROOM[3]
    for y in (17.0, -17.0):
        piece("coat", (63.5, y - 6.0, floor + 9.0), (70.0, y + 6.0, floor + 22.0), "4d4a44", root)
        piece("band", (63.3, y - 6.2, floor + 13.0), (70.2, y + 6.2, floor + 14.6), "a99a4e", root)
        for out in (-5.0, 5.0):
            piece("coat", (69.0, y + out - 1.4, floor + 13.0), (74.0, y + out + 1.4, floor + 16.0), "4d4a44", root)
            piece("hand", (74.0, y + out - 1.3, floor + 13.4), (76.0, y + out + 1.3, floor + 16.0), "b08a70", root)
        for code, heights in (
            ("b08a70", ((21.6, 2.6), (24.0, 3.5), (28.6, 3.6))),
            ("8e2f28", ((27.6, 4.9), (28.6, 4.9), (28.7, 4.1), (31.6, 3.4))),
        ):
            rings = [[Vector((67.0 + a, y + b, floor + z)) for a, b in mail.round_field(r, 16)] for z, r in heights]
            van.unlined(car.loft("head", rings, flat(code), root))


def doors(root):
    """On each side two doors with their handles, steps and grab rails, and the mirror."""
    chrome = car.material("chrome", CHROME)
    for side in (LEFT, RIGHT):
        for along in (FRONT_DOOR, CREW_DOOR):
            frame("door", side, along, DOOR_UP, LINE, root)
            piece("step", (along[0] + 1.0, side * (HALF - 6.0), 7.4), (along[1] - 1.0, side * (HALF - 0.2), 9.8), STEEL,
                  root)  # fmt: skip
            piece("hanger", (along[0] + 3.0, side * (HALF - 6.0), 9.8),
                  (along[1] - 3.0, side * (HALF - 3.0), SILL + 1.0), BLACK, root)  # fmt: skip
            # The handle is on the edge that opens: the doors hang on their front edges.
            on_side("handle", side, (along[0] + 2.2, along[0] + 6.4), (35.6, 37.6), CHROME, root, 0.8)
        for x in (37.6, 63.4):
            y = side * (HALF + 1.0)
            rod("rail", (x, y, 40.0), (x, y, 62.0), 0.6, chrome, root)
            for z in (40.6, 61.4):
                rod("rail", (x, side * (HALF - 0.4), z), (x, y, z), 0.5, chrome, root)
        near, far = side * (HALF + 0.7), side * (HALF + MIRROR)
        piece("mirror", (83.4, near, 46.0), (85.2, far, 60.0), BLACK, root)
        piece("mirror_glass", (83.2, near + side * 0.4, 47.0), (83.4, far - side * 0.4, 59.0), STEEL, root)
        for z in (47.4, 57.6):
            piece("mirror_arm", (82.0, side * (HALF - 3.0), z), (84.4, near + side, z + 1.0), BLACK, root)


def front(root):
    """The grille, two lamps a side in a silver housing, and the deep bumper with a hose on it and two red lamps."""
    piece("grille_back", (FACE - 2.4, -13.6, 18.6), (FACE - 2.2, 13.6, 36.4), HOUSING, root)
    for n in range(4):
        z = 20.6 + n * 4.3
        piece("grille_bar", (FACE - 0.6, -13.6, z), (FACE + 0.2, 13.6, z + 2.0), SILVER, root)
    for side in (LEFT, RIGHT):
        piece("housing", (FACE - 1.0, side * 15.2, 19.4), (FACE + 0.4, side * 25.6, 26.0), SILVER, root)
        for y in (17.8, 23.0):
            mail.lamp("headlamp", FACE + 0.4, 1.0, side * y, 22.7, 2.2, old.HEADLAMP, root, STEEL)
        van.corner_lamp(types.SimpleNamespace(nose=FACE, half=HALF - 0.6), root, 1.0, side, (28.0, 31.0), 4.0, 5.0,
                        flat(AMBER))  # fmt: skip
        piece("bumper_lamp", (NOSE - 1.0, side * 18.6, 12.0), (NOSE + 0.1, side * 24.0, 15.4), LAMP, root)
    white, dark = car.material("bumper", SILVER), flat(BLACK)
    rings = [car.plan(NOSE, FACE - 5.0, HALF - 0.4, 2.4, z) for z in (9.4, 17.4)]
    van.unlined(car.loft("bumper", rings, white, root))
    rings = [car.plan(NOSE - 0.8, FACE - 5.0, HALF - 1.2, 2.4, z) for z in (7.4, 9.4)]
    van.unlined(car.loft("bumper_foot", rings, dark, root))
    piece("tray", (FACE + 0.6, -12.0, 17.4), (NOSE - 1.0, 12.0, 17.6), BLACK, root)
    yellow = car.material("bumper_hose", old.YELLOW)
    for x in (FACE + 2.0, FACE + 4.2):
        rod("bumper_hose", (x, -11.0, 18.4), (x, 11.0, 18.4), 1.1, yellow, root)


def corner_lamps(root, side):
    """The row of lamps on a front corner of the cab's roof, on a black foot and set at an angle, its inner end ahead
    and its outer end farther back: red at the outer end, and white and red by turns inward."""
    (x_in, y_in), (x_out, y_out) = (80.0, 13.0), (66.4, 24.8)
    middle, half = ((x_in + x_out) / 2.0, side * (y_in + y_out) / 2.0), math.dist((x_in, y_in), (x_out, y_out)) / 2.0
    turn = math.atan2(side * (y_in - y_out), x_in - x_out)

    def ring(along, long, wide, corner, z):
        """A flat ring `along` the row from its middle, toward its inner end."""
        return [
            (middle[0] + (x + along) * math.cos(turn) - y * math.sin(turn),
             middle[1] + (x + along) * math.sin(turn) + y * math.cos(turn), z)
            for x, y, z in car.plan(long, -long, wide, corner, z)
        ]  # fmt: skip

    foot, top = ROOF - 0.2, ROOF + 1.2
    skin = [ring(0.0, half + 0.5, 3.5, 1.2, z) for z in (foot, top)]
    van.unlined(car.loft("lamp_foot", skin, car.material("lamp_tray", BLACK), root))
    step = 2.0 * half / SIDE_LAMPS
    long = step / 2.0 - 0.3
    for place in range(SIDE_LAMPS):  # from the outer end inward
        number = place + 1 if side == RIGHT else 2 * SIDE_LAMPS - place
        on = str(number) in SHINING
        PLACES[str(number), side] = ring(-half + step * (place + 0.5), 0.0, 0.0, 0.0, top + 2.4)[0]
        glass, light = van.police.LENSES["white" if place % 2 else "red"][on]
        along = -half + step * (place + 0.5)
        skin = [ring(along, long, 3.0, 0.9, top), ring(along, long - 0.4, 2.7, 0.9, top + 3.2),
                ring(along, long - 0.9, 1.7, 0.7, top + 4.4)]  # fmt: skip
        van.unlined(car.loft("lamp_glass", skin, car.material(f"lamp_{number}", glass, flat=on), root))
        wide = 1.2 if on else 0.6
        skin = [ring(along, long - 1.1, wide, 0.4, z) for z in (top + 4.4, top + 4.6)]
        van.unlined(car.loft("lamp_glint", skin, car.material(f"lamp_glint_{number}", light, flat=True), root))


def lamps(root):
    """The lamps: a row on each front corner of the cab's roof, two red ones side by side at the middle of its front
    edge, a red one over the headlamps on each side of the face, and on each rear corner of the box a red one at the
    outside and a blue one beside it."""
    for side in (LEFT, RIGHT):
        corner_lamps(root, side)
        piece("lamp_foot", (74.6, side * 3.7 - 3.3, ROOF - 0.2), (81.0, side * 3.7 + 3.3, ROOF + 1.0), BLACK, root)
        on = f"m_{SIDES[side]}" in SHINING
        PLACES[f"m_{SIDES[side]}", side] = (77.8, side * 3.7, ROOF + 3.0)
        PLACES[f"front_{SIDES[side]}", side] = (FACE + 0.9, side * 18.6, 31.4)
        van.police.lens(f"lamp_m_{SIDES[side]}", "red", (77.8, side * 3.7, ROOF + 1.0), (2.7, 2.7), 4.2, root, 2.2, on)
        on = f"front_{SIDES[side]}" in SHINING
        glass, light = LENS[on]
        mail.lamp("front_lamp", FACE + 0.4, 1.0, side * 18.6, 31.4, 2.4, glass, root, STEEL)
        if on:
            mail.lamp("front_light", FACE + 0.9, 1.0, side * 18.6, 31.4, 1.5, light, root)
        near, far = sorted((side * 17.0, side * 27.6))
        piece("rear_foot", (END + 0.6, near, BOX - 0.4), (END + 6.2, far, BOX + 1.2), BLACK, root)
        for colour, across in (("red", 24.9), ("blue", 19.7)):
            on, spot = f"rear_{colour}" in SHINING, (END + 3.4, side * across, BOX + 1.2)
            PLACES[f"rear_{colour}", side] = (*spot[:2], spot[2] + 2.0)
            van.police.lens(f"rear_{colour}", colour if on else f"{colour} glass", spot, (2.6, 2.4), 4.0, root, 1.0, on)


def roof(root):
    """The raised part beside the ladder over the rear seats, and on it a mat and a
    round fan in a low box on each side; a lamp stands on each rear corner."""
    white, chrome, mat = car.material("roof_white", WHITE), car.material("mast", CHROME), flat(old.MAT)
    for side in (LEFT, RIGHT):
        corners = [
            [(18.0 + inset, side * 12.0, z), (62.0 - inset, side * 12.0, z), (62.0 - inset, side * (25.4 - inset), z),
             (18.0 + inset, side * (25.4 - inset), z)]
            for inset, z in ((0.0, ROOF), (1.8, ROOF + 1.6))
        ]  # fmt: skip
        van.unlined(car.loft("raised", corners, white, root))
        near, far = sorted((side * 13.0, side * 22.4))
        car.box("mat", (45.0, near, ROOF + 1.6), (59.6, far, ROOF + 1.9), mat, root, lined=False)
        car.box("fan_box", (25.0, near, ROOF + 1.6), (39.0, far, ROOF + 4.4), white, root, lined=False)
        rim = [(3.9, 0.0), (3.9, 0.8), (3.0, 0.8), (3.0, 0.2), (0.1, 0.2)]
        turned("fan", (32.0, side * 17.7, ROOF + 4.4), "z", rim, flat(SEAM), root)
        rod("mast", (16.6, side * 24.0, ROOF - 0.4), (16.6, side * 24.0, ROOF + 2.4), 0.7, chrome, root)
        near, far = sorted((side * 21.8, side * 26.2))
        car.box("mast_lamp", (15.4, near, ROOF + 2.0), (17.8, far, ROOF + 4.6), white, root, lined=False)


# ------------------------------------------------------------------------ the panel and the box ---


def panel(root):
    """The silver pump panel, whoever runs the pump standing before it: two large gauges over a row of small ones, five
    levers, two outlets and the large intake, all set into a hollow, with a step under it."""
    silver, chrome, seam, lever = car.material("panel", SILVER), car.material("caps", CHROME), flat(SEAM), flat(HOUSING)
    half = HALF - 0.8
    made = car.box("body", (PANEL, -half, SILL), (CAB, half, DECK), silver, root)
    for side in (LEFT, RIGHT):
        hollow(made, (PANEL + 1.6, side * (half - 1.8), 14.0), (CAB - 1.6, side * (half + 2.0), 52.0), root)
        back = side * (half - 1.8)
        for x in (-0.4, 8.4):
            turned("gauge", (x, back, 46.4), "y", [(3.0, 0.0), (3.0, side * 1.2), (2.4, side * 1.2)], chrome, root)
            car.disc("gauge_face", x, back, back + side * 0.8, 46.4, 2.4, seam, root, lined=False)
        for x in (-1.6, 2.0, 5.6, 9.2):
            car.disc("gauge_small", x + 0.2, back, back + side * 0.7, 38.4, 1.3, seam, root, lined=False)
        for x in (-2.2, 0.9, 4.0, 7.1, 10.2):
            rod("lever", (x, back, 33.4), (x, back + side * 1.8, 31.8), 0.8, lever, root)
        for x in (-0.8, 8.8):
            turned("outlet", (x, back, 25.4), "y", [(2.1, 0.0), (2.1, side * 1.9), (0.1, side * 1.9)], chrome, root)
        dish = [(4.0, 0.0), (4.0, side * 2.0), (2.6, side * 2.0), (2.6, side * 0.8), (0.1, side * 0.8)]
        turned("intake", (4.0, back, 19.0), "y", dish, chrome, root)
        car.disc("intake_mouth", 4.0, back, back + side * 1.0, 19.0, 2.6, seam, root, lined=False)
        piece("pump_step", (PANEL + 1.0, side * (half - 6.0), 8.6), (CAB - 1.0, side * (HALF - 0.2), SILL), STEEL, root)
        for x in (PANEL + 0.1, CAB - 0.9):
            on_side("panel_edge", side, (x, x + 0.8), (SILL, DECK), LINE, root, 0.1, half)
    mail.settled(made)


def box(root):
    """The red box: open above, three lockers with handles on the left, the wooden ladder in its rack on the right, a
    low locker and a leg that folds out before the rear wheels, and black hoses along its edges."""
    red, chrome, dark = car.material("box_red", RED), car.material("fittings", CHROME), car.material("locker", DARK_RED)
    made = car.loft("body", [car.plan(PANEL, END, HALF, 1.6, z) for z in (SILL, BOX)], red, root)
    bed = (END + 3.0, PANEL - 2.4, HALF - 5.6)
    hollow(made, (bed[0], -bed[2], FLOOR), (bed[1], bed[2], BOX + 4.0), root)
    piece("bed", (bed[0], -bed[2], FLOOR - 0.1), (bed[1], bed[2], FLOOR + 0.1), "b64436", root)
    hose = car.material("hose", old.HOSE)
    for side in (LEFT, RIGHT):
        for y in (HALF - 1.7, HALF - 4.4):
            rod("hose", (END + 4.0, side * y, BOX + 1.2), (PANEL - 3.4, side * y, BOX + 1.2), 1.35, hose, root)
            for x in (END + 2.6, PANEL - 4.2):
                rod("coupling", (x, side * y, BOX + 1.2), (x + 1.8, side * y, BOX + 1.2), 1.55, chrome, root)

    def door(side, along, up):
        """A door at the back of a hollow, with its handle."""
        hollow(made, (along[0], side * (HALF - 1.2), up[0]), (along[1], side * (HALF + 2.0), up[1]), root)
        near, far = sorted((side * (HALF - 1.4), side * (HALF - 0.9)))
        car.box("locker_door", (along[0], near, up[0]), (along[1], far, up[1]), dark, root, lined=False)
        x, z = (along[0] + along[1]) / 2, up[0] + 2.0
        near, far = sorted((side * (HALF - 0.9), side * (HALF + 0.1)))
        car.box("handle", (x - 2.0, near, z), (x + 2.0, far, z + 1.4), chrome, root, lined=False)

    for side in (LEFT, RIGHT):
        door(side, (-24.6, -16.0), (13.4, 25.0))
        near, far = sorted((side * (HALF - 0.8), side * (HALF + 0.8)))
        car.box("jack", (-13.6, near, 10.0), (-8.0, far, 25.6), red, root, lined=False)
        car.box("jack_foot", (-14.6, near, 7.0), (-7.0, far, 9.6), chrome, root, lined=False)
    for along in ((-87.4, -62.6), (-60.2, -35.4), (-33.0, -8.6)):
        door(LEFT, along, (37.4, 55.4))
    hollow(made, (-88.0, -HALF - 2.0, 37.4), (-8.0, 2.2 - HALF, 56.0), root)
    wood, back = car.material("wood", old.WOOD), 2.2 - HALF
    piece("rack", (-88.0, back - 0.1, 37.4), (-8.0, back + 0.1, 56.0), HOUSING, root)
    for low in (38.4, 52.6):
        car.box("wood", (-87.0, -HALF - 0.3, low), (-9.0, 0.9 - HALF, low + 2.6), wood, root, lined=False)
    for n in range(9):
        x = -84.6 + n * 9.1
        car.box("wood", (x, -HALF, 40.0), (x + 2.2, 0.7 - HALF, 53.0), wood, root, lined=False)
    tail(root, made)
    return made


def tail(root, made):
    """The end: a silver shutter in a hollow, an amber band with a dark line, the lamps, and a step to stand on."""
    silver = car.material("end_silver", SILVER)
    hollow(made, (END - 2.0, -17.6, 14.6), (END + 2.0, 17.6, 45.0), root)
    piece("end", (END + 1.8, -17.6, 14.6), (END + 2.1, 17.6, 45.0), SEAM, root)
    for n in range(5):
        z = 14.8 + n * 6.1
        car.box("end_slat", (END + 0.6, -17.6, z), (END + 2.0, 17.6, z + 5.0), silver, root, lined=False)
    piece("end_handle", (END + 0.1, -3.4, 17.0), (END + 0.8, 3.4, 18.6), BLACK, root)
    piece("end_band", (END - 0.4, 3.0 - HALF, 47.4), (END + 0.6, HALF - 3.0, 55.0), AMBER, root)
    piece("end_line", (END - 0.6, 3.0 - HALF, 50.2), (END + 0.6, HALF - 3.0, 52.2), DARK_RED, root)
    for side in (LEFT, RIGHT):
        piece("housing_end", (END - 0.3, side * 19.2, 17.0), (END + 0.6, side * 25.6, 35.0), HOUSING, root)
        for z, code in ((31.0, old.TAIL_LAMP), (25.8, AMBER), (20.6, old.TAIL_LAMP)):
            mail.lamp("tail_lamp", END - 0.3, -1.0, side * 22.4, z, 2.2, code, root)
        x, y, chrome = END - 1.2, side * 26.6, car.material("tail_rail", CHROME)
        rod("tail_rail", (x, y, 24.0), (x, y, 44.0), 0.6, chrome, root)
        for z in (24.6, 43.4):
            rod("tail_rail", (END + 0.4, y, z), (x, y, z), 0.5, chrome, root)
    piece("tail_step", (TAIL, 1.0 - HALF, 9.0), (END + 2.0, HALF - 1.0, 12.4), BLACK, root)
    piece("tail_tread", (TAIL + 0.3, 2.0 - HALF, 12.4), (END, HALF - 2.0, 12.7), CHROME, root)


def stripes(root):
    """White between two of amber along both sides, over the wheels' arches."""
    rows = (((27.8, 30.0), AMBER), ((30.0, 33.0), STRIPE), ((33.0, 35.2), AMBER))
    for side, along in itertools.product((LEFT, RIGHT), ((END + 2.4, PANEL - 0.4), (CAB + 0.4, FACE - 4.2))):
        for up, code in rows:
            on_side("stripe", side, along, up, code, root)


def bed(root):
    """In the open bed beside the ladder: on the left a pale hose folded to and fro in four rows, two layers deep, with
    thin walls between the rows; on the right two floodlights and two rolls of hose."""
    canvas, rear, ahead, first, apart = car.material("canvas", "cfc6b2"), END + 7.0, PANEL - 6.0, 12.4, 2.65
    path = [(rear, first)]
    for row in range(3):
        end, out = (ahead, 1.0) if row % 2 == 0 else (rear, -1.0)
        middle = first + (row + 0.5) * apart
        turn = [math.pi * n / 10 for n in range(11)]
        path += [(end + out * apart / 2 * math.sin(a), middle - apart / 2 * math.cos(a)) for a in turn]
    path.append((rear, first + 3 * apart))
    for up in (FLOOR + 1.3, FLOOR + 3.7):
        for (x0, y0), (x1, y1) in itertools.pairwise(path):
            long = math.hypot(x1 - x0, y1 - y0)
            on = [0.2 * (b - a) / long for a, b in ((x0, x1), (y0, y1))]
            rod("canvas", (x0 - on[0], y0 - on[1], up), (x1 + on[0], y1 + on[1], up), 1.15, canvas, root)
    white, yellow, dark = car.material("flood", WHITE), car.material("roll", old.YELLOW), flat(HOUSING)
    for x in (-15.0, -23.0):
        rod("flood_foot", (x, -17.0, FLOOR), (x, -17.0, FLOOR + 5.0), 0.9, dark, root)
        rod("flood", (x, -15.4, FLOOR + 6.0), (x, -19.0, FLOOR + 7.2), 3.0, white, root)
        rod("flood_glass", (x, -19.0, FLOOR + 7.2), (x, -19.3, FLOOR + 7.3), 2.3, flat(old.HEADLAMP), root)
    for x in (-34.0, -44.4):
        ring = [(4.6, 0.0), (4.6, 5.6), (1.8, 5.6), (1.8, 0.4)]
        turned("roll", (x, -17.0, FLOOR), "z", ring, yellow, root)
        turned("roll_middle", (x, -17.0, FLOOR), "z", [(1.8, 0.6), (0.1, 0.6)], dark, root)


def ladder(root):
    """The long ladder on its gray box: three sections in one another, a railing on each side of each, rungs wherever
    the bars of the outer railing meet and half way between, its back end upright and its tip a slope behind the bar of
    lights."""
    rings = [car.plan(*STAND, LADDER.half + 0.4, 3.0, z) for z in (FLOOR, LADDER.foot - 0.2)]
    car.loft("turntable", rings, car.material("stand", SEAM), root)
    old.FOOT, old.TOP = 1.7, 1.4
    lies = old.Lies(LADDER.heel, LADDER.tip, slope=9.0)
    for n, steel in enumerate((old.WHITE_STEEL, old.WHITE_STEEL_INSIDE, old.STEEL)):
        half, top = LADDER.half - n * LADDER.inward, LADDER.foot + LADDER.tall + n * LADDER.up
        section = old.Section(half, 1.2, LADDER.foot, top, lies.heel, lies.tip, 2.0, n == 0)
        paint = [flat(steel), flat(old.WHITE_STEEL_INSIDE)]
        foot = LADDER.foot + 0.1 * n
        piece("ladder_bed", (lies.heel, -half, foot), (lies.tip, half, foot + 0.3), old.BED, root)
        for side in (LEFT, RIGHT):
            meet = old.side_of_ladder(root, section, side, lies, LADDER.bars, paint)
        reach, rung = half - section.thick, car.material("rung", old.WHITE_STEEL_RUNG)
        between = [(a + b) / 2 for a, b in itertools.pairwise(meet)]
        for x in (*meet, *between):
            rod("rung", (x + 1.0, -reach, foot + 1.2), (x + 1.0, reach, foot + 1.2), 0.85, rung, root)


# ---------------------------------------------------------------------------------- the wheels ---


def arches(root, skins):
    tire = flat(car.TYRE)
    for x in AXLES:
        mail.cut(skins, car.disc("arch", x, -HALF - 3.0, HALF + 3.0, WHEEL, WHEEL + 1.7, tire, root))
        car.disc("well", x, 9.0 - HALF, HALF - 9.0, WHEEL + 1.0, WHEEL + 1.5, tire, root, lined=False)


def wheels(root, step):
    """Each a tire with a rim, five muted spokes and a hub standing in it."""
    tire, metal, rim, gap = flat(car.TYRE), flat(SPOKE), flat(RIM), flat(GAP)
    inside, ring, roll = 0.75 * WHEEL, 1.3, math.tau / SPOKES * step / STEPS
    for x, side in itertools.product(AXLES, (LEFT, RIGHT)):
        at, broad = (x, side * (HALF - 0.5), WHEEL), 8.0 if x > 0 else 15.0

        def lathe(name, profile, stuff, at=at, side=side):
            turned(name, at, "y", [(reach, side * out) for reach, out in profile], stuff, root, 48)

        lathe("wheel", [(0.1, -broad), (WHEEL, -broad), (WHEEL, 0.0), (inside, 0.0), (inside, -2.4)], tire)
        lathe("hub", [(inside, -2.2), (0.1, -2.2)], gap)
        lathe("hub", [(inside, 0.1), (inside - ring, 0.1), (inside - ring, -2.0)], rim)
        lathe("hub", [(2.5, -2.0), (2.5, 0.2), (0.1, 0.2)], metal)
        for n in range(SPOKES):
            # Seen with the nose to the right, a wheel that rolls forward turns clockwise.
            angle = math.radians(78.0 if x > 0 else 90.0) + n * math.tau / SPOKES - roll
            c, s = math.cos(angle), math.sin(angle)
            arm = [(0.0, -1.3), (inside - 0.6, -1.7), (inside - 0.6, 1.7), (0.0, 1.3)]
            outline = [(x + a * c - w * s, WHEEL + a * s + w * c) for a, w in arm]
            prism("hub", outline, at[1] - side * 1.6, at[1] - side * 0.1, metal, root)


def build(manned=False, step=0):
    """Builds the truck and hands back its root, which carries its heading."""
    bpy.data.collections.new(car.UNLINED)
    root = bpy.data.objects.new("fire_truck", None)
    bpy.context.collection.objects.link(root)
    mail.HIGH = ROOF
    skins = [*cab(root), box(root)]
    arches(root, skins)
    for skin in skins:
        mail.settled(skin)
    for part in (glass, inside, doors, front, roof, lamps, panel, stripes, bed, ladder):
        part(root)
    if manned:
        crew(root)
    wheels(root, step)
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
        "wide over its box": round(2 * HALF, 1),
        "wide over its tires": span(1, ("wheel",)),
        "wide over its rails and legs": span(1, without=stands_out),
        "wide over its mirrors": span(1),
        "high": round(reach(2)[1], 1),
        "high, its cab's roof": ROOF,
        "high, the lamps on its cab": round(reach(2, ("lamp_glass",))[1], 1),
        "from the front axle to the middle of the rear ones": AXLES[0] - (AXLES[1] + AXLES[2]) / 2,
        "from that middle to the nose, and to the tail": [NOSE - sum(AXLES[1:]) / 2, sum(AXLES[1:]) / 2 - TAIL],
        "the crew's door, wide and high": [round(b - a, 1) for a, b in (CREW_DOOR, DOOR_UP)],
        "the front door, wide and high": [round(b - a, 1) for a, b in (FRONT_DOOR, DOOR_UP)],
        "its step over the ground": 9.8,
        "the cab inside, high": ROOM[4] - ROOM[3],
        "a wheel, high": 2 * WHEEL,
    }


def seen(scene, root, width, height):
    """The middles of the lamps that shine on the picture the camera is aimed for, in its pixels from the left and from
    the top."""
    bpy.context.view_layer.update()
    camera, found = scene.camera.matrix_world.inverted(), {}
    for (lamp, _side), spot in PLACES.items():
        if lamp in SHINING:
            x, y, _z = camera @ (root.matrix_world @ Vector(spot))
            found.setdefault(lamp, []).append([round(x + width / 2.0, 1), round(height / 2.0 - y, 1)])
    return found


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="fire_truck.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--view", action="append", choices=tuple(CANVASES), help="one direction (repeatable; all)")
    parser.add_argument("--crew", action="store_true", help="with two firefighters in the front seats")
    parser.add_argument("--step", type=int, choices=range(STEPS), default=0, help="how far its wheels have rolled (0)")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size it is rendered at (16)")
    parser.add_argument("--blend", type=Path, help="also save the scene as this .blend file")
    options = parser.parse_args(given)
    canvases = {way: CANVASES[way] for way in options.view or CANVASES}
    ways = {way: (way, False) for way in canvases}

    def made():
        return build(options.crew, options.step)

    press = mail.sized()
    car.set_up = mail.lined(car.set_up)
    van.police.long_shadows = lambda out: press.shadows(van.police, made, ways, out)
    aim, spots = car.aim, {}

    def aimed(scene, root, way, scale):
        aim(scene, root, way, scale)
        spots.setdefault(way, seen(scene, root, *canvases[way][1:3]))

    car.aim = aimed
    van.render("fire_truck", made, canvases, options)
    # What tells the lamps apart where several shine in one picture (`cut_lamps.py` of the flashing lamps).
    (options.out / "lamps.json").write_text(json.dumps(spots) + "\n", encoding="utf-8")
    (options.out / "measures.json").write_text(json.dumps(measures(), indent=1) + "\n", encoding="utf-8")


main()
