"""Models the ice cream truck and renders it in the game's eight directions.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python ice_cream_van.py -- --out DIR

The body is its own, a tall step van after the photo of a real one: a short hood, an upright windshield in two parts,
a sliding door that stands open behind it, and in the side an open sales window with a counter and a room behind. The
camera, the light, the steps of color, the lines, the cut into parts and the long shadow are those of the delivery van
(`van.py`, brisk-toad), the small helpers the boxy delivery truck's (`boxy_truck.py`, brisk-toad) and the spokes the
crowd car's (`wheels.py`, busy-koala), run from their own folders; nothing of them is copied.

Under DIR there is a folder for each of `VERSIONS`. In each, `ice_cream_van_<direction>.png`, the same finer in
`large/`, and the truck's long shadow in `shadow/`.
"""

import argparse
import functools
import math
import sys
import types
from dataclasses import dataclass
from pathlib import Path

import bmesh
import bpy

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(EVIDENCE / "brisk-toad-blender-delivery-van-2026-12-14"))

import van  # noqa: E402

car = van.car
boxy = van.police.script(EVIDENCE / "brisk-toad-boxy-delivery-truck-2026-12-14" / "boxy_truck.py", "boxy_truck")
flat, shade = boxy.flat, boxy.shade

RIGHT, LEFT = -1.0, 1.0

# The measures, in the game's pixels, the nose toward +x and the right side at negative y: as long and as wide as
# today's (`ice_cream_van.svg` and `ice_cream_van_front.svg`).
NOSE, REAR, HALF = 21.6, -21.6, 12.4
SILL, EAVES, ROOF = car.SILL, 27.4, 29.6
# The middle of a wheel seen from the side is the middle of a pixel, so that an upright spoke fills one column.
AXLES, WHEEL, PROUD, CLEAR = (14.5, -12.5), 4.8, 0.15, 0.1
# The hood's front edge, the windshield's foot and its top: how far along, and how high.
LIP, FOOT, TOP = (NOSE - 0.5, 11.4), (15.8, 15.0), (14.0, 25.4)
BAND, STRIPE = 9.0, (9.5, 11.5)  # how high the dark band goes, and the line over it
# Along each side from the front: the window beside the windshield, the open door, its leaf slid back, the painted
# sundae, the sales window with the panels of pictures at its end, and the painted cone.
QUARTER, DOOR, LEAF = (10.7, 13.4), (5.6, 9.9), (0.9, 5.4)
SUNDAE, WINDOW, PANELS, PICTURE = -1.0, (-12.3, -3.6), (-16.2, -12.8), -18.8
SALES, BOARD = (14.5, 25.2), (13.6, 14.5)  # the sales window from sill to top, and the counter's board
DOOR_TOP, STEP, CAB_FLOOR = 25.4, 4.8, 8.4
# The room behind and the cab: the wall between them, the rear wall, the walls from the middle, floor and ceiling.
BULKHEAD, ROOM_REAR, WALL, DECK, CEILING = (-0.6, 0.0), -20.4, HALF - 1.0, 10.4, 26.4
CONE = -4.5  # where along the roof the big cone stands

# From `art/events/ice_cream_van*.svg`: the body, its darker part, the roof and the scoop, the cone, the line and the
# tail lamps, the glass, the black of the bumpers, the bars of the grille.
BLUE, DEEP, CREAM, AMBER, RED = "7fc0d4", "5a93a6", "e8ddc8", "e8b64a", "c4503c"
GLASS, BLACK, BARS = "2f3742", "221f28", "8a95a4"
# What today's has no color for.
STEEL, FLOOR, LINING, SEAT = "b4bcc2", "8a8078", "6f8f98", "4d4a52"
PINK, CHOCOLATE, PALE = "d98c94", "7a4a3c", "d3e3e6"
SKIN, HAIR, LAMP = "d9a878", "3a2b26", "f6dba1"  # the first two from the crowd's walkers


@dataclass(frozen=True)
class Paint:
    """What the truck is painted in."""

    body: str = BLUE
    hood: str = BLUE
    band: str = DEEP
    line: str = RED
    edge: str = CREAM  # the rounded edge of the roof
    deck: str = "d3c9b5"
    bumper: str = BLACK
    doors: str = DEEP


