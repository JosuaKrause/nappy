"""The pieces that lie on the floors: curbs, ramps, lines, crossings, covers, drains, patches, cracks
and paths.

`PIECES` has each by its name with the function that builds it and its size in pixels. A piece that lies along a street is
built longer and cut into lengths of one tile, `CUT` says how many, so that each goes on into the next; it is as deep as
what is on it and lies on its band's line. A curb is named by the side of the sidewalk the road is on: `curb_s` is the curb
of a sidewalk whose road is to its south.
"""

import itertools
import math
import random

from ground import ASPHALT, DROP, FACE, JOINT, SLAB, TILE, C, Ground, S, blob, deep

STONE, STONE_LIGHT, STONE_DARK, STONE_SIDE = "b3a38d", "baab95", "ab9b86", "8b7d6a"
RED, RED_WORN, RED_SIDE = "a3574a", "97594c", "7c443b"
PAINT, PAINT_WORN, YELLOW, YELLOW_WORN = "d2c5a8", "c5b899", "cba95c", "bd9e58"
IRON, IRON_HIGH, IRON_LOW = "565254", "625d5f", "36333a"
TOP = 3  # the rows of a curb's top on a street running across; on one running up it is `WIDE` across
WIDE = 5
GAP = 1  # the joint between the curb and the slabs
DEEP = 8  # how deep the pieces are that lie along a curb
WALK, ROW = 80, 72  # a block's corner: as wide as the sidewalk running up, as deep as the one running across
ROAD_UP, ROAD_ACROSS = 128, 96  # how wide the roads are


def clear(scene, wide, high, z=-0.02):
    """The floor a piece lies on, which its picture leaves clear."""
    scene.thing(0, 0)
    scene.plane(-40, wide + 40, -40, high + 40, ASPHALT, z, "ground")


def speckled(scene, chance, x0, x1, r0, r1, z, count, colors, size=(0.35, 0.8)):
    for _ in range(count):
        x, r = chance.uniform(x0, x1), chance.uniform(r0, r1)
        scene.shape(
            blob(chance, x, r, chance.uniform(*size), chance.uniform(*size) * 0.65, 7), chance.choice(colors), z
        )


# ---------------------------------------------------------------------------------- the curbs ---


class Stones:
    """The colors of a curb: bare granite, or painted red along the main road."""

    def __init__(self, red=False):
        self.top, self.side = (RED, RED_SIDE) if red else (STONE, STONE_SIDE)
        self.flecks = (RED_WORN, "ad6254", "9c7263") if red else (STONE_LIGHT, STONE_DARK)


def along_south(scene, chance, x0, x1, at, stones, flecks=14):
    """One stone of a curb whose road is to the south, its foot on the row `at`: three rows of its side, three of its top."""
    front = at + FACE
    scene.box((x0 + 0.35, deep(front), -DROP), (x1 - 0.35, deep(front + TOP), 0.0), stones.top, 0.45)
    scene.plane(x0 + 0.4, x1 - 0.4, front, front, stones.side)
    low, high = -DROP, -0.5
    y = deep(front) - 0.03
    scene.add(
        [(x0 + 0.5, y, low), (x1 - 0.5, y, low), (x1 - 0.5, y, high), (x0 + 0.5, y, high)], [(0, 1, 2, 3)], stones.side
    )
    speckled(scene, chance, x0 + 2, x1 - 2, front + 0.8, front + TOP - 0.6, 0.03, flecks, stones.flecks)


def curb(side, red=False):
    """Two tiles of curb, one long stone of granite to each, and the joint behind it."""

    def build():
        scene, chance, stones = Ground(), random.Random("nsew".index(side)), Stones(red)
        scene.thing(0, 0)
        scene.plane(-70, 140, -70, 140, SLAB, -2 * DROP, "ground")
        for k in range(-1, 3):
            a, b = k * TILE, (k + 1) * TILE
            if side == "s":
                along_south(scene, chance, a, b, 0, stones)
                scene.plane(a, b, FACE + TOP, FACE + TOP + GAP, JOINT, -0.2)
            elif side == "n":
                scene.box((a + 0.35, deep(DEEP - TOP), -DROP), (b - 0.35, deep(DEEP), 0.0), stones.top, 0.45)
                scene.plane(a, b, DEEP - TOP - GAP, DEEP - TOP, JOINT, -0.2)
                speckled(scene, chance, a + 2, b - 2, DEEP - TOP + 0.6, DEEP - 0.8, 0.03, 14, stones.flecks)
            else:
                x0, x1 = (DEEP - WIDE, DEEP) if side == "e" else (0, WIDE)
                scene.box((x0, deep(a + 0.25), -DROP), (x1, deep(b - 0.25), 0.0), stones.top, 0.45)
                edge = x0 - GAP if side == "e" else x1
                scene.plane(edge, edge + GAP, a, b, JOINT, -0.2)
                speckled(scene, chance, x0 + 0.8, x1 - 0.8, a + 2, b - 2, 0.03, 14, stones.flecks)
        # What is seen through the thin gaps between two stones.
        low, high = {"s": (1, FACE + TOP), "n": (DEEP - TOP, DEEP)}.get(side, (0, 0))
        if high:
            scene.plane(-TILE, 3 * TILE, low, high, STONE_SIDE, -0.6)
        else:
            x0, x1 = (DEEP - WIDE, DEEP) if side == "e" else (0, WIDE)
            scene.plane(x0, x1, -TILE, 3 * TILE, STONE_SIDE, -0.6)
        return scene

    return build


# ---------------------------------------------------------------------------------- the ramps ---

CAST, CAST_SIDE, CAST_FAR, PAD, PAD_HIGH = "a19381", "94856f", "887a66", "afa391", "bab09d"
LONG = 2 * TILE
OPENING = 28.0  # how wide a lowered curb is between its slopes, 1.1 m


