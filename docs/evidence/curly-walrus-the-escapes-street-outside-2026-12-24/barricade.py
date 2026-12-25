"""The barricade of the last days: what the people of the street had, thrown on a heap from house wall to house wall, two and three things
deep and higher than she is. Below lie the heavy things that hold it, a car pushed over onto its side, wardrobes on their faces,
refrigerators on their backs, a dumpster, sofas; on them and between them tables, doors, mattresses, chairs, tires and what else was at hand.

How each thing lies is not drawn but found: `settle.py` puts one after the other onto the heap and lets it come to rest under its weight, and
`barricade_rest.json` has where each lies then. Here they are built and put there.

The heap is laid out along `u`, across the street from wall to wall, with `v` the way along the street, toward whoever comes from below (or
from the left) where it is negative. The army's and the police's roadblocks are bags of sand, concrete and plastic barriers; none of that is
here.
"""

import json
import math
import random
from pathlib import Path

import beside  # noqa: F401
from crash import LINES, car_parts
from pieces import BOARD, BOARD_DARK, BOARD_LIGHT, blend
from street import ACROSS_WALL, UP_WALL

WOOD, WOOD_DARK, WOOD_LIGHT = "7a4f35", "5d3a28", "95664a"
PINE, PINE_DARK, WHITE, WHITE_DARK = "b98d5a", "94703f", "ddd8cb", "b4aea0"
STEEL, STEEL_DARK, BRASS, RUBBER, RIM = "9ba3a4", "6f7678", "c9a24b", "2c282b", "8d9293"
GREEN, GREEN_DARK, GREEN_LIGHT = "4f6b55", "3b5141", "66846c"
TICK, TICK_LINE, TICK_EDGE = "d9d0bc", "8c9fb0", "bcb19a"
ROSE = ("8f5a55", "744541", "a8716a")
BIN_GREEN, BIN_LID, BIN_DARK = "3f5f57", "2f3a3c", "31493f"
CREAM, CREAM_DARK = "d8cdb2", "b9ae93"
REST = Path(__file__).resolve().parent / "barricade_rest.json"
REAL = 1.9
SIDES = [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]


class Piece:
    """A thing in its own measures, u its width, v its depth and w its height. `hits` are the boxes and rounds it is made of for what lies
    against it, each as its corner points."""

    def __init__(self):
        self.made, self.hits = [], []

    def thing(self, line=3.0, seam=1.2):
        self.made.append((line, seam))

    def raw(self, points, faces, color, smooth=False):
        self.made.append((points, faces, color, smooth))

    def hit(self, low, high):
        (a, b, c), (d, e, f) = low, high
        self.hits.append([(u, v, w) for u in (a, d) for v in (b, e) for w in (c, f)])

    def round(self, middle, axis, r, long):
        p, q = [(1, 2), (0, 2), (0, 1)][axis]
        points = []
        for off in (-long / 2, long / 2):
            for n in range(16):
                spot = list(middle)
                spot[axis] += off
                spot[p] += r * math.cos(math.tau * n / 16)
                spot[q] += r * math.sin(math.tau * n / 16)
                points.append(tuple(spot))
        self.hits.append(points)

    def box(self, low, high, color):
        (a, b, c), (d, e, f) = low, high
        self.raw([(u, v, w) for w in (c, f) for u, v in ((a, b), (d, b), (d, e), (a, e))], SIDES, color)

    def stick(self, a, b, r, color, sides=6):
        """A round bar from `a` to `b`."""
        way = [q - p for p, q in zip(a, b, strict=True)]
        long = math.sqrt(sum(w * w for w in way))
        way = [w / long for w in way]
        other = (0.0, 1.0, 0.0) if abs(way[1]) < 0.9 else (1.0, 0.0, 0.0)
        one = [way[1] * other[2] - way[2] * other[1], way[2] * other[0] - way[0] * other[2], way[0] * other[1] - way[1] * other[0]]
        size = math.sqrt(sum(w * w for w in one))
        one = [w / size for w in one]
        two = [way[1] * one[2] - way[2] * one[1], way[2] * one[0] - way[0] * one[2], way[0] * one[1] - way[1] * one[0]]
        points = [tuple(e[k] + r * (math.cos(math.tau * n / sides) * one[k] + math.sin(math.tau * n / sides) * two[k]) for k in range(3)) for e in (a, b) for n in range(sides)]
        self.raw(points, [(n, (n + 1) % sides, sides + (n + 1) % sides, sides + n) for n in range(sides)] + [tuple(range(sides))[::-1], tuple(range(sides, 2 * sides))], color)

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

    def put(self, row, m, at):
        """Lays it into the street's scene, turned by the rows `m` and moved to `at`."""
        for part in self.made:
            if len(part) == 2:
                row.scene.thing(*part)
                continue
            points, faces, color, smooth = part
            row.scene.add([row.at(*(sum(m[i][k] * p[k] for k in range(3)) + at[i] for i in range(3))) for p in points], faces, color, smooth)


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
    p.hit((a - 1, b - 2, 0), (-a + 1, -b + 1, high + 3.5))
    p.box((a, b, 0), (-a, -b, high), color)
    p.thing(2.5, 1.0)
    p.box((a - 1.5, b - 1.5, high), (-a + 1.5, -b + 1.0, high + 3.5), light)
    p.box((a - 1, b - 1, 0), (-a + 1, -b + 0.5, 5), dark)
    back(p, wide, deep / 2, 5.0, high, color, dark)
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
    p.hit((a - 1, b - 1.5, 2), (-a + 1, -b, high + 2))
    p.box((a, b, 2), (-a, -b, high), color)
    p.box((a - 1, b - 1, high), (-a + 1, -b, high + 2), blend(color, WHITE, 0.2))
    back(p, wide, deep / 2, 3.0, high, color, dark)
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


