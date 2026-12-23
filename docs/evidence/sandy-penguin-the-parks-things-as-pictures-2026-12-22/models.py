"""What a park needs that the street's furniture had no model of: the hedge 32 pixels deep, the larger fountain, the water
that moves in both fountains, and the pond with its reeds.

Everything is built in the furniture's unit, 4 cm and one pixel across the picture; x runs east, y north, z up, and the middle
of a foot is at (0, 0, 0). A distance on the ground is the same east as north; that a depth shows at 0.643 is the camera's.
"""

import math
import random
import sys
from pathlib import Path

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(EVIDENCE / "sandy-penguin-the-streets-furniture-2026-12-19"))

from stand import S, Scene, flat  # noqa: E402, I001  (it puts the folders of the others on the path)
import garden  # noqa: E402
import square  # noqa: E402
from drawing import blend  # noqa: E402
from square import STONE, STONE_DARK, WATER, WATER_DARK, WATER_LIGHT, ringed  # noqa: E402

TAU = math.tau

# ---------------------------------------------------------------------------------- the hedge ---

DEEP = 32  # a park's tile, in rows of the picture
garden.HALF_Y = DEEP / 2 / S  # `garden.hedge()` reads it when it builds, and builds the rest to it


TILE = 32  # a block's tile, along the hedge
# How long the other tiles of a park's rim are, those of the street a larger park has taken in: across the picture the tiles of a
# street that ran up it, up the picture those of one that ran across. They are the city's (`StreetSection`), and
# `tests/test_park_things.gd` holds that there is a piece for each it has.
LONGER = {"across": (40, 44), "up": (36, 48)}
# How far from the way in the middle of a gatepost stands, in px of the picture, for a hedge that runs across and one that runs up.
POST = {"across": 8, "up": 5}
TURNS = "abc"  # the pictures of a straight piece


class Piece:
    """One tile of hedge by the name of its picture: `hedge_across_a`, `hedge_low_up_48_b`, `hedge_end_west_40`."""

    def __init__(self, kind, shape, long=TILE, turn=""):
        self.kind, self.shape, self.long, self.turn = kind, shape, long, turn
        self.links = garden.PIECES[shape]
        self.straight = self.links in (garden.WEST | garden.EAST, garden.NORTH | garden.SOUTH)
        self.upright = self.links in (garden.NORTH, garden.SOUTH, garden.NORTH | garden.SOUTH)
        self.on_its_tile = f"{kind}_{shape}" + (f"_{long}" if long != TILE else "")  # what its three pictures share
        self.name = self.on_its_tile + (f"_{turn}" if turn else "")

    def post(self):
        """Where the gatepost stands beside a high hedge's end, from the middle of its tile, right and down in the picture."""
        if self.kind != "hedge" or not self.shape.startswith("end_"):
            return None
        far = self.long // 2 - POST["up" if self.upright else "across"]
        return {garden.WEST: (far, 0), garden.EAST: (-far, 0), garden.NORTH: (0, far), garden.SOUTH: (0, -far)}[self.links]

    def cut(self):
        """How far north of its middle its tile ends, and whether it goes on to the south and to the north, where its picture ends there."""
        half = (self.long if self.upright else DEEP) / 2 / S
        return half, bool(self.links & garden.SOUTH), bool(self.links & garden.NORTH)

    def build(self, scene):
        """Builds it, and answers the canvas that holds it."""
        if self.long == TILE:
            west, _foot, (wide, tall) = of_a_block(scene, self.kind, self.shape, TURNS.find(self.turn or "a"))
        else:
            west, _foot, (wide, tall) = self._of_two(scene)
        if self.upright:
            return west, -self.long // 2 - 2, (wide, tall - 29 + self.long + 5)
        more = self.long - TILE
        return west - more // 2, -DEEP // 2 - 2, (wide + more, tall - 29 + DEEP + 5)

    def _of_two(self, scene):
        """A longer piece is two of a block's tile that lie over each other, the half of each on its own side: so its ends are those
        every other piece has there, and any two join."""
        run, turn = "up" if self.upright else "across", TURNS.find(self.turn or "a")
        low, high = (run, turn), (run, (turn + 1) % 3)  # the western or southern half, and the other
        if self.shape in ("end_west", "end_south"):
            low = (self.shape, 0)
        elif self.shape in ("end_east", "end_north"):
            high = (self.shape, 0)
        aside, canvases = (self.long - TILE) / 2, []
        flat(scene)
        scene.thing(4, 0)
        for way, (shape, letter) in ((-1, low), (1, high)):
            half = Scene()
            canvases.append(of_a_block(half, self.kind, shape, letter))
            dx, dy = (0, way * aside / S) if self.upright else (way * aside, 0)
            for (_thing, color, smooth, kind), (points, faces) in half.parts.items():
                if kind == "ground":
                    continue
                points = [(x + dx, y + dy, z) for x, y, z in points]
                if color == garden.BODY:  # each half's ends a little past the middle, inside the other's
                    points = [(x, way * max(way * y, -2.0), z) if self.upright else (way * max(way * x, -2.0), y, z) for x, y, z in points]
                else:  # leaves, of five points each
                    points = [p for n in range(0, len(points), 5) if (points[n + 4][1 if self.upright else 0] >= 0) == (way > 0)
                              for p in points[n : n + 5]]  # fmt: skip
                    faces = [(n + i, n + (i + 1) % 4, n + 4) for n in range(0, len(points), 5) for i in range(4)]
                scene.add(points, faces, color, smooth, kind)
        west = min(one[0] for one in canvases)
        return west, 0, (max(one[0] + one[2][0] for one in canvases) - west, canvases[0][2][1])


