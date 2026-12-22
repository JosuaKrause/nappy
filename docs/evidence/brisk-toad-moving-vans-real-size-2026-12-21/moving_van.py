"""Models the moving van at the mail truck's scale and renders it in the game's eight directions.

    blender --background --factory-startup --python moving_van.py -- --out DIR

Run by Blender, with nothing installed beside it. The people and the houses are 25 pixels a metre and so is the van: a
unit here is a pixel of the game. Its nose is toward +x and its left side at positive y. It is a small box truck as
movers rent one: a cab with a short hood, a ribbed box that reaches over the cab, two doors at the rear folded back
along the sides, a ramp from the floor to the ground, a door that stands open in either side, and a load.

The camera, the light, the steps of color, the lines and the cut of a body are the delivery van's (`van.py`,
brisk-toad), the pieces it is put together from the unmarked van's (`unmarked_van.py`), and the long shadow is pressed
as the mail truck's is (`mail_truck.py`). All run from their own folders.
"""

import argparse
import contextlib
import itertools
import json
import math
import sys
from pathlib import Path

import bpy

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(EVIDENCE / "brisk-toad-blender-delivery-van-2026-12-14"))

import van  # noqa: E402

car = van.car
kit = van.police.script(EVIDENCE / "brisk-toad-blender-unmarked-van-2026-12-14" / "unmarked_van.py", "unmarked_van")
mail = van.police.script(EVIDENCE / "brisk-toad-a-mail-truck-2026-12-19" / "mail_truck.py", "mail_truck")
flat, turned, BLOCK, RIGHT, LEFT, METRE = kit.flat, kit.turned, kit.BLOCK, kit.RIGHT, kit.LEFT, mail.METRE

# Its measures. From the bumper to the rear of the box it is 168 long, 6.72 m; the ramp takes 52 more of the ground. The
# middle is halfway between the bumper and the foot of the ramp.
BUMPER, REAR, FOOT = 110.0, -58.0, -110.0
HALF, CAB_HALF = 27.2, 24.6  # half the width of the box, which is the mail truck's, and of the cab
FRONT, BROW = 48.0, 77.0  # where the box ends over the floor, and how far it reaches over the cab
UNDER, DECK, CEILING, ROOF = 20.2, 22.0, 73.0, 76.5
WALL, BULKHEAD = HALF - 1.6, 46.0
OPENING = (HALF - 2.0, 71.6)  # the rear opening: half as wide, and its top
SIDE_DOOR, SIDE_TOP = (-3.0, 21.0), 70.0
NOSE, CAB_REAR = 107.0, 50.0
SILL, WAIST = 10.0, 18.0
HOOD, COWL, CAB_TOP, CAB_ROOF = (104.6, 38.6), (90.0, 42.4), (80.6, 58.0), 60.4
CAB_DOOR, CAB_DOOR_UP = (53.6, 77.0), (15.0, 57.0)
WHEEL, AXLES = 9.8, (86.5, -30.0)
FACE = 26.2  # how far from the middle the face of a tire is
AJAR = math.radians(3.0)  # how far a rear door stands off the side it is folded back to
RAMP_HALF, PLANK = 12.0, 1.5
MIRROR = 6.2  # how far a mirror stands out of the cab, which is narrower than the box
FOLD = 0.8  # how broad the line of a fold is

# From `art/events/moving_van*.svg`.
YELLOW, OCHRE, SAGE, PANEL, TOPSIDE = "c9b458", "6f673f", "9aa08a", "7f8672", "b3b89e"
DOOR_INSIDE, METAL, CREAM, GLASS, GLINT = "6f7565", "777468", "c9c0a8", "2f3742", "566473"
HEADLAMP, TAIL_LAMP, CARTON, TAPE = "e8dcc4", "c4503c", "6f6254", "c9b98a"
# And what those drawings do not have.
AMBER, CHASSIS, STEEL, PLATE = "c98f45", "2b2930", "55565c", "8f8a7c"
BOARDS, SLATS, WALLS = "8d7b62", "8a7d68", "6b6a62"
QUILT, SEAM, LINEN, WOOD, CLOTH, STRAP, PARCEL = "5f7590", "46586e", "c9c3b2", "8a5f3c", "9a5a4a", "c07a3a", "a88258"

# How much of its color a thing in the box keeps, by how far from the nearest of the three openings it is. It starts and
# ends where the player's pick for the boxy delivery truck does ("darkest" in `boxy_truck.py`).
DAYLIGHT = ((0.0, 0.80), (5.0, 0.64), (10.0, 0.51), (16.0, 0.38), (23.0, 0.28), (32.0, 0.19), (44.0, 0.12))
DEEPEST = 60.0
HIGH = 0.4  # and what is lost of that from the floor up to the ceiling
INDOOR_TONES = [(-1.0, 0.64), (0.2, 0.82), (0.7, 1.0)]

# (canvas width, canvas height, empty rows under the drawing).
CANVASES = van.headings(side=(224, 102, 0), aslant=(204, 192, 2), end=(68, 206, 2))


@contextlib.contextmanager
def wide(half):
    """The unmarked van's pieces know how wide their own van is; inside this they are this one's."""
    kept = kit.HALF, kit.LEAN, kit.WHEEL
    kit.HALF, kit.LEAN, kit.WHEEL = half, 0.0, WHEEL
    try:
        yield
    finally:
        kit.HALF, kit.LEAN, kit.WHEEL = kept


