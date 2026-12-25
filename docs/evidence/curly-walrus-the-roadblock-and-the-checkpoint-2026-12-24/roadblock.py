"""The two roadblocks: the police's, blue and white barriers filled with water, and the army's, blocks of concrete with coils of barbed wire
and a wall of sandbags.

A row is made of pieces that butt against each other, so that the game stands any of its roadblocks out of them: a sidewalk's, a road's and an
alley mouth's. The whole street is sidewalk, road, sidewalk; the open one is a sidewalk and the road.
"""

import math
import random

from frame import (BAG_DARK, INKY, IRON, IRON_LIGHT, OLIVE, PIXEL_UP, STEEL, STEEL_LIGHT, WHITE, Frame, bags, coil, level, plate)
from pieces import S, blend, flat, rock

BLUE, BLUE_DARK, BLUE_LIGHT, SHELL = "2f5c9e", "234577", "4a78b8", "e6e3d9"
LENS, LENS_LIT = "3f86d8", "a9dcff"
CONCRETE, CONCRETE_LIGHT, CONCRETE_DARK, DAMP = "aaa69b", "bfbbb0", "8c887e", "7b776f"
# How long the pieces are, in units along the row: on a street running up and on one running across. The police's sidewalk beyond the road, to
# the right or below, has its two colors the other way round, so that blue and white go on taking turns; the army has one piece for both.
# Where along a row that lies down the screen a man may stand beside it, in pixels down from the piece's middle: 23 from the row's middle
# (`EventFootprints.GUARD_POST_BESIDE`), level with the middle of the body he belongs to. The army's wire on the ground leaves those places free.
# A sidewalk's piece has men beside it only where it is a body of its own, in the wall between two districts.
POSTS = {"sidewalk": (), "sidewalk_manned": (0.0,), "road": (0.0,), "alley": (0.0,), "road_open": (-36.0, 36.0)}
BEFORE_HIM, BEHIND_HIM = 18.0, 10.0  # how much of the row he needs on the screen, below his feet and above them
SPANS = {"sidewalk": (80.0, 72.0 / S), "road": (128.0, 96.0 / S), "alley": (64.0, 64.0 / S), "sidewalk_beyond": (80.0, 72.0 / S)}


def filled(on, u0, u1, blue, word, lamp=False, lit=False):
    """A barrier of plastic filled with water, as the police of American cities set them: broad at its foot, its two ends hooked into the next."""
    body, dark, light = (BLUE, BLUE_DARK, BLUE_LIGHT) if blue else (SHELL, "bdb9ae", "f6f4ec")
    half, middle = (u1 - u0) / 2 - 0.5, (u0 + u1) / 2
    here = on.within(middle, 0.0)
    ring = [(-10.5, 0.0), (10.5, 0.0), (10.5, 5.0), (6.2, 13.0), (4.6, 27.0), (-4.6, 27.0), (-6.2, 13.0), (-10.5, 5.0)]
    here.thing(3.5, 2.0)
    here.prism(-half, half, ring, body)
    here.thing(0, 0.6)
    for side in (-1.0, 1.0):
        # The two openings a forklift takes it by, and the ribs that stiffen its foot.
        for u in (-half * 0.45, half * 0.45):
            here.box((u - 4.0, side * 10.6 - 0.2, 0.0), (u + 4.0, side * 10.6 + 0.2, 3.4), dark if blue else "8f8b82")
        for u in (-half * 0.86, 0.0, half * 0.86):
            slope = [(u - 1.0, 5.0), (u + 1.0, 5.0), (u + 1.0, 13.0), (u - 1.0, 13.0)]
            points = [here.at(a, side * (10.5 - (z - 5.0) * 4.3 / 8.0 + 0.25), z) for a, z in slope]
            here.scene.add(points, [(0, 1, 2, 3)], dark)
    # The two sunk fields of each face, a lip round its foot, and what the street has thrown up on it.
    chance = random.Random(round(middle * 7) + 3)
    for side in (-1.0, 1.0):
        for a, b in ((-half + 2.5, -1.6), (1.6, half - 2.5)):
            rim = [here.at(u, side * (6.2 - (z - 13.0) * 0.114 + 0.1), z) for u, z in ((a, 14.0), (b, 14.0), (b, 15.0), (a, 15.0))]
            here.scene.add(rim, [(0, 1, 2, 3)], dark)
        for _ in range(6):
            u, wide = chance.uniform(-half + 4, half - 4), chance.uniform(1.0, 3.0)
            spot = [here.at(p, side * 10.72, z) for p, z in ((u - wide, 0.0), (u + wide, 0.0), (u + wide * 0.4, chance.uniform(1.6, 4.4)))]
            here.scene.add(spot, [(0, 1, 2)], blend(body, "5d564e", 0.45))
    here.thing(0, 0.6)
    here.box((-half + 1.5, -1.0, 27.0), (half - 1.5, 1.0, 27.7), dark)
    # A band that shines in a car's light, along the upper edge of both faces.
    band = SHELL if blue else BLUE
    for side in (-1.0, 1.0):
        points = [here.at(u, side * (v + 0.12), z) for u, v, z in ((-half, 4.94, 24.0), (half, 4.94, 24.0), (half, 4.63, 26.7), (-half, 4.63, 26.7))]
        here.scene.add(points, [(0, 1, 2, 3)], band)
    if word:
        here.words((word,), 0.0, level(here.at(0.0, -5.3)[1], 22.6), -5.4, WHITE if blue else BLUE_DARK, 1.0, slope=0.114)
    # The hook at its end, the plug water goes in by.
    here.thing(2, 1)
    here.post(half + 0.5, 0.0, 4.0, 24.0, 1.7, IRON_LIGHT)
    here.thing(1.5, 0.6)
    here.scene.turned(here.at(-half * 0.55, 0.0, 27.0), [(2.6, 0.0), (2.6, 1.2), (1.4, 1.6)], light if blue else BLUE_LIGHT, 18)
    if lamp:
        beacon(here.within(half * 0.3, 0.0, 27.0), lit)


