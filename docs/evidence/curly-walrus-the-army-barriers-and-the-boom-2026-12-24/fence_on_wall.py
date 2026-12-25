"""The army's roadblock the player chose by a photograph: a low wall of concrete, a fence of chain link standing on it, and posts that end in a Y of
two arms with straight strands of barbed wire. With `coils` the far arm carries one flat row of even rings between two strands instead.

Laid out of the same pieces as `army.py`'s kinds, each on the ground the game's body covers. One unit is 4 cm.
"""

import math
import random

from army import CONCRETE, CONCRETE_DARK, CONCRETE_TOP, DAMP, PARTS, lengths
from frame import OLIVE, OLIVE_DARK, Frame, level, plate
from pieces import TAU, blend, flat, rock
from roadblock import SPANS

SOOT, JOINT = "2f2b2a", "4b4946"
STEEL, STEEL_LIGHT, STEEL_DARK = "8d9498", "b4babc", "5d6468"
RUST = "8a5a3c"
WIRE = "6a7074"  # darker than a sidewalk and lighter than asphalt, so that one thin strand is seen on both
WALL, RAIL = 28.0, 60.0  # the concrete reaches her chest, the fence as high again and more
OUT, UP = 8.5, 10.0  # how far an arm of the Y reaches to its side, and up


def length_of_wall(on, u0, u1, seed, ends, word=None):
    """One length of the wall: upright faces, a foot, a dark joint to the next (none at the
    `ends` of the row), rain and damp on it, soot here and there, a chipped edge."""
    chance = random.Random(seed)
    half, deep = (u1 - u0) / 2 - 0.6, 5.0
    here = on.within((u0 + u1) / 2, 0.0)
    tone = blend(CONCRETE, chance.choice((CONCRETE_TOP, CONCRETE_DARK)), chance.uniform(0.05, 0.4))
    here.thing(0, 0)
    left, right = (0.0 if u in ends else 0.7 for u in (u0, u1))
    here.box((-half - left + 0.1, -deep + 1.4, 0.0), (half + right - 0.1, deep - 1.4, WALL - 2.0), JOINT)
    here.thing(3.5, 1.6)
    here.prism(-half, half, [(-9.0, 0.0), (9.0, 0.0), (9.0, 3.0), (deep, 6.5), (deep, WALL), (-deep, WALL), (-deep, 6.5), (-9.0, 3.0)], tone)
    here.thing(0, 0)
    here.box((-half + 0.5, -deep + 0.5, WALL), (half - 0.5, deep - 0.5, WALL + 0.3), CONCRETE_TOP)

    def patch(corners, side, color, off=0.15):
        here.scene.add([here.at(u, side * (deep + off), z) for u, z in corners], [tuple(range(len(corners)))], color)

    for side in (-1.0, 1.0):
        here.scene.add([here.at(u, side * 9.1, z) for u, z in ((-half, 0.0), (half, 0.0), (half, 2.6), (-half, 2.6))], [(0, 1, 2, 3)], DAMP)
        for _ in range(4):
            u, wide, down = chance.uniform(-half * 0.9, half * 0.9), chance.uniform(0.5, 1.3), chance.uniform(9.0, WALL * 0.7)
            patch(((u - wide * 0.3, down), (u + wide * 0.3, down), (u + wide, WALL - 0.3), (u - wide, WALL - 0.3)), side, blend(tone, "6d6860", 0.4), 0.2)
        if word is None and chance.random() < 0.4:  # what burned before it
            middle, wide = chance.uniform(-half * 0.3, half * 0.3), half * 0.7
            for share, strength in ((1.0, 0.22), (0.7, 0.42)):
                ring = [(middle + wide * share * math.cos(TAU * k / 24) * chance.uniform(0.85, 1.0), 7.0 + 15.0 * share * math.sin(TAU * k / 24)) for k in range(13)]
                patch(ring, side, blend(tone, SOOT, strength), 0.25 + 0.05 * strength)
    if word:
        here.words((word,), 0.0, level(here.at(0.0, -deep - 0.5)[1], WALL - 7.0), -deep - 0.5, OLIVE_DARK)
    here.thing(0, 0.5)
    rock(here.scene, here.at(chance.choice((-1, 1)) * half * 0.9, -deep, WALL - chance.uniform(0.3, 2.0)), 1.1, CONCRETE_TOP, chance)


def chain_link(on, u0, u1):
    """The mesh between two posts: wires that cross aslant, a light top rail and a wire along the foot."""
    a, b, low, high, pitch = u0 + 1.2, u1 - 1.2, WALL + 1.5, RAIL - 1.5, 5.2
    on.thing(0, 0)
    tall, wide = high - low, b - a
    for k in range(math.ceil((wide + tall) / pitch)):
        s = k * pitch + pitch / 2
        ends = [(max(s - tall, 0.0), min(s, tall)), (min(s, wide), max(s - wide, 0.0))]  # from its left upper end to its right lower one
        if ends[1][0] - ends[0][0] > 0.5:
            on.tube([(a + u, 0.0, low + z) for u, z in ends], 0.24, STEEL_DARK, 4)
            on.tube([(b - u, 0.3, low + z) for u, z in ends], 0.24, STEEL, 4)
    on.tube([(a, 0.0, low), (b, 0.0, low)], 0.4, STEEL, 5)
    on.thing(1.0, 0.6)
    on.tube([(u0, 0.0, RAIL), (u1, 0.0, RAIL)], 1.0, STEEL_LIGHT, 6)


