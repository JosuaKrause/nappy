"""What gives light or tells by it: the lantern and the rail at the quay, the street's lamps, the park's, the traffic
lights with each lamp lit, and the lights for people on foot. The middle of a foot is at (0, 0, 0)."""

import math

from kit import swung
from stand import flat

TAU = math.tau
IRON, IRON_LIGHT, IRON_DARK = "41484a", "5d6668", "32383a"
POST, POST_LIGHT, POST_DARK = "555c5d", "737b7b", "434a4b"
HOUSING, HOUSING_DARK = "34393c", "24282b"
STONE, STONE_DARK = "a79c8b", "8b8172"
LIT, LIT_DIM = "ffe9ae", "f4cf86"
SOUTH, EAST, NORTH, WEST = 0.0, TAU / 4, TAU / 2, -TAU / 4  # a thing is built facing the street's south
# How far the lens of a light for people on foot stands out of its pane, and the color of the figure on a lit one.
LENS_OUT = 2.2
FIGURE_LIT = {"stop": "ffac90", "walk": "c2ffb4"}
# The glass of a lamp that is off, and the figure on a dark lens: near black and of no hue, so that a lamp with no power
# or out of turn reads as dark and never as a dim red, amber or green.
OFF_GLASS, OFF_FIGURE = "1c1c1c", "2e2e2e"
# Each lamp of a traffic light from the top: its color lit (`Palette.SIGNAL_RED` and so on).
LAMPS = {"red": "e04a3f", "amber": "f0a92e", "green": "5fc46a"}


def ring(r, z, sides=28):
    return [(r * math.cos(TAU * k / sides), r * math.sin(TAU * k / sides), z) for k in range(sides + 1)]


# ---------------------------------------------------------------------------------- the lanterns ---


def shaft(scene, high, foot=3.0, top=1.7):
    """A post of cast iron on a round foot, with flutes, a ring at the height of a hand and one under its head."""
    scene.thing(4, 2)
    scene.turned(
        (0, 0, 0), [(6.2, 0.0), (6.2, 1.6), (5.2, 2.6), (4.6, 4.6), (4.6, 12.0), (3.6, 14.4), (foot, 15.5)], IRON, 20
    )
    scene.turned((0, 0, 2.6), [(5.0, 0.0), (5.4, 0.4), (5.4, 1.2), (4.9, 1.6)], IRON_LIGHT, 20)
    scene.thing(4, 1)
    scene.turned((0, 0, 15.5), [(foot, 0.0), (top, high - 15.5)], IRON, 16)
    scene.thing(0, 0)
    for k in range(5):
        a = -TAU / 2 * (k + 0.5) / 5
        c, s = math.cos(a), math.sin(a)
        scene.tube(
            [(foot * c, foot * s, 17.0), (top * c, top * s, high - 4)], 0.3, IRON_LIGHT if k in (2, 3) else IRON_DARK, 5
        )
    for z, r in ((16.0, foot + 1.2), (36.0, foot + 0.6), (high - 2.5, top + 1.3)):
        scene.thing(2, 1)
        scene.turned((0, 0, z), [(r - 0.8, 0.0), (r, 0.6), (r, 1.6), (r - 0.8, 2.2)], IRON_LIGHT, 18)


