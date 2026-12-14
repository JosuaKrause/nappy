"""Models the moving van, a small box truck with its doors open and its ramp down, and renders it in eight directions.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python moving_van.py -- --out DIR

It is modelled after the small box trucks movers rent: a cab with a short hood, a ribbed box that reaches over the cab,
two doors at the rear folded back along the sides, a ramp from the floor to the ground, and a door in the left side of
the box, as furniture vans have one. The game shows it heading west and heading north and no other way.

The camera, the light, the lines, the cut into parts and the long shadow are those of the delivery van and the police
car (`van.py`, brisk-toad), and the pieces it is put together from those of the unmarked van (`unmarked_van.py`), each
run from its own folder; nothing of them is copied.

Under DIR: `moving_van_<direction>.png`, the same finer in `large/`, and the long shadows in `shadow/`.
`--wheel spokes` puts the five muted spokes of the crowd's cars (`wheels.py`, busy-koala) on it, to compare.
"""

import argparse
import contextlib
import itertools
import math
import sys
import types
from pathlib import Path

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(EVIDENCE / "brisk-toad-blender-delivery-van-2026-12-14"))

import van  # noqa: E402

car = van.car
kit = van.police.script(EVIDENCE / "brisk-toad-blender-unmarked-van-2026-12-14" / "unmarked_van.py", "unmarked_van")
flat, BLOCK, RIGHT, LEFT = kit.flat, kit.BLOCK, kit.RIGHT, kit.LEFT

# The van's measures in the game's pixels, the nose toward +x and its right side at negative y. From the bumper to the
# foot of the ramp it is 54 long, as today's is, with its middle halfway between the two.
BUMPER, FOOT = 27.0, -27.0
HALF, CAB_HALF = 13.4, 11.9  # half the width of the box, and of the cab
REAR, FRONT, BROW = -15.0, 14.0, 19.8  # the box, and how far it reaches over the cab
UNDER, DECK, CEILING, ROOF = 9.2, 10.2, 28.4, 30.4
WALL, BULKHEAD = HALF - 1.0, 13.0
SIDE_DOOR = (-2.7, 5.7)
NOSE, CAB_REAR = 26.2, 14.7
WAIST, HOOD, COWL, CAB_TOP, CAB_ROOF = 8.0, (25.6, 12.6), (22.5, 14.0), (20.3, 20.4), 21.2
WHEEL, AXLES = 4.6, (20.4, 0.6, -9.6)
FACE = 12.9  # how far from the middle the face of a tire is
AJAR = math.radians(13.0)  # how far a rear door stands off the side it is folded back to
RAMP_HALF, PLANK = 10.4, 0.9

# From `art/events/moving_van*.svg`.
YELLOW, OCHRE, SAGE, PANEL, TOPSIDE = "c9b458", "6f673f", "9aa08a", "7f8672", "b3b89e"
DOOR_INSIDE, METAL, CREAM, GLASS, GLINT = "6f7565", "777468", "c9c0a8", "2f3742", "73808a"
HEADLAMP, TAIL_LAMP, CARTON, TAPE = "e8dcc4", "c4503c", "6f6254", "c9b98a"
# And what those drawings do not have.
AMBER, CHASSIS, STEEL, PLATE = "c98f45", "2b2930", "55565c", "8f8a7c"
BOARDS, SLATS, WALLS = "8d7b62", "8a7d68", "6b6a62"
QUILT, SEAM, LINEN, WOOD, RUG, STRAP, PARCEL = "5f7590", "46586e", "c9c3b2", "8a5f3c", "9a5a4a", "c07a3a", "a88258"

# How much of its color a thing in the box keeps, by how far from the nearer of the two openings it is. It starts and
# ends where the player's pick for the boxy delivery truck does ("darkest" in `boxy_truck.py`).
DAYLIGHT = ((0.0, 0.80), (2.5, 0.64), (5.0, 0.51), (8.0, 0.38), (11.0, 0.28), (15.0, 0.19), (20.0, 0.12))
HIGH = 0.4  # and what is lost of that from the floor up to the ceiling
INDOOR_TONES = [(-1.0, 0.64), (0.2, 0.82), (0.7, 1.0)]

