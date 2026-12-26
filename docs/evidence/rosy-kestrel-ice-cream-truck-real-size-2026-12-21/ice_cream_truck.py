"""Models the ice cream truck at the mail truck's scale and renders it in the game's eight directions.

    blender --background --factory-startup --python ice_cream_truck.py -- --out DIR

Run by Blender, with nothing installed beside it. The people and the houses are 25 pixels a metre and so is the truck:
a unit here is a pixel of the game. Its nose is toward +x and its left side at positive y. The body is a step van after
the photo of a real ice cream truck: a short hood, an upright windshield in two parts, a sliding door that stands open,
and in either side an open sales window with a counter, a seller behind it and a room behind the seller.

The camera, the light, the steps of color, the lines, the way a body is cut and the long shadow are the mail truck's
(`mail_truck.py`, brisk-toad), and the spokes the crowd car's (`wheels.py`, busy-koala), run from their own folders.
"""

import argparse
import json
import math
import sys
import types
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(EVIDENCE / "brisk-toad-blender-delivery-van-2026-12-14"))

import van  # noqa: E402

car = van.car
mail = van.police.script(EVIDENCE / "brisk-toad-a-mail-truck-2026-12-19" / "mail_truck.py", "mail_truck")
flat, piece, on_side = mail.flat, mail.piece, mail.on_side
METRE, HALF = mail.METRE, mail.HALF  # as wide as the mail truck's box: 54.4 pixels, 2.18 m
LEFT, RIGHT = 1.0, -1.0

# Its measures. The bumpers reach from -72.5 to 72.5: 145 pixels, 5.80 m.
NOSE, TAIL, SILL, EAVES, HIGH = 72.5, -70.5, 10.6, 66.4, 71.5
FOOT, TOP, HOOD, BROW = 53.0, 47.0, 40.0, 63.5  # where the windshield starts and ends along it, and how high
SNOUT, TIP, HOOD_FRONT = HALF - 1.2, NOSE - 2.4, 32.5  # the hood: half as wide, its front, how high it is there
AXLES, WHEEL = (56.5, -36.5), 10.0
FLOOR = 16.0  # one steps up to it from the ground, 0.64 m, with a step in between
BAND, STRIPE = 22.0, (23.6, 27.0)  # how high the dark band goes, and the line over it
# Along each side from the front: the window beside the windshield, the open door, its leaf slid back, the painted
# sundae, the sales window, the panel of painted treats, and the painted cone.
DOOR, STEP, LINTEL = (21.0, 41.5), 11.0, 62.0
LEAF = (0.4, 20.4)
SUNDAE, WINDOW, PANEL, CONE_PICTURE = -5.6, (-45.5, -12.0), (-58.6, -47.0), -64.3
SALES, BOARD = (36.0, 63.5), (33.8, 36.0)  # the sales window from its sill to its top, and the counter's board
COUNTER = 3.2  # how far the counter stands out of the side
MIRROR = 3.4
CAB = (22.0, 51.0, HALF - 1.6, FLOOR, 63.0)  # the room in the cab: from, to, half as wide, its floor, its ceiling
ROOM = (-67.0, 19.6)  # the room behind it, as wide and as high
REAR_DOOR = (20.0, 15.0, 61.0)  # half as wide, its foot and its top
CONE = -17.0  # where along the roof the big cone stands

# From `art/events/ice_cream_van*.svg`, today's drawing: the body, its darker part, the roof and the scoop, the cone,
# the line and the tail lamps, the glass, the black of the bumpers and of the hatch's frame.
BLUE, DEEP, CREAM, AMBER, RED = "7fc0d4", "5a93a6", "e8ddc8", "e8b64a", "c4503c"
GLASS, BLACK = "2f3742", "221f28"
# What today's has no color for.
DECK, STEEL, GLINT, WHITE, LAMP = "cbc0aa", "b4bcc2", "7d93a6", "f2eee4", "f6dba1"
WALLS, BOARDS, SEAT, METAL = "3d5560", "7d7468", "4a4650", "9aa3a8"
PINK, CHOCOLATE, PALE, MINT = "d98c94", "7a4a3c", "dfe8e6", "9cc4a4"
SKIN, HAIR, TROUSERS = "d9a878", "3a2b26", "2b2d36"

CANVASES = van.headings(side=(150, 98, 0), aslant=(152, 158, 2), end=(66, 156, 2))

mail.HIGH = HIGH  # `settled()` draws no line on a fold this high
mail.FOOT, mail.TOP, mail.HOOD, mail.BROW = FOOT, TOP, HOOD, BROW  # `windshield()`
mail.CABIN = mail.CABIN | {"floor": GLASS}


def spokes():
    """The script of the wheels with spokes, without the two lines that run it."""
    path = EVIDENCE / "busy-koala-wheels-with-spokes-2026-12-14" / "wheels.py"
    made = types.ModuleType("wheels")
    made.__file__ = str(path)
    sys.modules["wheels"] = made
    text = path.read_text(encoding="utf-8").removesuffix("options = arguments()\nmain()\n")
    exec(compile(text, str(path), "exec"), made.__dict__)
    made.on_a_pixel = lambda *_: 0.0
    return made


