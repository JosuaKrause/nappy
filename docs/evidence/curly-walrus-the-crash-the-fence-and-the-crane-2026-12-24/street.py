"""The two streets a scene is laid across, and what lies about on any of them.

One unit is 4 cm, one pixel across the picture; x runs east, y north, z up, and (0, 0) is the middle of the street. On the screen a
unit of y is 0.64 pixels. A street running up is 288 pixels from wall to wall (sidewalks of 80, a road of 128), one running across
240 (72 and 96), and the roof of the house below it lies over the last 16 of those: a scene goes on under it, to the wall.
"""

import math
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))

from pieces import S, beam, blend, rock, turned  # noqa: E402, F401

UP_WALL, UP_CURB = 144.0, 64.0  # x
ACROSS_WALL, ACROSS_CURB = 120.0 / S, 48.0 / S  # y
SLAB, SLAB_LIGHT, SLAB_DARK = "ab947a", "bba58a", "8d7862"
EARTH, EARTH_LIGHT, EARTH_DARK = "80624a", "95755a", "654b38"
ASPHALT, ASPHALT_LIGHT, ASPHALT_DARK = "56514f", "6a6460", "413d3e"


def on_the_street_up(x, _y):
    return abs(x) < UP_WALL - 3


def on_the_street_across(_x, y):
    return abs(y) < ACROSS_WALL - 3


def outline(scene, ring, low, high, color, tip=None):
    """A flat piece with the outline `ring` (x, y), from `low` to `high`, each point then moved by `tip`."""
    n = len(ring)
    points = [(x, y, z) for z in (low, high) for x, y in ring]
    if tip:
        points = [tip(p) for p in points]
    faces = [tuple(range(n))[::-1], tuple(range(n, 2 * n)), *((k, (k + 1) % n, n + (k + 1) % n, n + k) for k in range(n))]
    scene.add(points, faces, color)


def slab(scene, chance, at, half, turn, lean, toward, color, thick=3.4, foot=-3.0, broken=0.0):
    """A slab of paving or a piece of road heaved up: `half` is half its two sides, `turn` how it lies, `lean` how far it is
    tipped, `toward` the way its high side is. Its lowest corner ends at `foot`. `broken` takes a corner off."""
    a, b = half
    ring = [(-a, -b), (a, -b), (a, b), (-a, b)]
    if broken:
        k = chance.randrange(4)
        p, before, after = ring[k], ring[k - 1], ring[(k + 1) % 4]
        cut = [tuple(p[i] + (q[i] - p[i]) * broken * chance.uniform(0.7, 1.2) for i in (0, 1)) for q in (before, after)]
        inner = tuple(sum(c[i] for c in cut) / 2 + (0 - p[i]) * 0.12 for i in (0, 1))
        ring[k : k + 1] = [cut[0], inner, cut[1]]
    ring = [turned(p, turn) for p in ring]
    c, s = math.cos(lean), math.sin(lean)

    def tip(p):
        out, side = turned((p[0], p[1]), -toward)
        out, up = out * c - p[2] * s, out * s + p[2] * c
        x, y = turned((out, side), toward)
        return x, y, up

    lowest = min(tip((x, y, z))[2] for x, y in ring for z in (0.0, thick))
    scene.thing(3.5, 2)
    outline(scene, ring, 0.0, thick, color, lambda p: tuple(q + o for q, o in zip(tip(p), (at[0], at[1], foot - lowest), strict=True)))


def crumbs(scene, chance, spots, colors, sizes=(0.8, 2.4), line=1.0, inside=None):
    """Small lumps at `spots` (x, y), none of them through a wall."""
    for x, y in spots:
        if inside is not None and not inside(x, y):
            continue
        size = chance.uniform(*sizes)
        scene.thing(line, 0.5)
        rock(scene, (x, y, size * 0.35), size, chance.choice(colors), chance)


def hole(scene, chance, rim, deep, layers, floor):
    """An opening with the outline `rim` (x, y), its walls sloping in to a floor `deep` down. `layers` are (depth, color) from the
    top. The ground has to have an opening there (`flat`)."""
    n = len(rim)
    mx, my = sum(p[0] for p in rim) / n, sum(p[1] for p in rim) / n
    levels = [(0.0, 1.0), *((d, 1.0 - 0.45 * (d / deep) ** 1.4) for d, _c in layers)]
    rings = []
    for d, share in levels:
        rough = 0.05 if d else 0.0
        rings.append([(mx + (x - mx) * share * (1 + chance.uniform(-rough, rough)), my + (y - my) * share * (1 + chance.uniform(-rough, rough)), -d)
                      for x, y in rim])  # fmt: skip
    for k, (_d, color) in enumerate(layers):
        scene.thing(0, 0)
        scene.add([*rings[k], *rings[k + 1]], [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)], color)
    scene.thing(0, 1)
    scene.add(rings[-1], [tuple(range(n))], floor)


def lid(scene, box, rim, color, top=0.3):
    """The ground between the opening in it, a rectangle (x0, x1, y0, y1), and a hole's own outline inside that."""
    x0, x1, y0, y1 = box
    mx, my = sum(p[0] for p in rim) / len(rim), sum(p[1] for p in rim) / len(rim)
    scene.thing(0, 1)

    def out(p):
        dx, dy = p[0] - mx, p[1] - my
        t = min(((x1 if dx > 0 else x0) - mx) / dx if dx else 9e9, ((y1 if dy > 0 else y0) - my) / dy if dy else 9e9)
        return mx + dx * t, my + dy * t

    for p, q in zip(rim, [*rim[1:], rim[0]], strict=True):
        a, b = out(p), out(q)
        ring = [p, a]
        if abs(a[0] - b[0]) > 1e-6 and abs(a[1] - b[1]) > 1e-6:
            corner = (a[0] if abs(a[0] - x0) < 1e-6 or abs(a[0] - x1) < 1e-6 else b[0], a[1] if abs(a[1] - y0) < 1e-6 or abs(a[1] - y1) < 1e-6 else b[1])
            ring.append(corner)
        ring += [b, q]
        n = len(ring)
        points = [(x, y, z) for z in (-2.0, top) for x, y in ring]
        faces = [tuple(range(n))[::-1], tuple(range(n, 2 * n)), *((k, (k + 1) % n, n + (k + 1) % n, n + k) for k in range(n))]
        scene.add(points, faces, color)
