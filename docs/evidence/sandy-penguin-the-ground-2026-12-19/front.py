"""Her home's front as one model: the steps up to her door, a small garden on both sides of them, the foot of the house
behind, her door and its wall. All of it stands in one scene and is lit in one, and the pieces the game needs are cut
out of that one render.

A unit is 4 cm, one pixel across the picture. x runs east from the house's west end, y north from the sidewalk's edge,
z up. The house stands back by two tiles, 64 rows of the picture. Its floor lies `SILL` over the garden, so the wall
stands where the rest of those rows is ground: `WALL` units back. So the steps are as high as what they climb, and the
wall above its foot is the one every other house has.

The shapes, the camera and the light are those of the fronts (`azure-lynx-all-the-fronts-2026-12-19` and the folder it
builds on), the leaves those of the trees (`sandy-penguin-the-streets-furniture-2026-12-19`), all run from there and
changed in nothing.
"""

import itertools
import math
import random
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
EVIDENCE = HERE.parent
sys.path[1:1] = [
    str(EVIDENCE / "azure-lynx-all-the-fronts-2026-12-19"),
    str(EVIDENCE / "azure-lynx-one-shop-one-door-2026-12-15"),
    str(EVIDENCE / "quiet-gecko-roofs-and-water-tower-2026-12-19"),
    str(EVIDENCE / "sandy-penguin-the-streets-furniture-2026-12-19"),
]

import houses  # noqa: E402
from bench import northing, shadow  # noqa: E402
from drawing import EDGE, FINE, INK, C, Picture, S, Scene, blend, outlines, rgb, shifted, smaller, up  # noqa: E402
from fronts import BEYOND, IRON, IRON_LIGHT, across  # noqa: E402
from kit import OPEN_WALL, PLAIN, Rendered  # noqa: E402
from trees import clump, heads, leaves, limbs, trunk, tuft  # noqa: E402

TAU = math.tau
ROWS = 64  # how far the house stands back, in rows of the picture
WIDE, WEST, EAST = 320, 128, 192  # the house, and the steps between its gardens
STEPS, RISE, TREAD = 6, 4.5, 8.0  # six steps, each 18 cm high and 32 deep
SILL = STEPS * RISE
WALL = (ROWS - SILL * C) / S  # 67.4 units: the wall's face
TILE, FALL, SHADE = (
    32,
    0.5,
    0.22,
)  # the game's shadows: how long a house's is, how far any falls for its height, how dark
TREE = 27.0  # how far back the trunk of a garden's tree begins
CHEEK = 9.0  # how wide the wall beside the steps is; it stands in the garden, and the steps keep their two tiles

BROWN = ("a07a64", "a6806a", "9a745f")  # brownstone
BROWN_LIGHT, BROWN_DARK, RISER = "b18d76", "84604e", "5f4538"
TRODDEN = ("b4917b", "bb9983")
BLUE, BLUE_DARK = ("85888a", "8c8f90", "7e8184"), "5f6266"  # bluestone, for the curb and the path
EARTH, EARTH_DARK, EARTH_LIGHT = "58463a", "483930", "69554a"
FENCE, FENCE_LIGHT = "37343b", "4a464e"
BOX = ("35502f", "44643a", "557947", "678d55")  # leaves, from those in the shade to those in the light
HYDRANGEA = ("3b5a35", "4d7141", "62884f", "769c5e")
IVY = ("2f4a30", "3c5c39", "4a6d43", "5d8150")
DOGWOOD = ("46663c", "587c47", "709556", "8aad6a")
MAPLE = ("5a2f33", "753a3c", "8e4a48", "a35f57")
WHITE, LILAC, PINK, BLUE_FLOWER = "ddd6c8", "a193b8", "c592a0", "8598bb"


class Front(Scene):
    """The scene. Each thing in it belongs to one of the pieces the game needs, the one named last with `belongs()`, and is
    the house, the ground, or a thing or a tree that stands on it, which decides what shades it (`Cut`)."""

    def __init__(self):
        self.of, self.piece = {0: "walk"}, "walk"
        self.role, self.roles = "house", {0: "house"}
        super().__init__()

    def belongs(self, piece, role="thing"):
        self.piece, self.role = piece, role
        self.thing(0, 0)

    def thing(self, line=4.0, seam=2.0):
        super().thing(line, seam)
        self.of[self.now], self.roles[self.now] = self.piece, self.role

    def take(self, other, dx, dy, dz):
        """Sets another scene into this one, moved."""
        first = len(self.lines)
        for number in range(len(other.lines)):
            self.lines[first + number], self.of[first + number] = other.lines[number], self.piece
            self.roles[first + number] = self.role
        for (thing, color, smooth, kind), (points, faces) in other.parts.items():
            moved = [(x + dx, y + dy, z + dz) for x, y, z in points]
            self.parts[(first + thing, color, smooth, kind)] = (moved, list(faces))
        self.lamps += [((x + dx, y + dy, z + dz), *how) for (x, y, z), *how in other.lamps]
        self.thing(0, 0)

    def put(self, build, x, y, z=0.0, role=None):
        """Builds a thing whose foot's middle is at (0, 0, 0) and sets it at a place."""
        other, was = Scene(), self.role
        build(other)
        self.role = role or was
        self.take(other, x, y, z)
        self.role = was
        self.thing(0, 0)


# ---------------------------------------------------------------------------------- the steps ---


def worn(x, deep=0.65):
    """How far a step is trodden down, so far from its middle."""
    return deep * math.exp(-((x / 13.0) ** 2))