def daylit(name, code):
    """A color that gets darker, in steps, with the way from the nearest opening: the rear one or one in a side."""
    kept, car.TONES = car.TONES, INDOOR_TONES
    made = car.material(name, code)
    car.TONES = kept
    nodes, links = made.node_tree.nodes, made.node_tree.links
    glow = next(node for node in nodes if node.type == "EMISSION")
    toned = glow.inputs["Color"].links[0].from_socket
    apart = nodes.new("ShaderNodeSeparateXYZ")
    links.new(nodes.new("ShaderNodeTexCoord").outputs["Object"], apart.inputs[0])

    def sum_of(operation, *values):
        node = nodes.new("ShaderNodeMath")
        node.operation = operation
        for socket, value in zip(node.inputs, values, strict=False):
            if isinstance(value, float):
                socket.default_value = value
            else:
                links.new(value, socket)
        return node.outputs[0]

    x, y, z = (apart.outputs[axis] for axis in "XYZ")
    beside = sum_of("ABSOLUTE", sum_of("SUBTRACT", x, sum(SIDE_DOOR) / 2.0))
    beside = sum_of("MAXIMUM", sum_of("SUBTRACT", beside, (SIDE_DOOR[1] - SIDE_DOOR[0]) / 2.0), 0.0)
    across = sum_of("SUBTRACT", HALF, sum_of("ABSOLUTE", y))
    far = sum_of("MINIMUM", sum_of("SUBTRACT", x, REAR), sum_of("ADD", across, beside))
    ramp = nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.interpolation = "CONSTANT"
    while len(ramp.color_ramp.elements) < len(DAYLIGHT):
        ramp.color_ramp.elements.new(0.5)
    for element, (start, share) in zip(ramp.color_ramp.elements, DAYLIGHT, strict=True):
        element.position, element.color = start / DEEPEST, (share, share, share, 1.0)
    links.new(sum_of("DIVIDE", far, DEEPEST), ramp.inputs["Fac"])
    risen = sum_of("SNAP", sum_of("SUBTRACT", z, DECK), 9.0)
    lost = sum_of("SUBTRACT", 1.0, sum_of("MULTIPLY", risen, HIGH / (CEILING - DECK)))
    # The shares are of the color as one sees it, so they are turned into shares of the light.
    share = sum_of("POWER", sum_of("MULTIPLY", ramp.outputs["Color"], lost), 2.2)
    both = nodes.new("ShaderNodeVectorMath")
    both.operation = "SCALE"
    links.new(toned, both.inputs[0])
    links.new(share, both.inputs["Scale"])
    links.new(both.outputs[0], glow.inputs["Color"])
    return made


class Build(kit.Build):
    """The van in the making."""

    def __init__(self):
        super().__init__(None, 0.0, 0.0)
        self.paint = car.material("box", SAGE)
        self.cab = car.material("cab", YELLOW)
        self.dark, self.metal = flat(kit.BLACK), car.material("metal", METAL)
        self.cream = car.material("cream", CREAM)
        self.steel = car.material("steel", STEEL)

    def prism(self, name, outline, across, stuff):
        """A solid with this outline, seen from the side, between two distances from the middle."""
        count = len(outline)
        points = [(x, y, z) for y in across for x, z in outline]
        faces = [tuple(range(count)), tuple(range(count, 2 * count))]
        faces += [(n, (n + 1) % count, count + (n + 1) % count, count + n) for n in range(count)]
        return self.solid(name, points, faces, stuff)

    def folds(self, *lines):
        for start, end in lines:
            self.rod("fold", start, end, FOLD, self.line)


# ------------------------------------------------------------------------------- the box ---


def box(made):
    """The box, hollow, with its lip over the cab; its rails, its ribs, its roof and the doorway in either side."""
    shell = made.prism("shell", [(REAR, UNDER), (FRONT, UNDER), (FRONT, ROOF), (REAR, ROOF)], (-HALF, HALF), made.paint)
    made.cut(shell, made.box("room", (REAR + 1.6, -WALL, DECK), (BULKHEAD, WALL, CEILING), daylit("lining", WALLS)))
    half, top = OPENING
    made.cut(shell, made.box("rear_opening", (REAR - 1.0, -half, DECK), (REAR + 2.0, half, top), made.metal))
    for side in (RIGHT, LEFT):
        near, far = sorted((side * (WALL - 0.5), side * (HALF + 1.0)))
        cutter = made.box("side_opening", (SIDE_DOOR[0], near, DECK), (SIDE_DOOR[1], far, SIDE_TOP), made.metal)
        made.cut(shell, cutter)
    # The lip, with a round edge in front, in the cab's yellow: from behind it is all that is seen of that color.
    lip = [(FRONT, 62.0), (BROW - 5.0, 62.0), (BROW - 1.0, 65.0), (BROW, 68.0), (BROW - 0.8, 73.4)]
    made.prism("lip", [*lip, (BROW - 3.4, ROOF), (FRONT, ROOF)], (-HALF, HALF), made.cab)
    for side in (RIGHT, LEFT):
        y = side * (HALF - 0.1)
        made.folds(((FRONT, y, 62.0), (FRONT, y, ROOF)), ((REAR + 0.2, y, UNDER + 0.2), (FRONT, y, UNDER + 0.2)))
        made.folds(((FRONT, y, 62.0), (BROW - 5.0, y, 62.0)), ((REAR + 0.2, y, ROOF), (BROW - 3.4, y, ROOF)))
        made.folds(((FRONT - 0.1, y, UNDER), (FRONT - 0.1, y, 62.0)))
    made.folds(((FRONT, -HALF, ROOF), (FRONT, HALF, ROOF)), ((REAR + 0.1, -HALF, ROOF), (REAR + 0.1, HALF, ROOF)))
    sides(made, shell)
    # The roof, a little lighter, with a raised edge and the bows that carry it showing through.
    deck, edge = car.material("roof", TOPSIDE), car.material("edge", SAGE)
    made.box("roof", (REAR + 1.8, 2.0 - HALF, ROOF - 0.1), (FRONT - 1.0, HALF - 2.0, ROOF + 0.3), deck)
    for n in range(8):
        x = REAR + 7.0 + 13.0 * n
        made.box("bow", (x - 0.7, 2.4 - HALF, ROOF), (x + 0.7, HALF - 2.4, ROOF + 0.8), edge)
    rear_frame(made)


