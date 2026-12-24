"""The mountainside behind the city's last sidewalk: a low wall of cut stone, broken rock at its foot, and over it cliffs and ledges with grass,
bushes and pines. The picture comes round after `LONG` pixels, so it is laid side by side along the whole edge; the tunnel's picture is the same
mountainside with the portal cut into its middle, so it takes the place of one of them.
"""

import math

import edge  # noqa: F401  (sets where the others are found)
import trees
from edge import STONE, STONE_DARK, STONE_LIGHT, Standing, blend, block, course, dice, lowpass

LONG = 640.0
ROCK = ("7c7267", "887d70", "70675e", "938778", "655d56")
SOIL, GRASS, GRASS_LIGHT, GRASS_DARK, MOSS = "6e5c48", "6c7a48", "7f8d55", "566540", "747a52"
WALL = 24.0  # how high the low wall is
STEPS = ((64.0, 30.0, 62.0), (152.0, 30.0, 70.0), (240.0, 26.0, 66.0), (330.0, 24.0, 64.0))  # how far back a cliff stands, how far it wanders, how high

_wander = [lowpass(dice("wander", n), 6, LONG) for n in range(4)]
_tall = [lowpass(dice("tall", n), 4, LONG) for n in range(4)]
_patch = [lowpass(dice("patch", n), 7, LONG) for n in range(3)]
_lumps = [lowpass(dice("lumps", n), 9, LONG) for n in range(3)]
PORTAL = 144.0  # half the portal's width


def cliff(n, x):
    back, wide, _high = STEPS[n]
    return back + wide * _wander[n](x)


def height(x, y, portal=False):
    """The ground's height. x is counted from the middle of the picture."""
    h = 8.0 + 0.27 * y + 3.0 * _lumps[0](x + 2.3 * y) + 2.5 * _lumps[1](x - 1.4 * y)
    for n, (_back, _wide, high) in enumerate(STEPS):
        t = min(max((y - cliff(n, x)) / 13.0, 0.0), 1.0)
        h += high * (1.0 + 0.45 * _tall[n](x)) * t * t * (3 - 2 * t)
    if portal:  # over the portal the mountain begins at the parapet, beside it at the top of the walls that step down
        far = abs(x)
        step = 38.0 * max(1.0 - max(y - 14.0, 0.0) / 70.0, 0.0)  # the walls' first step, gone farther up
        begins = 170.0 if far < 144 else 170.0 - step - 1.34 * (far - 144.0)
        h = max(h, begins + 0.22 * (y - 14.0) + 0.62 * max(h - 26.0, 0.0))
    return h


def steep(x, y, portal):
    return max(abs(height(x, y + 3, portal) - height(x, y - 3, portal)), abs(height(x + 3, y, portal) - height(x - 3, y, portal))) / 6.0


def ground(scene, portal):
    """The slope itself, seen between the rocks: earth and grass where it is flat, dark rock where it is steep."""
    step, chance = 8.0, dice("ground")
    columns, rows = int(LONG / step), 62
    jitter = [[(chance.uniform(-2.5, 2.5), chance.uniform(-2.5, 2.5), chance.random()) for _ in range(columns)] for _ in range(rows)]
    front = 24.0 if portal else 11.0
    scene.thing(3, 0)

    def spot(i, j):
        dx, dy, _t = jitter[j][i % columns]
        x = -LONG / 2 + i * step + dx
        y = 11.0 + j * step * (1 + j * 0.004) + (dy if j else 0.0)
        if front > 11 and abs(x) < PORTAL:
            y = max(y, front)
        return x, y, height(x, y, portal)

    for j in range(rows - 1):
        for i in range(-14, columns + 14):
            quad = [spot(i, j), spot(i + 1, j), spot(i + 1, j + 1), spot(i, j + 1)]
            x, y = quad[0][0], quad[0][1]
            t = jitter[j][i % columns][2]
            lean = steep(x, y, portal)
            slow = _patch[0](x + 1.9 * y) + _patch[1](x - 1.3 * y) + 0.7 * _patch[2](x + 0.35 * y) + 0.25 * (t - 0.5)
            foot = y < 34 + 8 * _patch[2](x) and not (portal and abs(x) < PORTAL + 60)
            if lean > 0.62:
                color = blend(ROCK[2], ROCK[4], min(max(0.5 + 0.5 * slow, 0.0), 1.0))
            elif lean > 0.45 or slow < -0.85 or foot:
                color = blend(SOIL, "857866", 0.35 + 0.3 * t)
            else:
                color = GRASS_DARK if slow < -0.30 else GRASS if slow < 0.55 else GRASS_LIGHT
            scene.add(quad, [(0, 1, 2), (0, 2, 3)], color)


