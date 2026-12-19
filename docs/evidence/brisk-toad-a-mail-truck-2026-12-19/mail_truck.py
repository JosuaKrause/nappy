"""Models a mail truck as large as a real one and renders it in the game's eight directions.

    blender --background --factory-startup --python mail_truck.py -- --out DIR

Run by Blender, with nothing installed beside it. The people and the houses are 25 pixels a metre and so is the truck,
modelled at its own size: a unit here is a pixel of the game. Its nose is toward +x and its left side at positive y,
where the driver sits. The camera, the light, the steps of color, the line, the cut into body and wheels and the long
shadow are those of the other vehicles: `van.py` (brisk-toad) renders it, `sized.py` (how-big-the-vehicles-are) presses
its shadow, and both run from their own folders. `--emblem` is the sign in the blue field on its sides and its rear
door, and `--driven` puts somebody at the wheel.
"""

import argparse
import itertools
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
METRE = 25.0
LEFT, RIGHT = 1.0, -1.0

# Its measures: the box, the nose in front of it and the wheels. The tires stand under the box, so that the box is the
# widest thing but for the mirrors.
NOSE, TAIL, HALF, HIGH, SILL = 78.0, -77.0, 27.2, 2.8 * METRE, 10.6
FOOT, TOP, BROW = 57.0, 50.5, 63.0  # where the windshield starts and ends along it, and how high it ends
HOOD_FRONT, HOOD = 34.8, 39.0  # how high the hood is in front and at the windshield
SNOUT, TIP = HALF - 1.2, NOSE - 2.4  # the nose: half as wide, and its front behind the bumper
AXLES, WHEEL = (59.5, -38.0), 10.0
MIRROR = 3.4  # how far a mirror stands out of the side
# The sliding door of the cab: its two edges, its foot and its top; a person is 44 high.
DOOR, STEP, LINTEL = (23.5, 44.5), 12.0, 62.5
CAB = (21.0, 50.0, HALF - 1.6, 14.0, 61.5)  # the room in the cab: from, to, half as wide, its floor, its ceiling
REAR_DOOR = (20.4, 15.0, 61.0)  # half as wide, its foot and its top
RAIL, BLUE_BAND, RED_BAND = (23.8, 26.2), (27.6, 30.2), (31.4, 34.0)

PAINT, ROOF, RIBS, EDGE = "dbd8cd", "c5c3b9", "b6b5ac", "e6e3d8"
RED, BLUE = "a8483f", "3f5f94"
JOINT, RAIL_PAINT, FLARE = "a3a29b", "b0b0ab", "77797d"
BLACK, STEEL, DARK = "221f28", "8d8f94", "17181d"
CABIN = {"back": "252a32", "floor": "1c1f25", "seat": "3c4658", "dash": "343b45", "wheel": "59626e"}
GLINT = "7d93a6"
HEADLAMP, TAIL_LAMP, WHITE_LAMP, AMBER = "f0dfb4", "c4503c", "e8ddc8", "e0a13c"

# (canvas width, canvas height, empty rows under the drawing).
CANVASES = van.headings(side=(162, 94, 0), aslant=(160, 158, 2), end=(64, 158, 2))


def flat(code):
    return car.material(code, code, flat=True)


def piece(name, low, high, code, root):
    """A box with no lines of its own, between two corners in any order."""
    corners = zip(*(sorted(pair) for pair in zip(low, high, strict=True)), strict=True)
    return car.box(name, *corners, flat(code), root, lined=False)


def on_side(name, side, along, up, code, root, proud=0.14, half=HALF):
    return piece(name, (along[0], side * (half - 0.4), up[0]), (along[1], side * (half + proud), up[1]), code, root)


def frame(name, side, along, up, code, root, wide=0.8, proud=0.12):
    """The gap round something in a side."""
    (x0, x1), (z0, z1) = along, up
    for spot in (((x0, x0 + wide), up), ((x1 - wide, x1), up), (along, (z0, z0 + wide)), (along, (z1 - wide, z1))):
        on_side(name, side, *spot, code, root, proud)