def sides(made, shell):
    """The sheet between the ribs, the light rail along the top, the rub rail along the foot and the lamps."""
    sheet, rail = car.material("panel", PANEL), car.material("rail", TOPSIDE)
    for side in (RIGHT, LEFT):
        for x0, x1 in ((REAR + 2.0, SIDE_DOOR[0] - 2.0), (SIDE_DOOR[1] + 2.0, FRONT - 1.6)):
            made.cut(shell, made.plate("sheet", side, (x0, x1), (26.0, 70.0), sheet, 1.0, 0.5))
            count = round((x1 - x0) / 8.6)
            for n in range(1, count):
                x = x0 + (x1 - x0) * n / count
                made.plate("rib", side, (x - 0.8, x + 0.8), (25.8, 70.2), made.paint, 0.2, 0.6)
        made.plate("top_rail", side, (REAR + 0.6, FRONT - 0.6), (72.2, 74.8), rail, 0.4)
        made.plate("rub_rail", side, (REAR + 0.6, FRONT - 0.4), (21.0, 23.0), made.metal, 0.7)
        for x in (REAR + 3.0, SIDE_DOOR[1] + 16.0, BROW - 6.0):
            made.plate("side_lamp", side, (x - 1.2, x + 1.2), (72.6, 74.4), flat(AMBER), 0.8)


def leaf(made, name, hinge, way, out, long, up, bars):
    """A door that stands open: `hinge` is where it hangs, `way` where its free edge points and `out` the way its inner
    face looks. The inner face has a frame, rods that lock it with their handles, and its hinges."""
    low, high = up

    def piece(name, along, height, proud, stuff):
        points = [
            (hinge[0] + way[0] * u + out[0] * v, hinge[1] + way[1] * u + out[1] * v, z)
            for z in height
            for u, v in ((along[0], proud[0]), (along[1], proud[0]), (along[1], proud[1]), (along[0], proud[1]))
        ]
        made.solid(name, points, BLOCK, stuff)

    frame, board = car.material("door_frame", SAGE), car.material("door_inside", DOOR_INSIDE)
    piece(name, (0.0, long), up, (0.0, 1.2), frame)
    piece(f"{name}_inside", (2.0, long - 2.0), (low + 2.2, high - 2.2), (1.1, 1.3), board)
    for z in (low + 15.0, low + 32.0):
        piece(f"{name}_brace", (2.0, long - 2.0), (z, z + 1.6), (1.1, 1.6), frame)
    for u in bars:
        piece(f"{name}_rod", (u - 0.5, u + 0.5), (low + 0.6, high - 0.6), (1.2, 2.0), made.cream)
        piece(f"{name}_handle", (u - 4.0, u + 0.6), (low + 21.0, low + 22.4), (1.8, 2.5), made.dark)
    for z in (low + 4.0, (low + high) / 2.0, high - 4.0):
        piece(f"{name}_hinge", (-0.8, 3.4), (z - 0.8, z + 0.8), (-0.2, 1.7), made.dark)
    # The line round it, on the edges that stand free.
    piece(f"{name}_edge", (long - 0.1, long + 0.6), up, (-0.1, 1.3), made.line)
    piece(f"{name}_foot", (0.0, long + 0.6), (low - 0.6, low + 0.1), (-0.1, 1.3), made.line)


def doors(made):
    """The two rear doors, folded back along the sides, and the side doors, folded forward flat, each with its step."""
    for side in (RIGHT, LEFT):
        way, out = (math.cos(AJAR), side * math.sin(AJAR)), (-math.sin(AJAR), side * math.cos(AJAR))
        leaf(made, "rear_door", (REAR + 0.4, side * (HALF + 0.5)), way, out, OPENING[0], (DECK, OPENING[1]), (19.0,))
        hinge, long = (SIDE_DOOR[1] + 0.4, side * (HALF + 0.3)), SIDE_DOOR[1] - SIDE_DOOR[0]
        leaf(made, "side_door", hinge, (1.0, 0.0), (0.0, side), long, (DECK + 0.4, SIDE_TOP), (18.0,))
        x0, x1 = SIDE_DOOR[0] + 3.0, SIDE_DOOR[1] - 3.0
        made.across("door_step", side, (x0, HALF - 7.0, 10.4), (x1, HALF - 0.2, 11.8), made.steel)
        for x in (x0 + 0.6, x1 - 2.0):
            made.across("step_arm", side, (x, HALF - 6.4, 11.6), (x + 1.4, HALF - 5.0, UNDER), made.dark)
        for x in (SIDE_DOOR[0] - 1.6, SIDE_DOOR[1] + 0.1):
            made.plate("door_post", side, (x, x + 1.4), (DECK, SIDE_TOP + 1.4), made.paint, 0.3)
        made.plate("door_head", side, (SIDE_DOOR[0] - 1.6, SIDE_DOOR[1] + 1.5), (SIDE_TOP, 71.4), made.paint, 0.3)


