"""The trees: three kinds of street tree, the one of five meters, the parks' and the woods', with the pit, its iron grate
and the guard round a young trunk. The middle of a trunk's foot is at (0, 0, 0)."""

import math
import random

from drawing import C, S, blend
from stand import flat

TAU = math.tau
BARK, BARK_LIGHT, BARK_DARK = "7a5f49", "917358", "5c4636"
IRON, IRON_LIGHT, IRON_DARK = "474b4b", "666b69", "363839"
# The leaves' colors, from those in the shade to those in the light.
LINDEN = ("42603a", "527343", "64894f", "7d9f60")
ACACIA = ("566c36", "6d8841", "87a04f", "a3b867")
BIRCH = ("50703f", "66884a", "7f9e57", "9bb56e")
MAPLE = ("4a6431", "5e7d3c", "75944a", "8fab5d")
OAK = ("3f5d35", "4c6e3c", "5a7d44", "698c4d")
BEECH = ("2f4d35", "3c6140", "4d744b", "628958")
NEEDLES = ("233d33", "2f5040", "3e634e", "55795d")


def tuft(chance, at, out, size):
    """A leaf or a spray of them: a small four-sided plate that faces `out`, its middle raised a little."""
    ox, oy, oz = out
    long = math.sqrt(ox * ox + oy * oy + oz * oz) or 1.0
    ox, oy, oz = ox / long, oy / long, oz / long
    ax, ay = (-oy, ox) if abs(oz) < 0.95 else (1.0, 0.0)
    flat_long = math.hypot(ax, ay)
    a = (ax / flat_long, ay / flat_long, 0.0)
    b = (oy * a[2] - oz * a[1], oz * a[0] - ox * a[2], ox * a[1] - oy * a[0])
    turn = chance.uniform(0, TAU)
    c, s = math.cos(turn), math.sin(turn)
    points = []
    for k, (p, q) in enumerate(((1.0, 0.0), (0.0, 0.62), (-1.0, 0.0), (0.0, -0.62), (0.0, 0.0))):
        u, v, w = (p * c - q * s) * size, (p * s + q * c) * size, size * (0.34 if k == 4 else 0.0)
        points.append(tuple(at[i] + a[i] * u + b[i] * v + (ox, oy, oz)[i] * w for i in range(3)))
    return points


def clump(scene, chance, at, radii, colors, leaf=2.6, thick=1.0, seam=1.2):
    """A bough's leaves: a dark heart, and over it leaves that face outward, the ones on top lighter."""
    scene.thing(4, seam)
    scene.ball(at, tuple(r * 0.93 for r in radii), colors[0], around=18, down=12)
    n = int(thick * 10.5 * (radii[0] * radii[1] + radii[0] * radii[2] + radii[1] * radii[2]) / (leaf * leaf) / 3)
    groups, deep = {}, blend(colors[0], colors[1], 0.35)
    for k in range(n):
        high = 1.0 - 2.0 * (k + 0.5) / n
        turn = k * 2.39996 + chance.uniform(-0.25, 0.25)
        r = math.sqrt(1 - high * high)
        if high < -0.75:
            continue
        out = (r * math.cos(turn), r * math.sin(turn), high)
        share = high * 0.5 + 0.5 - out[1] * 0.10 - out[0] * 0.06 + chance.uniform(-0.10, 0.10)
        tone = deep if share < 0.36 else colors[1] if share < 0.60 else colors[2] if share < 0.88 else colors[3]
        points, faces = groups.setdefault(tone, ([], []))
        far = chance.uniform(0.93, 1.03)
        spot = tuple(at[i] + out[i] * radii[i] * far for i in range(3))
        first = len(points)
        points += tuft(chance, spot, tuple(out[i] / radii[i] for i in range(3)), leaf * chance.uniform(0.85, 1.2))
        faces += [(first + i, first + (i + 1) % 4, first + 4) for i in range(4)]
    for tone, (points, faces) in groups.items():
        scene.add(points, faces, tone)


