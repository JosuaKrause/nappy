"""A house that a shell has brought down into the street: what still stands of it, its rooms open, their floors hanging, and the heap it made
from its own wall to the house across.

On a street running across it is the house above, whose front one sees: three of its columns of windows are gone from the street to the roof,
and the rest of the front stands on at both sides. On one running up it is the house on the right, seen from over its roof. The bricks, the
window heads, the sashes and the cornice are those of the fallen front (`front.py`), so the heap is made of the house.
"""

import math
import random

import beside  # noqa: F401
import front
import house
import works
from front import BRICK, BRICK_DARK, BRICK_LIGHT, MORTAR, PLASTER, RUBBLE, STONE_DARK, Fall, block, lying, sashes, stone, wall
from pieces import BOARD, BOARD_DARK, BOARD_LIGHT, C, S, beam, blend, flat
from street import ACROSS_WALL, UP_WALL

STOREY = 64.0 / C  # a floor of the game's fronts is 64 pixels high, a column of windows 64 wide
HALF, DEEP = 96.0, 76.0  # half the width of what is gone, and how far back its rooms go
PAPERS = (("8fa08f", "81927f", "e2dccb"), ("b58f7a", "a8836e", "e5dcc8"))  # the ground floor's and the upper one's: paper, its stripe, trim
SOOT = "2a2326"


class Down(Fall):
    """A fall that comes from the house above or from the one on the right, and lies wider than a front's."""

    def at(self, p, q):
        return (UP_WALL - p * 2 * UP_WALL, q) if self.up else (q, ACROSS_WALL - p * 2 * ACROSS_WALL)


def heap(scene, fall, wide):
    """The bank, highest at the house, and what lies on it."""
    chance, ups = random.Random(fall.seed), []
    grit = (RUBBLE, BRICK, BRICK_LIGHT, MORTAR, PLASTER, STONE_DARK)
    for p, along, side, high, q in ((0.08, 0.17, 84, 1.0, 0), (0.26, 0.19, 74, 0.74, -7), (0.45, 0.19, 64, 0.52, 7), (0.64, 0.17, 54, 0.40, -5), (0.82, 0.13, 45, 0.32, 4), (0.94, 0.08, 40, 0.24, 0)):
        side *= wide
        half = (fall.along(along), side) if fall.up else (side, fall.along(along))
        at = fall.at(p, q)
        ups.append((at, half, works.mound(scene, at, half, fall.high * high, blend(RUBBLE, MORTAR, 0.4), fall.seed + int(p * 100), grit, 260 if p < 0.4 else 130, (1.0, 4.2), 1.6, (1.2, 0.0))))

    def ground(x, y):
        return max(up((x - at[0]) / half[0], (y - at[1]) / half[1]) for at, half, up in ups)

    for n in range(4300):
        p = chance.random() ** 1.2
        q = chance.uniform(-1, 1) * (86 - 42 * p) * wide if n % 12 else chance.choice((-1, 1)) * chance.uniform(0.9, 1.4) * (86 - 40 * p) * wide
        x, y = fall.at(p, q)
        put = lying((x, y), chance.uniform(0, math.tau), chance.uniform(-0.7, 0.7), ground(x, y) + 0.4)
        scene.thing(1, 0.6)
        long = chance.choice((3.4, 3.4, 1.8))
        block(scene, put, (-long, -1.6, 0), (long, 1.6, 2.4), chance.choice((BRICK, BRICK, BRICK_LIGHT, BRICK_DARK, MORTAR)))
    return chance, ground


# The pieces of the front in the heap: (how far from the house, to the side, turn, lean, width, height, window).
W1, W2 = (30.0, 14.0, 24.0, 38.0), (18.0, 12.0, 24.0, 34.0)
PIECES = ((0.14, -34, 0.35, 0.5, 78, 60, W1), (0.23, 40, -0.4, 0.42, 66, 56, W2), (0.42, -12, -0.22, 0.36, 72, 54, W2), (0.55, 34, 0.5, 0.3, 48, 34, None),
          (0.66, -16, 0.25, 0.3, 60, 50, W2), (0.85, 8, -0.3, 0.24, 46, 30, None))  # fmt: skip
STONES = ((0.10, 66, 36, 8, 6), (0.33, -58, 44, 8, 7), (0.36, 8, 30, 8, 6), (0.52, -44, 34, 8, 6), (0.72, 26, 38, 8, 7), (0.80, -28, 26, 8, 6), (0.93, -10, 24, 8, 5))
BEAMS = ((0.05, -14, 0.25, 8, 34.0), (0.12, 20, 0.32, 4, 20.0), (0.30, 24, 0.46, 12, 16.0), (0.48, -38, 0.63, -26, 12.0), (0.60, 14, 0.77, 30, 9.0), (0.16, -66, 0.30, -52, 12.0))
FRAMES = ((0.31, 60, 0.7, 0.35), (0.74, -2, -0.9, 0.25))