@dataclass(frozen=True)
class Version:
    """One way to build the truck: its paint, and whether somebody sells from it."""

    paint: Paint = Paint()
    seller: bool = False


WHITE = Paint("ece8e0", "ece8e0", "2f6788", "f6f3ec", "f4f1ea", "a9a69f", "3a7ba0", "ece8e0")
VERSIONS = {
    "without": Version(),
    "seller": Version(seller=True),
    "white": Version(WHITE),
}

# (canvas width, canvas height, empty rows under the drawing).
CANVASES = van.headings(side=(48, 47, 0), aslant=(56, 62, 2), end=(34, 60, 2))
SIDES = {RIGHT: ("east", "south-east", "north-east", "south", "north"), LEFT: ("west", "south-west", "north-west")}
BLOCK = [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]


def wheels_script():
    """The spokes' script as a module, without the two lines that run it."""
    path = EVIDENCE / "busy-koala-wheels-with-spokes-2026-12-14" / "wheels.py"
    made = types.ModuleType("wheels")
    made.__file__ = str(path)
    sys.modules["wheels"] = made
    text = path.read_text(encoding="utf-8").removesuffix("options = arguments()\nmain()\n")
    exec(compile(text, str(path), "exec"), made.__dict__)
    made.on_a_pixel = lambda *_: 0.0
    return made


wheels = wheels_script()


class Build:
    """The truck in the making: its root, its paint, and pieces placed by their distance out of one side's sheet."""

    def __init__(self, paint):
        self.paint = paint
        bpy.data.collections.new(car.UNLINED)
        self.root = bpy.data.objects.new("van", None)
        bpy.context.collection.objects.link(self.root)

    def box(self, name, along, across, up, stuff, lined=False):
        (x0, x1), (y0, y1), (z0, z1) = (sorted(pair) for pair in (along, across, up))
        return car.box(name, (x0, y0, z0), (x1, y1, z1), stuff, self.root, lined)

    def on(self, name, side, along, out, up, stuff, lined=False):
        """A box on one side of the truck: `out` counts from the side's sheet, outward."""
        return self.box(name, along, [side * (HALF + far) for far in out], up, stuff, lined)

    def solid(self, name, points, faces, stuff, lined=False):
        return car.add(name, points, faces, stuff, self.root, lined)

    def rod(self, name, start, end, stuff, thick=0.5):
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

    def turned(self, name, middle, profile, stuff, lined=False, way=2):
        """A skin turned round a line through `middle`, upright or, with `way` 0, along the truck: `profile` gives
        radius and place on that line."""
        sides, points = 32, []
        for radius, far in profile:
            for n in range(sides):
                one, two = radius * math.cos(math.tau * n / sides), radius * math.sin(math.tau * n / sides)
                points.append(
                    (middle[0] + one, middle[1] + two, far) if way else (far, middle[0] + one, middle[1] + two)
                )
        faces = [
            (a * sides + n, a * sides + (n + 1) % sides, (a + 1) * sides + (n + 1) % sides, (a + 1) * sides + n)
            for a in range(len(profile) - 1)
            for n in range(sides)
        ]
        ends = [tuple(range(sides)), tuple(range((len(profile) - 1) * sides, len(profile) * sides))]
        return self.solid(name, points, faces + ends, stuff, lined)

    def painted(self, name, side, shapes):
        """Flat shapes painted on one side, each over the one before: a color and its corners, along and up."""
        for n, (code, corners) in enumerate(shapes):
            points = [(x, side * (HALF + 0.2 + 0.03 * n), z) for x, z in corners]
            self.solid(name, points, [tuple(range(len(points)))], flat(code))

    def ball(self, name, at, size, stuff, lined=False):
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
        made.parent = self.root
        bpy.context.collection.objects.link(made)
        return made if lined else van.unlined(made)

    def cut(self, targets, cutter):
        """Takes a piece out of others, which wear its color where it was cut. What only cuts is called an arch: the
        scripts this one runs show every other piece."""
        cutter.name = f"arch_{cutter.name}"
        cutter.hide_render = True
        for target in targets:
            taken = target.modifiers.new(cutter.name, "BOOLEAN")
            taken.operation, taken.solver, taken.object = "DIFFERENCE", "EXACT", cutter
            taken.material_mode = "TRANSFER"


# ---------------------------------------------------------------- the outside ---


