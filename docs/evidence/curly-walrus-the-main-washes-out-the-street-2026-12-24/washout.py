"""A burst water main as she finds it: the old main lies bared and broken in a hole that its water has washed out under the street.

A place in the hole is (t, s, z): t along the main, s across it, z up, from the middle of the hole. Nobody dug here: the water ran out of
the main, carried the earth off, and the road fell in where nothing held it any more. Beside it stand only the barricades that shut the
street, from house wall to house wall. The water is `spill.py`'s.
"""

import math
import random
from dataclasses import dataclass

import numpy as np
from pieces import barricade, blend, rock, turned
from street import ACROSS_CURB, ACROSS_WALL, ASPHALT, ASPHALT_LIGHT, SLAB, SLAB_DARK, SLAB_LIGHT, UP_CURB, UP_WALL, outline, slab
from works import HIGH, LOW, road_piece

TAU = math.tau
GAP = 14.0  # how far the two lengths of the main stand off each other
SPRUNG = {-1: (-1.0, -1.0), 1: (3.5, 5.5)}  # how far the open end of either lies toward the viewer and down
MISSING = (0.20, 1.35)  # which part of the left length's collar is gone, the ways round it
CONCRETE = ("aaa294", "b7afa0", "978f82")
GRANITE = "a9a49b"
PAVING, PAVING_LIGHT, PAVING_DARK = "ae9274", "b89b7b", "a08467"  # a pedestrian street's
COLLAR = "b98660"
RUST, RUST_LIGHT, RUST_DARK, LIME, INSIDE, BROKEN = "8c573f", "a06a4b", "6f4335", "a8937a", "2a1c1a", "c98f68"
WET = {"sand": "8f744f", "sand light": "a5875d", "earth": "6b4f39", "earth light": "7d5f46", "earth dark": "4f3a2c", "gravel": "74706b", "black": "241a18"}
STONES = ("85827e", "9c9993", "6c6a69", "a08f73")
CABLES = ("d9642f", "2d2b30", "3f6fa8", "2d2b30")


def lattice(k, seed):
    n = (np.asarray(k).astype(np.int64) * 374761393 + seed * 668265263) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((n ^ (n >> 16)) & 0xFFFF) / 32767.5 - 1.0


def noise(x, y, seed=0, wrap=0):
    """Smooth noise from about -1 to 1. With `wrap` it comes round again after so many steps of y."""
    x, y = np.asarray(x, float), np.asarray(y, float)
    x0, y0 = np.floor(x), np.floor(y)
    fx, fy = x - x0, y - y0
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)

    def at(i, j):
        return lattice(i + 7919 * (np.mod(j, wrap) if wrap else j), seed)

    low = at(x0, y0) * (1 - fx) + at(x0 + 1, y0) * fx
    high = at(x0, y0 + 1) * (1 - fx) + at(x0 + 1, y0 + 1) * fx
    return low * (1 - fy) + high * fy


