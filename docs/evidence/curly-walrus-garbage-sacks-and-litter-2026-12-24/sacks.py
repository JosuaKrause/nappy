"""A garbage sack as a model, and sacks heaped on one another. One unit is 4 cm, one pixel across the picture; x runs east, y north, z up.

A sack is a skin round what is in it: it bulges where something hard is inside, its folds run together at the neck, and it is pressed flat
where it stands on the ground or lies against another. `Heap` drops one sack after the other onto those that lie there.
"""

import math
import random

import numpy as np
from mathutils import Euler

TAU = math.tau
AROUND, UP = 112, 64
# The skin's tones: in the shade of a fold, plain, where it mirrors the sky a little, and where it shines.
BLACK = ("24262b", "363941", "5b626d", "a3aeb6")
DARK = ("2c2f2f", "454a4a", "666d6b", "a3aaa6")  # the gray ones
WHITE = ("a9b2b1", "c3cbc9", "d9dfdc", "f0f3f0")
BLUE = ("3f5f77", "547994", "7397ae", "b4cbd6")
EYE, SUN = np.array((0.0, -math.cos(math.radians(40)), math.sin(math.radians(40)))), np.array((0.0, -0.45, 0.89))
# How far from its middle the skin of a full sack stands, by its height: shares of its girth and of its height up to the knot.
BODY = np.array(
    [
        (0.0, 0.0),
        (0.62, 0.0),
        (0.84, 0.04),
        (0.96, 0.14),
        (1.0, 0.3),
        (0.99, 0.48),
        (0.93, 0.64),
        (0.78, 0.79),
        (0.53, 0.91),
        (0.22, 0.985),
        (0.13, 1.0),
    ]
)