wheels = spokes()

# ------------------------------------------------------------------------------- the shapes ---


def round_ring(x, y, z, wide, deep, points=20):
    turn = [math.tau * i / points for i in range(points)]
    return [Vector((x + wide * math.cos(a), y + deep * math.sin(a), z)) for a in turn]


def turned(name, x, y, profile, stuff, root, lined=False):
    """A round thing standing upright: `profile` has its radius and its height, lowest first."""
    made = car.loft(name, [round_ring(x, y, z, r, r, 32) for r, z in profile], stuff, root)
    return made if lined else van.unlined(made)


def tube(name, spots, stuff, root):
    """A round thing bent through `spots`, each a point and a radius: an arm, a neck."""
    rings, points = [], 14
    middles = [Vector(at) for at, _ in spots]
    for n, (middle, (_, radius)) in enumerate(zip(middles, spots, strict=True)):
        way = (middles[min(n + 1, len(spots) - 1)] - middles[max(n - 1, 0)]).normalized()
        one = way.cross(Vector((1.0, 0.0, 0.0)) if abs(way.x) < 0.8 else Vector((0.0, 0.0, 1.0))).normalized()
        two = way.cross(one)
        turn = [math.tau * i / points for i in range(points)]
        rings.append([middle + radius * (one * math.cos(a) + two * math.sin(a)) for a in turn])
    return van.unlined(car.loft(name, rings, stuff, root))


def ball(name, at, size, stuff, root, lined=False):
    """A smooth ball or egg."""
    work, mesh = bmesh.new(), bpy.data.meshes.new(name)
    bmesh.ops.create_uvsphere(work, u_segments=32, v_segments=20, radius=1.0)
    bmesh.ops.scale(work, verts=work.verts, vec=size)
    bmesh.ops.translate(work, verts=work.verts, vec=at)
    for face in work.faces:
        face.smooth = True
    work.to_mesh(mesh)
    work.free()
    mesh.materials.append(stuff)
    made = bpy.data.objects.new(name, mesh)
    made.parent = root
    bpy.context.collection.objects.link(made)
    return made if lined else van.unlined(made)


def painted(name, side, shapes, root):
    """Flat shapes painted on one side, each over the one before: a color and its corners, along and up."""
    for n, (code, corners) in enumerate(shapes):
        points = [(x, side * (HALF + 0.12 + 0.03 * n), z) for x, z in corners]
        car.add(name, points, [tuple(range(len(points)))], flat(code), root, lined=False)


def circle(x, z, radius, start=0.0, end=360.0, count=24):
    """The corners of a round or of a part of one."""
    turn = [math.radians(start + (end - start) * n / count) for n in range(count + (end - start < 360.0))]
    return [(x + radius * math.cos(a), z + radius * math.sin(a)) for a in turn]


# --------------------------------------------------------------------------------- the body ---


def two_colors(skin, code):
    """Paints the lower part of a skin, up to the band's edge, in the band's color."""
    skin.data.materials.append(car.material("band", code))
    for face in skin.data.polygons:
        if face.center.z < BAND:
            face.material_index = 1
    return skin


def body(root):
    """The box and the hood, each one skin with the band along its foot, and everything open cut out of them."""
    paint, tire = car.material("paint", BLUE), flat(car.TYRE)

    def box(front, height):
        return car.plan(front, TAIL, HALF, 1.5, height)

    def hood(front, height, inset=0.0):
        return car.plan(front, 38.0, SNOUT - inset, 3.6, height)

    rings = [box(FOOT, SILL), box(FOOT, BAND), box(FOOT, HOOD), box(TOP, BROW), box(TOP - 0.7, EAVES)]
    shell = two_colors(car.loft("body", rings, paint, root), DEEP)
    rings = [hood(TIP - 1.2, SILL + 1.0, 0.8), hood(TIP, SILL + 3.0), hood(TIP, BAND), hood(TIP, HOOD_FRONT - 1.6)]
    rings += [hood(TIP - 1.8, HOOD_FRONT, 0.6), hood(FOOT - 1.0, HOOD + 0.2, 0.8)]
    snout = two_colors(car.loft("body", rings, paint, root), DEEP)
    for x in AXLES:
        mail.cut([shell, snout], car.disc("arch", x, -HALF - 3.0, HALF + 3.0, WHEEL, WHEEL + 1.7, tire, root))
        car.disc("well", x, 6.0 - HALF, HALF - 6.0, WHEEL + 1.6, WHEEL + 1.5, tire, root, lined=False)
        for side in (LEFT, RIGHT):
            car.disc("wheel", x, side * (HALF - 7.0), side * (HALF - 0.5), WHEEL, WHEEL, tire, root, lined=False)
    for side in (LEFT, RIGHT):  # the second tire of the pair on either side at the rear
        car.disc("twin", AXLES[1], side * (HALF - 15.0), side * (HALF - 8.4), WHEEL, WHEEL, tire, root, lined=False)

    back, front, half, floor, ceiling = CAB
    room = car.box("arch_cab", (back, -half, floor), (front, half, ceiling), flat(WALLS), root, False)
    mail.cut([shell, snout], room)
    room = car.box("arch_room", (ROOM[0], -half, floor), (ROOM[1], half, ceiling), flat(WALLS), root, False)
    mail.cut([shell], room)
    glass = [(46.0, HOOD + 0.8), (64.0, HOOD + 0.8), (64.0, BROW - 0.8), (46.0, BROW - 0.8)]
    mail.cut([shell], mail.prism("arch_windshield", glass, 2.6 - HALF, HALF - 2.6, flat(GLASS), root))
    for side in (LEFT, RIGHT):
        near, far = side * (HALF - 3.0), side * (HALF + 3.0)
        mail.cut([shell], mail.prism("arch_window", QUARTER, near, far, flat(GLASS), root))
        (x0, x1), (z0, z1) = WINDOW, SALES
        opening = [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]
        mail.cut([shell], mail.prism("arch_sales", opening, near, far, flat(METAL), root))
        opening = [(DOOR[0], STEP), (DOOR[1], STEP), (DOOR[1], LINTEL), (DOOR[0], LINTEL)]
        inner = side * (HALF - 8.0)
        mail.cut([shell], mail.prism("arch_doorway", opening, inner, far, flat(car.toned(DEEP, 0.55)), root))
    wide, low, top = REAR_DOOR
    recess = car.box("arch_door", (TAIL - 3.0, -wide, low), (TAIL + 1.8, wide, top), flat(BLACK), root, False)
    mail.cut([shell], recess)
    for skin in (shell, snout):
        mail.settled(skin)
    piece("underbody", (TAIL + 4.0, -14.0, 5.0), (NOSE - 6.0, 14.0, SILL + 0.4), BLACK, root)


