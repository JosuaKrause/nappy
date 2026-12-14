"""Models the fire truck in Blender and renders it in the game's eight directions, body and wheels apart.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python fire_truck.py -- --out DIR

How a vehicle is rendered, cut into its body and its wheels, lined and shaded, and how its long shadow is pressed, is
`van.py` of the delivery van (brisk-toad), which runs the police car's and the crowd car's scripts from their folders.
Here are the fire truck's measures, its paint and its parts. Nothing of those scripts is copied. `--lamp blue` gives the
bar on the cab the blue of today's lamp.

What the photos of real fire trucks added is in `ADDED`, and each can be left out by itself (`--without`). What was
tried and is not on the truck is in `TRIED` (`--also`). `--bars` is how many slanted bars a side of the ladder has.
"""

import argparse
import itertools
import math
import sys
import types
from dataclasses import dataclass
from pathlib import Path

from mathutils import Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "brisk-toad-blender-delivery-van-2026-12-14"))

import van  # noqa: E402

car = van.car

# Today's measures on the ground, from `art/events/fire_engine*.svg`: 58 long, 26 wide, axles 16 from its middle. Its
# nose is toward +x and its right side at negative y.
NOSE, HALF, AXLE, WHEEL, SILL = 29.0, 13.0, 16.0, 5.6, 2.8
CAB, PANEL = 9.0, 0.0  # where the cab ends, and where the silver panel behind it does
BELT, ROOF, DECK, BOX = 14.6, 26.0, 19.6, 21.0  # the heights of the cab's white, the cab, the panel and the box
FLOOR = BOX - 1.0  # inside the box, which is open above
SIDES = types.SimpleNamespace(nose=NOSE, half=HALF)
PROUD = types.SimpleNamespace(nose=NOSE + 0.15, half=HALF + 0.15)  # for a lamp that stands out of its housing

# Today's red on an upright side and on the roof, its amber, its blue, its gray and its black, and white for the cab.
# An upright side comes out at 0.957 of its paint in the side view.
RED, DARK_RED, WHITE = "cd543f", "a03c2c", "ece8e0"
AMBER, SILVER, SEAM, STEEL, SKIRT = "e8b64a", "b4bcc6", "7c8694", "c3cad2", "221f28"
BED, GLASS, WOOD, HOSE = "454a55", "2f3742", "a0683c", "2b2830"
HEADLAMP, TAIL_LAMP, HOUSING = "f6ead0", "ff6a48", "3a2226"
STEEL_INSIDE, RUNG = "8f98a4", "7c8694"  # the ladder's railings toward the rungs, and the rungs
LAMPS = {"red": "e0301e", "blue": "4a7fc4"}

# The paint of what the photos added. The ladder's whites stand for its steel and for the two grays under it.
WHITE_STEEL, WHITE_STEEL_INSIDE, WHITE_STEEL_RUNG = "eceff2", "9aa3ae", "5d6570"
STRIPE, SHUTTER, SLAT = "efe6d4", "bcc3cb", "98a1ac"
MAT, CHROME, NUT, TUB, LIP, YELLOW = "8b929b", "bac1c9", "6a4a48", "9ca5b0", "d8dde2", "e2b93c"

ADDED = {
    "axles": "two axles at the rear",
    "stripes": "a white stripe between two amber ones",
    "nested": "the ladder in three sections, each lying inside the next",
    "white": "the ladder's rails white",
    "roof": "the raised middle of the cab's roof, with a gray mat and a fan on each side of the ladder",
    "gear": "two floodlights and a yellow roll of hose on each side of the box",
    "hubs": "bright hubs",
    "tail": "an amber band across the silver end",
    "mirrors": "a mirror on each side of the cab",
    "windows": "three windows on each side of the cab, where there were two",
    "doors": "the seams, the handles and the grab rails of the cab's doors",
    "jacks": "the red legs that fold out behind the silver panel",
    "masts": "a white lamp on each rear corner of the cab",
    "bumpers": "a yellow hose and two red lamps on the front bumper, and a bright step at the tail",
    "hoses": "folded hoses on the left of the box, where the lamps and the roll are without them",
}
TRIED = {
    "upright": "a post at the ladder's foot, at the tail, where its railings slope down as they do at the tip",
    "short": "the ladder ending behind the cab, for which a white box with both fans stands on the cab's roof",
    "turned": "the ladder turned round: its tip at the tail, on a turntable behind the cab with a ram and a seat",
    "previous": "the ladder before the photos: one gray section with six bars",
    "closed": "the turned ladder's tip upright, and closed by two posts and two bars",
    "basket": "a cage on the turned ladder's tip, which makes the ladder shorter",
    "shutters": "silver roller shutters on the left side, above the stripes",
    "lamps": "a red lamp on each front corner of the cab's roof",
    "fenders": "a silver edge round each wheel's arch",
    "bars": "the slanted bars of the inner two ladders too",
    "open": "the ladders open between their rungs, with no dark bed",
}

RIGHT, LEFT = -1.0, 1.0
# (canvas width, canvas height, empty rows under the drawing).
CANVASES = van.headings(side=(64, 42, 0), aslant=(66, 62, 2), end=(34, 64, 2))


def flat(name, code):
    return car.material(name, code, flat=True)


def skin(name, front, rear, half, low, high, stuff, root, corner=1.2, lean=0.0):
    """An upright box with cut corners. `lean` is how far its front is set back at the top."""
    return car.loft(
        name,
        [car.plan(front - back, rear, half, corner, z) for z, back in ((low, 0.0), (high, lean))],
        stuff,
        root,
    )


