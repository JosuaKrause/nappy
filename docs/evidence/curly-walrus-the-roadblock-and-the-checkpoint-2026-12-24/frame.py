"""What every thing of this record is put together from: a frame to lay a part out in and turn it, plates with words, sandbags and coils of
barbed wire.

One unit is 4 cm, one pixel across the picture; x runs east, y north, z up, and on the screen a unit of y is 0.64 pixels and a unit of z 0.77.
A `Frame` has `u` along the thing, `v` across it and away from whoever looks at it, so that a row is laid out once for both kinds of street.
"""

import math
import random

from pieces import C, S, TAU, sack, turned

IRON, IRON_LIGHT, STEEL, STEEL_LIGHT = "4b4748", "7a736c", "8f9797", "b8bebb"
WHITE, INKY, RED = "f1ede2", "242126", "c23c30"
BAG, BAG_LIGHT, BAG_DARK = "b7a47d", "c9b792", "a08d69"
OLIVE, OLIVE_LIGHT, OLIVE_DARK = "5f6b47", "76825a", "464f36"
PIXEL_UP = 1.0 / C  # how high a pixel is on an upright face

# Three pixels wide and five high, the letters of the sign ROAD CLOSED of a shut street.
LETTERS = {
    "A": ("010", "101", "111", "101", "101"), "C": ("111", "100", "100", "100", "111"), "D": ("110", "101", "101", "101", "110"),
    "E": ("111", "100", "110", "100", "111"), "H": ("101", "101", "111", "101", "101"), "I": ("1", "1", "1", "1", "1"),
    "K": ("101", "101", "110", "101", "101"), "L": ("100", "100", "100", "100", "111"), "M": ("10001", "11011", "10101", "10001", "10001"),
    "N": ("1001", "1101", "1011", "1001", "1001"), "O": ("111", "101", "101", "101", "111"), "P": ("111", "101", "111", "100", "100"),
    "R": ("110", "101", "110", "101", "101"), "S": ("111", "100", "111", "001", "111"), "T": ("111", "010", "010", "010", "010"),
    "U": ("101", "101", "101", "101", "111"), "Y": ("101", "101", "010", "010", "010"), " ": ("0", "0", "0", "0", "0"),
}  # fmt: skip
SIDES = [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]


def level(y, z):
    """The height next to `z` at which a thing `y` north of the ground point begins on a whole pixel."""
    return (round(y * S + z * C) - y * S) / C


