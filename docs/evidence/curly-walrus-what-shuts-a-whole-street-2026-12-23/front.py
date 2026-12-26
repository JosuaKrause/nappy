"""The front of a house that came down across the street, and the wall that lies behind the barriers of a shut one: the bricks, the
window heads and sills, the sashes and the cornice of the game's modelled fronts, over a bank of what they broke into.

A fall is laid by `p`, the share of the way from the wall it came off to the wall across, and `q`, units to the side, so that the same
fall lies on a street running up and on one running across."""

import math
import random
from dataclasses import dataclass

from pieces import BOARD, BOARD_DARK, BOARD_LIGHT, beam, blend, flat, turned
from street import ACROSS_WALL, UP_WALL
from works import mound

BRICK, BRICK_LIGHT, BRICK_DARK, MORTAR = "8a5b49", "9d6c57", "754a3c", "a5927f"
STONE, STONE_LIGHT, STONE_DARK = "b5a58b", "c9baa0", "93846d"
SASH, SASH_DARK, GLASS, PLASTER, RUBBLE = "d9d2c0", "b3aa96", "8fa5ab", "d8cfbf", "8a7768"


@dataclass(frozen=True)
class Fall:
    up: bool  # on a street running up, off the house on the right; else off the house below
    seed: int
    high: float  # of the bank against the wall it came off

    def at(self, p, q):
        if self.up:
            return UP_WALL - p * 2 * UP_WALL, q
        return q, p * 2 * ACROSS_WALL - ACROSS_WALL

    def along(self, share):
        return share * 2 * (UP_WALL if self.up else ACROSS_WALL)


def lying(at, turn, lean, foot):
    """Puts a piece's own (u, v, w), w off its face, on the street: its far edge raised by `lean`."""
    c, s = math.cos(lean), math.sin(lean)

    def put(u, v, w):
        x, y = turned((u, v * c - w * s), turn)
        return at[0] + x, at[1] + y, foot + v * s + w * c

    return put


def block(scene, put, low, high, color):
    (a, b, c), (d, e, f) = low, high
    points = [put(u, v, w) for w in (c, f) for u, v in ((a, b), (d, b), (d, e), (a, e))]
    scene.add(points, [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], color)


def wall(scene, chance, put, wide, high, window=None):
    """A piece of the front in one, its rim broken along the bricks. `window` is the (left, foot, width, height) of an opening in it, which
    keeps its stone head and sill and what is left of its sashes."""
    course, long = 3.4, 7.0
    rows = int(high / course)
    scene.thing(4, 1.5)
    base, loose = [], {}
    for j in range(rows):
        t = j / max(rows - 1, 1)
        left = chance.uniform(0, 9) + 10 * abs(t - 0.4)
        right = wide - chance.uniform(0, 9) - 8 * abs(t - 0.6)
        u = left - (long / 2 if j % 2 else 0)
        while u < right:
            a, b = max(u, left), min(u + long, right)
            u += long
            if b - a < 1.6:
                continue
            v = j * course
            if window and v + course > window[1] and v < window[1] + window[3] and b > window[0] and a < window[0] + window[2]:
                continue
            base.append((a, v, b))
            loose.setdefault(chance.choice((BRICK, BRICK, BRICK_LIGHT, BRICK_DARK)), []).append((a, v, b))
    for a, v, b in base:
        block(scene, put, (a - 0.1, v, -5.0), (b + 0.1, v + course, 0.0), MORTAR)
    for color, bricks in loose.items():
        for a, v, b in bricks:
            block(scene, put, (a + 0.35, v + 0.35, 0.0), (b - 0.35, v + course - 0.35, 0.5), color)
    if window:
        x, y, w, h = window
        scene.thing(3, 1.5)
        block(scene, put, (x - 4, y + h, -4.0), (x + w + 4, y + h + 6.5, 2.0), STONE_LIGHT)
        scene.thing(3, 1.5)
        block(scene, put, (x - 3, y - 4.0, -4.0), (x + w + 3, y, 2.6), STONE)
        sashes(scene, chance, put, x, y, w, h)