# The small window between the door and the windshield, whose front edge leans with it.
QUARTER = ((DOOR[1] + 1.8, 41.4), (FOOT - 2.6, 41.4), (TOP - 1.0, BROW - 3.0), (DOOR[1] + 1.8, BROW - 3.0))
mail.WINDOWS = (QUARTER,)


def flanks(root):
    """On both sides alike, from the rear to the front."""
    for side in (LEFT, RIGHT):
        for along in ((TAIL + 1.8, LEAF[0]), (DOOR[1], FOOT - 0.4)):
            on_side("line", side, along, STRIPE, RED, root, 0.1)
        on_side("line", side, (FOOT - 0.6, TIP - 4.5), STRIPE, RED, root, 0.12, SNOUT)
        on_side("eave", side, (TAIL + 0.6, TOP - 1.0), (EAVES - 0.9, EAVES), car.LINE_INSIDE, root, 0.12)
        sales(root, side)
        pictures(root, side)
        doorway(root, side)
        # The small lamps along the roof's edge, and one at each end of the side.
        for x, code in ((TAIL + 3.0, RED), (-1.0, AMBER), (TOP - 5.0, AMBER)):
            on_side("edge_lamp", side, (x - 1.3, x + 1.3), (EAVES + 0.4, EAVES + 2.2), code, root, 1.0)
        on_side("side_lamp", side, (TAIL + 3.0, TAIL + 5.0), (16.0, 18.0), RED, root, 0.4)
        on_side("side_lamp", side, (TIP - 7.4, TIP - 4.8), (28.6, 30.8), AMBER, root, 0.5, SNOUT)


def sales(root, side):
    """The window's dark frame, the counter on its brackets, and the case of the rolled-up awning."""
    (x0, x1), (z0, z1) = WINDOW, SALES
    for along, up in (((x0 - 1.3, x0), (z0, z1)), ((x1, x1 + 1.3), (z0, z1)), ((x0 - 1.3, x1 + 1.3), (z1, z1 + 1.3))):
        on_side("frame", side, along, up, BLACK, root, 0.5)
    stuff = car.material("board", CREAM)
    near, far = sorted((side * (HALF - 4.2), side * (HALF + COUNTER)))
    car.box("board", (x0 - 2.0, near, BOARD[0]), (x1 + 2.0, far, BOARD[1]), stuff, root, lined=False)
    on_side("board_shade", side, (x0 - 1.6, x1 + 1.6), (BOARD[0] - 1.0, BOARD[0]), car.toned(BLUE, 0.6), root, 0.1)
    for x in (x0 + 3.0, x1 - 4.0):
        mail.prism(
            "bracket", [(x, BOARD[0] - 5.0), (x + 1.0, BOARD[0] - 5.0), (x + 1.0, BOARD[0]), (x, BOARD[0])],
            side * HALF, side * (HALF + 1.6), flat(BLACK), root,
        )  # fmt: skip


def treat(x, low, code, share=1.0):
    """A treat on a stick, from its foot."""
    wide, tall = 2.0 * share, 5.4 * share
    stick = [(x - 0.55, low), (x + 0.55, low), (x + 0.55, low + 2.4), (x - 0.55, low + 2.4)]
    top = circle(x, low + 1.8 + tall - wide, wide, 0.0, 180.0, 10)
    return [(CHOCOLATE, stick), (code, [(x - wide, low + 1.8), (x + wide, low + 1.8), *top])]