def steps(scene):
    """Six steps of brownstone between their walls. Each has a nose that stands out over a dark front, and is hollow in
    its middle where everyone walks. The last is the landing before the door, of two flags."""
    chance, half, pieces = random.Random(12), (EAST - WEST) / 2, 28
    xs = [-half + 2 * half * k / pieces for k in range(pieces + 1)]
    middle = (WEST + EAST) / 2
    scene.belongs("steps", "ground")
    # The joint of dirt at the foot, so that the first front begins dark at the sidewalk.
    scene.box((WEST, -2.0, -1.0), (EAST, 3.0, 0.05), BROWN_DARK)
    for k in range(STEPS):
        front, top = k * TREAD, (k + 1) * RISE
        back = WALL + 1 if k == STEPS - 1 else front + TREAD + 3.0
        scene.thing(0, 0)
        scene.box((WEST, front + 1.3, top - RISE - 0.5), (EAST, back, top - 1.6), RISER)
        # The slab: from its back over its top and round its nose to its underside, for every piece of its width.
        rings = []
        for x in xs:
            low = top - worn(x)
            nose = [
                (front + 0.9 - 0.9 * math.sin(a), low - 0.8 + 0.8 * math.cos(a)) for a in (0.0, 0.8, 1.57, 2.4, 3.14)
            ]
            rings.append(
                [(middle + x, y, z) for y, z in [(back, top), (front + 3.0, low), *nose, (front + 3.0, top - 1.7)]]
            )
        n = len(rings[0])
        points = [p for ring in rings for p in ring]
        groups = {}
        for i in range(pieces):
            color = BROWN[k % 3]
            for j in range(n - 1):
                tone = blend(color, TRODDEN[1], 0.5 * math.exp(-(((xs[i] + xs[i + 1]) / 2 / 15.0) ** 2)))
                tone = blend(tone, "ffffff", 0.10) if 1 <= j <= 2 else tone  # the nose catches the light
                groups.setdefault(tone, []).append((i * n + j, i * n + j + 1, (i + 1) * n + j + 1, (i + 1) * n + j))
        for tone, faces in groups.items():
            scene.add(points, [f[::-1] for f in faces], tone)
        for _ in range(7 if k < STEPS - 1 else 20):  # flecks, and chips out of the nose
            x, y = chance.uniform(-half, half), chance.uniform(front + 2.5, back - 1)
            fleck(
                scene, chance, middle + x, y, top - worn(x) + 0.03, chance.choice((TRODDEN[0], BROWN_DARK, TRODDEN[1]))
            )
    # The landing's joint between its two flags.
    front = (STEPS - 1) * TREAD
    scene.thing(0, 0)
    scene.box((WEST, front + 14.5, SILL - 0.3), (EAST, front + 15.2, SILL + 0.04), BROWN_DARK)


def fleck(scene, chance, x, y, z, color, size=(0.4, 1.0)):
    r = chance.uniform(*size)
    ring = [(x + r * math.cos(TAU * k / 7), y + r * math.sin(TAU * k / 7), z) for k in range(7)]
    scene.add(ring, [tuple(range(7))], color)


def sides_of_stone(scene):
    """The stout way: a wall of brownstone beside the steps with a coping that climbs with them, and at its foot a square
    post with a cap and a ball."""
    for piece, x0 in (("west", WEST - CHEEK), ("east", EAST)):
        x1 = x0 + CHEEK
        scene.belongs(piece)
        high, foot, climb = 13.0, 11.0, (STEPS - 1) * TREAD
        low, top = RISE + high, SILL + high
        scene.thing(4, 2)
        scene.molding(x0 + 0.2, x1 - 0.2, [(foot - 1, 0), (foot - 1, low), (climb, top), (climb, 0)], BROWN[2])
        scene.box((x0 + 0.2, climb - 0.2, 0), (x1 - 0.2, WALL, top), BROWN[2])
        # The coping: four stones that climb, and a level one at the landing, which begins on a block of its own.
        rise = (top - low) / (climb - foot + 1)
        for k in range(4):
            a, b = (foot - 1 + (climb - foot + 1) * share / 4 for share in (k, k + 1))
            p, q = low + rise * (a - foot + 1), low + rise * (b - foot + 1)
            scene.thing(1.2, 1.2)
            scene.molding(
                x0,
                x1,
                [(a + 0.35, p), (b - 0.35, q), (b - 0.35, q + 2.4), (a + 0.35, p + 2.4)],
                (BROWN_LIGHT, "aa866f")[k % 2],
            )
        scene.thing(2, 2)
        scene.box((x0, climb, top), (x1, climb + 9.0, top + 5.0), BROWN_LIGHT, 0.4)
        scene.thing(2, 2)
        scene.box((x0, climb + 9.0, top), (x1, WALL - 0.2, top + 2.4), "aa866f", 0.3)
        post(scene, (x0 + x1) / 2, 5.4)


def post(scene, x, y):
    """The post at the foot of the steps."""
    r = CHEEK / 2
    scene.thing(4, 2)
    scene.box((x - r, y - r - 0.6, 0), (x + r, y + r + 0.6, 3.0), BROWN[2], 0.3)
    scene.box((x - r + 0.7, y - r, 3.0), (x + r - 0.7, y + r, 20.0), BROWN[1], 0.3)
    scene.raised(x - r + 2.0, x + r - 2.0, 5.5, 17.5, y - r, 0.5, 0.5, BROWN_LIGHT)
    scene.thing(4, 2)
    scene.box((x - r, y - r - 0.6, 20.0), (x + r, y + r + 0.6, 22.6), BROWN_LIGHT, 0.4)
    scene.thing(4, 2)
    scene.turned((x, y, 22.6), [(2.2, 0), (1.6, 0.9)], BROWN_LIGHT, 16)
    scene.ball((x, y, 26.4), (3.4, 3.4, 3.4), BROWN_LIGHT, around=22, down=14)


def along(y, low, top, climb):
    """How high the stone beside the steps is, so far back."""
    return low + (top - low) * min(1.0, max(0.0, (y - 0.6) / (climb - 0.6)))


def sides_of_iron(scene):
    """The light way: a low string of stone beside the steps, and on it an iron rail on thin bars that ends in a scroll
    round a post."""
    for piece, x0 in (("west", WEST - CHEEK), ("east", EAST)):
        x1, x = x0 + CHEEK, x0 + CHEEK / 2
        scene.belongs(piece)
        high, climb = 3.0, (STEPS - 1) * TREAD
        low, top = RISE + high, SILL + high
        scene.thing(4, 2)
        scene.molding(x0 + 0.1, x1 - 0.1, [(-0.3, 0), (-0.3, low), (climb, top), (climb, 0)], BROWN[0])
        scene.box((x0 + 0.1, climb - 0.2, 0), (x1 - 0.1, WALL, top), BROWN[0])
        rail = 21.0
        for k in range(15):
            y = 8.0 + 4.1 * k
            if y < WALL - 1:
                scene.thing(1.5, 0)
                scene.tube([(x, y, along(y, low, top, climb)), (x, y, along(y, low, top, climb) + rail)], 0.5, FENCE, 6)
        scene.thing(3, 1)
        path = [(x, 4.0, along(4.0, low, top, climb) + rail), (x, climb, top + rail), (x, WALL - 0.5, top + rail)]
        scene.tube(path, 1.3, FENCE_LIGHT, 10)
        scene.thing(4, 2)
        scene.turned((x, 4.4, low), [(3.4, 0), (3.4, 1.4), (2.0, 2.4), (1.6, 5.0), (2.3, 9.0), (1.4, 15.0), (1.9, 20.0),
                                     (2.9, 21.0), (2.9, 23.0), (1.2, 24.5)], FENCE_LIGHT, 18)  # fmt: skip
        scene.ball((x, 4.4, low + 27.0), (2.6, 2.6, 3.0), FENCE_LIGHT, around=18, down=12)


# ---------------------------------------------------------------------------------- the house's foot ---