def rear_frame(made):
    """What is round the rear opening: the header with its lamps, the sill, the lamps at the foot, the step on either
    side of the ramp, the slot the ramp slides into, and the plate."""
    tail = flat(TAIL_LAMP)
    made.box("header", (REAR - 0.5, -HALF, OPENING[1]), (REAR + 0.5, HALF, ROOF - 0.2), car.material("head", TOPSIDE))
    for side in (RIGHT, LEFT):
        made.across("post", side, (REAR - 0.5, OPENING[0], UNDER), (REAR + 0.5, HALF, OPENING[1]), made.paint)
        made.across("lamp_box", side, (REAR - 0.8, 18.6, 11.6), (REAR + 1.6, HALF - 0.4, 19.6), made.dark)
        made.across("tail_lamp", side, (REAR - 1.4, 19.2, 14.6), (REAR, HALF - 1.0, 19.0), tail)
        made.across("turn_lamp", side, (REAR - 1.4, 19.2, 12.2), (REAR, HALF - 1.0, 14.0), flat(AMBER))
        made.across("top_lamp", side, (REAR - 1.0, HALF - 4.0, 73.2), (REAR, HALF - 1.4, 75.2), tail)
        made.across("rear_step", side, (REAR - 1.0, 13.6, 7.6), (REAR + 5.0, HALF - 0.6, 9.4), made.steel)
        made.across("rear_step_arm", side, (REAR + 1.0, 15.4, 9.2), (REAR + 3.0, 17.4, UNDER), made.dark)
        made.across(
            "grab", side, (REAR - 1.6, OPENING[0] + 0.5, 36.0), (REAR - 0.4, OPENING[0] + 1.5, 52.0), made.cream
        )
    for y in (-4.4, 0.0, 4.4):
        made.box("top_lamp", (REAR - 1.0, y - 1.1, 73.2), (REAR, y + 1.1, 75.2), tail)
    made.box("sill", (REAR - 1.0, -HALF, UNDER - 0.4), (REAR + 1.6, HALF, DECK + 0.1), made.steel)
    made.box("ramp_slot", (REAR - 0.3, -RAMP_HALF - 1.4, 14.6), (REAR + 54.0, RAMP_HALF + 1.4, UNDER), flat("1b1a1f"))
    for side in (RIGHT, LEFT):
        low, far = (REAR - 0.6, RAMP_HALF + 0.6, 14.0), (REAR + 54.0, RAMP_HALF + 1.8, UNDER)
        made.across("slot_rail", side, low, far, made.steel)
    made.box("plate", (REAR - 1.2, 14.4, 14.4), (REAR - 0.6, 18.2, 18.4), flat(PLATE))


def ramp(made):
    """The ramp, slid out from under the floor and hooked to it: a plank of steel with three rails and cleats."""
    (x0, z0), (x1, z1) = (REAR - 0.8, DECK + 0.3), (FOOT, 0.0)
    long = math.hypot(x1 - x0, z1 - z0)
    along, up = ((x1 - x0) / long, (z1 - z0) / long), (-(z0 - z1) / long, (x0 - x1) / long)

    def piece(name, reach, across, proud, stuff):
        points = [
            (x0 + along[0] * u + up[0] * v, y, max(0.0, z0 + along[1] * u + up[1] * v))
            for v in proud
            for u, y in ((reach[0], across[0]), (reach[1], across[0]), (reach[1], across[1]), (reach[0], across[1]))
        ]
        made.solid(name, points, BLOCK, stuff)

    cleat, shade = car.material("cleat", "8f8b7c"), flat("4d4b46")
    piece("ramp", (0.0, long), (-RAMP_HALF, RAMP_HALF), (-PLANK, 0.0), made.metal)
    for side in (RIGHT, LEFT):
        y0, y1 = sorted((side * (RAMP_HALF - 0.4), side * (RAMP_HALF + 0.5)))
        piece("ramp_side", (0.0, long), (y0, y1), (-PLANK - 0.8, -0.1), shade)
    count = 9
    for n in range(count):
        u = 3.6 + (long - 7.0) * n / (count - 1)
        piece("cleat", (u - 0.6, u + 0.6), (1.4 - RAMP_HALF, RAMP_HALF - 1.4), (-0.1, 0.7), cleat)
    for y in (0.6 - RAMP_HALF, 0.0, RAMP_HALF - 0.6):
        piece("ramp_rail", (0.4, long - 0.6), (y - 0.7, y + 0.7), (-0.1, 1.5), made.cream)
    for y in (-8.0, 8.0):
        made.box("ramp_hook", (REAR - 2.0, y - 1.2, DECK - 0.6), (REAR + 1.4, y + 1.2, DECK + 0.9), made.dark)


# ------------------------------------------------------------------------------- the cab ---


def cab(made):
    """The cab: its skin from the sill to the roof, the hood in front of the windshield, the doors and the face."""

    def ring(front, up, inset=0.0):
        return car.plan(front, CAB_REAR, CAB_HALF - inset, 2.4, up)

    low = [ring(NOSE - 0.9, SILL, 0.5), ring(NOSE, SILL + 2.0), ring(NOSE, WAIST)]
    high = [ring(NOSE, WAIST), ring(NOSE - 0.2, 35.6), ring(*HOOD, 0.4), ring(*COWL, 0.6), ring(*CAB_TOP, 1.8)]
    high.append(ring(CAB_TOP[0] - 2.4, CAB_ROOF, 3.4))
    skins = [van.unlined(car.loft("cab_low", low, car.material("ochre", OCHRE), made.root))]
    skins.append(van.unlined(car.loft("cab", high, made.cab, made.root)))
    for side in (RIGHT, LEFT):
        for skin in skins:
            well = (AXLES[0], side * 15.0, side * (CAB_HALF + 3.0), WHEEL, WHEEL + 1.4)
            made.cut(skin, car.disc("well", *well, flat(car.TYRE), made.root, lined=False))
        with wide(CAB_HALF):
            cab_side(made, skins, side)
        y = side * (CAB_HALF - 0.6)
        made.folds(
            ((HOOD[0], y, HOOD[1]), (COWL[0], y, COWL[1])), ((COWL[0], y, COWL[1]), (CAB_TOP[0], y * 0.95, 58.0))
        )
        # The gap between the hood's lid and the fender.
        made.folds(((HOOD[0] - 0.6, side * 18.0, HOOD[1] + 0.2), (COWL[0] + 1.6, side * 18.8, COWL[1] - 0.1)))
        arch(made, side)
    made.folds(((HOOD[0], 2.4 - CAB_HALF, HOOD[1]), (HOOD[0], CAB_HALF - 2.4, HOOD[1])))
    shield(made, skins[1])
    face(made)


