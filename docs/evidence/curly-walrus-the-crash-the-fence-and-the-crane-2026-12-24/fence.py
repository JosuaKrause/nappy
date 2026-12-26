"""The works fence of a pedestrian street: steel mesh panels on concrete feet from house wall to house wall, one row on either side of the
works, and between them the paving being laid anew: new stones laid up to a line, the bed of sand drawn off level, the old bed still bare, stones
on pallets, a heap of sand and the tools.

A scene is laid out once, `u` along the fence from wall to wall and `v` across it, and turned for the way a street runs. The bed of sand in the
middle is left clear, so that a crew has room there."""

import math
import random

from pieces import C, BOARD, BOARD_DARK, BOARD_LIGHT, IRON, IRON_LIGHT, RUBBER, blend, beam, flat, rock, turned
from street import ACROSS_WALL, UP_WALL, crumbs
from works import LETTERS, mound

ALPHABET = LETTERS | {"T": ("111", "010", "010", "010", "010")}
STEEL, STEEL_LIGHT, WIRE = "9ba3a3", "c3c9c7", "aab1b0"
ORANGE, ORANGE_DARK, CONCRETE, CONCRETE_DARK = "e0843a", "c46f2e", "a8a398", "8d887e"
NEW = ("c6a780", "b99a73", "d0b38d", "bfa07a")  # the street's own stone, not walked on yet
SAND, SAND_LIGHT, SAND_DARK, BED = "d9bf86", "e6d09c", "c2a76f", "9b9184"
HIGH, HALF, WORKS = 50.0, 60.0, 50.0  # how high the fence is, how far it stands from the middle and how far the works reach


class Laid:
    """A scene's layout, turned for the street: `up` runs its fence left to right, else up the picture."""

    def __init__(self, scene, up):
        self.scene, self.up = scene, up
        self.wide = (UP_WALL if up else ACROSS_WALL) - 2.0
        self.turn = 0.0 if up else -math.pi / 2

    def at(self, u, v, z=None):
        x, y = turned((u, v), self.turn)
        return (x, y) if z is None else (x, y, z)

    def beam(self, a, b, wide, thick, color):
        beam(self.scene, self.at(*a), self.at(*b), wide, thick, color)

    def block(self, low, high, color):
        """A box between two corners (u, v, z)."""
        (u0, v0, z0), (u1, v1, z1) = low, high
        points = [self.at(u, v, z) for z in (z0, z1) for u, v in ((u0, v0), (u1, v0), (u1, v1), (u0, v1))]
        self.scene.add(points, [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], color)

    def tube(self, path, r, color, sides=10):
        self.scene.tube([self.at(*p) for p in path], r, color, sides)


def panel(on, u0, u1, v, banner):
    """A panel of the fence from `u0` to `u1`: a frame of pipe, wires, and on it a banner of orange cloth."""
    scene = on.scene
    scene.thing(0, 0)
    n = round((u1 - u0) / 4.0)
    for k in range(1, n):
        u = u0 + (u1 - u0) * k / n
        on.tube([(u, v, 7.0), (u, v, HIGH)], 0.3, WIRE, 5)
    for k in range(1, 8):
        z = 7.0 + (HIGH - 7.0) * k / 8
        on.tube([(u0, v, z), (u1, v, z)], 0.3, WIRE, 5)
    scene.thing(2.5, 1)
    for u in (u0, u1):
        on.tube([(u, v, 1.0), (u, v, HIGH + 1.0)], 1.2, STEEL_LIGHT)
    for z in (7.0, HIGH):
        on.tube([(u0, v, z), (u1, v, z)], 1.0, STEEL)
    if banner:
        scene.thing(2.5, 1)
        long, rows = u1 - u0 - 6.0, 16
        for side in (-1.0, 1.0):  # it sags between its ties
            points = []
            for k in range(rows + 1):
                t = k / rows
                sag = 2.2 * math.sin(math.pi * ((t * 3) % 1.0))
                points += [on.at(u0 + 3.0 + long * t, v + side * 1.5, 20.0 - sag * 0.4), on.at(u0 + 3.0 + long * t, v + side * 1.5, 36.0 - sag)]
            scene.add(points, [(2 * k, 2 * k + 2, 2 * k + 3, 2 * k + 1) for k in range(rows)], ORANGE)
        scene.thing(0, 0)
        for k in range(1, 6):
            u = u0 + 3.0 + long * k / 6
            on.block((u - 2.4, v - 1.7, 21.5), (u + 2.4, v + 1.7, 33.5), "f0e6d2")


