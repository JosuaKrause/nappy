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
LINDEN = ("4d683d", "5c7a47", "69874f", "7b985b")
ACACIA = ("637a42", "748e49", "859c55", "99ac64")
BIRCH = ("5a7848", "6c8c52", "7f9d5f", "95ae70")
OAK = ("3f5d35", "4c6e3c", "5a7d44", "698c4d")
BEECH = ("34513a", "3f6040", "4b6e48", "597d51")
NEEDLES = ("2c4a3c", "365646", "416450", "4f735b")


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


def street_linden(scene):
    """The round one, dense, a full head on a straight trunk inside its guard."""
    flat(scene)
    trunk(scene, 70, 2.5, 1.7, seed=3)
    scene.thing(3, 1)
    for sx, up in ((-1, 9), (1, 11), (-0.35, 14)):
        limb(scene, (0, 0, 58), (sx * 13, -2, 62 + up), 1.1, 0.6)
    crown(scene, (0, 0, 76.6), (21.5, 15.0, 10.6), LINDEN, 11,
          ((7, 0.66, -0.30, 0.36), (6, 0.52, 0.22, 0.42), (1, 0.0, 0.46, 0.50)), 2.2)  # fmt: skip
    guard(scene)


def street_acacia(scene):
    """The broad flat one: boughs in two tiers with the sky between them, on a trunk that forks low in its crown."""
    flat(scene)
    trunk(scene, 60, 2.3, 1.7, ("806a55", "97806a", "62503f"), seed=5, lean=1.5)
    scene.thing(3, 1)
    for x, y, z in ((-13, 1, 76), (14, 2, 77), (3, 5, 82)):
        limb(scene, (1.5, 0, 58), (x, y, z), 0.95, 0.45, "806a55", 1.5)
    chance = random.Random(8)
    for at, radii in (((8, 6, 81), (10.5, 6, 4.4)), ((-11, 5, 79.0), (10.5, 6.5, 4.2)), ((15.5, 0, 75.5), (6.6, 5.5, 3.6)),
                      ((-2, -1, 84), (10.5, 6, 4.2)), ((-15.2, -3, 73.5), (6.8, 5.4, 3.6)), ((8, -6, 73.5), (9.0, 5.4, 3.8)),
                      ((-4.5, -8, 74.6), (8.4, 5.0, 3.8))):  # fmt: skip
        clump(scene, chance, at, radii, ACACIA, 1.9)
    guard(scene)


def street_birch(scene):
    """The light one: a white trunk with dark marks, a narrow loose crown, held by two stakes since it is the youngest."""
    flat(scene)
    white = ("d3cdbf", "e0dacd", "4a4642")
    trunk(scene, 84, 1.9, 0.9, white, seed=9, flare=1.35)
    chance = random.Random(4)
    scene.thing(0, 0)
    for _ in range(15):
        z, a = chance.uniform(4, 62), chance.uniform(-2.6, -0.5)
        r = 1.95 - z / 84
        scene.tube([(r * math.cos(a + t), r * math.sin(a + t), z) for t in (-0.45, 0.0, 0.45)], 0.42, "4a4642", 5)
    scene.thing(2, 1)
    for x, y, z in ((-11, 0, 68), (10, -3, 70), (-6, -4, 77), (8, 3, 80), (-2, 2, 84)):
        limb(scene, (0, 0, z - 13), (x, y, z), 0.75, 0.35, "8b8276", 1.0)
    for at, radii in (((8.5, 5, 78), (7.5, 5.5, 5.0)), ((-8, 5, 76.5), (7.5, 5.5, 5.0)), ((0, 3, 85.5), (7.0, 5, 4.8)),
                      ((14, -1, 71.5), (6.2, 5, 4.4)), ((-14.4, -1, 70.4), (6.2, 5, 4.4)), ((1.5, -5, 76), (8.4, 5, 5.2)),
                      ((7, -7, 69), (6.0, 4.4, 3.8)), ((-6.4, -7, 69.4), (6.6, 4.4, 4.0))):  # fmt: skip
        clump(scene, chance, at, radii, BIRCH, 1.9, 0.9)
    stakes(scene)


def tall_linden(scene):
    """The street tree of five meters, its crown three meters across."""
    flat(scene)
    trunk(scene, 92, 3.6, 2.4, seed=13)
    scene.thing(3, 1)
    for sx, up in ((-1, 14), (1, 18), (-0.4, 24), (0.5, 26)):
        limb(scene, (0, 0, 60), (sx * 22, -3, 64 + up), 1.7, 0.8)
    crown(scene, (0, 0, 93.0), (36.5, 24.0, 22.5), LINDEN, 21,
          ((9, 0.70, -0.40, 0.29), (9, 0.68, 0.08, 0.32), (6, 0.44, 0.48, 0.35), (1, 0.0, 0.66, 0.36)), 2.7)  # fmt: skip
    guard(scene, 6.9, 29)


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
    """The upright one of the parks, its crown an egg on its end, a shade lighter."""
    flat(scene)
    trunk(scene, 60, 4.0, 2.8, seed=24)
    scene.thing(4, 1)
    for x, y, z in ((-15, 0, 62), (15, -4, 64), (-5, -7, 70)):
        limb(scene, (0, 0, 42), (x, y, z), 2.0, 0.9)
    crown(scene, (0, 0, 80), (28, 21, 31), LINDEN, 41,
          ((7, 0.62, -0.50, 0.31), (8, 0.66, -0.08, 0.33), (6, 0.52, 0.34, 0.33), (1, 0.0, 0.66, 0.36)), 2.8)  # fmt: skip


