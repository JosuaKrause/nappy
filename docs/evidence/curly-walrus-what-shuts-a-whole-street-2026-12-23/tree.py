"""The tree that fell across the street: an old linden, the street's own kind (`street_linden` of `trees.py` in
`sandy-penguin-the-streets-furniture-2026-12-19`: its bark, its leaves and the way its crown is made of heaps), torn out of its pit with
its roots, the slabs over them heaved up, its crown on the far sidewalk against the house.

It is built along its own trunk: `u` from the roots to the top, `v` to the side, z up. `Lie` says where that lies on the street."""

import math
import random
from dataclasses import dataclass

from street import (
    ACROSS_CURB, ACROSS_WALL, EARTH, EARTH_DARK, EARTH_LIGHT, S, SLAB, SLAB_DARK, SLAB_LIGHT, UP_CURB, UP_WALL, beam, blend, crumbs, on_the_street_across, on_the_street_up, rock, slab, turned,
)  # fmt: skip
from pieces import C as COS
from pieces import flat
from trees import BARK, BARK_DARK, BARK_LIGHT, IRON, IRON_LIGHT, LINDEN, clump, heads, leaves, limbs, shaded, street_linden, trunk, tuft

ROOT, ROOT_LIGHT, WOOD, WOOD_LIGHT = "8a6a4c", "a5835f", "d2ad78", "e6c995"
PLATE = 31.0  # half as wide as the plate of roots


@dataclass(frozen=True)
class Lie:
    foot: tuple  # where the plate of roots stands on its edge
    way: float  # the way the tree fell
    fork: float  # from the plate to where the trunk parts
    long: float  # from the plate to the last leaves
    wide: float  # half as wide as the crown

    def at(self, u, v, z):
        x, y = turned((u, v), self.way)
        return self.foot[0] + x, self.foot[1] + y, z


UP = Lie((-88.0, -14.0), math.radians(10.0), 86.0, 233.0, 54.0)
# From the upper sidewalk toward the lower one, its roots before the house it stood at.
DOWN = Lie((-44.0, 92.0), math.radians(-71.0), 112.0, 292.0, 58.0)
ACROSS = Lie((-52.0, -94.0), math.radians(64.0), 128.0, 310.0, 58.0)


def high(lie, u):
    """How high the middle of the trunk is: held up by the plate at one end, by its limbs at the other."""
    return 21.0 - 8.0 * min(u / lie.fork, 1.0)


def bole(scene, lie):
    """The trunk, thick where the roots leave it, with ridges in its bark."""
    chance, sides, steps = random.Random(13), 18, 14
    scene.thing(5, 2)

    def thick(t, a):
        u = t * lie.fork
        return (7.6 - 1.9 * t) * (1 - 0.35 * max(0.0, t - 0.88) / 0.12) * (1 + 0.95 * max(0.0, 1 - u / 17.0) ** 1.5 * (0.8 + 0.45 * math.cos(5 * a + 0.6)))

    points = []
    for k in range(steps + 1):
        t = k / steps
        for i in range(sides):
            a, bend = math.tau * i / sides, 2.5 * math.sin(math.pi * t)
            points.append(lie.at(t * lie.fork, bend + thick(t, a) * math.cos(a), high(lie, t * lie.fork) + thick(t, a) * math.sin(a)))
    scene._skin(points, steps + 1, sides, BARK, True, "solid", [steps])
    scene.thing(0, 0)
    for _ in range(int(lie.fork * 1.15)):
        a, low = chance.uniform(-0.5, math.pi + 0.5), chance.uniform(0.02, 0.93)
        path = [(low + d * chance.uniform(0.8, 1.2) / lie.fork) for d in (0.0, 3.0, 7.0)]
        tube = [lie.at(t * lie.fork, 2.5 * math.sin(math.pi * t) + thick(t, a) * math.cos(a), high(lie, t * lie.fork) + thick(t, a) * math.sin(a))
                for t in path if t < 1.0]  # fmt: skip
        if len(tube) > 1:
            scene.tube(tube, 0.42, BARK_LIGHT if chance.random() < 0.5 else BARK_DARK, 5)