def pocket(body, low, high, root):
    """Cuts a hollow into a body, its inside in the body's own paint. The cutter is named like an arch's, which is never
    shown, and the hollow takes no second paint, since `owners()` of `parts.py` would read one as a part.

    The line tool draws stubs along the edges that a cut leaves in a wall, and a line round each hollow would be as wide
    as the post between two windows. So the lines are those of the body uncut: a twin of it that no camera sees."""
    if "twin" not in body:
        twin = body.copy()
        twin.data = body.data.copy()
        car.bpy.context.collection.objects.link(twin)
        twin.visible_camera = False
        body["twin"] = twin
        van.unlined(body)
    cutter = car.box("arch_pocket", low, high, flat("pocket", BED), root, lined=False)
    opening = body.modifiers.new("pocket", "BOOLEAN")
    opening.operation, opening.solver, opening.object = "DIFFERENCE", "EXACT", cutter
    opening.material_mode = "INDEX"
    cutter.hide_render = True


def rod(name, start, end, radius, stuff, root, sides=14):
    """A round bar from one point to another."""
    start, end = Vector(start), Vector(end)
    along = (end - start).normalized()
    across = along.orthogonal().normalized()
    other = along.cross(across)
    rim = [
        across * (radius * math.cos(math.tau * n / sides)) + other * (radius * math.sin(math.tau * n / sides))
        for n in range(sides)
    ]
    faces = [(n, (n + 1) % sides, sides + (n + 1) % sides, sides + n) for n in range(sides)]
    faces += [tuple(range(sides)), tuple(range(sides, 2 * sides))]
    return car.add(name, [start + v for v in rim] + [end + v for v in rim], faces, stuff, root, lined=False)


def turned(name, middle, axis, profile, stuff, root, sides=28):
    """A thing made on a lathe about an axis, "y" across the truck or "z" upright: `profile` is (radius, along the axis)
    from one end to the other."""
    x, y, z = middle
    points = []
    for radius, along in profile:
        for n in range(sides):
            a, b = radius * math.cos(math.tau * n / sides), radius * math.sin(math.tau * n / sides)
            points.append((x + a, y + along, z + b) if axis == "y" else (x + a, y + b, z + along))
    faces = [
        (r * sides + n, r * sides + (n + 1) % sides, (r + 1) * sides + (n + 1) % sides, (r + 1) * sides + n)
        for r in range(len(profile) - 1)
        for n in range(sides)
    ]
    return car.add(name, points, faces, stuff, root, lined=False)


def axles(added):
    """Where the axles stand: today's two, or the rear one as a pair about the same spot."""
    return (AXLE, PAIR[0], PAIR[1]) if "axles" in added else (AXLE, -AXLE)


def arches(body, root, tire, added):
    """Cuts the wheels' arches through the body, dark inside, as the van's are."""
    for x in axles(added):
        arch = car.disc("arch", x, -HALF - 2.0, HALF + 2.0, WHEEL, WHEEL + 0.7, tire, root)
        opening = body.modifiers.new("arch", "BOOLEAN")
        opening.operation, opening.solver, opening.object = "DIFFERENCE", "EXACT", arch
        opening.material_mode = "TRANSFER"
        arch.hide_render = True


def fenders(root, added):
    """A thin silver edge round the upper half of each arch."""
    silver, low, high = flat("fender", CHROME), WHEEL + 0.6, WHEEL + 1.5
    for x, side in itertools.product(axles(added), (LEFT, RIGHT)):
        turns = [math.pi * n / 16 for n in range(17)]
        rim = [(x + r * math.cos(t), side * (HALF + 0.05), WHEEL + r * math.sin(t)) for r in (low, high) for t in turns]
        faces = [(n, n + 1, 18 + n, 17 + n) for n in range(16)]
        car.add("fender", rim, faces, silver, root, lined=False)


def wheels(root, tire, added):
    """Each a tire, and in it a dished rim with a cap in its middle."""
    bright = "hubs" in added
    rim, cap = car.material("hub", CHROME if bright else car.HUB), flat("nut", NUT if bright else car.HUB)
    for x in axles(added):
        car.disc("well", x, 3.6 - HALF, HALF - 3.6, WHEEL, WHEEL + 0.6, tire, root, lined=False)
        for side in (LEFT, RIGHT):
            middle, out = (x, side * HALF, WHEEL), 0.9
            tread = [(WHEEL, -3.6), (WHEEL, out), (2.5, out), (2.5, out - 0.9), (0.1, out - 0.9)]
            dish = [(2.6, out + 0.05), (2.2, out + 0.05), (1.7, out - 0.8), (1.0, out - 0.8), (1.0, out), (0.1, out)]
            turned("wheel", middle, "y", [(radius, side * along) for radius, along in tread], tire, root)
            turned("hub", middle, "y", [(radius, side * along) for radius, along in dish], rim, root)
            car.disc("hub", x, side * (HALF + out), side * (HALF + out + 0.1), WHEEL, 0.85, cap, root, lined=False)
            for n in range(8):
                turn = math.tau * n / 8
                at = (x + 1.35 * math.cos(turn), WHEEL + 1.35 * math.sin(turn))
                start, end = ((at[0], side * (HALF + reach), at[1]) for reach in (out - 0.8, out - 0.4))
                rod("hub_nut", start, end, 0.2, cap, root, sides=6)


