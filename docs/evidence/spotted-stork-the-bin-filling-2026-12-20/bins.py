"""The litter bin at its fillings, and the trash that lies round one that overflows. The middle of the bin's foot is at
(0, 0, 0), and the trash on the ground has the same middle, so that both are laid with one point.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --threads 8 --python-exit-code 1 --python bins.py -- \
        --out DIR [--only NAME ...] [--samples N] [--card]

The bin is `bin_()` of `square.py`, and `make.py` renders it and works out its shadow; both are in the folder
`sandy-penguin-the-streets-furniture-2026-12-19`, run from there and changed in nothing. Two things of
that bin differ here, so that what is in it shows between its slats: the steel can in it has its back half alone, and it
has twelve slats for eighteen.
"""

import math
import random
import sys
from pathlib import Path

sys.dont_write_bytecode = True
FURNITURE = Path(__file__).resolve().parent.parent / "sandy-penguin-the-streets-furniture-2026-12-19"
sys.path.insert(0, str(FURNITURE))

import make  # noqa: E402
import square  # noqa: E402
from kit import turned_points  # noqa: E402
from mathutils import Euler, Vector  # noqa: E402
from stand import Scene, flat  # noqa: E402

TAU = math.tau
PAPER, PAPER_DARK, PRINT = "e3ddce", "c6bfae", "8f8a80"
KRAFT, KRAFT_DARK = "a48f76", "7d6b58"
CARD, CARD_DARK = "bda88c", "94806a"
RED, GREEN, BLUE, TIN = "9a5650", "5d7a69", "6d8796", "aab1b0"
GLASS, PLASTIC, PLASTIC_DARK = "4c6a58", "d3d9d7", "a9b2b1"
FLOOR, RIM = 1.4, 23.6  # the bottom of the bin and the top of its ring
STEEL = "2c3133"  # the can in the bin of `square.py`
CHANGED = (STEEL, square.IRON_LIGHT, "23282a", "d8d1bf", "8f8168")  # the can, the slats, the hollow and what lies in it
SLATS = 12


# ---------------------------------------------------------------------------------- the things thrown away ---
# Each stands on (0, 0, 0) or lies there, at about one and a half times its true size but for what is large: at its true
# size a can is three pixels long.


def cup(scene, band=GREEN):
    """A paper cup with a band round it, its lid gone."""
    scene.turned((0, 0, 0), [(1.25, 0.0), (1.4, 1.2)], PAPER, 16)
    scene.turned((0, 0, 1.2), [(1.46, 0.0), (1.8, 2.6)], band, 16)
    scene.turned((0, 0, 3.8), [(1.75, 0.0), (1.95, 1.4), (2.15, 1.5), (2.15, 1.8), (1.7, 1.8)], PAPER, 16)
    scene.turned((0, 0, 5.62), [(1.65, 0.0), (1.65, 0.02)], "6d5b4e", 16)


def can(scene, band=RED):
    """A drink's can, dented."""
    scene.turned((0, 0, 0), [(1.2, 0.0), (1.55, 0.5)], TIN, 14)
    scene.turned((0, 0, 0.5), [(1.6, 0.0), (1.4, 1.6), (1.6, 3.2)], band, 14)
    scene.turned((0, 0, 3.7), [(1.55, 0.0), (1.2, 0.5)], TIN, 14)


def bottle(scene):
    """A bottle of green glass with a pale label."""
    scene.turned((0, 0, 0), [(1.6, 0.0), (1.6, 1.4)], GLASS, 14)
    scene.turned((0, 0, 1.4), [(1.66, 0.0), (1.66, 2.6)], PAPER, 14)
    scene.turned((0, 0, 4.0), [(1.6, 0.0), (1.5, 1.0), (0.75, 2.8), (0.7, 4.8), (0.85, 5.0), (0.8, 5.6)], GLASS, 14)


def crumple(scene, color=PAPER, size=2.4, seed=1, squash=0.8):
    """A sheet pressed into a ball, all edges."""
    chance, around, down = random.Random(seed), 9, 6
    points = []
    for i in range(down + 1):
        a = math.pi * i / down
        for j in range(around):
            b = TAU * (j + 0.5 * (i % 2)) / around
            r = size * chance.uniform(0.74, 1.1)
            points.append(
                (r * math.sin(a) * math.cos(b), r * math.sin(a) * math.sin(b), squash * (r * math.cos(a) + size))
            )
    for i in range(down):
        for j in range(around):
            k = (j + 1) % around
            one, two = (i * around + j, (i + 1) * around + j), (i * around + k, (i + 1) * around + k)
            scene.add(points, [(one[0], one[1], two[1]), (one[0], two[1], two[0])], color)


