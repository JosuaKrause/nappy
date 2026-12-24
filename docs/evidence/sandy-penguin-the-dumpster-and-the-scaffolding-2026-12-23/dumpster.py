"""The construction dumpster: a steel tub 4.7 m long and 2.4 m wide on rollers, open at the top and heaped with rubble, on planks that
save the sidewalk, with what closes the rest of the sidewalk round it. Its long side lies along x before it is turned."""

import math
import random

from kit import swung
from pieces import YELLOW, BOARD, BOARD_DARK, BOARD_LIGHT, IRON, IRON_LIGHT, STONES, barricade, beam, blend, bricks, cone, flat, rock, sack, stack

RUST, RUST_LIGHT, RUST_DARK, INSIDE = "c4703c", "d98a52", "9d5530", "5b3a2c"
LONG, WIDE, FLOOR, RIM = 118.0, 61.0, 8.0, 41.0  # over its ribs and its top rail; how high the floor and the rim are
WALL = 1.2


def heap(x, y):
    """How high the rubble lies in the tub."""
    u, v = x / (LONG / 2), y / (WIDE / 2)
    return RIM - 5.0 + 9.0 * max(0.0, 1 - (u * 1.05 + 0.15) ** 2) * max(0.0, 1 - 0.8 * v * v) + 2.0 * math.sin(3.1 * u + 1.0)


def tub(scene):
    a, b = LONG / 2 - 3.0, WIDE / 2 - 2.6
    scene.thing(5, 2)
    scene.box((-a, -b, FLOOR - 1.5), (a, b, FLOOR), RUST_DARK)
    for side in (-1, 1):
        scene.box((-a, side * b, FLOOR), (a, side * (b - WALL), RIM - 2.0), RUST)
        scene.box((side * a, -b, FLOOR), (side * (a - WALL), b, RIM - 2.0), RUST)
    inner = [(-a + WALL, -b + WALL), (a - WALL, -b + WALL), (a - WALL, b - WALL), (-a + WALL, b - WALL)]
    for (x0, y0), (x1, y1) in zip(inner, [*inner[1:], inner[0]], strict=True):
        scene.add([(x0, y0, FLOOR), (x1, y1, FLOOR), (x1, y1, RIM - 2), (x0, y0, RIM - 2)], [(0, 1, 2, 3)], INSIDE)
    # the rail round the top
    scene.thing(4, 1.5)
    for side in (-1, 1):
        scene.box((-a - 1.4, side * (b - 1.8), RIM - 4.0), (a + 1.4, side * (b + 1.8), RIM), RUST_LIGHT, 0.5)
        scene.box((side * (a - 1.8), -b - 1.4, RIM - 4.0), (side * (a + 1.8), b + 1.4, RIM), RUST_LIGHT, 0.5)
    # the sill, the ribs and the runners
    for side in (-1, 1):
        scene.thing(3, 1)
        scene.box((-a - 0.6, side * (b - 0.5), FLOOR - 3.0), (a + 0.6, side * (b + 1.8), FLOOR + 1.6), RUST_DARK, 0.4)
        for n in range(8):
            x = -a + 6.0 + (2 * a - 12.0) * n / 7
            scene.thing(2, 1)
            scene.box((x - 1.7, side * b, FLOOR + 1.6), (x + 1.7, side * (b + 2.4), RIM - 4.0), blend(RUST, RUST_LIGHT, 0.35), 0.5)
        scene.thing(2, 1)
        scene.box((-a, side * 14.0, 2.6), (a, side * 18.0, FLOOR - 1.5), IRON)
    marks(scene, a, b)
    door(scene, a, b)
    hook(scene, a, b)
    for x in (-a + 7.0, a - 7.0):
        for y in (-b + 5.0, b - 5.0):
            scene.thing(3, 1)
            scene.tube([(x, y - 4.0, 5.0), (x, y + 4.0, 5.0)], 3.6, IRON, 18)
            scene.tube([(x, y - 4.6, 5.0), (x, y + 4.6, 5.0)], 1.3, IRON_LIGHT, 10)


def marks(scene, a, b):
    """Where the paint has gone: rust runs down from the rail and scrapes along the sill."""
    chance = random.Random(5)
    for side in (-1, 1):
        scene.thing(0, 0)
        for n in range(7):
            x = -a + 6.0 + (2 * a - 12.0) * (n + 0.5) / 7 + chance.uniform(-2.5, 2.5)
            low, wide = chance.uniform(16, 27), chance.uniform(0.9, 2.0)
            y = side * (b + 0.08)
            scene.add([(x - wide, y, RIM - 4), (x + wide, y, RIM - 4), (x + wide * 0.4, y, low), (x - wide * 0.3, y, low + 2)],
                      [(0, 1, 2, 3)], blend(RUST, RUST_DARK, chance.uniform(0.45, 0.8)))  # fmt: skip