def cab(root, lamp, added):
    """Red below and white above, with a split windshield and windows set into it, the grille, the lamps and the bar."""
    white, red = car.material("white", WHITE), car.material("cab_red", RED)
    glass, silver, skirt = flat("glass", GLASS), car.material("silver", SILVER), flat("skirt", SKIRT)
    dark, chrome = flat("grille_dark", HOUSING), car.material("chrome", CHROME)
    lower = skin("body", NOSE, CAB, HALF, SILL, BELT, red, root, corner=1.6)
    upper = skin("cabin", NOSE, CAB, HALF, BELT, ROOF, white, root, corner=1.6, lean=1.2)
    low, high = BELT + 1.2, ROOF - 2.4
    sides = ((21.4, 26.4), (17.9, 20.1), (11.0, 16.6)) if "windows" in added else ((19.6, 26.4), (11.2, 17.4))
    for side in (LEFT, RIGHT):
        near, far = sorted((side * 0.9, side * (HALF - 2.2)))
        pocket(upper, (NOSE - 2.0, near, low), (NOSE + 1.0, far, high), root)
        car.box("windshield", (NOSE - 2.1, near, low), (NOSE - 1.9, far, high), glass, root, lined=False)
        for x0, x1 in sides:
            near, far = sorted((side * (HALF - 0.6), side * (HALF + 1.0)))
            pocket(upper, (x0, near, low), (x1, far, high), root)
            near, far = sorted((side * (HALF - 0.7), side * (HALF - 0.5)))
            car.box("door_window", (x0, near, low), (x1, far, high), glass, root, lined=False)
        van.corner_lamp(SIDES, root, 1.0, side, (5.6, 8.8), 1.2, 4.0, flat("headlamp", HEADLAMP))
        if "doors" in added:
            for x in (sides[0][0] - 0.75, 10.1):
                van.on_side(
                    SIDES, root, "door_seam", side, (x, x + 0.4), (SILL + 2.0, 10.4), flat("red_seam", DARK_RED)
                )
                van.on_side(
                    SIDES, root, "door_seam", side, (x, x + 0.4), (BELT, ROOF - 1.4), flat("white_seam", "b4aea6")
                )
            for x in (sides[0][0] + 0.4, sides[-1][1] - 1.8):
                van.on_side(SIDES, root, "handle", side, (x, x + 1.3), (9.4, 10.0), chrome, proud=0.4)
            y = side * (HALF + 0.7)
            rod("grab_rail", (9.6, y, 5.0), (9.6, y, 20.0), 0.3, chrome, root)
        if "mirrors" in added:
            near, far = sorted((side * (HALF + 0.9), side * (HALF + 2.3)))
            rod("mirror_arm", (27.4, side * (HALF - 0.6), 22.6), (27.8, side * (HALF + 1.6), 22.2), 0.3, chrome, root)
            car.box("mirror", (27.2, near, 17.6), (28.2, far, 22.2), skirt, root, lined=False)
            car.box("mirror_glass", (27.0, near + 0.2, 18.0), (27.2, far - 0.2, 21.8), chrome, root, lined=False)
        if "masts" in added:
            rod("mast", (10.2, side * 11.0, ROOF), (10.2, side * 11.0, ROOF + 1.4), 0.4, chrome, root)
            near, far = sorted((side * 10.1, side * 11.9))
            car.box("mast_lamp", (9.6, near, ROOF + 1.2), (10.8, far, ROOF + 2.2), white, root, lined=False)
    pocket(lower, (NOSE - 0.9, -6.6, 5.4), (NOSE + 1.0, 6.6, 12.2), root)
    car.box("grille_back", (NOSE - 1.0, -6.6, 5.4), (NOSE - 0.8, 6.6, 12.2), dark, root, lined=False)
    for z in (5.4, 7.2, 9.0, 10.8):
        car.box("grille_bar", (NOSE - 0.8, -6.6, z), (NOSE + 0.1, 6.6, z + 1.3), silver, root, lined=False)
    car.box("bumper", (NOSE - 2.0, -HALF, SILL), (NOSE + 0.2, HALF, SILL + 2.4), skirt, root, lined=False)
    car.box("lamp_foot", (20.2, -10.6, ROOF), (25.4, 10.6, ROOF + 0.6), skirt, root, lined=False)
    car.box("lamp_bar", (20.6, -10.2, ROOF + 0.6), (25.0, 10.2, ROOF + 3.0), lamp, root, lined=False)
    if "bumpers" in added:
        rod(
            "bumper_hose",
            (NOSE - 0.4, -4.6, 5.7),
            (NOSE - 0.4, 4.6, 5.7),
            0.6,
            car.material("bumper_hose", YELLOW),
            root,
        )
        for side in (LEFT, RIGHT):
            near, far = sorted((side * 8.6, side * 11.4))
            car.box("bumper_lamp", (NOSE - 1.0, near, 3.4), (NOSE + 0.2, far, 4.8), lamp, root, lined=False)
    if "lamps" in added:
        for side in (LEFT, RIGHT):
            near, far = sorted((side * 8.4, side * 11.6))
            car.box("corner_lamp", (26.0, near, ROOF), (27.9, far, ROOF + 1.6), lamp, root, lined=False)
    if "roof" in added:
        roof(root, white, bool({"short", "turned"} & added))
    return lower