def plate(scene, lie):
    """The roots, standing on edge with the earth between them, torn face away from the crown."""
    chance = random.Random(5)
    around, rings = 40, 7
    waves = [(k, chance.uniform(0, math.tau), chance.uniform(0.03, 0.07)) for k in (2, 3, 5, 8)]

    def rim(a):
        return PLATE * (1 + sum(w * math.sin(k * a + p) for k, p, w in waves)) * (0.90 if math.sin(a) < -0.3 else 1.0)

    def spot(share, a, out):
        """A point of the plate, `share` of the way from the middle to its rim. It leans back a little over the hole."""
        r = rim(a) * share
        z = 20.0 + r * math.sin(a)
        return lie.at(out - (z - 20.0) * 0.16, r * math.cos(a), z)

    for front in (True, False):
        scene.thing(4.5, 1)
        points = []
        for j in range(rings + 1):
            share = j / rings
            for i in range(around):
                a = math.tau * i / around
                bulge = (13.0 if front else 7.0) * (1 - share**2.2)
                out = (-3.5 - bulge) if front else (3.0 + bulge)
                points.append(spot(share, a, (out + chance.uniform(-1.3, 1.3)) if 0 < j else out))
        faces = [(j * around + i, j * around + (i + 1) % around, (j + 1) * around + (i + 1) % around, (j + 1) * around + i)
                 for j in range(rings) for i in range(around)]  # fmt: skip
        scene.add(points, faces, EARTH if front else EARTH_DARK)
    edge = [spot(1.0, math.tau * i / around, out) for out in (-3.5, 3.0) for i in range(around)]
    scene.add(edge, [(i, (i + 1) % around, around + (i + 1) % around, around + i) for i in range(around)], EARTH_DARK)
    for _ in range(90):
        a, share, size = chance.uniform(0, math.tau), chance.random() ** 0.5 * 0.97, chance.uniform(1.0, 2.9)
        out = -3.5 - 13.0 * (1 - share**2.2)
        x, y, z = spot(share, a, out)
        if z > 1:
            scene.thing(0.8, 0.5)
            scene.ball((x, y, z), (size, size, size * 0.85), chance.choice((EARTH_LIGHT, EARTH_LIGHT, EARTH_DARK, blend(EARTH, SLAB, 0.5))),
                       around=7, down=5)  # fmt: skip
    # the roots: each runs out from under the trunk over the torn face and hangs free past the rim, snapped off
    for n in range(14):
        a = math.tau * (n + chance.uniform(-0.25, 0.25)) / 14
        far, thick, wild = chance.uniform(1.12, 1.55), chance.uniform(1.7, 3.9), chance.uniform(-0.34, 0.34)
        path, radii = [], []
        for k in range(9):
            t = k / 8
            share = 0.1 + (far - 0.1) * t
            out = -4.5 - 13.0 * max(0.0, 1 - share**2.2) - 9.0 * max(0.0, share - 0.9)
            x, y, z = spot(share, a + wild * t * t + 0.1 * math.sin(5 * t + n), out)
            path.append((x, y, max(z, 0.8) if share > 0.9 else z))
            radii.append(thick * (1 - 0.78 * t))
        scene.thing(2.2, 1)
        scene.tube(path, radii, chance.choice((ROOT, ROOT, ROOT_LIGHT, BARK)), 8)
        for _ in range(2):  # the fine ones off it
            k = chance.randrange(4, 9)
            x, y, z = path[k]
            u, v, w = chance.uniform(-9, -2), chance.uniform(-9, 9), chance.uniform(-7, 6)
            p, q = turned((u, v), lie.way)
            scene.thing(1, 0.5)
            scene.tube([(x, y, z), (x + p * 0.5, y + q * 0.5, max(z + w * 0.3, 0.5)), (x + p, y + q, max(z + w, 0.5))], [0.7, 0.5, 0.25], ROOT_LIGHT, 5)


