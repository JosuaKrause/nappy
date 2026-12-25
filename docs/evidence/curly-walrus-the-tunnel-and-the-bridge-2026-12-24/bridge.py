"""The bridge the main road leaves the city by: a hanging bridge of riveted steel on stone piers, its road as wide as the city's main road and
no sidewalk on it, since only cars cross it.

The road's own piece repeats every `PIECE` pixels. What stands over it lies over whoever is on it: a tower every `PERIOD` pixels and the cables
between; the towers' beams alone cross the road. The first tower's upper beam carries the bridge's name. y = 0 is the map's edge, and the bridge runs south
from there, down the screen.
"""

import math
from pathlib import Path

import bpy
import edge
import lights
import numpy as np
from drawing import EDGE, FINE
from edge import STONE, STONE_DARK, STONE_DEEP, STONE_LIGHT, Rendered, S, Scene, blend, course, dice, name_plate, picture, put, save, within
from shore import WATER

PIECE = 256  # pixels
LONG = 1280  # pixels: `CityEdge.BRIDGE_DECK_PX`
EACH = PIECE / S / 8  # from one hanger to the next
STEEL, STEEL_LIGHT, STEEL_DARK, RIVET = "6f7f7c", "879793", "56645f", "9fada8"  # the gray-green the city's bridges are painted
RUST = "8a6249"
CABLE = 83.0  # how far from the middle the cables hang
TOWERS = (-330.0 / S, -1010.0 / S)
PERIOD = 680  # pixels from one tower to the next
TOWER_TOP, TOWER_HIGH = 85, 291  # where the first tower's picture begins, from the map's edge, and how high it is
SHADOW_FIRST = 338  # where the first tower's shadow begins
TALL, DECK_BEAM = 285.0, 122.0
GROUND = Path(edge.__file__).resolve().parents[3] / "art" / "illustrated" / "ground"


def ground(name):
    image = bpy.data.images.load(str(GROUND / f"{name}.png"))
    wide, high = image.size
    pixels = np.empty(wide * high * 4, dtype=np.float32)
    image.pixels.foreach_get(pixels)
    bpy.data.images.remove(image)
    return pixels.reshape(high, wide, 4)[::-1].astype(np.float64)


def deck(scene, y0, y1):
    """The two sides of the road: a curb of steel, a railing on posts, the ends of the beams that carry the deck. The road between is the game's."""
    n0, n1 = math.floor(y0 / EACH) - 1, math.ceil(y1 / EACH) + 1
    for side in (-1, 1):

        def box(a, b, low, high, z0, z1, color, cut=0.0, side=side):
            scene.box((side * a, low, z0), (side * b, high, z1), color, cut)

        for n in range(n0, n1):
            y = n * EACH
            scene.thing(2.6, 1.2)  # the end of a beam under the deck
            box(74, 92, y - 5, y + 5, -11, -3, STEEL_DARK, 0.6)
            scene.thing(2.0, 1.0)
            box(CABLE - 4, CABLE + 5, y - 6.5, y + 6.5, -3, 1.5, STEEL_LIGHT, 0.6)
            scene.thing(2.4, 1.2)  # the plate along the deck's edge
            box(72, 78, y - EACH / 2, y + EACH / 2, -9, 1.0, STEEL, 0.4)
            scene.thing(1.6, 0.8)
            box(63.5, 72, y - EACH / 2, y + EACH / 2, -3, 5.0, blend("8f8a80", "7d786f", (n % 2) * 0.6), 0.6)
            for k in (-1, 1):
                scene.thing(2.0, 1.0)
                box(72.5, 76.5, y + k * EACH / 4 - 1.6, y + k * EACH / 4 + 1.6, 1.0, 24.0, STEEL_DARK, 0.3)
        for z, half, color in ((9.0, 0.9, STEEL_DARK), (16.0, 0.9, STEEL_DARK), (25.0, 2.6, STEEL_LIGHT)):
            scene.thing(2.4 if half > 1 else 1.4, 0)
            box(74.5 - half, 74.5 + half, y0 - 60, y1 + 60, z - 1.0, z + 1.2, color, 0.4)
        for n in range(n0 * 2, n1 * 2):  # a row of rivets on the hand rail's plates
            scene.thing(0, 0)
            box(73.6, 75.4, n * EACH / 2 - 1.2, n * EACH / 2 + 1.2, 26.0, 26.6, RIVET)