@dataclass(frozen=True)
class Hole:
    up: bool  # in a street running up, else in one running left to right
    middle: tuple  # of the hole on the street
    half: tuple  # its size along the main and across it
    turn: float  # how the main lies, from the way across the picture
    burst: float  # where along the main it broke
    main: float  # where the main lies across the hole
    rows: tuple  # where the two rows of barricades stand along the street
    seed: int = 4
    paved: bool = False  # a pedestrian street: paved from wall to wall, with no road and no curb

    @property
    def wall(self):
        return (UP_WALL if self.up else ACROSS_WALL) - 1.5

    @property
    def curb(self):
        return UP_CURB if self.up else ACROSS_CURB

    def at(self, t, s, z=0.0):
        x, y = turned((t, s), self.turn)
        return self.middle[0] + x, self.middle[1] + y, z

    def back(self, x, y):
        c, d = math.cos(self.turn), math.sin(self.turn)
        x, y = x - self.middle[0], y - self.middle[1]
        return x * c + y * d, y * c - x * d

    def off_the_road(self, a):
        """How far past the curb the rim lies in the direction `a`; below 0 it is on the road."""
        if self.paved:
            return 1.0
        r = float(self.rim(a))
        x, y, _z = self.at(r * math.cos(a), r * math.sin(a))
        return abs(x if self.up else y) - self.curb

    def rough(self, a, count, seed):
        return noise(seed * 0.37, np.mod(np.asarray(a, float), TAU) / TAU * count, seed + self.seed, count)

    def rim(self, a):
        """How far from the middle the ground breaks off in the direction `a`: in sheets, so with corners."""
        a = np.asarray(a, float)
        far = (np.abs(np.cos(a) / self.half[0]) ** 2.3 + np.abs(np.sin(a) / self.half[1]) ** 2.3) ** (-1 / 2.3)
        return far * (1 + 0.10 * self.rough(a, 9, 1) + 0.075 * self.rough(a, 23, 2) + 0.025 * self.rough(a, 71, 3))

    def share(self, t, s):
        """How far out a point lies: 0 in the middle, 1 at the rim."""
        return np.hypot(t, s) / self.rim(np.arctan2(s, t))

    def deep(self, t):
        """The floor along the main: it falls a little toward both ends, where the water runs off."""
        return 32.0 + 3.0 * np.clip(np.abs(np.asarray(t, float)) / self.half[0], 0, 1.4)

    def height(self, t, s):
        """How high the washed-out ground lies there. Its walls are scalloped and stand back under the road, most of all where the main goes
        into the earth: there the water washed on along it."""
        t, s = np.asarray(t, float), np.asarray(s, float)
        a = np.arctan2(s, t)
        bay = 1.0 - 2.0 * np.abs(np.sin(6.5 * a + 0.8 * self.rough(a, 7, 31))) ** 0.7
        mouth = np.exp(-(((s - self.main) / 15.0) ** 4)) * np.clip(np.abs(np.cos(a)) * 1.6 - 0.6, 0, 1)
        out = np.hypot(t, s) / (self.rim(a) + 7.0 - 6.0 * bay * (1 - mouth) + 26.0 * mouth + 2.0 * noise(t / 5.0, s / 5.0, 33))
        steep = 4.4 + 1.6 * self.rough(a, 11, 35)
        deep = self.deep(t) + 5.0 * np.exp(-(((t - self.burst) / 36.0) ** 2) - ((s - self.main + 48.0) / 22.0) ** 2)
        fans = sum(high * np.clip(1 - np.hypot(t - p, s - q) / wide, 0, 1) ** 1.3 for p, q, high, wide in self.fans())
        return np.minimum(-7.0, -7.0 - (deep - 7.0) * (1 - np.clip(out, 0, 1.0) ** steep) + fans + 0.7 * noise(t / 5.0, s / 5.0, 37))

    def fans(self):
        """Sand and gravel that came down the walls: where, how high and how wide."""
        a, b = self.half
        return ((-0.62 * a, -0.30 * b, 12.0, 27.0), (0.60 * a, -0.34 * b, 10.0, 24.0), (0.30 * a, 0.72 * b, 13.0, 26.0), (-0.36 * a, 0.70 * b, 11.0, 24.0))

    @property
    def axis(self):
        return -float(self.deep(self.burst)) + 13.0  # the main's middle


ACROSS = Hole(False, (0.0, 18.0), (76.0, 74.0), 0.07, 6.0, 30.0, (-104.0, 104.0))
UP = Hole(True, (12.0, 2.0), (68.0, 75.0), -0.09, -6.0, 31.0, (-120.0, 90.0), 11)
PAVED_ACROSS = Hole(False, (0.0, 6.0), (74.0, 72.0), 0.05, 8.0, 29.0, (-104.0, 104.0), 23, True)
PAVED_UP = Hole(True, (-6.0, 2.0), (70.0, 74.0), -0.06, 4.0, 30.0, (-120.0, 90.0), 37, True)


def around(scene, hole):
    """The street the hole is in, which throws light back and is not in the picture."""
    turns = [TAU * k / 360 for k in range(360)]
    radii = [*(float(hole.rim(a)) for a in turns), *(420.0 for _ in turns)]
    points = [hole.at(r * math.cos(a), r * math.sin(a)) for r, a in zip(radii, [*turns, *turns], strict=True)]
    scene.thing(0, 9)
    scene.add(points, [(k, 360 + k, 360 + (k + 1) % 360, (k + 1) % 360) for k in range(360)], "a39788", kind="ground")