def boughs(scene, lie, seed=6):
    """The crown on its side: limbs that run on from the trunk and spread, the lower ones crushed under it, heaps of leaves round their
    ends, and some of them snapped."""
    chance = random.Random(seed)
    span = lie.long - lie.fork
    # the ends of the limbs: how far on, how far to the side, how high, how large the heap is
    tips = [(0.20, -0.66, 0.26, 0.21), (0.22, 0.70, 0.30, 0.21), (0.36, -0.30, 0.62, 0.21), (0.38, 0.36, 0.56, 0.22), (0.44, -0.84, 0.28, 0.22),
            (0.46, 0.86, 0.30, 0.22), (0.56, 0.02, 0.86, 0.24), (0.60, -0.55, 0.62, 0.24), (0.63, 0.56, 0.60, 0.24), (0.72, -0.86, 0.28, 0.22),
            (0.74, 0.88, 0.28, 0.22), (0.80, -0.22, 0.80, 0.24), (0.82, 0.28, 0.74, 0.24), (0.90, -0.58, 0.46, 0.22), (0.92, 0.60, 0.44, 0.22),
            (0.95, 0.02, 0.46, 0.24), (1.0, -0.86, 0.28, 0.22), (1.0, 0.86, 0.28, 0.22), (0.52, -0.45, 0.20, 0.24), (0.52, 0.45, 0.20, 0.24), (0.78, 0.0, 0.25, 0.25)]  # fmt: skip
    tall, made = 62.0, []
    for n, (on, side, up, large) in enumerate(tips):
        r = lie.wide * large * 1.5 * chance.uniform(0.92, 1.08)
        u, v, z = lie.fork + span * on, lie.wide * side * 0.80, max(tall * up, r * 0.62)
        made.append((u, v, z, r, r * 0.95, r * 0.80))
        turn, count = chance.uniform(0, math.tau), chance.randint(4, 6)
        for k in range(count):
            a, share = turn + math.tau * k / count + chance.uniform(-0.4, 0.4), chance.uniform(0.40, 0.66)
            far, q = r * chance.uniform(0.85, 1.2), r * share
            made.append((u + far * math.cos(a), v + far * math.sin(a), max(z + r * chance.uniform(-0.5, 0.55), q * 0.6), q, q * 0.9, q * 0.8))
        # the limb to it
        path, thick = [], 3.9 if n < 8 else 2.7
        start = lie.fork - 13.0 + 4.0 * (n % 3)
        base = high(lie, lie.fork) + (n % 4) - 1.5
        for k in range(10):
            t = k / 9
            path.append(lie.at(start + (u - start) * t**0.85, v * t**1.25, base + (z - base) * t**1.1 + 7.0 * math.sin(math.pi * t) * (0.4 + up)))
        scene.thing(4, 1)
        scene.tube(path, [thick * (1 - t / 9) + 0.6 * t / 9 for t in range(10)], BARK if n % 3 else BARK_DARK, 9)
    last = lie.long - 2.0
    for u, v, z, a, b, c in sorted(made, key=lambda m: m[2]):
        u, v = min(u, last - a), max(min(v, lie.wide - b * 0.8), -lie.wide + b * 0.8)
        x, y, _z = lie.at(u, v, 0)
        colors = shaded(LINDEN, 2 * min(z / tall, 1.0) - 1 + chance.uniform(-0.2, 0.2))
        clump(scene, chance, (x, y, z), (a, b, c), colors, 2.3, 1.0, 0.9)
    # limbs that broke in the fall: one stands up out of the leaves, one is torn half off the trunk, both with their pale wood
    for way, thick in ((((2, 4, 13), (12, 13, 26), (17, 17, 37), (26, 20, 44)), 2.7), (((-30, -1, 13), (-24, -17, 13), (-12, -29, 8), (-3, -33, 7)), 2.9),
                       (((-14, 1, 14), (-6, 18, 15), (6, 28, 9)), 2.3), (((54, -16, 40), (64, -24, 60), (71, -26, 68)), 1.8)):  # fmt: skip
        ends = [lie.at(lie.fork + u, v, z) for u, v, z in way]
        scene.thing(3.5, 1.5)
        scene.tube(ends, [thick * (1 - 0.13 * k) for k in range(len(ends))], BARK, 10)
        snapped(scene, chance, ends[-2], ends[-1], thick * 0.6)
        x, y, z = ends[1]
        for _ in range(2):
            p, q = turned((chance.uniform(6, 15), chance.uniform(-9, 9)), lie.way)
            scene.thing(1.5, 0.5)
            scene.tube([(x, y, z), (x + p * 0.5, y + q * 0.6, z + 3), (x + p, y + q, z + chance.uniform(0, 7))], [1.0, 0.7, 0.3], BARK_DARK, 6)
            if chance.random() < 0.7:
                clump(scene, chance, (x + p, y + q, z + 4), (5.0, 4.4, 3.8), LINDEN, 2.1, 1.0, 0.9)


