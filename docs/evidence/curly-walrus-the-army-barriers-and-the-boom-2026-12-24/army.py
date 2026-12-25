"""The army's roadblock, in three kinds: A, tall walls of concrete with one coil of wire on top; B, baskets of wire mesh filled with earth, with
sandbags on them; C, blocks of concrete with steel hedgehogs before them.

Laid out of the same pieces as the police's (`roadblock.py` of the first version): a sidewalk's, a road's and an alley mouth's, each on the
ground the game's body covers. One unit is 4 cm.
"""

import math
import random

from frame import OLIVE, OLIVE_DARK, OLIVE_LIGHT, WHITE, Frame, bags, level, plate
from pieces import TAU, blend, flat, rock
from roadblock import SPANS, block, free_of_men

CONCRETE, CONCRETE_TOP, CONCRETE_DARK, DAMP = "b4b6b1", "d6d7d0", "8f918d", "77766f"
CLOTH, CLOTH_DARK, MESH, EARTH, EARTH_LIGHT = "66704b", "4a5237", "a5ac86", "6b5038", "87694b"
RUST, RUST_LIGHT, RUST_DARK = "8d5637", "b0754c", "5d3a2b"
HIGH = {"A": 42.0, "B": 34.0, "C": 28.0}  # how high each kind stands


def one_coil(on, u0, u1, z, r, pitch, seed):
    """One coil of the army's folding wire, pulled out until one sees through it: rings that lean along the row and lie over each other, light
    where the sky is on them and dark below."""
    chance, steps, lean = random.Random(seed), 20, r * 0.75
    u0, u1 = u0 + lean, u1 - lean
    turns = max(1, round((u1 - u0) / pitch))
    path = []
    for i in range(turns * steps + 1):
        a = TAU * i / steps
        wide = r * (1.0 + 0.04 * math.sin(a * 0.37 + seed))
        path.append((u0 + (u1 - u0) * i / (turns * steps) + lean * math.sin(a), wide * math.sin(a), z + wide * math.cos(a)))
    on.thing(0, 0)
    for i in range(len(path) - 1):
        above = path[i][2] + path[i + 1][2] > 2 * z
        on.tube(path[i : i + 2], 0.5, "e4e8e6" if above else "85898c", 6)
    for i in range(2, len(path) - 2, 5):  # its barbs
        u, p, q = path[i]
        a = chance.uniform(0, TAU)
        d = (1.1 * math.cos(a), 1.3 * math.sin(a))
        on.tube([(u - d[0], p, q - d[1]), (u + d[0], p, q + d[1])], 0.35, "f4f6f4", 4)


