"""The barricade of the last days: what the people of the street had, stacked from house wall to house wall. A car pushed over onto its side
shuts the road, and what stood in the apartments shuts the sidewalks: wardrobes, a sofa on its end, a refrigerator, mattresses, doors.

It is laid out along `u`, across the street from wall to wall, with `v` the way along the street, toward whoever comes from below (or from the
left) where it is negative. The army's and the police's roadblocks are bags of sand, concrete and plastic barriers; none of that is here.
"""

import math
import random

import beside  # noqa: F401
from crash import LINES, car_parts
from pieces import BOARD, BOARD_DARK, BOARD_LIGHT, blend
from street import ACROSS_WALL, UP_WALL

WOOD, WOOD_DARK, WOOD_LIGHT = "7a4f35", "5d3a28", "95664a"
PINE, PINE_DARK, WHITE, WHITE_DARK = "b98d5a", "94703f", "ddd8cb", "b4aea0"
STEEL, STEEL_DARK, BRASS, RUBBER, RIM = "9ba3a4", "6f7678", "c9a24b", "2c282b", "8d9293"
GREEN, GREEN_DARK, GREEN_LIGHT = "4f6b55", "3b5141", "66846c"
TICK, TICK_LINE, TICK_EDGE = "d9d0bc", "8c9fb0", "bcb19a"
REAL = 1.9
SIDES = [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]


def times(a, b):
    return [[sum(a[i][k] * b[k][j] for k in range(3)) for j in range(3)] for i in range(3)]


def turn(axis, a):
    """A turn by `a` degrees about one axis: 0 along u, 1 along v, 2 the upright."""
    c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
    p, q = [(1, 2), (2, 0), (0, 1)][axis]
    m = [[float(i == j) for j in range(3)] for i in range(3)]
    m[p][p], m[p][q], m[q][p], m[q][q] = c, -s, s, c
    return m


class Piece:
    """A piece of furniture in its own measures, u its width, v its depth and w its height, put down leaning as it fell: its lowest point is at
    `foot`."""

    def __init__(self, row, at, lean=(), foot=0.0):
        self.row, self.spot, self.foot = row, at, foot
        m = turn(2, 0.0)
        for axis, a in lean:
            m = times(turn(axis, a), m)
        self.m, self.made = m, []

    def thing(self, line=3.0, seam=1.2):
        self.made.append((line, seam))

    def raw(self, points, faces, color, smooth=False):
        self.made.append(([tuple(sum(self.m[i][k] * p[k] for k in range(3)) for i in range(3)) for p in points], faces, color, smooth))

    def box(self, low, high, color):
        (a, b, c), (d, e, f) = low, high
        self.raw([(u, v, w) for w in (c, f) for u, v in ((a, b), (d, b), (d, e), (a, e))], SIDES, color)

    def soft(self, low, high, color, cut=2.0):
        """A box with its edges rounded off, a cushion or a mattress."""
        (a, b, c), (d, e, f) = low, high
        rings = []
        for w, back in ((c, cut), (c + cut * 0.4, cut * 0.35), (c + cut, 0.0), (f - cut, 0.0), (f - cut * 0.4, cut * 0.35), (f, cut)):
            i, j, k, m = a + back, b + back, d - back, e - back
            t = cut
            rings.append([(i + t, j, w), (k - t, j, w), (k, j + t, w), (k, m - t, w), (k - t, m, w), (i + t, m, w), (i, m - t, w), (i, j + t, w)])
        points = [p for ring in rings for p in ring]
        faces = [(r * 8 + i, r * 8 + (i + 1) % 8, r * 8 + 8 + (i + 1) % 8, r * 8 + 8 + i) for r in range(5) for i in range(8)]
        self.raw(points, [*faces, tuple(range(8))[::-1], tuple(range(40, 48))], color, True)

    def wheel(self, middle, axis, r, thick, color, sides=22):
        """A disc or a ring standing across `axis`."""
        p, q = [(1, 2), (0, 2), (0, 1)][axis]
        points = []
        for off in (-thick / 2, thick / 2):
            for n in range(sides):
                a, spot = math.tau * n / sides, list(middle)
                spot[axis] += off
                spot[p] += r * math.cos(a)
                spot[q] += r * math.sin(a)
                points.append(tuple(spot))
        self.raw(points, [tuple(range(sides))[::-1], tuple(range(sides, 2 * sides)), *((n, (n + 1) % sides, sides + (n + 1) % sides, sides + n) for n in range(sides))], color)

    def down(self):
        """Puts it on the street."""
        low = min(p[2] for part in self.made if len(part) == 4 for p in part[0])
        for part in self.made:
            if len(part) == 2:
                self.row.scene.thing(*part)
                continue
            points, faces, color, smooth = part
            put = [self.row.at(self.spot[0] + u, self.spot[1] + v, w - low + self.foot) for u, v, w in points]
            self.row.scene.add(put, faces, color, smooth)


