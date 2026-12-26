"""What is left of the house a wall fell off, on the three sides `house.py` of `curly-walrus-what-shuts-a-whole-street-2026-12-23` has not
right: the gap in the roof's side edge for a west or an east wall, and the open front for a south wall.

A west or an east wall: `x` runs into the house from the face of its wall, `y` north from the middle of the gap, `z` up from the floor of the
top story, whose roof is one floor above. A south wall: `x` from the middle of the fall, `y` into the house from the face of its front, `z`
up from the ground. An east wall is the west one's scene turned round.
"""

import math
import random
from dataclasses import dataclass

import fall
import house
from bench import C, S
from drawing import blend
from front import MORTAR, PLASTER, STONE, STONE_LIGHT, block, lying
from pieces import BOARD, BOARD_DARK, BOARD_LIGHT, Scene, beam

FLOOR = 64.0 / C
COURSE, LONG, THICK = 3.2 / C, 64.0 / 9, 9.0  # the courses and the bricks of the game's fronts, and the wall
DARK, DARKER = "3a2f31", "261f22"
PAPERS = {"rose": ("b5948a", "a8877d"), "green": ("a9ab8c", "979a7c"), "blue": ("93a5ab", "8597a0"), "tiles": ("cdd6cf", "bcc8c2"), "cream": ("cbbd9d", "bdae8d")}
SKIRTING = "d8cdb6"


# ---------------------------------------------------------------- a west or an east wall


@dataclass(frozen=True)
class Gap:
    seed: int
    half: float  # along the roof's edge, in pixels
    deep: float  # into the roof
    lived_in: bool = True
    tail: float = 0.0  # how far the torn edge goes on toward the heap, in pixels
    up: bool = True
    roof: float = FLOOR

    def at(self, a, d):
        return d, a / S

    def rim(self):
        chance, n, ring = random.Random(self.seed), 15, []
        for k in range(n + 1):
            t = math.pi * k / n
            out = 1.0 if k in (0, n) else chance.uniform(0.84, 1.06)
            a = -math.copysign(abs(math.cos(t)) ** 0.55, math.cos(t)) * self.half * out
            ring.append(self.at(a, 0.0 if k in (0, n) else min(math.sin(t) ** 0.55 * self.deep * out, house.DEEPEST)))
        return ring


def side(scene, gap):
    """The gap in the roof's edge: the top story open to the sky and to the street."""
    chance, ring = random.Random(gap.seed + 1), gap.rim()
    top, foot = gap.half / S, -gap.half / S
    back = (gap.half * 0.30 + 64.0) / S  # the wall at the far end of the room, which faces the camera
    y = foot - 10
    while y < back:  # the floor, its boards broken off toward the street, and what lies under it
        ragged = 5.0 + 5.0 * math.sin(y / 17.0) + chance.uniform(0, 9)
        scene.thing(1.0, 0.8)
        scene.box((ragged, y, -1.6), (130, y + 7.0, 0.0), chance.choice(house.FLOOR) if gap.lived_in else chance.choice(("8d8578", "857d71")))
        y += 7.0
    y = foot
    while y < back:
        scene.thing(2.0, 1.0)
        beam(scene, (chance.uniform(-2, 7), y, -5.5), (60, y, -5.5), 5.0, 7.0, BOARD_DARK)
        y += 21.0
    scene.thing(0, 0)
    scene.box((0, foot - 200, -FLOOR), (130, back + 200, -FLOOR + 1), DARKER)
    scene.box((9, back + 120, -FLOOR), (130, back + 122, -8), DARK)
    paper(scene, 9, 130, back, 0.0, FLOOR - 2, "green" if gap.lived_in else None)
    if gap.lived_in:
        scene.thing(2.5, 1.2)
        scene.box((17, back - 1.4, 26), (31, back, 42), BOARD_DARK)
        scene.box((19, back - 1.8, 28), (29, back - 1.2, 40), "8fa09a")
        house.bed(scene, 36, back - 22)
        house.tub(scene, 32, back - 88)
        scene.thing(2.5, 1.0)
        for k in range(12):  # the partition before the bath, broken off toward the street
            scene.box((14 + k * 8, back - 58, 0), (22 + k * 8, back - 54, min(4 + k * 6 + chance.uniform(-2, 2), FLOOR - 4)), PLASTER)
    stump(scene, chance, top)
    house.torn(scene, chance, gap, ring)
    if gap.tail:
        raw_edge(scene, chance, foot, gap.tail)
    outline = ring
    if gap.tail:
        end, steps = foot - gap.tail / S, 9
        outline = [(0.0, end), *((chance.uniform(7.5, 11.5) * (1 if k else 0.5), end + (foot + 6 - end) * k / steps) for k in range(steps)), *ring[2:]]
    outer = [(0, -500), (500, -500), (500, 500), (0, 500)]
    points = [*outer, *outline[::-1]]
    n = len(points)
    scene.thing(4.5, 4.5)
    faces = [tuple(range(n)), tuple(range(n, 2 * n)), *((k, (k + 1) % n, n + (k + 1) % n, n + k) for k in range(n))]
    scene.add([(x, y, h) for h in (FLOOR - 1.6, FLOOR) for x, y in points], faces, "a39788", kind="ground")