def sag(y):
    """How high the cable hangs over a point of the deck."""
    first, second = TOWERS
    if y > first:
        t = y / first
        return 14.0 + (TALL + 4 - 14.0) * t**1.35
    t = (y - first) / (second - first)
    if t <= 1:
        return 44.0 + (TALL + 4 - 44.0) * (2 * t - 1) ** 2
    t = (second - y) / (first - 0.0)
    return TALL + 4 - (TALL - 10.0) * abs(t) ** 0.75


def cables(scene, end):
    for side in (-1, 1):
        points, y = [], -26.0
        while y > end:
            points.append((side * CABLE, y, sag(y)))
            y -= 12.0
        scene.thing(3.0, 1.2)
        scene.tube(points, 2.5, STEEL_DARK, 12)
        scene.thing(0, 0)
        scene.tube([(x, y - 0.4, z + 1.5) for x, y, z in points], 1.2, STEEL_LIGHT, 8)
        n = -1
        while n * EACH > end:
            y, n = n * EACH, n - 1
            if sag(y) > 20 and all(abs(y - t) > 22 for t in TOWERS):
                scene.thing(1.6, 0.8)
                scene.tube([(side * CABLE, y, 1.0), (side * CABLE, y, sag(y))], 0.8, STEEL, 6)
                scene.thing(1.8, 0.9)
                scene.box((side * CABLE - 3.2, y - 2.2, sag(y) - 3.0), (side * CABLE + 3.2, y + 2.2, sag(y) + 3.2), STEEL_LIGHT, 0.6)


def lattice(scene, x0, x1, z0, z1, y, wide, color):
    """Two bars crossed between two corners."""
    from math import atan2, cos, sin

    a = atan2(z1 - z0, x1 - x0)
    dx, dz = -sin(a) * wide / 2, cos(a) * wide / 2
    for flip in (0, 1):
        b0, b1 = (z1, z0) if flip else (z0, z1)
        k = -1 if flip else 1
        ring = [(x0 + dx * k, b0 + dz), (x0 - dx * k, b0 - dz), (x1 - dx * k, b1 - dz), (x1 + dx * k, b1 + dz)]
        points = [(x, y + d, z) for d in (-1.2 - flip, 1.2 - flip) for x, z in ring]
        scene.thing(2.2, 1.0)
        scene.add(points, [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)], color)


def sign(scene, y):
    """The bridge's name on the upper beam of the tower at `y`: the plate on a panel of steel riveted to the beam."""
    scene.thing(3.0, 1.4)
    scene.box((-61.0, y - 10.5, TALL - 29.0), (61.0, y - 7.0, TALL - 3.0), STEEL, 0.8)
    scene.thing(2.8, 1.3)
    scene.box((-64.0, y - 12.5, TALL - 3.0), (64.0, y - 6.0, TALL + 2.0), STEEL_LIGHT, 0.8)
    for x in (-58.5, 58.5):
        for z in (TALL - 26.0, TALL - 16.5, TALL - 7.0):
            scene.thing(0, 0)
            scene.ball((x, y - 10.6, z), (0.9, 0.5, 0.9), RIVET, around=8, down=5)
    name_plate(scene, "SOUTH BRIDGE", y - 11.5, TALL - 24.5)