def prism(name, outline, near, far, stuff, root, lined=False):
    """What an outline in x and z sweeps across the truck, from one y to another."""
    count = len(outline)
    vertices = [(x, y, z) for y in (near, far) for x, z in outline]
    faces = [(i, (i + 1) % count, count + (i + 1) % count, count + i) for i in range(count)]
    faces += [tuple(range(count)), tuple(range(count, 2 * count))]
    return car.add(name, vertices, faces, stuff, root, lined)


def lamp(name, x, out, y, z, radius, code, root, ring=None):
    """A round lamp on an end of the truck, 1 its nose and -1 its tail, in a ring when given its color."""
    for reach, proud, color in ((radius + 0.7, 0.4, ring), (radius, 0.8, code)):
        if color:
            rim = [(reach * math.cos(math.tau * i / 24), reach * math.sin(math.tau * i / 24)) for i in range(24)]
            vertices = [(x + out * d, y + a, z + b) for d in (-0.3, proud) for a, b in rim]
            faces = [(i, (i + 1) % 24, 24 + (i + 1) % 24, 24 + i) for i in range(24)]
            car.add(name, vertices, [*faces, tuple(range(24)), tuple(range(24, 48))], flat(color), root, lined=False)


def cut(skins, cutter):
    """Takes a thing out of the skins. What the cut leaves has the thing's own color."""
    cutter.hide_render = True
    for skin in skins:
        hollow = skin.modifiers.new(cutter.name, "BOOLEAN")
        hollow.operation, hollow.solver, hollow.object = "DIFFERENCE", "EXACT", cutter
        hollow.material_mode = "TRANSFER"