def arch(made, side):
    """The lip of the fender round the front wheel."""
    bend = [math.radians(8.0 + 164.0 * n / 14) for n in range(15)]
    near, far = WHEEL + 1.4, WHEEL + 2.8
    rim = [(AXLES[0] + far * math.cos(a), WHEEL + far * math.sin(a)) for a in bend]
    rim += [(AXLES[0] + near * math.cos(a), WHEEL + near * math.sin(a)) for a in reversed(bend)]
    made.prism("fender_lip", rim, sorted((side * (CAB_HALF - 0.6), side * (CAB_HALF + 0.7))), made.dark)


def cab_side(made, skins, side):
    """One side of the cab: the door with its window, the step, the grip, the mirror on its arms and the lamp."""
    x0, x1 = CAB_DOOR
    for skin in skins:
        made.gap(skin, side, CAB_DOOR, CAB_DOOR_UP, 0.9, 0.7)
    window = [(x0 + 2.4, 38.0), (x1 + 2.0, 38.0), (x1 - 1.4, 55.2), (x0 + 2.4, 55.2)]
    made.cut(skins[1], made.slab("window", side, window, flat(GLASS), 1.6, 2.2))
    glint = [(x0 + 5.4, 38.8), (x0 + 9.4, 38.8), (x0 + 14.4, 54.4), (x0 + 10.4, 54.4)]
    made.slab("window_light", side, glint, flat(GLINT), -1.7, 1.9)
    made.plate("window_sill", side, (x0 + 1.6, x1 + 1.6), (36.8, 38.0), car.material("sill_trim", OCHRE), 0.4)
    made.plate("door_handle", side, (x0 + 2.0, x0 + 6.0), (32.6, 34.0), made.dark, 0.9)
    for z in (22.0, 34.0):
        made.plate("cab_hinge", side, (x1 - 1.2, x1 + 1.4), (z, z + 1.8), made.dark, 0.6)
    made.plate("cab_step", side, (x0 + 1.0, x1 - 6.0), (8.2, 9.8), made.steel, 1.4, 5.0)
    for x in (x0 + 3.0, x1 - 9.6):
        made.across("cab_step_arm", side, (x, CAB_HALF - 2.4, 9.6), (x + 1.4, CAB_HALF - 1.0, SILL + 1.4), made.dark)
    for up in (39.4, 51.0):
        end = (84.6, side * (CAB_HALF + MIRROR - 2.4), up)
        made.rod("mirror_arm", (82.6, side * (CAB_HALF - 1.6), up), end, 0.8, made.dark)
    made.across("mirror", side, (83.6, CAB_HALF + 1.6, 38.0), (85.4, CAB_HALF + MIRROR, 52.4), made.dark)
    made.across("mirror_glass", side, (83.3, CAB_HALF + 2.2, 39.2), (83.6, CAB_HALF + MIRROR - 0.6, 51.4), made.steel)
    made.plate("fender_lamp", side, (NOSE - 4.6, NOSE - 2.2), (30.0, 32.2), flat(AMBER), 0.4)


def shield(made, skin):
    """The windshield, set into the skin, with a streak of light, the frame between its halves and two wipers."""
    slope = (CAB_TOP[0] - COWL[0], CAB_TOP[1] - COWL[1])
    steep = math.hypot(*slope)

    def spot(across, up, lift):
        x, z = COWL[0] + slope[0] * up, COWL[1] + slope[1] * up
        return x + lift * slope[1] / steep, across * (CAB_HALF - 3.4 - 1.2 * up), z - lift * slope[0] / steep

    def pane(name, corners, stuff, lifts):
        return made.solid(name, [spot(*at, lift) for lift in lifts for at in corners], BLOCK, stuff)

    for a, b in ((-1.0, -0.03), (0.03, 1.0)):
        made.cut(skin, pane("shield", ((a, 0.08), (b, 0.08), (b, 0.94), (a, 0.94)), flat(GLASS), (-0.8, 1.4)))
    for a in (-0.78, 0.22):
        glint = ((a, 0.12), (a + 0.2, 0.12), (a + 0.42, 0.9), (a + 0.22, 0.9))
        pane("shield_light", glint, flat(GLINT), (-0.9, -0.7))
    for a in (0.06, 0.86):
        blade = ((a, 0.1), (a - 0.62, 0.42), (a - 0.62, 0.47), (a, 0.16))
        pane("wiper", blade, made.dark, (-0.3, 0.3))


def face(made):
    """The grille, the lamps, the bumper with the blank plate and the small lamps on the cab's roof."""
    steel = car.material("bumper", STEEL)
    made.box("grille", (NOSE - 1.6, -12.4, 20.4), (NOSE + 0.2, 12.4, 33.6), made.dark)
    for n in range(4):
        z = 22.0 + 3.0 * n
        made.box("grille_bar", (NOSE - 1.0, -12.0, z), (NOSE + 0.6, 12.0, z + 1.3), steel)
    for side in (RIGHT, LEFT):
        made.across("lamp_frame", side, (NOSE - 2.4, 13.8, 21.4), (NOSE + 0.3, 22.6, 32.0), made.dark)
        made.across("headlamp", side, (NOSE - 2.4, 14.8, 25.4), (NOSE + 0.7, 21.6, 31.0), flat(HEADLAMP))
        made.across("blinker", side, (NOSE - 2.4, 14.8, 22.4), (NOSE + 0.7, 21.6, 24.4), flat(AMBER))
    made.box("bumper", (NOSE - 4.0, 0.4 - CAB_HALF, 9.4), (BUMPER, CAB_HALF - 0.4, 16.4), steel)
    made.box("bumper_lip", (NOSE - 1.0, 0.4 - CAB_HALF, 16.0), (BUMPER - 0.4, CAB_HALF - 0.4, 16.8), made.dark)
    made.box("front_plate", (BUMPER - 0.6, -4.0, 10.8), (BUMPER + 0.1, 4.0, 14.8), flat(PLATE))


# ----------------------------------------------------------------------------- below it ---