def limb(scene, a, b, thick, thin, color=BARK, sag=0.0, steps=5):
    """A branch from one point to another, thinner toward its end, bowed by `sag`."""
    path = [tuple(p + (q - p) * t for p, q in zip(a, b, strict=True)) for t in (k / steps for k in range(steps + 1))]
    path = [
        (x, y, z + sag * 4 * t * (1 - t))
        for (x, y, z), t in zip(path, (k / steps for k in range(steps + 1)), strict=True)
    ]
    scene.tube(path, [thick + (thin - thick) * k / steps for k in range(steps + 1)], color, 9)


def trunk(scene, high, foot, top, colors=(BARK, BARK_LIGHT, BARK_DARK), seed=2, lean=0.0, flare=1.7):
    """A trunk with roots that run out at its foot and ridges in its bark."""
    chance = random.Random(seed)
    scene.thing(5, 2)
    steps, sides = 9, 16
    points = []
    for k in range(steps + 1):
        t = k / steps
        r = foot + (top - foot) * t
        for i in range(sides):
            a = TAU * i / sides
            out = r * (1 + (flare - 1) * max(0.0, 1 - t * steps / 1.6) * (0.75 + 0.45 * math.cos(5 * a + 0.6)))
            points.append((lean * t * t + out * math.cos(a), out * math.sin(a), high * t))
    scene._skin(points, steps + 1, sides, colors[0], True, "solid", [steps])
    scene.thing(0, 0)
    for _ in range(int(high * foot / 14)):
        a, low = chance.uniform(-TAU / 2, 0), chance.uniform(0.05, 0.85)
        t2 = min(low + chance.uniform(3.0, 7.0) / high, 0.98)
        path = []
        for t in (low, (low + t2) / 2, t2):
            r = (foot + (top - foot) * t) * 1.0
            path.append((lean * t * t + r * math.cos(a), r * math.sin(a), high * t))
        scene.tube(path, 0.32, colors[1] if chance.random() < 0.45 else colors[2], 5)


def shaded(colors, high):
    """The colors of a bough `high` in its crown, from -1 to 1: the low ones hang in the shade of the rest."""
    if high > 0.3:
        return tuple(blend(c, "c3cf8c", min((high - 0.3) * 0.28, 0.16)) for c in colors)
    return tuple(blend(c, "26382c", min((0.3 - high) * 0.45, 0.36)) for c in colors)


def crown(scene, middle, size, colors, seed, rings, leaf=2.6, thick=1.0):
    """Boughs round `middle`, filling an egg of the half sizes `size`. `rings` are (how many, how far out as a share, how
    high as a share of the half height, how large as a share), from the lowest up."""
    chance = random.Random(seed)
    spots = []
    for n, (count, out, high, large) in enumerate(rings):
        for k in range(count):
            a = TAU * (k + 0.5 * (n % 2)) / count + chance.uniform(-0.18, 0.18)
            grow = large * chance.uniform(0.92, 1.08)
            at = (middle[0] + math.cos(a) * out * size[0], middle[1] + math.sin(a) * out * size[1],
                  middle[2] + (high + chance.uniform(-0.06, 0.06)) * size[2])  # fmt: skip
            spots.append((at, (size[0] * grow, size[1] * grow, size[2] * grow * 1.12)))
    for at, radii in sorted(spots, key=lambda s: -s[0][1]):
        clump(scene, chance, at, radii, shaded(colors, (at[2] - middle[2]) / size[2]), leaf, thick)


