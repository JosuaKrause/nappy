"""The city's edge at the water and at the woods: the sea wall, which repeats every 320 pixels, and the fence at the west and the east, which
repeats every 64. The rail and the lantern on the wall are the quay's of `sandy-penguin-the-streets-furniture-2026-12-19`, changed in nothing.
"""

import math

import edge  # noqa: F401  (sets where the others are found)
import lights
from edge import IRON, IRON_DARK, IRON_LIGHT, STONE, STONE_DARK, STONE_DEEP, STONE_LIGHT, S, Scene, blend, block, dice, picture, save

WALL = 320.0
WATER = -33.9  # where the water stands under the sidewalk: the wall's face ends 32 pixels down the screen
LIP = 9.35  # how deep the coping is: six pixels
WEED, WET = "5d6650", "5a564c"
WOOD, WOOD_DARK = "6f5a45", "574636"


def row_of(chance, long, wide):
    """Where the joints of a course are, from 0 to `long`, so that it comes round."""
    count = round(long / wide)
    return [k * long / count + (chance.uniform(-4, 4) if k else 0.0) for k in range(count)]


def sea_wall(scene):
    face = -LIP + 1.8
    for n, (z0, z1, wide) in enumerate(((WATER - 3, -24.5, 40.0), (-24.5, -14.0, 32.0), (-14.0, -4.5, 36.0))):
        chance = dice("sea wall", n)
        cuts = [x + 13.0 * n for x in row_of(chance, WALL, wide)]
        tones = [chance.random() for _ in cuts]
        for around in (-WALL, 0.0, WALL):
            for k, x in enumerate(cuts):
                end = cuts[k + 1] if k + 1 < len(cuts) else cuts[0] + WALL
                t = tones[k]
                color = blend(STONE_DEEP, WEED, 0.35 + 0.5 * t) if n == 0 else blend(STONE_DARK, STONE, t) if t < 0.8 else STONE_DEEP
                scene.thing(2.2, 1.1)
                scene.box((x + around, face - 0.7 * (2 - n), z0), (end + around, 6.0, z1), color, 0.9)
    chance = dice("coping")
    cuts = row_of(chance, WALL, 46.0)
    tones = [chance.random() for _ in cuts]
    for around in (-WALL, 0.0, WALL):
        for k, x in enumerate(cuts):
            end = cuts[k + 1] if k + 1 < len(cuts) else cuts[0] + WALL
            scene.thing(2.4, 1.2)
            scene.box((x + around, -LIP, -4.5), (end + around, 3.0, 0.0), blend(STONE, STONE_LIGHT, 0.4 + 0.6 * tones[k]), 1.0)
        # An iron ladder, two rings for boats, and where the street's water runs out.
        at = around + 74.0
        for x in (at - 6.0, at + 6.0):
            scene.thing(2.2, 1.0)
            scene.tube([(x, face + 2, -2.0), (x, face - 4.5, -3.0), (x, face - 4.5, WATER - 2)], 1.0, IRON, 8)
        for z in (-8.0, -14.0, -20.0, -26.0, -32.0):
            scene.thing(1.8, 0.8)
            scene.tube([(at - 6.0, face - 4.5, z), (at + 6.0, face - 4.5, z)], 0.8, IRON_LIGHT, 8)
        for x in (around + 26.0, around + 166.0, around + 296.0):
            scene.thing(1.8, 0.9)
            scene.box((x - 2.4, face - 1.8, -13.5), (x + 2.4, face, -9.0), IRON_DARK, 0.5)
            scene.thing(1.8, 0.8)
            scene.tube([(x + 4.6 * math.sin(a), face - 2.8, -16.0 - 4.6 * math.cos(a)) for a in [math.tau * k / 16 for k in range(17)]], 0.9, "7b5c47", 8)
        x = around + 226.0
        scene.thing(2.4, 1.2)
        scene.turned_out((x, face, -17.0), [(9.0, 0.0), (9.0, 2.6), (6.6, 2.6)], STONE_LIGHT, 22)
        scene.thing(0, 0.8)
        scene.turned_out((x, face, -17.0), [(6.8, 2.7), (6.6, 3.0)], "2b2628", 20)
        scene.thing(0, 0)
        scene.box((x - 2.6, face - 2.7, WATER), (x + 2.6, face - 1.6, -23.0), blend(WEED, STONE_DEEP, 0.3))