def strewn(scene, fall, chance, ground):
    for p, q, turn, lean, wide, high, window in PIECES:
        at = fall.at(p, q)
        put = lying(at, turn + (0 if fall.up else 0.0), lean, ground(*at) + 2.0)
        wall(scene, chance, lambda u, v, w, put=put, wide=wide, high=high: put(u - wide / 2, v - high / 2, w), wide, high, window)
    for p, q, *size in STONES:
        at = fall.at(p, q)
        stone(scene, chance, at, size, ground(*at) + 0.5)
    for p0, q0, p1, q1, z in BEAMS:
        a, b = fall.at(p0, q0), fall.at(p1, q1)
        scene.thing(3.5, 1.5)
        beam(scene, (*a, ground(*a) + z), (*b, ground(*b) + 2.0), 6.0, 6.5, chance.choice((BOARD, BOARD_LIGHT, BOARD_DARK)))
    for p, q, turn, lean in FRAMES:
        at = fall.at(p, q)
        put = lying(at, turn, lean, ground(*at) + 5.0)
        sashes(scene, chance, lambda u, v, w, put=put: put(u - 12, v - 18, w), 0, 0, 24, 36)


# ---------------------------------------------------------------------------- a street running across ---


def edges(chance, top):
    """Where the front breaks off on the left and on the right at each course: steps, wider open above than at the street."""
    rows = int(top / 3.4) + 1
    made = {}
    for side in (-1, 1):
        u, line = HALF - 26.0, []
        for j in range(rows):
            u += chance.choice((0, 0, 3.5, 3.5, 7.0, -3.5)) * (0.55 if j > 6 else 0.2)
            line.append(max(min(u, HALF - 3.0), HALF - 34.0))
        made[side] = line
    return made


def front_left(scene, chance, broken, top):
    """The front where it still stands: not in the picture, and beside the gap a rim of its own bricks with the thickness of the wall."""
    y = ACROSS_WALL
    for side, line in broken.items():
        low, high = sorted((side * HALF, side * 400.0))
        scene.thing(0, 9)
        scene.box((low, y, 0.0), (high, y + 10.0, top), "8a5b49", kind="ground")
        scene.thing(3.0, 1.0)
        for j, u in enumerate(line):
            z0, z1 = j * 3.4, min((j + 1) * 3.4, top)
            if z1 <= z0:
                continue
            at = u + (3.5 if j % 2 else 0.0) * 0.5
            while at < HALF:
                a, b = sorted((side * at, side * min(at + 6.7, HALF)))
                scene.box((a, y, z0), (b, y + 10.0, z1 - 0.3), chance.choice((BRICK, BRICK, BRICK_LIGHT, BRICK_DARK)))
                at += 7.0
            a, b = sorted((side * (u - 0.4), side * HALF))
            scene.box((a, y + 0.7, z0), (b, y + 9.6, z1), MORTAR)


def papered(scene, chance, floor, low, high):
    """The far wall of a floor's rooms, papered, with a baseboard, a door and what hung there; torn where the shell went through."""
    paper, stripe, trim = PAPERS[floor % 2]
    y, u, n = ACROSS_WALL + DEEP, -HALF - 40, 0
    while u < HALF + 40:
        scene.thing(0, 0)
        scene.box((u, y, low), (u + 6, y + 4, high), paper if n % 2 else stripe)
        u, n = u + 6, n + 1
    scene.thing(1.2, 0.8)
    scene.box((-HALF - 40, y - 0.8, low), (HALF + 40, y, low + 5), trim)
    scene.box((-HALF - 40, y - 1.0, high - 6), (HALF + 40, y, high - 3), trim)
    x = -30.0 if floor else 34.0
    scene.thing(2.0, 1.0)  # a door to the stairs
    scene.box((x - 15, y - 1.4, low), (x + 15, y, low + 58), trim)
    scene.box((x - 12, y - 1.8, low), (x + 12, y - 1.2, low + 55), blend(BOARD_DARK, "5a3a2a", 0.5))
    for z0, z1 in ((low + 6, low + 24), (low + 30, low + 50)):
        scene.thing(0.8, 0.5)
        scene.box((x - 8.5, y - 2.1, z0), (x + 8.5, y - 1.7, z1), blend(BOARD_DARK, "4a2f24", 0.6))
    for px, wide, tall, tone in ((x + 34, 16, 12, "7c93a0"), (x - 36, 11, 15, "b59a62")):
        scene.thing(1.6, 0.8)
        scene.box((px - wide / 2, y - 1.6, low + 40), (px + wide / 2, y, low + 40 + tall), BOARD_DARK)
        scene.box((px - wide / 2 + 1.6, y - 2.0, low + 41.6), (px + wide / 2 - 1.6, y - 1.4, low + 38.4 + tall), tone)
    for _ in range(10):  # where the plaster has come off down to the laths
        a, z, r = chance.uniform(-HALF, HALF), chance.uniform(low + 14, high - 8), chance.uniform(4, 10)
        ring = [(a + r * chance.uniform(0.7, 1.2) * math.cos(math.tau * k / 8), y - 0.3, z + r * 0.8 * chance.uniform(0.7, 1.2) * math.sin(math.tau * k / 8)) for k in range(8)]
        scene.thing(0.8, 0.5)
        scene.add(ring, [tuple(range(8))], chance.choice((PLASTER, "c4b69f", "9c7f5d")))