class Row:
    """The street from wall to wall. Nothing goes through a wall."""

    def __init__(self, scene, up):
        self.scene, self.up = scene, up
        self.wall = UP_WALL if up else ACROSS_WALL
        self.curb = 64.0 if up else 75.0

    def at(self, u, v, z):
        u = max(min(u, self.wall - 0.6), 0.6 - self.wall)
        return (u, v, max(z, 0.0)) if self.up else (v, -u, max(z, 0.0))


def wardrobe(p, wide=44.0, deep=20.0, high=72.0, color=WOOD, dark=WOOD_DARK, light=WOOD_LIGHT, doors=2, ajar=None):
    p.thing(3.5, 1.4)
    a, b = -wide / 2, -deep / 2
    p.box((a, b, 0), (-a, -b, high), color)
    p.thing(2.5, 1.0)
    p.box((a - 1.5, b - 1.5, high), (-a + 1.5, -b + 1.0, high + 3.5), light)
    p.box((a - 1, b - 1, 0), (-a + 1, -b + 0.5, 5), dark)
    each = (wide - 3) / doors
    for n in range(doors):
        x = a + 1.5 + n * each
        p.thing(1.8, 0.8)
        p.box((x + 0.6, b - 1.2, 7), (x + each - 0.6, b, high - 2), color)
        for low, top in ((11, high * 0.45), (high * 0.5, high - 6)):
            p.box((x + 3.6, b - 1.5, low), (x + each - 3.6, b - 1.1, top), dark)
            p.box((x + 5.0, b - 1.9, low + 1.6), (x + each - 5.0, b - 1.4, top - 1.6), light)
        p.thing(1.2, 0.5)
        p.box((x + (each - 3 if n % 2 == 0 else 1.6), b - 2.6, high * 0.46), (x + (each - 1.6 if n % 2 == 0 else 3), b - 1.2, high * 0.52), BRASS)


def dresser(p, wide=38.0, deep=18.0, high=34.0, rows=3, out=1, color=PINE, dark=PINE_DARK):
    p.thing(3.2, 1.3)
    a, b = -wide / 2, -deep / 2
    p.box((a, b, 2), (-a, -b, high), color)
    p.box((a - 1, b - 1, high), (-a + 1, -b, high + 2), blend(color, WHITE, 0.2))
    tall = (high - 5) / rows
    for n in range(rows):
        pulled = 7.0 if n == out else 0.0
        z = 3.5 + n * tall
        p.thing(1.8, 0.8)
        p.box((a + 2, b - 1.2 - pulled, z), (-a - 2, b + 1, z + tall - 1.4), blend(color, WHITE, 0.12))
        if pulled:
            p.box((a + 3, b - pulled, z + tall - 1.4), (-a - 3, b, z + tall - 1.0), dark)
        for u in (a * 0.5, -a * 0.5):
            p.box((u - 2, b - 2.2 - pulled, z + tall * 0.4), (u + 2, b - 1.2 - pulled, z + tall * 0.4 + 1.2), BRASS)