def heads(chance, tips, box, small=(3, 5), squat=0.85, hang=0.0):
    """The leaves at the ends of a tree's limbs: round each tip (x, y, z, how large) one heap and some smaller ones beside
    it, so that the crown is uneven. All of them are then moved so that the crown is `box` in the picture: half its width,
    its lowest row and its highest. `squat` is how high a heap is for its width, `hang` how far the small ones hang."""
    made = []
    for x, y, z, r in tips:
        made.append([x, y, z, r, r * 0.8, r * squat])
        turn, count = chance.uniform(0, TAU), chance.randint(*small)
        for k in range(count):
            a, share = turn + TAU * k / count + chance.uniform(-0.4, 0.4), chance.uniform(0.42, 0.72)
            far, up = r * chance.uniform(0.75, 1.05), chance.uniform(-0.45, 0.6) - hang * chance.random()
            made.append([x + far * math.cos(a), y + far * 0.75 * math.sin(a), z + r * squat * up,
                         r * share, r * share * 0.85, r * share * squat])  # fmt: skip
    half, low, high = box
    west, east = min(m[0] - m[3] for m in made), max(m[0] + m[3] for m in made)
    for _ in range(3):  # the heights move with the depths, so this closes in on the box
        reach = [math.hypot(m[4] * S, m[5] * C) for m in made]
        rows = [m[1] * S + m[2] * C for m in made]
        under, over = (min(r - q for r, q in zip(rows, reach, strict=True)),
                       max(r + q for r, q in zip(rows, reach, strict=True)))  # fmt: skip
        for m, r in zip(made, rows, strict=True):
            m[2] += (low + (r - under) * (high - low) / (over - under) - r) / C
    for m in made:
        m[0] = (m[0] - west) * 2 * half / (east - west) - half
    return made


def glimpses(made, spots):
    """Moves the heaps that cover a spot of the trunk, each (x, row of the picture), to the far side of it, where they stay
    in the same place of the picture: there the bark shows among the leaves."""
    for x, row in spots:
        for m in made:
            east, up = (x - m[0]) / m[3], (row - m[1] * S - m[2] * C) / math.hypot(m[4] * S, m[5] * C)
            if m[1] < m[4] + 1.5 and east * east + up * up < 1.15:
                far = m[4] + 1.5 - m[1]
                m[1] += far
                m[2] -= far * S / C


def leaves(scene, chance, made, colors, leaf=2.2, thick=1.0, seam=0.9):
    """The heaps of a crown: those on top and toward the sun in the light, those under them in the shade."""
    low, high = min(m[2] for m in made), max(m[2] for m in made)
    for x, y, z, a, b, c in sorted(made, key=lambda m: -m[1]):
        up = 2 * (z - low) / (high - low) - 1 + chance.uniform(-0.22, 0.22) - y * 0.008
        clump(scene, chance, (x, y, z), (a, b, c), shaded(colors, up), leaf, thick, seam)


def limbs(scene, fork, made, count, thick, color, bend=0.35, thin=0.35):
    """The limbs from a fork to the first `count` of the large heaps `made` lists, each rising first and then leaning
    out, with a branch off it."""
    scene.thing(4, 0)
    large = sorted(made, key=lambda m: -m[3])[:count]
    for n, (x, y, z, *_r) in enumerate(large):
        a = fork[0], fork[1], fork[2] + (n % 3) * 2.5 - 2.5
        path = []
        for k in range(8):
            t = k / 7
            out, up = t ** (1 + bend), t ** (1 - bend * 0.4)
            path.append((a[0] + (x - a[0]) * out, a[1] + (y - a[1]) * out, a[2] + (z - a[2]) * up))
        scene.tube(path, [thick * (1 - t / 7) + thin * t / 7 for t in range(8)], color, 9)


def guard(scene, r=5.9, high=25.0):
    """The guard round a young trunk: flat iron bars in a round between a hoop at the foot and one at the top."""
    for k in range(8):
        a = TAU * (k + 0.5) / 8
        c, s = math.cos(a), math.sin(a)
        scene.thing(0.8, 0)
        scene.tube([(r * c, r * s, 0.0), (r * c, r * s, high)], 0.5, IRON if s < 0 else IRON_DARK, 6)
    for z, thick in ((2.2, 0.5), (high - 6.0, 0.5), (high, 0.75)):
        scene.thing(1.2, 0)
        ring = [(r * 1.04 * math.cos(TAU * k / 28), r * 1.04 * math.sin(TAU * k / 28), z) for k in range(29)]
        scene.tube(ring, thick, IRON_LIGHT, 6)