def circle(x, z, radius, start=0.0, end=math.tau, count=24):
    """The corners of a round or of a part of one."""
    return [
        (
            x + radius * math.cos(start + (end - start) * n / count),
            z + radius * math.sin(start + (end - start) * n / count),
        )
        for n in range(count + (end - start < math.tau))
    ]


def shell(made):
    """The box and the hood, the dark band round both, the roof's edge; and the rooms and the wheels cut out of them."""
    paint, line = made.paint, flat(car.LINE_INSIDE)

    def box(front, up, inset=0.0):
        return car.plan(front, REAR + inset, HALF - inset, 1.1, up)

    def hood(front, up, inset=0.0):
        return car.plan(front, 13.0, HALF - 0.3 - inset, 2.0, up)

    body_paint, hood_paint, band_paint = (
        car.material(name, code) for name, code in (("body", paint.body), ("hood", paint.hood), ("band", paint.band))
    )
    # Blender's line tool lines every edge of what is cut into the sheet, which at the game's size leaves a brown mesh.
    # So the sheet has no lines of its own, and the folds that matter are thin bars on it.
    rings = [box(FOOT[0], SILL, 0.3), box(*FOOT), box(*TOP), box(TOP[0] - 0.1, EAVES)]
    body = van.unlined(car.loft("body", rings, body_paint, made.root))
    rings = [
        hood(NOSE - 0.6, SILL, 0.4),
        hood(NOSE - 0.1, 5.0),
        hood(NOSE - 0.1, 10.4),
        hood(*LIP),
        hood(FOOT[0], FOOT[1]),
    ]
    snout = van.unlined(car.loft("snout", rings, hood_paint, made.root))
    rings = [box(FOOT[0], SILL - 0.1, -0.05), box(FOOT[0], BAND, -0.12)]
    band = van.unlined(car.loft("band", rings, band_paint, made.root))
    rings = [hood(NOSE - 0.5, SILL - 0.1, 0.3), hood(NOSE, 5.0, -0.1), hood(NOSE, BAND + 1.2, -0.1)]
    bib = van.unlined(car.loft("bib", rings, band_paint, made.root))

    for side in (RIGHT, LEFT):
        y = side * (HALF - 0.35)
        for start, end in (
            ((REAR + 0.3, y, SILL + 2.0), (REAR + 0.3, y, EAVES)),
            ((FOOT[0] - 0.3, y, FOOT[1] - 3.0), (FOOT[0] - 0.3, y, FOOT[1])),
            ((FOOT[0] - 0.3, y, FOOT[1]), (TOP[0] - 0.3, y, TOP[1] + 1.8)),
            ((FOOT[0], y * 0.94, FOOT[1]), (LIP[0] - 0.3, y * 0.9, LIP[1])),
        ):
            made.rod("fold", start, end, line)
    made.rod("fold", (FOOT[0] + 0.1, 1.4 - HALF, FOOT[1] + 0.1), (FOOT[0] + 0.1, HALF - 1.4, FOOT[1] + 0.1), line)
    made.rod("fold", (LIP[0] + 0.1, 2.6 - HALF, LIP[1]), (LIP[0] + 0.1, HALF - 2.6, LIP[1]), line)
    edge = car.material("roof edge", paint.edge)
    rings = [
        car.plan(TOP[0] + out, REAR - out, HALF + out, corner, up)
        for out, corner, up in (
            (0.35, 1.3, EAVES - 0.3),
            (0.45, 1.4, EAVES + 0.9),
            (-0.2, 1.6, ROOF - 0.4),
            (-1.1, 1.8, ROOF),
        )
    ]
    car.loft("roof", rings, edge, made.root)
    deck = car.plan(TOP[0] - 1.9, REAR + 1.9, HALF - 1.9, 1.8, ROOF + 0.05)
    made.solid("deck", deck, [tuple(range(len(deck)))], car.material("deck", paint.deck))

    skins, dark = [body, band], flat(car.TYRE)
    walls = flat(shade(LINING, 0.45))
    made.cut(skins, made.box("room", (ROOM_REAR, BULKHEAD[0]), (-WALL, WALL), (DECK, CEILING), walls))
    made.cut(skins, made.box("cab", (BULKHEAD[1], 13.2), (-WALL, WALL), (CAB_FLOOR, CEILING), walls))
    for side in (RIGHT, LEFT):
        made.cut(skins, made.on("sales", side, WINDOW, (-2.0, 1.0), SALES, flat(shade(STEEL, 0.8))))
        made.cut(skins, made.on("doorway", side, DOOR, (-4.4, 1.0), (STEP, DOOR_TOP), flat(shade(paint.body, 0.6))))
        for x in AXLES:
            low, far = side * (HALF - 6.4 if x < 0.0 else HALF - 3.6), side * (HALF + 2.0)
            well = car.disc("well", x, low, far, WHEEL, WHEEL + CLEAR, dark, made.root, lined=False)
            made.cut([*skins, snout, bib], well)
            car.disc("wheel", x, side * (HALF - 2.5), side * (HALF + PROUD), WHEEL, WHEEL, dark, made.root, lined=False)
        # The second tire beside each rear one, with air between the two.
        ends = side * (HALF - 5.8), side * (HALF - 3.1)
        car.disc("twin", AXLES[1], *ends, WHEEL, WHEEL, dark, made.root, lined=False)
    made.box("underbody", (REAR + 2.0, NOSE - 2.0), (-5.8, 5.8), (2.1, SILL + 0.2), flat(BLACK))