def unit(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def waves(chance, a, t, count, slow, quick):
    """Bumps that go round the sack without a seam: a sum of waves with random turns."""
    made = np.zeros_like(a)
    for _ in range(count):
        round_, along = chance.randint(slow, quick), chance.uniform(-1.0, 1.0) * quick * 1.3
        made += np.sin(round_ * a + along * t + chance.uniform(0, TAU))
    return made / math.sqrt(count)


def creases(chance, a, t, count, slow, quick):
    """Sharp folds: the same waves, bent to a ridge where they pass through nothing."""
    made = np.zeros_like(a)
    for _ in range(count):
        round_, along = chance.randint(slow, quick), chance.uniform(-1.0, 1.0) * quick * 1.6
        bend = 0.7 * np.sin(2 * a + 5 * t + chance.uniform(0, TAU))
        made += 1.0 - np.minimum(1.0, 2.2 * np.abs(np.sin(0.5 * (round_ * a + along * t) + bend + chance.uniform(0, TAU))))
    return made / count


class Sack:
    """One sack: `wide` is its girth's half, `high` its height to the knot. `tilt` tips it over toward `turn`, 0 is east."""

    def __init__(self, seed, wide=7.4, high=17.0, tilt=0.0, turn=0.0, tones=BLACK, torn=False, at=(0.0, 0.0), slack=0.0):
        self.seed, self.wide, self.high, self.tilt, self.turn = seed, wide, high, tilt, turn
        self.tones, self.torn, self.slack = tones, torn, slack
        self.way = np.array(Euler((0.0, 0.0, turn)).to_matrix() @ Euler((0.0, tilt, 0.0)).to_matrix())
        self.middle = np.array((at[0], at[1], 0.0))
        self.middle[2] = self.reach(np.array((0.0, 0.0, -1.0))) * 0.94
        self.walls = []  # planes it is pressed against: a point and the way out

    def reach(self, way):
        """How far it reaches from its middle, one way."""
        own = self.way.T @ way
        # A full sack is fuller than an egg.
        x, y, z = (abs(own[k]) * r for k, r in enumerate((self.wide, self.wide, self.high * 0.5)))
        return (x**1.6 + y**1.6 + z**1.6) ** (1 / 1.6) * 0.94

    def skin(self):
        chance = random.Random(self.seed)
        # The rows stand closer together toward the neck.
        t = np.linspace(0.0, 1.0, UP)[:, None] * np.ones((1, AROUND))
        a = np.ones((UP, 1)) * (np.arange(AROUND) * TAU / AROUND)[None, :]
        along = np.linspace(0.0, 1.0, len(BODY))
        r, z = np.interp(t, along, BODY[:, 0]), np.interp(t, along, BODY[:, 1])
        full = np.clip(1.0 - np.abs(z - 0.42) / 0.62, 0.0, 1.0)
        neck = np.clip((z - 0.52) / 0.48, 0.0, 1.0)
        r = r * (1.0 + 0.12 * full * waves(chance, a, 3.0 * z, 5, 1, 3) + 0.035 * full * waves(chance, a, 4.0 * z, 5, 3, 6))
        pleats = np.zeros_like(a)
        for n in (9, 14, 19):
            pleats += np.abs(np.sin(0.5 * n * a + chance.uniform(0, TAU) + 1.4 * np.sin(2 * a + chance.uniform(0, TAU)) * (1 - neck)))
        r = r * (1.0 - 0.30 * neck**1.3 * (1.0 - pleats / 3.0))
        fold = creases(chance, a, 3.0 * z, 5, 2, 7)
        r = r * (1.0 + 0.10 * (0.35 + full) * (fold - 0.35) * (r > 0.3))
        sag = self.slack * (1.0 - z) ** 2 * 0.22
        points = np.dstack([r * (1 + sag) * np.cos(a) * self.wide, r * (1 + sag) * np.sin(a) * self.wide, (z - 0.5) * self.high])
        points[..., 0] += self.slack * self.wide * 0.55 * np.maximum(z - 0.5, 0) ** 1.5 * 2.0
        return points, z, a

    def tuft(self, chance):
        """What stands out over the knot, pleated and torn at its edge."""
        rows, around = 7, 60
        t = np.linspace(0.0, 1.0, rows)[:, None] * np.ones((1, around))
        a = np.ones((rows, 1)) * (np.arange(around) * TAU / around)[None, :]
        ruffle = np.sin(5 * a + chance.uniform(0, TAU)) * 0.6 + np.sin(8 * a + chance.uniform(0, TAU)) * 0.4
        r = self.wide * (0.10 + 0.30 * t**0.8 * (1.0 + 0.65 * ruffle * t))
        z = self.high * 0.5 + self.wide * (0.02 + 0.52 * t + 0.10 * t * np.sin(3 * a + chance.uniform(0, TAU)))
        lean = chance.uniform(0, TAU)
        points = np.dstack([r * np.cos(a) + t * 1.6 * math.cos(lean), r * np.sin(a) + t * 1.6 * math.sin(lean), z])
        points[..., 0] += self.slack * self.wide * 0.55 * 0.5**1.5 * 2.0
        return points

    def placed(self, points, stiff=0.96):
        made = points @ self.way.T + self.middle
        for point, out in self.walls:
            over = np.maximum((made - point) @ out, 0.0)
            made = made - over[..., None] * out * stiff
        under = np.maximum(0.05 - made[..., 2], 0.0)
        # What is pressed down by the ground spreads out on it.
        away = made - self.middle
        away[..., 2] = 0.0
        made = made + unit(away) * (under * 0.22)[..., None]
        made[..., 2] = np.maximum(made[..., 2], 0.05 + 0.06 * under)
        return made

    def build(self, scene, line=3.2, seam=2.2):
        chance = random.Random(self.seed + 1000)
        points, z, a = self.skin()
        points = self.placed(points)
        hole = None
        if self.torn:
            # A tear down its south side, wide in the middle, its edge in rags.
            south = np.angle(np.exp(1j * (a - self.turned_south())))
            half = 0.62 * np.clip(1.0 - ((z - 0.40) / 0.33) ** 2, 0.0, 1.0) ** 0.7
            half = half * (1.0 + 0.28 * np.sin(23 * z + 1.0) + 0.18 * np.sin(41 * z))
            hole = np.abs(south - 0.35 * (z - 0.4)) < half
        scene.thing(line, seam)
        self.dress(scene, points, chance, hole)
        if self.torn:
            self.inside(scene, points)
        self.dress(scene, self.placed(self.tuft(chance), 0.7), chance, None, of_the_tuft=True)

    def turned_south(self):
        """The turn of its own skin that faces the viewer."""
        own = self.way.T @ np.array((0.0, -1.0, 0.0))
        return math.atan2(own[1], own[0])

    def inside(self, scene, points):
        """The dark inside of the sack behind its tear."""
        middle = points.mean(axis=(0, 1))
        shrunk = middle + (points - middle) * 0.93
        shrunk[..., 2] = np.maximum(shrunk[..., 2], 0.2)
        self.faces(scene, shrunk, np.ones((UP - 1, AROUND), dtype=int), ("191a1d", "191a1d"))

    def dress(self, scene, points, chance, hole, of_the_tuft=False):
        rows, around = points.shape[:2]
        beside, above = np.roll(points, -1, 1), points[1:]
        out = unit(np.cross(beside[:-1] - points[:-1], above - points[:-1]))
        # The film lies in flat pieces between its creases, longer up the sack than round it, and each mirrors as a whole.
        t = np.linspace(0, 1, rows)[:-1, None] * np.ones((1, around))
        a = np.ones((rows - 1, 1)) * (np.arange(around) * TAU / around)[None, :]
        near, piece = np.full(t.shape, 1e9), np.zeros(t.shape, dtype=int)
        pieces = 10 if of_the_tuft else 46
        tips = np.array([[chance.gauss(0.0, 0.17) for _ in range(3)] for _ in range(pieces)])
        for k in range(pieces):
            a0, t0, skew = chance.uniform(0, TAU), chance.uniform(0, 1), chance.uniform(-0.35, 0.35)
            side = np.angle(np.exp(1j * (a - a0))) + skew * (t - t0) * 4.0
            far = np.abs(side) * 1.5 + np.abs(t - t0) * 2.4
            piece, near = np.where(far < near, k, piece), np.minimum(far, near)
        facing = unit(out * 0.75 + tips[piece])
        over, beside_it = facing @ unit(EYE + SUN), facing @ unit(EYE + np.array((-0.95, -0.55, 0.1)))
        lit = out @ unit(SUN)
        tone = np.where(lit < 0.12, 0, 1)
        tone = np.where((over > 0.92) | ((beside_it > 0.94) & (lit > 0.0)), 2, tone)
        tone = np.where(over > 0.985, 3, tone)
        if hole is not None:
            tone = np.where(hole[:-1] | hole[1:], -1, tone)
        self.faces(scene, points, tone, self.tones)

    @staticmethod
    def faces(scene, points, tone, tones):
        rows, around = points.shape[:2]
        flat = points.reshape(-1, 3)
        number = np.arange(rows * around).reshape(rows, around)
        for k, code in enumerate(tones):
            where = np.argwhere(tone == k)
            if not len(where):
                continue
            j, i = where[:, 0], where[:, 1]
            i2 = (i + 1) % around
            quads = np.stack([number[j, i], number[j, i2], number[j + 1, i2], number[j + 1, i]], axis=1)
            used, back = np.unique(quads, return_inverse=True)
            scene.add(flat[used].tolist(), back.reshape(quads.shape).tolist(), code)


class Heap:
    """Sacks on one another, in the order they were thrown there."""

    def __init__(self):
        self.sacks = []

    def drop(self, sack, sunk=0.86):
        """Lets a sack down where it is until it lies on the ground or on others, a little sunk into them."""
        low = sack.middle[2]
        for other in self.sacks:
            apart = sack.middle - other.middle
            level = math.hypot(apart[0], apart[1])
            for step in np.arange(0.0, 60.0, 0.25):
                z = low + step
                between = np.array((apart[0], apart[1], z - other.middle[2]))
                far = np.linalg.norm(between)
                way = between / max(far, 1e-6)
                if way[2] < 0.5 and level > 0.62 * (sack.reach(-way) + other.reach(way)):
                    break  # they stand beside one another
                if far >= sunk * (sack.reach(-way) + other.reach(way)):
                    break
            low = max(low, z)
        sack.middle[2] = low
        self.sacks.append(sack)
        return sack

    def press(self):
        """Presses each flat where it meets another: between two of them runs a plane."""
        for n, one in enumerate(self.sacks):
            for other in self.sacks[n + 1 :]:
                between = other.middle - one.middle
                far = np.linalg.norm(between)
                way = between / far
                mine, its = one.reach(way), other.reach(-way)
                if far < 1.12 * (mine + its):
                    at = one.middle + way * far * mine / (mine + its)
                    one.walls.append((at - way * 0.05, way))
                    other.walls.append((at + way * 0.05, -way))

    def build(self, scene):
        self.press()
        for sack in self.sacks:
            sack.build(scene)