def stakes(scene, high=44.0):
    """Two stakes of wood that hold a newly planted tree, with a strap round its trunk."""
    for sx in (-1, 1):
        scene.thing(3, 1)
        scene.tube([(sx * 8.5, 1.0, 0.0), (sx * 8.5, 1.0, high)], 1.25, "a98a62", 9)
        scene.turned((sx * 8.5, 1.0, high), [(1.25, 0.0), (0.7, 1.0)], "c2a67b", 9)
    for sx in (-1, 1):
        scene.thing(1, 0)
        scene.tube(
            [(sx * 8.5, 0.6, high - 4.5), (sx * 4.0, -1.0, high - 5.2), (0.0, -2.1, high - 4.8)], 0.75, "4f4a42", 6
        )


def street_linden(scene, large=True):
    """The dense one: a trunk that parts inside the crown, and round its limbs one broad uneven head of leaves."""
    flat(scene)
    chance = random.Random(21 if large else 11)
    if large:
        trunk(scene, 66, 3.7, 2.7, seed=13, flare=1.9)
        tips, box, count = LINDEN_LARGE, (33.5, 52.0, 99.0), 5
    else:
        trunk(scene, 62, 3.2, 2.4, seed=3, flare=2.0)
        tips, box, count = LINDEN_LESS, (27.0, 49.5, 85.0), 4
    made = heads(chance, tips, box, (4, 6) if large else (3, 5))
    limbs(scene, (0, 0, 61 if large else 57), made, count, 1.9 if large else 1.6, BARK)
    leaves(scene, chance, made, LINDEN, 2.3 if large else 2.1)
    guard(scene, 6.5 if large else 6.1, 28 if large else 26)


# Where the ends of the limbs are: (x, y, z, how large the heap of leaves is). Those with the lowest y are toward the
# player, and hide where the trunk parts.
LINDEN_LARGE = ((-22, 3, 80, 9.5), (22, 1, 83, 9.5), (-17, 8, 97, 10.5), (16, 8, 101, 10.5), (-5, 8, 109, 10),
                (8, 7, 112, 8.5), (-13, -11, 83, 9.0), (13, -13, 85, 9.0), (-6, -6, 99, 9.0), (9, -6, 97, 9.0),
                (-23, 5, 91, 7), (23, 3, 95, 7), (0, -15, 79, 8.0))  # fmt: skip
LINDEN_LESS = ((-17, 2, 78, 9), (17, 0, 79, 9), (-8, 7, 91, 9.5), (9, 6, 93, 9), (-8, -9, 79, 8), (8, -10, 80, 8),
               (0, -3, 87, 8.5))  # fmt: skip


def street_acacia(scene, large=True):
    """The airy one: a leaning trunk that forks low, long limbs, and flat sprays of fine leaves with sky between them."""
    flat(scene)
    bark = ("735c48", "927a60", "54422f")
    chance = random.Random(8)
    if large:
        trunk(scene, 58, 3.3, 2.3, bark, seed=5, lean=2.5, flare=1.9)
        tips, box, count, fork = ACACIA_LARGE, (34.0, 51.0, 100.0), 6, (2.5, 0, 55)
    else:
        trunk(scene, 54, 2.9, 2.0, bark, seed=5, lean=2.0, flare=2.0)
        tips, box, count, fork = ACACIA_LESS, (27.5, 49.0, 86.0), 5, (2.0, 0, 51)
    made = heads(chance, tips, box, (5, 7) if large else (4, 6), 0.5)
    limbs(scene, fork, made, count, 1.4 if large else 1.2, bark[0], 0.45)
    leaves(scene, chance, made, ACACIA, 1.9 if large else 1.7, 0.95, 0.6)
    guard(scene, 6.3 if large else 6.0, 27 if large else 26)


ACACIA_LARGE = ((-24, 2, 80, 10), (24, 3, 85, 10), (-13, 8, 96, 10.5), (13, 7, 101, 10.5), (-2, 5, 112, 9),
                (9, -12, 82, 9), (-10, -11, 84, 9), (0, -3, 94, 9), (-24, 5, 94, 7), (22, 4, 99, 7),
                (0, -14, 74, 7), (-11, -14, 78, 6.5), (11, -13, 78, 6.5))  # fmt: skip
