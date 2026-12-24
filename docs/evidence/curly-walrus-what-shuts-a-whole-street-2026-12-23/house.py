"""The house a front or a wall fell off: a bite out of its roof's edge, with the room under the roof open to the sky, a picture that lies
over the roof and meets the heap in the street.

On a street running across it is the house below, whose front nobody ever sees, on one running up the house on the right. A bite is
drawn in pixels of the screen: `a` along the roof's edge from the middle of the fall, `d` from the edge into the roof. No bite is deeper
than 46 pixels, so that no unit on a roof stands on it: the game keeps the first tile of a roof free, and the roof reaches 16 past that.
"""

import math
import random
from dataclasses import dataclass

import numpy as np

import bench
from bench import EDGE, FINE, C, Picture, Rendered, S, outlines, rgb, smaller
from drawing import INK
from front import BRICK, BRICK_DARK, BRICK_LIGHT, MORTAR, PLASTER, RUBBLE, block, lying
from pieces import BOARD, BOARD_DARK, BOARD_LIGHT, IRON, beam, blend
from street import ACROSS_WALL, SLAB, UP_WALL

DEEPEST = 46.0
PAPER, PAPER_DARK, SKIRTING = "a9ab8c", "979a7c", "d3c8b0"
FELT, FELT_LIGHT = "5b5250", "7a706a"
FLOOR = (BOARD_DARK, blend(BOARD_DARK, BOARD, 0.35), blend(BOARD_DARK, "3b2d32", 0.18))


@dataclass(frozen=True)
class Bite:
    up: bool
    seed: int
    half: float  # its half width at the edge, in pixels
    deep: float
    lived_in: bool = True

    @property
    def roof(self):
        """How high the roof lies: where its edge shows on the screen, 16 pixels over the foot of its wall on a street running across."""
        return 46.0 if self.up else 16.0 / C

    def at(self, a, d):
        if self.up:
            return UP_WALL + d, (a - self.roof * C) / S
        return a, -ACROSS_WALL - d / S

    def rim(self):
        """The outline of the bite from one end of the roof's edge to the other, broken in steps."""
        chance, n = random.Random(self.seed), 15
        ring = []
        for k in range(n + 1):
            t = math.pi * k / n
            out = 1.0 if k in (0, n) else chance.uniform(0.86, 1.06)
            a = -math.copysign(abs(math.cos(t)) ** 0.55, math.cos(t)) * self.half * out
            d = 0.0 if k in (0, n) else min(math.sin(t) ** 0.55 * self.deep * out, DEEPEST)
            ring.append((a, d))
        return ring


def crossed(ring, value, axis):
    """Where the line on which the axis has `value` enters and leaves an outline."""
    hits = []
    for p, q in zip(ring, [*ring[1:], ring[0]], strict=True):
        if (p[axis] > value) != (q[axis] > value):
            t = (value - p[axis]) / (q[axis] - p[axis])
            hits.append(p[1 - axis] + (q[1 - axis] - p[1 - axis]) * t)
    hits.sort()
    return list(zip(hits[::2], hits[1::2], strict=True))


def roof(scene, bite, ring):
    """The roof itself, which is not in the picture and hides what is under it."""
    far, z = 330.0, bite.roof
    if bite.up:
        outer = [(UP_WALL, -far), (UP_WALL + far, -far), (UP_WALL + far, far), (UP_WALL, far)]
        points = [outer[0], outer[1], outer[2], outer[3], *ring[::-1]]
    else:
        y = -ACROSS_WALL
        points = [(far, y), (far, y - far), (-far, y - far), (-far, y), *ring]
    n = len(points)
    scene.thing(4.5, 4.5)
    faces = [tuple(range(n)), tuple(range(n, 2 * n)), *((k, (k + 1) % n, n + (k + 1) % n, n + k) for k in range(n))]
    scene.add([(x, y, h) for h in (z - 1.6, z) for x, y in points], faces, "a39788", kind="ground")