def foot_of_the_house(scene):
    """What is under the house's floor: two rows of brownstone blocks, a low window behind bars on each side for the cellar,
    and the rain pipes' lower ends, under those of the wall."""
    chance = random.Random(3)
    for piece, x0, x1, window, pipe in (
        ("west", 0.0, float(WEST), 96.0, 4.0),
        ("east", float(EAST), float(WIDE), 236.0, 316.0),
    ):
        scene.belongs(piece, "house")
        hole = (window - 8.5, window + 8.5, 10.0, 21.0)
        scene.box((x0, WALL + 3.0, -1), (x1, WALL + 5.0, SILL), "2c282d")
        long, high = 16.0, SILL / 2
        for n in range(2):
            x = x0 - (long / 2 if n else 0.0)
            while x < x1:
                a, b = max(x, x0), min(x + long, x1)
                spans = [(a, b)]
                if n * high < hole[3] and (n + 1) * high > hole[2]:
                    spans = [(p, q) for p, q in ((a, min(b, hole[0])), (max(a, hole[1]), b)) if q - p > 0.6]
                for p, q in spans:
                    tone = chance.choice((BROWN_DARK, BROWN_DARK, "8b6654", "7d5b4a"))
                    scene.box((p + 0.2, WALL - 0.7, n * high), (q - 0.2, WALL + 4, (n + 1) * high - 0.5), tone, 0.4)
                x += long
        # The cellar's window: the stones over and under it, a pane in the dark, its bars.
        scene.thing(2, 1)
        scene.box((hole[0], WALL - 0.7, 0), (hole[1], WALL + 4, hole[2]), "8b6654", 0.3)
        scene.box((hole[0], WALL - 0.7, hole[3]), (hole[1], WALL + 4, SILL - 0.5), "8b6654", 0.3)
        scene.box((hole[0] - 1.5, WALL - 1.8, hole[2] - 1.6), (hole[1] + 1.5, WALL, hole[2]), BROWN_LIGHT, 0.3)
        scene.box((hole[0], WALL + 2, hole[2]), (hole[1], WALL + 3, hole[3]), "3a4550")
        scene.thing(1, 0)
        for k in range(5):
            x = hole[0] + 1.7 + 3.4 * k
            scene.tube([(x, WALL, hole[2]), (x, WALL, hole[3])], 0.55, IRON_LIGHT, 6)
        scene.thing(3, 1)
        end = (
            [(pipe, WALL - 3.0, 7.0)] if piece == "west" else [(pipe - 5.5, WALL - 7.5, 17.0), (pipe, WALL - 3.0, 21.5)]
        )
        scene.tube([*end, (pipe, WALL - 3.0, SILL + 8)], 1.7, IRON, 14)  # the eastern one ends over the rain barrel
        scene.thing(2, 1)
        scene.turned((pipe, WALL - 3.0, 23.5), [(1.7, 0), (2.4, 0.4), (2.4, 3.2), (1.8, 3.6)], IRON_LIGHT, 16)


# ---------------------------------------------------------------------------------- what grows ---


def shrub(scene, chance, x, y, r, high, colors, leaf=2.1, z=0.0):
    """A bush of three heaps that have grown into each other."""
    for dx, dy, share in ((-0.42, 0.2, 0.72), (0.45, 0.25, 0.68), (0.0, -0.2, 0.85)):
        size = r * share
        tall = high * (0.42 + 0.10 * share)
        clump(
            scene, chance, (x + dx * r, y + dy * r, z + tall * 0.9), (size, size * 0.85, tall), colors, leaf, 1.0, 0.8
        )


def boxwood(scene, chance, x, y, r):
    """A small round bush, clipped."""
    clump(scene, chance, (x, y, r * 0.85), (r, r * 0.9, r), BOX, 1.6, 1.1, 1.0)


def hydrangea(scene, chance, x, y, r, high, colors):
    """A bush with large round heads of flowers on it."""
    shrub(scene, chance, x, y, r, high, HYDRANGEA, 2.5)
    for k in range(round(r * 0.9)):
        a, share = TAU * k * 0.382 + 0.3, math.sqrt((k + 0.6) / (r * 0.9)) * 0.92
        dx, dy = r * share * math.cos(a), r * 0.8 * share * math.sin(a)
        z, size = high * (0.98 - 0.42 * share**2), chance.uniform(2.0, 2.7)
        color = chance.choice(colors)
        scene.thing(1.5, 0.8)
        scene.ball(
            (x + dx, y + dy - 1.0, z), (size, size, size * 0.85), blend(color, "4c4a58", 0.28), around=12, down=8
        )
        groups = {}
        for _ in range(20):
            b, up_to = chance.uniform(0, TAU), chance.uniform(-0.1, 1.0)
            out = (math.sqrt(1 - up_to**2) * math.cos(b), math.sqrt(1 - up_to**2) * math.sin(b), up_to)
            tone = blend(color, "ffffff", 0.22) if up_to > 0.55 else color
            points, faces = groups.setdefault(tone, ([], []))
            first = len(points)
            points += tuft(
                chance, (x + dx + out[0] * size, y + dy - 1 + out[1] * size, z + out[2] * size * 0.85), out, 0.8
            )
            faces += [(first + i, first + (i + 1) % 4, first + 4) for i in range(4)]
        for tone, (points, faces) in groups.items():
            scene.add(points, faces, tone)


def flowers(scene, chance, x0, x1, y0, y1, count, colors, high=(4.0, 7.5)):
    """Low flowers on their stalks, leaves round the foot of each."""
    spots = sorted(((chance.uniform(x0, x1), chance.uniform(y0, y1)) for _ in range(count)), key=lambda s: -s[1])
    for x, y in spots:
        tall = chance.uniform(*high)
        scene.thing(0.8, 0)
        for k in range(4):
            a = TAU * k / 4 + chance.uniform(-0.5, 0.5)
            end = (x + 1.9 * math.cos(a), y + 1.9 * math.sin(a), tall * 0.45)
            scene.tube([(x, y, 0.3), end], [0.75, 0.2], chance.choice(HYDRANGEA[1:3]), 5)
        scene.tube([(x, y, 0.3), (x, y, tall)], 0.3, HYDRANGEA[1], 5)
        scene.ball((x, y, tall + 0.4), (1.25, 1.25, 0.9), chance.choice(colors), around=9, down=6)


def beside(spots, free=lambda _x, _y: True):
    """Keeps the stones of a path free of ivy."""
    return lambda x, y: (
        free(x, y) and all(((x - a) / (p * 0.5)) ** 2 + ((y - b) / (q * 0.5)) ** 2 > 1.0 for a, b, p, q, _t in spots)
    )