ACACIA_LESS = ((-19, 1, 76, 8.5), (19, 2, 78, 8.5), (-9, 7, 89, 9), (9, 6, 93, 8.5), (7, -9, 77, 7.5),
               (-8, -9, 78, 7.5), (0, 0, 86, 7.5))  # fmt: skip


def young_bark(scene, high, foot, top, lean=0.0):
    """The upper half of a birch's trunk, whiter than the old bark below, so that it still reads as white in the shade of
    the leaves."""
    scene.thing(5, 0)
    path, thick = [], []
    for k in range(9):
        t = 0.55 + 0.45 * k / 8
        path.append((lean * t * t, 0.0, high * t))
        thick.append(foot + (top - foot) * t + 0.12)
    scene.tube(path, thick, "fbf7ec", 12)


def street_birch(scene, large=True):
    """The light one: a white trunk that runs up inside a loose crown and shows through it here and there, leaves that
    hang on all sides of it, held by two stakes since it is the youngest."""
    flat(scene)
    white = ("d3cdbf", "e0dacd", "4a4642")
    chance = random.Random(4)
    high, foot = (112, 2.8) if large else (94, 2.4)
    trunk(scene, high, foot, 1.4, white, seed=9, flare=1.8)
    marks(scene, chance, 20 if large else 18, high * 0.56, 0.0, foot, 1.4, high)
    young_bark(scene, high, foot, 1.4)
    tips, box = (BIRCH_LARGE, (27.0, 50.0, 101.0)) if large else (BIRCH_LESS, (23.0, 48.0, 87.0))
    made = heads(chance, tips, box, (6, 8), 1.2, 0.9)
    glimpses(made, ((0, 59), (0, 63), (0, 78), (0, 82)) if large else ((0, 63), (0, 66)))
    for n, z in enumerate((62, 68, 75, 82) if large else (56, 61, 66, 71)):
        limbs(scene, (0, 0, z), sorted(made, key=lambda m: -m[3])[n : n + 1], 1, 0.9, "b3ab9c", 0.3)
    leaves(scene, chance, made, BIRCH, 1.8 if large else 1.7, 0.9, 0.4)
    stakes(scene)


BIRCH_LARGE = ((-16, 1, 76, 6.0), (16, 2, 79, 6.0), (-13, 4, 90, 6.5), (13, 4, 93, 6.2), (-6, 5, 103, 6.5),
               (7, 5, 106, 6.0), (0, 1, 116, 5.4), (-6, -9, 80, 6.0), (7, -10, 83, 6.0), (-3, -8, 94, 6.2),
               (6, -6, 99, 5.6), (0, -5, 107, 5.0))  # fmt: skip
BIRCH_LESS = ((-13, 1, 70, 5.4), (13, 2, 72, 5.4), (-9, 4, 82, 5.8), (9, 4, 84, 5.6), (0, 2, 95, 5.4),
              (-5, -8, 73, 5.4), (6, -9, 75, 5.4), (-2, -6, 85, 5.6), (4, -4, 91, 4.8))  # fmt: skip


def marks(scene, chance, count, high, lean, foot, top, whole):
    """The dark bands of a birch's bark, up to `high` on a trunk `whole` high."""
    scene.thing(0, 0)
    for _ in range(count):
        z, a, long = chance.uniform(4, high), chance.uniform(-2.6, -0.5), chance.uniform(0.25, 0.6)
        t = z / whole
        r, x = foot + (top - foot) * t + 0.05, lean * t * t
        scene.tube([(x + r * math.cos(a + u), r * math.sin(a + u), z) for u in (-long, 0.0, long)], 0.42, "4a4642", 5)


def park_oak(scene):
    """The broad old one of the parks: a thick trunk that parts low, boughs in heavy heaps."""
    flat(scene)
    trunk(scene, 62, 6.2, 4.4, ("6d5644", "846a53", "4f3d30"), seed=21, flare=1.8)
    scene.thing(4, 1)
    for x, y, z in ((-27, 0, 74), (26, -4, 76), (-10, -10, 82), (12, 8, 88)):
        limb(scene, (0, 0, 50), (x, y, z), 3.0, 1.2, "6d5644", -4)
    crown(scene, (0, 0, 92), (43, 30, 29), OAK, 33,
          ((9, 0.72, -0.44, 0.27), (10, 0.72, 0.02, 0.30), (7, 0.48, 0.42, 0.32), (1, 0.0, 0.64, 0.34)), 3.1)  # fmt: skip