def flanks(made):
    """What is on both sides alike, from the rear to the front."""
    paint, line, black, steel = made.paint, flat(car.LINE_INSIDE), flat(BLACK), flat(STEEL)
    for side in (RIGHT, LEFT):
        for along in ((REAR + 0.8, DOOR[0] - 0.2), (DOOR[1] + 0.2, FOOT[0] - 0.4)):
            made.on("line", side, along, (-0.4, 0.2), STRIPE, flat(paint.line))
        # The sales window: its frame, the counter's board on two brackets, and the case of the rolled-up awning.
        (x0, x1), (z0, z1) = WINDOW, SALES
        for along, up in (
            ((PANELS[0] - 0.4, x1 + 0.6), (z1, z1 + 0.6)),
            ((x1, x1 + 0.6), (z0, z1)),
            ((PANELS[1], x0), (z0, z1)),
            ((PANELS[0] - 0.4, PANELS[0]), (z0, z1)),
        ):
            made.on("frame", side, along, (-0.6, 0.3), up, steel)
        made.on("board", side, (PANELS[0] - 0.4, x1 + 0.8), (-0.9, 1.9), BOARD, car.material("board", CREAM))
        for x in (PANELS[0] + 1.0, x1 - 0.6):
            made.on("bracket", side, (x, x + 0.5), (0.0, 1.5), (BOARD[0] - 0.6, BOARD[0]), black)
        made.on("case", side, (PANELS[0] - 0.8, x1 + 1.0), (0.0, 0.9), (z1 + 0.9, z1 + 1.9), flat(paint.edge))
        pictures(made, side)
        doorway(made, side, line, black)
        # The small lamps along the roof's edge, and the round amber one on the fender.
        for x, code in ((REAR + 1.4, RED), (TOP[0] - 1.6, AMBER)):
            made.on("edge_lamp", side, (x - 0.7, x + 0.7), (0.0, 0.55), (EAVES - 0.2, EAVES + 0.8), flat(code))
        spot = [(x, side * (HALF - 0.05), z) for x, z in circle(20.0 - 0.7, 10.2, 0.75)]
        made.solid("fender_lamp", spot, [tuple(range(len(spot)))], flat(AMBER))