# (canvas width, canvas height, empty rows under the drawing).
CANVASES = van.headings(side=(56, 42, 0), aslant=(66, 66, 1), end=(38, 56, 0))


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
    """A color that gets darker, in steps, with the way from the nearer opening, the rear one or the one in the side."""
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
    far = sum_of("MINIMUM", sum_of("SUBTRACT", x, REAR), sum_of("ADD", sum_of("SUBTRACT", HALF, y), beside))
    ramp = nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.interpolation = "CONSTANT"
    while len(ramp.color_ramp.elements) < len(DAYLIGHT):
        ramp.color_ramp.elements.new(0.5)
    for element, (start, share) in zip(ramp.color_ramp.elements, DAYLIGHT, strict=True):
        element.position, element.color = start / 30.0, (share, share, share, 1.0)
    links.new(sum_of("DIVIDE", far, 30.0), ramp.inputs["Fac"])
    risen = sum_of("SNAP", sum_of("SUBTRACT", z, DECK), 4.5)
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

    def prism(self, name, outline, across, stuff):
        """A solid with this outline, seen from the side, between two distances from the middle."""
        count = len(outline)
        points = [(x, y, z) for y in across for x, z in outline]
        faces = [tuple(range(count)), tuple(range(count, 2 * count))]
        faces += [(n, (n + 1) % count, count + (n + 1) % count, count + n) for n in range(count)]
        return self.solid(name, points, faces, stuff)

    def folds(self, *lines):
        for start, end in lines:
            self.rod("fold", start, end, kit.FOLD, self.line)


# ------------------------------------------------------------------ the box ---


def box(made):
    """The box, hollow, with its lip over the cab; its rails, its ribs, its roof and the door in its left side."""
    shell = made.prism("shell", [(REAR, UNDER), (FRONT, UNDER), (FRONT, ROOF), (REAR, ROOF)], (-HALF, HALF), made.paint)
    lining = daylit("lining", WALLS)
    made.cut(shell, made.box("room", (REAR - 1.0, -WALL, DECK), (BULKHEAD, WALL, CEILING), lining))
    opening = (SIDE_DOOR[0], WALL - 0.5, DECK), (SIDE_DOOR[1], HALF + 1.0, CEILING - 0.8)
    made.cut(shell, made.box("side_opening", *opening, flat("35322f")))
    # The lip, with a round edge in front, in the cab's yellow: from behind it is all that is seen of that color.
    lip = [(FRONT, 21.9), (BROW - 1.6, 21.9), (BROW, 23.4), (BROW, 28.4), (BROW - 0.6, 29.8), (BROW - 2.0, ROOF)]
    made.prism("lip", [*lip, (FRONT, ROOF)], (-HALF, HALF), made.cab)
    for side in (RIGHT, LEFT):
        y = side * (HALF - 0.05)
        made.folds(((FRONT, y, 22.0), (FRONT, y, ROOF)), ((REAR + 0.2, y, UNDER + 0.2), (FRONT, y, UNDER + 0.2)))
        made.folds(((FRONT, y, 21.9), (BROW - 1.6, y, 21.9)), ((REAR + 0.2, y, ROOF), (BROW - 1.8, y, ROOF)))
    # Where the roof bends down to the front there is no line: two so close together ran into one speckled band.
    made.folds(((FRONT, -HALF, ROOF), (FRONT, HALF, ROOF)))
    made.folds(((REAR + 0.1, -HALF, ROOF), (REAR + 0.1, HALF, ROOF)))
    sides(made, shell)
    # The roof, a little lighter, with a raised edge and the bows that carry it showing through.
    deck, edge = car.material("roof", TOPSIDE), car.material("edge", SAGE)
    made.box("roof", (REAR + 1.0, 1.2 - HALF, ROOF - 0.1), (FRONT - 0.6, HALF - 1.2, ROOF + 0.25), deck)
    for n in range(5):
        x = REAR + 3.8 + 5.2 * n
        made.box("bow", (x - 0.45, 1.4 - HALF, ROOF), (x + 0.45, HALF - 1.4, ROOF + 0.6), edge)
    rear_frame(made)