def stump(scene, chance, top):
    """The end of the wall that still stands north of the gap, from the roof down to the ground, broken in steps."""
    brick, light, dark = fall.bricks(CURRENT[0])
    out = 0.0
    for j in reversed(range(int(2 * FLOOR / COURSE))):
        z = -FLOOR + j * COURSE
        out = max(0.0, out + chance.uniform(-2.0, 3.4))
        south = top - 4 - min(out, 60.0)
        for a, b in ((0.0, 4.4), (4.6, THICK)):
            scene.thing(1.5, 0.6)
            scene.box((a, south - chance.uniform(0, 4), z), (b, top + 30, z + COURSE - 0.35), chance.choice((brick, brick, light, dark)))


def raw_edge(scene, chance, foot, tail):
    """The head of the wall where the roof's covering and its coping came off with the fall: bare bricks, some of them gone."""
    brick, light, dark = fall.bricks(CURRENT[0])
    y, end, low = foot + 8, foot - tail / S - 4, 6.0
    while y > end:
        low = min(max(low + chance.uniform(-4.5, 4.5), 2.0), 15.0)
        for a, b in ((0.0, 4.4), (4.6, THICK)):
            scene.thing(1.2, 0.8)
            z = FLOOR - low - chance.uniform(0, 2.5)
            scene.box((a, y - LONG + 0.4, z - 24), (b, y, z), chance.choice((brick, brick, light, dark, MORTAR)))
        y -= LONG
    scene.thing(0, 0)
    scene.box((THICK, end, FLOOR - 26), (THICK + 14, foot + 8, FLOOR - 24), DARKER)


CURRENT = [1]  # the brick, `Palette._WALLS`, of the house that is being built


def paper(scene, x0, x1, y, z0, z1, kind):
    """A wall of a room, its face at `y`: papered or tiled, or bare bricks."""
    if kind is None:
        brick, _light, dark = fall.bricks(CURRENT[0])
        colors = (blend(brick, DARK, 0.25), blend(dark, DARK, 0.2))
    else:
        colors = PAPERS[kind]
    u, k = x0, 0
    while u < x1:
        scene.thing(0, 0)
        scene.box((u, y, z0), (min(u + 5.5, x1), y + 4, z1), colors[k % 2])
        u, k = u + 5.5, k + 1
    if kind == "tiles":
        for z in range(int(z0) + 6, int(z0) + 48, 6):
            scene.box((x0, y - 0.3, z), (x1, y, z + 0.7), "aebbb6")
    if kind is not None:
        scene.thing(1.2, 0.8)
        scene.box((x0, y - 0.9, z0), (x1, y, z0 + 4.5), SKIRTING)


# ---------------------------------------------------------------- a south wall


HALF = 66.0  # of the open part, in pixels: two bays from the middle of one pier to the middle of another


@dataclass(frozen=True)
class Open:
    seed: int
    floors: int
    lived_in: bool = True
    deep: float = 42.0  # from the face of the front to the back wall of the rooms

    @property
    def high(self):
        return self.floors * FLOOR


def edges(chance, courses):
    """How far the open part goes to the left and to the right at each course: narrow at its foot, wide under the roof, in steps."""
    found = []
    for sign in (-1, 1):
        line, held, step = [], 0, 0.0
        for j in range(courses):
            if held <= 0:
                held, step = chance.randint(1, 4), chance.uniform(-7.0, 7.0)
            held -= 1
            t = j / courses
            line.append(sign * (HALF - 13 + 20 * t ** 0.8 + step))
        found.append(line)
    return found