def post(on, u):
    on.thing(2.0, 1.0)
    on.box((u - 2.6, -2.6, WALL), (u + 2.6, 2.6, WALL + 1.4), STEEL_DARK)
    on.post(u, 0.0, WALL, RAIL + 1.0, 1.4, STEEL, 8)
    for side in (-1.0, 1.0):
        on.tube([(u, 0.0, RAIL), (u, side * OUT, RAIL + UP)], 1.0, STEEL_LIGHT, 6)


def barbs(on, points, color):
    """A barb of two points across the wire at every one of `points` (u, v, z)."""
    for u, v, z in points:
        for lean in (-0.7, 0.7):
            on.tube([(u + lean, v - 0.7 * lean, z - 1.2), (u - lean, v + 0.7 * lean, z + 1.2)], 0.28, color, 4)


def strand(on, u0, u1, side, share, color, shift=0.0):
    """One strand, straight and tight from post to post, `share` of the way up the arm on `side`, a barb at every even step."""
    v, z = side * OUT * share, RAIL + UP * share
    on.thing(0, 0)
    on.tube([(u0, v, z), (u1, v, z)], 0.36, color, 5)
    count = round((u1 - u0) / 11.0)
    barbs(on, [(u0 + (u1 - u0) * (i + 0.5 + shift) / count, v, z) for i in range(count)], color)


def rings(on, u0, u1, side, r=6.0):
    """One flat row of round rings along the arm on `side`, all alike, each a third over the next, barbs at even distances. In a row that lies
    down the screen, where they are seen aslant, they only touch: over each other they would run together at the game's size."""
    long = math.hypot(OUT, UP)
    apart = 4 / 3 if on.turn == 0.0 else 2.3
    count = round((u1 - u0 - 2 * r) / (r * apart))
    step, middle = (u1 - u0 - 2 * r) / count, 0.52 * long
    on.thing(0, 0)
    for i in range(count + 1):
        path = []
        for k in range(25):
            along = (middle + r * math.sin(TAU * k / 24)) / long
            path.append((u0 + r + step * i + r * math.cos(TAU * k / 24), side * OUT * along + 0.25 * (-1) ** i, RAIL + UP * along))
        on.tube(path, 0.4, RUST, 6)
        if on.turn == 0.0:
            barbs(on, path[1:-1:4], RUST)


def piece(coils, part, across):
    def build(scene):
        flat(scene, far=900.0)
        on = Frame(scene, (0.0, 0.0, 0.0), -math.pi / 2 if across else 0.0)
        its = {"road_open": "road", "sidewalk_manned": "sidewalk"}.get(part, part)
        long, seed = SPANS[its][1 if across else 0], {"sidewalk": 3, "road": 5, "alley": 8}[its]
        a, b = -long / 2, long / 2
        for n, (c, d) in enumerate(lengths(a, b, 42.0)):
            length_of_wall(on, c, d, seed + n, (a, b), "ARMY" if not across and n % 2 == 0 else None)
        spans = lengths(a, b, 42.0)
        posts = [a + 4.0, *(c for c, _d in spans[1:]), b - 4.0]
        for c, d in zip(posts, posts[1:], strict=False):
            chain_link(on, c, d)
        for u in posts:
            post(on, u)
        for n, share in enumerate((0.5, 1.0)):
            strand(on, a, b, -1.0, share, WIRE, 0.25 * (n % 2))
            if not coils:
                strand(on, a, b, 1.0, share, WIRE, 0.25 * (n % 2))
        if coils:
            strand(on, a, b, 1.0, 0.06, RUST)
            strand(on, a, b, 1.0, 1.0, RUST, 0.25)
            rings(on, a, b, 1.0)
        if part != "road":  # only the one that shuts its street says so
            return
        if not across:  # on the fence, beside the man who stands behind the middle of the row
            plate(on.within(33.0, -1.8), ("KEEP", "OUT"), WALL + 2.0, 26.0, posts=(), head=("ARMY", OLIVE))
            return
        for side in (-1.0, 1.0):  # turned to whoever comes from beyond the row
            its_sign = Frame(scene, (side * 30.0, 31.0, 0.0), math.radians(-24.0 * side))
            plate(its_sign, ("KEEP", "OUT"), 42.0, 26.0, posts=(-8.0, 8.0), head=("ARMY", OLIVE))

    return build


def things(coils):
    return {f"army_{part}_{'across' if across else 'up'}": piece(coils, part, across) for part, across in PARTS}