FENCE = 64.0 / S  # how far apart the picture comes round


def fence(scene):
    """The fence along the woods, running up the screen: a footing of concrete, posts that lean out at their heads and three strands of wire
    there, a rail, and the mesh between, of which one sees the edge alone. Out is west; at the east the picture is turned over."""
    chance = dice("fence")
    stones = [(chance.uniform(-11, 11), chance.uniform(0, FENCE), chance.choice((1.6, 2.2, 3.0))) for _ in range(9)]
    tufts = [(chance.choice((-1, -1, 1)) * chance.uniform(5, 9), chance.uniform(0, FENCE), chance.uniform(0.6, 1.0)) for _ in range(17)]
    for around in (-FENCE, 0.0, FENCE):
        for n in range(2):
            y = around + n * FENCE / 2
            scene.thing(2.4, 1.2)
            scene.box((-3.6, y, -1.0), (3.6, y + FENCE / 2, 4.0), ("9b9486", "918a7c")[n], 0.7)
            scene.thing(2.8, 1.4)
            scene.turned((0, y + 25, 4.0), [(2.2, 0), (2.2, 50.0), (2.6, 50.0), (2.6, 52.0)], IRON_LIGHT, 12)
            scene.thing(2.6, 1.2)
            scene.tube([(0, y + 25, 51.0), (-11.0, y + 25, 64.0)], 1.6, IRON, 10)
        for x, z in ((-3.6, 55.2), (-7.0, 59.3), (-10.6, 63.4)):
            scene.thing(1.4, 0.6)
            scene.tube([(x, around, z), (x, around + FENCE / 2, z - 0.6), (x, around + FENCE, z)], 0.55, "8b8f8c", 6)
        scene.thing(2.4, 1.0)
        scene.tube([(0, around, 49.0), (0, around + FENCE, 49.0)], 1.5, IRON_LIGHT, 10)
        for k, (x, y, size) in enumerate(stones):
            scene.thing(1.4, 0.6)
            block(scene, dice("stone", k), (x, y + around, size * 0.4), (size * 1.2, size, size * 0.7), ("8b8172", "9a907f")[k % 2])
        for k, (x, y, size) in enumerate(tufts):
            blades = dice("tuft", k)
            scene.thing(1.4, 0.6)
            for _ in range(9):
                a, lean = blades.uniform(0, math.tau), blades.uniform(0.2, 0.75)
                u, v = math.cos(a), math.sin(a)
                tall = size * blades.uniform(5, 10)
                foot = (x + u * 0.8, y + around + v * 0.8)
                scene.add([(foot[0] - v * 0.9, foot[1] + u * 0.9, 0.0), (foot[0] + v * 0.9, foot[1] - u * 0.9, 0.0), (foot[0] + u * tall * lean, foot[1] + v * tall * lean, tall)],
                          [(0, 1, 2)], blades.choice(("6c7a48", "7f8d55", "566540")))  # fmt: skip


def render(out, scratch, samples):
    scene = Scene()
    sea_wall(scene)
    save(picture(scene, scratch, samples, (0, -32, (320, 32))), out / "sea_wall.png")
    scene = Scene()
    lights.quay_rail(scene)
    save(picture(scene, scratch, samples, (0, -3, (64, 28))), out / "quay_rail.png")
    made = []
    for lit in (False, True):
        scene = Scene()
        lights.quay_lantern(scene, lit)
        made.append(picture(scene, scratch, samples, (-16, -6, (32, 88))))
    dark, glass = made
    glass[(glass[..., :3] - dark[..., :3]).max(axis=2) <= 0.05] = 0.0  # what the burning lamp alone changes, laid over the dark one
    save(dark, out / "quay_lantern.png")
    save(glass, out / "quay_lantern_glass.png")
    scene = Scene()
    fence(scene)
    made = picture(scene, scratch, samples, (-16, 0, (32, 64)))
    save(made, out / "fence_west.png")
    save(made[:, ::-1], out / "fence_east.png")
    return {"sea_wall": {"foot": [0, 0], "repeats": 320}, "quay_rail": {"foot": [0, 25], "repeats": 64}, "quay_lantern": {"foot": [16, 82]},
            "quay_lantern_glass": {"foot": [16, 82]}, "fence_west": {"foot": [16, 64], "repeats": 64}, "fence_east": {"foot": [16, 64], "repeats": 64}}  # fmt: skip