def torn(scene, chance, bite, ring):
    """What is left round the bite: the roof's boards, broken off past its covering, the joists under them, and flaps of felt."""
    z, k, edge = bite.roof, 0 if bite.up else 1, UP_WALL if bite.up else -ACROSS_WALL
    ys = [p[1] for p in ring]
    y = min(ys) + 3.0
    while y < max(ys):  # the boards run along the street above, across it
        for x0, x1 in crossed(ring, y, 1):
            ends = [] if x1 - x0 < 26 else [(x0, x0 + chance.uniform(3, 13)), (x1 - chance.uniform(3, 13), x1)]
            if bite.up and ends:
                ends = ends[1:]
            for a, b in ends or [(x0, x1)]:
                scene.thing(2, 1)
                beam(scene, (a - 3, y, z - 2.8), (b + 3, y, z - 2.8), 7.4, 1.8, chance.choice((BOARD, BOARD_LIGHT, blend(BOARD, BOARD_DARK, 0.5))))
        y += 8.0
    xs = [p[0] for p in ring]
    x = min(xs) + 9.0
    while x < max(xs):
        for y0, y1 in crossed(ring, x, 0):
            for start, way in ((y0, 1), (y1, -1)):
                if k == 1 and abs(start - edge) < 2.0:
                    continue
                long = min(chance.uniform(12, 34), (y1 - y0) * 0.45)
                scene.thing(2.5, 1)
                beam(scene, (x, start - way * 4, z - 7.5), (x + chance.uniform(-1.5, 1.5), start + way * long, z - 7.5 - chance.uniform(0, 5)), 5.0, 7.0, BOARD_DARK)
        x += 21.0
    middle = bite.at(0.0, bite.deep * 0.3)
    for p, q in zip(ring, ring[1:], strict=False):
        if chance.random() < 0.45:
            continue
        t, long = chance.uniform(0.25, 0.75), chance.uniform(5, 10)
        x, y = (p[i] + (q[i] - p[i]) * t for i in (0, 1))
        turn = math.atan2(middle[1] - y, middle[0] - x) - math.pi / 2
        scene.thing(2, 1)
        block(scene, lying((x, y), turn, -chance.uniform(0.2, 0.9), z + 0.6), (-long / 2, -3.0, 0.0), (long / 2, chance.uniform(4, 9), 0.9), chance.choice((FELT, FELT_LIGHT)))
    for _ in range(16):  # bricks thrown back on the roof
        p = chance.choice(ring[1:-1])
        away = math.dist(p, middle)
        out = 1.0 + chance.uniform(4, 9) / away
        x, y = middle[0] + (p[0] - middle[0]) * out, middle[1] + (p[1] - middle[1]) * out
        if (x < edge + 4) if bite.up else (y > edge - 4 or y < edge - 47 / S):
            continue
        scene.thing(1.5, 1)
        block(scene, lying((x, y), chance.uniform(0, math.tau), 0.0, z), (-3.4, -1.6, 0.0), (3.4, 1.6, 2.4), chance.choice((BRICK, BRICK_LIGHT, BRICK_DARK)))