def snapped(scene, chance, before, end, thick):
    """The torn end of a limb: pale splinters."""
    way = [q - p for p, q in zip(before, end, strict=True)]
    long = math.sqrt(sum(w * w for w in way))
    way = [w / long for w in way]
    scene.thing(1.5, 0.5)
    for k in range(6):
        a = math.tau * k / 6
        side = (math.cos(a) * thick * 0.6, math.sin(a) * thick * 0.6, 0.0)
        far = chance.uniform(2.0, 6.5)
        foot = [e + s - w for e, s, w in zip(end, side, way, strict=True)]
        scene.tube([foot, [f + w * (far + 1) for f, w in zip(foot, way, strict=True)]], [thick * 0.42, 0.15], WOOD_LIGHT if k % 2 else WOOD, 5)


def fallen_leaves(scene, lie, spots, seed=3):
    """Leaves and twigs on the ground, thick by the crown and thinner away from it."""
    chance = random.Random(seed)
    scene.thing(0, 0)
    groups = {}
    middle = lie.fork + (lie.long - lie.fork) * 0.5
    for _ in range(spots):
        a, r = chance.uniform(0, math.tau), 0.86 + abs(chance.gauss(0, 0.34))
        u, v = middle + math.cos(a) * r * (lie.long - lie.fork) * 0.55, math.sin(a) * r * lie.wide * 1.04
        if u > lie.long - 2:
            continue
        x, y, _z = lie.at(u, v, 0)
        points, faces = groups.setdefault(chance.choice(LINDEN), ([], []))
        first = len(points)
        points += tuft(chance, (x, y, 0.35), (chance.uniform(-0.2, 0.2), chance.uniform(-0.2, 0.2), 1.0), chance.uniform(1.2, 2.3))
        faces += [(first + i, first + (i + 1) % 4, first + 4) for i in range(4)]
    for tone, (points, faces) in groups.items():
        scene.add(points, faces, tone)
    for _ in range(11):  # twigs
        u, v, a = chance.uniform(lie.fork * 0.4, lie.long * 0.8), chance.choice((-1, 1)) * lie.wide * chance.uniform(0.95, 1.25), chance.uniform(0, math.tau)
        x, y, _z = lie.at(u, v, 0)
        long = chance.uniform(5, 11)
        scene.thing(1, 0.5)
        scene.tube([(x, y, 0.8), (x + math.cos(a) * long, y + math.sin(a) * long, 1.6), (x + math.cos(a + 0.5) * long * 1.7, y + math.sin(a + 0.5) * long * 1.7, 0.6)],
                   [0.9, 0.7, 0.3], BARK, 6)  # fmt: skip


def torn_ground(scene, inside, box, slabs, seed=9):
    """The hole the roots came out of, earth all round it, and the sidewalk's slabs heaved up on both sides of it to the house wall.
    `slabs` are (x, y, half long, half wide, turn, lean, which way up)."""
    chance = random.Random(seed)
    x0, x1, y0, y1 = box
    mx, my, a, b = (x0 + x1) / 2, (y0 + y1) / 2, (x1 - x0) / 2, (y1 - y0) / 2
    # a bowl of earth that rises to a loose rim
    around, rings = 34, 9
    points = [(mx, my, -15.0)]
    rims = [chance.uniform(0.9, 1.12) for _ in range(around)]
    for j in range(1, rings + 1):
        t = j / rings
        z = -15.0 + 17.0 * (t / 0.72) ** 2 if t < 0.72 else 2.0 + 3.0 * math.sin(math.pi * (t - 0.72) / 0.28) - 2.2 * (t - 0.72) / 0.28
        for i in range(around):
            w, r = math.tau * i / around, t * 1.30 * rims[i]
            points.append((mx + math.cos(w) * a * r, my + math.sin(w) * b * r, max(z + chance.uniform(-1.0, 1.0), -0.2) if t > 0.72 else z + chance.uniform(-1.0, 1.0)))
    faces = [(0, 1 + i, 1 + (i + 1) % around) for i in range(around)]
    faces += [(1 + j * around + i, 1 + (j + 1) * around + i, 1 + (j + 1) * around + (i + 1) % around, 1 + j * around + (i + 1) % around)
              for j in range(rings - 1) for i in range(around)]  # fmt: skip
    scene.thing(2, 1)
    deep = 1 + around * 5
    scene.add(points, [f for f in faces if min(f) > deep], EARTH, True)
    scene.add(points, [f for f in faces if min(f) <= deep and max(f) > around * 3], blend(EARTH, EARTH_DARK, 0.6), True)
    scene.add(points, [f for f in faces if max(f) <= around * 3], blend(EARTH_DARK, "2f2622", 0.45), True)
    for _ in range(60):
        w, t, size = chance.uniform(0, math.tau), chance.uniform(0.1, 1.0), chance.uniform(1.2, 3.4)
        z = -15.0 + 17.0 * (t / 0.72) ** 2 if t < 0.72 else 2.5
        scene.thing(1, 0.6)
        rock(scene, (mx + math.cos(w) * a * t * 1.25, my + math.sin(w) * b * t * 1.25, z + size * 0.2), size, chance.choice((EARTH, EARTH_LIGHT, EARTH_DARK, "5a493c")), chance)
    for x, y, long, wide, turn, lean, toward in slabs:
        slab(scene, chance, (x, y), (long, wide), turn, lean, toward, chance.choice((SLAB, SLAB_LIGHT, blend(SLAB, SLAB_DARK, 0.4))), 4.4, -2.5, chance.choice((0.0, 0.35, 0.5)))
    spots = []
    for _ in range(80):
        w, r = chance.uniform(0, math.tau), 1.0 + abs(chance.gauss(0, 0.3))
        spots.append((mx + math.cos(w) * a * r * 1.1, my + math.sin(w) * b * r * 1.1))
    crumbs(scene, chance, spots, (EARTH, EARTH_LIGHT, EARTH_DARK, SLAB, SLAB_LIGHT), (0.9, 3.2), 1.0, inside)


