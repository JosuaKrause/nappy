"""Models a park with a hedge round it, open at two places, and renders it in the pieces a street picture needs.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --threads 8 --python-exit-code 1 --python park.py -- \
        --ground DIR/docs/evidence/sandy-penguin-the-ground-2026-12-19 --out renders [--only a b] [--card]

The camera, the light and the gravel are those of the modelled ground, run from its folder (the README has its commit).
A place in the park is given as the map has it: `x` pixels from the park's west edge, `y` pixels down from its north
one. A unit is one pixel across the picture and 4 cm, and a height shows at 0.766 of its units.

For each way to open the hedge, OUT gets `NAME_lawn.png` (the lawn, the paths and the stones, all level),
`NAME_shadow.png` (how much of it and of the sidewalk is shaded, in black), and what stands on it in two pictures, since
somebody inside stands before the one and behind the other: `NAME_north.png`, the hedge along the north side, and
`NAME_rest.png`. Each is `MARGIN` pixels larger than the park on every side.
"""

import argparse
import importlib
import math
import random
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
PARK, MARGIN = 320, 32
SIZE = (PARK + 2 * MARGIN,) * 2
TILE, DEEP = 32, 24  # a tile of the city: the hedge is one thick and a gap two long
FALL = 0.5  # a shadow falls half the height to the west, and as far south on the map
HIGH = 30.0  # the hedge, in units: 1.2 m
STONE_EDGE = 4  # the low stone between the hedge and the sidewalk

# Where the hedge stands, as (x0, y0, x1, y1), and the gateposts at its ends by their middles.
A_NORTH, A_EAST = (128, 192), (136, 184)
OPTIONS = {
    "a": {
        "hedges": [
            (0, 0, TILE, PARK),
            (0, PARK - DEEP, PARK, PARK),
            (0, 0, A_NORTH[0] - 14, DEEP),
            (A_NORTH[1] + 14, 0, PARK, DEEP),
            (PARK - TILE, 0, PARK, A_EAST[0] - 9),
            (PARK - TILE, A_EAST[1] + 9, PARK, PARK),
        ],
        "posts": [(A_NORTH[0] - 8, 13), (A_NORTH[1] + 8, 13), (307, A_EAST[0] - 5), (307, A_EAST[1] + 5)],
    },
    "b": {
        "hedges": [
            (0, 2 * DEEP + 9, TILE, PARK),
            (0, PARK - DEEP, PARK - 2 * TILE - 14, PARK),
            (2 * TILE + 14, 0, PARK, DEEP),
            (PARK - TILE, 0, PARK, PARK - 2 * DEEP - 9),
        ],
        "posts": [(2 * TILE + 8, 13), (13, 2 * DEEP + 5), (PARK - 2 * TILE - 8, PARK - 11), (307, PARK - 2 * DEEP - 5)],
    },
}

GRASS, GRASS_NEAR = "728549", ("74874b", "708348")
BLADES, TUFT = ("7d9153", "81955a", "677a41", "6b7d44"), ("56693a", "5d7040", "4f6136")
LEAVES = ("46653a", "46653a", "4b6c3d", "416037", "3e5b34", "537543")
LEAVES_TOP = ("5f8547", "5f8547", "678e4d", "587c42", "729a55")
WOOD_DARK, UNDER_TOP = "34492d", "4a6a39"
POST, POST_CAP, POST_LOW = "b7aa94", "c6baa4", "a1947f"


def place(x, y):
    """A place of the map as the modelled ground counts it: from the west, and up from the picture's lower edge."""
    return x + MARGIN, PARK + MARGIN - y