def door(scene, a, b):
    """The end that swings open: its frame, two hinges and the bar that locks it, at the end of -x."""
    x = -a
    for y0, y1, z0, z1 in ((-b + 1, -b + 4, FLOOR, RIM - 4), (b - 4, b - 1, FLOOR, RIM - 4), (-1.6, 1.6, FLOOR, RIM - 4),
                           (-b + 4, b - 4, 20.0, 23.0)):  # fmt: skip
        scene.thing(2, 1)
        scene.box((x - 2.2, y0, z0), (x, y1, z1), blend(RUST, RUST_LIGHT, 0.35), 0.4)
    scene.thing(2, 1)
    scene.tube([(x - 3.2, 9.0, FLOOR + 1), (x - 3.2, 9.0, RIM - 5)], 1.1, IRON_LIGHT, 10)
    scene.box((x - 4.4, 7.0, 17.0), (x - 2.0, 17.0, 19.0), IRON_LIGHT, 0.3)
    for z in (13.0, 31.0):
        scene.box((x - 3.0, -b - 1.2, z), (x + 3.0, -b + 3.0, z + 3.4), IRON, 0.3)


def hook(scene, a, b):
    """The end the truck pulls it up by: two sloped struts to the hook's plate."""
    x = a
    for y in (-15.0, 15.0):
        scene.thing(2, 1)
        beam(scene, (x + 0.8, y, FLOOR), (x + 0.8, y * 0.35, RIM - 5), 3.0, 2.0, blend(RUST, RUST_LIGHT, 0.35))
    scene.thing(2, 1)
    scene.box((x, -6.0, 17.0), (x + 2.2, 6.0, 26.0), IRON, 0.4)
    scene.tube([(x + 2.0, -3.4, 23.0), (x + 4.2, -3.0, 21.5), (x + 4.2, 3.0, 21.5), (x + 2.0, 3.4, 23.0)], 1.0, IRON_LIGHT, 8)


def rubble(scene, boards=True):
    """What lies in the tub. Without `boards` its middle is left to the end of the chute."""
    chance = random.Random(11)
    a, b = LONG / 2 - 5.0, WIDE / 2 - 5.0
    scene.thing(0, 1)
    n, m = 24, 12
    points = [(-a + 2 * a * i / n, -b + 2 * b * j / m, heap(-a + 2 * a * i / n, -b + 2 * b * j / m) - 2.5) for j in range(m + 1) for i in range(n + 1)]
    faces = [(j * (n + 1) + i, j * (n + 1) + i + 1, (j + 1) * (n + 1) + i + 1, (j + 1) * (n + 1) + i) for j in range(m) for i in range(n)]
    scene.add(points, faces, "857a6b")
    for _ in range(150):
        x, y = chance.uniform(-a + 2, a - 2), chance.uniform(-b + 2, b - 2)
        size = chance.choice((2.0, 2.4, 3.0, 3.8, 5.0))
        scene.thing(1.5, 1)
        rock(scene, (x, y, heap(x, y) - 1.5 + size * 0.2), size, chance.choice(STONES), chance)
    for x, y, long, turn, tip, color in ((-30, 6, 46, 0.5, 13, BOARD), (-18, -8, 40, -0.35, 9, BOARD_LIGHT), (24, 4, 52, 0.18, 15, BOARD),
                                         (36, -6, 34, -0.8, 10, BOARD_DARK), (4, 12, 38, 2.6, 12, BOARD_LIGHT)):  # fmt: skip
        if not boards and abs(x) < 20:
            continue
        scene.thing(3, 1.5)
        p, q = math.cos(turn) * long / 2, math.sin(turn) * long / 2
        z = heap(x, y) + 1.5
        beam(scene, (x - p, y - q, z - 1.0), (x + p, y + q, z + tip), 6.0, 1.6, color)
    # a sheet of plasterboard, broken, and an old window's frame
    scene.thing(3, 1.5)
    scene.add([(-46, -14, 40), (-27, -18, 42), (-24, -2, 49), (-33, 3, 50), (-44, 0, 47)], [(0, 1, 2, 3, 4)], "e3dccb")
    scene.thing(3, 1.5)
    ring = [(8, -16, 44), (30, -20, 44), (32, -6, 53), (10, -2, 53)]
    for p, q in zip(ring, [*ring[1:], ring[0]], strict=True):
        beam(scene, p, q, 2.2, 2.0, "dfe0d6")
    beam(scene, (19, -18, 44), (21, -4, 53), 1.6, 1.6, "dfe0d6")


def dumpster(scene, boards=True):
    """The tub on its planks, with its rubble."""
    for x in (-LONG / 2 + 10.0, LONG / 2 - 10.0):
        for off in (-6.0, 0.0, 6.0):
            scene.thing(2.5, 1)
            beam(scene, (x + off, -WIDE / 2 - 3.0, 0.8), (x + off + 0.6, WIDE / 2 + 3.0, 0.8), 5.4, 1.6, BOARD if off else BOARD_LIGHT)
    since = min(scene.lines) if not scene.lines else len(scene.lines)
    tub(scene)
    rubble(scene, boards)
    return since