def roof(root, white, clear):
    """The middle of the cab's roof, raised over the rear seats with sloping shoulders. The ladder lies over it, between
    a gray mat and a round fan in a low white box on each side. Where a shorter ladder leaves the roof `clear`, one
    larger box stands in the middle with both fans."""
    mat, dark = flat("mat", MAT), flat("fan", SEAM)
    top = ROOF + (1.3 if clear else 1.0)
    raised = [car.plan(19.4, 9.6, half, 1.0, z) for half, z in ((12.2, ROOF), (11.0, top))]
    van.unlined(car.loft("raised", raised, white, root))
    if clear:
        car.box("roof_box", (11.2, -5.0, top), (18.0, 5.0, top + 1.8), white, root)
    for side in (LEFT, RIGHT):
        near, far = sorted((side * 6.4, side * 10.6))
        car.box("mat", (10.6 if clear else 14.8, near, top), (18.4, far, top + 0.15), mat, root, lined=False)
        if not clear:
            car.box("fan_box", (10.4, near, top), (14.4, far, top + 0.8), white, root, lined=False)
        middle = (14.6, side * 2.7, top + 1.8) if clear else (12.4, side * 8.5, top + 0.8)
        rim = [(1.6, 0.0), (1.6, 0.5), (1.2, 0.5), (1.2, 0.1), (0.1, 0.1)]
        turned("fan", middle, "z", rim, dark, root)


def panel(root):
    """The silver pump panel between the cab and the box: two gauges over a row of levers over a capped intake, all set
    into a hollow of the panel, with a step under it."""
    silver, seam, chrome = car.material("panel", SILVER), flat("dials", SEAM), car.material("caps", CHROME)
    lever = flat("lever", HOUSING)
    made = car.box("pump", (PANEL, 0.5 - HALF, SILL), (CAB, HALF - 0.5, DECK), silver, root)
    for side in (LEFT, RIGHT):
        near, far = sorted((side * (HALF - 1.3), side * (HALF + 1.0)))
        pocket(made, (PANEL + 1.0, near, 5.0), (CAB - 1.0, far, 18.0), root)
        back = side * (HALF - 1.3)
        for x in (2.9, 6.1):
            turned("gauge", (x, back, 15.4), "y", [(1.3, 0.0), (1.3, side * 0.7), (1.0, side * 0.7)], chrome, root)
            car.disc("gauge_face", x, back, back + side * 0.5, 15.4, 1.0, seam, root, lined=False)
        for x in (2.4, 4.1, 5.8):
            rod("lever", (x + 0.4, back, 11.8), (x + 0.4, back + side * 1.0, 11.2), 0.4, lever, root)
        turned(
            "intake",
            (4.5, back, 7.8),
            "y",
            [(1.9, 0.0), (1.9, side * 1.4), (1.2, side * 1.4), (1.2, side * 0.6), (0.1, side * 0.6)],
            chrome,
            root,
        )
        car.disc("intake_mouth", 4.5, back, back + side * 0.8, 7.8, 1.2, seam, root, lined=False)
        near, far = sorted((side * (HALF - 1.6), side * (HALF + 0.3)))
        car.box("step", (PANEL + 0.2, near, SILL), (CAB - 0.2, far, SILL + 0.8), seam, root, lined=False)


def ladder_on_the_side(root):
    """The wooden ladder hangs on edge in a dark rack on the right, its rails and rungs standing clear of the back."""
    wood, back = car.material("wood", WOOD), -(HALF - 1.0)
    car.box("rack", (-27.6, back - 0.1, 15.4), (-1.2, back, 20.9), flat("rack", HOUSING), root, lined=False)
    for low, high in ((15.8, 17.0), (19.95, 20.95)):
        car.box("wood", (-27.6, -HALF - 0.3, low), (-1.2, -HALF + 0.1, high), wood, root, lined=False)
    for n in range(7):
        x = -27.6 + n * 4.15
        car.box("wood", (x, -HALF - 0.2, 15.8), (x + 1.5, -HALF + 0.1, 20.9), wood, root, lined=False)


