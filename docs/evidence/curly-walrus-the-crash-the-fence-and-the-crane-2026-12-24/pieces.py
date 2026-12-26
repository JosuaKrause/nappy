"""What lies about on a building site on a sidewalk: rubble, boards, sacks, cones, a barricade, a warning lamp.

The shapes, the camera, the light and the lines are the street furniture's (`stand.py` of
`sandy-penguin-the-streets-furniture-2026-12-19`), run from there and changed in nothing. One unit is 4 cm, one pixel across the picture;
x runs east, y north, z up. On the screen a unit of y is 0.64 pixels and a unit of z 0.77.

The cone, the orange, the yellow, the red and the cream are those of the sewer crew's work site
(`work_site.py` of `quiet-bunny-sewer-repair-van-real-size-2026-12-21`), to the unit, so that all sites are one city's.
"""

import math
import random
import sys
from pathlib import Path

sys.dont_write_bytecode = True
FURNITURE = Path(__file__).resolve().parent.parent / "sandy-penguin-the-streets-furniture-2026-12-19"
sys.path[1:1] = [str(FURNITURE)]

from stand import C, S, Rendered, Scene, flat, save, thing_picture  # noqa: E402, F401
from drawing import blend  # noqa: E402

TAU = math.tau
YELLOW, STRIPE, ORANGE, CREAM = "e8b64a", "c4503c", "e0843a", "e8ddc8"
RUBBER, IRON, IRON_LIGHT = "2a2226", "58524d", "7a736c"
BOARD, BOARD_LIGHT, BOARD_DARK = "b8935f", "cdaa76", "94724a"
STONES = ("a39b8d", "b5ac9c", "8f877b", "a8695a", "b67462", "93594d", "c9c2b3")
SACK, SACK_LIGHT = "d6cfbd", "ece6d6"
PIPE, PIPE_LIGHT = "8f9797", "b4bab7"


def turned(point, a):
    return point[0] * math.cos(a) - point[1] * math.sin(a), point[0] * math.sin(a) + point[1] * math.cos(a)


def rock(scene, at, size, color, chance):
    """A broken lump, flat on every side."""
    around, points = 6, []
    a0, squash = chance.uniform(0, TAU), chance.uniform(0.55, 0.85)
    for r, z in ((0.55, -0.7), (1.0, -0.15), (0.85, 0.45), (0.4, 0.8)):
        for k in range(around):
            a, out = a0 + TAU * k / around, r * size * chance.uniform(0.78, 1.2)
            points.append((at[0] + out * math.cos(a), at[1] + out * math.sin(a), at[2] + size * squash * (z + chance.uniform(-0.12, 0.12))))
    faces = [(j * 6 + k, j * 6 + (k + 1) % 6, j * 6 + 6 + (k + 1) % 6, j * 6 + 6 + k) for j in range(3) for k in range(6)]
    scene.add(points, [*faces, tuple(range(6))[::-1], tuple(range(18, 24))], color)


def beam(scene, a, b, wide, thick, color, cut=0.2):
    """A board from `a` to `b`, `wide` level and `thick` across that."""
    a, b = tuple(map(float, a)), tuple(map(float, b))
    way = [q - p for p, q in zip(a, b, strict=True)]
    long = math.sqrt(sum(v * v for v in way))
    way = [v / long for v in way]
    level = math.hypot(way[0], way[1])
    side = (-way[1] / level, way[0] / level, 0.0) if level > 1e-6 else (1.0, 0.0, 0.0)
    over = (side[1] * way[2] - side[2] * way[1], side[2] * way[0] - side[0] * way[2], side[0] * way[1] - side[1] * way[0])
    if over[2] < 0:
        over = tuple(-v for v in over)
    points = [tuple(p[n] + side[n] * u * wide / 2 + over[n] * v * thick / 2 for n in range(3))
              for p in (a, b) for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1))]  # fmt: skip
    scene.add(points, [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], color)


