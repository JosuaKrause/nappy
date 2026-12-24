"""The portal the main road goes into the mountain by: one wide arch over both lanes in a front of cut stone, with pilasters, a cornice and a
lantern on each side, and inside a walk for the tunnel's own men behind an iron gate. The road is 128 wide and the front 288, the whole street
from house to house. The game's own road runs in under the arch.
"""

import math

import edge  # noqa: F401  (sets where the others are found)
import lights
from edge import GLOW, IRON, IRON_DARK, IRON_LIGHT, STONE, STONE_DARK, STONE_DEEP, STONE_LIGHT, C, Scene, blend, course, dice, put, words

HALF = 144.0
OPEN, SPRING, RISE = 84.0, 74.0, 44.0  # half as wide as the opening, where its arch begins, and how much higher its crown is
RING = 17.0
WALLS = (STONE, STONE, STONE, blend(STONE, STONE_DARK, 0.45), blend(STONE, STONE_LIGHT, 0.45), STONE_DARK)
TOP = 144.0


def arch(x, more=0.0):
    """How high the opening is at `x`, or an arch `more` larger."""
    share = 1.0 - (x / (OPEN + more)) ** 2
    return SPRING + (RISE + more) * math.sqrt(share) if share > 0 else 0.0


def beside(z):
    """How far from the middle the front begins at a height: the opening and half its ring."""
    more = RING * 0.5
    if z <= SPRING:
        return OPEN + more
    share = 1.0 - ((z - SPRING) / (RISE + more)) ** 2
    return (OPEN + more) * math.sqrt(share) if share > 0 else 0.0


def ring(scene, chance):
    """The stones of the arch, each cut to a wedge, the one at the crown larger, and those of its two sides."""
    count = 23
    for k in range(count):
        key = k == count // 2
        a, b = (math.pi * (1 - (k + e) / count) for e in (0.0, 1.0))
        out, front = (RING + 7.0, -8.0) if key else (RING, -4.5)
        corners = [(math.cos(t) * (OPEN + r), SPRING + math.sin(t) * (RISE + r)) for t, r in ((a, -1.5 if key else 0), (b, -1.5 if key else 0), (b, out), (a, out))]
        scene.thing(3.0, 1.5)
        points = [(x, y, z) for y in (front, 26.0) for x, z in corners]
        color = STONE_LIGHT if key or k % 2 else blend(STONE_LIGHT, STONE, 0.7)
        scene.add(points, [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)], color)
    # A shield on the crown's stone.
    mid = SPRING + RISE + 11.0
    scene.thing(1.6, 0.8)
    scene.raised(-5.0, 5.0, mid - 9.0, mid + 9.0, -8.0, 2.4, 2.0, STONE)
    for side in (-1, 1):
        z = 0.0
        while z < SPRING - 1:
            tall = 12.33
            scene.thing(3.0, 1.5)
            wide = RING + (4.0 if int(z / tall) % 2 else 0.0)
            scene.box((side * OPEN, -4.5, z), (side * (OPEN + wide), 26.0, z + tall), chance.choice((STONE_LIGHT, blend(STONE_LIGHT, STONE, 0.6))), 0.8)
            z += tall


def front(scene, chance):
    rows = 12
    tall = TOP / rows
    for n in range(rows):
        z0, z1 = n * tall, (n + 1) * tall
        inner = beside(z0 + 0.5) if z0 > SPRING - tall else OPEN + RING * 0.5
        foot = n < 2
        for side in (-1, 1):
            a, b = sorted((side * inner, side * HALF))
            if b - a > 2:
                course(scene, chance, a, b, -2.5 if foot else 0.0, 26.0, z0, z1, 27.0, (STONE_DARK, STONE_DEEP) if n == 0 else WALLS, 0.5 * (n % 2), 1.8, 0.9)


def pilaster(scene, chance, x, half=14.0):
    scene.thing(3.4, 1.7)
    scene.box((x - half - 3.5, -4.5, 0.0), (x + half + 3.5, 0.0, 13.0), STONE_DARK, 1.0)
    scene.thing(3, 1.4)
    scene.box((x - half - 1.5, -4.0, 13.0), (x + half + 1.5, 0.0, 18.0), STONE_LIGHT, 1.0)
    z = 18.0
    for _ in range(7):
        scene.thing(3.0, 1.2)
        scene.box((x - half, -3.5, z), (x + half, 0.0, z + 16.0), chance.choice(WALLS[:5]), 1.1)
        z += 16.0
    for wide, low, high, color in ((1.5, 130.0, 133.0, STONE_DARK), (3.5, 133.0, 139.0, STONE_LIGHT), (5.0, 139.0, 144.0, STONE)):
        scene.thing(3, 1.2)
        scene.box((x - half - wide, -4.0 - wide, low), (x + half + wide, 0.0, high), color, 0.8)