def park_maple(scene):
    """The upright one of the parks: strong limbs that climb from a low fork, and a high uneven dome on them."""
    flat(scene)
    chance = random.Random(41)
    trunk(scene, 44, 5.0, 3.8, ("6f5a48", "8a7159", "514033"), seed=24, flare=1.9)
    made = heads(chance, ((-17, 2, 64, 9.0), (17, 0, 67, 9.0), (-15, 6, 80, 9.5), (15, 5, 83, 9.0), (-6, 6, 95, 9.5),
                          (6, 4, 98, 9.0), (-8, -9, 75, 8.0), (8, -10, 79, 8.0), (0, -2, 88, 9.0), (-4, -13, 64, 7.5),
                          (7, -12, 66, 7.0)), (26.0, 36.5, 86.5), (4, 6))  # fmt: skip
    limbs(scene, (0, 0, 41), made, 5, 2.6, "6f5a48", 0.25)
    leaves(scene, chance, made, MAPLE, 2.4)


def park_birch(scene):
    """The light one of the parks: the birch grown up, three white trunks from one foot, its leaves hanging in veils."""
    flat(scene)
    white = ("d3cdbf", "e0dacd", "4a4642")
    chance = random.Random(14)
    for lean, high, seed in ((-13, 78, 3), (12, 80, 4), (1, 104, 5)):
        trunk(scene, high, 2.7, 1.2, white, seed=seed, lean=lean, flare=1.6)
        marks(scene, chance, 9, 56, lean, 2.7, 1.2, high)
        young_bark(scene, high, 2.7, 1.2, lean)
    made = heads(chance, ((-19, 1, 70, 6.0), (19, 1, 73, 6.0), (-17, 4, 83, 6.2), (16, 4, 87, 6.0), (-8, 6, 94, 6.5),
                          (8, 6, 97, 6.2), (0, 3, 107, 5.6), (-2, 7, 84, 6.5), (-12, -8, 74, 5.6), (11, -9, 77, 5.6),
                          (-2, -11, 72, 5.6), (-7, -8, 88, 6.0), (6, -8, 91, 6.0), (0, -5, 99, 5.8), (2, -10, 82, 5.0),
                          (-9, -11, 64, 5.4), (10, -11, 65, 5.4), (-6, -14, 59, 5.6), (7, -14, 60, 5.6)),
                 (25.5, 32.0, 88.0), (7, 9), 1.25, 0.9)  # fmt: skip
    glimpses(made, ((0.3, 49), (0.3, 53), (0.6, 70), (0.7, 74)))
    leaves(scene, chance, made, BIRCH, 1.7, 0.9, 0.4)


def wood_pine(scene):
    """The needle tree of the woods: boughs of uneven length in loose rounds, each a feather that hangs and lifts again at
    its tip, the trunk to be seen under the lowest."""
    flat(scene)
    trunk(scene, 118, 4.6, 0.6, ("66503f", "7d644f", "49382c"), seed=31, flare=1.6)
    chance = random.Random(37)
    rounds = 12
    for n in range(rounds):
        t = n / (rounds - 1)
        z, reach = 23 + 93 * t**0.94, 26 * (1 - t) ** 0.8 + 2.4
        count = max(5, round(6 + 8 * (1 - t)))
        turn = n * 2.4
        for k in range(count):
            a = turn + TAU * k / count + chance.uniform(-0.22, 0.22)
            long = reach * chance.uniform(0.80, 1.03)
            feather(scene, chance, a, long, z + chance.uniform(-2.2, 2.2), t)
    scene.thing(3, 0.5)
    scene.turned((0, 0, 114), [(1.3, 0.0), (0.9, 3.0), (0.1, 7.5)], NEEDLES[2], 8)