def pictures(root, side):
    """What is painted on the side, with no writing: the sundae, the panel of treats by the window, the cone."""
    x, low = SUNDAE, 38.0
    dish = [(x - 5.0, low + 8.6), (x - 2.0, low + 2.4), (x + 2.0, low + 2.4), (x + 5.0, low + 8.6)]
    shapes = [
        (PALE, [(x - 3.0, low), (x + 3.0, low), (x + 3.0, low + 1.2), (x - 3.0, low + 1.2)]),
        (PALE, [(x - 0.8, low), (x + 0.8, low), (x + 0.8, low + 3.0), (x - 0.8, low + 3.0)]),
        (CREAM, circle(x - 2.3, low + 10.4, 2.7)),
        (PINK, circle(x + 2.3, low + 10.4, 2.7)),
        (CHOCOLATE, circle(x, low + 13.0, 3.0)),
        (PALE, dish),
        (RED, circle(x, low + 17.0, 1.7)),
    ]
    painted("sundae", side, shapes, root)
    x, low = CONE_PICTURE, 33.0
    shapes = [
        (AMBER, [(x, low), (x + 3.7, low + 11.0), (x - 3.7, low + 11.0)]),
        (CREAM, circle(x, low + 13.6, 4.4)),
        (PINK, circle(x, low + 18.6, 3.3)),
    ]
    painted("cone_picture", side, shapes, root)
    (x0, x1), (z0, z1) = PANEL, (SALES[0] - 0.4, SALES[1] + 1.3)
    middle = (z0 + z1) / 2.0
    shapes = [(PALE, [(x0, z0), (x1, z0), (x1, z1), (x0, z1)])]
    shapes.append((METAL, [(x0, middle - 0.5), (x1, middle - 0.5), (x1, middle + 0.5), (x0, middle + 0.5)]))
    for low, codes in ((z0 + 2.4, (AMBER, RED)), (middle + 2.6, (PINK, MINT))):
        for x, code in zip((x0 + 3.0, x1 - 3.0), codes, strict=True):
            shapes += treat(x, low, code)
    painted("panel", side, shapes, root)


def doorway(root, side):
    """The door behind the windshield, slid back and open, its rail, its step and the mirror."""
    x0, x1 = LEAF
    low, high = STEP + 1.4, LINTEL
    paint = car.material("leaf", BLUE)
    near, far = sorted((side * (HALF - 0.2), side * (HALF + 1.2)))
    car.box("leaf", (x0, near, low), (x1, far, high), paint, root, lined=False)
    out = HALF + 1.2
    on_side("leaf_band", side, (x0, x1), (low, BAND), DEEP, root, 0.1, out)
    on_side("leaf_line", side, (x0, x1), STRIPE, RED, root, 0.12, out)
    for along in ((x0 - 0.7, x0), (x1 - 0.7, x1)):
        on_side("leaf_gap", side, along, (low, high), car.LINE_INSIDE, root, 0.14, out)
    window = (x0 + 4.0, x1 - 4.0), (39.0, high - 4.0)
    on_side("leaf_window", side, *window, GLASS, root, 0.12, out)
    points = [(x0 + 5.0, 39.6), (x0 + 7.6, 39.6), (x1 - 4.8, high - 4.6), (x1 - 7.4, high - 4.6)]
    points = [(x, side * (out + 0.2), z) for x, z in points]
    car.add("leaf_glint", points, [(0, 1, 2, 3)], flat(GLINT), root, lined=False)
    on_side("leaf_handle", side, (x1 - 2.9, x1 - 1.5), (31.0, 35.6), BLACK, root, 0.7, out)
    on_side("rail", side, (x0 - 1.0, DOOR[1] + 1.0), (LINTEL, LINTEL + 1.3), METAL, root, 1.4)
    piece("step", (DOOR[0], side * (HALF - 8.0), STEP - 1.6), (DOOR[1], side * (HALF + 0.6), STEP + 0.3), METAL, root)
    for x in (DOOR[0] - 0.1, DOOR[1] - 0.8):
        on_side("post", side, (x, x + 0.9), (STEP, LINTEL), car.LINE_INSIDE, root, 0.12)
    on_side("grip", side, (DOOR[1] + 0.2, DOOR[1] + 1.2), (30.0, 40.0), METAL, root, 0.9)
    near, far = side * (HALF + 0.9), side * (HALF + MIRROR)
    piece("mirror", (TOP + 1.6, near, 45.0), (TOP + 3.4, far, 56.0), BLACK, root)
    for z in (46.0, 54.0):
        piece("mirror_arm", (TOP - 1.0, side * (HALF - 0.4), z), (TOP + 2.4, near + side, z + 1.0), BLACK, root)