def sides(made, shell):
    """The sheet between the ribs, the light rail along the top and the rub rail along the foot."""
    sheet, rail = car.material("panel", PANEL), car.material("rail", TOPSIDE)
    for side in (RIGHT, LEFT):
        bays = [(REAR + 1.0, FRONT - 0.7)] if side == RIGHT else [(REAR + 1.0, SIDE_DOOR[0] - 1.0)]
        bays += [] if side == RIGHT else [(SIDE_DOOR[1] + 1.0, FRONT - 0.7)]
        for x0, x1 in bays:
            made.cut(shell, made.plate("sheet", side, (x0, x1), (11.6, 27.2), sheet, 1.0, 0.35))
            count = round((x1 - x0) / 4.6)
            for n in range(1, count):
                x = x0 + (x1 - x0) * n / count
                made.plate("rib", side, (x - 0.5, x + 0.5), (11.5, 27.3), made.paint, 0.1)
        made.plate("top_rail", side, (REAR + 0.4, FRONT - 0.4), (28.3, 29.7), rail, 0.2)
        made.plate("rub_rail", side, (REAR + 0.4, FRONT - 0.2), (9.7, 10.4), made.metal, 0.35)
        for x in (REAR + 1.4, BROW - 2.2):
            made.plate("side_lamp", side, (x - 0.7, x + 0.7), (28.4, 29.5), flat(AMBER), 0.4)


def leaf(made, name, hinge, way, out, long, up, bars):
    """A door that stands open: `hinge` is where it hangs, `way` where its free edge points and `out` the way its inner
    face looks. The inner face has a frame, two rods that lock it with their handles, and its hinges."""
    low, high = up

    def piece(name, along, height, proud, stuff):
        points = [
            (hinge[0] + way[0] * u + out[0] * v, hinge[1] + way[1] * u + out[1] * v, z)
            for z in height
            for u, v in ((along[0], proud[0]), (along[1], proud[0]), (along[1], proud[1]), (along[0], proud[1]))
        ]
        made.solid(name, points, BLOCK, stuff)

    frame, board = car.material("door_frame", SAGE), car.material("door_inside", DOOR_INSIDE)
    piece(name, (0.0, long), up, (0.0, 0.8), frame)
    piece(f"{name}_inside", (1.0, long - 1.0), (low + 1.1, high - 1.1), (0.7, 0.85), board)
    piece(f"{name}_brace", (1.0, long - 1.0), (low + 8.2, low + 9.2), (0.7, 1.05), frame)
    for u in bars:
        piece(f"{name}_rod", (u - 0.3, u + 0.3), (low + 0.4, high - 0.4), (0.9, 1.4), made.cream)
        piece(f"{name}_handle", (u - 1.6, u + 0.3), (low + 5.6, low + 6.4), (1.2, 1.8), made.dark)
    for z in (low + 2.0, (low + high) / 2.0, high - 2.0):
        piece(f"{name}_hinge", (-0.5, 1.8), (z - 0.5, z + 0.5), (-0.2, 1.1), made.dark)
    # The line round it, on the edges that stand free.
    piece(f"{name}_edge", (long - 0.1, long + 0.35), up, (-0.1, 0.9), made.line)
    piece(f"{name}_foot", (0.0, long + 0.35), (low - 0.35, low + 0.1), (-0.1, 0.9), made.line)


def doors(made):
    """The two rear doors, folded back along the sides, and the side door, folded forward flat."""
    for side in (RIGHT, LEFT):
        way, out = (math.cos(AJAR), side * math.sin(AJAR)), (-math.sin(AJAR), side * math.cos(AJAR))
        leaf(made, "rear_door", (REAR + 0.2, side * (HALF + 0.3)), way, out, 11.8, (DECK, CEILING + 0.4), (8.6,))
    hinge = (SIDE_DOOR[1] + 0.2, HALF + 0.15)
    leaf(made, "side_door", hinge, (1.0, 0.0), (0.0, 1.0), 7.9, (DECK + 0.2, CEILING - 0.8), (5.6,))


def rear_frame(made):
    """What is round the rear opening: the posts, the header with its lamps, the sill with the lamps and the plate."""
    tail, sill = flat(TAIL_LAMP), car.material("sill", STEEL)
    made.box("header", (REAR - 0.3, -HALF, CEILING), (REAR + 0.3, HALF, ROOF - 0.1), car.material("head", TOPSIDE))
    for side in (RIGHT, LEFT):
        made.across("post", side, (REAR - 0.3, WALL, UNDER), (REAR + 0.3, HALF, CEILING), made.paint)
        made.across("tail_lamp", side, (REAR - 0.9, 10.9, 6.4), (REAR + 0.4, 13.3, 8.9), tail)
        made.across("turn_lamp", side, (REAR - 0.9, 10.9, 5.0), (REAR + 0.4, 13.3, 6.3), flat(AMBER))
        made.across("top_lamp", side, (REAR - 0.6, HALF - 2.4, 28.9), (REAR, HALF - 0.6, 30.0), tail)
    for y in (-2.6, 0.0, 2.6):
        made.box("top_lamp", (REAR - 0.6, y - 0.6, 28.9), (REAR, y + 0.6, 30.0), tail)
    made.box("sill", (REAR - 0.7, -HALF, UNDER - 0.3), (REAR + 0.6, HALF, DECK + 0.05), sill)
    made.box("step", (REAR - 0.8, -HALF, 4.4), (REAR + 0.2, HALF, 5.2), sill)
    made.box("plate", (REAR - 0.8, -10.4, 6.2), (REAR - 0.3, -7.0, 8.2), flat(PLATE))