def chassis(made):
    """What is under the box: the two long beams, the axles with their springs, the tank, the locker and the flaps."""
    dark = flat(CHASSIS)
    for side in (RIGHT, LEFT):
        made.across("beam", side, (REAR + 0.4, 8.6, 13.0), (NOSE - 6.0, 10.8, UNDER - 0.4), dark)
        for x in AXLES:
            for n, long in enumerate((11.0, 8.0, 5.0)):
                made.across("spring", side, (x - long, 9.0, 13.6 - 1.3 * n), (x + long, 11.4, 14.7 - 1.3 * n), dark)
    for x in AXLES:
        made.box("axle", (x - 1.4, -18.0, WHEEL - 1.4), (x + 1.4, 18.0, WHEEL + 1.4), dark)
    for x in (-52.0, -8.0, 14.0, 34.0):
        made.box("cross_beam", (x - 1.0, 1.0 - HALF, 17.4), (x + 1.0, HALF - 1.0, UNDER + 0.1), dark)
    made.box("behind", (REAR + 2.0, -8.6, 7.0), (NOSE - 8.0, 8.6, UNDER), flat("1b1a1f"))
    start, end = 25.0, 46.0
    tank = [(0.0, start), (4.4, start), (5.2, start + 0.8), (5.2, end - 0.8), (4.4, end), (0.0, end)]
    made.solid("tank", *turned((-20.0, 13.4), lambda out, a, b: (out, a, b), tank, 32), made.steel)
    for x in (start + 4.0, end - 5.6):
        strap = [(5.4, x), (5.4, x + 1.6)]
        made.solid("tank_band", *turned((-20.0, 13.4), lambda out, a, b: (out, a, b), strap, 32), made.dark)
    made.across("locker", LEFT, (start, 14.0, 8.6), (end, HALF - 1.4, 19.6), car.material("locker", PANEL))
    made.across("locker_lid", LEFT, (start + 1.0, 20.0, 9.8), (end - 1.0, HALF - 1.0, 18.4), made.paint)
    made.across("locker_latch", LEFT, (34.4, 20.0, 13.6), (36.8, HALF - 0.5, 15.0), made.dark)
    for side in (RIGHT, LEFT):
        made.across("flap", side, (AXLES[1] - 13.0, FACE - 13.0, 5.0), (AXLES[1] - 12.2, FACE, UNDER), dark)


def wheels(made):
    """Steel wheels as a truck's: round holes in a dish, in front bulging out to the hub, at the rear, where two tires
    stand side by side, sunk deep."""
    tire, steel, hole = flat(car.TYRE), car.material("wheel_steel", "5a5b61"), flat("26252b")
    with wide(FACE):
        for n, (x, side) in enumerate(itertools.product(AXLES, (RIGHT, LEFT))):
            front = n < 2
            dish = [(6.6, 0.05), (6.0, -0.5), (4.4, -0.3), (3.2, 0.3), (2.6, 0.7), (0.0, 0.7)]
            if not front:
                dish = [(6.6, 0.05), (6.2, -1.6), (4.6, -2.2), (3.2, -2.0), (2.5, -0.4), (0.0, -0.2)]
            for out in (0.0,) if front else (0.0, -7.4):
                rubber = [(0.0, -6.4), (WHEEL - 0.6, -6.4), (WHEEL, -5.8), (WHEEL, -0.8), (WHEEL - 0.8, 0.0)]
                rubber += [(6.8, 0.0), (6.4, -2.6 if out == 0.0 else 0.0)]
                made.on_axle("wheel", x, side, [(r, o + out) for r, o in rubber], tire)
            made.on_axle("hub.dish", x, side, dish, steel)
            for k in range(6):
                turn = math.radians(90.0) + math.tau * k / 6
                middle, deep = (4.9 * math.cos(turn), 4.9 * math.sin(turn)), -0.2 if front else -2.0
                ring = [math.tau * m / 14 for m in range(14)]
                points = [
                    (x + middle[0] + 0.95 * math.cos(a), side * (FACE + deep), WHEEL + middle[1] + 0.95 * math.sin(a))
                    for a in ring
                ]
                made.solid("hub.hole", points, [tuple(range(14))], hole)
            made.on_axle("hub.cap", x, side, [(1.4, dish[-1][1] + 0.1), (0.0, dish[-1][1] + 0.2)], hole, 14)


# ------------------------------------------------------------------------------ the load ---


def room(made):
    """The inside of the box: a floor of boards, slatted walls with the rails the straps hook into, and the load."""
    boards, gap, slat, steel, strap = (
        daylit(*spot)
        for spot in (("boards", BOARDS), ("gap", "4b4136"), ("slat", SLATS), ("rail_in", "9a9890"), ("strap", STRAP))
    )
    made.box("floor", (REAR + 0.4, -WALL, DECK - 0.1), (BULKHEAD, WALL, DECK + 0.2), boards)
    for n in range(1, 9):
        y = -WALL + 2.0 * WALL * n / 9
        made.box("floor_gap", (REAR + 0.6, y - 0.3, DECK), (BULKHEAD, y + 0.3, DECK + 0.3), gap)
    for side in (RIGHT, LEFT):
        runs = (REAR + 2.0, SIDE_DOOR[0] - 1.0), (SIDE_DOOR[1] + 1.0, BULKHEAD)
        for (x0, x1), z in itertools.product(runs, (30.0, 39.0, 48.0, 57.0, 66.0)):
            made.across("wall_slat", side, (x0, WALL - 0.8, z), (x1, WALL + 0.1, z + 2.6), slat)
        for x0, x1 in runs:
            made.across("strap_rail", side, (x0, WALL - 1.2, 43.4), (x1, WALL + 0.1, 45.0), steel)
        for x in (REAR + 3.0, REAR + 6.4):
            made.across("loose_strap", side, (x, WALL - 1.8, 30.0), (x + 1.2, WALL - 1.0, 44.2), strap)
    for load in (sofa, cartons, dresser, odds):
        load(made)