def beacon(on, lit):
    """A blue lamp on its battery."""
    on.thing(3, 1)
    on.box((-3.0, -2.4, 0.0), (3.0, 2.4, 4.6), "33363d")
    on.scene.turned(on.at(0, 0, 4.6), [(2.9, 0.0), (3.5, 0.8), (3.5, 4.6), (2.4, 6.6), (0.3, 7.2)], LENS_LIT if lit else LENS, 20)
    on.thing(0, 0)
    x, y, z = on.at(0, 0, 9.0)
    on.scene.ball((x - 1.1, y - 3.0, z), (0.9, 0.5, 1.2), "f4fbff", around=10, down=8)


def police(on, part, lit=False):
    """The police's piece for `part` of the street."""
    long = SPANS[part][1 if on.turn else 0]
    blues = {"sidewalk": (True, False), "road": (True, False, True), "alley": (True, False), "sidewalk_beyond": (False, True)}[part]
    each = long / len(blues)
    for n, blue in enumerate(blues):
        u = -long / 2 + n * each
        filled(on, u, u + each, blue, "POLICE" if blue else None, not blue, lit)


def police_sign(scene, at, turn):
    plate(Frame(scene, at, turn), ("ROAD", "CLOSED"), 34.0, 30.0, head=("POLICE", BLUE))


def block(on, u0, u1, seed, word=None):
    """A block of concrete, the shape of the ones along American highways, chipped and damp at its foot, with the two loops a crane takes it by."""
    chance = random.Random(seed)
    half = (u1 - u0) / 2 - 0.6
    here = on.within((u0 + u1) / 2, 0.0)
    tone = blend(CONCRETE, chance.choice((CONCRETE_LIGHT, CONCRETE_DARK)), 0.25)
    here.thing(3.5, 2.0)
    here.prism(-half, half, [(-12.0, 0.0), (12.0, 0.0), (12.0, 3.0), (7.0, 12.0), (4.6, 28.0), (-4.6, 28.0), (-7.0, 12.0), (-12.0, 3.0)], tone)
    here.thing(0, 0)
    for side in (-1.0, 1.0):
        points = [here.at(u, side * 12.1, z) for u, z in ((-half, 0.0), (half, 0.0), (half, 2.8), (-half, 2.8))]
        here.scene.add(points, [(0, 1, 2, 3)], DAMP)
        for u in (-half * 0.5, half * 0.5):  # where the rain runs through
            here.box((u - 4.5, side * 12.1 - 0.15, 0.0), (u + 4.5, side * 12.1 + 0.15, 2.4), "3c3836")
        for _ in range(3):  # what rain and rust left on it
            u, wide, down = chance.uniform(-half * 0.9, half * 0.9), chance.uniform(0.6, 1.5), chance.uniform(15.0, 22.0)
            points = [here.at(a, side * (4.7 + (27.6 - z) * 0.152 + 0.12), z) for a, z in ((u - wide * 0.4, down), (u + wide * 0.4, down), (u + wide, 27.6), (u - wide, 27.6))]
            here.scene.add(points, [(0, 1, 2, 3)], chance.choice((CONCRETE_DARK, "8f7c68")))
    if word:
        here.words((word,), 0.0, level(here.at(0.0, -5.7)[1], 23.5), -5.75, INKY, 1.0, slope=0.15)
    for u in (-half * 0.62, half * 0.62):
        here.thing(1, 0.6)
        here.tube([(u - 2.4, 0, 27.5), (u - 2.0, 0, 30.4), (u + 2.0, 0, 30.4), (u + 2.4, 0, 27.5)], 0.6, "8a5a42", 6)
    here.thing(2, 1)
    here.box((half - 0.2, -2.0, 7.0), (half + 1.4, 2.0, 11.0), IRON)
    for _ in range(3):  # a corner that is broken off
        u, z = chance.choice((-1, 1)) * half * chance.uniform(0.9, 1.0), chance.uniform(24.0, 28.0)
        here.thing(0, 0.5)
        x = here.at(u, -4.9, z)
        rock(here.scene, x, chance.uniform(0.8, 1.4), CONCRETE_LIGHT, chance)