def head(scene, chance, named=False):
    """The cornice with its blocks, the parapet, and the raised middle, plain or with a sign (`named`)."""
    x = -HALF + 3.0
    while x < HALF - 5:
        scene.thing(1.8, 0.8)
        scene.box((x, -7.0, TOP), (x + 5.0, 0.0, TOP + 5.0), STONE_LIGHT, 0.4)
        x += 10.05
    scene.thing(3.4, 1.7)
    scene.molding(-HALF - 3, HALF + 3, [(0.0, TOP + 5), (-9.0, TOP + 5), (-13.0, TOP + 9), (-13.0, TOP + 12), (0.0, TOP + 14)], STONE_LIGHT)
    course(scene, chance, -HALF, HALF, -2.0, 24.0, TOP + 13, TOP + 27, 36.0, WALLS, 0.4)
    course(scene, chance, -HALF - 2, HALF + 2, -4.0, 26.0, TOP + 27, TOP + 31, 48.0, (STONE_LIGHT, blend(STONE_LIGHT, STONE, 0.5)), 0.6)
    scene.thing(3.4, 1.8)
    scene.box((-62.0, -9.0, TOP + 13), (62.0, 10.0, TOP + 38), STONE, 1.2)
    scene.thing(3.2, 1.6)
    scene.box((-65.0, -11.5, TOP + 38), (65.0, 12.0, TOP + 43), STONE_LIGHT, 1.2)
    scene.thing(1.8, 0.9)
    if named:
        scene.box((-56.0, -10.0, TOP + 17.5), (56.0, -9.0, TOP + 34.5), blend(STONE_DEEP, IRON_DARK, 0.35), 0.4)
        words(scene, "NORTH TUNNEL", 0.0, -10.0, TOP + 31.0, "e9d9ae")
    else:
        scene.raised(-55.0, 55.0, TOP + 18.0, TOP + 34.0, -9.0, 1.2, 1.4, blend(STONE, STONE_LIGHT, 0.5))
    for side in (-1, 1):  # over each pilaster a ball of stone
        scene.thing(3.2, 1.6)
        scene.box((side * 121 - 12, -9.0, TOP + 13), (side * 121 + 12, 14.0, TOP + 36), STONE, 1.2)
        scene.thing(3, 1.4)
        scene.turned((side * 121, 6.0, TOP + 36), [(9.0, 0), (9.0, 2.5), (4.0, 4.5), (4.0, 6.0), (7.5, 9.0), (9.0, 13.5), (7.5, 18.0), (4.0, 21.0), (0.01, 22.0)], STONE_LIGHT, 22)


def lantern(scene, x, lit):
    """A lantern on an iron arm before a pilaster."""
    held = Scene()
    lights.lantern_head(held, 0.0, lit, 6.0, 14.0)
    put(scene, held, (x, -13.0, 74.0))
    scene.thing(2.4, 1)
    scene.tube([(x, -3.5, 62.0), (x, -9.0, 63.0), (x, -13.0, 67.0), (x, -13.0, 74.0)], 1.3, IRON, 10)
    scene.thing(2.4, 1)
    scene.box((x - 4, -5.0, 56.0), (x + 4, -3.5, 72.0), IRON_DARK, 0.5)


def gate(scene, side):
    """Closes the walk inside to whoever comes along the sidewalk."""
    a, b = sorted((side * 65.0, side * (OPEN + 1)))
    scene.thing(2.6, 1.2)
    for x in (a + 1, b - 1):
        scene.box((x - 1.2, -3.0, 0.0), (x + 1.2, -0.6, 44.0), IRON, 0.3)
    for z in (6.0, 24.0, 40.0):
        scene.box((a, -2.4, z - 0.9), (b, -1.2, z + 0.9), IRON_LIGHT if z > 30 else IRON, 0.2)
    x = a + 4.0
    while x < b - 2:
        scene.box((x - 0.6, -2.2, 3.0), (x + 0.6, -1.4, 46.0), IRON, 0.1)
        x += 3.4


