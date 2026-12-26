"""The roof itself: its surface, what runs along its edges, its corners, and the burnt one.

A roof is laid from tiles of 32 by 32 pixels, as the game lays it: the surface on every tile, and over it the pieces of
the edges the tile has. A piece is mostly clear, so the surface in the house's color shows through it. The line where
the front wall ends is y = 0, z = 0; the ledge over the wall and the caps of all four edges are level, `CAP` over it.
"""

import math
import random

from bench import MEMBRANE, S, row
from drawing import Scene, blend, up
from fronts import STONE

TILE = 32
CELL = TILE / S  # a tile's depth, in units
CAP = up(-2) + 11.8  # the height of the ledge's top
DECK = CAP - 8.0  # the roof lies 32 cm under its edge
SIDE = 5.0  # the width of the edge to the west and the east
BACK = 7.0  # the depth of the cap at the far edge
NORTH = (TILE - row(0.0, CAP)) / S  # where the far edge ends on a tile it is the far edge of
FRONT = 4.0  # how far the ledge's stone reaches back over the wall
DARK = "332e33"  # the house's own edge, the line of the fronts' walls
CHAR = "2b2627"


def stones(scene, build, low, high, long, shades=(STONE, "bdb19b", STONE, "b3a68f")):
    """A cap in stones with a joint between them: `build(a, b, color)` lays one from `a` to `b`."""
    for n in range(math.floor(low / long), math.ceil(high / long)):
        scene.thing(0, 1.5)
        build(n * long + 0.18, (n + 1) * long - 0.18, shades[n % len(shades)])


def membrane(scene, low, high, kind="wall"):
    scene.box(low, high, MEMBRANE, kind=kind)


def deck(scene, x0=-64.0, x1=96.0, y0=-2.0, y1=90.0):
    scene.thing(0, 0)
    membrane(scene, (x0, y0, DECK - 2.0), (x1, y1, DECK), "ground")


def burnt(scene, color, n):
    return blend(color, CHAR, (0.78, 0.7, 0.84, 0.74, 0.8)[n % 5])


def north(scene, ruined=False):
    """The far edge: the roof's own covering turned up at a low wall, a strip of metal that holds it, and the cap."""
    deck(scene, y1=NORTH - 2.0)
    x0, x1 = -64.0, 96.0
    scene.thing(0, 2)
    face = NORTH - BACK + 1.0
    membrane(scene, (x0, face, DECK - 1.0), (x1, NORTH, CAP - 1.6))
    scene.thing(0, 1)  # where it turns up it lies over a wedge
    slope = [(face - 2.2, DECK), (face + 0.1, DECK + 2.2), (face + 0.1, DECK)]
    scene.molding(x0, x1, slope, MEMBRANE)
    recast(scene)
    scene.thing(0, 1)
    scene.box((x0, face - 0.5, CAP - 3.3), (x1, face + 0.2, CAP - 2.4), "8d9090" if not ruined else "3a3536")

    def stone(a, b, color):
        shape = [(NORTH - BACK, CAP - 1.8), (NORTH - BACK, CAP - 0.2), (NORTH - BACK + 0.4, CAP), (NORTH, CAP)]
        shade = burnt(scene, color, round(a / 16)) if ruined else color
        scene.molding(a, b, [*shape, (NORTH, CAP - 1.8)], shade)

    stones(scene, stone, x0, x1, 16.0)
    scene.thing(0, 0)
    scene.box((x0, NORTH - 1.0 / S, CAP - 1.0), (x1, NORTH, CAP + 0.04), DARK)


def recast(scene):
    """The covering on a wedge and a wall is drawn as a wall is: what it shows of the roof's color is its shade."""
    for key in [k for k in scene.parts if k[1] == MEMBRANE and k[3] == "solid"]:
        points, faces = scene.parts.pop(key)
        into, sides = scene.parts.setdefault((key[0], key[1], key[2], "wall"), ([], []))
        first = len(into)
        into.extend(points)
        sides.extend(tuple(first + i for i in face) for face in faces)


def side(scene, west, ruined=False):
    """The edge toward the next house or an alley: a wall whose cap alone is seen from here."""
    deck(scene)
    out, into = (0.0, SIDE) if west else (TILE - SIDE, TILE)
    scene.thing(0, 2)
    membrane(scene, (out, -90.0, DECK - 1.0), (into, 150.0, CAP - 1.6))
    rim = (SIDE, SIDE + 2.0) if west else (TILE - SIDE - 2.0, TILE - SIDE)
    scene.thing(0, 1)
    wedge = [(rim[0], DECK), (rim[1], DECK), (rim[0] if west else rim[1], DECK + 2.2)]
    points = [(x, y, z) for y in (-90.0, 150.0) for x, z in wedge]
    scene.add(points, [(0, 1, 2), (5, 4, 3), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)], MEMBRANE, kind="wall")

    def stone(a, b, color):
        shade = burnt(scene, color, round(a / 16)) if ruined else color
        scene.box((out, a, CAP - 1.8), (into, b, CAP), shade, 0.2)

    stones(scene, stone, -CELL, 3 * CELL, CELL / 2)
    scene.thing(0, 0)
    edge = (0.0, 1.0) if west else (TILE - 1.0, TILE)
    scene.box((edge[0], -90.0, CAP - 1.0), (edge[1], 150.0, CAP + 0.04), DARK)