def ramp(made):
    """The ramp: two planks side by side, three rails along them, cleats across, and the hooks it hangs by."""
    (x0, z0), (x1, z1) = (REAR - 0.5, DECK + 0.1), (FOOT, 0.0)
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
    piece("ramp_side", (0.0, long), (-RAMP_HALF - 0.3, 0.3 - RAMP_HALF), (-PLANK - 0.3, -0.1), shade)
    piece("ramp_side", (0.0, long), (RAMP_HALF - 0.3, RAMP_HALF + 0.3), (-PLANK - 0.3, -0.1), shade)
    for n in range(6):
        u = 1.8 + 2.4 * n
        piece("cleat", (u - 0.45, u + 0.45), (1.0 - RAMP_HALF, RAMP_HALF - 1.0), (-0.1, 0.4), cleat)
    for y in (0.5 - RAMP_HALF, 0.0, RAMP_HALF - 0.5):
        piece("ramp_rail", (0.2, long - 0.4), (y - 0.5, y + 0.5), (-0.1, 1.0), made.cream)
    for y in (-7.0, 7.0):
        made.box("ramp_hook", (REAR - 1.1, y - 0.7, DECK - 0.4), (REAR + 0.8, y + 0.7, DECK + 0.5), made.dark)


# ------------------------------------------------------------------ the cab ---


def cab(made):
    """The cab: its skin from the sill to the roof, the hood in front of the windshield, the doors and the face."""

    def ring(front, up, inset=0.0):
        return car.plan(front, CAB_REAR, CAB_HALF - inset, 1.2, up)

    low = [ring(NOSE - 0.5, 3.6, 0.3), ring(NOSE, 4.8), ring(NOSE, WAIST)]
    high = [ring(NOSE, WAIST), ring(NOSE - 0.1, 11.0), ring(*HOOD, 0.2), ring(*COWL, 0.3), ring(*CAB_TOP, 1.0)]
    high.append(ring(CAB_TOP[0] - 1.2, CAB_ROOF, 1.9))
    skins = [van.unlined(car.loft("cab_low", low, car.material("ochre", OCHRE), made.root))]
    skins.append(van.unlined(car.loft("cab", high, made.cab, made.root)))
    for side in (RIGHT, LEFT):
        for skin in skins:
            well = (AXLES[0], side * 8.0, side * (CAB_HALF + 2.0), WHEEL, WHEEL + 0.5)
            made.cut(skin, car.disc("well", *well, flat(car.TYRE), made.root, lined=False))
        with wide(CAB_HALF):
            cab_side(made, skins[1], side)
        y = side * (CAB_HALF - 0.35)
        made.folds(
            ((HOOD[0], y, HOOD[1]), (COWL[0], y, COWL[1])), ((COWL[0], y, COWL[1]), (CAB_TOP[0], y * 0.95, 20.4))
        )
    made.folds(((HOOD[0], 1.2 - CAB_HALF, HOOD[1]), (HOOD[0], CAB_HALF - 1.2, HOOD[1])))
    shield(made, skins[1])
    face(made)


def cab_side(made, skin, side):
    """One side of the cab: the door with its window, the step, the mirror on its arms and the lamp on the fender."""
    made.gap(skin, side, (15.2, 22.0), (9.6, 20.0))
    window = [(15.9, 13.0), (22.1, 13.0), (20.0, 19.7), (15.9, 19.7)]
    made.cut(skin, made.slab("window", side, window, flat(GLASS), 1.0, 1.3))
    light = [(16.7, 13.9), (18.5, 13.9), (17.9, 18.9), (16.7, 18.9)]
    made.slab("window_light", side, light, flat(GLINT), -0.75, 0.9)
    made.plate("door_handle", side, (15.9, 17.4), (11.6, 12.3), made.dark, 0.4)
    made.plate("cab_step", side, (14.9, 16.0), (3.6, 5.0), car.material("step", STEEL), 0.5, 1.6)
    for up in (13.8, 18.0):
        made.rod(
            "mirror_arm", (21.6, side * (CAB_HALF - 1.0), up), (22.4, side * (CAB_HALF + 2.0), up), 0.45, made.dark
        )
    made.across("mirror", side, (21.8, CAB_HALF + 1.0, 13.2), (22.7, CAB_HALF + 2.9, 18.6), made.dark)
    made.plate("fender_lamp", side, (NOSE - 1.2, NOSE - 0.2), (9.6, 10.8), flat(AMBER), 0.25)