def of_a_block(scene, kind, shape, turn):
    """`garden.py`'s own piece, on a tile as deep as a park's."""
    gate = kind == "hedge" and shape.startswith("end_")
    return garden.hedge(scene, garden.PIECES[shape], garden.HEIGHTS[kind], turn + 1, gate)


def _pieces():
    for kind in garden.HEIGHTS:
        for shape in garden.PIECES:
            plain = Piece(kind, shape)
            longer = () if shape.startswith("corner_") else LONGER["up" if plain.upright else "across"]
            for long in (TILE, *longer):
                for turn in TURNS if plain.straight else ("",):
                    piece = Piece(kind, shape, long, turn)
                    yield piece.name, piece


HEDGES = dict(_pieces())


# ---------------------------------------------------------------------------------- the fountains ---

# How the water is shown: how long each picture stands, how many pictures there are from one breath of wind at a place on the pond
# to the next there, and how many after a place the next one has its own.
TIMES = {"picture_seconds": 0.11, "breath_every": 34, "breath_step": 11}
FRAMES = 6  # pictures of a fountain's water; the last goes on into the first
FOAM, FALL_LIGHT, FALL_DARK, JET = "cfe0df", "bfd6d8", "a9c6cb", "c6dbdc"
MOVING = {FOAM, FALL_LIGHT, FALL_DARK, JET, WATER_DARK, WATER_LIGHT}  # the colors of `square.fountain()`'s water but its level


def rings(scene, z, start, end, count, phase):
    """Low rings that run out over the basin from where the water falls in, each broken in a few places."""
    for i in range(count):
        t = (i + phase) / count
        r, wide = start + (end - start) * t, 0.55 * math.sin(math.pi * min(t * 1.15 + 0.08, 1.0)) + 0.12
        scene.thing(0, 0)
        for k in range(11):
            if k % 4 != 3:
                a0 = TAU * k / 11 + 0.4 * i
                line = [(r * math.cos(a0 + n * 0.09), r * math.sin(a0 + n * 0.09), z) for n in range(6)]
                scene.tube(line, [0.1, wide, wide, wide, wide, 0.1], WATER_LIGHT if t < 0.72 else WATER_DARK, 6)