def settled(skin):
    """Makes the cuts part of the skin and marks its folds. Left to find them, the line tool draws lines across a flat
    side that is cut in several places; so each flat side is made one face, the edges between two that meet at more than
    40 degrees are marked, and `lined()` has only the marked ones drawn."""
    bpy.context.view_layer.update()
    mesh = bpy.data.meshes.new_from_object(skin.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    work = bmesh.new()
    work.from_mesh(mesh)
    bmesh.ops.remove_doubles(work, verts=work.verts, dist=0.02)
    bmesh.ops.dissolve_degenerate(work, edges=work.edges, dist=0.02)
    bmesh.ops.dissolve_limit(
        work, verts=work.verts, edges=work.edges, angle_limit=math.radians(0.5), delimit={"MATERIAL"}
    )
    marked = work.edges.layers.bool.new("freestyle_edge")
    for edge in work.edges:
        fold = len(edge.link_faces) == 2 and edge.calc_face_angle() > math.radians(40.0)
        edge[marked] = fold and min(end.co.z for end in edge.verts) < HIGH - 2.0
    bmesh.ops.triangulate(work, faces=work.faces, quad_method="BEAUTY", ngon_method="BEAUTY")
    work.to_mesh(mesh)
    work.free()
    skin.modifiers.clear()
    skin.data = mesh
    van.unlined(skin)


def lined(set_up):
    """The scene as the other vehicles have it, with the marked edges drawn in the same line."""

    def made(scale):
        scene = set_up(scale)
        lines = bpy.context.view_layer.freestyle_settings.linesets
        marks = lines.new("marks")
        for kind in ("silhouette", "border", "crease", "contour", "external_contour"):
            setattr(marks, f"select_{kind}", False)
        marks.select_edge_mark = True
        marks.linestyle = lines["folds"].linestyle
        return scene

    return made


def windshield(across, up, lift=0.0):
    """A point on the windshield: -1 to 1 across it, 0 to 1 from its foot to its top."""
    z = HOOD + 0.8 + (BROW - 1.6 - HOOD) * up
    return FOOT + (TOP - FOOT) * (z - HOOD) / (BROW - HOOD) + lift, across * (HALF - 2.6), z


# ----------------------------------------------------------------------------------- the body ---


def bodies(root):
    """The box and the nose, each one skin, with the wheels in their arches, the cab's room and the windows cut out."""
    paint = car.material("paint", PAINT)

    def box(front, height, inset=0.0):
        return car.plan(front, TAIL + inset, HALF - inset, 1.5, height)

    def nose(front, height, inset=0.0):
        return car.plan(front, 45.0, SNOUT - inset, 3.6, height)

    rings = [box(FOOT, SILL), box(FOOT, HOOD), box(TOP, BROW), box(TOP - 1.0, HIGH - 1.4)]
    body = car.loft("body", [*rings, box(TOP - 2.8, HIGH, 1.9)], paint, root)
    # The fold under the roof as a strip: seen aslant, the line tool breaks a long line here into dashes.
    strip = [car.plan(TOP - 0.7, TAIL - 0.12, HALF + 0.12, 1.5, HIGH - up) for up in (2.1, 1.35)]
    van.unlined(car.loft("eave", strip, flat(car.LINE_INSIDE), root))
    rings = [nose(TIP - 1.2, SILL + 1.0, 0.8), nose(TIP, SILL + 3.0), nose(TIP, HOOD_FRONT - 1.6)]
    snout = car.loft("body", [*rings, nose(TIP - 1.8, HOOD_FRONT, 0.6), nose(FOOT - 1.0, HOOD + 0.2, 0.8)], paint, root)
    tire = flat(car.TYRE)
    for x in AXLES:
        # As in the plain van: the arches go through from side to side.
        cut([body, snout], car.disc("arch", x, -HALF - 3.0, HALF + 3.0, WHEEL, WHEEL + 1.7, tire, root))
        car.disc("well", x, 6.0 - HALF, HALF - 6.0, WHEEL + 1.6, WHEEL + 1.5, tire, root, lined=False)
        for side in (LEFT, RIGHT):
            wheel(root, x, side)
    back, front, half, floor, ceiling = CAB
    # The end of the nose reaches into the cab, so the room is cut out of it too.
    room = car.box("arch_cab", (back, -half, floor), (front, half, ceiling), flat(CABIN["back"]), root, False)
    cut([body, snout], room)
    glass = [(44.0, HOOD + 0.8), (64.0, HOOD + 0.8), (64.0, BROW - 0.8), (44.0, BROW - 0.8)]
    cut([body], prism("arch_windshield", glass, 2.6 - HALF, HALF - 2.6, flat(CABIN["dash"]), root))
    for side in (LEFT, RIGHT):
        for n, window in enumerate(WINDOWS):
            near, far = side * (HALF - 3.0), side * (HALF + 3.0)
            cut([body], prism(f"arch_window_{n}", window, near, far, flat(CABIN["floor"]), root))
    wide, low, top = REAR_DOOR
    door = car.box("arch_door", (TAIL - 3.0, -wide, low), (TAIL + 1.8, wide, top), flat(JOINT), root, False)
    cut([body], door)
    for skin in (body, snout):
        settled(skin)


# The window of the sliding door, and the small one between the door and the windshield, whose front edge leans with it.
WINDOWS = (
    ((DOOR[0] + 2.6, 40.0), (DOOR[1] - 2.2, 40.0), (DOOR[1] - 2.2, LINTEL - 2.6), (DOOR[0] + 2.6, LINTEL - 2.6)),
    ((DOOR[1] + 1.6, 41.0), (FOOT - 3.0, 41.0), (TOP - 1.8, BROW - 3.4), (DOOR[1] + 1.6, BROW - 3.4)),
)


def one_way(code):
    """Glass that is clear from outside and dark from inside: nobody sees through one window and out of another."""
    made = flat(code)
    nodes, links = made.node_tree.nodes, made.node_tree.links
    out, glow = (next(n for n in nodes if n.type == kind) for kind in ("OUTPUT_MATERIAL", "EMISSION"))
    clear, side, mixed = (nodes.new(f"ShaderNode{kind}") for kind in ("BsdfTransparent", "NewGeometry", "MixShader"))
    links.new(side.outputs["Backfacing"], mixed.inputs[0])
    links.new(clear.outputs[0], mixed.inputs[1])
    links.new(glow.outputs[0], mixed.inputs[2])
    links.new(mixed.outputs[0], out.inputs["Surface"])
    return made


def glass(root):
    """A pane in each window, its face outward."""
    panes = [([windshield(*at) for at in ((-1, -0.04), (1, -0.04), (1, 1.04), (-1, 1.04))], (1.0, 0.0, 0.0))]
    for side in (LEFT, RIGHT):
        panes += [([(x, side * (HALF - 0.8), z) for x, z in window], (0.0, side, 0.0)) for window in WINDOWS]
    for corners, outward in panes:
        made = car.add("pane", corners, [(0, 1, 2, 3)], one_way(CABIN["floor"]), root, lined=False)
        if made.data.polygons[0].normal.dot(outward) < 0.0:
            made.data.flip_normals()


def wheel(root, x, side):
    """A tire with its rim set back in it and a hub that stands out, as a truck's wheel in front; behind, a deep rim."""
    outside, front = side * (HALF - 0.5), x > 0.0
    car.disc("wheel", x, side * (HALF - 8.0), outside, WHEEL, WHEEL, flat(car.TYRE), root, lined=False)
    shallow, deep = ((0.62, STEEL), (0.50, "6f7177"), (0.24, STEEL)), ((0.60, "5d5f66"), (0.46, DARK), (0.22, STEEL))
    rings = shallow if front else deep
    for n, (share, code) in enumerate(rings):
        reach = outside + side * 0.1 * (n + 1)
        car.disc("hub", x, outside, reach, WHEEL, WHEEL * share, flat(code), root, lined=False)


def cab(root):
    """What is in the cab, dark behind the glass: the door to the hold, the driver's seat, a tray for the mail and the
    steering wheel; and two streaks of light on the windshield and one on each door's window."""
    back, floor = CAB[0], CAB[3]
    piece("bulkhead_door", (back - 0.1, -9.0, floor), (back + 0.3, 9.0, 57.0), CABIN["floor"], root)
    for low, high in (((30.0, 6.0, 25.0), (40.0, 18.0, 29.0)), ((29.0, 6.5, 29.0), (32.0, 17.5, 47.0))):
        piece("seat", low, high, CABIN["seat"], root)
    piece("seat_post", (33.0, 10.0, floor), (37.0, 14.0, 25.0), CABIN["floor"], root)
    piece("tray", (38.0, -22.0, 31.0), (49.0, -6.0, 33.5), CABIN["seat"], root)
    piece("letters", (40.0, -20.0, 33.5), (47.0, -9.0, 37.5), "8f8c82", root)
    middle, ring = (46.6, 12.0, 41.0), []
    for reach in (6.2, 4.8):
        for i in range(24):
            a, b = reach * math.cos(math.tau * i / 24), reach * math.sin(math.tau * i / 24)
            ring.append((middle[0] - 0.75 * b, middle[1] + a, middle[2] + 0.66 * b))
    faces = [(i, (i + 1) % 24, 24 + (i + 1) % 24, 24 + i) for i in range(24)]
    car.add("steering", ring, faces, flat(CABIN["wheel"]), root, lined=False)
    for start, wide in ((-0.74, 0.22), (-0.42, 0.09)):
        streak = [(start, 0.03), (start + wide, 0.03), (start + wide + 0.34, 0.97), (start + 0.34, 0.97)]
        van.unlined(car.pane("glint", [windshield(*at) for at in streak], flat(GLINT), root, 0.02))
    for side in (LEFT, RIGHT):
        y = side * (HALF - 0.3)
        streak = [(28.4, 40.4), (31.8, 40.4), (39.4, 59.5), (36.0, 59.5)]
        car.add("glint", [(x, y, z) for x, z in streak], [(0, 1, 2, 3)], flat(GLINT), root, lined=False)


def driver(root):
    """Somebody in the driver's seat as dim as the cab, with a cap and both hands on the wheel."""
    coat, skin, cap = "566a8c", "b08a70", "2c3b5c"
    piece("driver", (32.0, 6.6, 29.0), (38.0, 17.4, 42.0), coat, root)
    for y in (7.4, 16.6):
        sleeve = [(37.0, y, 38.6), (37.0, y, 41.6), (45.0, y, 41.4), (45.0, y, 39.4)]
        for lift in (-0.9, 0.9):
            car.add("driver", [(x, b + lift, z) for x, b, z in sleeve], [(0, 1, 2, 3)], flat(coat), root, lined=False)
        car.add(
            "driver", [(x, y + lift, z) for lift in (-0.9, 0.9) for x, _y, z in sleeve[1:3]],
            [(0, 1, 3, 2)], flat(coat), root, lined=False,
        )  # fmt: skip
        piece("driver", (44.4, y - 1.1, 39.2), (46.2, y + 1.1, 42.0), skin, root)
    for code, heights in ((skin, ((41.6, 2.4), (43.8, 3.4), (48.2, 3.5))), (cap, ((47.6, 3.9), (50.4, 3.6)))):
        rings = [[Vector((36.0 + a, 12.0 + b, z)) for a, b in round_field(reach, 16)] for z, reach in heights]
        van.unlined(car.loft("driver", rings, flat(code), root))
    piece("driver", (38.0, 9.0, 47.6), (41.4, 15.0, 48.2), "222e48", root)


def sides(root):
    """On both sides alike: the bands, the rail that keeps the hold from rubbing, the sliding door, the seams of the
    hold, the flare over the rear wheel, the step and the mirror."""
    for side in (LEFT, RIGHT):
        for (low, top), code in ((BLUE_BAND, BLUE), (RED_BAND, RED)):
            on_side("band", side, (TAIL + 1.8, FOOT - 0.4), (low, top), code, root, 0.1)
            on_side("band", side, (FOOT - 0.6, TIP - 4.5), (low, top), code, root, 0.12, SNOUT)
        on_side("rail", side, (TAIL + 2.0, DOOR[0] - 2.0), RAIL, RAIL_PAINT, root, 0.9)
        on_side("rail_shade", side, (TAIL + 2.0, DOOR[0] - 2.0), (RAIL[0] - 1.0, RAIL[0]), STEEL, root, 0.12)
        on_side("seam", side, (DOOR[0] - 1.6, DOOR[0] - 0.8), (SILL + 1.0, HIGH - 3.0), JOINT, root, 0.11)
        on_side("seam", side, (TAIL + 2.0, DOOR[0] - 1.6), (HIGH - 4.2, HIGH - 3.4), JOINT, root, 0.11)
        frame("door", side, DOOR, (STEP, LINTEL), car.LINE_INSIDE, root)
        on_side("door_handle", side, (DOOR[1] - 3.4, DOOR[1] - 2.0), (35.4, 39.4), BLACK, root, 0.7)
        piece("step", (DOOR[0], side * (HALF - 6.0), 8.2), (DOOR[1], side * (HALF - 0.1), 10.8), BLACK, root)
        piece("tank", (-14.0, side * 10.0, 6.0), (12.0, side * (HALF - 4.0), SILL + 0.2), BLACK, root)
        flare(root, side)
        near, far = side * (HALF + 0.9), side * (HALF + MIRROR)
        piece("mirror", (TOP + 1.2, near, 44.0), (TOP + 3.0, far, 55.0), BLACK, root)
        for z in (45.0, 53.0):
            piece("mirror_arm", (TOP - 1.0, side * (HALF - 0.4), z), (TOP + 2.0, near + side, z + 1.0), BLACK, root)
        # A small lamp at each end of the box, amber in front and red behind.
        on_side("side_lamp", side, (TAIL + 3.0, TAIL + 5.0), (15.6, 17.6), TAIL_LAMP, root, 0.4)
        on_side("side_lamp", side, (TIP - 8.0, TIP - 5.4), (23.0, 25.0), AMBER, root, 0.5, SNOUT)


def flare(root, side):
    """The rubber lip over the rear wheel's arch."""
    x, inner, outer, steps = AXLES[1], WHEEL + 1.5, WHEEL + 3.4, 18
    turn = [math.pi * i / steps for i in range(steps + 1)]
    outline = [(x + r * math.cos(a), WHEEL + 0.8 + r * math.sin(a)) for r in (inner, outer) for a in turn]
    count, near, far = len(turn), side * (HALF - 0.3), side * (HALF + 1.0)
    vertices = [(a, y, z) for y in (near, far) for a, z in outline]
    faces = []
    for i in range(steps):
        a, b, c, d = i, i + 1, count + i + 1, count + i
        faces += [(a, b, c, d), *((2 * count + v for v in (a, b, c, d)),)]
        faces += [(a, b, 2 * count + b, 2 * count + a), (d, c, 2 * count + c, 2 * count + d)]
    car.add("flare", vertices, [tuple(face) for face in faces], flat(FLARE), root, lined=False)


def roof(root):
    """Its sheets with a rib over each joint, a raised edge, and a vent at the back."""
    rear, front, half = TAIL + 2.6, TOP - 4.4, HALF - 2.6
    deck = [(rear, -half, HIGH), (front, -half, HIGH), (front, half, HIGH), (rear, half, HIGH)]
    van.unlined(car.pane("deck", deck, car.material("roof", ROOF), root, 0.05))
    for low, far in (
        ((rear, -half), (front, 1.6 - half)),
        ((rear, half - 1.6), (front, half)),
        ((rear, -half), (rear + 1.8, half)),
        ((front - 1.8, -half), (front, half)),
    ):
        piece("rim", (*low, HIGH), (*far, HIGH + 0.6), EDGE, root)
    for n in range(5):
        x = rear + (front - rear) * (n + 1) / 6
        piece("rib", (x - 0.6, 1.6 - half, HIGH), (x + 0.6, half - 1.6, HIGH + 0.4), RIBS, root)
    piece("vent", (rear + 24.4, -5.0, HIGH), (rear + 33.6, 5.0, HIGH + 2.4), STEEL, root)
    piece("vent_lid", (rear + 24.0, -5.4, HIGH + 2.4), (rear + 34.0, 5.4, HIGH + 3.0), RIBS, root)


def front(root):
    """The grille, round headlamps with the blinkers under them, the bumper, the wipers and the lamps over the glass."""
    for (low, top), code in ((BLUE_BAND, BLUE), (RED_BAND, RED)):
        piece("band", (TIP - 0.4, 5.6 - SNOUT, low), (TIP + 0.1, SNOUT - 5.6, min(top, HOOD_FRONT - 1.8)), code, root)
        for side in (LEFT, RIGHT):  # round the corner from the front to the side
            near, far = (TIP - 4.7, side * (SNOUT + 0.1)), (TIP + 0.1, side * (SNOUT - 5.7))
            bend = (TIP - 1.2, side * (SNOUT - 1.7))
            high = min(top, HOOD_FRONT - 1.8)
            for a, b in ((near, bend), (bend, far)):
                van.unlined(car.pane("band", [(*a, low), (*b, low), (*b, high), (*a, high)], flat(code), root, 0.15))
    for side in (LEFT, RIGHT):  # the edge of the hood's lid
        lid = [(TIP - 2.4, 19.0, HOOD_FRONT + 0.1), (TIP - 2.4, 19.8, HOOD_FRONT + 0.1)]
        lid += [(FOOT + 0.6, 21.8, HOOD + 0.2), (FOOT + 0.6, 21.0, HOOD + 0.2)]
        van.unlined(car.pane("lid", [(x, side * y, z) for x, y, z in lid], flat(JOINT), root, 0.1))
    piece("grille", (TIP - 1.0, -12.0, 15.5), (TIP + 0.3, 12.0, 25.4), BLACK, root)
    for z in (17.6, 20.2, 22.8):
        piece("slat", (TIP, -11.2, z), (TIP + 0.6, 11.2, z + 0.9), STEEL, root)
    for side in (LEFT, RIGHT):
        lamp("headlamp", TIP, 1.0, side * 17.0, 21.6, 3.0, HEADLAMP, root, STEEL)
        piece("blinker", (TIP - 0.4, side * 14.4, 14.6), (TIP + 0.5, side * 19.6, 16.8), AMBER, root)
        x, y, z = windshield(0.0, 0.0, 0.3)
        arm = [(x, side * 3.0, z), (x, side * 4.0, z)]
        x, y, z = windshield(0.0, 0.42, 0.3)
        arm += [(x, side * 14.6, z), (x, side * 13.6, z)]
        car.add("wiper", arm, [(0, 1, 2, 3)], flat(BLACK), root, lined=False)
    for y in (-16.0, -4.5, 0.0, 4.5, 16.0):
        piece("top_lamp", (TOP - 1.6, y - 1.1, 65.0), (TOP + 0.6, y + 1.1, 66.8), AMBER, root)
    piece("bumper", (NOSE - 3.4, 1.0 - HALF, 10.0), (NOSE, HALF - 1.0, 14.0), BLACK, root)
    piece("bumper_side", (NOSE - 10.0, 1.4 - HALF, 10.0), (NOSE - 3.0, HALF - 1.4, 13.6), BLACK, root)


def rear(root, emblem):
    """The door that rolls up, set into its frame, three round lamps on either post and the step that is the bumper."""
    wide, low, top = REAR_DOOR
    inside, sheets = TAIL + 1.6, 5
    tall = (top - low) / sheets
    for n in range(sheets):
        z = low + n * tall
        piece("sheet", (inside, 0.6 - wide, z + 0.5), (TAIL + 2.6, wide - 0.6, z + tall - 0.4), PAINT, root)
    piece("rolled", (TAIL + 0.6, -wide, top - 1.6), (TAIL + 2.6, wide, top), JOINT, root)
    for (low_band, top_band), code in ((BLUE_BAND, BLUE), (RED_BAND, RED)):
        piece("band", (inside - 0.1, 0.6 - wide, low_band), (TAIL + 2.0, wide - 0.6, top_band), code, root)
        for side in (LEFT, RIGHT):
            across = (side * wide, side * (HALF - 0.8))
            piece("band", (TAIL - 0.12, across[0], low_band), (TAIL + 0.4, across[1], top_band), code, root)
    piece("lock", (inside - 0.8, -1.6, 24.0), (TAIL + 2.0, 1.6, 26.4), STEEL, root)
    piece("strap", (inside - 0.5, -13.6, 16.0), (TAIL + 2.0, -12.6, 23.0), BLACK, root)
    for side in (LEFT, RIGHT):
        for z, code in ((50.6, TAIL_LAMP), (45.2, TAIL_LAMP), (39.8, WHITE_LAMP)):
            lamp("rear_lamp", TAIL, -1.0, side * 23.8, z, 1.9, code, root, BLACK)
        piece("grip", (TAIL - 0.9, side * 21.4, 19.0), (TAIL, side * 22.4, 25.0), STEEL, root)
    for y in (-4.0, 0.0, 4.0):
        piece("top_lamp", (TAIL - 0.5, y - 1.2, 64.4), (TAIL + 0.4, y + 1.2, 66.2), TAIL_LAMP, root)
    piece("bumper", (TAIL - 3.0, 0.4 - HALF, 8.6), (TAIL + 2.0, HALF - 0.4, 12.4), BLACK, root)
    piece("bumper_tread", (TAIL - 2.6, 1.4 - HALF, 12.4), (TAIL - 0.2, HALF - 1.4, 12.6), STEEL, root)
    sign(root, emblem, lambda a, b, lift: (inside - lift, -a, 49.6 + 0.84 * b), 0.82)


# --------------------------------------------------------------------------------- the emblem ---


def round_field(reach, points=40):
    return [(reach * math.cos(math.tau * i / points), reach * math.sin(math.tau * i / points)) for i in range(points)]


def stroke(a, b, wide):
    """A straight stroke from one point to another."""
    dx, dy = b[0] - a[0], b[1] - a[1]
    long = math.hypot(dx, dy)
    nx, ny = -dy / long * wide / 2, dx / long * wide / 2
    return [(a[0] + nx, a[1] + ny), (b[0] + nx, b[1] + ny), (b[0] - nx, b[1] - ny), (a[0] - nx, a[1] - ny)]


def arc(middle, reach, wide, start, end, steps=20):
    """A bent stroke as short straight ones."""
    at = [math.radians(start + (end - start) * i / steps) for i in range(steps + 1)]
    spots = [(middle[0] + reach * math.cos(a), middle[1] + reach * math.sin(a)) for a in at]
    return [stroke(a, b, wide) for a, b in itertools.pairwise(spots)]


# In a field 12 in radius, to the right the way the truck drives: shapes laid over each other, white or blue.
EMBLEMS = {
    # A letter with its flap shut.
    "envelope": [
        (PAINT, [(-8.4, -5.4), (8.4, -5.4), (8.4, 5.6), (-8.4, 5.6)]),
        (BLUE, stroke((-8.6, 5.4), (0.4, -1.2), 1.7)),
        (BLUE, stroke((8.6, 5.4), (-0.4, -1.2), 1.7)),
    ],
    # A coiled horn, its bell forward.
    "horn": [
        *((PAINT, one) for one in arc((-1.4, -0.4), 4.6, 2.2, 0, 360)),
        (PAINT, stroke((-9.4, 4.2), (-1.4, 4.2), 2.0)),
        (PAINT, [(-1.4, -6.0), (4.6, -5.4), (9.2, -8.0), (9.2, 1.0), (4.6, -2.4), (-1.4, -3.8)]),
    ],
    # A small bird flying with a letter in its beak.
    "bird": [
        (PAINT, [(-10.0, -3.6), (-3.0, -1.0), (2.6, 2.0), (6.4, 1.6), (4.2, -2.4), (-1.0, -5.0), (-6.0, -5.0)]),
        (PAINT, [(-2.6, -1.6), (3.0, 0.6), (-1.6, 9.4), (-5.4, 7.0)]),
        (PAINT, [(6.4, -4.6), (11.0, -4.6), (11.0, -1.2), (6.4, -1.2)]),
        (PAINT, stroke((5.0, 0.8), (8.0, -1.4), 1.2)),
    ],
}


def sign(root, emblem, spot, share):
    """The emblem where `spot(a, b, lift)` puts a point of it, `share` of its whole size."""
    for n, (code, outline) in enumerate([(BLUE, round_field(12.0)), *EMBLEMS[emblem]]):
        points = [spot(a * share, b * share, 0.14 + 0.05 * n) for a, b in outline]
        car.add("sign", points, [tuple(range(len(points)))], flat(code), root, lined=False)


def build(emblem="envelope", driven=False):
    """Builds the truck and hands back its root, which carries its heading."""
    bpy.data.collections.new(car.UNLINED)
    root = bpy.data.objects.new("truck", None)
    bpy.context.collection.objects.link(root)
    for part in (bodies, cab, glass, sides, roof, front):
        part(root)
    rear(root, emblem)
    if driven:
        driver(root)
    for side in (LEFT, RIGHT):
        sign(root, emblem, lambda a, b, lift, side=side: (3.0 + a, side * (HALF + lift), 49.6 + b), 1.0)
    return root


def measures():
    """What it covers and how high it is, read off the model in pixels of the game, 25 to a metre."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    root = build()
    spots = [
        (part.name.split(".")[0], vertex.co)
        for part in root.children
        if part.type == "MESH" and not part.name.startswith("arch")
        for vertex in part.data.vertices
    ]

    def span(axis, left_out=()):
        at = [spot[axis] for name, spot in spots if name not in left_out]
        return round(max(at) - min(at), 1)

    mirrors = ("mirror", "mirror_arm")
    return {
        "a metre": METRE,
        "long": span(0),
        "wide over its box": round(2 * HALF, 1),
        "wide over rail and flares": span(1, mirrors),
        "wide over its mirrors": span(1),
        "high": span(2),
        "the cab's door, wide and high": [DOOR[1] - DOOR[0], LINTEL - STEP],
        "the rear door, wide and high": [2 * REAR_DOOR[0], REAR_DOOR[2] - REAR_DOOR[1]],
        "the cab inside, high": CAB[4] - CAB[3],
    }


def sized():
    """The script that presses a vehicle's shadow and finds the spot it stands on, without its closing lines."""
    path = EVIDENCE / "how-big-the-vehicles-are-2026-12-14" / "sized.py"
    module = types.ModuleType("sized")
    module.__file__ = str(path)
    exec(compile(path.read_text(encoding="utf-8").removesuffix("main()\n"), str(path), "exec"), module.__dict__)
    return module


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="mail_truck.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--emblem", choices=tuple(EMBLEMS), default="envelope", help="the sign on it (envelope)")
    parser.add_argument("--view", action="append", choices=tuple(CANVASES), help="one direction (repeatable; all)")
    parser.add_argument("--driven", action="store_true", help="with a driver")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size it is rendered at (16)")
    parser.add_argument("--blend", type=Path, help="also save the scene as this .blend file")
    options = parser.parse_args(given)
    canvases = {way: CANVASES[way] for way in options.view or CANVASES}
    ways = {way: (way, False) for way in canvases}

    def made():
        return build(options.emblem, options.driven)

    press = sized()
    car.set_up = lined(car.set_up)
    van.police.long_shadows = lambda out: press.shadows(van.police, made, ways, out)
    van.render("mail_truck", made, canvases, options)
    (options.out / "measures.json").write_text(json.dumps(measures(), indent=1) + "\n", encoding="utf-8")


main()