def tower(scene, y):
    """Two legs of riveted steel on piers of stone in the water, with beams over the road."""
    chance = dice("tower", round(y))
    for side in (-1, 1):
        x = side * 98.0
        z, tall = WATER - 2.0, 9.0
        while z < 6.0:
            out = 5.0 if z < WATER + 10 else 2.0
            for k in range(2):
                a, b = x - 23.0 - out + k * (23.0 + out), x + k * (23.0 + out)
                scene.thing(2.8, 1.3)
                scene.box((a, y - 24.0 - out, z), (b, y + 24.0 + out, min(z + tall, 7.0)), chance.choice((STONE, STONE_DARK, STONE)) if z > WATER + 8 else STONE_DEEP, 1.0)
            z += tall
        scene.thing(3, 1.4)
        scene.box((x - 27.0, y - 27.0, 7.0), (x + 27.0, y + 27.0, 11.0), STONE_LIGHT, 1.2)
        scene.thing(3.2, 1.5)
        scene.box((x - 15.0, y - 15.0, 11.0), (x + 15.0, y + 15.0, 20.0), STEEL_DARK, 0.8)
        for k in (-1, 1):  # the leg: two plates with crossed bars between them
            scene.thing(3.2, 1.5)
            scene.box((x + k * 11.0 - 3.0, y - 11.0, 20.0), (x + k * 11.0 + 3.0, y + 11.0, TALL), STEEL if k * side > 0 else STEEL_LIGHT, 0.7)
        scene.thing(0, 0.8)
        scene.box((x - 8.0, y + 4.0, 20.0), (x + 8.0, y + 6.0, TALL), STEEL_DARK)
        z = 20.0
        while z < TALL - 20:
            lattice(scene, x - 8.5, x + 8.5, z + 2, z + 21, y - 9.0, 2.6, STEEL_LIGHT)
            scene.thing(2.0, 1.0)
            scene.box((x - 14.5, y - 12.5, z - 1.6), (x + 14.5, y - 9.0, z + 1.6), STEEL_LIGHT, 0.3)
            for u in (-12.0, 12.0):
                scene.thing(0, 0)
                scene.ball((x + u, y - 12.6, z), (0.8, 0.5, 0.8), RIVET, around=8, down=5)
            z += 23.0
        scene.thing(3.2, 1.5)
        scene.box((x - 18.0, y - 15.0, TALL), (x + 18.0, y + 15.0, TALL + 7.0), STEEL_LIGHT, 1.0)
        scene.thing(3.0, 1.4)
        scene.box((side * CABLE - 6.0, y - 12.0, TALL + 1.0), (side * CABLE + 6.0, y + 12.0, TALL + 10.0), STEEL_DARK, 1.6)
        scene.thing(3.0, 1.4)
        scene.turned((x, y, TALL + 7), [(8.0, 0), (8.0, 3), (3.0, 6), (3.0, 9), (6.0, 13), (6.4, 17), (4.0, 22), (0.01, 26)], STEEL, 18)
        # The bracket under the lower beam, a quarter round.
        scene.thing(2.6, 1.3)
        turn = [(side * (87.0 - 26.0 * (1 - math.cos(a))), DECK_BEAM - 26.0 + 26.0 * math.sin(a)) for a in np.linspace(0, math.pi / 2, 8)]
        ring = [*turn, (side * 87.0, DECK_BEAM + 1.0)]
        points = [(u, v, w) for v in (y - 4.0, y + 4.0) for u, w in ring]
        m = len(ring)
        scene.add(points, [tuple(range(m)), tuple(range(m, 2 * m))[::-1], *((k, (k + 1) % m, m + (k + 1) % m, m + k) for k in range(m))], STEEL)
    for low, high in ((DECK_BEAM, DECK_BEAM + 20.0), (TALL - 26.0, TALL - 4.0)):
        for z0, z1, color in ((low, low + 4.5, STEEL_LIGHT), (high - 4.5, high, STEEL_LIGHT)):
            scene.thing(3.0, 1.4)
            scene.box((-86.0, y - 8.0, z0), (86.0, y + 8.0, z1), color, 0.6)
        scene.thing(0, 0.6)
        scene.box((-86.0, y - 1.0, low + 4.0), (86.0, y + 1.0, high - 4.0), STEEL_DARK)
        for k in range(8):
            a = -84.0 + k * 21.0
            lattice(scene, a, a + 21.0, low + 4.5, high - 4.5, y - 5.0, 2.2, STEEL)


