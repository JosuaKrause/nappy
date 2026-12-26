"""The police's roadblock in concrete, after the player's photographs: lengths of about 3 m of the shape of American highways, a foot, a slope
that flares and an upright with a narrow top, an open joint between them, the lower edge chipped, notches at the foot; pale and weathered, with
two dark blue stripes along both faces that POLICE interrupts.
"""

import math
import random

from frame import Frame, level, plate
from pieces import blend, flat, rock
from roadblock import BLUE, SPANS

PALE, PALE_TOP, PALE_DARK, DIRT, STRIPE = "cfcabc", "e6e2d5", "a8a294", "7d7466", "27375c"
HIGH, FOOT, KNEE, WAIST = 27.0, 11.0, 5.5, 11.5  # the top, half the foot's depth, where the slope begins and where it ends


def side_at(z):
    """Half the thickness at the height `z`."""
    if z <= KNEE - 2.0:
        return FOOT
    if z <= WAIST:
        return FOOT + (6.0 - FOOT) * (z - KNEE + 2.0) / (WAIST - KNEE + 2.0)
    return 6.0 + (3.4 - 6.0) * (z - WAIST) / (HIGH - WAIST)


def length(on, u0, u1, seed, word):
    chance = random.Random(seed)
    half = (u1 - u0) / 2 - 0.8  # the joint is open
    here = on.within((u0 + u1) / 2, 0.0)
    tone = blend(PALE, chance.choice((PALE_TOP, PALE_DARK)), chance.uniform(0.05, 0.25))
    here.thing(3.5, 2.0)
    knee = KNEE - 2.0
    ring = [(-FOOT, 0.0), (FOOT, 0.0), (FOOT, knee), (6.0, WAIST), (3.4, HIGH), (-3.4, HIGH), (-6.0, WAIST), (-FOOT, knee)]
    here.prism(-half, half, ring, tone)
    here.thing(0, 0)
    here.box((-half + 0.4, -3.0, HIGH), (half - 0.4, 3.0, HIGH + 0.4), PALE_TOP)

    def patch(side, corners, color, out=0.14):
        here.scene.add([here.at(u, side * (side_at(z) + out), z) for u, z in corners], [(0, 1, 2, 3)], color)

    top = level(here.at(0.0, -side_at(21.0) - 0.3)[1], 22.6)
    wide = 13.5 if word else 0.0  # half the room the lettering takes
    for side in (-1.0, 1.0):
        patch(side, ((-half, 0.0), (half, 0.0), (half, 1.8), (-half, 1.8)), DIRT)
        for z in (15.6, 20.2):  # the two stripes, a pixel and a half each
            for a, b in ((-half, -wide), (wide, half)):
                patch(side, ((a, z), (b, z), (b, z + 2.3), (a, z + 2.3)), STRIPE)
        for u in (-half * 0.5, half * 0.5):  # the notches a fork takes it by
            here.box((u - 3.6, side * FOOT - 0.2, 0.0), (u + 3.6, side * FOOT + 0.2, 2.8), "3a3633")
        for _ in range(4):  # rain and rust
            u, broad, down = chance.uniform(-half * 0.95, half * 0.95), chance.uniform(0.5, 1.1), chance.uniform(12.0, 19.0)
            patch(side, ((u - broad * 0.4, down), (u + broad * 0.4, down), (u + broad, HIGH - 0.4), (u - broad, HIGH - 0.4)),
                  blend(tone, chance.choice((DIRT, "93755a")), 0.35), 0.2)  # fmt: skip
        for _ in range(3):  # where a wheel or a plow has chipped its lower edge
            u, broad = chance.uniform(-half * 0.9, half * 0.9), chance.uniform(1.2, 3.0)
            patch(side, ((u - broad, 0.0), (u + broad, 0.0), (u + broad * 0.4, chance.uniform(1.8, 3.2)), (u - broad * 0.6, 2.2)), "55504a", 0.24)
    if word:
        slope = (6.0 - 3.4) / (HIGH - WAIST)
        here.words((word,), 0.0, top, -side_at(top) - 0.3, STRIPE, 1.0, slope=slope)
    for _ in range(2):  # a corner that is broken off
        here.thing(0, 0.5)
        rock(here.scene, here.at(chance.choice((-1, 1)) * half * 0.97, -side_at(HIGH - 2), chance.uniform(HIGH - 4, HIGH)), chance.uniform(0.7, 1.2), PALE_TOP, chance)


def police(on, part):
    """The police's piece for `part` of the street: two lengths, POLICE on each where its face is seen."""
    long = SPANS[part][1 if on.turn else 0]
    count = max(1, round(long / 68.0)) if part.startswith("road") else (1 if part == "alley" else 2)
    seed = {"sidewalk": 1, "sidewalk_beyond": 11, "road": 21, "alley": 31}[part]
    for n in range(count):
        a, b = -long / 2 + n * long / count, -long / 2 + (n + 1) * long / count
        length(on, a, b, seed + n, "POLICE" if not on.turn else None)


def road_closed(scene, at, turn):
    plate(Frame(scene, at, turn), ("ROAD", "CLOSED"), 34.0, 30.0, head=("POLICE", BLUE))


def piece(part, across):
    def build(scene):
        flat(scene, far=900.0)
        on = Frame(scene, (0.0, 0.0, 0.0), -math.pi / 2 if across else 0.0)
        if part == "road" and not across:
            road_closed(scene, (33.0, 15.0, 0.0), 0.0)
        police(on, "road" if part == "road_open" else part)
        if part == "road" and across:  # each turned to whoever comes from its own side
            road_closed(scene, (-26.0, 44.0, 0.0), math.radians(-24.0))
            road_closed(scene, (26.0, 44.0, 0.0), math.radians(24.0))

    return build


THINGS = {f"police_{part}_{'across' if across else 'up'}": piece(part, across) for part in (*SPANS, "road_open") for across in (False, True)}