def ground_cover(scene, chance, x0, x1, y0, y1, free=lambda _x, _y: True, thick=0.55):
    """Ivy over the earth, a leaf beside a leaf."""
    groups = {}
    for _ in range(round((x1 - x0) * (y1 - y0) * thick)):
        x, y = chance.uniform(x0, x1), chance.uniform(y0, y1)
        if not free(x, y):
            continue
        lift = 1.0 + 0.9 * math.sin(x * 0.31 + y * 0.17) * math.sin(y * 0.4 - x * 0.12) + chance.uniform(0, 0.9)
        tone = IVY[1 if lift < 1.0 else 2 if lift < 2.1 else 3]
        points, faces = groups.setdefault(tone, ([], []))
        first = len(points)
        points += tuft(
            chance, (x, y, lift), (chance.uniform(-0.4, 0.4), chance.uniform(-0.6, 0.2), 1.0), chance.uniform(1.4, 2.1)
        )
        faces += [(first + i, first + (i + 1) % 4, first + 4) for i in range(4)]
    scene.thing(0, 0)
    for tone, (points, faces) in groups.items():
        scene.add(points, faces, tone)


def climber(scene, chance, x0, x1, y, z0, z1, share):
    """Ivy that has climbed a wall facing the street, thinner the higher it is."""
    groups = {}
    for _ in range(round((x1 - x0) * (z1 - z0) * share)):
        x, t = chance.uniform(x0, x1), chance.random() ** 1.5
        z = z0 + (z1 - z0) * t
        if abs(2 * (x - x0) / (x1 - x0) - 1) > 1 - 0.7 * t + chance.uniform(-0.2, 0.2):
            continue
        tone = IVY[1 + min(2, int(chance.random() * 2.2 + t * 0.6))]
        points, faces = groups.setdefault(tone, ([], []))
        first = len(points)
        points += tuft(chance, (x, y - 0.8, z), (chance.uniform(-0.3, 0.3), -1.0, 0.5), chance.uniform(1.4, 2.0))
        faces += [(first + i, first + (i + 1) % 4, first + 4) for i in range(4)]
    scene.thing(1.5, 0.5)
    for tone, (points, faces) in groups.items():
        scene.add(points, faces, tone)