def landing(scene, lit=False):
    """The stone the bridge comes ashore on: on either side a block out into the water with a pylon and its lantern, where the cables go down."""
    chance = dice("landing")
    for side in (-1, 1):
        a, b = sorted((side * 73.0, side * 118.0))
        z, tall, row = WATER - 2.0, (0.0 - WATER + 2.0) / 3, 0
        while row < 3:
            course(scene, chance, a, b, -112.0, 0.0, z, z + tall, 26.0, (STONE_DEEP,) if row == 0 else (STONE, STONE_DARK, STONE_DARK), 0.5 * (row % 2), 2.6, 1.2, 0.8)
            z, row = z + tall, row + 1
        for k in range(4):
            scene.thing(2.6, 1.3)
            scene.box((a - 1.5, -114.0 + k * 28.5, 0.0), (b + 1.5, -114.0 + (k + 1) * 28.5, 4.0), (STONE_LIGHT, blend(STONE_LIGHT, STONE, 0.5))[k % 2], 0.9)
        x = side * 97.0
        z = 4.0
        for half, high, color in ((17.0, 10.0, STONE_DARK), (14.5, 13.0, STONE), (14.5, 13.0, blend(STONE, STONE_LIGHT, 0.4)), (14.5, 13.0, STONE), (17.5, 4.5, STONE_LIGHT)):
            scene.thing(3.2, 1.5)
            scene.box((x - half, -86.0 - half, z), (x + half, -86.0 + half, z + high), color, 1.2)
            z += high
        held = Scene()
        lights.lantern_head(held, 0.0, lit, 6.4, 16.0)
        put(scene, held, (x, -86.0, z + 5.0))
        scene.thing(2.4, 1.0)
        scene.turned((x, -86.0, z), [(5.0, 0.0), (5.0, 1.5), (2.4, 3.0), (2.4, 5.0)], "474b4b", 14)
        scene.thing(3.0, 1.4)  # the iron shoe the cable goes down into
        scene.box((side * CABLE - 6.0, -40.0, 4.0), (side * CABLE + 6.0, -18.0, 15.0), STEEL_DARK, 2.0)


def road(high, foot, joints):
    """The game's own asphalt with the main road's line on it, and the steel joints across it."""
    asphalt, line, gutter = ground("asphalt"), ground("line_main"), ground("gutter_e")
    made = np.zeros((high, 200, 4))
    for y in range(high):
        made[y, 36:164] = asphalt[(y - foot) % asphalt.shape[0], :128]
        mark = line[(y - foot) % line.shape[0]]
        made[y, 94:106, :3] = made[y, 94:106, :3] * (1 - mark[:, 3:]) + mark[:, :3] * mark[:, 3:]
        side = gutter[(y - foot) % gutter.shape[0]]
        for at, strip in ((156, side), (36, side[::-1])):
            made[y, at : at + 8, :3] = made[y, at : at + 8, :3] * (1 - strip[:, 3:]) + strip[:, :3] * strip[:, 3:]
    for at in joints:
        for k, share in ((-2, 0.55), (-1, 1.45), (0, 0.45), (1, 1.45), (2, 0.55)):
            row = (at + k) % high
            made[row, 36:164, :3] = np.clip(made[row, 36:164, :3] * share, 0, 1)
        made[at % high, 36:164:3, :3] *= 1.9
    return np.clip(made, 0, 1)


def over(under, top):
    a, b = top[..., 3:], under[..., 3:]
    whole = a + b * (1 - a)
    return np.dstack([(top[..., :3] * a + under[..., :3] * b * (1 - a)) / np.maximum(whole, 1e-9), whole])


def shadow(scene, scratch, west, wide):
    """What the bridge throws on the water: every point falls half its height over the water to the west and as far south, as in the streets."""
    pressed = Scene()
    pressed.thing()
    for points, faces in scene.parts.values():
        up = [0.5 * max(z - WATER, 0.0) for _x, _y, z in points]
        pressed.add([(x - u, y - u / S, WATER) for (x, y, _z), u in zip(points, up, strict=True)], faces, "ffffff")
    made = np.zeros((LONG, wide, 4))
    made[..., :3] = 1.0  # the game gives it the color of its shadows
    for top in range(0, LONG, 320):
        near = within(pressed, west - 20, west + wide + 20, -top - 340, -top + 20)
        mask = Rendered(near, Scene(), west, -top - 320, (wide, 320), scratch).plain("color")[..., 3] > 0.5
        fine = mask[EDGE * FINE : -EDGE * FINE, EDGE * FINE : -EDGE * FINE]
        made[top : top + 320, :, 3] = fine.reshape(320, FINE, wide, FINE).mean(axis=(1, 3))
    return made