def hanging_floor(scene, chance, level, reach, sag, tone):
    """A floor that has lost the wall that held it: whole along the far wall, broken off toward the street, its boards bent down over the heap.
    `reach(x)` is how far from the far wall it still goes, `sag(x)` how far its end hangs down."""
    y1 = ACROSS_WALL + DEEP
    x = -HALF - 30
    while x < HALF + 30:
        out, drop = reach(x) + chance.uniform(-5, 5), sag(x)
        if out > 4:
            for n in range(3):  # a board in three lengths, so that it bends
                a, b = n / 3, (n + 1) / 3
                scene.thing(1.2 if n == 2 else 0.6, 0.8 if n == 2 else 0.4)
                beam(scene, (x, y1 - out * a, level - drop * a * a), (x + chance.uniform(-0.6, 0.6), y1 - out * b, level - drop * b * b), 5.6, 1.8,
                     chance.choice((tone, blend(tone, BOARD, 0.35), blend(tone, BOARD_DARK, 0.4))))  # fmt: skip
        x += 6.0
    x = -HALF - 20
    while x < HALF + 20:  # the joists under it, broken at other lengths, and strips of the ceiling below
        out, drop = reach(x) * chance.uniform(0.8, 1.15), sag(x)
        if out > 6:
            scene.thing(2.2, 1.0)
            beam(scene, (x, y1, level - 5.5), (x, y1 - out, level - 5.5 - drop * chance.uniform(0.75, 1.0)), 4.2, 8.0, BOARD_DARK)
            if chance.random() < 0.6:
                scene.thing(1.2, 0.8)
                a, z, long = y1 - out * 0.9, level - 10 - drop * 0.8, chance.uniform(6, 18)
                scene.add([(x - 7, a, z), (x + 6, a + 1, z), (x + 3, a - 2, z - long * 0.7), (x - 4, a - 1, z - long)], [(0, 1, 2, 3)], PLASTER)
        x += 19.0


def roof_edge(scene, chance, top):
    """The roof where it is still there, which is not in the picture, and round the hole in it its boards, joists and torn covering."""
    y, ring = ACROSS_WALL, []
    count = 22
    for k in range(count + 1):
        t = k / count
        u = -HALF + 2 * HALF * t
        back = 66.0 * (math.sin(math.pi * t) ** 0.42) * chance.uniform(0.82, 1.04) if 0 < k < count else 0.0
        ring.append((u, y + back))
    scene.thing(4.5, 4.5)
    outer = [(400.0, y), (400.0, y + 400), (-400.0, y + 400), (-400.0, y)]
    points = [*ring, *outer]
    n = len(points)
    scene.add([(a, b, z) for z in (top - 1.6, top) for a, b in points], [tuple(range(n))[::-1], tuple(range(n, 2 * n)), *((k, (k + 1) % n, n + (k + 1) % n, n + k) for k in range(n))], "a39788", kind="ground")
    for (a0, b0), (a1, b1) in zip(ring, ring[1:], strict=False):
        for m in range(2):
            t = (m + chance.random()) / 2
            a, b = a0 + (a1 - a0) * t, b0 + (b1 - b0) * t
            long = chance.uniform(4, 15)
            scene.thing(1.6, 0.9)
            beam(scene, (a, b + 3, top - 2.8), (a + chance.uniform(-2, 2), max(b - long, y + 1), top - 3.4 - chance.uniform(0, 4)), 6.4, 1.8, chance.choice((BOARD, BOARD_LIGHT, BOARD_DARK)))
        scene.thing(1.4, 0.8)
        hang = chance.uniform(2, 6)
        scene.add([(a0, b0, top + 0.2), (a1, b1, top + 0.2), (a1, b1 - hang, top - hang * 0.5), (a0, b0 - hang * 0.8, top - hang * 0.4)], [(0, 1, 2, 3)], chance.choice(("5b5250", "7a706a")))
    for x in (-70, -46, -8, 22, 58, 80):  # the joists that held it
        back = min((abs(x - a), b) for a, b in ring)[1]
        long = chance.uniform(10, 34)
        scene.thing(2.4, 1.0)
        beam(scene, (x, back + 4, top - 7.5), (x + chance.uniform(-3, 3), max(back - long, y + 1), top - 8 - chance.uniform(0, 14)), 5.0, 7.5, BOARD_DARK)