def cone(scene, at, lying=None):
    """The sewer crew's cone. `lying` tips it over, its tip that way."""
    scene.thing(3, 1)
    since = len(scene.lines) - 1
    x, y = (0.0, 0.0) if lying is not None else at
    scene.box((x - 4.3, y - 4.3, 0.0), (x + 4.3, y + 4.3, 1.2), ORANGE)

    def wide(z):
        return 3.4 - 2.5 * (z - 1.2) / 16.8

    scene.turned((x, y, 0.0), [(wide(1.2), 1.2), (wide(18.0), 18.0), (0.5, 18.2)], ORANGE, 28)
    for low, high in ((6.2, 9.6), (12.4, 14.4)):
        scene.turned((x, y, 0.0), [(wide(low) + 0.08, low), (wide(high) + 0.08, high)], CREAM, 28)
    if lying is None:
        return
    for key, (points, _faces) in scene.parts.items():
        if key[0] == since:
            for k, (a, b, z) in enumerate(points):
                along, across, up = z, b, a + 4.3  # laid on the edge of its foot
                along, up = along * 0.985 + up * 0.17, up * 0.985 - along * 0.17 + 0.0
                p, q = turned((along, across), lying)
                points[k] = (at[0] + p, at[1] + q, max(up, 0.0))


def lamp(scene, at):
    """A warning lamp: an amber lens on its battery."""
    x, y, z = at
    scene.thing(3, 1)
    scene.box((x - 2.6, y - 1.8, z), (x + 2.6, y + 1.8, z + 4.4), YELLOW, 0.4)
    scene.turned((x, y, z + 4.4), [(2.6, 0.0), (3.2, 0.8), (3.2, 4.0), (2.2, 5.8), (0.3, 6.4)], "e79a2e", 20)
    scene.thing(0, 0)
    scene.ball((x - 1.0, y - 2.6, z + 8.0), (0.9, 0.5, 1.0), "ffe3a0", around=10, down=8)


def striped(scene, a, b, low, high, thick=1.6, wide=7.0, lean=3.6):
    """An upright board from `a` to `b` (x, y), striped red and cream aslant on both faces."""
    long, way = math.dist(a, b), math.atan2(b[1] - a[1], b[0] - a[0])

    def at(u, v, z):
        p, q = turned((u, v), way)
        return a[0] + p, a[1] + q, z

    ring = [(0, -thick / 2), (long, -thick / 2), (long, thick / 2), (0, thick / 2)]
    points = [at(u, v, z) for z in (low, high) for u, v in ring]
    scene.add(points, [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], CREAM)
    count = max(1, round(long / (2 * wide)))
    step = long / count
    for n in range(-1, count + 1):
        for v in (-thick / 2 - 0.06, thick / 2 + 0.06):
            u0 = n * step + step * 0.25
            corners = [(u0, low), (u0 + step / 2, low), (u0 + step / 2 + lean * 2, high), (u0 + lean * 2, high)]
            kept = clipped(corners, 0.0, long)
            if len(kept) > 2:
                scene.add([at(u, v, z) for u, z in kept], [tuple(range(len(kept)))], STRIPE)


def clipped(ring, low, high):
    """An outline cut off at both ends of a board."""
    for edge, sign in ((low, 1.0), (high, -1.0)):
        out = []
        for p, q in zip(ring, [*ring[1:], *ring[:1]], strict=True):
            a, b = sign * (p[0] - edge), sign * (q[0] - edge)
            if a >= 0:
                out.append(p)
            if a * b < 0:
                t = a / (a - b)
                out.append((edge, p[1] + (q[1] - p[1]) * t))
        ring = out
        if len(ring) < 3:
            return []
    return ring


def barricade(scene, a, b, high=27.0, lamps=(), boards=2):
    """A barricade of striped boards on two sloped trestles, from `a` to `b` (x, y)."""
    way = math.atan2(b[1] - a[1], b[0] - a[0])
    long = math.dist(a, b)
    for u in (6.0, long - 6.0):
        scene.thing(2.5, 1)
        for v in (-7.5, 7.5):
            foot, top = turned((u, v), way), turned((u, 0.9 * math.copysign(1, v)), way)
            beam(scene, (a[0] + foot[0], a[1] + foot[1], 0.4), (a[0] + top[0], a[1] + top[1], high), 2.6, 1.8, IRON_LIGHT)
    for n in range(boards):
        scene.thing(3, 1)
        top = high - n * 12.5
        striped(scene, a, b, top - 8.0, top)
    for u in lamps:
        p = turned((u * long, 0.0), way)
        lamp(scene, (a[0] + p[0], a[1] + p[1], high))