def fall(scene, r, high, low, count, phase, thick=0.7, out=2.8):
    """Streams over a bowl's rim: they bend over it and fall faster and faster, thicker where a gush is on its way, with
    foam where they meet the water below."""
    for k in range(count):
        a, own = TAU * (k + 0.5) / count, (phase + 0.37 * k) % 1.0
        c, s = math.cos(a), math.sin(a)
        path, radii = [], []
        for n in range(15):
            t = n / 14
            far = r - 1.0 + out * math.sqrt(t) + 0.4 * t
            path.append((far * c, far * s, high + 0.5 - (high - low) * t * t))
            radii.append(thick * (0.72 + 0.42 * math.cos(TAU * (1.6 * t * (2 - t) - own))) * (1.0 - 0.25 * t))
        scene.thing(0, 0)
        scene.tube(path, radii, FALL_DARK if k % 2 else FALL_LIGHT, 7)
        swell = 1.0 + 0.3 * math.sin(TAU * own)
        end = r - 1.0 + out + 0.4
        scene.ball((end * c, end * s, low), (1.9 * swell, 1.9 * swell, 0.8), FOAM, around=9, down=5)


def jet(scene, foot, high, phase, count=7, reach=6.6):
    """A jet from a bowl's middle and what falls from its head in drops."""
    scene.thing(0.8, 0)
    profile = [(1.6, 0.0)]
    for n in range(1, 13):
        t = n / 13
        profile.append((1.1 + 0.55 * t * t + 0.28 * math.sin(TAU * (2.0 * t - phase)), high * t))
    scene.turned((0, 0, foot), [*profile, (0.1, high + 0.8)], JET, 12)
    top = foot + high - 2.0
    for k in range(count):
        a = TAU * k / count + 0.2
        for i in range(3):
            t = (i + (phase + 0.31 * k) % 1.0) / 3
            size = 0.95 - 0.5 * t
            at = ((0.6 + reach * t) * math.cos(a), (0.6 + reach * t) * math.sin(a), top + 5 * t - high * 1.12 * t * t)
            scene.ball(at, (size, size, size * 1.7), FOAM, around=7, down=6)


def small_water(scene, phase):
    rings(scene, 8.02, 17.5, 25.6, 2, phase)
    fall(scene, 14.2, 37.6, 8.2, 9, phase)
    jet(scene, 36.6, 15.2, phase)


def small_fountain(scene, phase=None):
    """`square.fountain()`, 2.56 m across, its water moved on by `phase` of a turn, or none but what stands in it."""
    square.fountain(scene)
    for key in [key for key in scene.parts if key[1] in MOVING]:
        del scene.parts[key]
    if phase is not None:
        small_water(scene, phase)


def large_water(scene, phase):
    rings(scene, 12.05, 34.0, 48.0, 3, phase)
    fall(scene, 15.0, 73.4, 48.2, 9, phase, 0.65, 2.6)
    fall(scene, 29.0, 48.6, 12.2, 15, phase, 0.85, 3.0)
    jet(scene, 71.6, 21.0, phase, 8, 7.4)