def roof(root):
    """The rounded edge, the flat of it, the air unit, two raised hatches at the rear and the big cone."""
    edge, white = car.material("roof edge", CREAM), car.material("unit", WHITE)
    rings = [
        car.plan(TOP + out, TAIL - out, HALF + out, 1.9, up)
        for out, up in ((0.2, EAVES), (0.7, EAVES + 0.8), (0.7, HIGH - 2.4), (-0.4, HIGH - 0.7), (-2.2, HIGH))
    ]
    van.unlined(car.loft("roof", rings, edge, root))
    deck = car.plan(TOP - 3.6, TAIL + 3.6, HALF - 3.6, 2.4, HIGH + 0.05)
    car.add("deck", deck, [tuple(range(len(deck)))], car.material("deck", DECK), root, lined=False)

    x0, x1, half = 10.0, 34.0, 10.0  # the air unit, 0.96 by 0.80 m, its louvers toward the rear
    seat = car.plan(x1 + 0.8, x0 - 0.8, half + 0.8, 2.0, HIGH + 0.1)
    car.add("unit_seat", seat, [tuple(range(len(seat)))], flat(car.LINE_INSIDE), root, lined=False)
    rings = [
        car.plan(x1 - ahead, x0 + behind, half - inset, 2.4, HIGH + up)
        for ahead, behind, inset, up in ((0, 0, 0, 0), (0.4, 0, 0, 4.2), (3.4, 0.6, 1.0, 7.4), (6.4, 2.0, 3.0, 8.4))
    ]
    van.unlined(car.loft("unit", rings, white, root))
    for n in range(3):
        z = HIGH + 1.2 + 1.7 * n
        piece("unit_louver", (x0 - 0.15, -7.0, z), (x0 + 0.4, 7.0, z + 0.8), "6f6a64", root)
    for side in (LEFT, RIGHT):
        near, far = side * 4.0, side * 18.0  # a hatch, 0.56 by 0.56 m, its lid raised on four legs
        piece("hatch_well", (-63.0, near, HIGH), (-49.0, far, HIGH + 1.2), "6f6a64", root)
        for x in (-62.6, -50.2):
            for y in (4.4, 16.8):
                piece("hatch_leg", (x, side * y, HIGH), (x + 0.8, side * (y + 0.8), HIGH + 4.0), "6f6a64", root)
        low, high = sorted((side * 3.4, side * 18.6))
        car.box("hatch", (-63.6, low, HIGH + 4.0), (-48.4, high, HIGH + 5.2), white, root, lined=True)

    # The cone stands point down, as one is held.
    turned("foot", CONE, 0.0, [(5.2, HIGH), (5.2, HIGH + 1.4), (4.0, HIGH + 2.2)], flat(METAL), root, lined=True)
    turned("cone", CONE, 0.0, [(2.6, HIGH + 1.6), (7.0, HIGH + 15.4)], car.material("cone", AMBER), root, lined=True)
    cream = car.material("scoop", CREAM)
    turned("drip", CONE, 0.0, [(7.2, HIGH + 14.8), (8.0, HIGH + 15.4), (7.8, HIGH + 17.0)], cream, root)
    ball("scoop", (CONE, 0.0, HIGH + 19.6), (7.6, 7.6, 7.2), cream, root, lined=True)


def front(root):
    """The post between the two parts of the windshield, the grille, round lamps, the bumper, lamps over the glass."""
    ends = mail.windshield(0.0, -0.03), mail.windshield(0.0, 1.03)
    corners = [(x + dx, y, z) for x, _y, z in ends for dx in (-0.8, 0.6) for y in (-0.7, 0.7)]
    faces = [(0, 1, 3, 2), (4, 5, 7, 6), (0, 1, 5, 4), (2, 3, 7, 6), (0, 2, 6, 4), (1, 3, 7, 5)]
    car.add("post", corners, faces, flat(car.toned(BLUE, 0.8)), root, lined=False)
    for side in (LEFT, RIGHT):
        start = side * 0.5 - 0.3  # one streak of light in either part
        streak = [(start, 0.04), (start + 0.16, 0.04), (start + 0.42, 0.96), (start + 0.26, 0.96)]
        van.unlined(car.pane("glint", [mail.windshield(*at) for at in streak], flat(GLINT), root, 0.02))
        x, _, z = mail.windshield(0.0, 0.0, 0.3)
        arm = [(x, side * 9.0, z), (x, side * 10.0, z)]
        x, _, z = mail.windshield(0.0, 0.44, 0.3)
        arm += [(x, side * 18.4, z), (x, side * 17.4, z)]
        car.add("wiper", arm, [(0, 1, 2, 3)], flat(BLACK), root, lined=False)
        lid = [(TIP - 2.4, 18.6, HOOD_FRONT + 0.1), (TIP - 2.4, 19.4, HOOD_FRONT + 0.1)]
        lid += [(FOOT + 0.6, 21.6, HOOD + 0.2), (FOOT + 0.6, 20.8, HOOD + 0.2)]
        lid = [(x, side * y, z) for x, y, z in lid]
        van.unlined(car.pane("lid", lid, flat(car.toned(BLUE, 0.7)), root, 0.1))
        mail.lamp("headlamp", TIP, 1.0, side * 17.6, 18.6, 3.1, LAMP, root, STEEL)
        mail.lamp("brow_lamp", TOP - 0.4, 1.0, side * 20.0, EAVES + 1.6, 1.8, RED, root)
        # The red line round the corner from the front to the side.
        near, far = (TIP - 4.7, side * (SNOUT + 0.1)), (TIP + 0.1, side * (SNOUT - 5.7))
        bend = (TIP - 1.2, side * (SNOUT - 1.7))
        for a, b in ((near, bend), (bend, far)):
            strip = [(*a, STRIPE[0]), (*b, STRIPE[0]), (*b, STRIPE[1]), (*a, STRIPE[1])]
            van.unlined(car.pane("line", strip, flat(RED), root, 0.15))
    piece("line", (TIP - 0.4, 5.6 - SNOUT, STRIPE[0]), (TIP + 0.1, SNOUT - 5.6, STRIPE[1]), RED, root)
    for y in (-6.0, 0.0, 6.0):
        piece("top_lamp", (TOP - 1.0, y - 1.3, EAVES + 0.6), (TOP + 1.3, y + 1.3, EAVES + 2.6), AMBER, root)
    piece("grille", (TIP - 1.0, -11.6, 15.4), (TIP + 0.3, 11.6, 21.8), BLACK, root)
    for z in (16.8, 19.4):
        piece("slat", (TIP, -10.8, z), (TIP + 0.6, 10.8, z + 0.9), METAL, root)
    piece("bumper", (NOSE - 3.4, 1.0 - HALF, 9.4), (NOSE, HALF - 1.0, 13.6), BLACK, root)
    piece("bumper_side", (NOSE - 9.0, 1.4 - HALF, 9.4), (NOSE - 3.0, HALF - 1.4, 13.2), BLACK, root)