def masonry(scene, chance, broken, left, right):
    """The front's wall beside the fall: bricks of its own up to a pier's width from the break, some worn pale and some patched, and past
    those the game's own wall, which is not in the picture."""
    brick, light, dark = fall.bricks(CURRENT[0])
    worn = blend(brick, "d8ccb8", 0.42)
    patches = [(chance.choice((-1, 1)) * chance.uniform(HALF, HALF + 9), chance.uniform(0.1, 0.95) * broken.high, chance.uniform(7, 15)) for _ in range(5 * broken.floors)]
    for j, (a, b) in enumerate(zip(left, right, strict=True)):
        z = j * COURSE
        for low, high, inner in ((-260.0, a, a), (b, 260.0, b)):
            scene.thing(0, 0)
            scene.box((low if low < inner else inner + 6, 0.5, z), (inner - 6 if low < inner else high, THICK - 0.5, z + COURSE), "a39788", kind="ground")
            u = math.floor(-90.0 / LONG) * LONG - (LONG / 2 if j % 2 else 0)
            while u < 90.0:
                c, d = u, u + LONG
                u += LONG
                middle = (c + d) / 2
                if (middle > inner if low < inner else middle < inner):
                    continue
                far = abs(middle - inner)
                patch = any(math.hypot(middle - x, (z - h) * C) < r for x, h, r in patches)
                if abs(middle) > HALF + 13 or (not patch and far > 4 and chance.random() < far / 15.0):
                    continue
                scene.thing(1.5 if far < 5 else 0.0, 0.3)
                color = chance.choice((worn, worn, light, brick)) if patch else chance.choice((brick, brick, light, dark))
                scene.box((c + 0.2, -0.5, z + 0.1), (d - 0.2, THICK, z + COURSE - 0.3), color)
                scene.box((c - 0.1, -0.2, z), (d + 0.1, THICK - 0.4, z + COURSE), blend(MORTAR, brick, 0.35))


def slab(scene, chance, broken, z, left, right, between, roof=False):
    """A floor, or the roof, broken off toward the street: its boards, the joists under them and the plaster of the ceiling below.
    The joists show only `between` the ends of the wall that still stands."""
    starts, y = [], 8.0
    x = left
    while x < right:
        reach = 1.0 - (2 * (x - left) / (right - left) - 1) ** 2  # farthest back in the middle
        y = min(max(y + chance.uniform(-7, 7), 1.0), 21.0)
        starts.append((x, y * (0.45 + 0.75 * reach) + (3 if roof else 0)))
        x += 7.0
    for x, start in starts:
        scene.thing(1.5, 0.8)
        color = chance.choice((BOARD, BOARD_LIGHT, blend(BOARD, BOARD_DARK, 0.5))) if roof else chance.choice(house.FLOOR)
        scene.box((x, start, z - 1.8), (min(x + 7.0, right), broken.deep + 40, z), color)
        if z > 1 and chance.random() < 0.75:
            hang = chance.uniform(2, 11)
            scene.thing(1.2, 0.8)
            scene.add([(x, start + 6, z - 11), (x + 7, start + 6, z - 11), (x + 6, start + 4, z - 11 - hang), (x + 1.5, start + 5, z - 11 - hang * 0.6)], [(0, 1, 2, 3)], PLASTER)
    if z < 1:
        return starts
    for x, start in starts[1::3]:
        if not between[0] + 4 < x < between[1] - 4:
            continue
        scene.thing(2.2, 1.0)
        out = start - chance.uniform(1, 11)
        beam(scene, (x, out, z - 6.0 - chance.uniform(0, 1.5)), (x, broken.deep + 2, z - 6.0), 5.0, 8.0, BOARD_DARK)
    scene.thing(1.5, 0.8)
    scene.box((left, 24.0, z - 11.5), (right, broken.deep + 2, z - 10), PLASTER)
    return starts


def lamp(scene, chance, x, y, z):
    """A lamp that hangs on its wire, swung toward the street."""
    end = (x + chance.uniform(-3, 3), y - 5, z - 24)
    scene.thing(1.4, 0.8)
    scene.tube([(x, y, z), ((x + end[0]) / 2, y - 1.5, z - 12), end], 0.6, "2f2a2c", 6)
    scene.thing(2.2, 1.0)
    scene.turned((end[0], end[1], end[2] - 7), [(5.6, 0.0), (5.0, 1.5), (2.2, 5.5), (1.2, 7.0)], "d9b978", 18)


def door(scene, x, y, z, open_=False):
    """A door of a room in its back wall, with its frame."""
    scene.thing(2.0, 1.0)
    scene.box((x - 12, y - 1.6, z), (x + 12, y, z + 53), SKIRTING)
    scene.box((x - 9.5, y - 2.0, z), (x + 9.5, y - 1.4, z + 50), DARKER if open_ else "8a6d56")
    if not open_:
        scene.thing(1.0, 0.6)
        for low, high in ((5, 22), (27, 45)):
            scene.box((x - 6.5, y - 2.4, z + low), (x + 6.5, y - 1.9, z + high), "7a5f4b")