def shield(made, skin):
    """The windshield, set into the skin, with a streak of light, the frame between its halves and two wipers."""
    slope = (CAB_TOP[0] - COWL[0], CAB_TOP[1] - COWL[1])
    steep = math.hypot(*slope)

    def spot(across, up, lift):
        x, z = COWL[0] + slope[0] * up, COWL[1] + slope[1] * up
        return x + lift * slope[1] / steep, across * (CAB_HALF - 1.9 - 0.7 * up), z - lift * slope[0] / steep

    def pane(name, corners, stuff, lifts):
        return made.solid(name, [spot(*at, lift) for lift in lifts for at in corners], BLOCK, stuff)

    made.cut(skin, pane("shield", ((-1, 0.08), (1, 0.08), (1, 0.93), (-1, 0.93)), flat(GLASS), (-0.4, 0.9)))
    pane("shield_light", ((-0.72, 0.12), (-0.38, 0.12), (-0.12, 0.9), (-0.46, 0.9)), flat(GLINT), (-0.5, -0.3))
    for across in (0.1, 0.8):
        pane(
            "wiper", ((across, 0.1), (across - 0.5, 0.36), (across - 0.5, 0.44), (across, 0.18)), made.dark, (-0.3, 0.1)
        )


def face(made):
    """The grille, the lamps, the bumper with the blank plate, and the gap down the hood."""
    steel = car.material("bumper", STEEL)
    made.box("grille", (NOSE - 0.8, -6.2, 6.6), (NOSE + 0.1, 6.2, 11.0), made.dark)
    for z in (7.4, 8.7, 10.0):
        made.box("grille_bar", (NOSE - 0.5, -6.0, z), (NOSE + 0.25, 6.0, z + 0.55), steel)
    for side in (RIGHT, LEFT):
        made.across("lamp_frame", side, (NOSE - 0.8, 6.9, 6.9), (NOSE + 0.15, 11.2, 10.6), made.dark)
        made.across("headlamp", side, (NOSE - 0.8, 7.4, 7.9), (NOSE + 0.35, 10.7, 10.2), flat(HEADLAMP))
        made.across("blinker", side, (NOSE - 0.8, 7.4, 7.0), (NOSE + 0.35, 10.7, 7.7), flat(AMBER))
        made.across(
            "cab_lamp", side, (CAB_TOP[0] - 1.6, 6.0, CAB_ROOF - 0.1), (CAB_TOP[0] - 0.7, 7.4, 21.8), flat(AMBER)
        )
    made.box("bumper", (NOSE - 1.6, 0.2 - CAB_HALF, 3.2), (BUMPER, CAB_HALF - 0.2, 5.8), steel)
    made.box("front_plate", (BUMPER - 0.4, -2.2, 3.7), (BUMPER + 0.1, 2.2, 5.4), flat(PLATE))


# ---------------------------------------------------------------- below it ---


def chassis(made):
    """What is under the box: the two long beams, the axles, the tank, the locker, the mudguards and the flaps."""
    dark, steel = flat(CHASSIS), car.material("under", STEEL)
    for y in (-5.0, 5.0):
        made.box("beam", (REAR + 0.2, y - 0.9, 5.6), (CAB_REAR + 4.0, y + 0.9, UNDER + 0.1), dark)
    for x in AXLES:
        made.box("axle", (x - 0.7, -10.0, WHEEL - 0.7), (x + 0.7, 10.0, WHEEL + 0.7), dark)
    made.box("behind", (REAR + 1.0, -9.4, 2.4), (CAB_REAR + 8.0, 9.4, UNDER), flat("1b1a1f"))
    made.across("tank", RIGHT, (6.4, 7.0, 3.6), (12.8, HALF - 0.6, 8.4), steel)
    for x in (7.8, 11.4):
        made.across("tank_band", RIGHT, (x - 0.35, 7.0, 3.5), (x + 0.35, HALF - 0.5, 8.5), made.dark)
    made.across("locker", LEFT, (6.4, 7.0, 3.6), (12.8, HALF - 0.6, 8.6), car.material("locker", PANEL))
    made.across("locker_lid", LEFT, (6.9, 12.0, 4.2), (12.3, HALF - 0.45, 8.0), made.paint)
    made.across("locker_latch", LEFT, (9.1, 12.0, 5.6), (10.1, HALF - 0.2, 6.4), made.dark)
    for side in (RIGHT, LEFT):
        for x in AXLES[1:]:
            bend = [math.radians(25.0 + 130.0 * n / 6) for n in range(7)]
            rim = [(x + 5.4 * math.cos(a), WHEEL + 5.4 * math.sin(a)) for a in bend]
            rim += [(x + 4.9 * math.cos(a), WHEEL + 4.9 * math.sin(a)) for a in reversed(bend)]
            made.prism("mudguard", rim, sorted((side * 8.6, side * (FACE + 0.1))), dark)
        made.across("flap", side, (AXLES[2] - 5.6, 8.8, 1.2), (AXLES[2] - 5.2, FACE, 8.0), dark)