def box(root, added):
    """The red box behind: open above, with a black hose lying along each edge, the doors of its lockers set into its
    sides, the wooden ladder on its right and a silver shutter in its end."""
    red, dark, chrome = car.material("box_red", RED), car.material("door", DARK_RED), car.material("fittings", CHROME)
    made = skin("body", PANEL, -NOSE, HALF, SILL, BOX, red, root)
    pocket(made, (1.6 - NOSE, 3.0 - HALF, FLOOR), (PANEL - 0.8, HALF - 3.0, BOX + 1.0), root)
    low, high = (1.6 - NOSE, 3.0 - HALF, FLOOR - 0.1), (PANEL - 0.8, HALF - 3.0, FLOOR + 0.05)
    car.box("bed", low, high, flat("bed", "b64436"), root, lined=False)
    hose = car.material("hose", HOSE)
    for side in (LEFT, RIGHT):
        for y in (HALF - 0.9, HALF - 2.3):
            rod("hose", (2.2 - NOSE, side * y, BOX + 0.6), (PANEL - 1.6, side * y, BOX + 0.6), 0.75, hose, root)
            for x in (1.8 - NOSE, PANEL - 2.0):
                rod("coupling", (x, side * y, BOX + 0.6), (x + 0.9, side * y, BOX + 0.6), 0.85, chrome, root)

    def door(side, along, up, paint, handle=True):
        """A door at the back of a hollow, with its handle."""
        deep, out = side * (HALF - 0.6), side * (HALF + 1.0)
        near, far = sorted((deep, out))
        pocket(made, (along[0], near, up[0]), (along[1], far, up[1]), root)
        near, far = sorted((deep, side * (HALF - 0.5)))
        car.box("locker", (along[0], near, up[0]), (along[1], far, up[1]), paint, root, lined=False)
        if handle:
            x, z = (along[0] + along[1]) / 2, up[0] + 0.9
            near, far = sorted((side * (HALF - 0.5), side * (HALF - 0.1)))
            car.box("handle", (x - 1.0, near, z), (x + 1.0, far, z + 0.7), chrome, root, lined=False)

    for side in (LEFT, RIGHT):
        along = (-3.4 if "axles" in added else -9.0, -1.0)
        if "jacks" in added:
            near, far = sorted((side * (HALF - 0.4), side * (HALF + 0.5)))
            car.box("jack", (along[0] + 0.2, near, 3.4), (along[1] - 0.1, far, 10.2), red, root, lined=False)
            car.box("jack_foot", (along[0] - 0.1, near, 2.4), (along[1] + 0.2, far, 3.6), chrome, root, lined=False)
        else:
            door(side, along, (4.6, 10.2 if "stripes" in added else 11.2), dark, handle=False)
    for along in ((-27.0, -15.4), (-13.4, -1.8)):
        if "shutters" in added:
            door(LEFT, along, (15.6, 19.8), car.material("shutter", SHUTTER))
            for z in (16.4, 17.6, 18.8):
                van.on_side(SIDES, root, "slat", LEFT, along, (z, z + 0.5), flat("slat", SLAT), proud=-0.3)
        else:
            door(LEFT, along, (15.4, 19.4), dark)
    pocket(made, (-27.8, -HALF - 1.0, 15.4), (-1.0, 1.0 - HALF, 20.9), root)
    ladder_on_the_side(root)
    # The end: a silver shutter of slats in a red frame, with the brake lamps in dark housings outside it.
    silver, seam = car.material("end_silver", SILVER), flat("end_seam", SEAM)
    pocket(made, (-NOSE - 1.0, 5.0 - HALF, 5.6), (0.9 - NOSE, HALF - 5.0, 18.0), root)
    car.box("end", (0.8 - NOSE, 5.0 - HALF, 5.6), (1.0 - NOSE, HALF - 5.0, 18.0), seam, root, lined=False)
    for n in range(5):
        z = 5.6 + n * 2.5
        car.box("end_slat", (0.1 - NOSE, 5.0 - HALF, z), (0.9 - NOSE, HALF - 5.0, z + 1.8), silver, root, lined=False)
    if "tail" in added:
        low, high = (-NOSE - 0.3, 3.0 - HALF, 15.0), (-NOSE + 0.8, HALF - 3.0, 18.6)
        car.box("end_band", low, high, flat("amber_end", AMBER), root, lined=False)
        low, high = (-NOSE - 0.4, 3.0 - HALF, 16.3), (-NOSE, HALF - 3.0, 17.3)
        car.box("end_line", low, high, flat("end_line", DARK_RED), root, lined=False)
    for side in (LEFT, RIGHT):
        van.corner_lamp(SIDES, root, -1.0, side, (5.8, 11.4), 1.4, 4.0, flat("housing", HOUSING))
        van.corner_lamp(PROUD, root, -1.0, side, (6.8, 10.4), 1.4, 3.6, flat("tail_lamp", TAIL_LAMP))
    car.box(
        "bumper", (-NOSE - 0.2, -HALF, SILL), (2.0 - NOSE, HALF, SILL + 2.4), flat("skirt", SKIRT), root, lined=False
    )
    if "bumpers" in added:
        low, high = (-NOSE - 0.4, 1.6 - HALF, SILL + 2.4), (1.0 - NOSE, HALF - 1.6, SILL + 2.9)
        car.box("tail_step", low, high, chrome, root, lined=False)
    return made


def gear(root, sides, turned_round):
    """What lies on the box beside the ladder: two floodlights on their feet, and a roll of yellow hose, in front of the
    ladder's stand. With the ladder `turned_round` the box has no stand, and they lie further apart."""
    white, yellow, dark = car.material("flood", WHITE), car.material("roll", YELLOW), flat("gear_dark", HOUSING)
    floor, lamps, coil = FLOOR, (-2.8, -6.6), -10.6
    if turned_round:
        lamps, coil = (-8.6, -13.0), -18.6
    for side in sides:
        y = side * 7.6
        for x in lamps:
            rod("flood_foot", (x, y, floor), (x, y, floor + 2.0), 0.5, dark, root)
            rod("flood", (x, y - side * 0.9, floor + 2.6), (x, y + side * 1.1, floor + 3.2), 1.5, white, root)
            rod(
                "flood_glass",
                (x, y + side * 1.1, floor + 3.2),
                (x, y + side * 1.2, floor + 3.2),
                1.1,
                flat("lit", HEADLAMP),
                root,
            )
        turned("roll", (coil, y, floor), "z", [(2.3, 0.0), (2.3, 1.9), (0.9, 1.9), (0.9, 0.2)], yellow, root)
        turned("roll_middle", (coil, y, floor), "z", [(0.9, 0.3), (0.1, 0.3)], dark, root)