def rear(root):
    """Two doors set into their frame, each with a window, the lamps on either post and the step that is the bumper."""
    wide, low, top = REAR_DOOR
    face = TAIL + 0.7
    for side in (LEFT, RIGHT):
        near, far = side * 0.5, side * (wide - 0.6)
        for up, code in (((low + 0.6, BAND), DEEP), ((BAND, top - 0.6), BLUE)):
            corners = zip(*(sorted(p) for p in ((face, TAIL + 2.4), (near, far), up)), strict=True)
            car.box("rear_door", *corners, car.material("rear door", code), root, lined=False)
        piece("line", (face - 0.1, near, STRIPE[0]), (TAIL + 2.0, far, STRIPE[1]), RED, root)
        piece("line", (TAIL - 0.12, side * wide, STRIPE[0]), (TAIL + 0.4, side * (HALF - 0.8), STRIPE[1]), RED, root)
        piece("rear_frame", (face - 0.2, side * 3.6, 40.0), (TAIL + 2.0, side * 16.0, 56.0), BLACK, root)
        piece("rear_window", (face - 0.3, side * 4.6, 41.0), (TAIL + 2.0, side * 15.0, 55.0), GLASS, root)
        streak = [(6.0, 41.4), (8.0, 41.4), (12.6, 54.6), (10.6, 54.6)]
        points = [(face - 0.4, side * y, z) for y, z in streak]
        car.add("glint", points, [(0, 1, 2, 3)], flat(GLINT), root, lined=False)
        for z in (18.4, 36.0, 57.4):
            across = side * (wide - 3.4), side * (wide + 0.8)
            piece("hinge", (face - 0.8, across[0], z), (TAIL + 0.6, across[1], z + 1.4), METAL, root)
        for z, code in ((19.0, RED), (32.4, RED), (37.2, WHITE)):
            mail.lamp("rear_lamp", TAIL, -1.0, side * 23.6, z, 1.9, code, root, BLACK)
        mail.lamp("rear_brow", TAIL, -1.0, side * 21.6, 63.6, 1.6, RED, root)
    piece("rear_handle", (face - 1.2, 1.4, 31.0), (TAIL + 0.6, 2.6, 38.0), METAL, root)
    piece("bumper", (TAIL - 2.0, 0.4 - HALF, 8.6), (TAIL + 2.0, HALF - 0.4, 12.6), BLACK, root)
    piece("bumper_tread", (TAIL - 1.7, 1.4 - HALF, 12.6), (TAIL - 0.2, HALF - 1.4, 12.8), METAL, root)


# ------------------------------------------------------------------------------- the inside ---


def dim(code, deep):
    """A color as it looks so far in from the side: the daylight comes in at the window and fades."""
    return car.toned(code, max(0.42, 1.0 - 0.026 * deep))


def floor(root, back, front):
    half, strips = CAB[2], 14
    for n in range(strips):
        y0, y1 = (2.0 * half * k / strips - half for k in (n, n + 1))
        code = dim(BOARDS, HALF - abs(y0 + y1) / 2.0)
        piece("floor", (back, y0, FLOOR - 0.3), (front, y1, FLOOR + 0.1), code, root)