def grate(scene, at, turn, lean, toward):
    """Half of the pit's iron grate, thrown up on its edge."""
    c, s = math.cos(lean), math.sin(lean)

    def put(p, q):
        p, q = turned((p, q), turn)
        out, side = turned((p, q), -toward)
        x, y = turned((out * c, side), toward)
        return at[0] + x, at[1] + y, max(at[2] + out * s, 0.6)

    scene.thing(2, 1)
    for a, b in (((-6, -15), (6, -15)), ((6, -15), (6, 15)), ((6, 15), (-6, 15)), ((-6, 15), (-6, -15)), *(((-6, q), (6, q)) for q in range(-12, 13, 3))):
        beam(scene, put(*a), put(*b), 1.3, 1.1, IRON_LIGHT if a[0] == -6 else IRON)


def across_an_up_street(scene):
    """On a street running up: its roots on the left sidewalk, its crown on the right one."""
    lie = UP
    box = (-134.0, -92.0, -46.0, 20.0)
    flat(scene, box)
    torn_ground(scene, on_the_street_up, box, (
        (-133, -36, 13, 15, 0.1, 0.75, math.pi), (-131, 2, 14, 16, -0.12, 0.85, math.pi * 0.96), (-130, 34, 14, 14, 0.2, 0.5, math.pi * 1.1),
        (-107, -58, 17, 13, 0.08, 0.55, math.pi / 2), (-108, 39, 17, 13, -0.1, 0.7, -math.pi / 2), (-77, -50, 12, 13, 0.25, 0.42, 2.2),
        (-76, 32, 12, 13, -0.2, 0.45, -2.2),
    ))  # fmt: skip
    grate(scene, (-72.0, -30.0, 6.0), 0.3, 0.7, 2.6)
    fallen(scene, lie, 560)


def across_an_across_street(scene):
    """On a street running across: its roots on the lower sidewalk, torn face to whoever looks, its crown on the upper one."""
    lie = ACROSS
    box = (-104.0, -34.0, -170.0, -104.0)
    flat(scene, box)
    torn_ground(scene, on_the_street_across, box, (
        (-114, -166, 16, 17, 0.1, 0.55, 0.2), (-112, -128, 15, 17, -0.1, 0.85, 0.0), (-26, -160, 15, 17, -0.15, 0.6, math.pi), (-24, -124, 14, 16, 0.12, 0.85, math.pi * 1.04),
        (-86, -176, 15, 12, 0.05, 0.7, math.pi / 2), (-53, -177, 15, 12, -0.08, 0.8, math.pi / 2), (-103, -90, 13, 13, 0.3, 0.5, -0.7), (-12, -94, 12, 12, -0.3, 0.45, 3.8),
    ))  # fmt: skip
    grate(scene, (-15.0, -78.0, 6.0), 0.4, 0.8, 2.6)
    fallen(scene, lie, 560)