def feet(on, us, v):
    """The concrete feet the panels stand in, two panels to a foot, and the clamp that holds them together."""
    for u in us:
        on.scene.thing(3, 1)
        on.block((u - 4.0, v - 12.0, 0.0), (u + 4.0, v + 12.0, 5.0), CONCRETE)
        on.block((u - 3.0, v - 10.0, 5.0), (u + 3.0, v + 10.0, 6.4), CONCRETE_DARK)
        on.scene.thing(1.5, 0.5)
        on.block((u - 2.8, v - 1.6, 37.0), (u + 2.8, v + 1.6, 40.0), IRON)


def closed(scene, at, turn, foot, back=False, posts=False):
    """The white plate that says STREET CLOSED in black, as American crews hang it: letters three pixels wide and five high, those of the sign
    ROAD CLOSED of a shut street (`works.py`). It is read from the side its `turn` faces, its `back` is bare metal. `posts` stands it on two
    of its own; without them it hangs on the fence."""
    row = 1.0 / C

    def plate(u0, u1, z0, z1, v0, v1, color):
        points = []
        for z in (z0, z1):
            for u, v in ((u0, v0), (u1, v0), (u1, v1), (u0, v1)):
                p, q = turned((u, v), turn)
                points.append((at[0] + p, at[1] + q, z))
        scene.add(points, [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], color)

    low, high = foot, foot + 17 * row
    if posts:
        for u in (-9.0, 9.0):
            scene.thing(2.5, 1)
            plate(u - 1.2, u + 1.2, 0.0, low, 0.6, 2.6, IRON_LIGHT)
            plate(u - 1.6, u + 1.6, 0.0, 1.6, -9.0, 11.0, IRON)
    scene.thing(4, 1)
    plate(-15.0, 15.0, low, high, 0.0, 0.8, "9aa09f" if back else "2f2c30")
    if back:
        return
    scene.thing(0, 0)
    plate(-14.0, 14.0, low + row, high - row, -0.3, 0.0, "f4f1e8")
    for n, word in enumerate(("STREET", "CLOSED")):
        top, left = high - (3 + 7 * n) * row, -len(word) * 2.0 + 0.5
        for k, letter in enumerate(word):
            for r, line in enumerate(ALPHABET[letter]):
                for i, on in enumerate(line):
                    if on == "1":
                        u, z = left + k * 4 + i, top - (r + 1) * row
                        plate(u, u + 1.0, z, z + row, -0.6, -0.3, "242126")


def fence(on, v, outer):
    """A row of panels from wall to wall; `outer` is the way out of the works, on which its sign hangs."""
    count = 3 if on.up else 4
    ends = [-on.wide + 2 * on.wide * k / count for k in range(count + 1)]
    feet(on, [min(max(u, -on.wide + 5), on.wide - 5) for u in ends], v)
    signed = 1
    for k, (a, b) in enumerate(zip(ends, ends[1:], strict=False)):
        panel(on, a + 1.6, b - 1.6, v, k != signed)
    middle = (ends[signed] + ends[signed + 1]) / 2
    if on.up:
        # Hung on the fence's outer side at the lower end; at the upper end one sees it from behind.
        closed(on.scene, on.at(middle, v + outer * 1.6), 0.0, 24.0, back=outer > 0)
    else:
        # The mesh is seen from its end there, so the sign stands behind it on posts of its own, turned as ROAD CLOSED is.
        closed(on.scene, on.at(middle, v - outer * 18.0), math.radians(24.0 if outer > 0 else -24.0), 54.0, posts=True)


def stone(on, u, v, half, z, color, thick=3.4):
    on.scene.thing(1, 0.7)
    on.block((u - half[0], v - half[1], z), (u + half[0], v + half[1], z + thick), color)


def laid_stones(on, chance, first, last):
    """New stones on their bed from `first` to `last`, the last courses not yet whole."""
    long, wide = 16.0, 13.0
    rows = int(2 * WORKS / wide)
    for j in range(rows):
        v = -WORKS + (j + 0.5) * 2 * WORKS / rows
        u = first - (long / 2 if j % 2 else 0.0)
        stop = last - chance.choice((0, 0, 16, 32))
        while u < stop:
            a, b = max(u, first), u + long
            stone(on, (a + b) / 2, v, ((b - a) / 2 - 0.4, WORKS / rows - 0.4), -3.0, chance.choice(NEW), 3.2)
            u += long