def south(scene, ruined=False):
    """The near edge, behind the ledge of the front: the rest of the ledge's stone and the covering's end under it."""
    deck(scene)
    scene.thing(0, 2)
    membrane(scene, (-64.0, 0.0, DECK - 1.0), (96.0, FRONT - 0.6, CAP - 1.0))

    def stone(a, b, color):
        shade = burnt(scene, color, round(a / 16)) if ruined else color
        scene.box((a, -7.2, CAP - 2.0), (b, FRONT, CAP), shade)

    stones(scene, stone, -64.0, 96.0, 16.0)


def inner(scene, west, north_side):
    """Where the edges of two roofs meet round a court: the cap turns the corner on this tile, at its east or west end
    and at its far or near end."""
    deck(scene)
    x0, x1 = (0.0, SIDE) if west else (TILE - SIDE, TILE)
    y0, y1 = (NORTH - BACK, NORTH) if north_side else (-7.2, FRONT)
    scene.thing(0, 2)
    membrane(scene, (x0, y0 + 0.4, DECK - 1.0), (x1, y1 - 0.4, CAP - 1.6))
    scene.thing(0, 2)
    scene.box((x0, y0, CAP - 1.8), (x1, y1, CAP), STONE, 0.2)


# ---------------------------------------------------------------------------------- the surface ---

# The surface repeats every sixteen tiles across and every eight from north to south, more than the roof of a house on one
# block is wide and deep. A roll of the covering is a tile wide.
ROLLS, LENGTH = 16, 8


def covering(ruined=False, seed=7):
    """The surface in near white: felt in rolls, each lapped over the next and sealed with tar, some of it mended."""
    scene, chance = Scene(), random.Random(seed)
    wide, deep = ROLLS * TILE, LENGTH * CELL
    scene.box((-200, -200, -4), (wide + 200, deep + 200, -1), "d0d0d0")
    tones = ("f4f4f4", "efefef", "f7f7f7", "f1f1f1", "f5f5f5", "ededed", "f6f6f6", "f2f2f2")
    if ruined:
        tones = ("dcdcdc", "cccccc", "e2e2e2", "d4d4d4", "dadada", "c8c8c8", "e0e0e0", "d0d0d0")
    ends = [chance.uniform(0.1, 0.9) * deep for _ in range(ROLLS)]
    seals = [[chance.uniform(0.5, 1.5) for _ in range(60)] for _ in range(ROLLS)]
    for n in range(-2, ROLLS + 2):
        k = n % ROLLS
        x = n * TILE + 11.0
        for m in (-1, 0, 1):
            y = ends[k] + m * deep
            scene.thing(0, 0)
            tilt = [(x, y, 0.0), (x + TILE + 1.6, y, 0.9), (x + TILE + 1.6, y + deep + 1.0, 0.9), (x, y + deep + 1.0, 0.0)]
            lower = [(p, q, z - 0.8) for p, q, z in tilt]
            scene.add(lower + tilt, [(4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5)], tones[k % 8])
            # the tar pressed out of the lap, wider here and narrower there
            steps = len(seals[k])
            for j in range(steps):
                a, b = y + deep * j / steps, y + deep * (j + 1) / steps
                w0, w1 = seals[k][j], seals[k][(j + 1) % steps]
                at = x + TILE + 1.5
                tar = [(at, a, 0.96), (at + w0, a, 0.5), (at + w1, b, 0.5), (at, b, 0.96)]
                scene.add(tar, [(0, 1, 2, 3)], "c9c9c9" if not ruined else "8a8a8a")
            scene.add(
                [(x + 1, y - 0.9, 0.8), (x + TILE, y - 0.7, 1.0), (x + TILE, y + 0.3, 1.0), (x + 1, y + 0.3, 1.0)],
                [(0, 1, 2, 3)],
                "cdcdcd" if not ruined else "8a8a8a",
            )

    def everywhere(build, x, y):
        for i in (-1, 0, 1):
            for j in (-1, 0, 1):
                build(x + i * wide, y + j * deep)

    def blot(x, y, r, color, squash=0.8, z=1.05):
        sides, lobes = 22, [chance.uniform(0.72, 1.15) for _ in range(22)]
        ring = [(r * lobes[i] * math.cos(math.tau * i / sides), r * squash * lobes[i] * math.sin(math.tau * i / sides) / S)
                for i in range(sides)]  # fmt: skip
        everywhere(lambda p, q: scene.add([(p + a, q + b, z) for a, b in ring], [tuple(range(sides))], color), x, y)

    stains = ("eaeaea", "fafafa", "e9e9e9", "fbfbfb") if not ruined else ("9c9c9c", "b4b4b4", "f6f6f6", "8c8c8c")
    for n in range(30 if not ruined else 60):  # where water stood, and where it faded
        blot(chance.uniform(0, wide), chance.uniform(0, deep), chance.uniform(5, 13), stains[n % 4], z=1.02 + n * 0.001)
    for n in range(11 if not ruined else 6):  # a piece of new felt over a leak, tar round it
        w, d = chance.uniform(6, 13), chance.uniform(6, 11) / S
        x, y = chance.uniform(0, wide), chance.uniform(0, deep)
        patch = "fbfbfb" if n % 2 else "e2e2e2"

        def mend(p, q, w=w, d=d, patch=patch):
            scene.box((p - w - 1.0, q - d - 1.4, 1.0), (p + w + 1.0, q + d + 1.4, 1.2), "cbcbcb")
            scene.box((p - w, q - d, 1.0), (p + w, q + d, 1.6), patch, 0.1)

        everywhere(mend, x, y)
    for _ in range(300 if not ruined else 520):  # grit
        x, y, r = chance.uniform(0, wide), chance.uniform(0, deep), chance.uniform(0.35, 0.7)
        tone = chance.choice(("d4d4d4", "dddddd", "c8c8c8") if not ruined else ("707070", "ffffff", "8a8a8a"))
        everywhere(lambda p, q, r=r, t=tone: scene.box((p - r, q - r * 1.4, 1.0), (p + r, q + r * 1.4, 1.3), t), x, y)
    return scene