def edge(scene, hole, chance):
    """The street broken off round the hole. The asphalt stands out over it like a shelf in places and sags, and has broken off in others,
    so that the pale concrete under it shows; the sidewalk's slabs lie on a thinner bed."""
    fine = [TAU * k / 1440 for k in range(1441)]
    beyond = [hole.off_the_road(a) > 0 for a in fine]
    curbs = [fine[k] for k in range(1440) if beyond[k] != beyond[k + 1]]
    marks, a = [], 0.0
    while a < TAU - 0.02:
        stop = next((v for v in [*curbs, TAU] if v > a + 0.01), TAU)
        step = min(chance.uniform(0.15, 0.36), stop - a)
        step = stop - a if stop - a - step < 0.09 else step
        marks.append((a, a + step))
        a += step
    for first, last in marks:
        road, shelf = hole.off_the_road((first + last) / 2) <= 0, chance.random() < 0.45
        shelf = shelf and all(abs(math.remainder((first + last) / 2 - math.radians(p.way), TAU)) > 0.3 for p in FALLEN[hole.up, hole.paved] if p.kind == "lined")
        turns = np.linspace(first, last, max(3, round((last - first) * 24)))

        def lip(least, most, low, high, color, line, sag=0.0, turns=turns):
            rim = hole.rim(turns)
            inner = [(r - chance.uniform(least, most), a) for r, a in zip(rim, turns, strict=True)]
            ring = [(r + 0.7, a) for r, a in zip(rim, turns, strict=True)] + inner[::-1]
            sags = [0.0] * len(rim) + [sag * chance.uniform(0.7, 1.1) for _ in inner]
            n = len(ring)
            points = [hole.at(r * math.cos(a), r * math.sin(a), z - d) for z in (low, high) for (r, a), d in zip(ring, sags, strict=True)]
            scene.thing(*line)
            scene.add(points, [tuple(range(n))[::-1], tuple(range(n, 2 * n)), *((k, (k + 1) % n, n + (k + 1) % n, n + k) for k in range(n))], color)

        if road:
            top = chance.choice((ASPHALT, ASPHALT_LIGHT, blend(ASPHALT, ASPHALT_LIGHT, 0.5)))
            lip(*((9, 15) if shelf else (0.4, 3.0)), -4.4, 0.5, top, (3 if shelf else 2, 1), chance.uniform(1.5, 5.0) if shelf else 0.0)
            lip(*((3, 7) if shelf else (4.0, 9.5)), -11.5, -4.6 - (3 if shelf else 0), chance.choice(CONCRETE), (2.2, 1))
        else:
            lip(*((6, 11) if shelf else (0.3, 2.5)), -3.8, 0.5, chance.choice((PAVING, PAVING_LIGHT, PAVING_DARK) if hole.paved else (SLAB, SLAB_LIGHT, SLAB_DARK)), (2.2, 1), chance.uniform(0.5, 2.5) if shelf else 0.0)
            lip(2.5, 6.5, -8.5, -3.9 - (2 if shelf else 0), chance.choice(CONCRETE), (2, 1))
    for a in curbs:  # the curb's stones, broken off with the rest
        r = float(hole.rim(a))
        x, y, _z = hole.at(r * math.cos(a), r * math.sin(a))
        reach = math.copysign(chance.uniform(5, 10), (hole.middle[1] - y) if hole.up else (hole.middle[0] - x))
        off = math.copysign(1.0, x if hole.up else y)
        near, far = off * hole.curb, off * (hole.curb + 7)
        scene.thing(2.2, 1.2)
        if hole.up:
            scene.box((near, y - reach * 0.2, -13.0), (far, y + reach, 1.4), GRANITE, 0.6)
        else:
            scene.box((x - reach * 0.2, near, -13.0), (x + reach, far, 1.4), GRANITE, 0.6)