def sofa(p, wide=70.0, GREEN=GREEN, GREEN_DARK=GREEN_DARK, GREEN_LIGHT=GREEN_LIGHT):
    a = wide / 2
    p.hit((-a, -16, 0), (a, 8, 19))
    p.hit((-a, 7, 0), (a, 16, 33))
    for s in (-1, 1):
        p.hit((min(s * a, s * (a - 9)), -16, 3), (max(s * a, s * (a - 9)), 15, 24))
    p.thing(3.4, 1.4)
    p.soft((-a, -15, 3), (a, 15, 14), GREEN, 2)
    p.soft((-a, 7, 12), (a, 16, 33), GREEN_DARK, 3)
    for s in (-1, 1):
        p.thing(3.0, 1.2)
        p.soft((min(s * a, s * (a - 9)), -16, 3), (max(s * a, s * (a - 9)), 15, 24), GREEN, 3)
    seats = max(1, round((wide - 19) / 17))
    for n in range(seats):
        x, each = -a + 9.5, (wide - 19) / seats
        p.thing(2.4, 1.0)
        p.soft((x + n * each + 0.4, -15.5, 13), (x + (n + 1) * each - 0.4, 7, 19.5), GREEN_LIGHT, 2)
        p.thing(2.4, 1.0)
        p.soft((x + n * each + 0.4, 3.5, 18), (x + (n + 1) * each - 0.4, 9.5, 32), GREEN_LIGHT, 2.4)
    for u in (-a + 4, a - 4):
        for v in (-12, 12):
            p.thing(1.5, 0.8)
            p.box((u - 1.5, v - 1.5, 0), (u + 1.5, v + 1.5, 3.4), WOOD_DARK)


def fridge(p):
    p.hit((-17, -20, 0), (17, 16.5, 68))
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


def mattress(p, long=74.0, wide=40.0, thick=9.0):
    """Lying: `long` along u, its stripes along its length."""
    p.hit((-long / 2, -wide / 2, 0), (long / 2, wide / 2, thick))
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