def large_fountain(scene, phase=None):
    """The fountain for the middle of a large park, 4.8 m across and 3.7 m high with its jet: a basin on a step, a baluster
    that carries a wide bowl, over it a second one, and the water that runs from bowl to bowl."""
    flat(scene)
    light, pale, dim = (blend(STONE, "ffffff", t) for t in (0.08, 0.17, 0.0))
    scene.thing(4, 2)
    ringed(scene, (0, 0), 50.0, 60.0, 0.0, 3.4, 34, (STONE_DARK, blend(STONE_DARK, "000000", 0.05)), 12)
    ringed(scene, (0, 0), 50.0, 55.4, 3.4, 15.0, 30, (dim, dim, light, blend(STONE, "000000", 0.06)), 13)
    for k in range(12):  # flat posts round the basin's wall, one straight before the viewer
        a = TAU * (k + 0.5) / 12 - TAU / 4 + TAU / 24
        c, s = math.cos(a), math.sin(a)
        scene.thing(2, 1)
        ring = [(54.0 * c - w * s, 54.0 * s + w * c) for w in (-2.9, 2.9)] + [
            (57.4 * c - w * s, 57.4 * s + w * c) for w in (2.9, -2.9)
        ]
        points = [(x, y, z) for z in (3.4, 15.0) for x, y in ring]
        scene.add(points, [(4, 5, 6, 7), *((i, (i + 1) % 4, 4 + (i + 1) % 4, 4 + i) for i in range(4))], pale)
    scene.thing(3, 2)
    ringed(scene, (0, 0), 48.6, 58.6, 15.0, 18.6, 30, (pale, blend(STONE, "ffffff", 0.22)), 14)
    scene.thing(0, 1)
    scene.turned((0, 0, 11.2), [(50.4, 0.0), (50.4, 0.8)], WATER, 72)
    for foot, profile in (
        (10.0, [(13.5, 0.0), (13.5, 4.0), (10.0, 6.0), (7.0, 9.0), (6.2, 13.0), (8.6, 20.0), (8.0, 25.0), (5.2, 29.0), (7.4, 31.0)]),
        (46.0, [(6.6, 0.0), (6.6, 2.0), (4.0, 4.4), (3.2, 10.0), (4.6, 15.0), (3.2, 19.0), (4.4, 21.0)]),
    ):
        scene.thing(4, 1)
        scene.turned((0, 0, foot), profile, STONE, 28)
    for z, r in ((40.0, 29.0), (66.0, 15.0)):
        scene.thing(4, 1)
        deep = 8.6 if r > 20 else 7.6
        profile = [(r * 0.3, 0.0), (r * 0.7, deep * 0.26), (r * 0.95, deep * 0.7), (r, deep), (r * 0.94, deep + 0.3), (r * 0.9, deep - 1.2)]
        scene.turned((0, 0, z), profile, light, 40)
        for k in range(24 if r > 20 else 14):  # the bowl's flutes
            a = -TAU / 2 * (k + 0.5) / (24 if r > 20 else 14)
            line = [(p * 1.01 * math.cos(a), p * 1.01 * math.sin(a), z + h) for p, h in profile[1:4]]
            scene.thing(0, 0)
            scene.tube(line, [0.2, 0.5, 0.2], STONE_DARK, 5)
        scene.thing(0, 0)
        scene.turned((0, 0, z + deep - 1.4), [(r * 0.92, 0.0), (r * 0.92, 0.6)], WATER, 40)
    if phase is not None:
        large_water(scene, phase)


# ---------------------------------------------------------------------------------- the pond ---

LONG, BROAD = 134.0, 120.0  # half the water, east to west and north to south: 10.7 m by 9.6 m
LEVEL = -4.0  # the water lies 16 cm under the lawn
RIPPLES = 8  # pictures of a ripple, from its first to its last
# Where a breath of wind ruffles the water, as shares of the way to the shore, and half of how far, in units.
BREATHS = {"a": (-0.52, 0.24), "b": (0.10, 0.50), "c": (0.50, 0.34), "d": (-0.12, 0.02), "e": (0.34, -0.12), "f": (-0.05, -0.46), "g": (0.40, -0.55)}  # fmt: skip
BREATH = (27.0, 22.0)
REEDS = {"a": (118.0, 0.86, 30, 31), "b": (24.0, 0.89, 20, 32)}  # the angle, the share of the way, the blades, the seed


def shore(a):
    """How far the shore is from the pond's middle toward `a`, as a point: an oval nobody drew with a compass."""
    far = 1 + 0.035 * math.sin(2 * a + 2.0) + 0.03 * math.sin(3 * a + 0.9)
    return LONG * far * math.cos(a), BROAD * far * math.sin(a)


def reeds_at(name):
    a, share = math.radians(REEDS[name][0]), REEDS[name][1]
    x, y = shore(a)
    return x * share, y * share


def height(x, y, phase):
    """The water's surface: slow swells that stand still in the still picture, and the ripples of each breath of wind, which
    begin and end with nothing."""
    made = 0.10 * math.sin(0.061 * x + 0.17 * y + 0.6 * math.sin(0.05 * x)) + 0.06 * math.sin(0.045 * x - 0.29 * y + 1.1)
    if phase is None:
        return made
    for n, (u, v) in enumerate(BREATHS.values()):
        dx, dy = (x - u * LONG) / BREATH[0], (y - v * BROAD) / BREATH[1]
        far = dx * dx + dy * dy
        if far < 1.0:
            run = TAU * ((y + 0.22 * x) / 15.0 + 1.25 * phase + 0.29 * n)
            made += 1.05 * (1 - far) ** 2 * math.sin(math.pi * phase) ** 2 * math.sin(run)
    return made