def over_the_road(scratch, samples):
    """What stands over whoever is on the deck, cut into the pieces it is laid from: a tower with the cables beside it, the plate with the
    bridge's name that lies over the first tower, and the cables between, from the shore to the first tower and from one tower to the next."""
    scene = Scene()
    cables(scene, -LONG / S - 40)
    for y in TOWERS:
        tower(scene, y)
    whole = picture(scene, scratch, samples, (-128, -LONG, (256, LONG)), (256, 320))
    first, second = TOWER_TOP, TOWER_TOP + PERIOD
    ends = [np.vstack([whole[:first, a:b], whole[first + TOWER_HIGH : second, a:b]]) for a, b in ((39, 51), (205, 217))]
    sign(scene, TOWERS[0])
    named = picture(scene, scratch, samples, (-128, -first - 60, (256, 60)), (256, 60))
    plain = whole[first : first + 60]
    named[np.abs(named - plain).max(axis=2) <= 0.02] = 0.0
    named[:, :60] = named[:, 196:] = 0.0  # past the panel it is the beam, the same but for the light's noise
    return whole[first : first + TOWER_HIGH], named, np.hstack(ends)


def render(out, scratch, samples):
    scene = Scene()
    deck(scene, -PIECE / S, 0.0)
    made = picture(scene, scratch, samples, (-100, -PIECE, (200, PIECE)), (200, 256))
    save(over(road(PIECE, 0, (128,)), made), out / "bridge_deck.png")
    scene = Scene()
    landing(scene)
    made = picture(scene, scratch, samples, (-124, -108, (248, 160)), (248, 160))
    save(made[:, :62], out / "bridge_landing_west.png")
    save(made[:, 186:], out / "bridge_landing_east.png")
    scene = Scene()
    landing(scene, True)
    burning = picture(scene, scratch, samples, (-124, -108, (248, 160)), (248, 160))
    burning[(burning[..., :3] - made[..., :3]).max(axis=2) <= 0.05] = 0.0
    save(burning[:, :62], out / "bridge_glow_west.png")
    save(burning[:, 186:], out / "bridge_glow_east.png")
    for made, named in zip(over_the_road(scratch, samples), ("tower", "sign", "cables"), strict=True):
        save(made, out / f"bridge_{named}.png")
    scene = Scene()
    cables(scene, -LONG / S - 40)
    for y in TOWERS:
        tower(scene, y)
    for y in range(4):
        deck(scene, -(y + 1) * LONG / 4 / S, -y * LONG / 4 / S)
    scene.box((-78.0, -LONG / S, -9.0), (78.0, 0.0, 0.0), STEEL)
    # The deck hides the middle of its shadow: what is seen west of it and east of it, side by side, up to the second tower's, at half the size.
    whole = shadow(scene, scratch, -290, 418)[: SHADOW_FIRST + PERIOD]
    seen = np.hstack([whole[:, :220], whole[:, 360:]])
    half = seen.reshape(seen.shape[0] // 2, 2, seen.shape[1] // 2, 2, 4).mean(axis=(1, 3))
    save(half, out / "bridge_shadow.png")
    tower_foot = [128, round(-TOWERS[0] * S) - TOWER_TOP]
    return {
        "bridge_deck": {"foot": [100, 0], "repeats": PIECE}, 
        "bridge_landing_west": {"foot": [124, 52]}, "bridge_landing_east": {"foot": [-62, 52]},
        "bridge_glow_west": {"foot": [124, 52]}, "bridge_glow_east": {"foot": [-62, 52]},
        "bridge_tower": {"foot": tower_foot, "first": round(-TOWERS[0] * S), "repeats": PERIOD}, "bridge_sign": {"foot": tower_foot},
        "bridge_cables": {"first": TOWER_TOP, "west": -89, "east": 77, "wide": 12},
        "bridge_shadow": {"first": SHADOW_FIRST, "repeats": PERIOD, "west": -290, "west_wide": 220, "east": 70, "scale": 2},
    }  # fmt: skip