def folded_hoses(root, side):
    """One pale hose folded to and fro in the open bed, in three rows with a bend from each to the next, and thin walls
    between the rows that stop short of the bends."""
    canvas, wall = car.material("canvas", "cfc6b2"), flat("wall", SEAM)
    rear, front, first, apart, up = -25.4, -5.8, 6.4, 1.5, FLOOR + 0.6
    path = [(rear, first)]
    for row, (end, ahead) in enumerate(((front, 1.0), (rear, -1.0))):
        turn = [math.pi * n / 10 for n in range(11)]
        middle = first + (row + 0.5) * apart
        path += [(end + ahead * apart / 2 * math.sin(a), middle - apart / 2 * math.cos(a)) for a in turn]
    path.append((front, first + 2 * apart))
    for (x0, y0), (x1, y1) in itertools.pairwise(path):
        long = math.hypot(x1 - x0, y1 - y0)
        on = [0.12 * (b - a) / long for a, b in ((x0, x1), (y0, y1))]  # each length reaches a little into the next
        rod("canvas", (x0 - on[0], side * (y0 - on[1]), up), (x1 + on[0], side * (y1 + on[1]), up), 0.6, canvas, root)
    for row, (low, high) in enumerate(((rear - 1.2, front), (rear, front + 1.2), (rear - 1.2, front + 1.2))):
        y = side * (first + (row + 0.5) * apart)
        car.box("wall", (low, y - 0.1, FLOOR), (high, y + 0.1, FLOOR + 1.4), wall, root, lined=False)


@dataclass(frozen=True)
class Lies:
    """How the long ladder lies: its heel and its tip, the slanted bars of a side, how long the slope is in which each
    top rail comes down at its tip, how much further out each section ends than the one round it, and how long the slope
    is at the heel, where a post stands when there is none."""

    heel: float
    tip: float
    bars: int = 6
    slope: float = 5.0
    out: float = 0.0
    rise: float = 0.0


@dataclass(frozen=True)
class Section:
    """One ladder of those that lie in one another: half its width, how thick its railings are, its foot and its top,
    its ends along the truck, from the heel to the tip, how wide a bar is, and whether its bars and its foot are
    drawn."""

    half: float
    thick: float
    foot: float
    top: float
    heel: float
    tip: float
    bar: float
    barred: bool


PAIR = (-9.8, -21.4)  # the rear axles, when there are two
LYING, WIDE, TALL = ROOF + 1.1, 5.25, 6.2  # the ladder's underside, half its width and the height of its railings
FORWARD = Lies(-27.8, 18.5, 7, rise=5.0)  # from the tail over the cab to just behind the bar of lights
UPRIGHT = Lies(-27.8, 18.5, 8)  # the same, with a post at its foot
SHORT = Lies(-27.8, 8.5)  # its tip just behind the cab
BACKWARD = Lies(8.5, -27.8)  # the same, turned round
PREVIOUS = Lies(-27.6, 17.6)  # the ladder before the photos
CLOSED = Lies(8.5, -27.8, slope=0.0, out=1.0)  # turned round, with its railings at full height to the tip
CAGED = Lies(8.5, -21.8, slope=0.0, out=1.0)  # the same, with room for a cage at its tip
FOOT, TOP, BAR = 1.0, 0.7, 1.5  # how high a railing's rail is at its foot and at its top, and a bar's width
STEP = types.SimpleNamespace(inward=0.8, up=0.6)  # from one section to the one inside it


def slab(outline, near, far, root, outside, inside):
    """An upright plate along the ladder, its outline as (along, up): light, and darker on the face at `near`, toward
    the rungs. That face is what shows of the railing behind, so the two sides do not run together. It is an object of
    its own, since a vehicle is cut into body and wheels by each object's first material (`owners()` of `parts.py`)."""
    count = len(outline)
    points = [(x, y, z) for y in (near, far) for x, z in outline]
    inner, outer = tuple(range(count)), tuple(range(count, 2 * count))
    edges = [(i, (i + 1) % count, count + (i + 1) % count, count + i) for i in range(count)]
    car.add("rail", points, [outer, *edges], outside, root, lined=False)
    car.add("rail_inside", points[:count], [inner], inside, root, lined=False)


def side_of_ladder(root, section, side, lies, bars, paint):
    """A rail along the foot, one along the top that comes down over the slope at the tip, a post at the heel or a slope
    there too, and the bars between them, down and up in turn. Hands back where the bars meet the rails."""
    near, far, foot, top = side * (section.half - section.thick), side * section.half, section.foot, section.top
    ahead, long = math.copysign(1.0, section.tip - section.heel), abs(section.tip - section.heel)
    width, bend, rise = section.bar, long - lies.slope, lies.rise

    def plate(outline):
        slab([(section.heel + ahead * along, up) for along, up in outline], near, far, root, *paint)

    if section.barred:
        plate([(0.0, foot), (long, foot), (long, foot + FOOT), (0.0, foot + FOOT)])
    over = [(rise, top - TOP), (bend, top - TOP), (bend, top), (rise, top)]
    if rise:
        over += [(0.0, foot + FOOT), (0.0, foot)]
    if lies.slope:
        over[2:2] = [(long, foot), (long, foot + FOOT)]
    plate(over)
    if not rise:
        plate([(0.0, foot), (width, foot), (width, top), (0.0, top)])
    bay = (bend - rise - width) / bars
    meet = [rise + width / 2 + n * bay for n in range(bars + 1)]
    for n, (x0, x1) in enumerate(itertools.pairwise(meet)):
        z0, z1 = (foot, top) if (bars - n) % 2 else (top, foot)  # the last one always goes up to the slope at the tip
        if section.barred:
            plate([(x0, z0), (x0 + width, z0), (x1 + width, z1), (x1, z1)])
    return [section.heel + ahead * at for at in meet]


def sections(lies, bar, count, barred):
    """The ladders from the outer one inward. Each is narrower than the one round it and has its top rail a little
    higher. Only the outer one's bars and foot are drawn, unless all are to be `barred`."""
    ahead = math.copysign(1.0, lies.tip - lies.heel)
    return [
        Section(
            WIDE - n * STEP.inward,
            1.0 if count == 1 else 0.7,
            LYING,
            LYING + TALL + n * STEP.up,
            lies.heel,
            lies.tip - ahead * (count - 1 - n) * lies.out,
            bar,
            n == 0 or barred,
        )
        for n in range(count)
    ]