def ground(scene, hole, chance):
    """The washed-out walls and floor: a band of sand on top, wet earth cut by runnels, and what came down spread out at the foot."""
    wide = max(hole.half) * 1.2 + 30.0
    line = np.arange(-wide, wide + 1.0, 2.0)
    t, s = np.meshgrid(line, line)
    z = hole.height(t, s)
    a, r = np.arctan2(s, t), np.hypot(t, s)
    run = hole.rough(a + 0.02 * np.sin(z / 4.0), 92, 41) + 0.4 * noise(t / 2.6, s / 2.6, 42)
    low = np.clip((z + hole.deep(t)) / 25.0, 0, 1)  # 0 on the floor
    slope = np.hypot(*np.gradient(z, 2.0, 2.0))
    patch = noise(t / 17.0, s / 13.0, 43) + 0.5 * noise(t / 6.0, s / 6.0, 44)
    tone = np.full(t.shape, "earth", dtype=object)
    tone[low > 0.60] = "earth light"
    tone[(low > 0.80) & (run > -0.5)] = "sand"
    tone[(run < -0.34) & (low < 0.95)] = "earth dark"
    tone[(run > 0.60) & (low > 0.2)] = "earth light"
    level = slope < 0.62
    tone[level] = "sand"
    tone[level & (patch > 0.28)] = "gravel"
    tone[level & (patch < -0.5)] = "sand light"
    tone[(np.abs(s - hole.main) < 22) & (r > hole.rim(a) - 3) & (np.abs(np.cos(a)) > 0.6)] = "black"  # where the water washes on along the main
    n, faces = len(line), {}
    for j in range(n - 1):
        for i in range(n - 1):
            if r[j, i] < hole.rim(a[j, i]) + 32.0:
                faces.setdefault(tone[j, i], []).append((j * n + i, j * n + i + 1, (j + 1) * n + i + 1, (j + 1) * n + i))
    points = [hole.at(*p) for p in zip(t.ravel(), s.ravel(), z.ravel(), strict=True)]
    scene.thing(0, 0.8)
    for name, sides in faces.items():
        scene.add(points, sides, WET[name], True)
    for _ in range(560):  # stones in the walls, and more of them washed out at the foot
        a, share = chance.uniform(0, TAU), chance.uniform(0.0, 0.97) ** 0.5
        t, s = (share * float(hole.rim(a)) * f for f in (math.cos(a), math.sin(a)))
        high = float(hole.height(t, s))
        foot = high < -float(hole.deep(t)) + 9
        if foot or chance.random() < 0.6:
            scene.thing(0.8, 0.5)
            size = chance.uniform(0.8, 2.2) * (1.25 if foot else 1.0)
            rock(scene, hole.at(t, s, high + size * 0.15), size, chance.choice(STONES), chance)


def on_length(hole, way, u, a, out):
    """A place on one of the two lengths of the main: `way` -1 is the length on the left and 1 the one on the right, `u` how far from its open
    end, `a` the way round it, 0 toward the viewer and counted up over the top, `out` from its middle. Each lies askew to its open end."""
    aside, down = SPRUNG[way]
    k = max(0.0, 1.0 - max(u, -GAP) / 80.0)
    return hole.at(hole.burst + way * (GAP / 2 + u), hole.main - aside * k - out * math.cos(a), hole.axis - down * k + out * math.sin(a))


def collar(scene, hole, way, low, high, parts, color, r=9.5, wide=5.0):
    """A flange, the collar cast on the end of a length, from `low` to `high` along it. `parts` are the pieces of it that are left, each from one
    way round to another; where one ends the iron is broken."""
    for first, last in parts:
        turns, whole = np.linspace(first, last, max(3, round((last - first) * 9))), last - first > TAU - 0.01
        n, points = len(turns), []
        for u, out in ((low, r - 1.0), (low, r + wide), (high, r + wide), (high, r - 1.0)):
            for k, a in enumerate(turns):
                ragged = 0.0 if whole or 0 < k < n - 1 else 0.10 * math.sin(3.0 * u + out)
                points.append(on_length(hole, way, u, a + ragged, out))
        scene.thing(3.0, 2.2)
        scene.add(points, [(j * n + k, j * n + k + 1, (j + 1) % 4 * n + k + 1, (j + 1) % 4 * n + k) for j in range(4) for k in range(n - 1)], color)
        if not whole:
            scene.add(points, [(0, n, 2 * n, 3 * n), (n - 1, 2 * n - 1, 3 * n - 1, 4 * n - 1)], BROKEN)