def portal(scene, lit=False, named=False):
    chance = dice("portal")
    front(scene, chance)
    ring(scene, chance)
    for side in (-1, 1):
        pilaster(scene, chance, side * 123.0)
        lantern(scene, side * 123.0, lit)
        gate(scene, side)
        # The wall that holds the cut mountain back, stepping down from the front to the low wall along the sidewalk.
        for k in range(4):
            a, b = sorted((side * (HALF + k * 19.5), side * (HALF + (k + 1) * 19.5)))
            high = 120.0 - k * 26.0
            z = 0.0
            while z < high - 1:
                course(scene, chance, a, b, 0.0, 14.0, z, z + 12.0, 26.0, WALLS, 0.5 * (int(z / 12) % 2), 1.8, 0.9)
                z += 12.0
            course(scene, chance, a - 1, b + 1, -2.0, 16.0, z, z + 4.0, 60.0, (STONE_LIGHT,), 0.0, 3, 1.4)
    head(scene, chance, named)


def inside(scene):
    """What is seen of the tunnel past the arch, but for the road itself: the walk on either side with its rail, and the lamps along the wall."""
    for side in (-1, 1):
        a, b = sorted((side * 64.5, side * OPEN))
        chance = dice("walk", side)
        for n in range(9):
            y0 = n * 20.0
            scene.thing(1.8, 0.9)
            scene.box((a, y0, 0.0), (b, y0 + 20.0, 14.0), chance.choice(("948f83", "8b867b", "9c978b")), 0.5)
        for n in range(7):
            scene.thing(1.4, 0.6)
            scene.box((side * 66.0 - 0.9, 8.0 + n * 24.0, 14.0), (side * 66.0 + 0.9, 9.8 + n * 24.0, 34.0), IRON_LIGHT, 0.2)
        scene.thing(1.6, 0.6)
        scene.box((side * 66.0 - 1.1, 2.0, 32.5), (side * 66.0 + 1.1, 175.0, 34.8), IRON_LIGHT, 0.3)


LAMPS = [(side * 79.0, 12.0 + 26.0 * n, 40.0) for n in range(4) for side in (-1, 1)]  # their light falls on the road in `dark()`


def lamps(scene, burning=True):
    for x, y, z in LAMPS:
        scene.thing(1.4, 0.6)
        scene.box((x - 3.4, y - 3.0, z - 1.2), (x + 3.4, y + 3.0, z + 3.2), IRON, 0.5)
        scene.thing(0.0, 0.0)
        scene.box((x - 2.6, y - 3.4, z - 0.8), (x + 2.6, y + 2.0, z + 2.4), GLOW if burning else "6f6e69", 0.4, "glow" if burning else "solid")


def opening(shape, foot, more=0.0):
    """Where on a picture the opening shows, `foot` being the middle of the road at the front on it."""
    import numpy as np

    high, wide = shape
    x = np.arange(wide) + 0.5 - foot[0]
    z = (foot[1] - (np.arange(high) + 0.5)) / C
    top = np.array([arch(v, more) if abs(v) < OPEN + more else -1.0 for v in x])
    return (z[:, None] > 0) & (z[:, None] < top[None, :])


def dark(size, foot, burning=True):
    """The dark that lies over whatever drives in: none at the first row, whole after 64, with a pool of warm light under each
    pair of lamps where they are `burning`."""
    import numpy as np

    high, wide = size
    up = np.clip((foot[1] - (np.arange(high) + 0.5)) / 64.0, 0.0, 1.0)[:, None] * np.ones((1, wide))
    x = np.arange(wide) + 0.5 - foot[0]
    much = 0.04 + 0.96 * up**1.15
    lit = np.zeros((high, wide))
    for lx, y, _z in LAMPS if burning else ():
        row, share = foot[1] - y * 0.643, max(0.0, 1.0 - y / 95.0)
        far = ((x[None, :] - lx * 0.8) / 46.0) ** 2 + ((np.arange(high)[:, None] + 0.5 - row) / 15.0) ** 2
        lit = np.maximum(lit, np.exp(-far * 1.4) * share)
    much = np.where(up >= 1.0, 1.0, much * (1.0 - 0.45 * lit))
    steps = 28.0
    much = np.where(up >= 1.0, 1.0, np.round(much * steps) / steps)
    made = np.zeros((high, wide, 4))
    warm = np.round(lit * 10) / 10
    made[..., :3] = np.array([0.055, 0.045, 0.05]) + warm[..., None] * np.array([0.22, 0.13, 0.03])
    made[..., 3] = much
    return made