def door(p, color, dark, wide=30.0, high=68.0):
    p.hit((-wide / 2, -2.0, 0), (wide / 2, 2.0, high))
    p.thing(3.0, 1.2)
    p.box((-wide / 2, -1.6, 0), (wide / 2, 1.6, high), color)
    for s in (-1.0, 1.0):
        for low, top in ((6, 27), (36, 62)):
            for x0, x1 in ((-wide / 2 + 4, -1.6), (1.6, wide / 2 - 4)):
                p.thing(1.0, 0.6)
                p.box((x0, min(s * 1.5, s * 1.9), low), (x1, max(s * 1.5, s * 1.9), top), dark)
        p.thing(1.0, 0.6)
        p.box((wide / 2 - 5, min(s * 1.6, s * 4), 31), (wide / 2 - 2.4, max(s * 1.6, s * 4), 33.4), BRASS)


def table(p, wide=56.0, deep=34.0, high=28.0, color=WOOD_LIGHT):
    p.thing(3.0, 1.2)
    p.hit((-wide / 2, -deep / 2, high - 4), (wide / 2, deep / 2, high))
    for u in (-wide / 2 + 4, wide / 2 - 4):
        for v in (-deep / 2 + 4, deep / 2 - 4):
            p.hit((u - 2, v - 2, 0), (u + 2, v + 2, high - 4))
    p.box((-wide / 2, -deep / 2, high - 2.6), (wide / 2, deep / 2, high), color)
    p.box((-wide / 2 + 4, -deep / 2 + 4, high - 7), (wide / 2 - 4, deep / 2 - 4, high - 2.6), WOOD)
    for u in (-wide / 2 + 4, wide / 2 - 4):
        for v in (-deep / 2 + 4, deep / 2 - 4):
            p.thing(2.0, 1.0)
            p.box((u - 1.9, v - 1.9, 0), (u + 1.9, v + 1.9, high - 2.6), WOOD)


def chair(p, color=PINE):
    p.thing(2.2, 0.9)
    p.hit((-8, -8, 17), (8, 8, 19))
    p.hit((-8, 5.8, 19), (8, 7.8, 37))
    for u in (-7, 7):
        for v in (-6.8, 6.8):
            p.hit((u - 1.2, v - 1.2, 0), (u + 1.2, v + 1.2, 17))
    p.box((-8, -8, 17), (8, 8, 18.8), color)
    for u in (-7, 7):
        p.box((u - 1, -7.8, 0), (u + 1, -5.8, 17), color)
        p.box((u - 1, 5.8, 0), (u + 1, 7.8, 37), color)
        p.box((u - 0.6, -6, 7), (u + 0.6, 6, 8.4), color)
    for w in (24, 30, 35):
        p.box((-7, 6.2, w - 1.3), (7, 7.4, w + 1.3), blend(color, PINE_DARK, 0.4))


def tire(p, r=12.5, wide=8.0):
    """Lying flat."""
    p.round((0, 0, wide / 2), 2, r, wide)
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


def pallet(p, long=46.0, wide=38.0):
    p.hit((-long / 2, -wide / 2, 0), (long / 2, wide / 2, 5.8))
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
    p.hit((-a, b - 1.4, 0), (a, b, high))
    for u0, u1 in ((-a, -a + 2), (a - 2, a)):
        p.hit((u0, -b, 0), (u1, b - 1, high))
    for n in range(6):
        p.hit((-a + 2, -b, n * (high - 2) / 5), (a - 2, b - 1, n * (high - 2) / 5 + 2))
    p.box((-a, b - 1, 0), (a, b, high), PINE_DARK)
    for u0, u1 in ((-a, -a + 2), (a - 2, a)):
        p.box((u0, -b, 0), (u1, b - 1, high), PINE)
    for n in range(6):
        w = n * (high - 2) / 5
        p.thing(1.5, 0.8)
        p.box((-a + 2, -b, w), (a - 2, b - 1, w + 2), PINE)


def back(p, wide, deep, low, high, color, dark):
    """The back of a cupboard, which nobody was meant to see: thin boards nailed to a frame."""
    p.thing(1.4, 0.7)
    p.box((-wide / 2 + 1.5, deep - 0.2, low), (wide / 2 - 1.5, deep + 0.5, high - 1.5), blend(color, "b49a78", 0.45))
    count = max(3, round(wide / 9))
    for n in range(1, count):
        u = -wide / 2 + 1.5 + n * (wide - 3) / count
        p.box((u - 0.35, deep + 0.4, low), (u + 0.35, deep + 0.62, high - 1.5), dark)
    for w in (low + (high - low) * 0.32, low + (high - low) * 0.7):
        p.box((-wide / 2 + 1.5, deep + 0.4, w - 1.6), (wide / 2 - 1.5, deep + 1.3, w + 1.6), blend(color, "b49a78", 0.2))