def rooms(scene, chance, broken, k, left, right):
    """The two rooms of a floor, and in them what somebody lived with."""
    z, back, middle = k * FLOOR, broken.deep, 6.0 if k % 2 else -4.0
    top = k == broken.floors - 1
    papers = ("rose", "tiles") if top else ("cream", "blue") if k else ("green", "cream")
    for (a, b), kind in zip(((left, middle), (middle + 4, right)), papers, strict=True):
        paper(scene, a, b, back, z, z + FLOOR - 1, kind if broken.lived_in else None)
    for n in range(5):  # the wall between them, broken off toward the street
        y = back - 7 * (n + 1)
        scene.thing(2.0, 0.6)
        scene.box((middle, y, z), (middle + 4, y + 7, z + max(FLOOR - 12 - (n * 11 + chance.uniform(-4, 4)) * (n > 1), 9)), PLASTER)
    if not broken.lived_in:
        return
    if top:
        door(scene, left + 24, back, z)
        scene.lift = z
        house.bed(scene, middle - 27, back - 15)
        house.tub(scene, middle + 29, back - 14)
        scene.lift = 0.0
        scene.thing(1.4, 0.8)
        scene.tube([(middle + 12, back - 1.5, z), (middle + 12, back - 1.5, z + 40)], 1.0, "a9b3b0", 8)
        scene.thing(2.0, 1.0)
        scene.box((right - 22, back - 9, z + 20), (right - 9, back, z + 25), "e6e4da", 1.0)
        scene.box((right - 21, back - 1.0, z + 31), (right - 10, back, z + 45), "9fb4b8")
    elif k:
        door(scene, right - 26, back, z, True)
        scene.thing(2.5, 1.2)
        scene.box((left + 16, back - 15, z + 4), (left + 52, back - 3, z + 13), "7d8a6a", 1.5)
        scene.box((left + 16, back - 5, z + 12), (left + 52, back - 1, z + 26), "8b9877", 1.5)
        scene.box((middle + 9, back - 8, z), (middle + 27, back, z + 34), BOARD_DARK)
        for n in range(3):
            scene.thing(1.0, 0.6)
            scene.box((middle + 11, back - 8.5, z + 3 + n * 10), (middle + 25, back - 7.6, z + 10 + n * 10), ("9b5b4c", "6d7f86", "b59a5c")[n])
    else:
        door(scene, left + 30, back, z, True)
        scene.thing(2.5, 1.2)
        scene.box((middle + 12, back - 13, z), (middle + 32, back, z + 25), "e2ded2", 0.8)
        scene.box((middle + 34, back - 12, z), (right - 4, back, z + 24), "8d7a5e")
        scene.thing(2.0, 1.0)
        scene.box((middle + 13, back - 4, z + 25), (middle + 31, back, z + 33), "d2cdc0")
        scene.box((middle + 34, back - 6, z + 38), (right - 8, back, z + 56), "a08a69")
    lamp(scene, chance, left + 62 if top else middle + 40, 20.0, z + FLOOR - 9)


class Stories(Scene):
    """A scene in which what is built may be set on a floor of its own: `lift` is how high that lies."""

    lift = 0.0

    def add(self, points, faces, *how, **more):
        return super().add([(x, y, z + self.lift) for x, y, z in points], faces, *how, **more)