def pallet(on, chance, at, rows, high, tied=True):
    """New stones stacked on a pallet, a used one with its top courses gone."""
    u0, v0 = at
    nu, nv = rows
    long, wide, thick = 12.0, 9.0, 4.2
    half_u, half_v = nu * long / 2, nv * wide / 2
    for v in (-half_v + 2, 0.0, half_v - 2):
        on.scene.thing(2, 1)
        on.block((u0 - half_u - 1, v0 + v - 1.6, 0.0), (u0 + half_u + 1, v0 + v + 1.6, 3.4), BOARD_DARK)
    for k in range(high):
        for i in range(nu):
            for j in range(nv):
                if not tied and k == high - 1 and i + j > 1 or not tied and k == high - 2 and i + j > nu + nv - 3:
                    continue
                stone(on, u0 + (i + 0.5) * long - half_u, v0 + (j + 0.5) * wide - half_v, (long / 2 - 0.3, wide / 2 - 0.3), 3.6 + k * thick, chance.choice(NEW), thick - 0.4)
    if tied:
        for u in (-half_u * 0.45, half_u * 0.45):
            on.scene.thing(0, 0)
            on.block((u0 + u - 0.7, v0 - half_v - 0.4, 3.4), (u0 + u + 0.7, v0 + half_v + 0.4, 3.8 + high * thick), "3f5f94")


def barrow(on, at, turn):
    """A wheelbarrow with sand in it, standing on its two legs."""
    scene = on.scene

    def put(p):
        x, y = turned((p[0], p[1]), turn)
        return on.at(at[0] + x, at[1] + y, p[2])

    scene.thing(3, 1)
    low, high = ((-7, -5), (8, -5), (8, 5), (-7, 5)), ((-12, -9), (14, -8), (14, 8), (-12, 9))
    points = [put((*p, 10.0)) for p in low] + [put((*p, 21.0)) for p in high]
    scene.add(points, [(3, 2, 1, 0), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], "5c7361")
    scene.thing(1, 0.6)
    top = [put((*p, 20.0)) for p in ((-10.5, -7.6), (12.4, -6.8), (12.4, 6.8), (-10.5, 7.6))]
    scene.add([*top, put((1.0, 0.0, 27.0))], [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)], SAND, True)
    for side in (-1, 1):
        scene.thing(2, 1)
        scene.tube([put((-30, side * 8, 19)), put((-12, side * 7, 11)), put((17, side * 2.4, 7))], 1.1, STEEL_LIGHT, 8)
        scene.tube([put((-31, side * 8, 19.4)), put((-25, side * 7.8, 16.8))], 1.6, RUBBER, 8)
        scene.tube([put((-9, side * 6.6, 10)), put((-11, side * 7, 0.6))], 1.0, STEEL, 8)
    scene.thing(3, 1)
    scene.tube([put((18, -1.8, 7)), put((18, 1.8, 7))], 7.0, RUBBER, 24)
    scene.tube([put((18, -2.2, 7)), put((18, 2.2, 7))], 3.4, STEEL, 18)


def shovel(on, foot, way, lean=62.0, long=44.0):
    """A shovel stuck in a heap."""
    a = math.radians(lean)
    c, s = math.cos(way), math.sin(way)

    def put(t, z=0.0):
        return foot[0] + c * math.cos(a) * t, foot[1] + s * math.cos(a) * t, foot[2] + math.sin(a) * t + z

    on.scene.thing(2, 1)
    on.beam(put(-3.0), put(9.0), 7.5, 1.0, "8a9292")
    on.scene.thing(2, 1)
    on.tube([put(8.0), put(long)], 1.0, BOARD_LIGHT, 8)
    x, y, z = put(long)
    on.tube([(x + 3.4 * s, y - 3.4 * c, z), (x - 3.4 * s, y + 3.4 * c, z)], 1.1, "3a3436", 8)


def compactor(on, at, turn):
    """The plate a crew rams the new stones down with: an engine on a steel plate, and a bar to lead it by."""
    scene = on.scene

    def put(u, v, z):
        x, y = turned((u, v), turn)
        return on.at(at[0] + x, at[1] + y, z)

    def block(low, high, color, line=(3, 1)):
        (a, b, c), (d, e, f) = low, high
        scene.thing(*line)
        points = [put(u, v, z) for z in (c, f) for u, v in ((a, b), (d, b), (d, e), (a, e))]
        scene.add(points, [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], color)

    block((-13, -9, 0.4), (13, 9, 3.0), IRON_LIGHT)
    block((-10, -7, 3.0), (10, 7, 8.0), IRON)
    block((-8, -6, 8.0), (7, 6, 19.0), "e8b64a")
    block((-5, -4, 19.0), (4, 4, 22.0), "2f2c30", (2, 1))
    block((7, -3, 10.0), (11, 3, 17.0), "3a3436", (2, 1))
    scene.thing(2, 1)
    scene.tube([put(-9, -6, 8), put(-27, -6, 34), put(-29, 0, 36), put(-27, 6, 34), put(-9, 6, 8)], 1.1, "2f2c30", 8)