def armchair(p):
    sofa(p, 36.0, *ROSE)


def headboard(p, wide=44.0, high=40.0):
    """The end of a bed, its posts and bars, with the side rails still on it."""
    p.hit((-wide / 2, -1.6, 0), (wide / 2, 1.6, high))
    for u in (-wide / 2 + 1.5, wide / 2 - 1.5):
        p.thing(2.4, 1.0)
        p.box((u - 1.7, -1.7, 0), (u + 1.7, 1.7, high), WOOD)
        p.box((u - 2.3, -2.3, high), (u + 2.3, 2.3, high + 2.4), WOOD_LIGHT)
    p.thing(2.2, 1.0)
    p.box((-wide / 2 + 3, -0.9, high - 9), (wide / 2 - 3, 0.9, high - 3), WOOD_LIGHT)
    p.box((-wide / 2 + 3, -0.9, 9), (wide / 2 - 3, 0.9, 14), WOOD_DARK)
    for n in range(7):
        u = -wide / 2 + 7 + n * (wide - 14) / 6
        p.box((u - 0.8, -0.7, 14), (u + 0.8, 0.7, high - 9), WOOD)


def washer(p, white=WHITE):
    """A washing machine, its round door to -v."""
    p.hit((-14, -14, 0), (14, 14, 32))
    p.thing(3.2, 1.3)
    p.soft((-14, -13, 0.6), (14, 14, 32), white, 1.4)
    p.thing(1.6, 0.8)
    p.wheel((0, -13.4, 14.5), 1, 9.0, 1.4, STEEL)
    p.wheel((0, -14.1, 14.5), 1, 6.6, 1.0, "3b4148")
    p.thing(1.0, 0.6)
    p.box((-12.4, -13.7, 26.5), (12.4, -12.9, 30.8), WHITE_DARK)
    p.wheel((8.5, -14.0, 28.6), 1, 1.6, 0.8, STEEL_DARK, 12)
    p.box((-11.4, -14.0, 27.4), (-3.0, -13.5, 30.0), STEEL_DARK)


def stove(p):
    """A kitchen stove: four rings on it, the oven's door to -v."""
    p.hit((-14, -14, 0), (14, 14, 33))
    p.thing(3.2, 1.3)
    p.box((-14, -13, 0.6), (14, 14, 32), CREAM)
    p.thing(1.8, 0.8)
    p.box((-12.4, -14.0, 4), (12.4, -12.8, 23), CREAM_DARK)
    p.box((-9.4, -14.4, 8), (9.4, -13.8, 18), "2f2b30")
    p.box((-10.4, -15.4, 20.4), (10.4, -14.0, 21.8), STEEL)
    for u in (-10, -5, 5, 10):
        p.wheel((u, -13.6, 27.6), 1, 1.5, 1.2, "2f2b30", 12)
    p.box((-14, 12, 32), (14, 14, 38), CREAM)
    for u in (-6.6, 6.6):
        for v in (-6, 5):
            p.wheel((u, v, 32.4), 2, 4.6, 0.9, "2f2b30", 18)


