"""What grows in a frame: hedges a tile deep in two heights, in pieces that join, the stone post beside a way in, and
flower beds."""

import math
import random

from drawing import S
from stand import flat
from trees import tuft

TAU = math.tau
WEST, EAST, NORTH, SOUTH = 1, 2, 4, 8  # the sides a piece of hedge goes on at
HALF_X, HALF_Y = 16.0, 12.0 / S  # half a tile: 32 wide and 24 rows deep
HEIGHTS = {"hedge": 30.0, "hedge_low": 15.0}
BODY = "34492d"  # under the leaves
TOP, SIDE = ("4a6a39", "5a7e44", "6d924f"), ("33502d", "3d5b34", "49693b")  # leaves, the dark ones first
POST, POST_CAP, POST_LOW = "b7aa94", "c6baa4", "a1947f"
ROOM_X, ROOM_Y = 14.0, 9.0 / S  # what a hedge leaves free of its last tile for a post
EARTH, EARTH_DARK, EARTH_LIGHT = "5d4a3c", "483a30", "705a47"
EDGE_STONE, EDGE_STONE_DARK = "a99f8d", "8f8675"


def hedge(scene, links, high, seed=1, gate=False):
    """A clipped hedge on a whole tile. At a side it goes on at, its leaves are those every other piece has there, so any
    two pieces join. With `gate` it is the last one before a way in and stops short of its tile's end, where a post
    stands."""
    flat(scene)
    over = 6.0
    x0, x1 = -HALF_X - (over if links & WEST else -1.2), HALF_X + (over if links & EAST else -1.2)
    y0, y1 = -HALF_Y - (over if links & SOUTH else -1.2), HALF_Y + (over if links & NORTH else -1.2)
    if gate:
        x0, x1 = x0 + ROOM_X * (links == EAST), x1 - ROOM_X * (links == WEST)
        y0, y1 = y0 + ROOM_Y * (links == NORTH), y1 - ROOM_Y * (links == SOUTH)
    scene.thing(4, 0)
    scene.box((x0 + 1, y0 + 1, 0.0), (x1 - 1, y1 - 1, high - 1.0), BODY, 2.5)
    groups, size = {}, 2.3

    def leaf(chance, at, out, tones):
        roll = chance.random()
        tone = tones[0 if roll < 0.2 else 1 if roll < 0.7 else 2]
        points, faces = groups.setdefault(tone, ([], []))
        first = len(points)
        points += tuft(chance, at, out, size * chance.uniform(0.85, 1.2))
        faces += [(first + i, first + (i + 1) % 4, first + 4) for i in range(4)]

    def field(name, a0, a1, b0, b1, put, span):
        """Leaves over a flat, the ones near a tile's edge from a number every piece shares."""
        step = 1.75
        for i in range(math.ceil(a0 / step), math.floor(a1 / step) + 1):
            near = abs(abs(i * step) - span) < 3.6
            # What lies past the edge is what the next tile has there.
            same = i if not near else (round(i - 2 * span / step) if i > 0 else i)
            for j in range(math.ceil(b0 / step), math.floor(b1 / step) + 1):
                chance = random.Random(f"{name} {same} {j} {0 if near else seed}")
                a, b = (i + chance.uniform(-0.45, 0.45)) * step, (j + chance.uniform(-0.45, 0.45)) * step
                if a0 <= a <= a1 and b0 <= b <= b1:
                    at, out = put(a, b, chance.uniform(-0.5, 0.4))
                    leaf(
                        chance,
                        at,
                        (
                            out[0] + chance.uniform(-0.5, 0.5),
                            out[1] + chance.uniform(-0.5, 0.5),
                            out[2] + chance.uniform(-0.3, 0.3),
                        ),
                        SIDE,
                    )

    top_y = 2 * HALF_Y / 1.75

    def top():
        for i in range(math.ceil(x0 / 1.75), math.floor(x1 / 1.75) + 1):
            for j in range(math.ceil(y0 / 1.75), math.floor(y1 / 1.75) + 1):
                near_x, near_y = abs(abs(i * 1.75) - HALF_X) < 3.6, abs(abs(j * 1.75) - HALF_Y) < 3.6
                p = round(i - 2 * HALF_X / 1.75) if near_x and i > 0 else i
                q = round(j - top_y) if near_y and j > 0 else j
                chance = random.Random(f"top {p} {q} {0 if near_x or near_y else seed}")
                x, y = (i + chance.uniform(-0.45, 0.45)) * 1.75, (j + chance.uniform(-0.45, 0.45)) * 1.75
                rim = min(x - x0 if not links & WEST else 9, x1 - x if not links & EAST else 9,
                          y - y0 if not links & SOUTH else 9, y1 - y if not links & NORTH else 9)  # fmt: skip
                if rim < 0.2:
                    continue
                down = 2.2 * max(0.0, 1 - rim / 2.6) ** 2
                leaf(chance, (x, y, high - down + chance.uniform(-0.5, 0.5)),
                     (chance.uniform(-0.5, 0.5), chance.uniform(-0.5, 0.5), 1.2), TOP)  # fmt: skip

    top()
    if not links & SOUTH:
        field(
            "south",
            x0 + 0.5,
            x1 - 0.5,
            0.6,
            high - 1.4,
            lambda a, b, o: ((a, y0 + o + 0.4, b), (0, -1.2, 0.25)),
            HALF_X,
        )
    for side, x in ((WEST, x0), (EAST, x1)):
        if not links & side:
            way = -1 if side == WEST else 1
            field(
                f"side{side}",
                y0 + 0.5,
                y1 - 0.5,
                0.6,
                high - 1.4,
                lambda a, b, o, x=x, way=way: ((x - way * (o + 0.4), a, b), (way * 1.2, 0, 0.25)),
                HALF_Y,
            )
    for tone, (points, faces) in groups.items():
        scene.add(points, faces, tone)
    west, east = -16 - (0 if links & WEST else 2), 16 + (0 if links & EAST else 2)
    return west, -14, (east - west, math.ceil(high * 0.766) + 29)