def sofa(p, wide=70.0):
    a = wide / 2
    p.thing(3.4, 1.4)
    p.soft((-a, -15, 3), (a, 15, 14), GREEN, 2)
    p.soft((-a, 7, 12), (a, 16, 33), GREEN_DARK, 3)
    for s in (-1, 1):
        p.thing(3.0, 1.2)
        p.soft((min(s * a, s * (a - 9)), -16, 3), (max(s * a, s * (a - 9)), 15, 24), GREEN, 3)
    for n in range(3):
        x, each = -a + 9.5, (wide - 19) / 3
        p.thing(2.4, 1.0)
        p.soft((x + n * each + 0.4, -15.5, 13), (x + (n + 1) * each - 0.4, 7, 19.5), GREEN_LIGHT, 2)
        p.thing(2.4, 1.0)
        p.soft((x + n * each + 0.4, 3.5, 18), (x + (n + 1) * each - 0.4, 9.5, 32), GREEN_LIGHT, 2.4)
    for u in (-a + 4, a - 4):
        for v in (-12, 12):
            p.thing(1.5, 0.8)
            p.box((u - 1.5, v - 1.5, 0), (u + 1.5, v + 1.5, 3.4), WOOD_DARK)


def fridge(p):
    p.thing(3.4, 1.4)
    p.soft((-17, -16, 1), (17, 16, 68), WHITE, 1.6)
    for low, high in ((2.5, 45), (46.5, 67)):
        p.thing(2.0, 1.0)
        p.soft((-16.6, -19, low), (16.6, -15.6, high), WHITE, 1.2)
        p.thing(1.4, 0.6)
        p.box((-14.0, -21, high - 14 if low < 10 else low + 2), (-12.2, -19, high - 2 if low < 10 else low + 12), STEEL_DARK)
    p.thing(0.8, 0.5)
    for u, w, color in ((3, 57, "c4574a"), (8, 54, "4a78b8"), (-2, 33, "e1b34c")):  # what still hangs on its door
        p.box((u - 2.2, -19.3, w - 2.6), (u + 2.2, -18.9, w + 2.6), color)
    for w in range(6, 62, 5):
        p.box((-13, 16.0, w), (13, 16.8, w + 1.0), STEEL_DARK)


def mattress(p, long=80.0, wide=46.0, thick=9.0):
    """Lying: `long` along u, its stripes along its length."""
    p.thing(3.2, 1.4)
    p.soft((-long / 2, -wide / 2, 0), (long / 2, wide / 2, thick), TICK, 2.6)
    p.thing(0, 0)
    for face in (-0.12, thick + 0.12):
        for n in range(8):
            v = -wide / 2 + 5 + n * (wide - 10) / 7
            p.box((-long / 2 + 3, v - 0.55, face - 0.05), (long / 2 - 3, v + 0.55, face + 0.05), TICK_LINE)
    p.thing(0.8, 0.4)
    for v in (-wide / 2 - 0.15, wide / 2 + 0.15):
        for w in (1.6, thick - 1.6):
            p.box((-long / 2 + 3, v - 0.15, w - 0.45), (long / 2 - 3, v + 0.15, w + 0.45), TICK_EDGE)


def door(p, color, dark, wide=36.0, high=80.0):
    p.thing(3.0, 1.2)
    p.box((-wide / 2, -1.6, 0), (wide / 2, 1.6, high), color)
    for s in (-1.0, 1.0):
        for low, top in ((7, 31), (42, 73)):
            for x0, x1 in ((-wide / 2 + 4, -1.6), (1.6, wide / 2 - 4)):
                p.thing(1.0, 0.6)
                p.box((x0, min(s * 1.5, s * 1.9), low), (x1, max(s * 1.5, s * 1.9), top), dark)
        p.thing(1.0, 0.6)
        p.box((wide / 2 - 5, min(s * 1.6, s * 4), 36), (wide / 2 - 2.4, max(s * 1.6, s * 4), 38.4), BRASS)