def free_of_men(part, long):
    """The stretches of a piece lying down the screen beside which nobody stands."""
    at, stretches = -long / 2, []
    for post in POSTS[part]:
        stretches.append((at, (post - BEHIND_HIM) / S))
        at = (post + BEFORE_HIM) / S
    return [(a, b) for a, b in (*stretches, (at, long / 2)) if b - a > 12.0]


def picket(on, u, v, high):
    """A steel picket the wire hangs on."""
    on.thing(1.5, 0.8)
    on.box((u - 0.8, v - 0.8, 0.0), (u + 0.8, v + 0.8, high), OLIVE)


def army(on, part, _lit=False, bare=0.0, posts=None):
    """The army's piece for `part` of the street: concrete with wire on it, a wall of sandbags in the middle of the road, and wire on the ground
    before and behind, but where a man stands beside a row that lies down the screen (`POSTS` of `posts`). Its first `bare` units have no
    wire on top."""
    across = on.turn != 0.0
    long = SPANS[part][1 if across else 0]
    seed = {"sidewalk": 3, "road": 5, "alley": 7}[part]
    pitch, deep = (9.0, 17.0) if across else (7.5, 25.0)
    round_, side = (8.0, 8.5) if across else (9.5, 9.5)
    on_the_ground = free_of_men(posts or part, long) if across else [(-long / 2, long / 2)]
    for n, (a, b) in enumerate(on_the_ground):
        coil(on, a, b, deep, side * 0.93, side, pitch, seed + 60 * n)
    if part == "road":
        wall = 56.0 if across else 46.0
        each = (long - wall) / 2
        word = None if across else "ARMY"
        block(on, -long / 2, -long / 2 + each, seed, word)
        block(on, long / 2 - each, long / 2, seed + 1, word)
        bags(on, -wall / 2, wall / 2, 0.0, 6, 11, rows=2, long=12.5, deep=9.5, high=5.2)
        runs = ((-long / 2 + bare, -wall / 2 - 1.0), (wall / 2 + 1.0, long / 2))
    else:
        block(on, -long / 2, 0.0, seed, "ARMY" if not across else None)
        block(on, 0.0, long / 2, seed + 1)
        runs = ((-long / 2, long / 2),)
    for n, (a, b) in enumerate(runs):
        for u in (a + 2.0, b - 2.0):
            picket(on, u, 0.0, 46.0)
        coil(on, a, b, 0.0, 28.0 + round_ * 0.95, round_, pitch, seed + 20 + n)
    for n, (a, b) in enumerate(on_the_ground):
        coil(on, a, b, -deep, side * 0.93, side, pitch, seed + 40 + 60 * n)


def army_sign(scene, at, turn):
    plate(Frame(scene, at, turn), ("KEEP", "OUT"), 42.0, 26.0, posts=(-8.0, 8.0), head=("ARMY", OLIVE))


def piece(kind, part, across, lit=False):
    def build(scene):
        flat(scene, far=900.0)
        on = Frame(scene, (0.0, 0.0, 0.0), -math.pi / 2 if across else 0.0)
        make, sign = (police, police_sign) if kind == "police" else (army, army_sign)
        if part == "road_open":  # the one she can pass on the far sidewalk says nothing of a shut street
            if kind == "army" and across:  # wire at its upper end would lie over the upper sidewalk, which may be the free one
                army(on, "road", bare=24.0, posts=part)
            else:
                make(on, "road")
            return
        if part == "sidewalk_manned":
            army(on, "sidewalk", posts=part)
            return
        if part == "road" and not across:
            # Beside the man who stands behind the middle of the row, so that neither hides the other.
            sign(scene, (33.0, 15.0, 0.0) if kind == "police" else (31.0, 13.0, 0.0), 0.0)
        make(on, part, lit) if kind == "police" else make(on, part)
        if part == "road" and across:
            # Seen from its end a row shows no face, so a sign stands on either side of it, at the angle ROAD CLOSED has. Each is
            # turned to whoever comes along its own side, who reads it in front of the barrier (inbox #2806). It stands between two men: far enough up
            # the road that the one level with the row's middle hides no word of it, and near enough that it hides nothing of the one
            # on the upper sidewalk, where the row is the wall between two districts (84 px up from the middle).
            u, v = (26.0, 44.0) if kind == "police" else (30.0, 31.0)
            sign(scene, (-u, v, 0.0), math.radians(-24.0))
            sign(scene, (u, v, 0.0), math.radians(24.0))

    return build


THINGS = {f"{kind}_{part}_{'across' if across else 'up'}": piece(kind, part, across)
          for kind in ("police", "army") for part in (*SPANS, "road_open") for across in (False, True)
          if kind == "police" or part != "sidewalk_beyond"}  # fmt: skip
THINGS["army_sidewalk_manned_across"] = piece("army", "sidewalk_manned", True)
assert BAG_DARK and PIXEL_UP and STEEL and STEEL_LIGHT