def ladder(root, added, bars):
    """The long ladder lying on its stand: the bed, a railing along each side of each section, and a rung wherever the
    bars of the railings meet, so that the rungs do not cross the gaps between them. The previous one
    has square rungs."""
    previous, back = "previous" in added, "turned" in added
    behind = CAGED if "basket" in added else CLOSED if "closed" in added else BACKWARD
    ahead_of = SHORT if "short" in added else UPRIGHT if "upright" in added else FORWARD
    lies = PREVIOUS if previous else behind if back else ahead_of
    if back:
        turntable(root)
    else:
        rings = [car.plan(-13.0, -24.0, 5.4, 2.2, z) for z in (FLOOR, LYING - 0.2)]
        car.loft("turntable", rings, flat("turntable", SEAM), root)
    white = "white" in added and not previous
    steel, inside = (WHITE_STEEL, WHITE_STEEL_INSIDE) if white else (STEEL, STEEL_INSIDE)
    made = sections(lies, BAR if previous else 1.3, 3 if "nested" in added and not previous else 1, "bars" in added)
    for n, section in enumerate(made):
        paint = [flat("steel", (steel, WHITE_STEEL_INSIDE, STEEL)[n]), flat("steel_inside", inside)]
        (low, high), half, foot = sorted((section.heel, section.tip)), section.half, section.foot + 0.1 * n
        if "open" not in added:
            ends = (low, -half, foot), (high, half, foot + 0.2)
            car.box("ladder_bed", *ends, flat("ladder_bed", BED), root, lined=previous)
        for side in (LEFT, RIGHT):
            meet = side_of_ladder(root, section, side, lies, bars or lies.bars, paint)
        ahead, reach = math.copysign(1.0, section.tip - section.heel), half - section.thick
        for x in meet:
            if previous:
                ends = (x, -reach, foot), (x + 1.7, reach, foot + 1.2)
                car.box("rung", *ends, flat("rung", RUNG), root, lined=False)
            else:
                ends = (x + ahead * 0.6, -reach, foot + 0.7), (x + ahead * 0.6, reach, foot + 0.7)
                rod("rung", *ends, 0.55, car.material("rung", WHITE_STEEL_RUNG if white else RUNG), root)
    if "basket" in added:
        basket(root, made[-1].tip)
    elif "closed" in added:
        tip(root, made[-1], flat("steel", steel))


def tip(root, section, steel):
    """Closes the innermost ladder at its tip: a post on each side, and a bar from one to the other at the top and at
    the foot."""
    ends, low, high = sorted((section.tip, section.tip + 1.2)), section.foot, section.top
    for side in (LEFT, RIGHT):
        near, far = sorted((side * section.half, side * (section.half - section.thick)))
        car.box("tip_post", (ends[0], near, low), (ends[1], far, high), steel, root, lined=False)
    for z in (low, high - TOP):
        car.box("tip_bar", (ends[0], -section.half, z), (ends[1], section.half, z + TOP), steel, root, lined=False)