def lantern_head(scene, z, lit, half=6.4, high=16.0):
    """A lantern of four panes that widen upward, in an iron frame under a roof with a chimney."""
    low = half * 0.66
    scene.thing(3, 1)
    scene.turned((0, 0, z - 3.0), [(1.8, 0.0), (2.6, 1.2), (low + 0.6, 2.8)], IRON, 16)
    scene.box((-low - 0.8, -low - 0.8, z - 0.4), (low + 0.8, low + 0.8, z + 1.0), IRON, 0.2)
    top = z + high
    if lit:
        scene.thing(0, 0)
        at = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
        points = [(x * low, y * low, z + 1.0) for x, y in at] + [(x * half, y * half, top) for x, y in at]
        scene.add(points, [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], LIT, kind="glow")
        points = [
            (x * 1.9, -half - 0.2, z + 4.0 + h)
            for x, h in ((-1, 2.5), (0, 0), (1, 2.5), (0.8, 6.5), (0, 8.4), (-0.8, 6.5))
        ]
        scene.add(points, [tuple(range(6))], "fffbe8", kind="glow")
    else:
        scene.thing(0, 0)
        at = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
        inner = [(x * low * 0.94, y * low * 0.94, z + 1.0) for x, y in at] + [
            (x * half * 0.94, y * half * 0.94, top) for x, y in at
        ]
        scene.add(inner, [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], "b9beb4")
        scene.turned((0, -half * 0.96, z + 3.0), [(1.1, 0.0), (1.5, 3.0), (1.2, 6.0), (0.2, 7.6)], "e2ddc6", 12)
    for x, y in ((-1, 1), (1, 1), (-1, -1), (1, -1)):
        scene.thing(1.5, 0)
        scene.tube([(x * low, y * low, z + 0.5), (x * half, y * half, top)], 0.7, IRON if y < 0 else IRON_DARK, 8)
    scene.thing(1, 0)
    scene.tube(
        [(-half * 0.92, -half * 0.92, z + high * 0.62), (half * 0.92, -half * 0.92, z + high * 0.62)], 0.35, IRON, 6
    )
    scene.thing(4, 1)
    rim, neck = half + 1.6, 2.4
    at = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
    points = [(x * rim, y * rim, top - 0.2) for x, y in at] + [(x * rim, y * rim, top + 1.2) for x, y in at]
    points += [(x * neck, y * neck, top + 7.0) for x, y in at]
    faces = [(k + i, k + (i + 1) % 4, k + 4 + (i + 1) % 4, k + 4 + i) for k in (0, 4) for i in range(4)]
    scene.add(points, [*faces, (3, 2, 1, 0), (8, 9, 10, 11)], IRON)
    scene.thing(2, 1)
    scene.turned(
        (0, 0, top + 7.0),
        [(2.7, 0.0), (2.7, 1.8), (3.3, 2.2), (1.2, 4.2), (0.9, 5.4), (1.4, 6.4), (0.1, 8.4)],
        IRON_LIGHT,
        16,
    )


def quay_lantern(scene, lit=False):
    """The lantern at the quay: a block of stone, a fluted post, a lantern of four panes."""
    flat(scene)
    scene.thing(4, 2)
    scene.box((-7.5, -6.5, 0), (7.5, 6.5, 6.0), STONE, 0.8)
    scene.box((-6.4, -5.6, 6.0), (6.4, 5.6, 7.4), STONE_DARK, 0.5)
    since = len(scene.lines)
    shaft(scene, 68, 3.0, 2.0)
    lantern_head(scene, 72, lit, 7.0, 17.0)
    lifted(scene, since, 7.0)


def lifted(scene, since, by):
    """Raises the things begun since the number `since`."""
    for key, (points, _faces) in scene.parts.items():
        if key[0] >= since:
            for k, (x, y, z) in enumerate(points):
                points[k] = (x, y, z + by)


def park_lamp(scene, lit=False):
    """The parks' and squares' lamp: the quay's lantern on a lower post, with a bar under its head for a ladder."""
    flat(scene)
    shaft(scene, 66, 2.7, 1.8)
    scene.thing(2, 1)
    scene.tube([(-6.5, 0, 61.0), (6.5, 0, 61.0)], 0.7, IRON_LIGHT, 8)
    for sx in (-1, 1):
        scene.ball((sx * 6.8, 0, 61.0), (1.1, 1.1, 1.1), IRON_LIGHT, around=10, down=8)
    lantern_head(scene, 70, lit, 6.0, 14.0)