def gatepost(scene):
    """A square stone post with a foot and a low pointed cap, higher than the hedge whose end it stands at."""
    flat(scene)
    scene.thing(4, 2)
    high = HEIGHTS["hedge"] + 7
    scene.box((-7, -7, 0), (7, 7, 5), POST_LOW, 0.8)
    scene.box((-5.2, -5.2, 4), (5.2, 5.2, high), POST_LOW)
    for k in range(4):
        low, top = 5 + (high - 5) * k / 4, 5 + (high - 5) * (k + 1) / 4
        scene.box((-5.8, -5.8, low + 0.5), (5.8, 5.8, top), POST, 0.6)
    scene.box((-7.6, -7.6, high), (7.6, 7.6, high + 3), POST_CAP, 0.8)
    ring = [(x, y, high + 3) for x, y in ((-6, -6), (6, -6), (6, 6), (-6, 6))]
    scene.add([*ring, (0, 0, high + 7)], [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)], POST_CAP)


def stones(scene, outline, wide=4.4, high=3.0):
    """A kerb of stones along a closed line of points."""
    n = len(outline)
    for k, (a, b) in enumerate(zip(outline, [*outline[1:], outline[0]], strict=True)):
        long = math.dist(a, b)
        ux, uy = (b[0] - a[0]) / long, (b[1] - a[1]) / long
        px, py = -uy * wide / 2, ux * wide / 2
        g = 0.22
        ring = [(a[0] + ux * g + px, a[1] + uy * g + py), (a[0] + ux * g - px, a[1] + uy * g - py),
                (b[0] - ux * g - px, b[1] - uy * g - py), (b[0] - ux * g + px, b[1] - uy * g + py)]  # fmt: skip
        points = [(x, y, 0.0) for x, y in ring] + [(x, y, high) for x, y in ring]
        faces = [(4, 5, 6, 7), *((i, (i + 1) % 4, 4 + (i + 1) % 4, 4 + i) for i in range(4))]
        scene.add(points, faces, EDGE_STONE if (k * 7) % n % 3 else EDGE_STONE_DARK)


# Each kind of flower: its petals, their middle, its leaves and how high it stands.
FLOWERS = {
    "daisy": ("e9e4d4", "c9a95a", "5d7b49", 5.0),
    "lavender": ("8f7fb0", "7a6a9d", "6c8463", 8.0),
    "rose": ("c58a97", "a96d7d", "4c6b42", 7.0),
    "cornflower": ("6d86b8", "56709f", "5d7b49", 6.5),
}


def plants(scene, chance, spots, kind):
    """A patch of one kind of flower."""
    petal, middle, leaf, high = FLOWERS[kind]
    for x, y, z in spots:
        tall = high * chance.uniform(0.85, 1.2)
        scene.ball((x, y, z + tall * 0.36), (2.3, 2.3, tall * 0.42), leaf, around=9, down=6)
        if kind == "lavender":
            for _ in range(3):
                dx, dy = chance.uniform(-1.4, 1.4), chance.uniform(-1.4, 1.4)
                scene.ball(
                    (x + dx, y + dy, z + tall), (0.65, 0.65, 2.0), chance.choice((petal, middle)), around=7, down=5
                )
        else:
            for dx, dy in ((-1.1, 0.5), (1.2, -0.4)):
                top = z + tall * chance.uniform(0.78, 1.0)
                scene.ball((x + dx, y + dy, top), (1.25, 1.25, 0.8), petal, around=8, down=5)
                scene.ball((x + dx, y + dy - 0.2, top + 0.6), (0.5, 0.5, 0.4), middle, around=6, down=4)