def pictures(made, side):
    """What is painted on the side, with no writing: the sundae, the panels of pictures by the window, the cone."""
    x, low = SUNDAE, 14.0
    made.painted(
        "sundae",
        side,
        [
            (CREAM, circle(x, low + 3.4, 1.7, 0.0, math.pi)),
            (RED, circle(x, low + 5.8, 0.9)),
            (PINK, [(x - 1.8, low + 3.4), (x - 0.8, low + 0.6), (x + 0.8, low + 0.6), (x + 1.8, low + 3.4)]),
        ],
    )
    x, low = PICTURE, 14.2
    made.painted(
        "cone_picture",
        side,
        [
            (AMBER, [(x, low), (x + 1.7, low + 4.6), (x - 1.7, low + 4.6)]),
            (CREAM, circle(x, low + 6.0, 2.0)),
            (PINK, circle(x, low + 8.0, 1.2)),
        ],
    )
    (x0, x1), (z0, z1) = PANELS, SALES
    middle = (z0 + z1) / 2.0
    shapes = [
        (PALE, [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]),
        (STEEL, [(x0, middle - 0.3), (x1, middle - 0.3), (x1, middle + 0.3), (x0, middle + 0.3)]),
    ]
    # One treat on a stick in either panel: more of them run into one gray at the game's size.
    x = (x0 + x1) / 2.0
    for low, code in ((z0 + 0.8, AMBER), (middle + 0.9, PINK)):
        shapes.append((CHOCOLATE, [(x - 0.25, low), (x + 0.25, low), (x + 0.25, low + 1.2), (x - 0.25, low + 1.2)]))
        shapes.append((code, [(x - 0.9, low + 1.0), (x + 0.9, low + 1.0), (x + 0.9, low + 3.7), (x - 0.9, low + 3.7)]))
    made.painted("panel", side, shapes)


def doorway(made, side, line, black):
    """The door behind the windshield, slid back and open, the window in front of it, the step and the mirror."""
    (x0, x1), body, glass = LEAF, car.material("door", made.paint.body), flat(GLASS)
    made.on("leaf", side, LEAF, (-0.2, 0.55), (STEP + 0.8, DOOR_TOP), body)
    made.on("leaf_band", side, LEAF, (0.0, 0.62), (STEP + 0.8, BAND), flat(made.paint.band))
    made.on("leaf_line", side, LEAF, (0.0, 0.7), STRIPE, flat(made.paint.line))
    made.on("leaf_window", side, (x0 + 0.9, x1 - 0.8), (0.0, 0.66), (15.2, 24.2), glass)
    made.on("leaf_handle", side, (x1 - 0.7, x1 - 0.2), (0.0, 1.0), (12.2, 14.2), black)
    made.on("leaf_gap", side, (x0 - 0.35, x0), (-0.2, 0.3), (STEP + 0.8, DOOR_TOP), line)
    made.on("track", side, (x0, DOOR[1] + 0.3), (-0.2, 0.7), (DOOR_TOP, DOOR_TOP + 0.5), flat(made.paint.edge))
    low, high = QUARTER
    lean = (FOOT[0] - TOP[0]) / (TOP[1] - FOOT[1])
    window = [(low, 15.6), (high + 1.0, 15.6), (high + 1.0 - 8.8 * lean, 24.4), (low, 24.4)]
    made.solid("quarter", [(x, side * (HALF + 0.05), z) for x, z in window], [(0, 1, 2, 3)], glass)
    made.on(
        "step", side, (DOOR[0] - 0.2, DOOR[1] + 0.2), (-4.4, 0.5), (STEP - 0.5, STEP + 0.1), flat(shade(STEEL, 0.62))
    )
    for up in (16.4, 22.4):
        made.on("mirror_arm", side, (14.9, 15.3), (-0.8, 2.2), (up, up + 0.4), black)
    made.on("mirror", side, (14.6, 15.7), (1.2, 2.4), (16.8, 22.4), black)