def rolled(scene):
    """A newspaper rolled up, its edge loose, with lines of print."""
    long = 9.0
    scene.turned((0, 0, 0), [(1.7, 0.0), (1.6, long)], PAPER, 14, squash=0.75)
    scene.turned((0, 0, long), [(1.1, 0.0), (1.1, 0.05)], PAPER_DARK, 12, squash=0.7)
    for k in range(3):
        z = 1.5 + 2.4 * k
        scene.turned((0, 0, z), [(1.78, 0.0), (1.78, 0.7)], PRINT, 14, squash=0.76)


def newspaper(scene):
    """A newspaper that lies open, a sheet of it slid out, with print and a picture on it."""
    for n, (turn, dx, dy) in enumerate(((0.3, 0.9, 0.9), (0.0, 0.0, 0.0))):
        z = 0.15 + n * 0.4

        def put(x, y, up=0.0, turn=turn, dx=dx, dy=dy, z=z):
            ((a, b),) = turned_points([(x, y)], turn)
            return (a + dx, b + dy, z + up + 0.7 * max(0.0, 1.0 - abs(x) / 2.5))

        xs = (-5.4, -2.5, 0.0, 2.5, 5.4)
        points = [put(x, y) for y in (-3.8, 3.8) for x in xs]
        scene.add(points, [(k, k + 1, 6 + k, 5 + k) for k in range(4)], (PAPER_DARK, PAPER)[n])
    lines = [(-4.8, -0.9, y, y + 0.6) for y in (-2.2, -0.8, 0.6)]
    for x0, x1, y0, y1 in (*lines, (-4.8, -0.9, 2.2, 3.2), (0.9, 4.8, -0.4, 3.0), (0.9, 4.8, -2.0, -1.4)):
        scene.add([put(x0, y0, 0.06), put(x1, y0, 0.06), put(x1, y1, 0.06), put(x0, y1, 0.06)], [(0, 1, 2, 3)], PRINT)


def pizza_box(scene, ajar=0.12):
    """A pizza's box of cardboard, its lid not shut, with the print of a pizza that lacks a slice."""
    w = 4.9
    scene.box((-w, -w, 0.0), (w, w, 1.1), CARD, 0.15)
    rise = 2 * w * math.sin(ajar)

    def top(x, y, up=0.0):
        return (x, y, 1.15 + up + rise * (w - y) / (2 * w))

    corners = ((-w, -w), (w, -w), (w, w), (-w, w))
    points = [top(x, y, up) for up in (0.0, 0.35) for x, y in corners]
    scene.add(
        points, [(4, 5, 6, 7), (3, 2, 1, 0), *((k, (k + 1) % 4, 4 + (k + 1) % 4, 4 + k) for k in range(4))], PAPER
    )
    pie = [(0.0, 0.0), *((3.3 * math.cos(TAU * k / 20), 3.3 * math.sin(TAU * k / 20)) for k in range(6, 24))]
    scene.add([top(x, y, 0.4) for x, y in pie], [(0, k, k + 1) for k in range(1, len(pie) - 1)], KRAFT)


def flat_box(scene):
    """The lid of a pizza's box torn off, lying on the ground."""
    w = 4.4
    points = [(-w, -w, 0.1), (w, -w, 0.1), (w, w - 1.6, 0.4), (w - 2.0, w, 0.7), (-w, w, 0.3)]
    n = len(points)
    points += [(x, y, z + 0.5) for x, y, z in points]
    scene.add(points, [tuple(range(n, 2 * n)), *((k, (k + 1) % n, n + (k + 1) % n, n + k) for k in range(n))], CARD)
    stain = [(0.4 + r * math.cos(TAU * k / 9), r * math.sin(TAU * k / 9) - 0.3, 1.0) for k, r in enumerate(
        (2.6, 2.1, 2.9, 2.4, 1.9, 2.7, 2.2, 2.8, 2.0))]  # fmt: skip
    scene.add(stain, [tuple(range(9))], CARD_DARK)


