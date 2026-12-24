"""Renders the soft floor of a playground, in rubber tiles and in poured rubber, with the concrete round it.

    blender --background --factory-startup --threads 4 --python-exit-code 1 --python make_play.py -- --out DIR --card

The scene, the light and the kinds of picture are `ground.py`'s of `sandy-penguin-the-ground-2026-12-19`, whose `make.py` this
runs with the pieces below. `play_tiles` and `play_poured` are floors: they meet themselves at every edge, and a tile of rubber,
0.64 m a side (two feet are 0.61), is half a tile of the game wide and a third of one deep, so a seam lies on every line of the
game's tiles. `play_tile_light` is one tile of the other color, `play_mat` the thicker mat where feet land, under a swing and at a
slide's end, and `play_shape_WIDExHIGH` the second color of poured rubber for a playground of that many tiles. `play_edge_*` is the
concrete between the rubber and the lawn, level with both, two tiles of it.
"""

import math
import random
import sys
from pathlib import Path

sys.dont_write_bytecode = True
MODEL = str(Path(__file__).resolve().parent.parent / "sandy-penguin-the-ground-2026-12-19")
sys.path.insert(0, MODEL)

import ground  # noqa: E402

sys.path.insert(0, MODEL)  # `ground` puts folders with a `make.py` of their own before it

import make  # noqa: E402
import pieces  # noqa: E402

TILE = ground.TILE
WIDE, HIGH = 16.0, TILE / 3  # one tile of rubber
RUBBER = ["6f7573"] * 5 + ["737977", "6b716f", "757b79"]
SEAM = "545958"
LIGHT = "87928c"
GRAINS = ("777d7b", "686e6c", "7b817f")
MAT, MAT_GRAINS = "5c6261", ("646a69", "555a59")
POURED, POURED_GRAINS = "61716f", ("6a7a77", "586765", "718079", "54605f")
SECOND, SECOND_GRAINS = "9a9179", ("a39a82", "8f866f", "aaa28b", "877e69")
CONCRETE, CONCRETE_GRAINS = "9c958a", ("a49d92", "938c81")


def tiles(count=4):
    """Rubber tiles in a plain grid, each a shade of its own, pressed from grains."""
    scene, chance, long = ground.Ground(), random.Random(61), count * TILE
    ground.slabs(scene, chance, long, long, 16, (0, HIGH, 2 * HIGH, TILE), RUBBER, SEAM, gap=0.75, thick=0.5, cut=0.3)
    ground.grit(scene, chance, long, long, count * count * 34, GRAINS, (0.35, 0.75))
    return scene


def poured(count=4):
    """Rubber poured in one piece: grains of four near shades, no seam."""
    scene, chance, long = ground.Ground(), random.Random(62), count * TILE
    scene.thing(0, 0)
    scene.plane(-ground.BEYOND, long + ground.BEYOND, -ground.BEYOND, long + ground.BEYOND, POURED, -0.05)
    ground.grit(scene, chance, long, long, count * count * 120, POURED_GRAINS, (0.4, 0.95))
    return scene


def one_tile():
    scene, chance = ground.Ground(), random.Random(63)
    pieces.clear(scene, 16, 11, -0.6)
    scene.thing(0, 0)
    scene.slab(0.75, WIDE, 0.75, HIGH, LIGHT, 0.0, 0.5, 0.3)
    for _ in range(9):
        scene.pebble(chance.uniform(2, 15), chance.uniform(2, 9.6), chance.uniform(0.35, 0.7), chance.choice(("8f9a94", "7f8a84")))
    return scene


def mat():
    """A mat 1.1 m wide and as deep, 3 cm thick and slanted all round."""
    scene, chance = ground.Ground(), random.Random(64)
    pieces.clear(scene, 28, 20)
    scene.thing(0, 0)
    scene.slab(0.5, 27.5, 1.0, 18.0, MAT, 0.9, 0.9, 0.8)
    for _ in range(46):
        scene.pebble(chance.uniform(3, 25), chance.uniform(3.4, 16.4), chance.uniform(0.4, 0.8), chance.choice(MAT_GRAINS), high=1.5)
    return scene