def dumpster(p):
    """The street's own dumpster, a lid on it and four small wheels."""
    p.hit((-30, -17, 3), (30, 17, 38))
    p.thing(3.4, 1.4)
    low, top = [(-27, -14, 4), (27, -14, 4), (27, 15, 4), (-27, 15, 4)], [(-30, -17, 33), (30, -17, 33), (30, 17, 37), (-30, 17, 37)]
    p.raw([*low, *top], SIDES, BIN_GREEN)
    p.thing(2.0, 1.0)
    p.raw([(-31, -18, 33), (31, -18, 33), (31, 18, 37), (-31, 18, 37), (-31, -18, 35.4), (31, -18, 35.4), (31, 18, 39.4), (-31, 18, 39.4)], SIDES, BIN_LID)
    for u in (-20, -7, 7, 20):
        p.raw([(u - 1.2, -14.2, 6), (u + 1.2, -14.2, 6), (u + 1.2, -14.0, 6), (u - 1.2, -14.0, 6), (u - 1.2, -17.8, 32), (u + 1.2, -17.8, 32), (u + 1.2, -16.4, 32), (u - 1.2, -16.4, 32)], SIDES, BIN_DARK)
    for u in (-30.4, 30.4):
        p.box((u - 1.8, -8, 24), (u + 1.8, 8, 27), BIN_DARK)
    for u in (-22, 22):
        for v in (-10, 11):
            p.thing(1.4, 0.8)
            p.wheel((u, v, 2.6), 0, 2.6, 1.8, RUBBER, 14)


def bin_can(p):
    """A round metal garbage can with its lid gone."""
    p.round((0, 0, 14), 2, 9.4, 28.0)
    p.thing(2.8, 1.2)
    sides = 24
    rings = []
    for r, w in ((8.0, 0.0), (9.0, 26.0), (9.7, 26.4), (9.7, 28.0), (8.4, 28.0), (7.4, 1.5)):
        rings.append([(r * math.cos(math.tau * n / sides), r * math.sin(math.tau * n / sides), w) for n in range(sides)])
    points = [q for ring in rings for q in ring]
    for j in range(5):
        for n in range(sides):
            m = (n + 1) % sides
            p.raw([points[j * sides + n], points[j * sides + m], points[(j + 1) * sides + m], points[(j + 1) * sides + n]], [(0, 1, 2, 3)],
                  (STEEL if n % 2 else STEEL_DARK) if j == 0 else "4b4f52" if j == 4 else STEEL)  # fmt: skip
    p.raw(rings[5], [tuple(range(sides))], "3a3d40")
    p.raw(rings[0], [tuple(range(sides))[::-1]], STEEL_DARK)


def crate(p, long=26.0, wide=18.0, high=13.0):
    """A wooden crate of slats, open above."""
    p.hit((-long / 2, -wide / 2, 0), (long / 2, wide / 2, high))
    p.thing(1.8, 0.9)
    p.box((-long / 2, -wide / 2, 0), (long / 2, wide / 2, 1.2), BOARD_DARK)
    for low, top in ((1.6, 6.2), (7.6, high)):
        for v in (-wide / 2, wide / 2 - 1):
            p.box((-long / 2, v, low), (long / 2, v + 1, top), BOARD)
        for u in (-long / 2, long / 2 - 1):
            p.box((u, -wide / 2 + 1, low), (u + 1, wide / 2 - 1, top), BOARD_LIGHT)
    for u in (-long / 2 + 1, long / 2 - 2.4):
        for v in (-wide / 2 + 1, wide / 2 - 2.2):
            p.box((u, v, 1.2), (u + 1.4, v + 1.2, high), BOARD_DARK)


def drawer(p, long=32.0, deep=16.0, high=8.0):
    """A drawer pulled out of a dresser."""
    p.hit((-long / 2, -deep / 2, 0), (long / 2, deep / 2, high))
    p.thing(1.8, 0.9)
    p.box((-long / 2 + 1, -deep / 2 + 1, 0.6), (long / 2 - 1, deep / 2, 1.4), PINE_DARK)
    for u in (-long / 2 + 1, long / 2 - 2):
        p.box((u, -deep / 2 + 1, 0), (u + 1, deep / 2, high - 1), PINE)
    p.box((-long / 2 + 1, deep / 2 - 1, 0), (long / 2 - 1, deep / 2, high - 1), PINE)
    p.box((-long / 2, -deep / 2, 0), (long / 2, -deep / 2 + 1.2, high), blend(PINE, WHITE, 0.12))
    for u in (-8, 8):
        p.box((u - 2, -deep / 2 - 1.0, high * 0.45), (u + 2, -deep / 2, high * 0.45 + 1.2), BRASS)