def sashes(scene, chance, put, x, y, w, h):
    """A window's frame with its bars and what is left of the glass."""
    scene.thing(2.5, 1)
    for low, high in (((x, y), (x + 2, y + h)), ((x + w - 2, y), (x + w, y + h)), ((x, y), (x + w, y + 2)), ((x, y + h - 2), (x + w, y + h)),
                      ((x, y + h / 2 - 1), (x + w, y + h / 2 + 1)), ((x + w / 2 - 0.7, y), (x + w / 2 + 0.7, y + h))):  # fmt: skip
        block(scene, put, (*low, -2.4), (*high, -0.6), chance.choice((SASH, SASH, SASH_DARK)))
    for k in range(4):  # shards, each hanging in a corner of its pane
        a, b = x + 2 + (k % 2) * (w / 2 - 1), y + 2 + (k // 2) * (h / 2 - 1)
        scene.thing(0.5, 0.5)
        scene.add([put(a, b, -1.6), put(a + chance.uniform(3, w / 2 - 3), b, -1.6), put(a, b + chance.uniform(3, h / 2 - 3), -1.6)], [(0, 1, 2)], GLASS)


def stone(scene, chance, at, size, z):
    """A dressed stone of the front lying about: a window's head, a sill, a length of cornice."""
    put = lying(at, chance.uniform(-0.6, 0.6) + chance.choice((0, math.pi / 2)), chance.uniform(-0.25, 0.35), z)
    long, deep, high = size
    scene.thing(3.5, 1.5)
    block(scene, put, (-long / 2, -deep / 2, 0), (long / 2, deep / 2, high), chance.choice((STONE, STONE_LIGHT)))
    if long > 30:  # the cornice's own steps
        block(scene, put, (-long / 2, -deep / 2 - 2.2, high * 0.45), (long / 2, deep / 2, high + 1.5), STONE_LIGHT)
        block(scene, put, (-long / 2, -deep / 2 - 3.6, high * 0.75), (long / 2, deep / 2, high + 3.0), STONE)


def bank(scene, fall):
    """The heap from one wall to the other, high and wide where it came down and thin at the house across, which nothing of it leans on:
    past the last of the heap a few loose bricks lie."""
    chance = random.Random(fall.seed)
    ups = []
    for p, along, side, high, q in ((0.15, 0.20, 64, 1.0, 0), (0.34, 0.19, 55, 0.66, -4), (0.54, 0.18, 47, 0.45, 5), (0.72, 0.15, 39, 0.33, -3), (0.855, 0.10, 32, 0.27, 2)):
        half = (fall.along(along), side) if fall.up else (side, fall.along(along))
        at = fall.at(p, q)
        grit = (RUBBLE, BRICK, BRICK_LIGHT, MORTAR, PLASTER, STONE_DARK)
        ups.append((at, half, mound(scene, at, half, fall.high * high, blend(RUBBLE, MORTAR, 0.45), fall.seed + int(p * 100), grit, 300 if p < 0.4 else 130, (1.0, 3.8), 1.2, (1.2, 0.0))))

    def ground(x, y):
        return max(up((x - at[0]) / half[0], (y - at[1]) / half[1]) for at, half, up in ups)

    for n in range(3600):
        p = chance.random() ** 1.4 if n < 2500 else chance.uniform(0.0, 0.5)
        q = chance.choice((-1, 1)) * (chance.random() ** 0.75 * (64 - 34 * p) if chance.random() < 0.94 else chance.uniform(0.7, 1.35) * (64 - 24 * p))
        if n >= 2500:  # over the foot of the bank, which would else lie bare
            q = chance.uniform(-1, 1) * (68 - 30 * p)
        if p > 0.92 and chance.random() < 0.85:
            continue
        x, y = fall.at(p, q)
        if abs(x if fall.up else y) > (UP_WALL if fall.up else ACROSS_WALL) - 3:
            continue
        if n >= 2500 and ground(x, y) < 1.0:
            continue
        put = lying((x, y), chance.uniform(0, math.tau), chance.uniform(-0.7, 0.7), ground(x, y) + 0.4)
        scene.thing(1, 0.6)
        long = chance.choice((3.4, 3.4, 1.8))
        block(scene, put, (-long, -1.6, 0), (long, 1.6, 2.4), chance.choice((BRICK, BRICK, BRICK_LIGHT, BRICK_DARK, MORTAR)))
    return chance, ground


def fallen(scene, fall, pieces, stones, beams, frames):
    """`pieces` are (p, q, turn, lean, wide, high, window), `stones` (p, q, long, deep, high), `beams` (p, q, p, q, how high its end),
    `frames` (p, q, turn, lean)."""
    flat(scene)
    chance, ground = bank(scene, fall)
    for p, q, turn, lean, wide, high, window in pieces:
        at = fall.at(p, q)
        put = lying(at, turn, lean, ground(*at) + 2.0)
        wall(scene, chance, lambda u, v, w, put=put, wide=wide, high=high: put(u - wide / 2, v - high / 2, w), wide, high, window)
    for p, q, *size in stones:
        at = fall.at(p, q)
        stone(scene, chance, at, size, ground(*at) + 0.5)
    for p0, q0, p1, q1, z in beams:
        a, b = fall.at(p0, q0), fall.at(p1, q1)
        scene.thing(3.5, 1.5)
        beam(scene, (*a, ground(*a) + 1.5), (*b, ground(*b) + z), 6.0, 6.0, chance.choice((BOARD, BOARD_LIGHT, BOARD_DARK)))
    for p, q, turn, lean in frames:
        at = fall.at(p, q)
        put = lying(at, turn, lean, ground(*at) + 5.0)
        sashes(scene, chance, lambda u, v, w, put=put: put(u - 12, v - 18, w), 0, 0, 24, 36)
    held(scene, fall)


def held(scene, fall):
    """Nothing of it goes through a wall of the street: what would lies against it."""
    k, far = (0, UP_WALL - 0.5) if fall.up else (1, ACROSS_WALL - 0.5)
    for (_thing, _color, _smooth, kind), (points, _faces) in scene.parts.items():
        if kind != "ground":
            points[:] = [tuple(max(min(v, far), -far) if n == k else v for n, v in enumerate(p)) for p in points]


WINDOW = (22.0, 14.0, 24.0, 38.0)
FRONT = (
    ((0.17, 4, 0.22, 0.42, 82, 62, (30.0, 14.0, 24.0, 38.0)), (0.40, -10, -0.3, 0.40, 62, 46, None), (0.60, 6, 0.28, 0.32, 58, 52, WINDOW),
     (0.79, -6, -0.25, 0.22, 40, 24, None)),
    ((0.10, -42, 34, 8, 6), (0.32, 30, 40, 8, 7), (0.50, 24, 28, 8, 6), (0.70, -22, 34, 8, 6), (0.84, 18, 24, 8, 6), (0.27, -40, 26, 8, 5)),
    ((0.28, -8, 0.44, 20, 22.0), (0.47, -30, 0.63, -16, 12.0), (0.66, 16, 0.82, 26, 9.0), (0.05, 34, 0.22, 48, 8.0)),
    ((0.36, 26, 0.7, 0.35), (0.71, 8, -0.9, 0.25)),
)  # fmt: skip
WALL = (
    ((0.18, -6, -0.3, 0.42, 74, 46, None), (0.43, 4, 0.3, 0.36, 66, 42, None), (0.68, -6, -0.25, 0.28, 50, 30, None)),
    ((0.31, 26, 30, 8, 6), (0.55, -22, 36, 8, 7), (0.80, 12, 26, 8, 6)),
    ((0.26, 22, 0.42, 32, 9.0), (0.54, 18, 0.70, 28, 9.0)),
    (),
)  # fmt: skip
THINGS = {
    "fallen_front_up": lambda scene: fallen(scene, Fall(True, 31, 46.0), *FRONT),
    "fallen_front_across": lambda scene: fallen(scene, Fall(False, 31, 46.0), *FRONT),
    "fallen_wall_up": lambda scene: fallen(scene, Fall(True, 57, 28.0), *WALL),
    "fallen_wall_across": lambda scene: fallen(scene, Fall(False, 57, 28.0), *WALL),
}