class Edge:
    """A side of a block's corner: places by how far along it, `u`, and how far in from the road, `v`, turned to x and
    rows. `v` counts from where the road begins in the picture; the sidewalk's own edge is at the same place."""

    def __init__(self, side):
        self.side = side

    def at(self, u, v, z):
        """A point of the model. What lies lower than the sidewalk is moved so that the road begins on the tile's edge."""
        lower = -z * C  # so many rows further down it shows
        if self.side == "s":
            return u, deep(v + lower), z
        if self.side == "n":
            return u, deep(ROW - v + lower), z
        if self.side == "e":
            return WALK - v, deep(u + lower), z
        return v, deep(u + lower), z

    def flat(self, scene, corners, color, kind="solid"):
        points = [self.at(*corner) for corner in corners]
        (ax, ay, _), (bx, by, _), (cx, cy, _) = points[:3]
        ring = tuple(range(len(points)))
        if (bx - ax) * (cy - ay) - (by - ay) * (cx - ax) < 0:
            ring = ring[::-1]
        scene.add(points, [ring], color, kind=kind)


def ramp(scene, side, a, b, stones):
    """A lowered curb from `a` to `b` along a side: a slab that goes down to the road between two slopes, and a pad of
    small domes at its foot."""
    edge = Edge(side)
    across = side in "ns"
    run, flare, low = 13.0 if across else 17.0, 5.0 if across else 7.0, -DROP * 0.97
    stone = float(FACE + TOP - 2 if across else WIDE)

    def fall(v):
        return min(0.0, low * (1.0 - (v - stone) / run)) if v > stone else low

    scene.thing(1.5, 1.2)
    # The stone under the ramp's foot, level with the road.
    edge.flat(scene, [(a, 0, low), (b, 0, low), (b, stone, low), (a, stone, low)], STONE_DARK)
    top = stone + run
    edge.flat(scene, [(a, stone, low), (b, stone, low), (b, top, 0.0), (a, top, 0.0)], CAST)
    # On a street running up, the far slope faces the light and the near one does not: the far one's own color is darker
    # by as much, so that both are seen in one shade.
    for u, out, side_color in ((a, -flare, CAST_SIDE), (b, flare, CAST_SIDE if across else CAST_FAR)):
        edge.flat(scene, [(u, 0, low), (u + out, 0, 0.0), (u + out, stone, 0.0), (u, stone, low)], stones.top)
        edge.flat(scene, [(u, stone, low), (u + out, stone, 0.0), (u, top, 0.0)], side_color)
    # The pad, with its domes.
    first, last = stone + 1.0, stone + (6.5 if across else 9.0)
    lift = 0.08
    edge.flat(scene, [(a + 2, first, fall(first) + lift), (b - 2, first, fall(first) + lift),
                      (b - 2, last, fall(last) + lift), (a + 2, last, fall(last) + lift)], PAD)  # fmt: skip
    wide = (b - a - 4) / round((b - a - 4) / (2.0 if across else 1.5))
    rows = round((last - first) / (1.5 if across else 2.0))
    u = a + 2 + wide / 2
    while u < b - 2:
        for n in range(rows):
            v = first + (n + 0.5) * (last - first) / rows
            scene.ball(edge.at(u, v, fall(v) + lift), (0.55, 0.55, 0.4), PAD_HIGH, around=8, down=5)
        u += wide
    return a - flare, b + flare


def stretch(scene, chance, side, u0, u1, stones):
    """The curb beside a ramp, from `u0` to `u1`."""
    if u1 - u0 < 0.5:
        return
    scene.thing(0, 0)
    edge = Edge(side)
    thick = TOP if side in "ns" else WIDE
    start = FACE if side == "s" else 0
    if side == "s":
        along_south(scene, chance, u0, u1, 0, stones, 4)
    else:
        low, high = edge.at(u0, start + thick, 0.0), edge.at(u1, start, 0.0)
        scene.box((low[0], low[1], -DROP), (high[0], high[1], 0.0), stones.top, 0.4)
    inner = start + thick
    edge.flat(scene, [(u0, inner, -0.1), (u1, inner, -0.1), (u1, inner + GAP, -0.1), (u0, inner + GAP, -0.1)], JOINT)


ROUND = 15.0  # how far from a block's corner its curb begins to turn


def rounded(scene, sides, stones):
    """The curb's turn at a block's corner where both its sides are crossings, and the road outside the turn."""
    south, east = sides[0] == "s", sides[1] == "e"
    reach = ROUND / 0.643  # the turn as it lies on the ground, a quarter of a circle drawn out by the camera
    cx = WALK - ROUND if east else ROUND
    cr = ROUND + FACE if south else ROW - ROUND
    step, (sx, sr) = 16, (1 if east else -1, -1 if south else 1)

    def ring(grow, z):
        return [
            (cx + sx * (ROUND + grow) * math.sin(math.tau / 4 * k / step),
             deep(cr) + sr * (reach + grow / 0.8) * math.cos(math.tau / 4 * k / step), z)
            for k in range(step + 1)
        ]  # fmt: skip

    def band(a, b, color):
        n = len(a)
        faces = [(k, k + 1, n + k + 1, n + k) for k in range(n - 1)]
        points = [*a, *b]
        scene.add(points, faces, color)

    scene.thing(0, 0)
    band(ring(0.0, 0.0), ring(-WIDE, 0.0), stones.top)
    band(ring(-WIDE, -0.05), ring(-WIDE - GAP, -0.05), JOINT)
    if south:
        band(ring(0.0, -DROP), ring(0.0, 0.0), stones.side)
    # The road outside it.
    outer = [(x, y, -DROP) for x, y, _z in ring(0.0, 0.0)]
    corner = (cx + sx * ROUND, deep(cr) + sr * reach, -DROP)
    scene.add([*outer, corner], [(k, k + 1, len(outer)) for k in range(step)], ASPHALT)
    if not south:  # the road lies lower, so more of it is seen past the curb's far edge
        scene.plane(*sorted((cx, cx + sx * ROUND)), ROW - 0.5, ROW + 8, ASPHALT, -DROP)