def park_birch(scene):
    """The young light one of the parks: the birch grown up, with three trunks from one foot."""
    flat(scene)
    white = ("d3cdbf", "e0dacd", "4a4642")
    chance = random.Random(14)
    for lean, high, seed in ((-21, 80, 3), (19, 84, 4), (1, 94, 5)):
        trunk(scene, high, 2.3, 0.9, white, seed=seed, lean=lean, flare=1.3)
        scene.thing(0, 0)
        for _ in range(11):
            t = chance.uniform(0.05, 0.7)
            a, r = chance.uniform(-2.5, -0.6), 2.35 - 1.4 * t
            x = lean * t * t
            scene.tube(
                [(x + r * math.cos(a + u), r * math.sin(a + u), high * t) for u in (-0.4, 0.0, 0.4)], 0.5, "4a4642", 5
            )
    crown(scene, (0, 0, 84), (27, 18, 25), BIRCH, 52,
          ((7, 0.74, -0.52, 0.25), (8, 0.66, -0.02, 0.28), (5, 0.48, 0.48, 0.28), (1, 0.0, 0.80, 0.26)), 2.4, 0.95)  # fmt: skip


def wood_pine(scene):
    """The needle tree of the woods: whorls of drooping boughs, each smaller than the one under it."""
    flat(scene)
    trunk(scene, 116, 4.4, 0.8, ("66503f", "7d644f", "49382c"), seed=31)
    chance = random.Random(17)
    tiers = 9
    for n in range(tiers):
        t = n / (tiers - 1)
        z, reach = 24 + 94 * t, 26 * (1 - t) ** 0.85 + 3.0
        boughs = max(7, round(13 * (1 - t) + 6))
        spots = []
        for k in range(boughs):
            a = TAU * (k + 0.5 * (n % 2)) / boughs + chance.uniform(-0.12, 0.12)
            spots.append((a, reach * chance.uniform(0.90, 1.06)))
        scene.thing(4, 1.2)
        tones = NEEDLES if n % 2 else (NEEDLES[0], *(blend(v, "ffffff", 0.03) for v in NEEDLES[1:]))
        for a, long in sorted(spots, key=lambda s: -math.sin(s[0])):
            spray(scene, chance, a, long, z, tones)


def spray(scene, chance, a, long, z, tones):
    """A bough of needles: a flat drooping feather, its spine lighter than its sides."""
    c, s, wide = math.cos(a), math.sin(a), max(long * 0.34, 2.2)
    steps = 5
    ribs = []
    for k in range(steps + 1):
        t = k / steps
        half = wide * math.sin(math.pi * min(t * 0.78 + 0.16, 1.0)) * (1.0 if k % 2 == 0 else 0.78)
        x, down = long * t, z + 7.5 - long * 0.42 * t - 2.0 * t * t
        ribs.append(((x, 0.0, down + 1.3), (x, half, down - 1.0), (x, -half, down - 1.0)))
    put = lambda p: (p[0] * c - p[1] * s, p[0] * s + p[1] * c, p[2])  # noqa: E731
    tone = tones[chance.choice((1, 2, 2, 3))]
    under = blend(tone, tones[0], 0.6)
    for side in (1, 2):
        points = [put(rib[i]) for rib in ribs for i in (0, side)]
        faces = [(2 * k, 2 * k + 1, 2 * k + 3, 2 * k + 2) for k in range(steps)]
        scene.add(points, faces, tone)
        scene.add([(x, y, h - 0.8) for x, y, h in points], faces, under)
    scene.tube([put((rib[0][0], 0.0, rib[0][2] + 0.1)) for rib in ribs[1:]], 0.3, tones[3], 5)


def wood_beech(scene):
    """The leaf tree of the woods: tall on a bare gray trunk, dark, its crown high."""
    flat(scene)
    trunk(scene, 84, 4.2, 2.6, ("7d776c", "938d80", "5e594f"), seed=37, lean=-2)
    scene.thing(4, 1)
    for x, y, z in ((-18, 0, 84), (16, -4, 86), (-6, -8, 92)):
        limb(scene, (-1, 0, 62), (x, y, z), 2.0, 0.9, "7d776c")
    crown(scene, (0, 0, 104), (31, 22, 29), BEECH, 61,
          ((7, 0.66, -0.48, 0.30), (8, 0.68, 0.0, 0.32), (6, 0.48, 0.44, 0.33), (1, 0.0, 0.68, 0.34)), 2.8)  # fmt: skip


def bush(scene):
    """The low growth between the trees of the woods."""
    flat(scene)
    chance = random.Random(71)
    for at, radii in (((7, 5, 8), (9, 7, 8)), ((-8, 4, 7), (9, 7, 7)), ((0, -1, 10), (9, 7, 8)), ((12, -3, 5), (7, 5.5, 5.5)),
                      ((-12, -4, 5), (7, 5.5, 5.5)), ((2, -7, 5), (8, 5.5, 5.5))):  # fmt: skip
        clump(scene, chance, at, radii, BEECH, 2.2)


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
    "tall_linden": tall_linden,
    "park_oak": park_oak,
    "park_maple": park_maple,
    "park_birch": park_birch,
    "wood_pine": wood_pine,
    "wood_beech": wood_beech,
    "bush": bush,
}
FLAT = {"pit": pit, "pit_torn": lambda s: pit(s, True)}
assert C > S