def sofa(made):
    """A sofa two metres long by the right wall, a quilted blanket over its middle and a strap round it, and a mattress
    on its edge against the front of the box."""
    cloth, quilt, seam, strap = (
        daylit(*spot) for spot in (("sofa", CLOTH), ("quilt", QUILT), ("quilt_seam", SEAM), ("sofa_strap", STRAP))
    )
    foot, start, end, floor = daylit("foot", WOOD), REAR + 4.0, REAR + 54.0, DECK + 2.4
    wall, front = -24.0, -3.0  # its back, and its front edge: 0.84 m deep
    made.box("seat", (start, wall, floor), (end, front - 0.6, floor + 5.6), cloth)
    made.box("seat_back", (start, wall, floor), (end, wall + 5.6, floor + 18.0), cloth)
    for x in (start, end - 4.4):
        made.box("arm", (x, wall, floor), (x + 4.4, front, floor + 13.0), cloth)
        for y in (wall + 1.4, front - 3.0):
            made.box("foot", (x + 1.0, y, DECK), (x + 2.6, y + 1.6, floor), foot)
    for n in range(3):
        x = start + 4.8 + 13.5 * n
        made.box("cushion", (x, wall + 5.0, floor + 5.6), (x + 13.0, front, floor + 9.0), cloth)
        made.box("cushion", (x, wall + 5.0, floor + 9.2), (x + 13.0, wall + 8.0, floor + 18.6), cloth)
    # The blanket lies over the back and the seat and hangs down in front.
    low, far = start + 14.0, start + 33.0
    made.box("quilt", (low, wall + 7.6, floor + 8.9), (far, front + 0.8, floor + 9.8), quilt)
    made.box("quilt", (low, wall - 0.4, floor + 18.4), (far, wall + 8.8, floor + 19.4), quilt)
    made.box("quilt", (low, wall + 8.0, floor + 9.0), (far, wall + 8.8, floor + 19.4), quilt)
    made.box("quilt", (low, front, floor + 1.6), (far, front + 0.8, floor + 9.8), quilt)
    for n in range(1, 5):
        x = low + 3.8 * n
        made.box("seam", (x - 0.3, wall + 8.0, floor + 9.4), (x + 0.3, front + 1.0, floor + 10.0), seam)
        made.box("seam", (x - 0.3, wall + 8.4, floor + 9.6), (x + 0.3, wall + 9.0, floor + 19.6), seam)
    x = start + 8.0
    made.box("sofa_strap", (x, front - 0.2, floor), (x + 1.4, front + 0.4, floor + 9.4), strap)
    made.box("sofa_strap", (x, wall + 5.0, floor + 9.0), (x + 1.4, front + 0.4, floor + 9.5), strap)
    made.box("mattress", (39.4, -24.0, DECK + 0.3), (44.8, 11.0, DECK + 47.0), daylit("linen", LINEN))
    made.box("mattress_seam", (39.2, -24.0, DECK + 23.0), (39.5, 11.0, DECK + 24.0), daylit("linen_seam", "8f8a7c"))


def carton(made, low, size, code):
    """A carton with tape along its top and down the faces that can be seen, and a flap's edge across it."""
    (x, y, z), (long, across, high) = low, size
    made.box("carton", low, (x + long, y + across, z + high), daylit("carton", code))
    tape, middle = daylit("tape", TAPE), y + across / 2.0
    top = z + high + 0.08
    made.box("tape", (x - 0.1, middle - 0.8, top - 3.4), (x + long + 0.1, middle + 0.8, top), tape)


def label(made, low, high):
    made.box("label", low, high, daylit("label", TAPE))


def cartons(made):
    """Cartons of 0.4 to 0.6 m along the left wall by the rear, the near one with the broad tan label today's drawing
    has, and two more with an armchair's seat behind the door in the right side."""
    floor = DECK + 0.2
    carton(made, (REAR + 4.0, 9.6, floor), (15.0, 14.6, 13.0), CARTON)
    label(made, (REAR + 3.7, 12.0, floor + 3.0), (REAR + 4.1, 21.0, floor + 8.0))
    carton(made, (REAR + 5.6, 11.4, floor + 13.0), (12.0, 12.4, 10.6), PARCEL)
    carton(made, (REAR + 7.4, 12.8, floor + 23.6), (10.0, 10.6, 8.4), CARTON)
    carton(made, (REAR + 20.6, 8.6, floor), (13.4, 15.4, 16.0), PARCEL)
    carton(made, (REAR + 21.6, 11.0, floor + 16.0), (11.0, 12.0, 10.0), CARTON)
    carton(made, (REAR + 36.0, 9.4, floor), (14.0, 14.6, 13.6), CARTON)
    # Behind the right side's door.
    carton(made, (-1.0, -21.0, floor), (12.6, 13.0, 12.4), CARTON)
    label(made, (1.4, -21.3, floor + 3.4), (8.8, -20.9, floor + 8.0))
    carton(made, (0.6, -19.4, floor + 12.4), (10.0, 10.4, 9.0), PARCEL)
    carton(made, (13.0, -19.0, floor), (11.0, 12.0, 17.0), PARCEL)
    label(made, (15.0, -19.3, floor + 9.0), (21.0, -18.9, floor + 13.0))