def rocks(portal):
    """Every block of rock: where it lies, its size and its color, the same for each round of the picture."""
    chance, made = dice("rocks"), []
    for n, (_b, _w, high) in enumerate(STEPS):
        tiers = 3
        for tier in range(tiers):
            x = -LONG / 2 + chance.uniform(0, 20)
            while x < LONG / 2 - 8:
                wide = chance.choice((15, 20, 26, 34, 44))
                x += wide * 0.80
                tall = high * (1.0 + 0.45 * _tall[n](x))
                y = cliff(n, x) + 1.5 + 11.0 * (tier + 0.4) / tiers + chance.uniform(-3, 3)
                if chance.random() > 0.03 and x < LONG / 2 - 4:
                    foot = height(x, cliff(n, x) - 3)
                    half = (wide * chance.uniform(0.95, 1.2), chance.uniform(11, 17), tall / tiers * chance.uniform(0.62, 0.9))
                    made.append((x, y, foot + tall * (tier + 0.45) / tiers, half, chance.uniform(-0.3, 0.3), 0.16 + chance.uniform(-0.08, 0.08)))
                x += wide * 0.80
    for _ in range(95):  # what has come down lies at the foot of each cliff, most of it at the lowest
        n = chance.choice((0, 0, 0, 1, 2, 3))
        x = chance.uniform(-LONG / 2, LONG / 2)
        y = max(cliff(n, x) - abs(chance.gauss(0, 15)) - 6, 17.0)
        size = chance.choice((3, 4, 5, 6, 8, 11)) * (1.0 if n else 1.15)
        made.append((x, y, height(x, y) + size * 0.3, (size * 1.2, size, size * 0.8), chance.uniform(0, 3), 0.0))
    return [(x, y, z, half, turn, tip, chance.random()) for x, y, z, half, turn, tip in made]


def plants():
    """Pines, beeches and bushes on what is flat: the kind, where, and how large."""
    chance, made = dice("plants", 4), []
    tries = [("wood_pine", 23, 26.0, (0.62, 0.95)), ("wood_beech", 5, 40.0, (0.55, 0.72)), ("bush", 34, 13.0, (0.55, 1.05))]
    for kind, count, apart, sizes in tries:
        for _ in range(count * 60):
            if sum(1 for one in made if one[0] == kind) >= count:
                break
            x, y = chance.uniform(-LONG / 2, LONG / 2), chance.uniform(34.0, 400.0)
            if steep(x, y, False) > 0.55:
                continue
            if any(math.hypot(min(abs(x - a), LONG - abs(x - a)), (y - b) * 0.8) < max(apart, 20.0 if k != "bush" else 11.0) for k, a, b, _s, _t in made):
                continue
            made.append((kind, x, y, sizes[0] + (sizes[1] - sizes[0]) * chance.randrange(3) / 2, chance.random() < 0.5))
    return made


def gone(x, y, portal):
    """Whether the portal has taken what stood here."""
    return portal and abs(x) < PORTAL + 82 and y < 34


def low_wall(scene, x0, x1, seed):
    chance = dice("wall", seed)
    colors = (STONE, STONE, STONE_DARK, blend(STONE, STONE_LIGHT, 0.5))
    for n in range(2):
        course(scene, chance, x0, x1, 1.0, 11.0, n * 10.0, n * 10.0 + 10.0, 29.0, colors, 0.5 * (n % 2))
    course(scene, chance, x0, x1, -0.6, 12.5, 20.0, WALL, 40.0, (STONE_LIGHT, blend(STONE, STONE_LIGHT, 0.6)), 0.25, 2.6, 1.2, 0.9)


def mountain(scene, portal=False):
    """The slope for one round of the picture and a little beyond at both ends."""
    ground(scene, portal)
    for around in (-LONG, 0.0, LONG):
        cut = portal and around == 0.0
        if around == 0.0 and not portal or around:
            low_wall(scene, around - LONG / 2, around + LONG / 2, 1)
        else:
            low_wall(scene, -LONG / 2, -PORTAL - 78, 2)
            low_wall(scene, PORTAL + 78, LONG / 2, 3)
        for number, (x, y, z, half, turn, tip, tone) in enumerate(rocks(cut)):
            if abs(x + around) > LONG / 2 + 90 or gone(x, y, cut):
                continue
            lift = height(x, y, cut) - height(x, y) if cut else 0.0
            chance = dice("rock", number)
            large = half[0] > 14
            scene.thing(3.4 if large else 2.4, 1.7 if large else 1.0)
            color = ROCK[int(tone * 5)]
            if not large and tone > 0.85:
                color = MOSS
            block(scene, chance, (x + around, y, z + lift), half, color, turn, tip)


SPREAD = {"wood_pine": 26.0, "wood_beech": 34.0, "bush": 13.0}


def growing(scratch, samples, portal=False):
    """The trees and bushes, each kind rendered once in three sizes, from the farthest to the nearest."""
    made, stands = {}, []
    for around in (-LONG, 0.0, LONG):
        cut = portal and around == 0.0
        for kind, x, y, size, flip in plants():
            if abs(x + around) > LONG / 2 + 90 or gone(x, y, cut):
                continue
            key = (kind, round(size, 3))
            if key not in made:
                made[key] = Standing(getattr(trees, kind), size, scratch, samples)
            stands.append((made[key], (x + around, y, height(x, y, cut) - 1.5), SPREAD[kind] * size, flip))
    return sorted(stands, key=lambda one: -one[1][1])