def face(made):
    """The front: the windshield in two parts with its wipers, the grille, the round lamps and the bumper."""
    black, glass = flat(BLACK), flat(GLASS)

    def shield(across, up, lift=0.0):
        """A point on the windshield: -1 to 1 across it, 0 to 1 up it, `lift` out of it."""
        x, z = (a + (b - a) * up for a, b in zip(FOOT, TOP, strict=True))
        return x + lift, across * (HALF - 1.5), z + 0.17 * lift

    for side in (RIGHT, LEFT):
        corners = [(side * 0.05, 0.07), (side, 0.07), (side, 0.96), (side * 0.05, 0.96)]
        car.pane("windshield", [shield(*at) for at in corners], glass, made.root)
        arm = [shield(side * 0.5, 0.05, 0.3), shield(side * 0.5 - 0.3, 0.4, 0.3)]
        arm += [(x, y, z + 0.5) for x, y, z in reversed(arm)]
        made.solid("wiper", arm, [(0, 1, 2, 3)], black)
        made.turned("headlamp_ring", (side * 8.6, 7.6), [(1.75, NOSE - 0.6), (1.75, NOSE + 0.2)], flat(STEEL), way=0)
        made.turned("headlamp", (side * 8.6, 7.6), [(1.4, NOSE), (1.3, NOSE + 0.35)], flat(LAMP), way=0)
        # The two big round lamps at the corners over the windshield.
        ends = [(1.3, TOP[0] - 0.4), (1.2, TOP[0] + 1.1)]
        made.turned("brow_lamp", (side * 8.4, EAVES - 0.1), ends, flat(RED), way=0)
    made.box("grille", (NOSE - 1.0, NOSE + 0.1), (-5.6, 5.6), (6.2, 9.4), black)
    for z in (6.8, 8.2):
        made.box("bar", (NOSE - 0.5, NOSE + 0.25), (-5.3, 5.3), (z, z + 0.6), flat(BARS))
    made.box("front_line", (NOSE - 0.6, NOSE + 0.12), (2.0 - HALF, HALF - 2.0), (10.0, 11.0), flat(made.paint.line))
    for y in (-2.6, 0.0, 2.6):
        made.box("small_lamp", (TOP[0], TOP[0] + 0.7), (y - 0.6, y + 0.6), (EAVES - 0.1, EAVES + 0.8), flat(AMBER))
    bumper = car.material("bumper", made.paint.bumper)
    made.box("bumper", (NOSE - 1.4, NOSE + 0.9), (-HALF - 0.1, HALF + 0.1), (SILL + 0.2, SILL + 2.6), bumper)


def rear(made):
    """The two doors at the back with their hinges and handle, the lamps, and the bumper that is a step."""
    line, steel, paint = flat(car.LINE_INSIDE), flat(STEEL), made.paint
    door = car.material("rear door", paint.doors)
    low, high = SILL + 3.4, 24.6
    for side in (RIGHT, LEFT):
        made.box("rear_door", (REAR - 0.35, REAR + 0.3), (side * 0.25, side * 9.2), (low, high), door, lined=True)
        panel = flat(shade(paint.doors, 0.9))
        made.box("rear_panel", (REAR - 0.5, REAR), (side * 1.4, side * 8.0), (13.0, 23.2), panel)
        made.box("rear_line", (REAR - 0.6, REAR), (side * 0.25, side * (HALF - 0.9)), STRIPE, flat(paint.line))
        for z in (13.8, 20.8):
            made.box("hinge", (REAR - 0.8, REAR), (side * 8.6, side * 10.2), (z, z + 1.0), line)
        for across, up, code in (((10.0, HALF + 0.2), (6.0, 8.8), RED), ((8.6, 10.6), (25.4, 26.6), RED)):
            ends = side * across[0], side * across[1]
            made.box("tail_lamp", (REAR - 0.4, REAR + 1.2), ends, up, flat(code))
    made.box("rear_handle", (REAR - 1.0, REAR), (0.7, 1.4), (13.6, 17.0), steel)
    bumper = car.material("bumper", paint.bumper)
    made.box("rear_bumper", (REAR - 0.7, REAR + 1.4), (-HALF - 0.1, HALF + 0.1), (SILL + 0.2, SILL + 2.6), bumper)