def wave(wide, high):
    """The second color: an island with one long soft curve for an edge, and on a wide playground a small round one beside it."""

    def build():
        scene, chance = ground.Ground(), random.Random(wide * 10 + high)
        w, h = wide * TILE, high * TILE
        pieces.clear(scene, w, h)
        middle = (w * (0.38 if wide > 4 else 0.5), h * 0.5)
        rim = (min(w * 0.3, 70.0), h * 0.34)
        ring = []
        for k in range(120):
            a = math.tau * k / 120
            far = 1.0 + 0.10 * math.sin(2 * a + 0.6) + 0.06 * math.sin(3 * a + 2.0)
            ring.append((middle[0] + rim[0] * far * math.cos(a), middle[1] + rim[1] * far * math.sin(a)))
        scene.thing(0, 0)
        scene.shape(ring, SECOND, 0.02)
        if wide > 4:
            dot = [(w * 0.86 + 20 * math.cos(math.tau * k / 60), h * 0.4 + 14 * math.sin(math.tau * k / 60)) for k in range(60)]
            scene.shape(dot, SECOND, 0.02)
        spots = 0
        while spots < wide * high * 40:
            x, r = chance.uniform(0, w), chance.uniform(0, h)
            a = math.atan2((r - middle[1]) / rim[1], (x - middle[0]) / rim[0])
            far = 1.0 + 0.10 * math.sin(2 * a + 0.6) + 0.06 * math.sin(3 * a + 2.0)
            inside = math.hypot((x - middle[0]) / rim[0], (r - middle[1]) / rim[1]) < far - 0.04
            inside = inside or wide > 4 and math.hypot((x - w * 0.86) / 20, (r - h * 0.4) / 14) < 0.93
            spots += 1
            if inside:
                scene.pebble(x, r, chance.uniform(0.4, 0.95), chance.choice(SECOND_GRAINS))
        return scene

    return build


def edge(side):
    """The concrete along one side, cast in lengths of a tile, with a little dirt where the rubber begins."""

    def build():
        scene, chance = ground.Ground(), random.Random("nsew".index(side) + 70)
        across = side in "ns"
        long, deep = 2 * TILE, 5
        pieces.clear(scene, *((long, deep) if across else (deep, long)))
        scene.thing(1.0, 0.0)
        for k in range(-1, 3):
            a, b = k * TILE + 0.35, (k + 1) * TILE - 0.35
            inner = {"n": (0.6, 5.0), "s": (0.0, 4.4), "w": (0.0, 4.4), "e": (0.6, 5.0)}[side]
            scene.slab(*((a, b, *inner) if across else (*inner, a, b)), CONCRETE, 0.3, 0.6, 0.3)
        spare = (-1, long + 1, -1, 6) if across else (-1, 6, -1, long + 1)
        scene.plane(*spare, "3f4548", 0.0)
        for _ in range(26):
            along, over = chance.uniform(0, long), chance.uniform(1.4, 3.8)
            scene.pebble(*((along, over) if across else (over, along)), chance.uniform(0.35, 0.7), chance.choice(CONCRETE_GRAINS), high=1.0)
        return scene

    return build


FLOORS = {"play_tiles": (tiles, (128, 128)), "play_poured": (poured, (128, 128))}
PIECES = {
    "play_tile_light": (one_tile, (16, 11)),
    "play_mat": (mat, (28, 20)),
    "play_shape_7x4": (wave(7, 4), (224, 128)),
    "play_shape_3x3": (wave(3, 3), (96, 96)),
    **{f"play_edge_{side}": (edge(side), (64, 5) if side in "ns" else (5, 64)) for side in "nsew"},
}

if __name__ == "__main__":
    make.FLOORS.update(FLOORS)
    make.PIECES.update(PIECES)
    if "--only" not in sys.argv:
        sys.argv += ["--only", *FLOORS, *PIECES]
    make.main()