def kinds(side, main):
    """The stones of a side of a corner: the main road runs up the screen, and its curb is red."""
    return Stones(main and side in "we")


def ramped(side, main=False):
    """A block's corner with a ramp on one side, the curb going on to both ends."""

    def build():
        scene, chance, stones = Ground(), random.Random(4), kinds(side, main)
        scene.thing(0, 0)
        scene.plane(-70, 160, -70, 160, SLAB, -2 * DROP, "ground")
        long = WALK if side in "ns" else ROW
        low, high = ramp(scene, side, (long - OPENING) / 2, (long + OPENING) / 2, stones)
        stretch(scene, chance, side, -20, low, stones)
        stretch(scene, chance, side, high, long + 20, stones)
        return scene

    return build


def corner(sides, main=False):
    """A block's corner with a ramp on both its sides and the curb rounded between them. `sides` are, as letters, its
    side to the north or south and its side to the west or east. On the main road the curb is red along it and round the
    turn."""

    def build():
        scene, chance = Ground(), random.Random(6)
        scene.thing(0, 0)
        scene.plane(-70, 160, -70, 160, SLAB, -2 * DROP, "ground")
        for side, far in ((sides[0], sides[1] == "e"), (sides[1], sides[0] == "n")):
            stones = kinds(side, main)
            # As near to the middle of its crossing as the turn leaves room for.
            long, near = (WALK, 24.0) if side in "ns" else (ROW, 17.0)
            beyond = near + OPENING
            low, high = ramp(scene, side, *((near, beyond) if far else (long - beyond, long - near)), stones)
            # The round end lies at the high end of a side when the other side is its east or its north.
            turn = ROUND + (FACE if sides[0] == "s" and side in "we" else 0)
            stretch(scene, chance, side, -20 if far else turn, low, stones)
            stretch(scene, chance, side, high, long - turn if far else long + 20, stones)
        rounded(scene, sides, kinds(sides[1], main))
        return scene

    return build


# ------------------------------------------------------------------------------- the road's dirt ---


def gutter(side):
    """The dirt that lies in the road along a curb, four tiles of it, `side` the side of the road the curb is on."""

    def build():
        scene, chance, long = Ground(), random.Random("nsew".index(side) + 30), 4 * TILE
        clear(scene, long, long)
        knots = 32
        for level, (gray, reach, rough) in enumerate((("f2f2f2", 5.6, 1.6), ("dedede", 2.2, 0.9))):
            ragged = [reach + chance.uniform(-rough, rough) for _ in range(knots)]
            path = [(-long / knots, ragged[-1])] + [(k * long / knots, ragged[k % knots]) for k in range(knots + 2)]
            for (a, p), (b, q) in itertools.pairwise(path):
                ends = [(a, -0.5), (b, -0.5), (b, q), (a, p)]
                ring = {
                    "s": ends,
                    "n": [(u, DEEP - v) for u, v in ends][::-1],
                    "w": [(v, u) for u, v in ends][::-1],
                    "e": [(DEEP - v, u) for u, v in ends],
                }[side]
                scene.shape(ring, gray, 0.02 + level * 0.02, "soot")
        return scene

    return build


# ------------------------------------------------------------------------------- the paint ---


def painted(scene, chance, x0, x1, r0, r1, color=PAINT, worn=PAINT_WORN, wear=1.0):
    """A bar of thick paint, worn thin in places, off in a few, its rim nibbled."""
    scene.thing(0, 0)
    scene.slab(x0, x1, r0, r1, color, 0.25, 0.4, 0.15)
    area, wide, high = (x1 - x0) * (r1 - r0), x1 - x0, r1 - r0

    def worn_off(count, across, up, shade, z, kind, rim=False):
        for _ in range(round(count * wear)):
            a, b = min(chance.uniform(*across), wide * 0.4), min(chance.uniform(*up), high * 0.3)
            x, r = chance.uniform(x0 + a, x1 - a), chance.uniform(r0 + b, r1 - b)
            if rim and chance.random() < wide / (wide + high):
                r = chance.choice((r0, r1))
            elif rim:
                x = chance.choice((x0, x1))
            scene.shape(blob(chance, x, r, a, b, 9, 0.5), shade, z, kind)

    worn_off(area / 30, (0.8, 2.8), (0.4, 1.1), worn, 0.27, "solid")
    worn_off(area / 150, (0.4, 1.1), (0.3, 0.6), color, 0.29, "bare")
    worn_off((wide + high) / 14, (0.3, 1.0), (0.25, 0.6), color, 0.29, "bare", rim=True)


def paint(wide, high, bars, color=PAINT, worn=PAINT_WORN, seed=1, wear=1.0):
    """A piece of paint alone: `bars` as (x0, x1, r0, r1)."""

    def build():
        scene, chance = Ground(), random.Random(seed)
        clear(scene, wide, high)
        for bar in bars:
            painted(scene, chance, *bar, color, worn, wear)
        return scene

    return build