def feather(scene, chance, a, long, z, height):
    """A bough of a fir: from its spine twigs of needles run out and forward, the outer ones in the light."""
    scene.thing(3, 0.7)
    c, s = math.cos(a), math.sin(a)
    put = lambda x, y, h: (x * c - y * s, x * s + y * c, h)  # noqa: E731
    drop = long * (0.58 - 0.22 * height)
    spine = lambda t: z + 5.0 - drop * t + 3.2 * max(0.0, t - 0.65) ** 1.5 * long / 12  # noqa: E731
    steps = max(4, round(long / 3.2))
    groups, tone = {}, chance.choice((0, 0, 1))
    for k in range(1, steps + 1):
        t = k / steps
        x, wide = long * t, long * 0.30 * math.sin(math.pi * min(0.18 + 0.74 * t, 1.0)) + 1.2
        for side in (-1, 1):
            far = wide * chance.uniform(0.8, 1.15)
            tip = put(x + far * 0.62, side * far * 0.72, spine(t) - far * 0.30 + chance.uniform(-0.4, 0.4))
            near, next_ = put(x - 2.3, 0.0, spine(t) + 0.5), put(x + 1.5, 0.0, spine(t) + 0.5)
            middle = put(x + far * 0.10, side * far * 0.52, spine(t) - far * 0.10)
            front = put(x + far * 0.58, side * far * 0.28, spine(t) - far * 0.08)
            shade = NEEDLES[min(3, (1 if t < 0.45 else 2) + (tone and t > 0.3) + (k == steps))]
            points, faces = groups.setdefault(shade, ([], []))
            first = len(points)
            points += [near, middle, tip, front, next_]
            faces.append(tuple(first + i for i in ((4, 3, 2, 1, 0) if side > 0 else (0, 1, 2, 3, 4))))
            dark, under = groups.setdefault(NEEDLES[0], ([], []))
            first = len(dark)
            dark += [(p, q, h - 1.1) for p, q, h in (near, middle, tip, front, next_)]
            under.append(tuple(first + i for i in range(5)))
    for shade, (points, faces) in groups.items():
        scene.add(points, faces, shade)


def wood_beech(scene):
    """The leaf tree of the woods: a smooth gray trunk that parts high into steep limbs, dark leaves in level sweeps."""
    flat(scene)
    chance = random.Random(61)
    trunk(scene, 62, 5.2, 3.4, ("7d776c", "938d80", "5e594f"), seed=37, lean=-2, flare=1.9)
    made = heads(chance, ((-20, 2, 83, 10), (20, 1, 88, 10), (-14, 7, 97, 11), (14, 7, 103, 10.5), (-2, 5, 115, 10.5),
                          (-9, -9, 91, 8.5), (9, -10, 96, 8.5), (0, -2, 105, 9.0), (-19, 4, 106, 6.5), (-9, -14, 82, 8.5),
                          (9, -14, 83, 8.0), (0, -16, 81, 8.0), (19, 4, 103, 6.5), (-3, -8, 100, 7.5)),
                 (29.5, 49.0, 104.5), (4, 6), 0.75)  # fmt: skip
    limbs(scene, (-2, 0, 59), made, 5, 2.4, "7d776c", 0.15)
    leaves(scene, chance, made, BEECH, 2.4)


def bush(scene):
    """The low growth between the trees of the woods: twigs from one foot, and loose uneven heaps of leaves on them."""
    flat(scene)
    chance = random.Random(71)
    made = heads(chance, ((-10, 3, 9, 6.5), (9, 4, 11, 7.0), (0, 1, 13, 7.0), (-5, -5, 7, 4.5), (7, -5, 6, 4.8)),
                 (20.0, -3.0, 18.5), (4, 6), 0.9)  # fmt: skip
    scene.thing(3, 1)
    for x, y, z in ((-9, -4, 10), (-3, -6, 9), (4, -6, 10), (10, -4, 9)):
        limb(scene, (x * 0.3, -3.0, 0), (x, y, z), 0.8, 0.4, "66503f")
    leaves(scene, chance, made, BEECH, 2.0, 1.0, 0.8)