def board(p, long=78.0, wide=7.0, color=BOARD):
    p.hit((-long / 2, -wide / 2, 0), (long / 2, wide / 2, 1.8))
    p.thing(1.8, 0.9)
    p.box((-long / 2, -wide / 2, 0), (long / 2, wide / 2, 1.8), color)
    p.thing(0, 0)
    for v in (-wide / 4, wide / 5):
        p.box((-long / 2 + 2, v, 1.8), (long / 2 - 3, v + 0.5, 1.86), BOARD_DARK)


def carpet(p, long=66.0, r=5.5, color="8c4a45"):
    """A carpet rolled up."""
    p.round((0, 0, r), 0, r, long)
    p.thing(2.4, 1.0)
    p.wheel((0, 0, r), 0, r, long, color, 18)
    for u in (-long / 2 + 3, long / 2 - 3):
        p.wheel((u, 0, r), 0, r + 0.15, 2.0, "d2b98c", 18)
    for u in (-long / 2, long / 2):
        p.wheel((u, 0, r), 0, r * 0.62, 0.5, "5f3330", 14)
        p.wheel((u, 0, r), 0, r * 0.32, 0.8, color, 12)


def suitcase(p, color="6b4a38"):
    p.hit((-13, -4.5, 0), (13, 4.5, 18))
    p.thing(2.4, 1.0)
    p.soft((-13, -4.5, 0), (13, 4.5, 18), color, 1.4)
    p.thing(1.0, 0.6)
    for u in (-7, 7):
        p.box((u - 1, -4.8, 0.4), (u + 1, 4.8, 18.3), blend(color, "2f2320", 0.5))
    p.box((-3, -0.7, 18), (3, 0.7, 20), "2f2320")


def bicycle(p, color="b5473c"):
    """Standing on its wheels, along u."""
    p.hit((-27, -1.2, 0), (27, 1.2, 24))
    p.hit((-10, -1.2, 24), (-4, 1.2, 33))
    p.hit((12, -8, 32), (16, 8, 35))
    r = 11.0
    for u in (-16.0, 16.0):
        p.thing(1.6, 0.7)
        rings, sides = [], 26
        for a in range(sides):
            c, s = math.cos(math.tau * a / sides), math.sin(math.tau * a / sides)
            rings.append([(u + (r + d) * c, v, r + (r + d) * s) for d, v in ((-1.3, 0.0), (-0.5, 0.8), (0.3, 0.0), (-0.5, -0.8))])
        p.raw([q for ring in rings for q in ring], [(a * 4 + k, a * 4 + (k + 1) % 4, ((a + 1) % sides) * 4 + (k + 1) % 4, ((a + 1) % sides) * 4 + k) for a in range(sides) for k in range(4)], RUBBER)
        for a in range(5):
            c, s = (r - 1.2) * math.cos(math.pi * a / 5 + 0.2), (r - 1.2) * math.sin(math.pi * a / 5 + 0.2)
            p.stick((u - c, 0, r - s), (u + c, 0, r + s), 0.22, STEEL)
    p.thing(2.0, 0.8)
    seat, head, foot = (-7.0, 0, 27.0), (11.5, 0, 28.0), (-2.0, 0, 10.0)
    for a, b in ((seat, head), (foot, head), (foot, seat), (seat, (-16.0, 0, r)), (foot, (-16.0, 0, r)), (head, (16.0, 0, r)), (head, (12.6, 0, 33.0)), (seat, (-7.6, 0, 31.0))):
        p.stick(a, b, 0.85, color)
    p.stick((13.4, -8, 33.4), (13.4, 8, 33.4), 0.8, STEEL)
    p.thing(1.4, 0.7)
    p.box((-12.5, -2.0, 30.6), (-3.5, 2.0, 32.4), "2d282b")


def car_shapes(which):
    """The car on its left side, its roof toward -v, its middle at 0: its parts as `car_parts` gives them."""
    parts = car_parts(which)
    side = min(y for _k, _n, points, _f, _c, _s in parts for _x, y, _z in points)
    middle = sum(z for _k, _n, points, _f, _c, _s in parts for _x, _y, z in points) / sum(len(p[2]) for p in parts)
    return [(kind, name, [(x * REAL, -(z - middle) * REAL, (y - side) * REAL) for x, y, z in points], faces, color, smooth) for kind, name, points, faces, color, smooth in parts]