def dresser(made):
    """What one sees through the left side's door: a dresser a metre long under a blanket, with a carton on it."""
    quilt, wood, floor = daylit("dresser_quilt", QUILT), daylit("wood", WOOD), DECK + 0.2
    x0, x1, y0, y1 = -2.0, 22.0, 7.0, 19.0
    made.box("dresser", (x0, y0, floor), (x1, y1, floor + 22.0), wood)
    for z in (1.6, 8.4, 15.2):
        made.box(
            "drawer", (x0 + 1.2, y1 - 0.2, floor + z), (x1 - 1.2, y1 + 0.5, floor + z + 5.8), daylit("drawer", "a3754d")
        )
        for x in (x0 + 6.0, x1 - 7.6):
            made.box(
                "knob", (x, y1 + 0.4, floor + z + 2.2), (x + 1.6, y1 + 1.1, floor + z + 3.6), daylit("knob", CREAM)
            )
    made.box("dresser_quilt", (x0 - 0.8, y0 - 0.8, floor + 17.4), (x1 + 0.8, y1 + 1.2, floor + 23.0), quilt)
    for n in range(1, 6):
        x = x0 + (x1 - x0) * n / 6
        made.box(
            "seam", (x - 0.3, y0 - 0.9, floor + 17.4), (x + 0.3, y1 + 1.3, floor + 23.2), daylit("dresser_seam", SEAM)
        )
    carton(made, (4.0, 8.0, floor + 23.0), (12.0, 9.0, 9.0), CARTON)
    label(made, (6.4, 16.8, floor + 25.0), (13.0, 17.3, floor + 29.4))


def odds(made):
    """A floor lamp in the aisle with its shade on, and the hand truck the movers use, stood by the cartons."""
    steel, shade, floor = daylit("lamp_steel", "8d877a"), daylit("lampshade", "e6d9b4"), DECK + 0.2
    x, y = REAR + 13.0, 1.6

    def upright(name, rings, stuff):
        made.solid(name, *turned((x, y), lambda up, a, b: (a, b, up), rings, 24), stuff)

    upright("lamp_foot", ((0.0, floor), (4.0, floor), (3.6, floor + 1.2), (0.0, floor + 1.2)), steel)
    upright("lamp_pole", ((0.6, floor + 1.0), (0.6, floor + 31.0)), steel)
    upright("lampshade", ((5.6, floor + 28.0), (3.4, floor + 37.0), (0.0, floor + 37.0)), shade)
    # The hand truck: its frame, its toe plate and its two wheels.
    frame, x, (y0, y1) = daylit("hand_truck", "8f949c"), REAR + 3.4, (-0.6, 8.0)
    for across in (y0, y1):
        made.rod("frame", (x, across, floor + 1.6), (x + 5.0, across, floor + 28.0), 1.1, frame)
    for n in range(4):
        z = 5.0 + 7.4 * n
        lean = 5.0 * (z - 1.6) / 26.4
        made.box("rung", (x + lean - 0.5, y0, floor + z), (x + lean + 0.5, y1, floor + z + 1.1), frame)
    made.box("toe", (x - 5.0, y0 - 0.6, floor + 0.2), (x + 0.6, y1 + 0.6, floor + 0.9), daylit("toe", "9a9890"))
    for out in (y0 - 2.0, y1 + 0.6):
        spots = [(2.6, out), (2.6, out + 1.5)]
        profile = [(0.0, spots[0][1]), *spots, (0.0, spots[1][1])]
        points = turned((x + 2.6, floor + 2.6), lambda off, a, b: (a, off, b), profile, 20)
        made.solid("hand_wheel", *points, daylit("rubber", "3a373d"))


def build():
    """Builds the van and hands back its root, which carries its heading."""
    with wide(HALF):
        made = Build()
        for part in (box, doors, ramp, cab, chassis, wheels, room):
            part(made)
    return made.root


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
        at = [
            spot[axis]
            for name, spot in spots
            if not name.startswith(tuple(without)) and (names is None or name.startswith(names))
        ]
        return min(at), max(at)

    def span(axis, names=None, without=()):
        low, high = reach(axis, names, without)
        return round(high - low, 1)

    on_ramp = ("ramp", "cleat")
    return {
        "a metre": METRE,
        "long, the van": span(0, without=(*on_ramp, "slot_rail")),
        "long, with its ramp down": span(0),
        "the ramp on the ground, long and wide": [round(REAR - FOOT, 1), span(1, ("ramp_side",))],
        "the ramp itself, long": round(math.hypot(REAR - FOOT, DECK), 1),
        "the ramp's slope in degrees": round(math.degrees(math.atan2(DECK, REAR - FOOT)), 1),
        "wide, its box": 2 * HALF,
        "wide over its open doors": span(1, ("rear_door", "side_door")),
        "wide over its mirrors": span(1, ("mirror",)),
        "high, its box": round(reach(2)[1], 1),
        "high, its cab": CAB_ROOF,
        "a wheel, high": 2 * WHEEL,
        "the box's floor over the ground": DECK,
        "the box inside, long, wide and high": [round(BULKHEAD - REAR, 1), 2 * WALL, CEILING - DECK],
        "the rear opening, wide and high": [2 * OPENING[0], round(OPENING[1] - DECK, 1)],
        "a side door, wide and high": [SIDE_DOOR[1] - SIDE_DOOR[0], SIDE_TOP - DECK],
        "the cab's door, wide and high": [round(b - a, 1) for a, b in (CAB_DOOR, CAB_DOOR_UP)],
        "the sofa, long, deep and high": [
            span(0, ("seat",)), round(reach(1, ("arm",))[1] - reach(1, ("seat_back",))[0], 1),
            round(reach(2, ("cushion",))[1] - DECK, 1),
        ],
    }  # fmt: skip


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="moving_van.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--view", action="append", choices=tuple(CANVASES), help="one direction (repeatable; all)")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size it is rendered at (16)")
    parser.add_argument("--blend", type=Path, help="also save the scene as this .blend file")
    options = parser.parse_args(given)
    canvases = {way: CANVASES[way] for way in options.view or CANVASES}
    press = mail.sized()
    van.police.long_shadows = lambda out: press.shadows(van.police, build, {way: (way, False) for way in canvases}, out)
    van.render("moving_van", build, canvases, options)
    (options.out / "measures.json").write_text(json.dumps(measures(), indent=1) + "\n", encoding="utf-8")


main()