def furnish(scene, level):
    """What is left in the rooms above: a bed over the edge, a cupboard, a lamp on its cord."""
    y = ACROSS_WALL + DEEP
    house.bed(_Up(scene, level + 1.5), -66, y - 24)
    up = _Up(scene, level + 1.5)
    up.thing(2.6, 1.2)
    up.box((58, y - 17, 0), (84, y - 2, 44), "7a4f35")
    for a in (59.6, 71.6):
        up.box((a, y - 18, 3), (a + 11, y - 17, 41), "95664a")
    scene.thing(0.8, 0.4)
    scene.tube([(6, y - 26, level + 80), (7, y - 27, level + 62)], 0.6, SOOT, 6)
    scene.thing(1.6, 0.8)
    scene.turned((7, y - 27, level + 54), [(6.0, 0.0), (2.0, 7.0), (0.8, 8.0)], "d9c79a", 18)


class _Up:
    """A scene lifted to a floor."""

    def __init__(self, scene, by):
        self.scene, self.by, self.thing = scene, by, scene.thing

    def box(self, low, high, *how):
        self.scene.box((low[0], low[1], low[2] + self.by), (high[0], high[1], high[2] + self.by), *how)


def down_across(scene, floors=2):
    top, chance = floors * STOREY, random.Random(90)
    fall = Down(False, 77, 64.0)
    flat(scene, hole=None, far=460.0)
    _chance, ground = heap(scene, fall, 1.0)
    strewn(scene, fall, _chance, ground)
    front.held(scene, fall)
    scene.thing()
    scene.indoors = len(scene.lines) - 1
    # What came down inside, up against the far wall.
    works.mound(scene, (0.0, ACROSS_WALL + 26), (HALF + 8, 66.0), 58.0, blend(RUBBLE, MORTAR, 0.4), 5, (RUBBLE, BRICK, BRICK_LIGHT, MORTAR, PLASTER), 460, (1.2, 5.0), 1.8, (1.2, 0.0))
    for _ in range(620):
        a, b = chance.gauss(0, 42), chance.uniform(-4, 48)
        z = 58.0 * max(1 - (abs(a) / 104) ** 2.2 - (abs(b - 26) / 70) ** 2.4, 0.0) ** 0.75
        put = lying((max(min(a, HALF - 8), 8 - HALF), ACROSS_WALL + b), chance.uniform(0, math.tau), chance.uniform(-0.7, 0.7), z + 1.0)
        scene.thing(1, 0.6)
        block(scene, put, (-3.4, -1.6, 0), (3.4, 1.6, 2.4), chance.choice((BRICK, BRICK, BRICK_LIGHT, BRICK_DARK, MORTAR, PLASTER)))
    front_left(scene, chance, edges(chance, top), top)
    for floor in range(floors):
        papered(scene, chance, floor, floor * STOREY, (floor + 1) * STOREY)
        if floor:
            hanging_floor(scene, chance, floor * STOREY, lambda x: DEEP * (0.62 + 0.30 * abs(x) / HALF - 0.42 * math.exp(-(((x - 18) / 24.0) ** 2))), lambda x: 44.0 * math.exp(-(((x - 6) / 46.0) ** 2)) + 4.0, "a07d56")
            furnish(scene, floor * STOREY)
    # The wall between two of its rooms, broken off toward the street in steps.
    level = STOREY * (floors - 1)
    for k in range(6):
        a = ACROSS_WALL + DEEP - 8.0 * (k + 1)
        scene.thing(1.6, 0.8)
        scene.box((-29.0, a, level), (-23.0, a + 8.0, level + max(76.0 - k * k * 2.6 - chance.uniform(0, 5), 5.0)), "9c8a76" if k % 2 else "a5937e")
    roof_edge(scene, chance, top)


# -------------------------------------------------------------------------------- a street running up ---


BITE = house.Bite(True, 19, 92.0, 104.0)


def down_up(scene):
    fall = Down(True, 78, 60.0)
    flat(scene, far=460.0)
    chance, ground = heap(scene, fall, 1.0)
    strewn(scene, fall, chance, ground)
    front.held(scene, fall)


THINGS = {"collapsed_across": down_across, "collapsed_up": down_up}
# On a street running across the picture covers this much of the front, to either side of its middle, from the street's wall up.
GONE = {"collapsed_across": HALF}
BITES = {"collapsed_up": BITE}