def room(root):
    """What is behind the seller: the soft-serve machine in the middle of the room, a freezer with cups on it, a shelf
    of cones under either window, shelves at the rear and a lamp over the counter."""
    floor(root, *ROOM)
    x0, x1, half, top = -43.0, -30.5, 9.0, 57.0
    piece("machine", (x0, -half, FLOOR), (x1, half, top), dim(STEEL, 12.0), root)
    piece("freezer", (-26.5, -8.0, FLOOR), (-4.0, 8.0, 37.0), dim(WHITE, 16.0), root)
    piece("freezer_lid", (-26.0, -7.4, 37.0), (-4.6, 7.4, 37.6), dim(PALE, 9.0), root)
    for z in (30.0, 46.0):
        piece("shelf", (ROOM[0], -CAB[2], z), (ROOM[0] + 8.0, CAB[2], z + 1.0), dim(STEEL, 12.0), root)
    for side in (LEFT, RIGHT):
        y = side * half
        piece("machine_front", (x0 + 1.4, y, 41.0), (x1 - 1.4, y + side * 0.4, 52.0), dim(SEAT, 6.0), root)
        piece("machine_light", (x0 + 3.0, y, 48.0), (x1 - 3.0, y + side * 0.6, 50.0), LAMP, root)
        piece("tray", (x0 + 1.0, y, 30.0), (x1 - 1.0, y + side * 4.0, 31.2), dim(STEEL, 6.0), root)
        for x in (x0 + 4.0, x1 - 4.0):
            piece("spout", (x - 0.9, y, 38.6), (x + 0.9, y + side * 2.4, 42.0), dim(WHITE, 4.0), root)
        for n, x in enumerate((-15.0, -10.0)):  # cups in stacks on the freezer
            profile = [(1.5, 37.6), (2.0, 46.0 - 2.0 * n)]
            turned("cups", x, side * 4.6, profile, flat(dim((PINK, CREAM)[n], 10.0)), root)
        turned("lamp", -40.0, side * (HALF - 5.0), [(2.4, 57.0), (1.0, 59.4), (0.3, 63.0)], flat(AMBER), root)
        ball("bulb", (-40.0, side * (HALF - 5.0), 56.8), (1.6, 1.6, 1.3), flat(LAMP), root)


def cab(root):
    """The cab behind the open door: its floor, the driver's seat on the left, the steering wheel, the dashboard, and
    the wall to the room with a door in it."""
    back, front = CAB[:2]
    floor(root, back, front)
    half, foot, top = CAB[2:]
    piece("bulkhead", (back - 0.2, -half, foot), (back + 0.1, half, top), dim(GLASS, 6.0), root)
    piece("bulkhead_door", (back - 0.1, -8.0, FLOOR), (back + 0.3, 8.0, 58.0), dim(GLASS, 12.0), root)
    piece("dashboard", (43.0, 0.8 - CAB[2], FLOOR), (50.0, CAB[2] - 0.8, 38.0), dim(SEAT, 8.0), root)
    for low, high in (((26.0, 6.0, 28.0), (37.0, 18.0, 31.4)), ((24.6, 6.4, 31.0), (28.0, 17.6, 50.0))):
        piece("seat", low, high, dim(CHOCOLATE, 6.0), root)
    piece("seat_post", (29.0, 10.0, FLOOR), (34.0, 14.0, 28.0), BLACK, root)
    for side in (LEFT, RIGHT):  # from inside, the open door over there is as dark as the cab
        y = side * (half - 0.1)
        corners = [(DOOR[0], y, foot), (DOOR[1], y, foot), (DOOR[1], y, top), (DOOR[0], y, top)]
        made = car.add("far_door", corners, [(0, 1, 2, 3)], mail.one_way(dim(GLASS, 0.0)), root, lined=False)
        if made.data.polygons[0].normal.y * side < 0.0:
            made.data.flip_normals()
    middle, ring = (41.0, 12.0, 42.0), []
    for reach in (6.2, 4.8):
        for i in range(24):
            a, b = reach * math.cos(math.tau * i / 24), reach * math.sin(math.tau * i / 24)
            ring.append((middle[0] - 0.75 * b, middle[1] + a, middle[2] + 0.66 * b))
    faces = [(i, (i + 1) % 24, 24 + (i + 1) % 24, 24 + i) for i in range(24)]
    car.add("steering", ring, faces, flat(BLACK), root, lined=False)


