"""The dug-up sidewalk: a trench with a pipe in it, the earth and the broken slabs out of it, and striped barricades all round.

The site stands on its own with nobody in it. `crew.py` has the two who may work in it, and `SITES` says where they stand."""

import math
import random
from dataclasses import dataclass

from pieces import (
    BOARD, CREAM, IRON_LIGHT, RUBBER, YELLOW, barricade, beam, blend, cone, flat, rock, striped,
)  # fmt: skip

SLAB, SLAB_LIGHT, SLAB_DARK = "a89a80", "b9ac92", "8d8069"
EARTH, EARTH_LIGHT, EARTH_DARK = "80624a", "95755a", "654b38"
DEEP = 20.0  # 0.8 m


@dataclass(frozen=True)
class Site:
    """Where all of a site is, x and y in units: the trench, the heap, the slabs, and where the two stand and look."""

    trench: tuple  # x0, x1, y0, y1
    heap: tuple  # its middle, half as wide, half as deep, how high
    slabs: tuple
    digs: tuple  # x, y, degrees
    looks: tuple
    fences: tuple  # each from one point to another, and where its lamps are
    rails: tuple = ()
    cones: tuple = ()
    bank: tuple = ()  # the loose earth he digs in, on the trench's bottom: its middle, half as wide, half as deep, how high
    shovelfuls: tuple = ()  # each where he digs, in degrees to the left of where he looks, and where on the heap (x, y) it lands


SITES = {
    # on either sidewalk of a street running across; a building's roof covers the lower 16 pixels of the lower one
    "dug_up_across": Site(
        trench=(-34.0, 30.0, 24.0, 96.0),
        heap=(-51.0, 56.25, 15.0, 39.25, 19.0),
        slabs=((47.0, 28.0, 0.2), (49.0, 45.0, -0.15)),
        digs=(-4.0, 79.0, 180.0),
        looks=(47.0, 86.0, 214.0),
        fences=(((-65.0, 9.0), (-1.0, 9.0), (0.08,)), ((1.0, 9.0), (65.0, 9.0), (0.92,)),
                ((-65.0, 103.5), (-1.0, 103.5), (0.08,)), ((1.0, 103.5), (65.0, 103.5), (0.92,))),
        rails=(((-65.0, 103.5), (-65.0, 9.0)), ((65.0, 9.0), (65.0, 103.5))),
        cones=((59.0, 71.0), (-58.0, 97.0)),
        bank=(-25.0, 70.0, 15.0, 17.0, 5.0),
        shovelfuls=((30.0, (-48.0, 63.0)), (15.0, (-45.0, 72.0))),
    ),
    "dug_up_up": Site(
        trench=(-25.0, 25.0, -28.0, 38.0),
        heap=(0.0, -49.0, 31.0, 15.0, 17.0),
        slabs=((-20.0, 54.0, 0.1),),
        digs=(18.0, 14.0, -146.0),
        looks=(16.0, 55.0, -104.0),
        fences=(((-39.0, -73.0), (39.0, -73.0), (0.1, 0.9)), ((-39.0, 73.0), (39.0, 73.0), (0.1, 0.9))),
        rails=(((-38.0, 73.0), (-38.0, -73.0)), ((38.0, -73.0), (38.0, 73.0))),
        cones=((32.0, 46.0), (31.5, -24.0)),
        bank=(-2.0, 2.0, 14.0, 13.0, 5.0),
        shovelfuls=((-12.0, (-15.0, -45.0)), (1.0, (-21.0, -42.0))),
    ),
}