def sack(scene, at, seed, turn=0.0, color=SACK, long=10.0, wide=6.4, high=5.2):
    """A sack of rubble or plaster lying on its side, its corners pinched."""
    chance = random.Random(seed)
    scene.thing(3, 1.5)
    points, faces, across, along = [], [], 14, 10
    dents = [(chance.uniform(0, TAU), chance.uniform(0, TAU), chance.uniform(0.03, 0.07)) for _ in range(3)]
    for j in range(along + 1):
        v = -1 + 2 * j / along
        for i in range(across):
            a = TAU * i / across
            full = (1 - abs(v) ** 3.2) ** 0.5
            wobble = 1 + sum(w * math.sin(2 * a + 3 * v + p) for p, _q, w in dents)
            y = math.copysign(abs(math.cos(a)) ** 0.75, math.cos(a)) * wide * (0.62 + 0.38 * full) * wobble
            z = high * 0.5 * (1 + math.sin(a) * full * wobble)
            p, q = turned((v * long, y), turn)
            points.append((at[0] + p, at[1] + q, at[2] + max(z, 0.0)))
    for j in range(along):
        for i in range(across):
            k = (i + 1) % across
            faces.append((j * across + i, j * across + k, (j + 1) * across + k, (j + 1) * across + i))
    scene.add(points, [*faces, tuple(range(across))[::-1], tuple(range(along * across, (along + 1) * across))], color, True)


def stack(scene, at, long, wide, count, seed, turn=0.0, thick=2.2):
    """Boards laid on two bearers, `count` high."""
    chance = random.Random(seed)
    x, y = at
    for u in (-long * 0.32, long * 0.32):
        p, q = turned((u, -wide / 2), turn), turned((u, wide / 2), turn)
        scene.thing(2, 1)
        beam(scene, (x + p[0], y + p[1], 1.2), (x + q[0], y + q[1], 1.2), 3.0, 2.4, BOARD_DARK)
    across = max(1, round(wide / 7.0))
    for n in range(count):
        for k in range(across):
            scene.thing(2, 1)
            off, slip = (k + 0.5 - across / 2) * wide / across, chance.uniform(-3, 3)
            p, q = turned((-long / 2 + slip, off), turn), turned((long / 2 + slip, off), turn)
            z = 2.4 + thick * (n + 0.5)
            beam(scene, (x + p[0], y + p[1], z), (x + q[0], y + q[1], z), wide / across - 0.5, thick - 0.2,
                 chance.choice((BOARD, BOARD_LIGHT, blend(BOARD, BOARD_DARK, 0.4))))  # fmt: skip


def bricks(scene, at, rows, seed, turn=0.0):
    """Bricks piled on a pallet, the top layer half used. `rows` is (long, deep, high) in bricks of 6 by 3 by 2.4."""
    chance, (nx, ny, nz) = random.Random(seed), rows
    for u in range(3):
        scene.thing(2, 1)
        p, q = turned((-nx * 3.0, (u - 1) * ny * 1.4), turn), turned((nx * 3.0, (u - 1) * ny * 1.4), turn)
        beam(scene, (at[0] + p[0], at[1] + p[1], 1.5), (at[0] + q[0], at[1] + q[1], 1.5), 3.0, 3.0, BOARD_DARK)
    scene.thing(3, 1.5)
    for k in range(nz):
        for j in range(ny):
            for i in range(nx):
                if k == nz - 1 and (i + j * 0.6 > nx * 0.55):
                    continue
                p = turned(((i + 0.5 - nx / 2) * 6.0, (j + 0.5 - ny / 2) * 3.4), turn)
                a, b = turned((-2.8, 0), turn), turned((2.8, 0), turn)
                z = 3.0 + (k + 0.5) * 2.7
                beam(scene, (at[0] + p[0] + a[0], at[1] + p[1] + a[1], z), (at[0] + p[0] + b[0], at[1] + p[1] + b[1], z), 3.1, 2.4,
                     chance.choice(("b06a55", "a35f4c", "bd7660")))  # fmt: skip