def burnt_hole(scene):
    """Where the fire came through the roof: its edge of charred boards and curled felt, joists with pieces gone, and
    under them the room, black, with what fell into it."""
    chance = random.Random(12)
    sides = 30
    ring = []
    for i in range(sides):
        a = math.tau * i / sides
        k = chance.uniform(0.82, 1.1)
        ring.append((37.0 * k * math.cos(a), 27.0 * k * math.sin(a)))
    scene.thing(0, 0)  # the roof round it
    outer = [(p * 9.0, q * 9.0) for p, q in ring]
    points = [(*p, 0.0) for p in ring] + [(*p, 0.0) for p in outer]
    quads = [(i, (i + 1) % sides, sides + (i + 1) % sides, sides + i) for i in range(sides)]
    scene.add(points, quads, MEMBRANE, kind="ground")
    scene.thing(3, 2)  # its thickness: felt, then boards
    for top, low, color in ((0.0, -1.6, "4a4343"), (-1.6, -4.4, "2f2829")):
        points = [(*p, top) for p in ring] + [(*p, low) for p in ring]
        scene.add(points, quads, color)
    scene.thing(2, 1)  # the felt burnt back from the edge
    for i in range(sides):
        (a, b), (c, d) = ring[i], ring[(i + 1) % sides]
        out = chance.uniform(1.05, 1.22)
        lift = chance.uniform(0.2, 1.8)
        scene.add([(a, b, lift), (c, d, 0.6), (c * out, d * out, 0.1), (a * out, b * out, 0.1)], [(0, 1, 2, 3)],
                  ("3d3738", "494243", "332d2e")[i % 3])  # fmt: skip
    scene.thing(3, 2)  # the joists
    for n, x in enumerate((-26.0, -13.0, 0.5, 13.5, 26.0)):
        gone = {1: (-3.0, 30.0), 2: (-30.0, 6.0)}.get(n)
        for a, b in ([(-30.0, 30.0)] if not gone else [(-30.0, gone[0]), (gone[1], 30.0)]):
            if b - a > 2:
                scene.box((x - 1.5, a, -11.0), (x + 1.5, b, -4.4), ("3a3030", "443835", "352c2c")[n % 3], 0.3)
    scene.thing(3, 2)  # what fell, on the floor of the room
    scene.box((-60, -40, -42.0), (60, 60, -40.0), "241f20")
    scene.box((-60, 34, -42.0), (60, 36, -4.4), "2b2526")
    for a, b, tone in (((-24, 4, -38), (10, 26, -20), "4d3d35"), ((-4, 8, -39), (26, 24, -24), "42342f"),
                       ((-30, 20, -39), (-6, 12, -34), "564238")):  # fmt: skip
        scene.thing(3, 2)
        scene.tube([a, b], 1.7, tone, 6)