def street_lamp(scene, way=SOUTH, lit=False):
    """The streets' lamp: a slender post whose top bends over the road like a shepherd's staff, and a bell that hangs
    from it."""
    flat(scene)
    since = len(scene.lines)
    shaft(scene, 92, 2.8, 1.6)
    scene.thing(3, 1)
    bend = [(0, 0, 91)]
    for k in range(11):
        a = math.pi * k / 10
        bend.append((0, -8.5 + 8.5 * math.cos(a), 98 + 9.0 * math.sin(a)))
    scene.tube([*bend, (0, -17, 95.5)], 1.25, IRON, 10)
    scene.thing(1.5, 0)
    curl = [
        (0, -1.2 - 0.9 * t * math.cos(1.1 * t) - 1.6 * t, 88 + 2.0 * t - 0.16 * t * t + 0.9 * math.sin(1.1 * t))
        for t in (k / 3 for k in range(12))
    ]
    scene.tube(curl, 0.6, IRON_LIGHT, 7)
    scene.thing(3, 1)
    y = -17.0
    scene.turned((0, y, 86.0), [(6.6, 0.0), (6.6, 1.0), (4.6, 3.4), (2.6, 5.4), (2.2, 8.0), (1.2, 9.6)], IRON, 22)
    scene.thing(1.5, 0)
    drop = [(0.1, 0.0), (2.6, 0.9), (4.6, 3.4), (5.6, 7.0), (5.8, 10.0)]  # a glass like an acorn under its cap
    if lit:
        scene.turned((0, y, 76.2), drop, LIT, 22, kind="glow")
        scene.ball((0, y, 81.0), (6.3, 6.3, 2.6), "fffbe8", kind="glow", around=18)
    else:
        scene.turned((0, y, 76.2), drop, "c9cbbf", 22)
    swung(scene, since, (0, 0), way)


# ---------------------------------------------------------------------------------- the rail ---


def quay_rail(scene, over=8.0):
    """64 pixels of the rail at the quay, from the middle of one post to that of the next but one: a round hand rail,
    two thin ones under it, posts with a ball on top."""
    flat(scene)
    a, b = -over, 64.0 + over
    for x in (-32.0, 0.0, 32.0, 64.0, 96.0):
        if (a <= x - 3 and x + 3 <= b) or (over == 0.0 and x in (0.0, 32.0)):
            scene.thing(3, 1)
            scene.turned(
                (x, 0, 0),
                [(3.0, 0.0), (3.0, 1.2), (1.9, 2.2), (1.6, 4.0), (1.5, 25.0), (2.1, 25.6), (2.1, 27.0)],
                IRON,
                14,
            )
            scene.ball((x, 0, 29.2), (2.2, 2.2, 2.2), IRON_LIGHT, around=12, down=8)
    for z, r, color in ((9.0, 0.7, IRON), (16.5, 0.7, IRON), (24.6, 1.35, IRON_LIGHT)):
        scene.thing(2.5 if r > 1 else 1.5, 0)
        scene.tube([(a, 0, z), (b, 0, z)], r, color, 10)
    return 0, -3, (64, 28)


# ---------------------------------------------------------------------------------- the signals ---


def visor(scene, x, y, z, r, out):
    """The hood over a lamp: the upper part of a round, short, so that the lamp shows from above and from the side."""
    n, points = 10, []
    for k in range(n + 1):
        a = math.radians(28 + 124 * k / n)
        c, s = math.cos(a), math.sin(a)
        for q in (r, r - 0.6):
            points += [(x + q * c, y, z + q * s), (x + q * c, y - out * (0.4 + 0.6 * s), z + q * s)]
    faces = []
    for k in range(n):
        p, q = 4 * k, 4 * k + 4
        faces += [(p, p + 1, q + 1, q), (p + 2, q + 2, q + 3, p + 3), (p + 1, p + 3, q + 3, q + 1)]
    scene.add(points, faces, HOUSING)