def wall(on, u0, u1, high, seed, word=None):
    """One panel of a tall wall of concrete, as armies set them up along roads: a broad foot, a thin upright, a notch in its top a crane takes it
    by, and a gap to the next."""
    chance = random.Random(seed)
    half = (u1 - u0) / 2 - 0.7
    here = on.within((u0 + u1) / 2, 0.0)
    tone = blend(CONCRETE, chance.choice((CONCRETE_TOP, CONCRETE_DARK)), chance.uniform(0.05, 0.3))
    here.thing(3.5, 2.0)
    here.prism(-half, half, [(-12.0, 0.0), (12.0, 0.0), (12.0, 4.0), (5.0, 11.0), (3.8, high), (-3.8, high), (-5.0, 11.0), (-12.0, 4.0)], tone)
    here.thing(0, 0.8)
    here.box((-half + 0.6, -3.2, high), (-3.0, 3.2, high + 0.5), CONCRETE_TOP)  # the top is worn pale, but for the notch
    here.box((3.0, -3.2, high), (half - 0.6, 3.2, high + 0.5), CONCRETE_TOP)
    here.box((-2.4, -3.9, high - 3.0), (2.4, 3.9, high + 0.2), "4d4c4a")
    here.thing(0, 0)

    def face(u, z, side):  # on the upright
        return here.at(u, side * (3.8 + (high - z) * 1.2 / (high - 11.0) + 0.15), z)

    def patch(corners, side, color):
        here.scene.add([face(u, z, side) for u, z in corners], [(0, 1, 2, 3)], color)

    for side in (-1.0, 1.0):
        here.scene.add([here.at(u, side * 12.15, z) for u, z in ((-half, 0.0), (half, 0.0), (half, 3.4), (-half, 3.4))], [(0, 1, 2, 3)], DAMP)
        patch(((-half, 12.0), (half, 12.0), (half, 16.0), (-half, 16.0)), side, OLIVE)  # the unit's band of paint
        for _ in range(4):  # what rain left on it
            u, wide, down = chance.uniform(-half * 0.9, half * 0.9), chance.uniform(0.6, 1.4), chance.uniform(18.0, 30.0)
            streak = ((u - wide * 0.4, down), (u + wide * 0.4, down), (u + wide, high - 0.5), (u - wide, high - 0.5))
            patch(streak, side, blend(tone, "6f6a62", 0.35))
        for u in (-half * 0.55, half * 0.55):  # the two holes its mold left
            patch(((u - 0.8, 23.2), (u + 0.8, 23.2), (u + 0.8, 24.8), (u - 0.8, 24.8)), side, CONCRETE_DARK)
    if word:
        here.words((word,), 0.0, level(here.at(0.0, -4.2)[1], high - 7.0), -4.35, "2f3326", 1.0, slope=0.04)
    for _ in range(2):  # a chipped edge
        here.thing(0, 0.5)
        u = chance.choice((-1, 1)) * half * chance.uniform(0.85, 1.0)
        rock(here.scene, here.at(u, -3.6, chance.uniform(high - 9.0, high)), chance.uniform(0.7, 1.2), CONCRETE_TOP, chance)