# Bars of one size and at one distance on either width of road, so a wider road has more of them.
ACROSS_BARS = [(3, WALK - 3, 16 * k + 3, 16 * k + 12) for k in range(ROAD_ACROSS // 16)]
UP_BARS = [(24 * k + 9, 24 * k + 23, 3, ROW - 3) for k in range(5)]


def dots(wide, high, upright):
    """The two dotted lines a crossing of the main road has, one at each edge of the way over it."""
    if upright:
        return [(x, x + 4, 16 * k + 5, 16 * k + 11) for x in (2, wide - 6) for k in range(high // 16)]
    return [(16 * k + 3, 16 * k + 12, r, r + 3) for r in (2, high - 5) for k in range(wide // 16)]


# ------------------------------------------------------------------------------- iron and tar ---


def around(scene, x0, x1, r0, r1):
    """The road round a hole, which hides what of the hole is too low to be seen over its near edge."""
    for a, b, c, d in ((-40, 72, -40, r0), (-40, 72, r1, 72), (-40, x0, r0, r1), (x1, 72, r0, r1)):
        scene.plane(a, b, c, d, ASPHALT, -0.02, "ground")


def lid(radius=8.5):
    """A round cover of cast iron in its frame: studs in rings round a plate, two holes to lift it by."""

    def build():
        scene = Ground()
        clear(scene, TILE, TILE)
        at, flat = (16.0, deep(16.0), 0.0), 1.0
        scene.thing(1.2, 1.0)
        scene.turned(
            at, [(radius + 2.4, 0.0), (radius + 2.4, 0.06), (0.0, 0.06)], "444147", 40, False
        )  # the tar round it
        scene.thing(0, 0)
        scene.turned(at, [(radius + 0.9, 0.0), (radius + 0.9, 0.3), (radius, 0.3), (radius, 0.1)], IRON, 40, False)
        scene.turned(at, [(radius, 0.08), (0.0, 0.08)], IRON_LOW, 40, False)
        scene.turned(at, [(radius - 0.5, 0.1), (radius - 0.6, 0.26), (0.0, 0.26)], IRON, 40, False)
        for ring in (2.1, 4.0, 5.9, 7.5):
            count = round(math.tau * ring / 2.1)
            for k in range(count):
                a = math.tau * (k + 0.5 * (ring > 3 and ring < 5)) / count
                x, y = at[0] + ring * math.cos(a), at[1] + ring * math.sin(a)
                scene.box((x - 0.55, y - 0.6, 0.2), (x + 0.55, y + 0.6, 0.55 * flat), IRON_HIGH, 0.15)
        for x in (-5.0, 5.0):
            scene.ball((at[0] + x, at[1], 0.3), (0.8, 0.9, 0.3), "26242a", around=10, down=6)
        return scene

    return build


def valve():
    """The small square cover of a water valve."""
    scene = Ground()
    clear(scene, TILE, TILE)
    scene.thing(1.0, 0.8)
    scene.slab(11, 21, 12.5, 19.5, IRON, 0.25, 0.4, 0.2)
    scene.thing(0, 0)
    scene.slab(12.2, 19.8, 13.4, 18.6, IRON_LOW, 0.3, 0.2)
    for a, b in itertools.product(range(3), range(2)):
        scene.slab(12.8 + a * 2.3, 14.6 + a * 2.3, 13.9 + b * 2.4, 15.8 + b * 2.4, IRON_HIGH, 0.45, 0.3, 0.15)
    return scene


def drain(side):
    """The drain in the road at a curb: a frame with bars over a dark shaft, longer along the curb than out from it."""

    def build():
        scene = Ground()
        wide, high = (22.0, 10.0) if side in "ns" else (13.0, 17.0)
        x0 = {"w": 1.0, "e": 2 * DEEP - 1.0 - wide}.get(side, (TILE - wide) / 2)
        r0 = {"s": 1.0, "n": 2 * DEEP - 1.0 - high}.get(side, (TILE - high) / 2)
        x1, r1 = x0 + wide, r0 + high
        around(scene, x0, x1, r0, r1)
        rim = 1.5
        scene.thing(1.2, 1.0)
        for a, b, c, d in ((x0, x1, r0, r0 + rim * 0.7), (x0, x1, r1 - rim * 0.7, r1),
                           (x0, x0 + rim, r0, r1), (x1 - rim, x1, r0, r1)):  # fmt: skip
            scene.slab(a, b, c, d, IRON, 0.2, 1.4, 0.2)
        scene.thing(0, 0)
        # The shaft: its back and sides, and the bottom in the dark.
        scene.box((x0 + 0.5, deep(r1) - 1.6, -13.0), (x1 - 0.5, deep(r1) - 1.0, -0.6), "3a3539")
        scene.box((x0 + 0.5, deep(r0) + 1.0, -13.0), (x0 + 1.0, deep(r1) - 1.0, -0.6), "332f34")
        scene.box((x1 - 1.0, deep(r0) + 1.0, -13.0), (x1 - 0.5, deep(r1) - 1.0, -0.6), "332f34")
        scene.box((x0 + 0.5, deep(r0) + 0.8, -13.0), (x1 - 0.5, deep(r1) - 1.0, -12.5), "2a282d")
        count = 6 if side in "ns" else 4
        for k in range(1, count):
            x = x0 + rim + (wide - 2 * rim) * k / count
            scene.slab(x - 0.75, x + 0.75, r0 + 0.5, r1 - 0.5, IRON, 0.1, 1.3, 0.2)
        middle = (r0 + r1) / 2
        scene.slab(x0 + 1, x1 - 1, middle - 0.6, middle + 0.6, IRON, 0.0, 1.0, 0.2)
        return scene

    return build


def patch(seed, wide, high, rows, color):
    """A place the road was opened at and closed again: newer tar, flat, its rim sealed."""

    def build():
        scene, chance = Ground(), random.Random(seed)
        clear(scene, wide, high)
        x0, x1, r0, r1 = 4, wide - 4, (high - rows) / 2, (high + rows) / 2
        across, up = 10, 5
        ring = [(x0 + (x1 - x0) * k / across, r0 + chance.uniform(-0.5, 0.5)) for k in range(across)]
        ring += [(x1 + chance.uniform(-0.5, 0.5), r0 + (r1 - r0) * k / up) for k in range(up)]
        ring += [(x1 - (x1 - x0) * k / across, r1 + chance.uniform(-0.5, 0.5)) for k in range(across)]
        ring += [(x0 + chance.uniform(-0.5, 0.5), r1 - (r1 - r0) * k / up) for k in range(up)]
        middle = ((x0 + x1) / 2, (r0 + r1) / 2)
        scene.shape([(x + math.copysign(0.9, x - middle[0]), r + math.copysign(0.7, r - middle[1])) for x, r in ring],
                    "403d43", 0.02)  # fmt: skip
        scene.shape(ring, color, 0.06)
        for _ in range(round((x1 - x0) * (r1 - r0) / 7)):
            x, r = chance.uniform(x0 + 1, x1 - 1), chance.uniform(r0 + 1, r1 - 1)
            scene.pebble(x, r, chance.uniform(0.4, 1.0), chance.choice(("4a474c", "444147", "4e4b50")))
        return scene

    return build


def seam(seed, high):
    """A crack in the road that was filled with tar, wandering over one tile or two."""

    def build():
        scene, chance = Ground(), random.Random(seed)
        clear(scene, TILE, high)
        x, path = 16.0 + chance.uniform(-5, 5), []
        for r in range(3, high - 2, 3):
            path.append((x, deep(r), 0.0))
            x = min(27.0, max(5.0, x + chance.uniform(-2.6, 2.6)))
        radii = [0.75 * min(1.0, 0.3 + 0.4 * min(k, len(path) - 1 - k)) for k in range(len(path))]
        scene.tube(path, radii, "3d3a40", 8)
        return scene

    return build


def plate():
    """A plate in the sidewalk over the cables under it, two leaves of ribbed steel in a frame."""
    scene = Ground()
    clear(scene, TILE, TILE)
    scene.thing(1.0, 0.8)
    scene.slab(5, 28, 9, 21, "857a6e", 0.12, 0.3, 0.1)
    scene.thing(0, 0)
    for k in range(2):
        x = 6 + k * 10.75
        scene.slab(x, x + 10.25, 9.8, 20.2, "7f766c", 0.2, 0.2, 0.1)
        for n in range(5):
            scene.slab(x + 1, x + 9.25, 11 + n * 1.8, 11.8 + n * 1.8, "8a8176", 0.35, 0.2, 0.12)
    return scene


# ---------------------------------------------------------------------------------- the damage ---


def crack(chance, at, turn, long, wide):
    """A crack's path from a point: places (x, r) with its half width, thinner to its end."""
    path, (x, r) = [], at
    steps = max(3, round(long / 2.2))
    for k in range(steps + 1):
        path.append((x, r, wide * (1.0 - 0.8 * k / steps)))
        turn += chance.uniform(-0.55, 0.55)
        x, r = x + 2.2 * math.cos(turn), r + 2.2 * math.sin(turn) * 0.72
    return path


DARK = "1d1a21"  # a crack's bottom, darker than the road and the setts too, or it is seen on the sidewalk alone


def opened(scene, path, color=DARK):
    """A crack as a groove."""
    for (a, p, u), (b, q, v) in itertools.pairwise(path):
        way = math.atan2(q - p, b - a)
        nx, nr = -math.sin(way), math.cos(way) * 0.8
        scene.shape(
            [(a - nx * u, p - nr * u), (b - nx * v, q - nr * v), (b + nx * v, q + nr * v), (a + nx * u, p + nr * u)],
            color,
            0.02,
        )
    for x, r, u in path:
        scene.shape(
            [(x + u * math.cos(math.tau * k / 7), r + u * 0.8 * math.sin(math.tau * k / 7)) for k in range(7)],
            color,
            0.021,
        )


def within(path, rim=1.0):
    """The path kept inside its tile, `rim` pixels from the edges."""
    far = TILE - rim
    return [(min(far, max(rim, x)), min(far, max(rim, r)), u) for x, r, u in path]


def chips(scene, chance, path, count):
    """Where the edge of a crack has broken off."""
    for _ in range(count):
        x, r, u = chance.choice(path[:-1])
        side = chance.choice((-1, 1)) * (u + 0.5)
        scene.shape(blob(chance, x + side, r + chance.uniform(-0.6, 0.6), 1.0, 0.7, 6), DARK, 0.022)


# Each has a place of its own in its tile, or a row of cracked tiles is a row of marks in line.
PLACES = ((11.0, 13.0), (21.0, 19.0), (14.0, 20.0), (19.0, 12.0), (12.0, 17.0), (20.0, 14.0))
HOLES = ((8.2, 6.8), (7.8, 7.4), (8.8, 6.6), (7.6, 6.6), (8.6, 7.0), (8.9, 6.4))  # half as wide and half as high


def cracked(level, seed):
    """A tile's damage, the same on sidewalk, road and alley: a hairline, or a crack with its branches."""

    def build():
        scene, chance = Ground(), random.Random(level * 100 + seed)
        clear(scene, TILE, TILE)
        scene.thing(0, 0)
        half, long, branches = (0.62, 16, 1) if level == 0 else (0.95, 23, 3)
        turn, (cx, cr) = chance.uniform(0, math.tau), PLACES[seed]
        start = (cx - math.cos(turn) * long * 0.45, cr - math.sin(turn) * long * 0.32)
        main = within(crack(chance, start, turn, long, half))
        opened(scene, main)
        for k in range(branches):
            at = main[len(main) * (k + 1) // (branches + 1)]
            side = chance.choice((-1, 1)) * chance.uniform(0.7, 1.2)
            opened(scene, within(crack(chance, at[:2], turn + side, long * 0.42, half * 0.8)))
        chips(scene, chance, main, 4 * level)
        return scene

    return build


def hole(seed):
    """A hole broken through the slab: the slab's edge, chipped pale where it is seen, the earth under it, the
    bottom in the dark with rubble and weeds on it, and cracks that run out from its rim."""

    def build():
        scene, chance = Ground(), random.Random(200 + seed)
        scene.thing(0, 0)
        (cx, cr), (wide, high) = PLACES[seed], HOLES[seed]
        ring = blob(chance, cx, cr, wide, high, 15, 0.42)
        n, floor = len(ring), [(cx + (x - cx) * f, deep(cr + (r - cr) * f), -0.02) for f in (1, 9) for x, r in ring]
        scene.add(floor, [(k, n + k, n + (k + 1) % n, (k + 1) % n) for k in range(n)], ASPHALT, kind="ground")
        # Cracks run on from it to three sides, as wide as the rim is torn there, and crumbs lie about. Thin ones look
        # like the legs of an insect, and two that lie level like the wings of a bird.
        first = chance.uniform(0, math.tau)
        for k in range(3):
            turn = first + math.tau * (k + chance.uniform(-0.2, 0.2)) / 3
            x, r = min(ring, key=lambda p: -math.cos(math.atan2(p[1] - cr, p[0] - cx) - turn))
            way = math.atan2(r - cr, x - cx)
            start = (x - 1.5 * math.cos(way), r - math.sin(way))
            torn = within(crack(chance, start, way, chance.uniform(5, 9), 1.15), 2.0)
            opened(scene, torn)
            chips(scene, chance, torn, 2)
        for _ in range(6):
            a, f = chance.uniform(0, math.tau), chance.uniform(1.1, 1.35)
            x, r = cx + wide * f * math.cos(a), cr + high * f * math.sin(a)
            if 1.5 < x < TILE - 1.5:
                scene.shape(blob(chance, x, r, 0.9, 0.6, 6), DARK, 0.022)
        rings = [(1.0, 0.0), (0.93, -0.5), (0.92, -3.0), (0.86, -3.1), (0.78, -6.5), (0.0, -7.0)]
        points = [(cx + (x - cx) * f, deep(cr + (r - cr) * f), z + 0.03) for f, z in rings for x, r in ring]
        for k, color in enumerate(("a69985", "756b61", "2c2627", "282324", "201c21")):
            faces = [(k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i) for i in range(n)]
            scene.add(points, faces, color)
        for _ in range(5):
            a, f = chance.uniform(0, math.tau), chance.uniform(0.2, 0.75)
            size = chance.uniform(0.7, 1.5)
            at = (cx + wide * f * math.cos(a), deep(cr + high * f * math.sin(a)), -6.6)
            scene.ball(
                at, (size, size * 0.9, size * 0.7), chance.choice(("453d3b", "383130", "3d3634")), around=7, down=5
            )
        for _ in range(chance.choice((1, 2, 3))):
            a = chance.uniform(0, math.tau)
            x, r = cx + wide * 0.5 * math.cos(a), cr + high * 0.45 * math.sin(a)
            for _ in range(6):
                tip = (x + chance.uniform(-2.2, 2.2), deep(r) + chance.uniform(-1, 1), chance.uniform(-2.5, 0.5))
                scene.tube([(x, deep(r), -6.8), tip], [0.45, 0.15], chance.choice(("5d6b41", "6a784a")), 5)
        return scene

    return build


# ------------------------------------------------------------------------------------ the paths ---

PATH, PATH_LIGHT, PATH_DARK, RIM = "b59b70", "cab084", "957d56", "6b5846"
LOW_STONE = "7f756a"  # the edge of a lawn, darker than the sidewalk beside it
LAWN = 12  # the lawn beside a path on its two tiles


def gravel(scene, chance, rings, spots):
    """A level of warm gravel with a rim of bricks on edge round it: `rings` as (inner, outer) corners."""
    scene.thing(0, 0)
    for inner, outer in rings:
        scene.shape(outer, RIM, 0.25)
        scene.shape(inner, PATH, 0.3)
    for x, r in spots:
        color, size = chance.choice((PATH_LIGHT, PATH_DARK, PATH_LIGHT, "a58c62")), chance.uniform(0.5, 1.3)
        scene.pebble(x, r, size, color)


def box_ring(x0, x1, r0, r1):
    return [(x0, r0), (x1, r0), (x1, r1), (x0, r1)]


def path(upright):
    """Four tiles of a park's path, two tiles wide with its lawn."""

    def build():
        scene, chance, long = Ground(), random.Random(41 + upright), 4 * TILE
        size = (LONG, long) if upright else (long, LONG)
        clear(scene, *size)
        a, b = LAWN, LONG - LAWN
        spots = []
        for _ in range(900):
            along, over = chance.uniform(0, long), chance.uniform(a + 2.5, b - 2.5)
            for shift in (-long, 0, long):
                if -10 < along + shift < long + 10:
                    spots.append((over, along + shift) if upright else (along + shift, over))
        rims = []
        for grow in (0.0, -2.0):
            x = (a - grow, b + grow, -30, long + 30)
            rims.append(box_ring(*x) if upright else box_ring(x[2], x[3], x[0], x[1]))
        gravel(scene, chance, [(rims[1], rims[0])], spots)
        return scene

    return build


def clearing():
    """The place in a park's middle where its two paths meet, six tiles by six: a bed stands in it."""
    scene, chance, long = Ground(), random.Random(44), 6 * TILE
    clear(scene, long, long)
    middle, half = long / 2, TILE - LAWN

    def outline(grow):
        """The round place with the four paths running out of it, each as wide as a path all along."""
        wide, high, lane = 84.0 + grow, 60.0 + grow * 0.7, half + grow
        first, last, steps = math.asin(lane / high), math.acos(lane / wide), 24
        ring = []
        for sx, sr, back in ((1, 1, False), (-1, 1, True), (-1, -1, False), (1, -1, True)):
            arc = [first + (last - first) * k / steps for k in range(steps + 1)]
            part = [(long, lane), *((wide * math.cos(a), high * math.sin(a)) for a in arc), (lane, long)]
            ring += [(middle + sx * x, middle + sr * r) for x, r in (reversed(part) if back else part)]
        return ring

    spots = []
    for _ in range(3400):
        x, r = chance.uniform(0, long), chance.uniform(0, long)
        if math.hypot((x - middle) / 81, (r - middle) / 58) < 1 or min(abs(x - middle), abs(r - middle)) < half - 2.5:
            spots.append((x, r))
    gravel(scene, chance, [(outline(-2.0), outline(0.0))], spots)
    return scene


def mouth(side):
    """The row of dark setts across a path's end where it leaves the sidewalk, on that side of the park."""

    def build():
        scene, chance = Ground(), random.Random("nsew".index(side) + 80)
        clear(scene, LONG, LONG)
        scene.thing(0, 0)
        across = side in "ns"
        long, count = LONG - 2 * LAWN, 5 if across else 6
        first = {"n": TILE - 6, "e": TILE - 7}.get(side, 0)
        scene.plane(*((LAWN, LONG - LAWN, first, first + 6) if across else (first, first + 7, LAWN, LONG - LAWN)),
                    "3f3b3f", 0.35)  # fmt: skip
        for k in range(count):
            a, b = LAWN + long * k / count + 0.4, LAWN + long * (k + 1) / count - 0.4
            ring = (a, b, first + 0.5, first + 5.5) if across else (first + 0.5, first + 6.5, a, b)
            scene.slab(*ring, chance.choice(("68636a", "6d686e", "635e65")), 0.9, 0.6, 0.35)
        return scene

    return build


def lawn_edge(side):
    """The low stone between a park's lawn and the sidewalk, two tiles of it."""

    def build():
        scene = Ground()
        clear(scene, LONG, LONG)
        scene.thing(1.0, 0.0)
        for k in range(-1, 3):
            a, b = k * TILE + 0.4, (k + 1) * TILE - 0.4
            if side in "ns":
                r = 0 if side == "s" else TILE - 4
                scene.slab(a, b, r, r + 4, LOW_STONE, 0.8, 1.4, 0.4)
            else:
                x = 0 if side == "w" else TILE - 5
                scene.slab(x, x + 5, a, b, LOW_STONE, 0.8, 1.4, 0.4)
        return scene

    return build


# ---------------------------------------------------------------------------------- the list ---

LIES, STANDS = (LONG, TILE), (TILE, LONG)  # two tiles along a street running across, and along one running up
PIECES, CUT = {}, {}


def lengths(name, build, count, across, rows=DEEP):
    """A piece that lies along a street, `count` tiles of it, cut into as many."""
    PIECES[name] = (build, (count * TILE, rows) if across else (rows, count * TILE))
    CUT[name] = count


for where in "nsew":
    length = LIES if where in "ns" else STANDS
    lengths(f"curb_{where}", curb(where), 2, where in "ns")
    PIECES[f"ramp_{where}"] = (ramped(where), (WALK, ROW))
    if where in "ew":  # the main road runs up the screen
        lengths(f"curb_main_{where}", curb(where, True), 2, False)
        PIECES[f"ramp_main_{where}"] = (ramped(where, True), (WALK, ROW))
    lengths(f"gutter_{where}", gutter(where), 4, where in "ns")
    PIECES[f"drain_{where}"] = (drain(where), (TILE, 2 * DEEP) if where in "ns" else (2 * DEEP, TILE))
    PIECES[f"lawn_edge_{where}"] = (lawn_edge(where), length)
    PIECES[f"mouth_{where}"] = (mouth(where), length)
for where in ("nw", "ne", "sw", "se"):
    PIECES[f"corner_{where}"] = (corner(where), (WALK, ROW))
    PIECES[f"corner_main_{where}"] = (corner(where, True), (WALK, ROW))
GOLD = {"color": YELLOW, "worn": YELLOW_WORN}
MIDDLE = 12  # the pieces that lie on the middle of a road are so deep
lengths("line_across", paint(64, MIDDLE, [(15, 49, 4, 8)], **GOLD, seed=51), 2, True, MIDDLE)
lengths("line_up", paint(MIDDLE, 64, [(4, 8, 17, 47)], **GOLD, seed=52), 2, False, MIDDLE)
lengths("line_main", paint(MIDDLE, 64, [(2, 5, -9, 73), (7, 10, -9, 73)], **GOLD, seed=53, wear=0.6), 2, False, MIDDLE)
OVER_ACROSS, OVER_UP = (WALK, ROAD_ACROSS), (ROAD_UP, ROW)  # the ways over the street running across and the one running up
for letter, seed in (("a", 66), ("b", 70)):
    PIECES[f"crossing_across_{letter}"] = (paint(*OVER_ACROSS, ACROSS_BARS, seed=seed, wear=0.7), OVER_ACROSS)
for letter, seed in (("a", 65), ("b", 69)):
    PIECES[f"crossing_up_{letter}"] = (paint(*OVER_UP, UP_BARS, seed=seed, wear=0.7), OVER_UP)
PIECES["crossing_main_up"] = (paint(*OVER_UP, dots(*OVER_UP, False), **GOLD, seed=56, wear=0.6), OVER_UP)
PIECES["crossing_main_across"] = (paint(*OVER_ACROSS, dots(*OVER_ACROSS, True), **GOLD, seed=57, wear=0.6), OVER_ACROSS)
# Where a car waits before a crossing, on its own half of the road, named by the way it drives.
HALF_UP, HALF_ACROSS = ROAD_UP // 2, ROAD_ACROSS // 2
PIECES["stop_north"] = (paint(HALF_UP, TILE, [(6, HALF_UP - 4, 25, 29)], seed=58), (HALF_UP, TILE))
PIECES["stop_south"] = (paint(HALF_UP, TILE, [(4, HALF_UP - 6, 3, 7)], seed=59), (HALF_UP, TILE))
PIECES["stop_east"] = (paint(TILE, HALF_ACROSS, [(24, 29, 4, HALF_ACROSS - 4)], seed=60), (TILE, HALF_ACROSS))
PIECES["stop_west"] = (paint(TILE, HALF_ACROSS, [(3, 8, 4, HALF_ACROSS - 4)], seed=61), (TILE, HALF_ACROSS))
PIECES["lid"] = (lid(), (TILE, TILE))
PIECES["valve"] = (valve, (TILE, TILE))
PIECES["plate"] = (plate, (TILE, TILE))
for name, how in {
    "a": (71, 64, 32, 22, "454247"),
    "b": (72, 96, 32, 24, "47444a"),
    "c": (73, 32, 64, 46, "454247"),
}.items():
    PIECES[f"patch_{name}"] = (patch(*how), how[1:3])
for name, how in {"a": (75, 64), "b": (76, 64)}.items():
    PIECES[f"seam_{name}"] = (seam(*how), (TILE, how[1]))
for k, letter in enumerate("abcdef"):
    PIECES[f"hairline_{letter}"] = (cracked(0, k), (TILE, TILE))
    PIECES[f"cracked_{letter}"] = (cracked(1, k), (TILE, TILE))
    PIECES[f"broken_{letter}"] = (hole(k), (TILE, TILE))
PIECES["path_up"] = (path(True), (LONG, 4 * TILE))
PIECES["path_across"] = (path(False), (4 * TILE, LONG))
PIECES["clearing"] = (clearing, (6 * TILE, 6 * TILE))

# ----------------------------------------------------------------------------------- the alleys ---

ALLEY = 2 * TILE  # how wide an alley is
RUN, THRESHOLD = 12, 10  # how wide its gutter is, and the row of stones across its mouth
LAID, LAID_DARK, WET = ("595243", "5b5445", "575042"), "3f3a2f", "494236"


def alley_gutter(up):
    """The shallow gutter down the middle of an alley, two tiles of it: a line of long flat stones on either side, and
    between them the dark hollow the water runs in."""
    scene, chance, long = Ground(), random.Random(90 + up), 2 * TILE
    wide, high = (RUN, long) if up else (long, RUN)
    clear(scene, wide, high)
    scene.thing(0, 0)

    def lay(a, b, c, d, color, top, **how):
        """A slab from `a` to `b` across the gutter and `c` to `d` along it."""
        scene.slab(*((a, b, c, d) if up else (c, d, a, b)), color, top, **how)

    lay(1, RUN - 1, -8, long + 8, LAID_DARK, 0.05, thick=0.3, cut=0.0)
    lay(3.6, RUN - 3.6, -8, long + 8, WET, 0.12, thick=0.2, cut=0.0)
    lay(5.2, RUN - 5.2, -8, long + 8, LAID_DARK, 0.2, thick=0.2, cut=0.0)
    for a, b, first in ((0.5, 3.6, 0.0), (RUN - 3.6, RUN - 0.5, 8.0)):
        for k in range(-1, long // 16 + 1):
            c = first + k * 16
            shade = chance.choice(LAID)
            for again in (c, c + long, c - long):
                if -20 < again < long + 20 and 0 <= k < long // 16:
                    lay(a, b, again + 0.3, again + 15.7, shade, 0.4, thick=0.5, cut=0.25)
    return scene


def alley_drain():
    """The drain in an alley's gutter: a round iron grate, which from here is a flat oval as the covers in the road are."""
    scene, chance, middle = Ground(), random.Random(94), TILE / 2
    clear(scene, TILE, TILE)

    def oval(wide, z, color):
        turns = [math.tau * k / 40 for k in range(40)]
        scene.shape([(middle + wide * math.cos(a), middle + wide * S * math.sin(a)) for a in turns], color, z)

    scene.thing(0, 0)
    damp = blob(chance, middle, middle, 13.0, 9.0, 18, 0.2)
    scene.shape(damp, "4d4638", 0.42)
    oval(9.6, 0.5, LAID_DARK)
    oval(9.0, 0.56, IRON)
    oval(7.6, 0.6, "2a282d")
    for k in range(-2, 3):
        x = middle + 2.9 * k
        far = math.sqrt(max(7.9**2 - (2.9 * k) ** 2, 0.0)) * S
        scene.slab(x - 0.75, x + 0.75, middle - far, middle + far, IRON, 0.9, 0.3, 0.1)
    scene.slab(middle - 7.7, middle + 7.7, middle - 0.6, middle + 0.6, IRON, 0.85, 0.3, 0.1)
    return scene


def alley_mouth(side):
    """The row of broad flat stones across an alley where the sidewalk meets it, on that side of the alley."""

    def build():
        scene, chance = Ground(), random.Random(95 + "nsew".index(side))
        across = side in "ns"
        clear(scene, *((ALLEY, THRESHOLD) if across else (THRESHOLD, ALLEY)))
        scene.thing(0, 0)
        ends = (-8, ALLEY + 8, 0.0, THRESHOLD) if across else (0.0, THRESHOLD, -8, ALLEY + 8)
        scene.slab(*ends, LAID_DARK, 0.05, 0.3, 0.0)
        count = 4
        for k in range(count):
            a, b = ALLEY * k / count + 0.4, ALLEY * (k + 1) / count - 0.4
            ring = (a, b, 0.8, THRESHOLD - 0.8) if across else (0.8, THRESHOLD - 0.8, a, b)
            scene.slab(*ring, chance.choice(("7d7464", "79705f", "807767")), 0.5, 0.5, 0.35)
        return scene

    return build


lengths("alley_gutter_up", lambda: alley_gutter(True), 2, False, RUN)
lengths("alley_gutter_across", lambda: alley_gutter(False), 2, True, RUN)
PIECES["alley_drain"] = (alley_drain, (TILE, TILE))
for where in "nsew":
    PIECES[f"alley_mouth_{where}"] = (alley_mouth(where), (ALLEY, THRESHOLD) if where in "ns" else (THRESHOLD, ALLEY))