def wheels(made):
    """Steel wheels as a truck's: round holes in a dish, in front bulging out to the hub, at the rear, where two tires
    stand side by side, sunk deep."""
    tire, steel, hole = flat(car.TYRE), car.material("wheel_steel", "515258"), flat("2b2a30")
    with wide(FACE):
        for x in AXLES:
            front = x > 10.0
            dish = [(3.0, 0.02), (2.7, -0.3), (1.9, -0.2), (1.5, 0.25), (1.2, 0.45), (0.0, 0.45)]
            if not front:
                dish = [(3.0, 0.02), (2.8, -0.9), (2.0, -1.2), (1.4, -1.1), (1.1, -0.3), (0.0, -0.2)]
            for side in (RIGHT, LEFT):
                inner = -3.0 if front else -5.2
                rubber = [(0.0, inner), (WHEEL, inner), (WHEEL, -0.4), (WHEEL - 0.4, 0.0), (3.1, 0.0), (2.9, -0.9)]
                made.on_axle("wheel", x, side, rubber, tire)
                made.on_axle("hub.dish", x, side, dish, steel)
                for n in range(6):
                    turn = math.radians(90.0) + math.tau * n / 6
                    middle, deep = (2.3 * math.cos(turn), 2.3 * math.sin(turn)), -0.18 if front else -0.95
                    around = [math.tau * k / 10 for k in range(10)]
                    points = [
                        (
                            x + middle[0] + 0.42 * math.cos(a),
                            side * (FACE + deep),
                            WHEEL + middle[1] + 0.42 * math.sin(a),
                        )
                        for a in around
                    ]
                    made.solid("hub.hole", points, [tuple(range(10))], hole)
                made.on_axle("hub.cap", x, side, [(0.6, dish[-1][1] + 0.05), (0.0, dish[-1][1] + 0.1)], hole, 12)


# ----------------------------------------------------------------- the load ---


def room(made):
    """The inside of the box: a floor of boards, slatted walls with the rails the straps hook into, and the load."""
    boards, gap, slat, steel, strap = (
        daylit(*spot)
        for spot in (("boards", BOARDS), ("gap", "4b4136"), ("slat", SLATS), ("rail_in", "9a9890"), ("strap", STRAP))
    )
    made.box("floor", (REAR + 0.2, -WALL, DECK - 0.1), (BULKHEAD, WALL, DECK + 0.1), boards)
    for n in range(1, 6):
        y = -WALL + 2.0 * WALL * n / 6
        made.box("floor_gap", (REAR + 0.3, y - 0.2, DECK), (BULKHEAD, y + 0.2, DECK + 0.14), gap)
    for side in (RIGHT, LEFT):
        runs = [(REAR + 0.6, BULKHEAD)]
        if side == LEFT:
            runs = [(REAR + 0.6, SIDE_DOOR[0] - 0.5), (SIDE_DOOR[1] + 0.5, BULKHEAD)]
        for (x0, x1), z in itertools.product(runs, (13.4, 17.2, 21.0, 24.8)):
            made.across("wall_slat", side, (x0, WALL - 0.4, z), (x1, WALL + 0.1, z + 1.3), slat)
        made.across("strap_rail", side, (REAR + 0.6, WALL - 0.6, 19.4), (runs[0][1], WALL + 0.1, 20.2), steel)
        for x in (REAR + 1.4, REAR + 2.8):
            made.across("loose_strap", side, (x, WALL - 1.0, 13.0 + x / 10), (x + 0.6, WALL - 0.5, 19.8), strap)
    for load in (sofa, cartons, dresser, odds):
        load(made)