def pond(scene, phase=None):
    """The water in its rim of stones, its lilies on it."""
    chance, turns = random.Random(21), [TAU * k / 240 for k in range(240)]
    edge = [shore(a) for a in turns]
    # The lawn round it, which throws light on it and is in no picture.
    scene.thing(0, 9)
    far = [(x * 3.0, y * 3.0) for x, y in edge]
    points = [(x * 1.03, y * 1.03, 0.0) for x, y in edge] + [(x, y, 0.0) for x, y in far]
    n = len(edge)
    scene.add(points, [(k, n + k, n + (k + 1) % n, (k + 1) % n) for k in range(n)], "a39788", kind="ground")
    # What is seen through the water: shallows along the shore, then the deep.
    scene.thing(0, 0)
    for share, color, down in ((1.03, "5d8793", 1.7), (0.93, "517d90", 1.6), (0.80, "497488", 1.5)):
        ring = [(x * share * (1 + (0.02 * math.sin(7 * a) if share < 1 else 0)), y * share, LEVEL - down) for a, (x, y) in zip(turns, edge, strict=True)]
        scene.add(ring, [tuple(range(n))], color)
    # The surface.
    steps = 80
    points = [(0.0, 0.0, LEVEL + height(0, 0, phase))]
    for j in range(1, steps + 1):
        for x, y in edge:
            a, b = x * 1.02 * j / steps, y * 1.02 * j / steps
            points.append((a, b, LEVEL + height(a, b, phase)))
    faces = [(0, 1 + k, 1 + (k + 1) % n) for k in range(n)]
    for j in range(steps - 1):
        low = 1 + j * n
        faces += [(low + k, low + n + k, low + n + (k + 1) % n, low + (k + 1) % n) for k in range(n)]
    scene.add(points, faces, "ffffff", smooth=True, kind="glass")
    # The rim: the wall under it, then stones of uneven length and height, some with moss.
    scene.thing(0, 1)
    points = [(x, y, z) for z in (LEVEL - 2.5, 1.0) for x, y in edge]
    scene.add(points, [(k, (k + 1) % n, n + (k + 1) % n, n + k) for k in range(n)], "6f675b")
    at = 0.0
    while at < TAU - 0.06:
        long = min(chance.uniform(0.085, 0.15), TAU - at)
        if TAU - at - long < 0.06:
            long = TAU - at
        wide, high, inside = chance.uniform(9.5, 12.0), chance.uniform(3.2, 5.0), chance.uniform(-1.6, -0.4)
        tone = chance.choice((STONE, STONE, blend(STONE, "ffffff", 0.08), blend(STONE, "000000", 0.07), blend(STONE, "6b7a4c", 0.28)))
        ring = []
        for k, out in [(k, inside) for k in range(4)] + [(k, wide) for k in range(3, -1, -1)]:
            a = at + 0.006 + (long - 0.012) * k / 3
            x, y = shore(a)
            r = math.hypot(x, y)
            ring.append((x * (r + out) / r, y * (r + out) / r))
        m = len(ring)
        cx, cy = sum(x for x, _ in ring) / m, sum(y for _, y in ring) / m
        top = [(x + (cx - x) * 0.07, y + (cy - y) * 0.07, high) for x, y in ring]
        points = [(x, y, -2.0) for x, y in ring] + [(x, y, high - 0.9) for x, y in ring] + top
        sides = [(o + i, o + (i + 1) % m, o + m + (i + 1) % m, o + m + i) for o in (0, m) for i in range(m)]
        scene.thing(3, 1.6)
        scene.add(points, [tuple(range(2 * m, 3 * m))[::-1], *sides], tone)
        at += long
    lilies(scene)