class Frame:
    """A place to lay a part out in: `at` is its origin (x, y, z), `turn` how it is turned about the upright."""

    powered = True  # whether the lamps of what is built are lit (`without_power`)

    def __init__(self, scene, at=(0.0, 0.0, 0.0), turn=0.0):
        self.scene, self.origin, self.turn = scene, at, turn

    def at(self, u, v, z=0.0):
        x, y = turned((u, v), self.turn)
        return self.origin[0] + x, self.origin[1] + y, self.origin[2] + z

    def within(self, u, v, z=0.0, turn=0.0):
        return Frame(self.scene, self.at(u, v, z), self.turn + turn)

    def thing(self, line=3.0, seam=1.0):
        self.scene.thing(line, seam)

    def box(self, low, high, color, kind="solid"):
        (u0, v0, z0), (u1, v1, z1) = low, high
        points = [self.at(u, v, z) for z in (z0, z1) for u, v in ((u0, v0), (u1, v0), (u1, v1), (u0, v1))]
        self.scene.add(points, SIDES, color, kind=kind)

    def prism(self, u0, u1, ring, color, tip=0.0):
        """The outline `ring` (v, z) drawn along u from `u0` to `u1`, its two ends set in by `tip` at the foot of the outline's middle."""
        n = len(ring)
        points = [self.at(u, v, z) for u in (u0 + tip, u1 - tip) for v, z in ring]
        faces = [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
        self.scene.add(points, [*faces, tuple(range(n))[::-1], tuple(range(n, 2 * n))], color)

    def upright(self, ring, v0, v1, color):
        """The outline `ring` (u, z) standing up, from `v0` to `v1`."""
        n = len(ring)
        points = [self.at(u, v, z) for v in (v0, v1) for u, z in ring]
        faces = [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
        self.scene.add(points, [*faces, tuple(range(n))[::-1], tuple(range(n, 2 * n))], color)

    def tube(self, path, r, color, sides=10):
        self.scene.tube([self.at(*p) for p in path], r, color, sides)

    def post(self, u, v, z0, z1, r, color, sides=16):
        self.scene.turned(self.at(u, v, z0), [(r, 0.0), (r, z1 - z0)], color, sides)

    def words(self, lines, middle, top, v, color, high=1.0, between=2, slope=0.0):
        """Words with their middle at `middle`, the first line's upper edge at `top`, on a face at `v`: a bit is a pixel wide and `high`
        pixels high. `slope` is how far the face leans away for each unit up."""
        bit, z = PIXEL_UP * high, top
        for word in lines:
            wide = sum(len(LETTERS[c][0]) + 1 for c in word) - 1
            u = middle - wide / 2
            if not self.turn:  # on whole pixels, so that a letter stays sharp
                u += round(self.origin[0] + u) - self.origin[0] - u
            for c in word:
                for r, row in enumerate(LETTERS[c]):
                    run = 0
                    for i, on in enumerate((*row, "0")):
                        if on == "1":
                            run += 1
                        elif run:
                            z1, z0 = z - r * bit, z - (r + 1) * bit
                            near0, near1 = v + slope * (z0 - top), v + slope * (z1 - top)
                            points = [self.at(a, b, e) for a, b, e in ((u + i - run, near0, z0), (u + i, near0, z0), (u + i, near1, z1), (u + i - run, near1, z1))]
                            self.scene.add(points, [(0, 1, 2, 3)], color)
                            run = 0
                u += len(LETTERS[c][0]) + 1
            z -= (5 + between) * bit


def without_power(build):
    """What `build` builds, its lamps out."""

    def dark(scene):
        Frame.powered = False
        build(scene)
        Frame.powered = True

    return dark


def plate(frame, rows, foot, wide, v=0.0, posts=(-9.0, 9.0), head=None):
    """A sign on two posts, read from the frame's near side: `rows` are words in black on white, `head` one in white on a color, both as
    (words, color). Its lower edge is `foot` high."""
    count = len(rows) + bool(head)
    high = (7 * count + 3) * PIXEL_UP
    foot = level(frame.at(0.0, v - 0.6)[1], foot)
    for u in posts:
        frame.thing(2.5, 1)
        frame.box((u - 1.2, v + 0.6, 0.0), (u + 1.2, v + 2.6, foot + high * 0.8), IRON_LIGHT)
        frame.box((u - 1.6, v - 8.0, 0.0), (u + 1.6, v + 11.0, 1.6), IRON)
    frame.thing(4, 1)
    frame.box((-wide / 2, v, foot), (wide / 2, v + 0.8, foot + high), "2f2c30")
    frame.thing(0, 0)
    top = foot + high - PIXEL_UP
    frame.box((-wide / 2 + 1, v - 0.3, foot + PIXEL_UP), (wide / 2 - 1, v, top), WHITE)
    if head:
        frame.box((-wide / 2 + 1, v - 0.45, top - 7 * PIXEL_UP), (wide / 2 - 1, v, top), head[1])
        frame.words((head[0],), 0.0, top - PIXEL_UP, v - 0.6, WHITE)
        top -= 7 * PIXEL_UP
    frame.words(rows, 0.0, top - PIXEL_UP, v - 0.6, INKY)


def bags(frame, u0, u1, v, courses, seed, rows=1, long=12.5, deep=9.0, high=4.6):
    """A wall of sandbags from `u0` to `u1`, each course set half a bag off the one below and drawn in at its two ends."""
    chance = random.Random(seed)
    count = max(1, round((u1 - u0) / long))
    long = (u1 - u0) / count
    for k in range(courses):
        odd = k % 2
        for r in range(rows):
            for n in range(count - odd):
                u = u0 + (n + 0.5 + odd * 0.5) * long
                at = frame.at(u + chance.uniform(-0.4, 0.4), v + (r - (rows - 1) / 2) * deep + chance.uniform(-0.5, 0.5), k * high)
                sack(frame.scene, at, chance.randrange(10**6), frame.turn + chance.uniform(-0.07, 0.07), chance.choice((BAG, BAG, BAG_LIGHT, BAG_DARK)),
                     long * 0.53, deep * 0.56, high + 1.0)  # fmt: skip


def coil(frame, u0, u1, v, z, r, pitch, seed, color="3f3d45", light="c9cdca", thick=0.42):
    """A coil of barbed wire along u: two wires wound against each other, as the army's folding wire is, tied where they cross, with barbs."""
    chance, steps, lean = random.Random(seed), 18, r * 0.55  # its rings lie over each other aslant, pulled along
    u0, u1 = u0 + lean, u1 - lean
    turns = max(1, round((u1 - u0) / pitch))
    for way, tone in ((1.0, light), (-1.0, color)):
        frame.thing(0, 0)
        path = []
        for i in range(turns * steps + 1):
            a = TAU * i / steps
            wobble = r * (1.0 + 0.05 * math.sin(a * 0.37 + seed))
            path.append((u0 + (u1 - u0) * i / (turns * steps) + way * lean * math.sin(a), v + way * wobble * math.sin(a), max(z + wobble * math.cos(a), 0.5)))
        frame.tube(path, thick, tone, 6)
        for i in range(3, len(path) - 3, 5):
            u, p, q = path[i]
            a = chance.uniform(0, TAU)
            d = (1.0 * math.cos(a), 1.2 * math.sin(a))
            frame.tube([(u - d[0], p, q - d[1]), (u + d[0], p, q + d[1])], 0.3, light, 4)