def basket(on, u0, u1, high, seed, word=None):
    """One basket of steel mesh lined with cloth and filled with earth: its faces bulge, the mesh stands on them, the earth lies heaped on top."""
    chance = random.Random(seed)
    half, deep = (u1 - u0) / 2 - 0.4, 12.0
    here = on.within((u0 + u1) / 2, 0.0)
    cloth = blend(CLOTH, chance.choice((CLOTH_DARK, OLIVE_LIGHT)), chance.uniform(0.0, 0.25))

    def out(u, z):  # how far a face stands out
        return deep + 1.9 * math.cos(math.pi * u / (2 * half)) * math.sin(math.pi * min(1.0, 0.15 + 0.75 * (1 - z / high)))

    here.thing(3.5, 2.0)
    n, m = 8, 6
    us = [-half + 2 * half * i / n for i in range(n + 1)]
    zs = [high * k / m for k in range(m + 1)]
    here.box((-half, -deep, 0.0), (half, deep, high - 1.5), CLOTH_DARK)
    for side in (-1.0, 1.0):
        points = [here.at(u, side * out(u, z), z) for z in zs for u in us]
        faces = [(k * 9 + i, k * 9 + i + 1, k * 9 + i + 10, k * 9 + i + 9) for k in range(m) for i in range(n)]
        here.scene.add(points, faces if side < 0 else [f[::-1] for f in faces], cloth)
    here.thing(0, 0.6)
    steps = (-1.0, -0.5, 0.0, 0.5, 1.0)
    heap = [here.at(half * a, deep * b, high - 1.4 + 3.4 * (1 - a * a) * (1 - b * b) + chance.uniform(0.0, 0.6)) for b in steps for a in steps]
    faces = [(r * 5 + c, r * 5 + c + 1, r * 5 + c + 6, r * 5 + c + 5) for r in range(4) for c in range(4)]
    here.scene.add(heap, faces, blend(EARTH, EARTH_LIGHT, chance.uniform(0.0, 0.5)))
    for _ in range(7):
        here.thing(0, 0.5)
        stone = here.at(chance.uniform(-half * 0.8, half * 0.8), chance.uniform(-deep * 0.75, deep * 0.75), high + 0.6)
        rock(here.scene, stone, chance.uniform(0.8, 1.6), EARTH_LIGHT, chance)
    # The mesh: a wire every 20 cm on both faces, and a rim round the top.
    here.thing(0, 0)
    across = max(3, round(2 * half / 5.0))
    for side in (-1.0, 1.0):
        for i in range(across + 1):
            u = -half + 2 * half * i / across
            here.tube([(u, side * (out(u, z) + 0.3), z) for z in zs], 0.36, MESH, 5)
        for z in zs[1:]:
            here.tube([(u, side * (out(u, z) + 0.3), z) for u in us], 0.36, MESH, 5)
    for u in (-half, half):
        here.thing(0, 0)
        if abs(here.at(u, 0.0)[1]) > SPANS["alley"][1] / 2 - 8.0 or here.turn == 0.0:  # an end that may be seen has its cloth and mesh too
            face = [here.at(u * 1.01, v, z) for v, z in ((-deep, 0.0), (deep, 0.0), (deep, high - 1.5), (-deep, high - 1.5))]
            here.scene.add(face, [(0, 1, 2, 3)], cloth)
            for v in (-deep / 2, 0.0, deep / 2):
                here.tube([(u * 1.02, v, 0.0), (u * 1.02, v, high)], 0.36, MESH, 5)
            for z in zs[1:-1]:
                here.tube([(u * 1.02, -deep, z), (u * 1.02, deep, z)], 0.36, MESH, 5)
        here.tube([(u, -deep, high), (u, deep, high)], 0.45, MESH, 5)
        for side in (-1.0, 1.0):  # the spirals that join it to the next
            here.thing(1, 0.6)
            here.post(u, side * deep, 0.0, high + 1.0, 0.9, "3c4230", 8)
    if word:
        here.thing(1.5, 0.8)
        top = level(here.at(0.0, -deep - 3.0)[1], high - 7.0)
        here.box((-11.0, -deep - 2.9, top - 9.4), (11.0, -deep - 2.2, top + 1.4), OLIVE_DARK)
        here.words((word,), 0.0, top, -deep - 3.0, WHITE)


def hedgehog(on, u, v, seed, r=17.0):
    """A hedgehog of three steel beams bolted through each other, that no car drives over: it stands on three of their six ends."""
    chance = random.Random(seed)
    here = on.within(u, v, 0.0, chance.uniform(-0.35, 0.35))
    up = r / math.sqrt(3.0)
    flat_, high = math.sqrt(2 / 3), 1 / math.sqrt(3)
    ways = [(flat_ * math.cos(TAU * k / 3 + 0.5), flat_ * math.sin(TAU * k / 3 + 0.5), high) for k in range(3)]  # at right angles to each other
    for k, way in enumerate(ways):
        side, other = ways[(k + 1) % 3], ways[(k + 2) % 3]
        here.thing(3, 1.2)
        for a, b0, b1, color in ((2.6, 1.6, 2.4, RUST_LIGHT), (2.6, -2.4, -1.6, RUST), (0.5, -1.6, 1.6, RUST_DARK)):  # its flanges and its web
            points = []
            for t in (-r, r):
                for p, q in ((-a, b0), (a, b0), (a, b1), (-a, b1)):
                    x, y, z = (way[i] * t + side[i] * (p + 1.2) + other[i] * q for i in range(3))
                    points.append(here.at(x, y, max(z + up, 0.0)))
            here.scene.add(points, [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], color)
    here.thing(1, 0.5)
    here.scene.ball(here.at(0.0, 0.0, up), (3.0, 3.0, 3.0), RUST_DARK)


def lengths(u0, u1, about):
    count = max(1, round((u1 - u0) / about))
    return [(u0 + (u1 - u0) * k / count, u0 + (u1 - u0) * (k + 1) / count) for k in range(count)]