def lilies(scene):
    """Two drifts of water lilies, each leaf with its notch, a few in flower."""
    chance = random.Random(4)
    for (u, v), count, spread in (((-0.50, -0.36), 11, (27, 20)), ((0.66, 0.02), 7, (17, 22))):
        laid = []
        for _ in range(4000):
            r = chance.uniform(4.6, 7.6)
            x, y = u * LONG + chance.gauss(0, 0.55) * spread[0], v * BROAD + chance.gauss(0, 0.55) * spread[1]
            if all(math.hypot(x - a, y - b) > (r + c) * 0.98 for a, b, c in laid):
                laid.append((x, y, r))
            if len(laid) == count:
                break
        for k, (x, y, r) in enumerate(laid):
            notch, z = chance.uniform(0, TAU), LEVEL + 0.5
            rim = [(x + r * math.cos(notch + 0.24 + (TAU - 0.48) * i / 18), y + r * math.sin(notch + 0.24 + (TAU - 0.48) * i / 18)) for i in range(19)]
            points = [(x, y, z + 0.1), *((a, b, z + 0.5) for a, b in rim), *((a, b, z - 0.2) for a, b in rim)]
            faces = [(0, i, i + 1) for i in range(1, 19)] + [(19 + i, 20 + i, i + 1, i) for i in range(1, 19)]
            scene.thing(2, 1.4)
            scene.add(points, faces, chance.choice(("5f8a4d", "557d47", "6d9455")))
            if k % 4 == 1:
                scene.thing(1.4, 0.6)
                for i in range(8):
                    a = TAU * i / 8
                    scene.ball((x + 1.7 * math.cos(a), y + 1.7 * math.sin(a), z + 1.6), (1.5, 1.1, 1.0), "efe6e4" if i % 2 else "e2c3ca", turn=a, around=8, down=6)
                scene.ball((x, y, z + 2.6), (1.0, 1.0, 0.8), "d9b65c", around=8, down=6)


def reeds(scene, name, at=(0.0, 0.0), alone=True):
    """A clump of cattails that stands in the water: long leaves that bend at the tip, and stalks with their brown heads."""
    if alone:
        flat(scene)
    _angle, _share, count, seed = REEDS[name]
    chance = random.Random(seed)
    wide = 13.0 if count > 25 else 9.0
    spots = sorted(((chance.gauss(0, 0.5) * wide, chance.gauss(0, 0.5) * 6.0) for _ in range(count)), key=lambda p: -p[1])
    for k, (x, y) in enumerate(spots):
        high, lean, way = chance.uniform(30, 52), chance.uniform(2, 9), chance.uniform(0, TAU)
        c, s = math.cos(way) * lean, math.sin(way) * lean * 0.7
        x0, y0 = at[0] + x, at[1] + y
        path = [(x0 + c * t * t, y0 + s * t * t, high * (t - 0.10 * t**4)) for t in (0, 0.25, 0.5, 0.75, 0.9, 1.0)]
        scene.thing(1.6, 0.7)
        scene.tube(path, [1.0, 1.15, 1.05, 0.8, 0.5, 0.15], ("5f7d44", "4f6c3b", "71904f")[k % 3], 6)
        if k % 4 == 1:
            tall = high + chance.uniform(3, 8)
            scene.thing(1.6, 0.7)
            scene.tube([(x0 + 1.5, y0 - 0.8, 0), (x0 + 1.5 + c * 0.3, y0 - 0.8, tall)], 0.5, "8a8a55", 6)
            scene.turned((x0 + 1.5 + c * 0.24, y0 - 0.8, tall - 8.5), [(0.6, 0.0), (1.5, 0.8), (1.5, 6.4), (0.5, 7.4)], "6d4a33", 10)


def pond_sky():
    """What the pond mirrors: a clear sky with the edges of a few long clouds, and the reeds that stand in it."""
    over, chance = Scene(), random.Random(9)
    over.thing()
    over.add([(x, y, 420.0) for x, y in ((-6000, -900), (6000, -900), (6000, 6000), (-6000, 6000))], [(0, 1, 2, 3)], "7f9aa6")
    for _ in range(70):
        x, y = chance.uniform(-420, 420), chance.uniform(180, 1150)
        long, deep = chance.uniform(40, 130), chance.uniform(7, 20)
        ring = [(x + long * math.cos(TAU * k / 12) * chance.uniform(0.8, 1.1), y + deep * math.sin(TAU * k / 12), 410.0) for k in range(12)]
        over.add(ring, [tuple(range(12))], "dfe6e6")
    for name in REEDS:
        x, y = reeds_at(name)
        reeds(over, name, (x, y), alone=False)
    return over