def broken_main(scene, hole, chance, r=9.5):
    """The old cast-iron main, bared as far as the hole goes. It came apart where two of its lengths meet: they stand off each other and out of
    line, a piece of the one collar is gone, most bolts are sheared and the gasket hangs out."""
    long, sides = hole.half[0] * 1.2 + 34.0, 48
    turns = [TAU * k / sides for k in range(sides)]
    for way in (-1, 1):
        us = [0.0, *np.arange(1.5, long, 4.0)]
        for out, color, line in ((r, RUST, (3.5, 1.5)), (r - 1.9, INSIDE, (0, 0))):
            points = [on_length(hole, way, u, a, out) for u in us for a in turns]
            scene.thing(*line)
            scene.add(points, [(i * sides + k, i * sides + (k + 1) % sides, (i + 1) * sides + (k + 1) % sides, (i + 1) * sides + k)
                               for i in range(len(us) - 1) for k in range(sides)], color, True)  # fmt: skip
        scene.thing(1.2, 1)  # the iron's own thickness at the open end
        scene.add([on_length(hole, way, 0.0, a, out) for out in (r, r - 1.9) for a in turns],
                  [(k, (k + 1) % sides, sides + (k + 1) % sides, sides + k) for k in range(sides)], BROKEN)  # fmt: skip
        for _ in range(22):  # rust and lime in flakes
            u, a, far, wide = chance.uniform(14 if way > 0 else 40, long - 8), chance.uniform(0.2, 2.8), chance.uniform(3, 9), chance.uniform(0.14, 0.36)
            flake = [on_length(hole, way, u + math.cos(w) * far * chance.uniform(0.7, 1.1), a + math.sin(w) * wide * chance.uniform(0.7, 1.1), r + 0.2)
                     for w in (TAU * k / 9 for k in range(9))]  # fmt: skip
            scene.thing(0, 0)
            scene.add([on_length(hole, way, u, a, r + 0.35), *flake], [(0, 1 + k, 1 + (k + 1) % 9) for k in range(9)], chance.choice((RUST_LIGHT, RUST_DARK, RUST_DARK, LIME)))
    collar(scene, hole, 1, 0.0, 3.4, ((0.0, TAU),), COLLAR)
    collar(scene, hole, -1, 0.0, 3.4, ((MISSING[1], TAU + MISSING[0] - 0.75), (TAU + MISSING[0] - 0.68, TAU + MISSING[0])), COLLAR)
    for way in (-1, 1):
        for k in range(12):
            a = TAU * (k + 0.5) / 12
            if way < 0 and MISSING[0] - 0.12 < a < MISSING[1] + 0.12:
                continue
            scene.thing(0.6, 0.4)  # the nut behind, and what the bolt left in front
            scene.tube([on_length(hole, way, 3.2, a, r + 3.0), on_length(hole, way, 5.6, a, r + 3.0)], 1.5, "9a7560", 6)
            stub = chance.uniform(0.6, 2.8)
            scene.tube([on_length(hole, way, 0.4, a, r + 3.0), on_length(hole, way, -stub, a, r + 3.0)], 0.8, BROKEN, 7)
    # The gasket: still held behind, over the top of the length on the right and hanging down before it.
    scene.thing(1.4, 0.8)
    path = [on_length(hole, 1, -1.4, 2.7 - 0.19 * k, r + 1.6 + 0.10 * k) for k in range(13)]
    x, y, z = path[-1]
    path += [(x + 0.8 * k + 0.12 * k * k, y - 1.1 * k, z - 1.9 * k + 0.06 * k * k) for k in range(1, 6)]
    scene.tube(path, 1.15, "2a2226", 8)
    # A joint that held, farther along, as this one was.
    for low, high, color in ((58.0, 61.4, RUST_DARK), (62.2, 65.6, RUST)):
        collar(scene, hole, -1, low, high, ((0.0, TAU),), color, wide=3.6)
    for k in range(12):
        a = TAU * (k + 0.5) / 12
        scene.thing(0.6, 0.4)
        scene.tube([on_length(hole, -1, 56.4, a, r + 2.0), on_length(hole, -1, 67.2, a, r + 2.0)], 0.9, "9a7560", 6)
    # The piece of the collar that flew off lies on the floor.
    at, turn, points = (hole.burst + 34.0, hole.main - 34.0), 0.6, []
    foot = float(hole.height(*at)) + 4.5
    for u, out in ((0.0, r - 1.0), (0.0, r + 4.2), (3.4, r + 4.2), (3.4, r - 1.0)):
        for a in np.linspace(-0.75, 0.75, 9):
            p, q = turned((out * math.sin(a) * 1.15, out * math.cos(a) * 1.15 - r), turn)
            points.append(hole.at(at[0] + p, at[1] + q, foot + u + 0.35 * p))
    faces = [(j * 9 + k, j * 9 + k + 1, (j + 1) % 4 * 9 + k + 1, (j + 1) % 4 * 9 + k) for j in range(4) for k in range(8)]
    scene.thing(3, 1.4)
    scene.add(points, faces, RUST_LIGHT)
    scene.add(points, [(0, 9, 18, 27), (8, 17, 26, 35)], BROKEN)