def army(on, kind, part, posts=None, low_end=False):
    """The army's piece for `part` of the street. Beside a row that lies down the screen nothing stands where a man does (`POSTS` of `posts`).
    With `low_end` its first length is a low one: that end lies over a sidewalk that may be the free one."""
    across = on.turn != 0.0
    long = SPANS[part][1 if across else 0]
    seed, high = {"sidewalk": 3, "road": 5, "alley": 7}[part], HIGH[kind]
    if kind == "A":
        panels = lengths(-long / 2, long / 2, 27.0)
        for n, (a, b) in enumerate(panels):
            if n == 0 and low_end:
                block(on, a, b, seed + n)
            else:
                wall(on, a, b, high, seed + n, "ARMY" if not across and n % 2 == 1 else None)
        one_coil(on, panels[1][0] if low_end else -long / 2, long / 2, high + 7.4, 7.6, 9.5, seed)
    elif kind == "B":
        for n, (a, b) in enumerate(lengths(-long / 2, long / 2, 27.0)):
            basket(on, a, b, high * 0.62 if n == 0 and low_end else high, seed + n, "ARMY" if not across and n % 2 == 1 else None)
        top = on.within(0.0, 0.0, high)
        if part == "road":  # a soldier's cover over the middle of the road, with a gap to look through
            for u in (-19.0, 19.0):
                bags(top, u - 12.0, u + 12.0, -4.0, 3, 11 + round(u), long=12.0, deep=9.5)
            bags(top, -7.0, 7.0, -4.0, 1, 5, long=12.0, deep=9.5)
        else:
            bags(top, -long / 2 + 3.0, long / 2 - 3.0, -4.0, 1, seed + 9, deep=9.5)
    else:
        for n, (a, b) in enumerate(lengths(-long / 2, long / 2, 40.0)):
            block(on, a, b, seed + n, "ARMY" if not across and n % 2 == 0 else None)
        stretches = free_of_men(posts or part, long) if across else [(-long / 2, long / 2)]
        for side in (1.0, -1.0):
            for a, b in stretches:
                for n, (c, d) in enumerate(lengths(a, b, 38.0)):
                    hedgehog(on, (c + d) / 2, side * 25.0, seed + 10 * n + (3 if side > 0 else 0))


def keep_out(scene, at, turn, foot):
    plate(Frame(scene, at, turn), ("KEEP", "OUT"), foot, 26.0, posts=(-8.0, 8.0), head=("ARMY", OLIVE))


def piece(kind, part, across):
    def build(scene):
        flat(scene, far=900.0)
        on = Frame(scene, (0.0, 0.0, 0.0), -math.pi / 2 if across else 0.0)
        if part == "road_open":  # the one she can pass on the far sidewalk says nothing of a shut street
            army(on, kind, "road", posts=part, low_end=across)
            return
        if part == "sidewalk_manned":
            army(on, kind, "sidewalk", posts=part)
            return
        if part == "road" and not across:  # beside the man who stands behind the middle of the row
            keep_out(scene, (31.0, {"A": 17.0, "B": 18.0, "C": 13.0}[kind], 0.0), 0.0, {"A": 52.0, "B": 46.0, "C": 42.0}[kind])
        army(on, kind, part)
        if part == "road" and across:  # one on either side, turned to whoever comes from beyond the row
            keep_out(scene, (-30.0, 31.0, 0.0), math.radians(24.0), 42.0)
            keep_out(scene, (30.0, 31.0, 0.0), math.radians(-24.0), 42.0)

    return build


PARTS = [(part, across) for part in ("sidewalk", "road", "alley", "road_open") for across in (False, True)] + [("sidewalk_manned", True)]


def things(kind):
    return {f"army_{part}_{'across' if across else 'up'}": piece(kind, part, across) for part, across in PARTS}