def south(scene, broken):
    """The house whose front is gone from the ground to the roof over two bays."""
    chance = random.Random(broken.seed)
    courses = round(broken.floors * 20)
    left, right = edges(chance, courses)
    x0, x1 = min(left) - 2, max(right) + 2

    def ends(course):
        near = slice(max(course - 4, 0), course + 2)
        return max(left[near]), min(right[near])

    scene.thing(0, 0)
    scene.box((-200, broken.deep + 4, 0), (200, broken.deep + 6, broken.high - 2), DARKER)
    for k in range(broken.floors):
        rooms(scene, chance, broken, k, x0, x1)
        slab(scene, chance, broken, k * FLOOR + 0.05, x0, x1, ends(k * 20))
    masonry(scene, chance, broken, left, right)
    starts = slab(scene, chance, broken, broken.high, x0, x1, ends(courses), True)
    spill(scene, chance, broken)
    ring = [(left[-1], 0.0), *((max(min(x + 3.5, right[-1]), left[-1]), y + chance.uniform(2.0, 5.0)) for x, y in starts), (right[-1], 0.0)]
    points = [(-500, 0.0), *ring, (500, 0.0), (500, 500), (-500, 500)]
    n, z = len(points), broken.high
    scene.thing(4.5, 4.5)
    faces = [tuple(range(n)), tuple(range(n, 2 * n)), *((k, (k + 1) % n, n + (k + 1) % n, n + k) for k in range(n))]
    scene.add([(x, y, h) for h in (z + 0.2, z + 1.6) for x, y in points], faces, "a39788", kind="ground")
    for (xa, ya), (xb, yb) in zip(ring[1:-1], ring[2:-1], strict=False):  # the covering, torn, hanging over the broken boards
        scene.thing(1.2, 0.8)
        drop = chance.uniform(1.5, 5.0)
        scene.add([(xa, ya, z + 1.7), (xb, yb, z + 1.7), (xb, yb - drop, z + 0.4), (xa, ya - drop * 0.6, z + 0.4)], [(0, 1, 2, 3)], chance.choice((house.FELT, house.FELT, house.FELT_LIGHT)))
    for x, way in ((left[-1], -1), (right[-1], 1)):  # where the cornice broke off
        scene.thing(2.5, 1.2)
        scene.box((min(x, x + way * 9), -5.0, z - 8), (max(x, x + way * 9), 3.0, z + 1), STONE)
        scene.box((min(x - way * 3, x + way * 9), -7.0, z + 1), (max(x - way * 3, x + way * 9), 3.0, z + 7), STONE_LIGHT)


def spill(scene, chance, broken):
    """Bricks and plaster in the open ground floor and on the edges of the floors above, where the heap reaches in."""
    brick, light, dark = fall.bricks(CURRENT[0])
    for n in range(330 + 40 * broken.floors):
        k = 0 if n < 330 else chance.randrange(1, max(broken.floors, 2))
        x, y = chance.gauss(0, HALF * 0.5), chance.uniform(-2, 26) if k == 0 else chance.uniform(18, 30)
        if abs(x) > HALF - 16 or k >= broken.floors:
            continue
        z = k * FLOOR + (max(17.0 * (1 - max(y, 0) / 26.0), 0) * (1 - (x / HALF) ** 2) * chance.uniform(0.5, 1.0) if k == 0 else 0.6)
        scene.thing(1, 0.6)
        long = chance.choice((3.4, 3.4, 1.8))
        block(scene, lying((x, y), chance.uniform(0, math.tau), chance.uniform(-0.6, 0.6), z), (-long, -1.6, 0), (long, 1.6, 2.4), chance.choice((brick, brick, light, dark, MORTAR, PLASTER)))


# ---------------------------------------------------------------- a window with nothing left in it


def window(seed):
    """What is behind an opening of the game's fronts (19 to 45 pixels of its bay, 20 to 53 up) whose sashes are gone: a dark room, laths and
    plaster hanging from its ceiling, a sliver of the frame."""
    scene, chance = Scene(), random.Random(seed)
    x0, x1, z0, z1 = 19.0, 45.0, 20.0 / C, 53.0 / C
    scene.thing(0, 0)
    scene.box((x0 - 9, 44, z0 - 40), (x1 + 9, 46, z1 + 20), DARKER)
    scene.box((x0 - 9, 9, z0 - 40), (x1 + 9, 46, z0 - 38), DARK)
    scene.thing(0, 0)
    for low, high in (((-60, 0, -20), (x0, THICK, 120)), ((x1, 0, -20), (130, THICK, 120)), ((x0, 0, -20), (x1, THICK, z0)), ((x0, 0, z1), (x1, THICK, 120))):
        scene.box(low, high, "a39788", kind="ground")
    for a, b in ((x0, x0 + 1.4), (x1 - 1.4, x1)):
        scene.thing(1.0, 0.6)
        scene.box((a, 2.5, z0), (b, THICK - 1, z1 - chance.uniform(0, 26)), "b3aa96")
    for _ in range(4):
        x, long, wide, slip = chance.uniform(x0 + 3, x1 - 10), chance.uniform(10, 27), chance.uniform(3, 8), chance.uniform(-5, 5)
        scene.thing(1.2, 0.8)
        y = chance.uniform(12, 22)
        scene.add([(x, y, z1 + 9), (x + wide, y, z1 + 9), (x + wide + slip, y - 3, z1 - long), (x + slip + 1.5, y - 3, z1 - long * 0.8)], [(0, 1, 2, 3)], chance.choice((PLASTER, "8f8576", BOARD_DARK, "6f675c")))
    scene.thing(2, 1)
    beam(scene, (x0 + 2, 16, z0 + chance.uniform(0, 8)), (x1 - 2, 22, z0 + chance.uniform(8, 24)), 3.0, 3.0, BOARD_DARK)
    return scene