def hanging(scene, hole, chance):
    """Cables and conduits that lay in the ground behind the main: some still reach across and hang through, the others are torn off."""
    far = hole.half[0] * 1.15 + 6.0
    for k, color in enumerate(CABLES):
        sag, points = 6.0 + 2.6 * ((k * 3) % 4), []
        for i in range(61):
            u = i / 60
            points.append((-far + 2 * far * u, hole.main + 17.0 + 2.9 * k + float(4.0 * noise(u * 4.0, k + 0.5, 51)), -9.5 - k % 2 - sag * 4 * u * (1 - u)))
        if k in (1, 2):  # torn off, its end hanging down
            points = points[:24] if k == 1 else points[41:][::-1]
            t0 = points[-9][0]
            points = [*points[:-9], *((t0 + (t - t0) * (1 - 0.09 * n), s - 0.5 * n, z - 0.36 * n * n) for n, (t, s, z) in enumerate(points[-9:]))]
        scene.thing(1.2, 0.8)
        scene.tube([hole.at(*p) for p in points], 1.4, color, 8)
    for middle, count in ((1.95, 6), (1.18, 4)):
        for k in range(count):
            row, n = divmod(k, 3)
            r = float(hole.rim(middle))
            t, back = r * math.cos(middle) + (n - 1 + row * 0.5) * 4.0, r * math.sin(middle)
            reach, drop, high = chance.uniform(12, 24), chance.uniform(2, 8), -11.5 - row * 3.4
            path = [(t, back + 8, high + 0.5), (t + 0.4, back - reach * 0.6, high), (t + chance.uniform(-3, 3), back - reach, high - drop)]
            scene.thing(1.3, 0.8)
            scene.tube([hole.at(*p) for p in path], 1.8, ("dcdad2", "b9bab6")[k % 2], 12)
            if k % 2 == 0:
                a, b, c = path[-1]
                drift = chance.uniform(-8, 8)
                scene.thing(0.8, 0.5)
                scene.tube([hole.at(a + drift * u * u, b - 9 * u**0.5, c - 15 * u**1.6) for u in (0, 0.15, 0.3, 0.5, 0.7, 0.85, 1.0)], 0.8, "2d2b30", 7)


@dataclass(frozen=True)
class Fallen:
    """A piece of the street that slid in: the direction from the middle of the hole and how far out its own middle is, half its sides (the
    first the way it slopes), how it lies from that way and how far it is tipped, its high side to the rim, `lift` over the floor."""

    kind: str  # "road", "lined" (with a length of the yellow line), "slab", "curb"
    way: float  # degrees
    share: float
    half: tuple
    turn: float
    lean: float
    lift: float = 0.0


def fallen_in(scene, hole, chance, pieces):
    for piece in pieces:
        a = math.radians(piece.way)
        r, toward = piece.share * float(hole.rim(a)), a + hole.turn
        inner = max(r - piece.half[0] * math.cos(piece.lean), 0.0)
        foot = float(hole.height(inner * math.cos(a), inner * math.sin(a))) + 0.5 + piece.lift
        at = hole.at(r * math.cos(a), r * math.sin(a))[:2]
        if piece.kind in ("road", "lined"):
            road_piece(scene, chance, at, piece.half, toward + piece.turn, piece.lean, toward, foot, piece.kind == "lined")
        elif piece.kind == "slab":
            slab(scene, chance, at, piece.half, toward + piece.turn, piece.lean, toward, chance.choice((PAVING, PAVING_LIGHT) if hole.paved else (SLAB, SLAB_LIGHT)), foot=foot, broken=0.35)
        else:
            slab(scene, chance, at, piece.half, toward + piece.turn, piece.lean, toward, GRANITE, thick=6.0, foot=foot)