def car(p, which="red"):
    last = None
    for kind, name, points, faces, color, smooth in car_shapes(which):
        if name != last:
            p.thing(*LINES.get(kind.split(".")[0], LINES[""]))
            last = name
        if kind.split(".")[0] in ("body", "cabin"):
            p.hits.append(points)
        p.raw(points, faces, color, smooth)


PAINTS = (("5f7f8c", "4a6671"), (WHITE, WHITE_DARK), ("7d3f38", "643029"), ("66846c", "4f6b55"))
# Every kind of thing: how it is built, and what it weighs in kilos.
KINDS = {
    "car": (car, 900), "blue car": (lambda p: car(p, "blue"), 900), "dumpster": (dumpster, 160), "wardrobe": (wardrobe, 80), "fridge": (fridge, 70),
    "white wardrobe": (lambda p: wardrobe(p, 40.0, 20.0, 66.0, WHITE, WHITE_DARK, "ece7da"), 70), "dresser": (dresser, 45),
    "dark dresser": (lambda p: dresser(p, 34.0, 18.0, 38.0, 4, 2, WOOD, WOOD_DARK), 45), "sofa": (sofa, 55), "armchair": (armchair, 30), "shelves": (shelves, 30),
    "washer": (washer, 60), "stove": (stove, 60), "mattress": (mattress, 18), "small mattress": (lambda p: mattress(p, 68.0, 32.0, 8.0), 14),
    "headboard": (headboard, 18), "table": (table, 25), "small table": (lambda p: table(p, 40.0, 28.0, 27.0, PINE), 14), "pallet": (pallet, 20),
    "tire": (tire, 9), "bin": (bin_can, 7), "bicycle": (bicycle, 13), "crate": (crate, 5), "drawer": (drawer, 4), "board": (board, 6),
    "short board": (lambda p: board(p, 50.0, 6.0, BOARD_LIGHT), 4), "carpet": (carpet, 14), "blue carpet": (lambda p: carpet(p, 58.0, 5.0, "4c6076"), 12),
    "suitcase": (suitcase, 6), "chair": (chair, 5), "dark chair": (lambda p: chair(p, WOOD_LIGHT), 5), "white chair": (lambda p: chair(p, "cfc8b8"), 5),
    **{f"door {n + 1}": (lambda p, a=a, b=b: door(p, a, b), 22) for n, (a, b) in enumerate(PAINTS)},
}  # fmt: skip


def made(kind):
    p = Piece()
    KINDS[kind][0](p)
    return p


def splinters(row, count, seed):
    """What broke off as it was stacked, on the street before and behind the heap: slats, a leg, papers."""
    chance = random.Random(seed)
    for _ in range(count):
        p, a = Piece(), chance.uniform(0, math.tau)
        p.thing(1.0, 0.6)
        if chance.random() < 0.6:
            p.box((-chance.uniform(3, 9), -0.9, 0), (chance.uniform(3, 9), 0.9, 1.2), chance.choice((BOARD, BOARD_LIGHT, WOOD, PINE)))
        else:
            p.box((-2.4, -1.7, 0), (2.4, 1.7, 0.3), chance.choice(("d9d4c6", "c9c2b0", "b9a98c")))
        c, s = math.cos(a), math.sin(a)
        p.put(row, ((c, -s, 0), (s, c, 0), (0, 0, 1)), (chance.uniform(-row.wall + 8, row.wall - 8), chance.choice((-1, 1)) * chance.uniform(34, 56), 0.0))


def stacked(scene, up):
    row = Row(scene, up)
    for kind, *pose in json.loads(REST.read_text())["up" if up else "across"]:
        made(kind).put(row, (pose[0:3], pose[4:7], pose[8:11]), (pose[3], pose[7], pose[11]))
    splinters(row, 46, 8)


THINGS = {
    "barricade_up": lambda scene: stacked(scene, True),
    "barricade_across": lambda scene: stacked(scene, False),
}