def seller(root, side):
    """Somebody 1.65 m tall who leans on the counter and holds out a cone: a white shirt, a red apron, a paper cap. One
    stands at either window, since no direction shows both."""
    x = -21.0
    skin, shirt, apron = (car.material(n, c) for n, c in (("skin", SKIN), ("shirt", WHITE), ("apron", RED)))

    def at(along, deep, up):
        """A point so far from the middle of the seller and so far in from the side."""
        return x + along, side * (HALF - deep), up

    for along in (-2.6, 2.6):
        tube("leg", [(at(along, 9.0, FLOOR), 2.2), (at(along, 9.0, 37.0), 2.8)], flat(TROUSERS), root)
    chest = (
        (34.0, 9.4, 4.8, 3.2),
        (40.0, 7.6, 4.9, 3.3),
        (45.0, 5.8, 5.6, 3.1),
        (47.4, 5.0, 4.6, 2.5),
        (48.2, 4.8, 2.0, 1.8),
    )
    van.unlined(car.loft("torso", [round_ring(*at(0.0, d, z), w, t) for z, d, w, t in chest], shirt, root))
    bib = [at(*spot) for spot in ((-3.0, 2.3, 43.6), (3.0, 2.3, 43.6), (4.0, 6.0, 31.0), (-4.0, 6.0, 31.0))]
    car.add("apron", bib, [(0, 1, 2, 3)], flat(RED), root, lined=False)
    tube("neck", [(at(0.0, 4.6, 47.0), 1.7), (at(0.0, 3.6, 50.0), 1.7)], skin, root)
    ball("hair", at(0.0, 4.0, 52.8), (4.0, 3.9, 4.0), flat(HAIR), root)
    ball("head", at(0.0, 2.9, 52.2), (3.5, 3.6, 4.1), skin, root)
    for along in (-1.5, 1.5):
        ball("eye", at(along, -0.45, 52.2), (0.55, 0.4, 0.8), flat(HAIR), root)
    for name, low, high, reach, stuff in (("cap", 54.8, 57.4, 4.0, shirt), ("cap_band", 54.8, 55.8, 4.1, apron)):
        van.unlined(car.loft(name, [round_ring(*at(0.0, 3.4, z), reach, reach) for z in (low, high)], stuff, root))
    # One arm rests on the counter, the other holds the cone out over it.
    tube("sleeve", [(at(5.0, 5.4, 45.8), 1.9), (at(7.2, 4.4, 40.6), 1.8), (at(6.6, 3.4, 38.8), 1.7)], shirt, root)
    tube("arm", [(at(6.6, 3.8, 38.8), 1.4), (at(3.6, -0.6, 37.6), 1.3)], skin, root)
    ball("hand", at(3.0, -1.2, 37.6), (1.7, 1.5, 1.4), skin, root)
    tube("sleeve", [(at(-5.0, 5.4, 45.8), 1.9), (at(-7.4, 4.0, 42.0), 1.8), (at(-8.4, 2.4, 42.0), 1.7)], shirt, root)
    tube("arm", [(at(-8.2, 2.8, 42.0), 1.4), (at(-9.6, 1.6, 43.4), 1.3)], skin, root)
    ball("hand", at(-9.8, 1.4, 43.6), (1.6, 1.5, 1.6), skin, root)
    held = at(-9.8, 1.0, 0.0)
    turned("held", held[0], held[1], [(0.5, 41.6), (1.9, 47.0)], flat(AMBER), root)
    ball("held_ice", (held[0], held[1], 48.6), (2.5, 2.1, 2.4), car.material("held", PINK), root)


def build():
    """Builds the truck and hands back its root, which carries its heading."""
    bpy.data.collections.new(car.UNLINED)
    root = bpy.data.objects.new("truck", None)
    bpy.context.collection.objects.link(root)
    for part in (body, room, cab, mail.glass, flanks, roof, front, rear):
        part(root)
    for side in (LEFT, RIGHT):
        seller(root, side)
    wheels.fit(car, None, root, wheels.DESIGNS["muted"], 0.0, 1)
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

    def span(axis, left_out=(), under=math.inf):
        at = [spot[axis] for name, spot in spots if name not in left_out and spot.z < under]
        return round(max(at) - min(at), 1)

    cone = ("cone", "drip", "scoop")
    return {
        "a metre": METRE,
        "footprint, long and wide, over the bumpers and the tires": [
            span(0, ("step",), 10.0),
            span(1, ("step",), 10.0),
        ],
        "long": span(0),
        "wide over its box": round(2 * HALF, 1),
        "wide over its counters": round(2 * (HALF + COUNTER), 1),
        "wide over its mirrors": span(1),
        "high, to the roof": HIGH,
        "high, over what is on the roof but the cone": span(2, cone),
        "high, with the cone": span(2),
        "the sales window, wide and high": [WINDOW[1] - WINDOW[0], SALES[1] - SALES[0]],
        "the counter's top over the ground and over the floor": [BOARD[1], BOARD[1] - FLOOR],
        "the cab's door, wide and high": [DOOR[1] - DOOR[0], LINTEL - STEP],
        "the rear doors, wide and high": [2 * REAR_DOOR[0], REAR_DOOR[2] - REAR_DOOR[1]],
        "the room inside, high": CAB[4] - FLOOR,
    }


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="ice_cream_truck.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--view", action="append", choices=tuple(CANVASES), help="one direction (repeatable; all)")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size it is rendered at (16)")
    parser.add_argument("--blend", type=Path, help="also save the scene as this .blend file")
    options = parser.parse_args(given)
    canvases = {way: CANVASES[way] for way in options.view or CANVASES}
    press = mail.sized()
    car.set_up = mail.lined(car.set_up)
    van.police.long_shadows = lambda out: press.shadows(van.police, build, {way: (way, False) for way in canvases}, out)
    van.render("ice_cream_truck", build, canvases, options)
    (options.out / "measures.json").write_text(json.dumps(measures(), indent=1) + "\n", encoding="utf-8")


main()