def sofa(made):
    """A sofa along the right wall, a quilted blanket over its middle and a strap round it, and a mattress behind it."""
    cloth, quilt, seam, strap = (
        daylit(*spot) for spot in (("sofa", RUG), ("quilt", QUILT), ("quilt_seam", SEAM), ("sofa_strap", STRAP))
    )
    start, end, floor = REAR + 1.8, REAR + 14.4, DECK + 0.9
    made.box("seat", (start, -11.6, floor), (end, -5.0, floor + 3.0), cloth)
    made.box("seat_back", (start, -11.9, floor), (end, -9.4, floor + 8.4), cloth)
    for x in (start, end - 2.0):
        made.box("arm", (x - 0.2, -11.9, floor - 0.2), (x + 2.2, -4.8, floor + 5.8), cloth)
        for y in (-11.0, -5.8):
            made.box("foot", (x + 0.3, y - 0.4, DECK), (x + 1.2, y + 0.4, floor), daylit("foot", WOOD))
    for x in (start + 2.4, start + 6.5):
        made.box("cushion", (x, -9.4, floor + 3.0), (x + 3.8, -4.9, floor + 4.2), cloth)
    # The blanket lies over the back and the seat and hangs down in front.
    low, far = start + 4.0, start + 9.6
    made.box("quilt", (low, -9.6, floor + 4.1), (far, -4.5, floor + 4.7), quilt)
    made.box("quilt", (low, -12.0, floor + 8.3), (far, -9.0, floor + 8.9), quilt)
    made.box("quilt", (low, -9.4, floor + 4.1), (far, -9.0, floor + 8.9), quilt)
    made.box("quilt", (low, -4.9, floor + 0.8), (far, -4.4, floor + 4.7), quilt)
    for x in (low + 1.8, low + 3.8):
        made.box("seam", (x - 0.2, -9.0, floor + 4.6), (x + 0.2, -4.3, floor + 4.85), seam)
        made.box("seam", (x - 0.2, -9.1, floor + 4.7), (x + 0.2, -8.9, floor + 9.0), seam)
    made.box("sofa_strap", (start + 2.6, -4.7, floor), (start + 3.3, -4.4, floor + 4.5), strap)
    made.box("sofa_strap", (start + 2.6, -9.5, floor + 4.1), (start + 3.3, -4.4, floor + 4.5), strap)
    made.box("mattress", (end + 1.0, -11.8, DECK + 0.2), (end + 3.4, 0.0, DECK + 14.0), daylit("linen", LINEN))
    made.box(
        "mattress_seam", (end + 0.9, -11.8, DECK + 7.0), (end + 1.1, 0.0, DECK + 7.5), daylit("linen_seam", "8f8a7c")
    )


def carton(made, low, size, code, lid=True):
    """A carton with tape along its top and down the two faces that can be seen."""
    (x, y, z), (long, across, high) = low, size
    made.box("carton", low, (x + long, y + across, z + high), daylit("carton", code))
    if lid:
        tape, middle = daylit("tape", TAPE), y + across / 2.0
        made.box(
            "tape", (x - 0.05, middle - 0.4, z + high - 1.6), (x + long + 0.05, middle + 0.4, z + high + 0.05), tape
        )


def cartons(made):
    """Cartons stacked along the left wall by the rear, the near one with the broad tan label today's drawing has."""
    floor = DECK + 0.1
    carton(made, (REAR + 1.6, 5.2, floor), (6.0, 6.6, 5.6), CARTON)
    made.box("label", (REAR + 1.5, 6.2, floor + 2.2), (REAR + 1.65, 10.8, floor + 4.6), daylit("label", TAPE))
    carton(made, (REAR + 2.4, 6.6, floor + 5.6), (5.0, 5.2, 4.4), PARCEL)
    carton(made, (REAR + 8.6, 4.8, floor), (3.4, 6.6, 7.6), PARCEL)