def signal_post(scene, high, r=1.9):
    scene.thing(4, 2)
    scene.turned((0, 0, 0), [(5.0, 0.0), (5.0, 1.4), (3.4, 2.4), (3.0, 7.0), (r + 0.3, 8.4)], POST_DARK, 18)
    scene.thing(4, 1)
    scene.turned((0, 0, 8.4), [(r, 0.0), (r, high - 8.4), (r - 0.8, high - 7.4)], POST, 16)
    scene.thing(0, 0)
    scene.tube([(-0.7, -r, 10.0), (-0.7, -r, high - 2)], 0.35, POST_LIGHT, 6)


def traffic_light(scene, way=SOUTH, lit=None):
    """A traffic light: three lamps one over the other under their hoods, before a dark plate with a pale rim."""
    flat(scene)
    signal_post(scene, 70)
    since, y = len(scene.lines), -4.2
    scene.thing(2, 1)
    for z in (66.0, 88.0):
        scene.box((-1.2, y + 2.0, z - 0.8), (1.2, 2.2, z + 0.8), POST_DARK, 0.2)
    scene.tube([(0, 0, 62.0), (0, 0, 92.0)], 1.5, POST, 10)
    scene.thing(4, 1)
    scene.box((-7.4, y + 1.2, 60.8), (7.4, y + 2.2, 94.6), "c9c4b4", 0.3)
    scene.box((-6.6, y + 0.9, 61.6), (6.6, y + 1.9, 93.8), HOUSING_DARK, 0.3)
    scene.thing(3, 1)
    scene.box((-4.9, y - 1.4, 62.4), (4.9, y + 2.6, 93.0), HOUSING, 0.7)
    for n, (name, bright) in enumerate(LAMPS.items()):
        z = 87.8 - 10.0 * n
        on = name == lit
        scene.thing(1.2, 0)
        scene.ball(
            (0, y - 1.4, z - 0.4), (4.2, 4.0, 4.2), bright if on else OFF_GLASS, kind="glow" if on else "solid", around=20
        )
        if on:
            scene.thing(0, 0)
            scene.ball((-1.1, y - 4.4, z - 0.2), (1.3, 0.8, 1.2), "fff3d8", kind="glow", around=12)
        scene.thing(2, 0)
        visor(scene, 0, y - 1.0, z, 4.9, 3.6)
    swung(scene, since, (0, 0), way)


def walk_light(scene, way=SOUTH, lit=None):
    """The light for people on foot: a red figure that stands over a green one that walks, each on a square lens that
    stands out under its short hood, and the button on its post. The lit one's lens shines in its color with the figure
    pale on it, so the lamp is seen from the side as well as from the front."""
    flat(scene)
    signal_post(scene, 50, 1.7)
    since, y = len(scene.lines), -3.6
    scene.thing(2, 1)
    scene.box((-2.2, -3.4, 25.0), (2.2, -1.0, 32.0), "c9c4b4", 0.4)
    scene.turned_out((0, -3.4, 28.0), [(1.3, 0.0), (1.1, 0.8)], "6e7474", 12)
    scene.thing(4, 1)
    scene.box((-5.6, y - 1.0, 44.0), (5.6, y + 4.6, 70.6), HOUSING, 0.8)
    for name, z0, feet in (("stop", 58.2, 58.6), ("walk", 45.6, 46.0)):
        scene.thing(2, 0)
        scene.box((-4.8, y - 1.3, z0), (4.8, y - 0.9, z0 + 11.0), HOUSING_DARK, 0.1)
        scene.box((-5.4, y - 4.0, z0 + 11.2), (5.4, y - 0.9, z0 + 11.9), HOUSING, 0.1)
        surface = lens(scene, y - 1.3, z0, name, lit)
        figure(scene, surface, feet, name, lit)
    swung(scene, since, (0, 0), way)