def scattered(chance, inside, reach, apart):
    """Points inside a shape, none nearer to another than `apart`."""
    found = []
    for _ in range(4000):
        at = chance.uniform(-reach[0], reach[0]), chance.uniform(-reach[1], reach[1])
        if inside(*at) and all(math.dist(at, other) >= apart for other in found):
            found.append(at)
    return sorted(found, key=lambda p: -p[1])


def round_bed(scene, r=27.0):
    """A round bed: rings of one flower each round a small clipped bush, the earth heaped toward the middle."""
    flat(scene)
    chance = random.Random(5)
    scene.thing(2.5, 0)
    stones(scene, [(r * math.cos(-TAU * k / 22), r * math.sin(-TAU * k / 22)) for k in range(22)])
    scene.thing(0, 0)
    scene.turned((0, 0, 0), [(r - 1, 0.0), (r - 1, 1.5), (r * 0.6, 4.0), (0.1, 5.4)], EARTH, 30)
    heap = lambda d: 1.5 + 3.9 * (1 - d / r)  # noqa: E731
    for low, high, kind in ((18.2, 24.0, "daisy"), (10.6, 16.6, "lavender")):
        scene.thing(1.5, 0)
        spots = scattered(chance, lambda x, y, a=low, b=high: a < math.hypot(x, y) < b, (r, r), 3.7)
        plants(scene, chance, [(x, y, heap(math.hypot(x, y))) for x, y in spots], kind)
    from trees import LINDEN, clump

    clump(scene, chance, (0, 0, 12), (8, 8, 8), LINDEN, 2.0)


def long_bed(scene, wide=64.0, deep=26.0):
    """A bed of two meters and a half along a path: three kinds of flower in drifts."""
    flat(scene)
    chance, w, d = random.Random(15), wide / 2, deep / 2
    line = [(-w + 1.3 + k * (wide - 2.6) / 10, -d) for k in range(11)] + [
        (w - 1.3, -d + deep * k / 4) for k in range(1, 5)
    ]
    line += [(w - 1.3 - k * (wide - 2.6) / 10, d) for k in range(1, 11)] + [
        (-w + 1.3, d - deep * k / 4) for k in range(1, 4)
    ]
    scene.thing(2.5, 0)
    stones(scene, line)
    scene.thing(0, 0)
    scene.box((-w + 1.5, -d + 0.5, 0.0), (w - 1.5, d - 0.5, 2.2), EARTH, 1.0)
    for _ in range(70):
        x, y = chance.uniform(-w + 4, w - 4), chance.uniform(-d + 3, d - 3)
        scene.ball((x, y, 2.2), (1.0, 1.0, 0.5), chance.choice((EARTH_DARK, EARTH_LIGHT)), around=7, down=4)
    for a, b, kind in ((-w + 4, -11.5, "rose"), (-9.5, 10, "cornflower"), (12, w - 4, "daisy")):
        scene.thing(1.5, 0)
        middle, half = (a + b) / 2, (b - a) / 2
        spots = scattered(chance, lambda x, _y, h=half: abs(x) < h, (half, d - 3.4), 4.0)
        plants(scene, chance, [(middle + x, y, 2.0) for x, y in spots], kind)


THINGS, CUTS = {}, {}
PIECES = {"across": 3, "up": 12, "end_west": 2, "end_east": 1, "end_north": 8, "end_south": 4,
          "corner_north_west": 10, "corner_north_east": 9, "corner_south_west": 6, "corner_south_east": 5}  # fmt: skip
for _kind, _high in HEIGHTS.items():
    for _name, _links in PIECES.items():
        for _letter, _seed in (("_a", 1), ("_b", 2), ("_c", 3)) if _links in (3, 12) else (("", 1),):
            _full = f"{_kind}_{_name}{_letter}"
            _gate = _kind == "hedge" and _name.startswith("end_")
            THINGS[_full] = lambda s, n=_links, h=_high, k=_seed, g=_gate: hedge(s, n, h, k, g)
            CUTS[_full] = (bool(_links & SOUTH), bool(_links & NORTH), HALF_Y)
THINGS |= {"gatepost": gatepost, "round_bed": round_bed, "long_bed": long_bed}