def on_the_roof(made):
    """The big air unit, the two raised hatches at the back, and today's big cone in its foot."""
    white, dark = car.material("unit", "f2eee4"), flat("6f6a64")
    x0, x1, half = 1.4, 9.0, 3.8
    rings = [
        car.plan(x1 - ahead, x0 + behind, half - inset, 1.0, ROOF + up)
        for ahead, behind, inset, up in (
            (0.0, 0.0, 0.0, 0.0),
            (0.1, 0.0, 0.0, 1.6),
            (1.4, 0.3, 0.4, 3.1),
            (2.4, 0.9, 1.1, 3.5),
        )
    ]
    # The lines of its rounded edges come out as stubs, so it has none but the dark seat it stands on.
    made.solid(
        "unit_seat",
        car.plan(x1 + 0.5, x0 - 0.5, half + 0.5, 1.0, ROOF + 0.1),
        [tuple(range(12))],
        flat(car.LINE_INSIDE),
    )
    van.unlined(car.loft("unit", rings, white, made.root))
    made.box("unit_vent", (x0 - 0.08, x0 + 0.2), (-2.6, 2.6), (ROOF + 0.6, ROOF + 1.8), dark)
    for side in (RIGHT, LEFT):
        made.box("hatch_well", (-18.6, -14.0), (side * 3.0, side * 8.4), (ROOF, ROOF + 0.3), dark)
        for x in (-18.4, -14.6):
            for y in (3.2, 7.8):
                made.box("hatch_leg", (x, x + 0.4), (side * y, side * (y + 0.4)), (ROOF, ROOF + 1.6), dark)
        lid = (-18.9, -13.7), (side * 2.8, side * 8.6), (ROOF + 1.5, ROOF + 2.1)
        made.box("hatch", *lid, white, lined=True)
    # The cone stands point down, as one is held.
    middle, base = (CONE, 0.0), ROOF
    made.turned("foot", middle, [(2.9, base), (2.9, base + 0.9), (2.2, base + 1.3)], flat(STEEL), lined=True)
    made.turned("cone", middle, [(1.6, base + 0.9), (4.2, base + 10.0)], car.material("cone", AMBER), lined=True)
    cream = car.material("scoop", CREAM)
    made.turned("drip", middle, [(4.3, base + 9.6), (4.8, base + 10.0), (4.7, base + 11.0)], cream)
    made.ball("scoop", (*middle, base + 12.6), (4.6, 4.6, 4.3), cream, lined=True)


# ---------------------------------------------------------------- the inside ---


def inside(code, deep):
    """A color as it looks so far in from the side's sheet: the daylight comes in at the window and fades."""
    return flat(shade(code, max(0.28, 1.0 - 0.07 * deep)))


def room(made):
    """The room behind the sales windows: its floor, a freezer chest and a shelf of cups under either window, the
    soft-serve machine in the middle, a lamp at each window, and shelves at the rear."""
    strips = 12
    for n in range(strips):
        y0, y1 = (-WALL + 2.0 * WALL * k / strips for k in (n, n + 1))
        code = inside(FLOOR, HALF - abs(y0 + y1) / 2.0)
        made.box("floor", (ROOM_REAR, BULKHEAD[0]), (y0, y1), (DECK - 0.3, DECK + 0.1), code)
    # The machine: a steel cabinet with a drip tray, two levers and their spouts toward either window.
    x0, x1 = -8.6, -4.2
    made.box("machine", (x0, x1), (-3.6, 3.6), (DECK, 23.4), inside(STEEL, 5.0))
    for side in (RIGHT, LEFT):
        y = side * 3.6
        made.box("machine_front", (x0 + 0.5, x1 - 0.5), (y, y + side * 0.15), (16.2, 18.6), inside(SEAT, 4.0))
        made.box("tray", (x0 + 0.3, x1 - 0.3), (y, y + side * 1.4), (12.4, 12.9), inside(STEEL, 2.0))
        for x in (x0 + 1.3, x1 - 1.3):
            made.box("spout", (x - 0.4, x + 0.4), (y, y + side * 0.9), (14.8, 16.2), inside(BLACK, 0.0))
        # The freezer: a white chest with two sliding lids of glass, and behind it along the wall stacks of cups.
        made.on("chest", side, (ROOM_REAR, x0 - 0.6), (-6.4, -1.0), (DECK, 14.0), inside(STEEL, 5.5))
        for along in ((-19.8, -14.8), (-14.2, -9.8)):
            made.on("chest_lid", side, along, (-5.8, -1.6), (14.0, 14.3), inside(PALE, 5.0))
        lamp = (-11.0, side * (HALF - 2.4))
        made.turned("lamp_cord", lamp, [(0.15, 22.0), (0.15, CEILING)], flat(BLACK))
        made.turned("lamp_shade", lamp, [(1.1, 20.8), (0.4, 22.0)], flat(AMBER))
        made.ball("bulb", (*lamp, 20.7), (0.7, 0.7, 0.6), flat(LAMP))
    for z in (16.0, 21.0):
        made.box("shelf", (ROOM_REAR, ROOM_REAR + 2.6), (-WALL, WALL), (z - 0.5, z), inside(STEEL, 6.0))
        for n in range(6):
            profile = [(0.9, z), (1.2, z + 3.2)]
            made.turned("cups", (ROOM_REAR + 1.4, -9.5 + 3.8 * n), profile, inside((PINK, CREAM)[n % 2], 6.0))