def trench(scene, spot):
    x0, x1, y0, y1 = spot
    chance = random.Random(8)
    layers = ((0.0, -3.0, SLAB_DARK), (-3.0, -8.0, blend(EARTH_LIGHT, "b8a888", 0.4)), (-8.0, -14.0, EARTH), (-14.0, -DEEP, EARTH_DARK))
    corners = [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
    for (ax, ay), (bx, by) in zip(corners, [*corners[1:], corners[0]], strict=True):
        for high, low, color in layers:
            scene.thing(0, 0)
            scene.add([(ax, ay, low), (bx, by, low), (bx, by, high), (ax, ay, high)], [(0, 1, 2, 3)], color)
    scene.thing(0, 1)
    scene.add([(x, y, -DEEP) for x, y in corners], [(0, 1, 2, 3)], blend(EARTH_DARK, EARTH, 0.5))
    for _ in range(26):
        size = chance.uniform(1.2, 2.8)
        scene.thing(1, 0.5)
        rock(scene, (chance.uniform(x0 + 3, x1 - 3), chance.uniform(y0 + 3, y1 - 3), -DEEP + size * 0.3), size,
             chance.choice((EARTH, EARTH_LIGHT, SLAB_DARK)), chance)  # fmt: skip
    # the pipe the hole was dug for, along the longer side, with its collar and a clamp
    scene.thing(3, 1.5)
    if x1 - x0 > 55:
        y = y1 - 7.0
        ends, rings = ((x0 - 1, y, -11.0), (x1 + 1, y, -11.0)), [(x, y, -11.0) for x in (x0 + 17.0, x1 - 12.0)]
        off = (1.6, 0.0)
    else:
        x = x0 + 8.0
        ends, rings = ((x, y0 - 1, -11.0), (x, y1 + 1, -11.0)), [(x, y, -11.0) for y in (y0 + 24.0, y1 - 12.0)]
        off = (0.0, 1.6)
    scene.tube(ends, 4.2, "6f7f86", 20)
    for x, y, z in rings:
        scene.thing(2, 1)
        scene.tube([(x - off[0], y - off[1], z), (x + off[0], y + off[1], z)], 5.4, IRON_LIGHT, 20)
    # the paving broken off round the opening, no edge of it straight
    for (ax, ay), (bx, by) in zip(corners, [*corners[1:], corners[0]], strict=True):
        long = math.dist((ax, ay), (bx, by))
        ux, uy = (bx - ax) / long, (by - ay) / long
        at = 0.0
        while at < long - 1.0:
            step = min(chance.uniform(6.0, 13.0), long - at)
            inside = [chance.uniform(0.4, 4.2) for _ in range(3)]
            ring = [(at, -2.2), (at + step, -2.2), (at + step, inside[0]), (at + step * 0.55, inside[1]), (at, inside[2])]
            points = [(ax + ux * u - uy * v, ay + uy * u + ux * v, z) for z in (-2.6, 0.5) for u, v in ring]
            faces = [tuple(range(5))[::-1], tuple(range(5, 10)), *((k, (k + 1) % 5, 5 + (k + 1) % 5, 5 + k) for k in range(5))]
            scene.thing(1.5, 1)
            scene.add(points, faces, chance.choice((SLAB, SLAB_LIGHT, blend(SLAB, SLAB_DARK, 0.4))))
            at += step


def _earth(spot):
    """How high the heap is at a share of its half width and depth, and the chance that made its waves."""
    high, chance = spot[4], random.Random(21)
    waves = [(chance.uniform(2, 5), chance.uniform(2, 5), chance.uniform(0, 6.28), chance.uniform(0.05, 0.11)) for _ in range(5)]

    def up(u, v):
        r = (abs(u) ** 2.4 + abs(v) ** 3.0) ** 0.5
        return high * max(0.0, 1 - r) ** 0.75 * (1 + sum(w * math.sin(a * u + b * v + p) for a, b, p, w in waves))

    return up, chance


def heap_at(spot, x, y):
    """How high the heap is at a point of the street."""
    return _earth(spot)[0]((x - spot[0]) / spot[2], (y - spot[1]) / spot[3])


def heap(scene, spot):
    """The earth out of the trench, with stones in it."""
    x, y, wide, deep, _high = spot
    up, chance = _earth(spot)
    n, m = 22, 30

    def edge(a):
        return 1.0 + 0.06 * math.sin(3 * a + 1.0) + 0.05 * math.sin(7 * a)

    points = [(x, y, up(0, 0))]
    for j in range(1, n + 1):
        for i in range(m):
            a = math.tau * i / m
            u, v = math.cos(a) * j / n, math.sin(a) * j / n
            z = up(u, v) * (1 if j < n else 0) + (chance.uniform(-0.5, 0.5) if j < n else 0)
            points.append((x + u * wide * edge(a), y + v * deep * edge(a), max(z, 0.0)))
    faces = [(0, 1 + i, 1 + (i + 1) % m) for i in range(m)]
    faces += [(1 + j * m + i, 1 + (j + 1) * m + i, 1 + (j + 1) * m + (i + 1) % m, 1 + j * m + (i + 1) % m) for j in range(n - 1) for i in range(m)]
    scene.thing(4, 2)
    scene.add(points, faces, EARTH, True)
    for _ in range(46):
        a, r, size = chance.uniform(0, math.tau), chance.uniform(0, 0.95) ** 0.6, chance.uniform(1.0, 3.2)
        u, v = r * math.cos(a), r * math.sin(a)
        scene.thing(1, 0.6)
        rock(scene, (x + u * wide, y + v * deep, max(up(u, v), 0) + size * 0.15), size,
             chance.choice((EARTH_LIGHT, EARTH_LIGHT, EARTH_DARK, SLAB, "b0a591")), chance)  # fmt: skip


def slabs(scene, spots):
    """The paving taken up, laid one on another, the top ones broken."""
    chance = random.Random(4)
    for x, y, turn in spots:
        for k in range(5):
            scene.thing(2.5, 1.5)
            a = turn + chance.uniform(-0.12, 0.12)
            dx, dy, z = chance.uniform(-1.5, 1.5), chance.uniform(-1.5, 1.5), 2.9 * k
            ring = [(-13, -9), (13, -9), (13, 9), (-13, 9)] if k < 4 else [(-13, -9), (3, -9), (6, -1), (1, 4), (3, 9), (-13, 9)]
            m = len(ring)
            points = [(x + dx + u * math.cos(a) - v * math.sin(a), y + dy + u * math.sin(a) + v * math.cos(a), z + h) for h in (0.0, 2.7) for u, v in ring]
            faces = [tuple(range(m))[::-1], tuple(range(m, 2 * m)), *((i, (i + 1) % m, m + (i + 1) % m, m + i) for i in range(m))]
            scene.add(points, faces, chance.choice((SLAB, SLAB_LIGHT, blend(SLAB, SLAB_DARK, 0.3))))


def side_rail(scene, a, b):
    """A striped board along a side of the site, on posts with rubber feet, as the repair crews' barrier."""
    scene.thing(3, 1)
    striped(scene, a, b, 15.0, 23.0)
    long = math.dist(a, b)
    for k in range(4):
        x, y = (p + (q - p) * (k + 0.03) / 3.06 for p, q in zip(a, b, strict=True))
        scene.thing(2.5, 1)
        scene.turned((x, y, 0.0), [(3.6, 0.0), (3.5, 0.9), (1.8, 1.8)], RUBBER, 18)
        scene.turned((x, y, 0.0), [(1.35, 1.8), (1.35, 24.6), (0.9, 25.0)], YELLOW, 18)
        scene.turned((x, y, 0.0), [(1.45, 7.0), (1.45, 10.4)], CREAM, 18)
    return long


def dug_up(scene, name):
    site = SITES[name]
    flat(scene, site.trench)
    trench(scene, site.trench)
    heap(scene, site.heap)
    slabs(scene, site.slabs)
    for a, b in site.rails:
        side_rail(scene, a, b)
    for a, b, lamps in site.fences:
        barricade(scene, a, b, 27.0, lamps)
    # a board out of the trench
    x0, _x1, y0, _y1 = site.trench
    scene.thing(3, 1)
    beam(scene, (x0 + 2.0, y0 + 9.0, -DEEP + 1.0), (x0 - 7.0, y0 + 6.0, 1.6), 8.0, 1.6, BOARD)
    for at in site.cones:
        cone(scene, at)


THINGS = {name: (lambda scene, n=name: dug_up(scene, n)) for name in SITES}