def paper_bag(scene, seed=2):
    """A bag of brown paper, creased, its mouth torn open and a napkin coming out of it."""
    chance, around = random.Random(seed), 12
    rows = []
    for z, w, d in ((0.0, 2.6, 1.7), (2.0, 2.9, 1.9), (4.2, 2.5, 1.5), (6.2, 2.9, 1.6)):
        for k in range(around):
            a = TAU * k / around
            c, s = math.cos(a), math.sin(a)
            x, y = w * math.copysign(abs(c) ** 0.6, c), d * math.copysign(abs(s) ** 0.6, s)
            shake = chance.uniform(0.9, 1.08)
            rows.append((x * shake, y * shake, z + (chance.uniform(-1.3, 1.0) if z > 6 else 0.0)))
    faces = [
        (r * around + k, r * around + (k + 1) % around, (r + 1) * around + (k + 1) % around, (r + 1) * around + k)
        for r in range(3)
        for k in range(around)
    ]
    scene.add(rows, [*faces, tuple(range(around))[::-1]], KRAFT)
    scene.add([(x * 0.86, y * 0.86, z - 0.4) for x, y, z in rows[-around:]], [tuple(range(around))], KRAFT_DARK)
    tip = [(-1.2, -0.5, 4.5), (1.0, -0.6, 4.5), (1.7, -0.2, 7.6), (0.2, 0.3, 8.3), (-1.5, 0.1, 7.3)]
    scene.add(tip, [(0, 1, 2), (0, 2, 3), (0, 3, 4)], PAPER)


def tied_bag(scene, seed=4):
    """A small bag of pale plastic from a shop, full, its handles tied in a knot."""
    chance, around = random.Random(seed), 16
    waves = [(chance.randint(3, 6), chance.uniform(0, TAU), chance.uniform(0.03, 0.07)) for _ in range(3)]
    profile = [(2.2, 0.0), (3.5, 0.8), (3.8, 2.4), (3.1, 4.2), (1.5, 5.5), (0.6, 6.2)]
    points = []
    for n, (r, z) in enumerate(profile):
        for k in range(around):
            a = TAU * k / around
            out = r * (1 + sum(w * math.cos(m * a + p + n * 0.4) for m, p, w in waves))
            points.append((out * math.cos(a), out * math.sin(a) * 0.9, z))
    scene._skin(points, len(profile), around, PLASTIC, True, "solid", [0])
    for a in (-2.1, -1.2):
        path = [(r * 1.04 * math.cos(a), r * 0.94 * math.sin(a), z) for r, z in profile[2:5]]
        scene.tube(path, [0.1, 0.35, 0.1], PLASTIC_DARK, 6)
    for a in (0.5, 2.5):
        c, s = math.cos(a), math.sin(a)
        ear = [(0, 0, 6.0), (1.1 * c, 1.1 * s, 7.2), (2.2 * c, 1.6 * s, 7.7)]
        scene.tube(ear, [0.6, 0.75, 0.2], PLASTIC, 7)


# ---------------------------------------------------------------------------------- how it lies ---


def inside(z):
    """How far from the bin's middle its slats let a thing come at a height."""
    if z < 12.0:
        return 5.7 + 0.7 * (z - 1.0) / 11.0
    return 6.4 + 0.7 * min(1.0, (z - 12.0) / 9.5)