def dogwood(scene, colors=DOGWOOD, blooms=WHITE, box=(19.0, 37.0, 79.0)):
    """A small tree for a small garden: two low limbs and a light crown in tiers, with a few pale flowers. `box` is its
    crown in the picture: half its width, its lowest row and its highest over its foot."""
    chance = random.Random(17)
    trunk(scene, 42, 2.3, 1.5, ("6f5c4c", "8a7461", "51433a"), seed=6, lean=-1.5, flare=1.7)
    made = heads(chance, ((-13, 2, 62, 7.5), (13, 1, 64, 7.5), (-9, 5, 73, 8.0), (10, 5, 74, 7.5), (0, 4, 81, 7.5),
                          (-6, -8, 64, 7.0), (7, -8, 65, 7.0), (0, -4, 73, 8.0), (1, -9, 60, 6.0)), box, (4, 6), 0.72)  # fmt: skip
    limbs(scene, (-1.5, 0, 36), made, 4, 1.2, "6f5c4c", 0.35)
    leaves(scene, chance, made, colors, 1.8, 1.0, 0.7)
    if blooms:
        scene.thing(0, 0)
        tops = sorted(made, key=lambda m: -m[2])[: len(made) * 2 // 3]
        for _ in range(26):
            x, y, z, a, b, c = chance.choice(tops)
            turn, high = chance.uniform(-2.9, -0.2), chance.uniform(0.25, 0.95)
            flat = math.sqrt(1 - high * high)
            at = (x + a * flat * math.cos(turn), y + b * flat * math.sin(turn), z + c * high)
            scene.ball(at, (1.1, 1.1, 0.8), blooms, around=8, down=5)


# ---------------------------------------------------------------------------------- what is built ---


def ground(build):
    """Marks what `build` makes as ground, on which shadows fall."""

    def made(scene, *how, **named):
        was, scene.role = scene.role, "ground"
        build(scene, *how, **named)
        scene.role = was
        scene.thing(0, 0)

    return made


def flag(scene, chance, x, y, wide, deep, turn=0.0):
    """A flat stone of the path with an uneven edge."""
    ring = []
    for k in range(9):
        a = TAU * k / 9 + chance.uniform(-0.15, 0.15)
        p, q = wide / 2 * math.cos(a) * chance.uniform(0.9, 1.06), deep / 2 * math.sin(a) * chance.uniform(0.9, 1.06)
        square = 1.0 + 0.16 * abs(math.sin(2 * a))
        p, q = p * square, q * square
        ring.append((x + p * math.cos(turn) - q * math.sin(turn), y + p * math.sin(turn) + q * math.cos(turn)))
    scene.thing(1.5, 1)
    n, tone = len(ring), chance.choice(BLUE)
    points = [(*p, 0.0) for p in ring] + [(*p, 1.3) for p in ring]
    scene.add(points, [tuple(range(n, 2 * n)), *[(k, (k + 1) % n, n + (k + 1) % n, n + k) for k in range(n)]], tone)


@ground
def path(scene, chance, spots):
    for x, y, wide, deep, turn in spots:
        flag(scene, chance, x, y, wide, deep, turn)


@ground
def earth(scene, chance, x0, x1):
    scene.thing(0, 1)
    scene.box((x0, 0.5, -2), (x1, WALL + 1, 0.0), EARTH)
    for _ in range(round((x1 - x0) * 3.2)):
        x, y, r = chance.uniform(x0 + 1, x1 - 1), chance.uniform(3, WALL - 1), chance.uniform(0.5, 1.2)
        scene.ball((x, y, 0.0), (r, r, r * 0.6), chance.choice((EARTH_DARK, EARTH_LIGHT, EARTH)), around=7, down=5)


@ground
def curb(scene, x0, x1, side, high=6.0, deep=6.0, tones=BLUE):
    """The low stone round a garden: along the sidewalk from `x0` to `x1`, and back to the house at the x `side`."""
    chance, n = random.Random(7), max(1, round((x1 - x0) / 30))
    for k in range(n):
        a, b = x0 + (x1 - x0) * k / n, x0 + (x1 - x0) * (k + 1) / n
        scene.thing(3, 1)
        scene.box((a + 0.15, 0.0, -1), (b - 0.15, deep, high), chance.choice(tones), 0.5)
    for k in range(2):
        a, b = deep + (WALL - deep) * k / 2, deep + (WALL - deep) * (k + 1) / 2
        scene.thing(3, 1)
        scene.box((side - 2.5, a + 0.15, -1), (side + 2.5, b - 0.15, high), chance.choice(tones), 0.5)


def spear(scene, x, y, low, high, thick=0.75):
    scene.thing(1.2, 0)
    scene.tube([(x, y, low), (x, y, high)], thick, FENCE, 8)
    scene.turned((x, y, high), [(0.5, 0), (1.35, 1.2), (0.1, 4.0)], FENCE, 8)


def fence_post(scene, x, y, low, high):
    """A cast post with a ball."""
    scene.thing(3, 1)
    scene.box((x - 1.5, y - 1.5, low), (x + 1.5, y + 1.5, high), FENCE_LIGHT, 0.25)
    scene.box((x - 2.1, y - 2.1, high), (x + 2.1, y + 2.1, high + 1.4), FENCE_LIGHT, 0.2)
    scene.ball((x, y, high + 3.2), (2.0, 2.0, 2.2), FENCE_LIGHT, around=14, down=10)


def fence(scene, x0, x1, side, low=6.0, gate=None, side_gate=None):
    """The iron fence on the curb, 64 cm high on 24 of stone: spears a hand apart between two rails. `gate` is the x where
    the one along the sidewalk has a gate, shut, `side_gate` the y of one in the side."""
    y, top, at = 3.0, low + 15.0, 3.0
    count = round((x1 - x0 - 2 * at) / 7.2)
    posts = [x0 + at, x1 - at] + ([gate - 10, gate + 10] if gate else [])
    for k in range(count + 1):
        x = x0 + at + (x1 - x0 - 2 * at) * k / count
        if min(abs(x - p) for p in posts) > 2.2 and not (gate and abs(x - gate) < 10):
            spear(scene, x, y, low - 1, top)
    for z in (low + 2.5, top - 2.0):
        scene.thing(1.6, 0.5)
        spans = [(x0 + at, gate - 10), (gate + 10, x1 - at)] if gate else [(x0 + at, x1 - at)]
        for a, b in spans:
            scene.box((a, y - 0.5, z - 0.7), (b, y + 0.5, z + 0.7), FENCE)
    if gate:  # lower in its middle, its bars closer
        for k in range(1, 6):
            x = gate - 10 + 20 * k / 6
            spear(scene, x, y - 0.3, 1.5, top - 1.5 - 3.2 * math.sin(math.pi * k / 6), 0.65)
        for z in (3.2, low + 6.0):
            scene.thing(1.6, 0.5)
            scene.box((gate - 8.6, y - 0.9, z - 0.7), (gate + 8.6, y + 0.1, z + 0.7), FENCE)
        for x in (gate - 10, gate + 10):
            fence_post(scene, x, y, 0.0, top + 1.5)
    for x in (x0 + at, x1 - at):
        fence_post(scene, x, y, low - 1, top + 1.0)
    n = 8
    for k in range(1, n):
        depth = y + (WALL - 2 - y) * k / n
        if side_gate and abs(depth - side_gate) < 9:
            continue
        spear(scene, side, depth, low - 1, top)
    ends = [(y, WALL - 1)] if side_gate is None else [(y, side_gate - 9), (side_gate + 9, WALL - 1)]
    for z in (low + 2.5, top - 2.0):
        scene.thing(1.6, 0.5)
        for a, b in ends:
            scene.box((side - 0.5, a, z - 0.7), (side + 0.5, b, z + 0.7), FENCE)
    if side_gate:
        for depth in (side_gate - 9, side_gate + 9):
            fence_post(scene, side, depth, low - 1, top + 1.5)
        for k in range(1, 5):
            spear(scene, side, side_gate - 9 + 18 * k / 5, 1.5, top - 3.0, 0.65)


def bench(scene, x, y, long=15.0):
    """A small bench of wood on iron feet, its back to the house."""
    for a in (-long + 2, long - 2):
        scene.thing(2, 1)
        scene.tube(
            [(x + a, y - 4.5, 0), (x + a, y - 4.5, 10.0), (x + a, y + 4.0, 10.6), (x + a, y + 5.8, 20)], 0.7, IRON, 8
        )
        scene.tube([(x + a, y + 4.0, 0), (x + a, y + 4.0, 10.6)], 0.7, IRON, 8)
    for k in range(4):
        scene.thing(2, 1)
        scene.box((x - long, y - 5.2 + 2.5 * k, 10.2), (x + long, y - 3.2 + 2.5 * k, 11.2), "a5835d", 0.2)
    for k in range(3):
        scene.thing(2, 1)
        z = 13.6 + 2.9 * k
        scene.box((x - long, y + 4.4 + 0.55 * k, z), (x + long, y + 5.3 + 0.55 * k, z + 2.1), "a5835d", 0.2)


def cellar_hatch(scene, x, wide=13.0):
    """The sloped doors over the stairs to the cellar, against the house's foot: two leaves of painted boards in a frame
    of stone."""
    near, far, low, high = WALL - 21.0, WALL - 0.8, 3.0, 14.0
    scene.thing(4, 2)
    scene.molding(x - wide - 2.5, x + wide + 2.5, [(near - 2, 0), (near - 2, low), (far, high), (far, 0)], BLUE[2])
    slope = (high - low) / (far - near + 2)
    for side in (-1, 1):
        for k in range(3):
            a, b = sorted(
                (x + side * (0.3 + k * (wide - 0.3) / 3), x + side * (0.3 + (k + 1) * (wide - 0.3) / 3 - 0.25))
            )
            p, q = near, far - 1.5
            at = lambda y: low + (y - near + 2) * slope  # noqa: E731
            scene.thing(2, 1)
            scene.molding(a, b, [(p, at(p)), (q, at(q)), (q, at(q) + 1.2), (p, at(p) + 1.2)], "4f6b62")
        scene.thing(1.5, 0.5)
        for share in (0.2, 0.75):
            y = near + (far - near) * share
            z = low + (y - near + 2) * slope + 1.5
            a, b = sorted((x + side * 3.0, x + side * (wide + 0.5)))
            scene.box((a, y - 0.8, z - 0.5), (b, y + 0.8, z + 0.35), FENCE)
    scene.thing(1.5, 0.5)
    y = near + 3.0
    z = low + (y - near + 2) * slope + 1.6
    scene.tube([(x - 2.4, y, z), (x - 2.4, y, z + 1.0), (x + 2.4, y, z + 1.0), (x + 2.4, y, z)], 0.5, IRON_LIGHT, 7)


def barrel(scene, x, y):
    """The barrel that the rain pipe fills."""
    scene.thing(4, 2)
    r = 6.0
    scene.turned((x, y, 0), [(r * 0.84, 0), (r * 0.97, 4), (r, 8), (r * 0.97, 12), (r * 0.86, 16), (r * 0.76, 16), (r * 0.76, 14.4)],
                 "7c5f45", 26)  # fmt: skip
    scene.turned((x, y, 14.5), [(r * 0.77, 0), (0.0, 0.02)], "54697a", 24)
    for z in (2.6, 12.8):
        ring = [(x + r * 0.95 * math.cos(TAU * k / 26), y + r * 0.95 * math.sin(TAU * k / 26), z) for k in range(27)]
        scene.tube(ring, 0.55, IRON, 6)


def watering_can(scene, x, y):
    paint, dark = "6f8794", "5d7480"
    scene.thing(3, 1)
    scene.turned((x, y, 0), [(3.2, 0), (3.2, 5.4), (2.6, 6.0), (2.2, 6.0)], paint, 20)
    scene.tube([(x - 2.8, y, 1.6), (x - 7.0, y - 0.6, 6.8)], [0.75, 0.5], paint, 8)
    scene.ball((x - 7.3, y - 0.6, 7.1), (1.2, 1.2, 0.9), dark, around=12, down=8)
    scene.tube([(x + 2.8, y, 1.6), (x + 5.0, y, 4.8), (x + 2.2, y, 8.8), (x - 1.2, y, 6.2)], 0.42, paint, 7)


def pot(scene, chance, x, y, r, high, colors, grown=BOX, z=0.0):
    """A pot of clay with a small bush or flowers in it."""
    scene.thing(3, 2)
    scene.turned((x, y, z), [(r * 0.68, 0), (r * 0.95, high * 0.8), (r * 1.08, high * 0.8), (r * 1.08, high), (r * 0.85, high)],
                 "a86f55", 24)  # fmt: skip
    clump(scene, chance, (x, y, z + high + r * 0.5), (r * 1.15, r * 1.05, r * 0.9), grown, 1.6, 1.0, 1.0)
    if colors:
        scene.thing(0, 0)
        for _ in range(9):
            a, up_to = chance.uniform(0, TAU), chance.uniform(0.3, 1.0)
            flat = math.sqrt(1 - up_to**2)
            at = (
                x + r * 1.2 * flat * math.cos(a),
                y + r * 1.1 * flat * math.sin(a),
                z + high + r * 0.5 + r * 0.95 * up_to,
            )
            scene.ball(at, (1.0, 1.0, 0.8), chance.choice(colors), around=8, down=5)


# ---------------------------------------------------------------------------------- the gardens ---

GARDEN = ((0.0, WEST - CHEEK), (EAST + CHEEK, float(WIDE)))  # from the garden's outer side to the steps' wall


def fenced_garden(scene):
    """An iron fence on a low stone, flowers along it, and behind them the way in: in the west from a gate to a bench under
    the window, past a small tree; in the east from a gate in the side to the cellar's doors and the rain barrel."""
    chance, (x0, x1) = random.Random(51), GARDEN[0]
    scene.belongs("west")
    earth(scene, chance, x0, x1 + 1)
    spots = ((98, 9, 13, 10, 0.0), (99, 21, 14, 10, 0.2), (95, 33, 14, 11, -0.2), (82, 42, 14, 10, 0.3), (67, 47, 13, 10, -0.1),
             (52, 48, 14, 10, 0.1), (36, 48, 16, 10, 0.0), (20, 49, 13, 9, 0.2))  # fmt: skip
    path(scene, chance, spots)
    ground_cover(scene, chance, x0 + 4, x1 - 1, 9, WALL - 3, beside(spots))
    bench(scene, 32, WALL - 8)
    hydrangea(scene, chance, 112, WALL - 12, 9.0, 19, (BLUE_FLOWER, LILAC))
    shrub(scene, chance, 80, WALL - 7, 7.0, 14, BOX)
    scene.put(dogwood, 61, 31, role="tree")
    for x in (9, 30, 77):
        boxwood(scene, chance, x, 15.5, 6.0)
    flowers(scene, chance, 15, 25, 10, 19, 9, (WHITE, PINK))
    flowers(scene, chance, 37, 71, 9, 17, 20, (LILAC, WHITE, LILAC, PINK))
    boxwood(scene, chance, 113, 14, 5.4)
    curb(scene, x0, x1, 2.5)
    fence(scene, x0, x1, 2.5, gate=98.0)

    chance, (x0, x1) = random.Random(52), GARDEN[1]
    scene.belongs("east")
    earth(scene, chance, x0 - 1, x1)
    spots = ((313, 37, 11, 11, 0.0), (300, 38, 14, 11, 0.1), (286, 37, 13, 11, -0.2), (272, 39, 14, 10, 0.1))
    path(scene, chance, spots)
    ground_cover(scene, chance, x0 + 1, x1 - 4, 9, WALL - 3, beside(spots, lambda x, y: x < 286 or y < 46))
    cellar_hatch(scene, 271)
    barrel(scene, 309, WALL - 9)
    watering_can(scene, 293, WALL - 9)
    hydrangea(scene, chance, 216, 37, 13.0, 25, (PINK, WHITE, PINK))
    shrub(scene, chance, 236, WALL - 8, 7.5, 15, HYDRANGEA)
    for x in (243, 262, 307):
        boxwood(scene, chance, x, 16, 6.0)
    flowers(scene, chance, 270, 299, 9, 19, 19, (WHITE, BLUE_FLOWER, WHITE, LILAC))
    flowers(scene, chance, 204, 236, 9, 17, 17, (BLUE_FLOWER, LILAC, WHITE))
    curb(scene, x0, x1, WIDE - 2.5)
    fence(scene, x0, x1, WIDE - 2.5, side_gate=37.0)


def open_garden(scene):
    """No fence: a higher curb of brownstone with a clipped edge of box behind it, ivy on the ground, stones through it to a
    bench, a red maple beside the steps in the east and hydrangeas under the windows."""
    tones = (BROWN_LIGHT, "ac8871", "b69380")
    chance, (x0, x1) = random.Random(61), GARDEN[0]
    scene.belongs("west")
    earth(scene, chance, x0, x1 + 1)
    spots = (
        (111, 45, 12, 10, 0.0),
        (97, 43, 13, 10, 0.2),
        (83, 40, 13, 10, -0.1),
        (69, 41, 13, 10, 0.1),
        (55, 44, 14, 10, 0.0),
    )
    path(scene, chance, spots)
    ground_cover(scene, chance, x0 + 4, x1 - 1, 9, WALL - 3, beside(spots))
    bench(scene, 48, WALL - 8)
    hydrangea(scene, chance, 14, WALL - 14, 10.5, 22, (WHITE, PINK))
    hydrangea(scene, chance, 82, WALL - 9, 9.0, 18, (BLUE_FLOWER, LILAC))
    shrub(scene, chance, 106, WALL - 6, 6.5, 13, BOX)
    clipped(scene, chance, x0 + 5, x1 - 3)
    curb(scene, x0, x1, 2.5, 10.0, 6.0, tones)

    chance, (x0, x1) = random.Random(62), GARDEN[1]
    scene.belongs("east")
    earth(scene, chance, x0 - 1, x1)
    cellar_hatch(scene, 296)
    spots = ((210, 44, 12, 10, 0.0), (225, 42, 13, 10, 0.2), (240, 39, 13, 10, -0.1), (256, 38, 13, 10, 0.1), (273, 38, 14, 10, 0.0),
             (290, 38, 14, 9, 0.1))  # fmt: skip
    path(scene, chance, spots)
    ground_cover(scene, chance, x0 + 1, x1 - 4, 9, WALL - 3, beside(spots))
    scene.put(lambda s: dogwood(s, MAPLE, None), 256, 29, role="tree")
    hydrangea(scene, chance, 218, WALL - 8, 8.5, 18, (WHITE, PINK))
    pot(scene, chance, 271, WALL - 8, 5.0, 8.0, (PINK, WHITE))
    clipped(scene, chance, x0 + 3, x1 - 5)
    curb(scene, x0, x1, WIDE - 2.5, 10.0, 6.0, tones)


def clipped(scene, chance, x0, x1, y=12.0, half=4.2, high=15.0):
    """A low clipped edge of box along the front."""
    scene.thing(3, 1)
    scene.box((x0, y - half + 0.8, 0), (x1, y + half - 0.8, high - 0.8), BOX[0], 1.0)
    groups = {}
    for _ in range(round((x1 - x0) * 9)):
        x, top = chance.uniform(x0, x1), chance.random() < 0.6
        at = (x, chance.uniform(y - half, y + half), high) if top else (x, y - half, chance.uniform(high * 0.4, high))
        out = (chance.uniform(-0.3, 0.3), chance.uniform(-0.6, 0.0), 1.0) if top else (0.0, -1.0, 0.35)
        tone = chance.choice(BOX[2:] + BOX[2:3]) if top else chance.choice(BOX[1:3])
        points, faces = groups.setdefault(tone, ([], []))
        first = len(points)
        points += tuft(chance, at, out, 1.8)
        faces += [(first + i, first + (i + 1) % 4, first + 4) for i in range(4)]
    for tone, (points, faces) in groups.items():
        scene.add(points, faces, tone)


# ---------------------------------------------------------------------------------- the whole front ---

SIDES = {"stone": sides_of_stone, "iron": sides_of_iron}
GARDENS = {"fence": fenced_garden, "open": open_garden}


def built(sides="stone", garden="fence", opened=False, sealed=False):
    """The whole front, with the sidewalk before it, her door in its wall and the wall over both gardens."""
    scene = Front()
    scene.belongs("walk", "house")
    scene.thing(0, 2)
    scene.box((-BEYOND, -160, -2), (WIDE + BEYOND, -0.05, 0.0), "968774", kind="ground")
    for a, b in ((-BEYOND, -0.05), (WIDE + 0.05, WIDE + BEYOND)):
        scene.box((a, -0.05, -2), (b, WALL + 60, 0.0), "968774", kind="ground")
    scene.belongs("door", "house")
    middle = (WEST + EAST) / 2
    scene.put(lambda s: houses.HomeDoor(s, 0.0, opened, sealed), middle, WALL, SILL)
    scene.belongs("wall", "house")
    west, east, _low, high = houses.HouseDoor.hole(middle)
    top = up(130)
    scene.thing(4, 2)
    for a, b, c, d in ((0, west, 0, top), (east, WIDE, 0, top), (west, east, high, top)):
        scene.box((a, WALL - 0.45, SILL + c), (b, WALL + 5.0, SILL + d), PLAIN, kind="wall")
    scene.box((west, WALL + 1, 0), (east, WALL + 5.0, SILL), PLAIN, kind="wall")  # under the door's floor
    foot_of_the_house(scene)
    steps(scene)
    SIDES[sides](scene)
    GARDENS[garden](scene)
    return scene


CANVAS = (-8, -12, (WIDE + 16, ROWS + 12 + 94))  # what is rendered: its west edge, its foot and its size
PIECES = {  # where each piece lies in that: its west edge, its foot and its size
    "steps": (WEST, 0, (64, ROWS)),
    "west": (-4, -4, (WEST + 4, ROWS + 4 + 52)),
    "east": (EAST, -4, (WIDE - EAST + 4, ROWS + 4 + 52)),
    "door": (WEST, ROWS - 10, (64, 94)),
}


class Lit(Rendered):
    """The renders of the front, in which what stands in a garden throws no shade by the light the model has from before it: that
    light shows the shapes of things, and the shadows are the game's, which fall the other way. A tree keeps the shade its
    leaves have from each other, and so do the things beside one another."""

    def light(self, name, samples):
        if name != "day":
            return super().light(name, samples)
        where = self.plain("where")
        roles = np.array([self.scene.roles.get(n, "house") for n in range(len(self.scene.lines))])
        role = roles[np.where(where[..., 3] > 0.5, np.rint(where[..., 0]), 0).astype(int)]
        made = super().light(name, samples)
        for quiet, seen_on in ((("tree",), ("thing",)), (("tree", "thing"), ("house", "ground"))):
            for one in self.objects:
                if one["kind"] != "far" and self.scene.roles.get(one.pass_index) in quiet:
                    one.visible_shadow = one.visible_diffuse = False
            made = np.where(np.isin(role, seen_on), super().light(name, samples), made)
        return made


class Cut:
    """The pieces of one built front, at the game's size, and the whole they are cut from."""

    def __init__(self, scene, scratch, samples, door_alone=False):
        self.scene = scene
        self.fallen, self.under = self.shadows(scratch, "thing", "tree"), self.shadows(scratch, "tree")
        self.made = {}
        if not door_alone:
            whole = self.seen(scratch, samples)
            self.whole = whole["fine"]
            for piece in ("west", "east"):
                self.made[piece] = self.cut(whole, {piece})
        # What lies behind the gardens, in the same light: they are there, and the camera does not see them.
        bare = self.seen(scratch, samples, {"west", "east"})
        steps = np.array(bare["fine"])
        steps[..., 3] = np.where(np.isin(bare["owner"], ["steps"]), 1.0, 0.0)
        self.made["steps"], self.made["door"] = steps, self.cut(bare, {"door"})

    def seen(self, scratch, samples, unseen=()):
        scene = self.scene
        renders = Lit(scene, across(), *CANVAS[:2], CANVAS[2], scratch)
        for made in renders.objects:
            if scene.of.get(made.pass_index) in unseen and made["kind"] != "far":
                made.visible_camera = False
        picture = Picture(renders, samples)
        where = renders.plain("where")
        solid = where[..., 3] > 0.5
        things = np.where(solid, np.rint(where[..., 0]), 0).astype(int)
        far = np.where(solid, where[..., 1], 9000.0)
        lines = outlines(things, far, scene.lines)
        names = np.array([scene.of.get(n, "walk") for n in range(len(scene.lines))])
        near, owner = far.copy(), things.copy()
        for dy, dx in itertools.product(
            (-3, 0, 3), repeat=2
        ):  # a line belongs to the nearer of the two things it parts
            other = shifted(far, dy, dx, 9000.0)
            closer = lines & (other < near - 0.4)
            near, owner = np.where(closer, other, near), np.where(closer, shifted(things, dy, dx, 0), owner)
        inner = (slice(EDGE * FINE, -EDGE * FINE),) * 2
        fine = picture.fine
        own = np.where(solid, names[things], "walk")[inner]
        roles = np.array([scene.roles.get(n, "house") for n in range(len(scene.lines))])
        dark = self.shaded(
            northing(renders, where, CANVAS[2]), np.where(solid, roles[things], "house")[inner], own == "steps"
        )
        fine[dark, :3] *= 1.0 - SHADE
        bare = (own == "wall") & ~lines[inner]
        fine[bare, :3] = np.minimum(
            fine[bare, :3], rgb(PLAIN) * OPEN_WALL
        )  # its color is the house's; here is its shade alone
        return {
            "fine": fine,
            "owner": np.where(solid, names[owner], "walk")[inner],
            "own": own,
            "lines": lines[inner],
            "ground": picture.ground,
        }

    def shadows(self, scratch, *roles):
        """What the gardens' things of those roles shade of the ground, by the game's rule: each point falls half its height to
        the west and to the south."""
        pressed = Scene()
        for (thing, _color, smooth, _kind), (points, faces) in self.scene.parts.items():
            if self.scene.roles[thing] in roles:
                low = [(x - FALL * max(z, 0.0), y - FALL * max(z, 0.0) / S, 0.0) for x, y, z in points]
                pressed.add(low, faces, "ffffff", smooth)
        mask = Rendered(pressed, Scene(), *CANVAS[:2], CANVAS[2], scratch).plain("color")[..., 3] > 0.5
        return mask[EDGE * FINE : -EDGE * FINE, EDGE * FINE : -EDGE * FINE]

    def shaded(self, north, role, steps):
        """Where a shadow lies on the front, as the game lays them: that of the house is one tile deep from the edge of its lot,
        and cut aslant at its eastern end, on the line it has beside the garden; those of the things and the trees lie on
        the ground, and a tree's also on what stands south of it. The sun is behind the house, so its front is in no shadow but has the light of every other front."""
        (west, foot_row, (wide, high)), n = CANVAS, FINE
        rows = foot_row + (high - (np.arange(high * n) + 0.5) / n)[:, None] * np.ones((1, wide * n))
        east = west + ((np.arange(wide * n) + 0.5) / n)[None, :] * np.ones((high * n, 1))
        z = np.maximum((rows - north * S) / C, 0.0)
        on_ground = np.where(
            steps, rows, north * S - FALL * z
        )  # the steps are ground to the game, a picture that lies flat
        house = (role != "house") & (on_ground >= ROWS - TILE) & (ROWS - on_ground < WIDE - east)
        x = np.clip(((east - FALL * z - west) * n).astype(int), 0, wide * n - 1)
        y = np.clip(((foot_row + high - (north * S - FALL * z)) * n).astype(int), 0, high * n - 1)
        beneath = (role == "thing") & (north < TREE) & self.under[y, x]
        return house | ((role == "ground") & self.fallen[y, x]) | beneath

    def cut(self, seen, pieces):
        """What belongs to the pieces, and the shade on the house's wall over them: its color is the house's own, so of the wall the
        picture keeps the shade alone, as black of so much strength."""
        fine, mine = np.array(seen["fine"]), np.isin(seen["owner"], list(pieces))
        line = mine & ~np.isin(seen["own"], list(pieces)) & seen["lines"]
        fine[line, :3] = rgb(INK) * 0.75
        wall = (seen["own"] == "wall") & ~mine
        share = np.clip((fine[..., :3] / (rgb(PLAIN) * OPEN_WALL)).mean(axis=2), 0.0, 1.0)
        shade = wall & ~seen["lines"]
        fine[shade, :3] = 0.0
        fine[..., 3] = np.where(mine, 1.0, np.where(shade, 1.0 - share, 0.0))
        return fine

    def seam(self):
        """Lays the pieces over the bare wall in the game's order, at the game's size, and counts the pixels that are then
        not the ones of the whole render: how many are off by more than a tenth of all light, and the largest by how much.
        The seam between wall and ground is the house's, and is left out."""
        whole = smaller(self.whole)
        high, wide = whole.shape[:2]
        laid = np.zeros((high, wide, 4))
        laid[..., :3], laid[..., 3] = rgb(PLAIN) * OPEN_WALL, 1.0
        for name in ("steps", "door", "west", "east"):
            west, low, (across_, up_to) = PIECES[name]
            x, y = west - CANVAS[0], high + CANVAS[1] - low - up_to
            piece, under = self.piece(name)[0], laid[y : y + up_to, x : x + across_]
            alpha = piece[..., 3:]
            under[..., :3] = piece[..., :3] * alpha + under[..., :3] * (1.0 - alpha)
        x, y = -CANVAS[0] + 1, high + CANVAS[1]
        here = slice(y - ROWS - 80, y), slice(x, x + WIDE - 2)
        off = np.abs(laid[here][..., :3] - whole[here][..., :3]).max(axis=2)
        off[79:82] = 0.0
        return int((off > 0.1).sum()), round(float(off.max()) * 255)

    def piece(self, name):
        """One piece at the game's size and eight times finer."""
        west, foot, (wide, high) = PIECES[name]
        x, y = (west - CANVAS[0]) * FINE, (CANVAS[2][1] + CANVAS[1] - foot - high) * FINE
        fine = self.made[name][y : y + high * FINE, x : x + wide * FINE]
        return smaller(fine), fine


def halved(fine):
    """A fine picture at half its size."""
    high, wide = (n // 2 for n in fine.shape[:2])
    return fine[: 2 * high, : 2 * wide].reshape(high, 2, wide, 2, 4).mean(axis=(1, 3))


def foot(name):
    """Where a piece's ground point is on its picture: the west end of the house, or of the door's bay, on the edge of the
    sidewalk, and for the door on the foot of the wall."""
    west, low, (_wide, high) = PIECES[name]
    return [{"east": EAST, "west": 0}.get(name, WEST) - west, high + low - (ROWS if name == "door" else 0)]


def fallen(sides, garden, scratch):
    """The shadow the gardens throw on the sidewalk before and beside them, as outlines in pixels from the ground point of
    the western one. It falls west and south by half the height, as everyone's does."""
    scene, made = built(sides, garden), Scene()
    for (thing, color, smooth, kind), what in scene.parts.items():
        if scene.of[thing] in ("west", "east") and scene.roles[thing] != "house" and kind != "ground":
            made.parts[(thing, color, smooth, kind)] = what
    made.lines = scene.lines
    return shadow(made, scratch)