def table(p, wide=60.0, deep=36.0, high=29.0, color=WOOD_LIGHT):
    p.thing(3.0, 1.2)
    p.box((-wide / 2, -deep / 2, high - 2.6), (wide / 2, deep / 2, high), color)
    p.box((-wide / 2 + 4, -deep / 2 + 4, high - 7), (wide / 2 - 4, deep / 2 - 4, high - 2.6), WOOD)
    for u in (-wide / 2 + 4, wide / 2 - 4):
        for v in (-deep / 2 + 4, deep / 2 - 4):
            p.thing(2.0, 1.0)
            p.box((u - 1.9, v - 1.9, 0), (u + 1.9, v + 1.9, high - 2.6), WOOD)


def chair(p, color=PINE):
    p.thing(2.2, 0.9)
    p.box((-8, -8, 17), (8, 8, 18.8), color)
    for u in (-7, 7):
        p.box((u - 1, -7.8, 0), (u + 1, -5.8, 17), color)
        p.box((u - 1, 5.8, 0), (u + 1, 7.8, 37), color)
        p.box((u - 0.6, -6, 7), (u + 0.6, 6, 8.4), color)
    for w in (24, 30, 35):
        p.box((-7, 6.2, w - 1.3), (7, 7.4, w + 1.3), blend(color, PINE_DARK, 0.4))


def tire(p, r=12.5, wide=8.0):
    """Lying flat."""
    p.thing(2.6, 1.2)
    rings, sides = [], 26
    for radius, w in ((r * 0.62, 0.6), (r * 0.9, 0.0), (r, 1.6), (r, wide - 1.6), (r * 0.9, wide), (r * 0.62, wide - 0.6), (r * 0.58, wide / 2)):
        rings.append([(radius * math.cos(math.tau * n / sides), radius * math.sin(math.tau * n / sides), w) for n in range(sides)])
    faces = [(j * sides + n, j * sides + (n + 1) % sides, ((j + 1) % 7) * sides + (n + 1) % sides, ((j + 1) % 7) * sides + n) for j in range(7) for n in range(sides)]
    p.raw([q for ring in rings for q in ring], faces, RUBBER)
    p.thing(0, 0)
    for n in range(sides):
        if n % 2:
            continue
        a, b = math.tau * n / sides, math.tau * (n + 0.8) / sides
        k = r + 0.15
        p.raw([(k * math.cos(a), k * math.sin(a), 1.8), (k * math.cos(b), k * math.sin(b), 1.8), (k * math.cos(b), k * math.sin(b), wide - 1.8), (k * math.cos(a), k * math.sin(a), wide - 1.8)],
              [(0, 1, 2, 3)], "3d383b")  # fmt: skip


def pallet(p, long=48.0, wide=40.0):
    for v in (-wide / 2 + 2, 0, wide / 2 - 2):
        p.thing(1.6, 0.8)
        p.box((-long / 2, v - 1.8, 1), (long / 2, v + 1.8, 4.6), BOARD_DARK)
    for n in range(7):
        u = -long / 2 + 3 + n * (long - 6) / 6
        p.thing(1.6, 0.8)
        p.box((u - 2.6, -wide / 2, 4.6), (u + 2.6, wide / 2, 5.8), (BOARD, BOARD_LIGHT, BOARD)[n % 3])
        if n % 3 == 0:
            p.box((u - 2.6, -wide / 2, 0), (u + 2.6, wide / 2, 1), BOARD)


def shelves(p, wide=40.0, deep=13.0, high=70.0):
    p.thing(3.0, 1.2)
    a, b = wide / 2, deep / 2
    p.box((-a, b - 1, 0), (a, b, high), PINE_DARK)
    for u0, u1 in ((-a, -a + 2), (a - 2, a)):
        p.box((u0, -b, 0), (u1, b - 1, high), PINE)
    for n in range(6):
        w = n * (high - 2) / 5
        p.thing(1.5, 0.8)
        p.box((-a + 2, -b, w), (a - 2, b - 1, w + 2), PINE)