def lens(scene, face, z0, name, lit, out=LENS_OUT, across=12, up=12):
    """A square lens with rounded flanks, `out` proud of the plane `face` at its middle. Answers how far south its
    surface lies at a point (x, z) of the pane."""
    half_x, half_z, middle = 4.5, 5.2, z0 + 5.5

    def surface(x, z):
        u, v = min(abs(x) / half_x, 1.0), min(abs(z - middle) / half_z, 1.0)
        return face - out * math.sqrt((1.0 - u**4) * (1.0 - v**4))

    points = []
    for j in range(up + 1):
        z = middle - half_z + 2.0 * half_z * j / up
        for i in range(across + 1):
            x = -half_x + 2.0 * half_x * i / across
            points.append((x, surface(x, z), z))
    wide = across + 1
    faces = [
        (j * wide + i, j * wide + i + 1, (j + 1) * wide + i + 1, (j + 1) * wide + i)
        for j in range(up)
        for i in range(across)
    ]
    bright = LAMPS["red" if name == "stop" else "green"]
    scene.thing(0, 0)
    scene.add(points, faces, bright if lit == name else OFF_GLASS, True, "glow" if lit == name else "solid")
    return surface


def figure(scene, surface, z, name, lit):
    """The figure on a lens, its feet at `z`, lying on the lens's surface."""
    color, kind = (FIGURE_LIT[name], "glow") if lit == name else (OFF_FIGURE, "solid")
    scene.thing(0, 0)
    head = z + 8.7
    scene.ball((0, surface(0, head), head), (1.35, 0.4, 1.35), color, kind=kind, around=12, down=8)
    if name == "stop":
        limbs = [((0, 7.2), (0, 3.8), 1.45), ((-0.75, 4.2), (-0.75, 0.6), 0.75), ((0.75, 4.2), (0.75, 0.6), 0.75),
                 ((-1.9, 7.0), (-1.9, 3.8), 0.55), ((1.9, 7.0), (1.9, 3.8), 0.55)]  # fmt: skip
    else:
        limbs = [((0, 7.2), (0, 4.0), 1.25), ((0, 4.2), (-2.4, 0.6), 0.8), ((0, 4.2), (2.2, 0.8), 0.8),
                 ((0.2, 6.8), (2.8, 4.6), 0.6), ((-0.2, 6.8), (-2.6, 4.8), 0.6)]  # fmt: skip
    for (a, b), (c, d), r in limbs:
        path = [(a + (c - a) * k / 5, z + b + (d - b) * k / 5) for k in range(6)]
        scene.tube([(x, surface(x, h) - 0.2, h) for x, h in path], r, color, 8, kind=kind)


WAYS = {"south": SOUTH, "east": EAST, "north": NORTH, "west": WEST}
THINGS = {
    "quay_lantern": quay_lantern,
    "quay_lantern_lit": lambda s: quay_lantern(s, True),
    "quay_rail": quay_rail,
    "park_lamp": park_lamp,
    "park_lamp_lit": lambda s: park_lamp(s, True),
}
for _way, _turn in WAYS.items():
    THINGS[f"street_lamp_{_way}"] = lambda s, t=_turn: street_lamp(s, t)
    THINGS[f"street_lamp_{_way}_lit"] = lambda s, t=_turn: street_lamp(s, t, True)
    for _lit in (None,) if _way == "north" else (None, *LAMPS):
        THINGS[f"signal_{_way}_{_lit or 'dark'}"] = lambda s, t=_turn, on=_lit: traffic_light(s, t, on)
    for _lit in (None,) if _way == "north" else (None, "stop", "walk"):
        THINGS[f"walk_{_way}_{_lit or 'dark'}"] = lambda s, t=_turn, on=_lit: walk_light(s, t, on)
# A piece of a run: its shadow is that of its own length alone, where its picture runs on past its ends.
RUNS = {"quay_rail": lambda s: quay_rail(s, 0.0)}