def cab(made):
    """The cab behind the open door: its floor with the step down to the door, the driver's seat on the left, the wheel
    and the dashboard, the boxes over the wheels, and the wall to the room behind."""
    for n in range(8):
        y0, y1 = (-WALL + 2.0 * WALL * k / 8 for k in (n, n + 1))
        code = inside(FLOOR, HALF - abs(y0 + y1) / 2.0)
        made.box("cab_floor", (BULKHEAD[1], 13.2), (y0, y1), (CAB_FLOOR - 0.3, CAB_FLOOR + 0.1), code)
    made.box("dashboard", (11.6, 13.4), (-WALL, WALL), (CAB_FLOOR, 15.4), inside(SEAT, 4.0))
    made.box("seat", (4.4, 8.0), (3.4, 8.2), (11.2, 12.6), inside(CHOCOLATE, 2.0))
    made.box("seat_back", (3.6, 4.8), (3.4, 8.2), (12.4, 19.0), inside(CHOCOLATE, 3.0))
    made.box("seat_post", (5.4, 7.0), (4.8, 6.8), (CAB_FLOOR, 11.2), inside(BLACK, 0.0))
    made.turned("steering", (5.8, 16.4), [(2.6, 10.6), (2.6, 11.0)], inside(BLACK, 0.0), way=0)
    for side in (RIGHT, LEFT):
        made.on("wheel_box", side, (10.0, 13.2), (-3.8, -1.0), (CAB_FLOOR, 10.4), inside(LINING, 4.0))


def seller(made, side):
    """A seller behind the counter of one side: cap, shirt, one hand on the board and the other holding out a cone."""
    x, y = -7.2, side * (HALF - 3.0)
    skin, cloth, cap = (car.material(name, code) for name, code in (("skin", SKIN), ("cloth", RED), ("cap", CREAM)))
    made.turned("torso", (x, y), [(2.3, DECK), (2.7, 14.4), (2.3, 15.8), (0.9, 16.6)], cloth)
    made.ball("hair", (x, y - side * 0.5, 18.0), (2.5, 2.2, 2.0), flat(HAIR))
    made.ball("head", (x, y, 17.8), (2.1, 2.1, 2.2), skin)
    made.turned("cap", (x, y - side * 0.2), [(2.3, 19.2), (2.4, 19.7), (2.0, 20.5)], cap)
    for along in (-2.6, 2.6):
        made.ball("arm", (x + along, side * (HALF - 1.2), 15.4), (0.9, 2.2, 0.9), cloth)
        made.ball("hand", (x + along * 0.9, side * (HALF + 0.9), 15.3), (0.8, 0.8, 0.8), skin)
    at = (x - 2.4, side * (HALF + 1.2))
    made.turned("held", at, [(0.3, 15.0), (1.0, 17.0)], flat(AMBER))
    made.ball("held_ice", (*at, 17.6), (1.2, 1.2, 1.2), flat(CREAM))


def build(version, side):
    """Builds the truck and hands back its root, which carries its heading. `side` is the one a seller serves at."""
    made = Build(version.paint)
    shell(made)
    for part in (flanks, face, rear, on_the_roof, room, cab):
        part(made)
    if version.seller:
        seller(made, side)
    wheels.fit(car, None, made.root, wheels.DESIGNS["muted"], 0.0, 1)
    return made.root


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="ice_cream_van.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size (16)")
    parser.add_argument("--blend", type=Path, help="also save the scene of `without` as this .blend file")
    parser.add_argument("--only", action="append", choices=list(VERSIONS), help="one version (repeatable; all)")
    parser.add_argument("--view", action="append", choices=list(CANVASES), help="one direction (repeatable; all)")
    options = parser.parse_args(given)
    wanted = options.view or list(CANVASES)
    for name in options.only or VERSIONS:
        version = VERSIONS[name]
        # Only a seller is on one side alone: they stand at the window that a direction shows.
        for side, directions in SIDES.items() if version.seller else [(RIGHT, tuple(CANVASES))]:
            canvases = {way: CANVASES[way] for way in directions if way in wanted}
            if not canvases:
                continue
            blend = options.blend if name == "without" else None
            kept = types.SimpleNamespace(out=options.out / name, scale=options.scale, blend=blend)
            van.render("ice_cream_van", functools.partial(build, version, side), canvases, kept)


main()