def car_on_its_side(row, which, at, heading):
    """A car somebody has rolled over: it lies on its left side, its roof toward -v."""
    last, parts = None, car_parts(which)
    c, s = math.cos(math.radians(heading)), math.sin(math.radians(heading))
    side = min(y for _k, _n, points, _f, _c, _s in parts for _x, y, _z in points)
    middle = sum(z for _k, _n, points, _f, _c, _s in parts for _x, _y, z in points) / sum(len(p[2]) for p in parts)
    for kind, name, points, faces, color, smooth in parts:
        if name != last:
            row.scene.thing(*LINES.get(kind.split(".")[0], LINES[""]))
            last = name
        put = []
        for x, y, z in points:
            u, v, w = x * REAL, -(z - middle) * REAL, (y - side) * REAL
            put.append(row.at(at[0] + u * c - v * s, at[1] + u * s + v * c, w + at[2]))
        row.scene.add(put, faces, color, smooth)


def splinters(row, count, seed):
    """What broke off as it was stacked: slats, a leg, papers."""
    chance = random.Random(seed)
    for _ in range(count):
        u, v = chance.uniform(-row.wall + 8, row.wall - 8), chance.choice((-1, 1)) * chance.uniform(20, 33)
        p = Piece(row, (u, v), ((2, chance.uniform(0, 180)),))
        p.thing(1.0, 0.6)
        if chance.random() < 0.55:
            p.box((-chance.uniform(3, 9), -0.9, 0), (chance.uniform(3, 9), 0.9, 1.2), chance.choice((BOARD, BOARD_LIGHT, WOOD, PINE)))
        else:
            p.box((-2.4, -1.7, 0), (2.4, 1.7, 0.3), chance.choice(("d9d4c6", "c9c2b0", "b9a98c")))
        p.down()


def put(row, build, at, lean=(), foot=0.0, **how):
    p = Piece(row, at, lean, foot)
    build(p, **how)
    p.down()


def stacked(scene, up):
    """The whole of it. A street running across is longer from wall to wall in units, so more stands beside its car."""
    row = Row(scene, up)
    w = row.wall
    # The left (upper) sidewalk, from the wall to the curb.
    put(row, wardrobe, (-w + 25, 6), ((2, 3),))
    put(row, mattress, (-w + 44, -13), ((0, 74), (2, -4)), long=78.0, wide=44.0)
    put(row, dresser, (-w + 66, 8), ((2, -8),), wide=36.0, high=36.0)
    put(row, chair, (-w + 64, 8), ((0, 180), (2, 25)), foot=38.0)
    put(row, tire, (-w + 14, -20))
    put(row, tire, (-w + 15, -19), foot=8.0)
    # The road.
    if not up:
        put(row, table, (-row.curb + 5, 4), ((0, 84), (2, 6)), wide=54.0)
        put(row, pallet, (row.curb - 6, -10), ((0, 72), (2, 5)))
    car_on_its_side(row, "red", (0.0, 4.0, 0.0), 2.0 if up else -3.0)
    put(row, pallet, (-row.curb + 24, -25), ((0, 66), (2, -7)))
    put(row, door, (row.curb - 26, -25), ((1, 88), (0, 10), (2, 5)), color="5f7f8c", dark="4a6671")
    for n in range(3):
        put(row, tire, (8.0, -29.0), ((2, 20 * n),), foot=8.0 * n)
    put(row, tire, (24.0, -31.0), ((0, 62), (2, 14)))
    # The right (lower) sidewalk.
    put(row, sofa, (w - 60, 6), ((1, -84), (2, 7)))
    put(row, fridge, (w - 18.5, 4), ((2, -4),))
    put(row, shelves, (w - 40, 6), ((2, 5),))
    put(row, door, (w - 36, -17), ((0, 13), (2, -9)), color=WHITE, dark=WHITE_DARK)
    put(row, table, (w - 62, -14), ((0, 78), (2, 5)), wide=50.0, deep=32.0)
    put(row, chair, (w - 14, -25), ((0, -92), (2, 30)))
    splinters(row, 34, 8)


THINGS = {
    "barricade_up": lambda scene: stacked(scene, True),
    "barricade_across": lambda scene: stacked(scene, False),
}