def pit(scene, broken=False):
    """The ground a street tree stands in: earth in a rim of stone, under a cast grate in two halves with a hole for the
    trunk. `broken` is what a fallen tree leaves: the earth torn up, the grate pushed aside and no trunk."""
    flat(scene, hole=(-14.0, 14.0, -16.0, 16.0))
    chance = random.Random(6)
    w, d = 14.0, 11.0 / S
    scene.thing(0, 1)
    scene.box((-w, -d, -3.0), (w, d, -1.6), "55443a")
    for _ in range(40):
        x, y = chance.uniform(-w + 1, w - 2), chance.uniform(-d + 1, d - 2)
        scene.ball((x, y, -1.5), (1.0, 1.0, 0.5), chance.choice(("66523f", "473931", "725d48")), around=7, down=5)
    for x0, x1, y0, y1 in ((-w, w, -d, -d + 2), (-w, w, d - 2, d), (-w, -w + 1.4, -d, d), (w - 1.4, w, -d, d)):
        scene.thing(1.2, 1)
        scene.box((x0, y0, -3.0), (x1, y1, 0.35), "9d917e", 0.25)
    if broken:
        heap(scene, chance)
        return
    for half in (-1, 1):
        scene.thing(1.5, 1)
        x0, x1 = (-12.2, -0.4) if half < 0 else (0.4, 12.2)
        for a, b, c, e in (
            (x0, x1, -14.6, -13.2),
            (x0, x1, 13.2, 14.6),
            (x0, x0 + 1.2, -14.6, 14.6),
            (x1 - 1.2, x1, -14.6, 14.6),
        ):
            scene.box((a, c, -0.6), (b, e, 0.5), IRON_LIGHT, 0.2)
        for k in range(9):
            y = -11.2 + 2.8 * k
            near = math.sqrt(max(0.0, 36.0 - y * y))
            a, b = (x0, -near) if half < 0 else (near, x1)
            if b - a > 1.5:
                scene.box((a, y - 0.62, -0.6), (b, y + 0.62, 0.35), IRON_LIGHT, 0.15)
        ring = [
            (6.2 * math.cos(a), 6.2 * math.sin(a), 0.1)
            for a in (math.pi / 2 + half * -1 * math.pi * k / 14 for k in range(15))
        ]
        scene.tube(ring, 0.8, IRON_LIGHT, 6)


def heap(scene, chance):
    """The torn earth round the hole a trunk and its roots came out of."""
    scene.thing(1.5, 1)
    scene.turned((1, 1, -1.6), [(8.5, 0.0), (7.0, 1.6), (5.2, 1.2), (4.6, 0.2)], "66523f", 18)
    scene.thing(0, 0)
    scene.turned((1, 1, -1.4), [(5.2, 0.0), (5.2, 0.25)], "2f2622", 18)
    for k in range(17):
        a, r = TAU * k / 17 + chance.uniform(-0.1, 0.1), chance.uniform(6.6, 10.0)
        scene.ball(
            (1 + r * math.cos(a), 1 + r * math.sin(a), -0.6),
            (1.5, 1.5, 1.1),
            chance.choice(("725d48", "5a493c", "66523f")),
            around=8,
            down=6,
        )
    for a, long in ((0.5, 8.5), (2.3, 9.0), (3.9, 7.5), (5.2, 9.5)):
        c, s = math.cos(a), math.sin(a)
        scene.tube(
            [(1 + 4 * c, 1 + 4 * s, -0.9), (1 + 6.5 * c, 1 + 6.5 * s, 1.0), (1 + long * c, 1 + long * s, 0.3)],
            [0.8, 0.6, 0.25],
            "8a6a4c",
            6,
        )


THINGS = {
    "street_linden": street_linden,
    "street_acacia": street_acacia,
    "street_birch": street_birch,
    "less_linden": lambda s: street_linden(s, False),
    "less_acacia": lambda s: street_acacia(s, False),
    "less_birch": lambda s: street_birch(s, False),
    "park_oak": park_oak,
    "park_maple": park_maple,
    "park_birch": park_birch,
    "wood_pine": wood_pine,
    "wood_beech": wood_beech,
    "bush": bush,
}
FLAT = {"pit": pit, "pit_torn": lambda s: pit(s, True)}
assert C > S