def down_an_across_street(scene):
    """On a street running across: its roots on the upper sidewalk, its crown on the lower one and on under the roof."""
    lie = DOWN
    box = (-80.0, -10.0, 100.0, 164.0)
    flat(scene, box)
    torn_ground(scene, on_the_street_across, box, (
        (-91, 158, 16, 16, 0.1, 0.55, 0.2), (-90, 121, 15, 17, -0.1, 0.8, 0.0), (0, 157, 15, 16, -0.15, 0.6, math.pi), (1, 120, 14, 16, 0.12, 0.8, math.pi * 1.04),
        (-62, 172, 15, 11, 0.05, 0.75, -math.pi / 2), (-28, 173, 15, 11, -0.08, 0.65, -math.pi / 2), (-86, 88, 12, 12, 0.3, 0.45, 0.6), (-4, 88, 12, 12, -0.3, 0.45, 2.6),
    ))  # fmt: skip
    grate(scene, (-88.0, 74.0, 6.0), 0.3, 0.8, 0.9)
    fallen(scene, lie, 560)


OLD_PIT = (21.0, 28.0)  # half of it across the picture and up it: the ground the roots tear open


def standing(scene, lie, seed=21):
    """The same tree on the days before: its trunk, its height and its crown those of the one that lies there."""
    a, b = OLD_PIT
    flat(scene, (-a, a, -b, b))
    chance = random.Random(6)
    scene.thing(0, 1)
    scene.box((-a, -b, -3.0), (a, b, -1.4), EARTH_DARK)
    for _ in range(90):
        x, y = chance.uniform(-a + 2, a - 2), chance.uniform(-b + 2, b - 2)
        scene.ball((x, y, -1.3), (1.2, 1.2, 0.6), chance.choice((EARTH, EARTH_DARK, "5a493c")), around=7, down=5)
    for x0, x1, y0, y1 in ((-a, a, -b, -b + 2.4), (-a, a, b - 2.4, b), (-a, -a + 1.7, -b, b), (a - 1.7, a, -b, b)):
        scene.thing(1.2, 1)
        scene.box((x0, y0, -3.0), (x1, y1, 0.35), "9d917e", 0.25)
    for side in (-1, 1):  # the grate, in two halves, open round the trunk
        for k in range(17):
            y = -24.8 + 3.1 * k
            near = math.sqrt(max(0.0, 169.0 - y * y))
            if near < a - 4:
                scene.thing(1, 1)
                scene.box((side * near, y - 0.7, -0.6), (side * (a - 2.4), y + 0.7, 0.4), IRON_LIGHT, 0.15)
    chance = random.Random(seed)
    trunk(scene, lie.fork + 4, 7.6, 5.4, (BARK, BARK_LIGHT, BARK_DARK), seed=13, flare=1.9)
    span, tips = lie.long - lie.fork, []
    for share, wide, count, large in ((0.10, 0.60, 6, 0.27), (0.24, 0.78, 8, 0.27), (0.44, 0.76, 8, 0.28), (0.64, 0.60, 6, 0.28), (0.82, 0.34, 4, 0.28), (0.95, 0.0, 1, 0.25)):
        for k in range(count):
            w = math.tau * (k + 0.5 * (len(tips) % 2)) / count + chance.uniform(-0.2, 0.2)
            tips.append((lie.wide * wide * math.cos(w), lie.wide * wide * 0.8 * math.sin(w), lie.fork + span * share, lie.wide * large * chance.uniform(0.9, 1.1)))
    row = lie.fork * COS
    made = heads(chance, tips, (lie.wide, row, lie.long * COS), (4, 6))
    limbs(scene, (0, 0, lie.fork - 2), made, 13, 3.9, BARK)
    leaves(scene, chance, made, LINDEN, 2.3)


def fallen(scene, lie, count):
    fallen_leaves(scene, lie, count)
    bole(scene, lie)
    boughs(scene, lie)
    plate(scene, lie)


THINGS = {"fallen_tree_down_across": down_an_across_street, "old_tree_across": lambda scene: standing(scene, DOWN),
          "small_tree": street_linden, "fallen_tree_up": across_an_up_street, "fallen_tree_across": across_an_across_street}
assert UP.foot[0] < -UP_CURB < UP_WALL and -ACROSS_WALL < ACROSS.foot[1] < -ACROSS_CURB
assert S < 1