FALLEN = {
    (False, False): (
        Fallen("lined", 191.0, 0.83, (20.0, 15.0), -0.26, 0.80, 2.0),
        Fallen("lined", 341.0, 0.88, (15.0, 17.0), 0.10, 0.52, 9.0),
        Fallen("road", 226.0, 0.90, (13.0, 15.0), 0.25, 0.60),
        Fallen("road", 306.0, 0.86, (13.0, 15.0), -0.30, 0.80),
        Fallen("road", 36.0, 0.84, (14.0, 16.0), 0.30, 0.80, 2.0),
        Fallen("curb", 66.0, 0.83, (14.0, 3.5), 0.5, 0.80, 2.0),
        Fallen("slab", 110.0, 0.80, (12.0, 13.0), 0.45, 0.62, 5.0),
        Fallen("slab", 143.0, 0.84, (12.0, 14.0), 0.25, 0.80, 2.0),
    ),
    (True, False): (
        Fallen("lined", 101.0, 0.80, (16.0, 16.0), -0.10, 0.62, 3.0),
        Fallen("lined", 258.0, 0.83, (19.0, 16.0), 0.30, 0.80, 2.0),
        Fallen("road", 140.0, 0.85, (17.0, 17.0), 0.30, 0.72, 1.0),
        Fallen("road", 208.0, 0.84, (17.0, 15.0), -0.25, 0.66),
        Fallen("road", 312.0, 0.82, (15.0, 16.0), 0.25, 0.70),
        Fallen("curb", 38.0, 0.80, (14.0, 3.5), 0.6, 0.70, 2.0),
        Fallen("slab", 18.0, 0.88, (12.0, 13.0), -0.2, 0.90, 9.0),
        Fallen("slab", 340.0, 0.84, (12.0, 13.0), 0.2, 0.75),
    ),
    (False, True): (
        Fallen("slab", 196.0, 0.84, (17.0, 14.0), -0.15, 0.80, 2.0),
        Fallen("slab", 222.0, 0.86, (12.0, 13.0), 0.40, 0.65),
        Fallen("slab", 316.0, 0.86, (14.0, 15.0), 0.25, 0.60, 3.0),
        Fallen("slab", 344.0, 0.86, (13.0, 12.0), -0.35, 0.85, 3.0),
        Fallen("slab", 48.0, 0.82, (13.0, 14.0), 0.45, 0.70, 4.0),
        Fallen("slab", 104.0, 0.80, (12.0, 13.0), 0.50, 0.62, 5.0),
        Fallen("slab", 146.0, 0.84, (12.0, 14.0), -0.30, 0.80, 2.0),
    ),
    (True, True): (
        Fallen("slab", 78.0, 0.80, (15.0, 14.0), 0.35, 0.62, 4.0),
        Fallen("slab", 130.0, 0.84, (13.0, 13.0), -0.40, 0.75, 3.0),
        Fallen("slab", 200.0, 0.85, (15.0, 14.0), 0.20, 0.70, 2.0),
        Fallen("slab", 234.0, 0.84, (12.0, 13.0), -0.35, 0.60),
        Fallen("slab", 318.0, 0.84, (13.0, 14.0), 0.40, 0.66, 2.0),
        Fallen("slab", 346.0, 0.85, (13.0, 12.0), -0.20, 0.85, 3.0),
    ),
}


def barred(scene, hole, sides):
    """The safety barriers that shut the street, the closed road's own barricades: a straight row on either side of the hole from house wall
    to house wall, the higher ones on the road, each with its lamps."""
    few, many = (1, 2) if hole.up else (2, 4)
    parts = ((-hole.wall, -hole.curb - 1, few, LOW, 2), (-hole.curb + 1, hole.curb - 1, many, HIGH, 3), (hole.curb + 1, hole.wall, few, LOW, 2))
    for row in (hole.rows[side] for side in sides):
        for low, high, count, tall, boards in parts:
            long = (high - low) / count
            for k in range(count):
                a, b = low + k * long + 0.8, low + (k + 1) * long - 0.8
                ends = ((a, row), (b, row)) if hole.up else ((row, a), (row, b))
                barricade(scene, *ends, tall, (0.1, 0.9), boards)


def still(scene, hole, rows=(0, 1)):
    """Everything that does not move."""
    chance = random.Random(hole.seed)
    around(scene, hole)
    ground(scene, hole, chance)
    edge(scene, hole, chance)
    broken_main(scene, hole, chance)
    hanging(scene, hole, chance)
    fallen_in(scene, hole, chance, FALLEN[hole.up, hole.paved])
    barred(scene, hole, rows)


THINGS = {"washout_across": ACROSS, "washout_up": UP, "washout_paved_across": PAVED_ACROSS, "washout_paved_up": PAVED_UP}