def works(scene, up):
    on = Laid(scene, up)
    wide = on.wide
    corners = [on.at(u, v) for u, v in ((-wide, -WORKS), (wide, WORKS))]
    xs, ys = sorted(p[0] for p in corners), sorted(p[1] for p in corners)
    flat(scene, (xs[0], xs[1], ys[0], ys[1]))
    chance = random.Random(8 if up else 9)
    line, bare = -wide * 0.22, wide * 0.42  # up to where the stones are laid, and from where the old bed lies bare
    # The bed: gravel where nothing is done yet, sand drawn off level in the middle, sand under the new stones.
    scene.thing(0, 0.6)
    on.block((bare, -WORKS, -9.0), (wide, WORKS, -7.0), BED)
    scene.thing(0, 0.6)
    on.block((-wide, -WORKS, -9.0), (bare, WORKS, -3.2), SAND)
    for side in (-1.0, 1.0):  # the edge of the paving that stays
        scene.thing(0, 0.6)
        on.block((-wide, side * WORKS, -9.0), (wide, side * (WORKS + 1.5), 0.5), "8d7f6b")
    for _ in range(150):
        u, v, size = chance.uniform(bare + 2, wide - 3), chance.uniform(-WORKS + 2, WORKS - 2), chance.uniform(0.9, 2.2)
        scene.thing(0.6, 0.4)
        rock(scene, on.at(u, v, -7.0 + size * 0.3), size, chance.choice(("b0a697", "8d8478", "a59b8c", "786f64")), chance)
    # Two pipes in the sand and the board that is drawn along them, a ridge of sand before it.
    for v in (-24.0, 24.0):
        scene.thing(1.5, 0.6)
        on.tube([(line + 14, v, -2.8), (bare - 4, v, -2.8)], 1.1, STEEL_LIGHT, 8)
    scene.thing(2, 1)
    on.beam((bare - 16, -31, -0.4), (bare - 13, 31, -0.4), 4.0, 3.0, BOARD_LIGHT)
    mound(scene, on.at(bare - 6, 0.0), (7.0, 28.0) if up else (28.0, 7.0), 4.0, SAND_LIGHT, 4, (SAND, SAND_LIGHT, SAND_DARK), 12, (0.6, 1.2), 0.3, (1.5, 1))
    laid_stones(on, chance, -wide, line)
    # The line stretched where the next course goes.
    scene.thing(0, 0)
    on.tube([(line + 7, -WORKS - 2, 2.4), (line + 7, WORKS + 2, 2.4)], 0.35, "f0e6d2", 5)
    for v in (-WORKS - 2, WORKS + 2):
        scene.thing(1.5, 0.6)
        on.tube([(line + 7, v, 0.0), (line + 7, v, 5.0)], 0.7, IRON, 6)
    pallet(on, chance, (-wide * 0.80, 22.0), (3, 4), 5)
    pallet(on, chance, (-wide * 0.42, 26.0), (3, 3), 4, tied=False)
    compactor(on, (-wide * 0.62, -14.0), 0.2)
    heap = (wide * 0.72, 22.0)
    up_there = mound(scene, on.at(*heap), (34.0, 23.0) if up else (23.0, 34.0), 27.0, SAND, 13, (SAND, SAND_LIGHT, SAND_DARK), 50, (0.7, 2.0), 0.35, (3.5, 1.5))
    shovel(on, (heap[0] - 8, heap[1] - 4, up_there(0.15, 0.1) - 3.0), 2.5)
    barrow(on, (wide * 0.62, -16.0), 0.25)
    # A mallet, a level and a broom by the stones that come next.
    scene.thing(1.5, 0.8)
    on.beam((line - 16, -30, 1.6), (line + 6, -27, 1.6), 3.0, 2.4, "e8b64a")
    scene.thing(1.5, 0.8)
    on.tube([(line - 24, -4, 1.4), (line - 10, -1, 1.4)], 0.9, BOARD, 8)
    on.tube([(line - 11, -5, 2.6), (line - 9, 3, 2.6)], 2.8, RUBBER, 12)
    crumbs(scene, chance, [on.at(min(chance.gauss(heap[0], 26), wide - 4), chance.gauss(-4, 20)) for _ in range(20)], (SAND_LIGHT, SAND_DARK), (0.6, 1.3), 0.6)
    fence(on, HALF, 1.0)
    fence(on, -HALF, -1.0)


def sign(scene):
    """What stands for the fence in a thought: one panel on its two feet, with its banner, and the plate hung on it."""
    on = Laid(scene, True)
    half = 34.0
    feet(on, (-half, half), 0.0)
    panel(on, -half + 1.6, half - 1.6, 0.0, True)
    closed(scene, on.at(0.0, -2.4), 0.0, 22.0)


THINGS = {
    "works_fence_up": lambda scene: works(scene, True),
    "works_fence_across": lambda scene: works(scene, False),
    "works_fence_icon": sign,
}
assert blend and ORANGE_DARK