class Park:
    """The two scenes of one park: the level one and what stands on it."""

    def __init__(self, how, modules):
        self.how, self.ground, self.pieces = how, *modules
        self.level, self.upright = self.ground.Ground(), self.ground.Ground()
        for scene in (self.level, self.upright):
            x0, r0, x1, r1 = -40, -40, SIZE[0] + 40, SIZE[1] + 40
            scene.plane(x0, x1, r0, r1, "8d7e6d" if scene is self.level else GRASS, -0.4, "ground")
        self.kept = {}  # the things of the north hedge, which stand behind somebody inside

    # ------------------------------------------------------------------ what is level ---

    def lawn(self, paths):
        """The grass with its blades and tufts, the low stone round it, and the paths."""
        scene, chance = self.level, random.Random(17)
        scene.thing(0, 0)
        x0, r0 = place(0, PARK)
        scene.plane(x0, x0 + PARK, r0, r0 + PARK, GRASS, -0.1)
        for n in range(60):
            ring = self.ground.blob(chance, *place(chance.uniform(20, 300), chance.uniform(20, 300)),
                                    chance.uniform(8, 19), chance.uniform(6, 16))  # fmt: skip
            scene.shape(ring, chance.choice(GRASS_NEAR), -0.09 + n * 0.001)
        for _ in range(5200):
            x, r = place(chance.uniform(6, 314), chance.uniform(6, 314))
            self.blade(chance, x, r, chance.uniform(1.4, 2.6), chance.choice(BLADES), 0.45)
        for _ in range(58):
            x, y = chance.uniform(38, 282), chance.uniform(32, 288)
            if any(inside(x + dx, y + dy, path) for path in paths for dx in (-7, 7) for dy in (-5, 5)):
                continue
            for k in range(9):
                at = place(x + (k - 4) * 1.25, y + chance.uniform(-1.2, 1.2))
                self.blade(chance, *at, chance.uniform(3.5, 6.5), chance.choice(TUFT), 0.6, (k - 4) * 0.5)
        self.edge()
        self.gravel(chance, paths)

    def blade(self, chance, x, r, high, color, wide, lean=None):
        lean = chance.uniform(-1.2, 1.2) if lean is None else lean
        y = self.ground.deep(r)
        self.level.add([(x - wide, y, 0.0), (x + wide, y, 0.0), (x + lean, y + 0.4, high)], [(0, 1, 2)], color)

    def edge(self):
        """The low stone along the sidewalk, a tile to a stone, all round."""
        scene, color = self.level, self.pieces.LOW_STONE
        scene.thing(1.0, 0.0)
        for k in range(PARK // TILE):
            for y in (0, PARK - STONE_EDGE):
                (x, r) = place(k * TILE, y + STONE_EDGE)
                scene.slab(x + 0.4, x + TILE - 0.4, r, r + STONE_EDGE, color, 0.8, 1.4, 0.4)
            for x in (0, PARK - STONE_EDGE):
                low, top = max(k * TILE, STONE_EDGE), min((k + 1) * TILE, PARK - STONE_EDGE)
                (a, r) = place(x, top)
                scene.slab(a, a + STONE_EDGE, r + 0.4, r + top - low - 0.4, color, 0.8, 1.4, 0.4)

    def gravel(self, chance, paths):
        """Warm gravel in a rim of dark brick, over the stone at each gap, and a row of dark setts across it there."""
        scene, pieces = self.level, self.pieces
        scene.thing(0, 0)
        for n, path in enumerate(paths):
            scene.shape([place(*p) for p in grown(path, 1.8)], pieces.RIM, 1.0 + n * 0.01)
        for n, path in enumerate(paths):
            scene.shape([place(*p) for p in path], pieces.PATH, 1.06 + n * 0.02)
        for _ in range(9000):
            x, y = chance.uniform(1, 319), chance.uniform(1, 319)
            if any(inside(x, y, path) for path in paths):
                color = chance.choice((pieces.PATH_LIGHT, pieces.PATH_DARK, pieces.PATH_LIGHT, "a58c62"))
                (a, r), size = place(x, y), chance.uniform(0.5, 1.2)
                scene.ball((a, self.ground.deep(r), 1.1), (size, size, 0.35), color, around=8, down=6)
        for x0, y0, x1, y1 in self.how["mouths"]:
            across = x1 - x0 > y1 - y0
            count = round((x1 - x0) / 8 if across else (y1 - y0) / 7)
            (a, r1), (b, r0) = place(x0, y0), place(x1, y1)
            scene.plane(a, b, r0, r1, "3f3b3f", 1.1)
            for k in range(count):
                u, v = (k + 0.06) / count, (k + 0.94) / count
                ring = (
                    (a + (b - a) * u, a + (b - a) * v, r0 + 0.5, r1 - 0.5)
                    if across
                    else (a + 0.5, b - 0.5, r0 + (r1 - r0) * u, r0 + (r1 - r0) * v)
                )
                scene.slab(*ring, chance.choice(("68636a", "6d686e", "635e65")), 1.9, 0.9, 0.35)

    # ------------------------------------------------------------------ what stands ---

    def hedges(self):
        """Clipped hedges: a dark body, and leaves laid over its top and its sides, each a small folded one that lies
        nearly as the side it grows on does."""
        scene, chance, deep = self.upright, random.Random(23), self.ground.deep
        solid = [self.body(*box) for box in self.how["hedges"]]
        for number, (x0, y0, x1, y1) in enumerate(solid):
            north = self.how["hedges"][number][1] == 0 and x1 - x0 > TILE
            scene.thing(4.0, 0.0)
            if north:
                self.kept[scene.now] = True
            (a, r1), (b, r0) = place(x0, y0), place(x1, y1)
            top = HIGH - 1.4 - number * 0.06  # two that cross at a corner never lie in one plane
            scene.box((a + 1.2, deep(r0) + 1.2, 0.0), (b - 1.2, deep(r1) - 1.2, top - 1.0), WOOD_DARK, 2.0)
            scene.box((a + 1.8, deep(r0) + 1.8, top - 2.0), (b - 1.8, deep(r1) - 1.8, top), UNDER_TOP, 1.0)
            others, before = [box for k, box in enumerate(solid) if k != number], solid[:number]
            wide, long = b - a, deep(r1) - deep(r0)
            sides = (  # the way it looks, and how many leaves it has for its size
                ((0, 0, 1), wide * long),
                ((0, -1, 0), wide * HIGH),
                ((-1, 0, 0), long * HIGH * 0.2),
                ((1, 0, 0), long * HIGH * 0.2),
            )
            for way, size in sides:
                for _ in range(round(size / 3.6)):
                    u, v = chance.random(), chance.random()
                    x = a + wide * u if way[0] == 0 else (a if way[0] < 0 else b)
                    y = deep(r0) + long * (v if way[2] or way[0] else 0.0)
                    if way[0]:
                        y = deep(r0) + long * u
                    z = HIGH if way[2] else HIGH * v
                    mx, my = x - MARGIN, PARK + MARGIN - y * self.ground.S
                    if any(p < mx < s and q < my < t for p, q, s, t in (before if way[2] else others)):
                        continue
                    # The edges of the top are clipped round, and the top swells a little from place to place.
                    if way[2]:
                        rim = min(x - a, b - x, (y - deep(r0)), (deep(r1) - y))
                        free = not any(p - 6 < mx < s + 6 and q - 5 < my < t + 5 for p, q, s, t in others)
                        z -= max(0.0, 2.2 - rim) * 0.7 * free
                        z += 0.7 * math.sin(mx * 0.21 + my * 0.13) + 0.5 * math.sin(mx * 0.083 - my * 0.17)
                    high = way[2] or z > HIGH - 2.0
                    self.leaf(chance, (x, y, z), way, chance.choice(LEAVES_TOP if high else LEAVES))

    def body(self, x0, y0, x1, y1):
        """The hedge on its tiles: behind the low stone on the sidewalk's side, and a little short of the lawn."""
        near = 2.0
        return (
            x0 + (STONE_EDGE + 0.5 if x0 == 0 else near),
            y0 + (STONE_EDGE if y0 == 0 else near),
            x1 - (STONE_EDGE + 0.5 if x1 == PARK else near),
            y1 - (STONE_EDGE if y1 == PARK else near),
        )

    def leaf(self, chance, at, way, color):
        """A leaf of two halves with a fold between them, its tip hanging down where it grows on a side."""
        n = [w + chance.uniform(-0.34, 0.34) for w in way]
        size = math.sqrt(sum(v * v for v in n))
        n = [v / size for v in n]
        turn = chance.uniform(0, math.tau)
        along = [math.cos(turn), math.sin(turn), 0.0] if way[2] else [chance.uniform(-0.7, 0.7), 0.0, -1.0]
        if way[0]:
            along = [0.0, chance.uniform(-0.7, 0.7), -1.0]
        dot = sum(p * q for p, q in zip(along, n, strict=True))
        along = [p - dot * q for p, q in zip(along, n, strict=True)]
        size = math.sqrt(sum(v * v for v in along)) or 1.0
        along = [v / size for v in along]
        side = [n[1] * along[2] - n[2] * along[1], n[2] * along[0] - n[0] * along[2], n[0] * along[1] - n[1] * along[0]]
        long, wide, out = chance.uniform(3.8, 5.4), chance.uniform(1.6, 2.2), chance.uniform(0.0, 1.1)

        def spot(u, v, w):
            return tuple(p + u * a + v * b + (w + out) * c for p, a, b, c in zip(at, along, side, n, strict=True))

        points = [
            spot(-long / 2, 0, 0),
            spot(-long * 0.1, wide, 0.45),
            spot(long / 2, 0, 0),
            spot(-long * 0.1, -wide, 0.45),
        ]
        self.upright.add(points, [(0, 2, 1), (0, 3, 2)], color)

    def gateposts(self):
        """Square posts of stone with a foot and a low pointed cap, at the hedge's ends beside a gap."""
        scene = self.upright
        for x, y in self.how["posts"]:
            scene.thing(4.0, 2.0)
            if y < DEEP and 20 < x < 300:
                self.kept[scene.now] = True
            (px, r) = place(x, y)
            py, high = self.ground.deep(r), HIGH + 7
            scene.box((px - 7, py - 7, 0), (px + 7, py + 7, 5), POST_LOW, 0.8)
            for k in range(4):
                low, top = 5 + (high - 5) * k / 4, 5 + (high - 5) * (k + 1) / 4
                scene.box((px - 5.8, py - 5.8, low + 0.5), (px + 5.8, py + 5.8, top), POST, 0.6)
            scene.box((px - 5.2, py - 5.2, 4), (px + 5.2, py + 5.2, high), POST_LOW)
            scene.box((px - 7.6, py - 7.6, high), (px + 7.6, py + 7.6, high + 3), POST_CAP, 0.8)
            ring = [(px + u, py + v, high + 3) for u, v in ((-6, -6), (6, -6), (6, 6), (-6, 6))]
            scene.add([*ring, (px, py, high + 7)], [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)], POST_CAP)

    def bed(self):
        """The round bed in the middle: a ring of stones, low box and flowers."""
        scene, chance = self.upright, random.Random(31)
        px, r = place(PARK / 2, PARK / 2)
        py, count = self.ground.deep(r), 18
        scene.thing(4.0, 0.0)
        for k in range(count):
            a, b = (math.tau * (k + e) / count for e in (0.03, 0.97))
            ring = [(q * math.cos(t), q * math.sin(t)) for t, q in ((a, 25), (a, 30), (b, 30), (b, 25))]
            low, top = ([(px + u, py + v, z) for u, v in ring] for z in (0.0, 9.0))
            faces = [(i, (i + 1) % 4, 4 + (i + 1) % 4, 4 + i) for i in range(4)]
            scene.add(low + top, [*faces, (4, 5, 6, 7)], chance.choice((POST, POST_CAP, POST)))
        scene.turned((px, py, 0), [(25.5, 0), (25.5, 7.5), (0.01, 7.6)], "5d4633", smooth=False)
        for n in range(54):
            a, out = math.tau * n * 0.382, 22 * math.sqrt((n + 0.5) / 54)
            size = chance.uniform(3.8, 5.0)
            at = (px + out * math.cos(a), py + out * math.sin(a), 9 + (24 - out) * 0.32)
            scene.ball(at, (size, size, size), ("557a42", "6b8c4a", "4a6b39")[n % 3])
            if n % 2:
                tip = (at[0], at[1] - size * 0.6, at[2] + size * 0.8)
                scene.ball(tip, (1.7, 1.7, 1.4), ("c4705f", "dcbf5c", "e3d6bd")[n // 2 % 3])

    def pressed(self):
        """What stands here, pressed flat along the shadows' light."""
        flat = self.ground.Ground()
        for (thing, _color, _smooth, kind), (points, faces) in self.upright.parts.items():
            if thing and kind == "solid":
                lower = [(x - FALL * max(z, 0.0), y - FALL * max(z, 0.0) / self.ground.S, 0.0) for x, y, z in points]
                flat.add(lower, faces, "ffffff")
        return flat


def inside(x, y, ring):
    """Whether a place is inside a ring of corners."""
    held = False
    for (ax, ay), (bx, by) in zip(ring, ring[1:] + ring[:1], strict=True):
        if (ay > y) != (by > y) and x < ax + (bx - ax) * (y - ay) / (by - ay):
            held = not held
    return held


def grown(ring, by):
    """The ring a little wider everywhere, for its rim."""
    area = sum(ax * by_ - bx * ay for (ax, ay), (bx, by_) in zip(ring, ring[1:] + ring[:1], strict=True))
    made = []
    for k, here in enumerate(ring):
        before, after = ring[k - 1], ring[(k + 1) % len(ring)]
        dx, dy = after[0] - before[0], after[1] - before[1]
        size = math.hypot(dx, dy) or 1.0
        side = 1.0 if area > 0 else -1.0
        made.append((here[0] + side * dy / size * by, here[1] - side * dx / size * by))
    return made


def curve(points, steps=8):
    """A smooth line through points (Catmull and Rom's)."""
    made, ends = [], [points[0], *points, points[-1]]
    for k in range(1, len(ends) - 2):
        a, b, c, d = ends[k - 1 : k + 3]
        for n in range(steps):
            t = n / steps
            made.append(tuple(
                0.5 * (2 * q + (r - p) * t + (2 * p - 5 * q + 4 * r - s) * t * t + (3 * q - p - 3 * r + s) * t**3)
                for p, q, r, s in zip(a, b, c, d, strict=True)
            ))  # fmt: skip
    return [*made, points[-1]]


def paths_of(name):
    """The round place in the middle, and the paths that go to it from the gaps, each as a ring of corners."""
    half = PARK / 2
    place_round = [
        (half + 70 * math.cos(math.tau * k / 72), half + 49 * math.sin(math.tau * k / 72)) for k in range(72)
    ]
    if name == "a":
        lane = 21
        north = [
            *curve([(half - 29, 1), (half - 29, 18), (half - lane, 44), (half - lane, 90), (half - lane, half)]),
            *curve([(half + lane, half), (half + lane, 90), (half + lane, 44), (half + 29, 18), (half + 29, 1)]),
        ]
        east = [
            *curve([(319, half - 21), (296, half - 21), (272, half - 19), (220, half - 19), (half, half - 19)]),
            *curve([(half, half + 19), (220, half + 19), (272, half + 19), (296, half + 21), (319, half + 21)]),
        ]
        return [place_round, north, east]
    upper = curve([(61, 1), (62, 24), (86, 54), (128, 98), (half + 18, half - 18)])
    lower = curve([(half - 18, half + 18), (100, 136), (58, 92), (33, 60), (30, 50), (1, 45)])
    west = [(1, 1), *upper, *lower]
    return [place_round, west, [(PARK - x, PARK - y) for x, y in west]]


# The rows of setts where the paths leave the sidewalk.
OPTIONS["a"]["mouths"] = [(130, 0, 190, 6), (313, 138, 320, 182)]
OPTIONS["b"]["mouths"] = [(0, 0, 62, 6), (0, 6, 7, 46), (258, 314, 320, 320), (313, 274, 320, 314)]


def rendered(name, modules, out, samples):
    ground = modules[0]
    park = Park(OPTIONS[name], modules)
    park.lawn(paths_of(name))
    park.hedges()
    park.gateposts()
    park.bed()
    ground_save = importlib.import_module("drawing").save
    ground_save(ground.Made(park.level, SIZE, out, samples).small, out / f"{name}_lawn.png")
    made = Standing(park.upright, park.kept, ground, out, samples)
    ground_save(made.north, out / f"{name}_north.png")
    ground_save(made.rest, out / f"{name}_rest.png")
    flat = ground.Rendered(park.pressed(), ground.Scene(), 0, 0, SIZE, out)
    cut = (slice(ground.EDGE * ground.FINE, -ground.EDGE * ground.FINE),) * 2
    shade = (flat.plain("color")[..., 3] > 0.5).astype(float)[cut]
    ground_save(ground.smaller(np.dstack([np.zeros((*shade.shape, 3)), shade])), out / f"{name}_shadow.png")


class Standing:
    """The picture of what stands, cut in two by what thing is seen. A line belongs to the thing beside it."""

    def __init__(self, scene, kept, ground, scratch, samples):
        made = ground.Made(scene, SIZE, scratch, samples)
        renders = ground.Rendered(scene, ground.Scene(), 0, 0, SIZE, scratch)
        cut = (slice(ground.EDGE * ground.FINE, -ground.EDGE * ground.FINE),) * 2
        things = np.rint(renders.plain("where")[..., 0]).astype(int)[cut]
        stands = things > len(ground.Ground.APART)
        north = np.isin(things, list(kept))
        for _ in range(4):  # a line reaches four fine pixels past its thing
            for axis, way in ((0, 1), (0, -1), (1, 1), (1, -1)):
                north |= np.roll(north, way, axis) & ~stands
        # What stands has its own pixels and the line round it; the level it stands on is clear but for that line.
        fine = made.fine
        self.north, self.rest = (
            ground.smaller(np.dstack([fine[..., :3], fine[..., 3] * part])) for part in (north, ~north)
        )


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--ground", type=Path, required=True, help="the folder of the modelled ground")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--only", nargs="*", choices=OPTIONS, help="these ways alone")
    parser.add_argument("--samples", type=int, default=24, help="rays of light to a fine pixel")
    parser.add_argument("--card", action="store_true", help="render on the graphics card, through CUDA")
    options = parser.parse_args(argv)
    sys.path.insert(0, str(options.ground.resolve()))
    modules = importlib.import_module("ground"), importlib.import_module("pieces")
    modules[0].Rendered.CARD = options.card
    out = options.out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    for name in options.only or OPTIONS:
        rendered(name, modules, out, options.samples)
        print("made", name, flush=True)


if __name__ == "__main__":
    main()