def across(scene, chuted=False):
    """On a street running across: the tub along the curb, sacks, bricks and boards from it to the wall at both its ends. y = 0 is the
    lower edge of the sidewalk, 112 its upper one, which is 72 pixels. With `chuted` a chute comes down to it from a window of the
    first floor over the ground floor, the window's middle at x = 0."""
    flat(scene)
    since = len(scene.lines)
    dumpster(scene, not chuted)
    moved(scene, since, 0.0, 40.0)
    # west end, from the lower edge up
    cone(scene, (-66.0, 9.0))
    for x, y, z, turn, seed in ((-67, 32, 0, 1.45, 1), (-66, 54, 0, 1.75, 2), (-67, 43, 5, 1.6, 3), (-68, 76, 0, 1.5, 4), (-66, 97, 0, 1.7, 5),
                                (-66, 66, 5, 1.35, 6), (-68, 87, 5, 1.6, 7), (-54, 88, 0, 0.1, 8), (-53, 99, 0, 0.0, 9)):  # fmt: skip
        sack(scene, (x, y, z), seed, turn)
    # east end
    cone(scene, (67.0, 8.0))
    bricks(scene, (70.0, 33.0), (3, 7, 5), 3, 0.05)
    stack(scene, (69.0, 80.0), 56.0, 19.0, 4, 4, math.pi / 2 - 0.05)
    if chuted:
        chute(scene)


def before_a_roof(scene):
    """The same on the lower sidewalk of such a street. The edge of a roof lies over its lower 16 pixels, so the tub stands as near to
    the curb as its ground lets it, and its foot shows."""
    flat(scene)
    since = len(scene.lines)
    dumpster(scene)
    moved(scene, since, 0.0, 59.0)
    cone(scene, (-66.0, 32.0))
    for x, y, z, turn, seed in ((-67, 50, 0, 1.45, 1), (-66, 72, 0, 1.75, 2), (-67, 61, 5, 1.6, 3), (-68, 96, 0, 1.5, 4), (-66, 84, 5, 1.35, 6)):
        sack(scene, (x, y, z), seed, turn)
    cone(scene, (67.0, 31.0))
    bricks(scene, (70.0, 51.0), (3, 6, 5), 3, 0.05)
    stack(scene, (69.0, 88.0), 40.0, 19.0, 4, 4, math.pi / 2 - 0.05)


def chute(scene):
    """Buckets without a bottom, each hung in the next on two chains, from the sill of a window to the middle of the tub."""
    head, foot = (0.0, 108.0, 122.0), (3.0, 47.0, 57.0)
    ways = [tuple(p + (q - p) * t for p, q in zip(head, foot, strict=True)) for t in (k / 8 for k in range(9))]
    ways = [(x, y, z - 9.0 * math.sin(math.pi * k / 8) * 0.6) for k, (x, y, z) in enumerate(ways)]
    scene.thing(3, 1)
    scene.box((-10.0, 106.0, 106.0), (10.0, 113.0, 109.0), BOARD_DARK, 0.3)  # the frame that holds it to the sill
    for x in (-9.0, 9.0):
        scene.box((x - 1.2, 107.0, 109.0), (x + 1.2, 110.0, 131.0), BOARD, 0.3)
    scene.box((-10.2, 107.0, 129.0), (10.2, 110.0, 131.6), BOARD, 0.3)
    for k in range(8, 0, -1):
        p, q = ways[k - 1], ways[k]
        q = tuple(b + (b - a) * 0.12 for a, b in zip(p, q, strict=True))
        scene.thing(3, 1.5)
        color = YELLOW if k % 2 else blend(YELLOW, "7a4f1e", 0.16)
        scene.tube([p, tuple(a + (b - a) * 0.12 for a, b in zip(p, q, strict=True)), q], [7.6, 7.4, 5.7], color, 22)
        scene.thing(1, 0.5)
        scene.tube([p, tuple(a + (b - a) * 0.1 for a, b in zip(p, q, strict=True))], 8.0, blend(YELLOW, "7a4f1e", 0.42), 22)
    for x in (-8.4, 8.4):
        scene.thing(1, 0.5)
        scene.tube([(a[0] + x * (1 - 0.02 * k), a[1] - 1.0, a[2] + 1.0) for k, a in enumerate(ways)], 0.55, IRON, 6)


def up(scene):
    """On a street running up: the same tub, its door toward the viewer, a barricade across the whole sidewalk before either end.
    x = 0 is the middle of the sidewalk, 80 wide; y = 0 the middle of the ground."""
    flat(scene)
    since = len(scene.lines)
    dumpster(scene)
    swung(scene, since, (0.0, 0.0), math.pi / 2)
    barricade(scene, (-39.0, -74.0), (39.0, -74.0), 26.0, (0.1, 0.9))
    barricade(scene, (-39.0, 74.0), (39.0, 74.0), 30.0, (0.1, 0.9))
    for x, y, z, turn, seed in ((-35.5, -44, 0, 1.5, 1), (-35.5, -22, 0, 1.6, 2), (-35.5, -33, 5, 1.55, 3)):
        sack(scene, (x, y, z), seed, turn, long=10.0, wide=4.6)


def moved(scene, since, dx, dy):
    for key, (points, _faces) in scene.parts.items():
        if key[0] >= since:
            points[:] = [(x + dx, y + dy, z) for x, y, z in points]