def left_of_the_wall(scene, chance, bite, ring):
    """The broken wall under the roof's edge, high at both ends of the bite, its inside to the room."""
    axis = 1 if bite.up else 0
    low, high = min(p[axis] for p in ring), max(p[axis] for p in ring)
    course, long, thick = 3.4, 7.0, 9.0
    inner = (PAPER, PAPER_DARK) if bite.lived_in else (BRICK_DARK, BRICK)
    scene.thing(3, 1.2)
    for j in range(int((bite.roof - 2) / course)):
        u = low - 40 - (long / 2 if j % 2 else 0)
        while u < high + 40:
            share = abs((u + long / 2) - (low + high) / 2) / ((high - low) / 2)
            if j * course < bite.roof * (max(share - 0.42, 0.0) / 0.5) ** 1.3 + chance.uniform(-3, 3):
                color = chance.choice((BRICK, BRICK_LIGHT, BRICK_DARK))
                a, b, z0, z1 = u + 0.3, u + long - 0.3, j * course, (j + 1) * course - 0.3
                if bite.up:
                    scene.box((UP_WALL, a, z0), (UP_WALL + thick, b, z1), color)
                else:
                    scene.box((a, -ACROSS_WALL - thick, z0), (b, -ACROSS_WALL, z1), color)
                    scene.box((a - 0.3, -ACROSS_WALL - thick - 0.8, z0), (b + 0.3, -ACROSS_WALL - thick, z1 + 0.3), inner[int(u // 14) % 2] if bite.lived_in else color)
            u += long


def bed(scene, x, y):
    scene.thing(3, 1.5)
    for u in (-25, 25):
        scene.box((x + u - 1, y - 14, 0), (x + u + 1, y + 14, 15 if u < 0 else 11), IRON)
    scene.box((x - 24, y - 13, 4), (x + 24, y + 13, 8), "d8cfbf", 1.0)
    scene.thing(2.5, 1.5)
    scene.box((x - 8, y - 13.6, 5), (x + 24.4, y + 13.6, 9.4), "8f6f6a", 1.2)
    scene.thing(2, 1)
    scene.box((x - 22, y - 9, 8), (x - 12, y + 9, 11), "ece6d6", 1.4)


def tub(scene, x, y):
    scene.thing(3, 1.5)
    ring = [(math.cos(t), math.sin(t)) for t in (math.tau * k / 24 for k in range(24))]

    def shaped(u, v, share):
        return x + math.copysign(abs(u) ** 0.6, u) * 21 * share, y + math.copysign(abs(v) ** 0.6, v) * 11.5 * share

    levels = ((0.86, 0.0), (1.0, 12.0), (0.86, 12.0), (0.74, 3.0))
    points = [(*shaped(u, v, share), z) for share, z in levels for u, v in ring]
    faces = [(k * 24 + i, k * 24 + (i + 1) % 24, (k + 1) * 24 + (i + 1) % 24, (k + 1) * 24 + i) for k in range(3) for i in range(24)]
    scene.add(points, [*faces, tuple(range(72, 96))], "e6e4da")


def room(scene, chance, bite):
    """The room under the roof, as it was left: floor, papered wall, a bed, and a bath behind a partition."""
    if bite.up:
        x0, x1, y0, y1 = UP_WALL + 2, UP_WALL + 130, bite.at(-bite.half, 0)[1] - 60, bite.at(bite.half - 4, 0)[1]
    else:
        x0, x1, y0, y1 = -150.0, 150.0, -ACROSS_WALL - 150, -ACROSS_WALL - 2
        scene.thing(0, 0)
        scene.box((-150, -ACROSS_WALL, -1.0), (150, -ACROSS_WALL + 16.0 / S - 0.2, 0.2), SLAB)
    y = y0
    while y < y1:
        scene.thing(0.8, 0.8)
        scene.box((x0, y, 0.0), (x1, min(y + 7.0, y1), 1.2), chance.choice(FLOOR) if bite.lived_in else chance.choice(("8d8578", "857d71")))
        y += 7.0
    if bite.up:
        u, k = x0, 0
        while u < x1:  # the wall at the far end of the room, which faces the camera
            scene.thing(3 if not k else 0, 0)
            scene.box((u, y1, 0.0), (u + 7, y1 + 5, bite.roof - 2), (PAPER, PAPER_DARK)[k % 2] if bite.lived_in else (BRICK_DARK, blend(BRICK_DARK, BRICK, 0.4))[k % 2])
            u, k = u + 7, k + 1
        if bite.lived_in:
            scene.thing(1.5, 1)
            scene.box((x0, y1 - 0.8, 0.0), (x1, y1, 5.0), SKIRTING)
            scene.thing(2.5, 1.2)
            scene.box((x0 + 17, y1 - 1.4, 20), (x0 + 31, y1, 33), BOARD_DARK)
            scene.box((x0 + 19, y1 - 1.8, 22), (x0 + 29, y1 - 1.2, 31), "8fa09a")
    if not bite.lived_in:
        return
    if bite.up:
        bed(scene, x0 + 40, y1 - 22)
        tub(scene, x0 + 36, y1 - 92)
        wall = [(x0 + u, y1 - 62) for u in range(16, 110, 8)]
    else:
        bed(scene, -25, -ACROSS_WALL - 31)
        tub(scene, 35, -ACROSS_WALL - 33)
        wall = [(8.0, -ACROSS_WALL - v) for v in range(18, 120, 8)]
    scene.thing(2.5, 1.0)
    for k, (x, y) in enumerate(wall):  # the partition between the two rooms, broken off toward the street
        high = min(bite.roof - 3, 5 + k * 5 + chance.uniform(-2, 2))
        size = (8, 4) if bite.up else (4, 8)
        scene.box((x, y, 0), (x + size[0], y + size[1], high), PLASTER)


def spilled(scene, chance, bite, count):
    """Bricks and plaster that fell in, thick on the broken wall and to both sides of it, thin on the floor behind."""
    for _ in range(count):
        a, d = chance.gauss(0, bite.half * 0.42), abs(chance.gauss(0, 18.0)) - 10.0
        x, y = (UP_WALL + 4 + d, bite.at(0, 0)[1] + bite.roof * C / S * 0.55 + a / S) if bite.up else (a, -ACROSS_WALL - 4 - d)
        z = 1.2 + max(17.0 * (1 - max(d, 0.0) / 22.0), 0.0) * max(1 - (a / (bite.half * 0.95)) ** 2, 0.0) * chance.uniform(0.6, 1.0)
        scene.thing(1, 0.6)
        long = chance.choice((3.4, 3.4, 1.8))
        block(scene, lying((x, y), chance.uniform(0, math.tau), chance.uniform(-0.7, 0.7), z), (-long, -1.6, 0), (long, 1.6, 2.4),
              chance.choice((BRICK, BRICK, BRICK_LIGHT, BRICK_DARK, MORTAR, RUBBLE, PLASTER)))  # fmt: skip


def broken_open(scene, bite):
    """Builds the house round a heap that is in `scene`; answers the number of the first thing of the house."""
    first, chance = len(scene.lines), random.Random(bite.seed + 1)
    ring = [bite.at(*p) for p in bite.rim()]
    room(scene, chance, bite)
    left_of_the_wall(scene, chance, bite, ring)
    spilled(scene, chance, bite, 420 if bite.lived_in else 330)
    torn(scene, chance, bite, ring)
    roof(scene, bite, ring)
    return first


def broken_picture(scene, bite, first, scratch, samples):
    """The picture that lies over the roof: the house's things, and of the heap what shows through the bite. Answers where the middle of
    the street is on it, as `bench.thing_picture` does."""
    rows = (-bite.half - 14, bite.half + 14) if bite.up else (-104 - DEEPEST - 6, -96)
    sides = (UP_WALL - 6, UP_WALL + DEEPEST + 8) if bite.up else (-bite.half - 14, bite.half + 14)
    west, low = math.floor(sides[0]), math.floor(rows[0])
    canvas = (math.ceil(sides[1]) - west, math.ceil(rows[1]) - low)
    renders = Rendered(scene, bench.sky(), west, low, canvas, scratch)
    picture = Picture(renders, samples)
    where = renders.plain("where")
    solid = where[..., 3] > 0.5
    things = np.where(solid, np.rint(where[..., 0]), 0).astype(int)
    far = np.where(solid, where[..., 1], 9000.0)
    inner = (slice(EDGE * FINE, -EDGE * FINE),) * 2
    lines = outlines(things, far, scene.lines)[inner]
    fine = picture.fine.copy()
    clear = picture.ground | (fine[..., 3] < 0.5)
    fine[clear] = 0.0
    fine[clear & lines] = (*(rgb(INK) * 0.75), 1.0)
    high, wide = canvas[1] * FINE, canvas[0] * FINE
    row = low + (high - np.arange(high) - 0.5)[:, None] / FINE
    column = west + (np.arange(wide) + 0.5)[None, :] / FINE
    outside = np.broadcast_to(column < UP_WALL if bite.up else row > -104.0, (high, wide))
    fine[outside & ((things[inner] < first) | clear)] = 0.0
    return smaller(fine), (-west, canvas[1] + low)


BITES = {
    "fallen_front_up": Bite(True, 7, 58.0, 44.0),
    "fallen_front_across": Bite(False, 7, 60.0, 45.0),
    "fallen_wall_up": Bite(True, 11, 50.0, 40.0, False),
    "fallen_wall_across": Bite(False, 11, 53.0, 41.0, False),
}