def lay(scene, build, at, turn=0.0, tilt=0.0, size=1.0, pressed=False, line=2.5, seam=1.0):
    """Lays one thing at a point: tipped over toward the south by `tilt`, then turned about the upright by `turn`. One
    that is `pressed` is held in by the bin's slats and its bottom."""
    own = Scene()
    build(own)
    way = Euler((tilt, 0.0, turn)).to_matrix()
    placed = {key: [way @ (Vector(p) * size) for p in points] for key, (points, _faces) in own.parts.items()}
    if not pressed and at[2] == 0.0:  # what lies on the ground touches it, its middle at the point
        low = min(p.z for points in placed.values() for p in points)
        xs, ys = ([p[side] for points in placed.values() for p in points] for side in (0, 1))
        middle = Vector(((min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2, low - 0.15))
        placed = {key: [p - middle for p in points] for key, points in placed.items()}
    scene.thing(line, seam)
    for key, points in placed.items():
        laid = [(p.x + at[0], p.y + at[1], p.z + at[2]) for p in points]
        if pressed:
            laid = [kept(*p) for p in laid]
        scene.add(laid, own.parts[key][1], key[1], key[2], key[3])


def kept(x, y, z):
    z = max(z, FLOOR + 0.05)
    reach = inside(z)
    share = min(1.0, reach / max(math.hypot(x, y), 1e-6))
    return x * share, y * share, z


DOWN = math.pi / 2  # tipped right over
IN_IT = [
    cup,
    rolled,
    lambda s: crumple(s, PAPER, 2.8, 3),
    lambda s: can(s, BLUE),
    lambda s: crumple(s, PAPER, 2.6, 9),
    paper_bag,
    lambda s: cup(s, RED),
    tied_bag,
    rolled,
    lambda s: crumple(s, KRAFT, 2.5, 5),
    bottle,
    cup,
]


def filling(scene, top, seed):
    """Fills the bin up to a height with what people throw away, one layer on the other."""
    chance, bag = random.Random(seed), []
    level = FLOOR
    while level < top:
        first = chance.uniform(0, TAU)
        for k in range(7):
            if not bag:
                bag = chance.sample(IN_IT, len(IN_IT))
            a = first + TAU * k / 7
            r = 0.0 if k == 6 else inside(level) - 1.6
            build, z = bag.pop(), level + chance.uniform(-0.6, 0.6)
            lay(scene, build, (r * math.cos(a), r * math.sin(a), z), a + DOWN + chance.uniform(-0.5, 0.5),
                DOWN * chance.uniform(0.75, 1.1), 1.0, True, 0.0, 0.0)  # fmt: skip
        level += 3.1


def empty_bin(scene):
    """The bin of `square.py`, its can cut open toward the south and nothing in it."""
    square.bin_(scene)
    for key in [key for key in scene.parts if key[1] in CHANGED]:
        del scene.parts[key]
    scene.thing(0, 1)
    n, rows = 20, ((6.2, 1.4), (7.0, 21.4))
    for thick in (0.0, 0.3):
        points = [
            ((r + thick) * math.cos(math.pi * k / n), (r + thick) * math.sin(math.pi * k / n), z)
            for r, z in rows
            for k in range(n + 1)
        ]
        scene.add(points, [(k, k + 1, n + k + 2, n + k + 1) for k in range(n)], STEEL, True)
    scene.thing(1.5, 0)
    for k in range(SLATS):
        c, s = math.cos(TAU * k / SLATS), math.sin(TAU * k / SLATS)
        path = [(6.7 * c, 6.7 * s, 1.0), (7.4 * c, 7.4 * s, 12.0), (8.1 * c, 8.1 * s, 21.5)]
        scene.tube(path, 0.75, square.IRON_LIGHT, 6)


def shut(build):
    """A bin with its can whole and filled to the rim, for its shadow alone: the sun that falls through an open one
    draws a grate on the ground, which reads as a drain in the sidewalk."""

    def made(scene):
        build(scene)
        scene.thing()
        scene.turned((0, 0, FLOOR), [(6.2, 0.0), (7.0, 20.0)], STEEL, 24)

    return made


def nearly_empty(scene):
    empty_bin(scene)
    lay(scene, lambda s: crumple(s, PAPER, 2.0, 3), (-2.4, -1.6, FLOOR), pressed=True)
    lay(scene, cup, (2.2, -2.4, FLOOR + 1.5), 0.9, DOWN, 0.9, True)


def half_full(scene):
    empty_bin(scene)
    filling(scene, 7.7, 4)
    lay(
        scene, rolled, (1.6, 4.6, 9.0), 0.3, -0.12, 1.0, True
    )  # it stands against the back, so that it shows from above
    lay(scene, lambda s: crumple(s, PAPER, 2.4, 2), (-2.4, 3.4, 11.0), 0.0, 0.0, 1.0, True)


def full(scene):
    empty_bin(scene)
    filling(scene, 19.0, 4)
    topped(scene, 4, 0.8)


def topped(scene, seed, up):
    """What fills the opening to its rim."""
    chance = random.Random(seed)
    things = [
        lambda s: crumple(s, PAPER, 2.7, seed),
        paper_bag,
        cup,
        lambda s: crumple(s, KRAFT, 2.6, seed + 1),
        rolled,
    ]
    chance.shuffle(things)
    for k, build in enumerate(things):
        a = TAU * k / len(things) + 0.3
        lay(scene, build, (3.4 * math.cos(a), 3.4 * math.sin(a), 20.2 + up), a, DOWN * 0.9, 1.0)
    lay(scene, lambda s: can(s, BLUE), (0.4, -0.6, 22.6 + up), 0.7, DOWN, 1.0)


def overflowing(scene, seed):
    """The bin with a heap over its rim and things about to fall from it, on one side or the other."""
    chance = random.Random(seed)
    empty_bin(scene)
    filling(scene, 19.0, seed)
    topped(scene, seed, 1.6)
    side = (-1, 1)[seed % 2]
    big, tip = (newspaper, 0.85) if seed % 3 == 1 else (pizza_box, 0.6)
    lay(scene, big, (side * 3.0, 2.6, 26.0), side * 0.3, tip + chance.uniform(-0.1, 0.1))
    heavy = [(tied_bag, 0.1, 0.0), (paper_bag, DOWN * 0.55, 0.6)]
    if seed % 3 == 0:
        heavy.reverse()
    (one, tip, up), (two, tip_two, _) = heavy
    lay(scene, one, (-side * 4.6, 0.6, 24.6 + up), chance.uniform(-0.6, 0.6), tip)
    lay(scene, two, (side * 4.2, -4.6, 24.0), side * 0.5, tip_two)
    small = [lambda s: cup(s, GREEN), lambda s: cup(s, RED), lambda s: can(s, BLUE)][seed % 3]
    lay(scene, small, (-side * 2.0, -6.6, 23.7), -side * 0.5, 0.12)
    lay(scene, bottle, (-side * 1.4, 1.8, 24.0), side * 0.5, -0.1)
    lay(scene, lambda s: crumple(s, PAPER, 2.3, seed), (-side * 7.2, -3.8, 23.0), 0.4)


AROUND = [  # what lies round the foot: the thing, how far it is tipped over, its size and how much room it takes
    (newspaper, 0.0, 1.0, 5.8),
    (flat_box, 0.0, 1.0, 5.6),
    (paper_bag, DOWN, 0.85, 4.0),
    (cup, DOWN, 0.95, 3.2),
    (lambda s: can(s, BLUE), DOWN, 0.95, 2.6),
    (lambda s: cup(s, RED), DOWN, 0.95, 3.2),
    (bottle, DOWN, 0.9, 4.6),
    (lambda s: crumple(s, PAPER, 1.7, 6), 0.0, 1.0, 2.2),
]
REACH, DEEP = 22.0, 18.0  # how far from the middle a thing on the ground lies at most, along the street and across it


def on_the_ground(scene, seed):
    """What fell from the bin, round its foot and not under it, one beside the other. What is tipped over points more to
    the west or the east than up or down the picture, where it would look as if it stood."""
    flat(scene)
    chance, taken = random.Random(seed), [(0.0, 0.0, 8.2)]
    for build, tilt, size, room in AROUND:
        for _ in range(4000):
            a, share = chance.uniform(0, TAU), math.sqrt(chance.uniform(0.1, 1.0))
            x, y = share * (REACH - room) * math.cos(a), share * (DEEP - room * 0.8) * math.sin(a)
            if all(math.hypot(x - u, (y - v) * 0.9) > room + r for u, v, r in taken):
                break
        else:
            raise SystemExit(f"no room for {build}")
        taken.append((x, y, room))
        turn = chance.uniform(-0.6, 0.6) + (chance.choice((-1, 1)) * TAU / 4 if tilt else 0.0)
        lay(scene, build, (x, y, 0.0), turn, tilt, size)


HEAPS = {"a": 1, "b": 2, "c": 3}  # the lay-outs of an overflowing bin, each from its number
FALLEN = {"a": 17, "b": 20, "c": 69}  # those of the trash on the ground
THINGS = {"bin_empty": nearly_empty, "bin_half": half_full, "bin_full": full}
THINGS |= {f"bin_over_{name}": (lambda s, n=n: overflowing(s, n)) for name, n in HEAPS.items()}
RUNS = {name: shut(build) for name, build in THINGS.items()}  # what `make.py` takes the shadow from
THINGS |= {f"bin_trash_{name}": (lambda s, n=n: on_the_ground(s, n)) for name, n in FALLEN.items()}

if __name__ == "__main__":
    make.KINDS = [sys.modules["__main__"]]
    make.__doc__ = __doc__
    make.main()