def turntable(root):
    """What the ladder turns and rises on behind the cab: a round base, two cheeks up to the ladder's heel, the two rams
    that lift it and, beside them, the stand for who steers it."""
    middle, reach, floor, top = 4.3, 3.7, DECK, LYING - 0.2
    gray, chrome, pale = car.material("turntable", SEAM), car.material("ram", CHROME), flat("console_dark", MAT)
    ring = [(0.1, 1.1), (reach - 0.2, 1.1), (reach + 0.4, 0.8), (reach + 0.4, 0.0)]
    turned("turntable", (middle, 0.0, floor), "z", ring, gray, root)
    heel, toe = middle + reach, middle - reach
    for side in (LEFT, RIGHT):
        outline = [(toe, floor + 1.0), (heel, floor + 1.0), (heel, top), (heel - 3.2, top)]
        near, far = sorted((side * 3.6, side * 4.6))
        points = [(x, y, z) for y in (near, far) for x, z in outline]
        faces = [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
        car.add("cheek", points, faces, gray, root, lined=False)
        low, high = (toe + 1.0, side * 4.4, floor + 1.8), (toe - 9.0, side * 4.4, top)
        bend = tuple(a + (b - a) * 0.55 for a, b in zip(low, high, strict=True))
        rod("ram", low, bend, 0.9, chrome, root)
        rod("ram_bar", bend, high, 0.5, chrome, root)
    car.box("console", (1.6, 6.4, floor), (4.4, 9.0, floor + 3.4), gray, root, lined=False)
    car.box("seat", (4.8, 6.6, floor), (6.6, 8.8, floor + 1.6), gray, root, lined=False)
    car.box("seat_back", (6.2, 6.6, floor + 1.6), (6.6, 8.8, floor + 3.4), gray, root, lined=False)
    car.box("console_top", (1.8, 6.6, floor + 3.4), (4.2, 8.8, floor + 3.6), pale, root, lined=False)


def basket(root, front):
    """What stands on the ladder's tip, with cut corners, a floor, a gate at its inner end, the stand it is steered from
    and a steel nozzle: a cage of four posts and a rail over a low solid foot with a lip."""
    rear, half, floor, foot, rim = front - 7.6, 7.2, 23.2, 24.2, 30.6
    tub, light, dark = car.material("tub", TUB), flat("rim", LIP), flat("tub_floor", BED)
    inner = car.material("tub_inside", "6b7480")

    def ring(inset, z):
        return car.plan(front - inset, rear + inset, half - inset, 2.0, z)

    def wall(name, rings, stuff, lined=False):
        """A skin with no floor and no lid."""
        count = len(rings[0])
        faces = [
            (r * count + i, r * count + (i + 1) % count, (r + 1) * count + (i + 1) % count, (r + 1) * count + i)
            for r in range(len(rings) - 1)
            for i in range(count)
        ]
        return car.add(name, [v for one in rings for v in one], faces, stuff, root, lined=lined)

    def rail(z, radius):
        """A round bar all the way about, each length reaching a little past its corners."""
        corners = [Vector(v) for v in ring(0.5, z)]
        for one, two in zip(corners, corners[1:] + corners[:1], strict=True):
            if (two - one).length > 0.01:
                reach = (two - one).normalized() * radius * 0.4
                rod("basket_rail", one - reach, two + reach, radius, light, root)

    van.unlined(car.loft("basket_floor", [ring(0.1, floor), ring(0.1, floor + 0.5)], dark, root))
    wall("basket", [ring(0.0, floor), ring(0.0, foot)], tub, lined=True)
    wall("basket_inside", [ring(1.1, foot + 0.5), ring(1.1, floor + 0.5)], inner)
    wall("basket_lip", [ring(0.0, foot), ring(0.0, foot + 0.5), ring(1.1, foot + 0.5)], tub)
    rail(rim - 0.5, 0.65)
    posts = [(x, y) for x in (front - 1.4, rear + 1.4) for y in (half - 1.4, 1.4 - half)]
    for x, y in posts:
        rod("basket_post", (x, y, foot), (x, y, rim - 0.5), 0.45, light, root)
    low, high = (front - 2.6, -1.4, floor), (front - 1.4, 1.4, rim - 2.0)
    car.box("levers", low, high, flat("levers", SEAM), root, lined=False)
    for side in (LEFT, RIGHT):
        y = side * 2.4
        rod("gate_post", (front + 0.1, y, floor + 0.4), (front + 0.1, y, rim + 0.2), 0.35, light, root)
    for z in (floor + 2.2, floor + 4.2):
        rod("gate_bar", (front + 0.1, -2.4, z), (front + 0.1, 2.4, z), 0.3, light, root)
    nozzle = car.material("nozzle", CHROME)
    rod("nozzle", (rear + 1.6, 0.0, rim + 0.2), (rear - 0.1, 0.0, rim + 0.4), 0.7, nozzle, root)
    rod("nozzle_foot", (rear + 1.6, 0.0, floor + 0.5), (rear + 1.6, 0.0, rim + 0.2), 0.5, nozzle, root)


def stripe(root, added):
    """The stripe along both sides, from the cab's nose to the tail: amber and over the wheels, or a white one between
    two amber ones, the lowest of which the wheels' arches cut."""
    amber, rows = flat("amber", AMBER), [((12.0, 13.9), None)]
    if "stripes" in added:
        # Each is a row of the side view.
        rows = [((10.6, 11.9), amber), ((11.9, 13.2), flat("stripe", STRIPE)), ((13.2, 14.5), amber)]
    for side in (LEFT, RIGHT):
        for along in ((1.6 - NOSE, PANEL - 0.2), (CAB + 0.2, NOSE - 2.2)):
            for up, paint in rows:
                van.on_side(SIDES, root, "stripe", side, along, up, paint or amber)


def build(added, lamp="red", bars=None):
    car.bpy.data.collections.new(car.UNLINED)
    root = car.bpy.data.objects.new("fire_truck", None)
    car.bpy.context.collection.objects.link(root)
    tire = flat("tire", car.TYRE)
    front, rear = cab(root, car.material("lamp", LAMPS[lamp]), added), box(root, added)
    for body in (front, front["twin"], rear, rear["twin"]):
        arches(body, root, tire, added)
    panel(root)
    wheels(root, tire, added)
    stripe(root, added)
    if "fenders" in added:
        fenders(root, added)
    if "gear" in added:
        gear(root, (RIGHT,) if "hoses" in added else (LEFT, RIGHT), "turned" in added)
    if "hoses" in added:
        folded_hoses(root, LEFT)
    ladder(root, added, bars)
    return root


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="fire_truck.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size (16)")
    parser.add_argument("--blend", type=Path, help="also save the scene as this .blend file")
    parser.add_argument("--lamp", choices=LAMPS, default="red", help="the color of the bar on the cab (red)")
    parser.add_argument("--bars", type=int, help="slanted bars on each side of the long ladder (its own number)")
    words = "; ".join(f"{name}, {what}" for name, what in ADDED.items())
    parser.add_argument(
        "--without", choices=ADDED, action="append", default=[], help=f"leave out (repeatable): {words}"
    )
    words = "; ".join(f"{name}, {what}" for name, what in TRIED.items())
    parser.add_argument("--also", choices=TRIED, action="append", default=[], help=f"add (repeatable): {words}")
    parser.add_argument("--only", choices=CANVASES, action="append", help="one direction (repeatable; all eight)")
    options = parser.parse_args(given)
    views = {name: view for name, view in CANVASES.items() if name in (options.only or CANVASES)}
    if {"basket", "closed"} & set(options.also) and "turned" not in options.also:
        parser.error("the basket and the closed tip are the turned ladder's: add --also turned")
    added = (set(ADDED) - set(options.without)) | set(options.also)
    van.render("fire_truck", lambda: build(added, options.lamp, options.bars), views, options)


main()