def dresser(made):
    """What one sees through the side door: a dresser under a blanket, with a carton on it, a step in from the door."""
    quilt, wood, floor = daylit("dresser_quilt", QUILT), daylit("wood", WOOD), DECK + 0.1
    made.box("dresser", (-1.9, 3.0, floor), (3.9, 8.6, floor + 7.2), wood)
    for z in (2.3, 4.8):
        made.box("drawer", (-1.4, 8.5, floor + z - 1.8), (3.4, 8.75, floor + z), daylit("drawer", "a3754d"))
        for x in (0.0, 2.0):
            made.box("knob", (x - 0.35, 8.7, floor + z - 1.2), (x + 0.35, 9.0, floor + z - 0.6), daylit("knob", CREAM))
    made.box("dresser_quilt", (-2.2, 2.7, floor + 5.2), (4.2, 9.0, floor + 7.6), quilt)
    for x in (0.0, 2.0):
        made.box("seam", (x - 0.2, 2.6, floor + 5.2), (x + 0.2, 9.1, floor + 7.7), daylit("dresser_seam", SEAM))
    carton(made, (-0.9, 3.4, floor + 7.6), (4.0, 4.4, 3.4), CARTON, lid=False)
    made.box("label", (-0.2, 7.7, floor + 8.6), (2.4, 7.95, floor + 10.2), daylit("label_side", TAPE))


def odds(made):
    """A floor lamp in the aisle with its shade on, and the hand truck the movers use, stood by the sill."""
    steel, shade, floor = daylit("lamp_steel", "8d877a"), daylit("lampshade", "e6d9b4"), DECK + 0.1
    x, y = REAR + 5.6, -1.9
    around = [math.tau * n / 16 for n in range(16)]
    faces = [(n, (n + 1) % 16, 16 + (n + 1) % 16, 16 + n) for n in range(16)] + [tuple(range(16)), tuple(range(16, 32))]

    def turned(name, rings, stuff):
        points = [(x + r * math.cos(a), y + r * math.sin(a), z) for r, z in rings for a in around]
        made.solid(name, points, faces, stuff)

    turned("lamp_foot", ((1.6, floor), (1.4, floor + 0.6)), steel)
    turned("lamp_pole", ((0.35, floor + 0.6), (0.35, floor + 9.4)), steel)
    turned("lampshade", ((2.4, floor + 8.6), (1.4, floor + 12.0)), shade)
    # The hand truck: its frame, its toe plate and its two wheels.
    frame, x, (y0, y1) = daylit("hand_truck", "8f949c"), REAR + 1.8, (1.2, 4.0)
    for across in (y0, y1):
        made.rod("frame", (x, across, floor + 0.8), (x + 1.2, across, floor + 10.4), 0.65, frame)
    for n, z in enumerate((2.4, 6.0, 9.9)):
        made.box("rung", (x + 0.4 * n, y0, floor + z), (x + 0.4 * n + 0.6, y1, floor + z + 0.65), frame)
    made.box("toe", (x - 1.4, y0 - 0.3, floor + 0.1), (x + 0.2, y1 + 0.3, floor + 0.6), daylit("toe", "9a9890"))
    for across in (y0 - 0.9, y1 + 0.1):
        made.box(
            "hand_wheel", (x + 0.2, across, floor), (x + 2.0, across + 0.8, floor + 1.8), daylit("rubber", "3a373d")
        )


def build():
    """Builds the van and hands back its root, which carries its heading."""
    with wide(HALF):
        made = Build()
        for part in (box, doors, ramp, cab, chassis, wheels, room):
            part(made)
    return made.root


def with_spokes():
    """Puts the crowd's cars' muted spokes in the tires, in place of the steel, each time the camera turns."""
    path = EVIDENCE / "busy-koala-wheels-with-spokes-2026-12-14" / "wheels.py"
    spokes = types.ModuleType("wheels")
    spokes.__file__, sys.modules["wheels"] = str(path), spokes
    text = path.read_text(encoding="utf-8").removesuffix("options = arguments()\nmain()\n")
    exec(compile(text, str(path), "exec"), spokes.__dict__)
    aim = car.aim

    def aimed(scene, root, view, scale):
        aim(scene, root, view, scale)
        spokes.fit(car, scene, root, spokes.DESIGNS["muted"], 0.0, scale)

    car.aim = aimed


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="moving_van.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size (16)")
    parser.add_argument("--blend", type=Path, help="also save the scene as this .blend file")
    parser.add_argument("--view", action="append", choices=list(CANVASES), help="one direction (repeatable; all)")
    parser.add_argument("--wheel", choices=("steel", "spokes"), default="steel", help="what is in the tires (steel)")
    options = parser.parse_args(given)
    if options.wheel == "spokes":
        with_spokes()
    canvases = {name: CANVASES[name] for name in options.view or CANVASES}
    van.render("moving_van", build, canvases, options)


main()
