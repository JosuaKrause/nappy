"""What lies among the sacks and in the street: flattened cardboard in a bundle, an open carton, a broken chair, and the litter that is
flat. The cups, cans, bottles, newspapers and pizza boxes are the ones round the overflowing bin (`bins.py` of
`spotted-stork-the-bin-filling-2026-12-20`), so that a heap beside a bin is of one kind with what fell from it.

One unit is 4 cm, one pixel across the picture; x runs east, y north, z up. A thing stands on (0, 0, 0) or lies there.
"""

import math
import random

from bins import KRAFT, PAPER, PAPER_DARK, PRINT, TAU, crumple, newspaper

BOARD, BOARD_DARK, EDGE, TAPE = "b09672", "947b5a", "7d6749", "c9b48d"
LINER = "bda58a"
TWINE = "d2c7ab"
SKIN, BITTEN = "874a3e", "cdb98a"
WOOD, WOOD_DARK, WORN = "7b604b", "5d483a", "96795f"


def bundle(scene, seed=1, wide=17.0, high=13.5, boards=6):
    """Flattened boxes, standing on their long edge, tied with twine. It is as thick as its boards, toward the north."""
    chance, y = random.Random(seed), 0.0
    for k in range(boards):
        w, h = wide - chance.uniform(0, 3.0), high - chance.uniform(0, 3.2)
        x, thick = chance.uniform(-1.0, 1.0), 0.95
        scene.box((x - w / 2, y, 0.0), (x + w / 2, y + thick * 0.8, h), (BOARD, BOARD_DARK)[k % 2], 0.1)
        if k == 0:  # the fold and the tape of the box in front
            scene.box((x - w * 0.18, y - 0.06, 0.2), (x - w * 0.18 + 0.5, y, h - 0.1), EDGE)
            scene.box((x + w * 0.1, y - 0.08, h * 0.62), (x + w * 0.36, y, h * 0.82), PAPER_DARK)
        y += thick
    for x in (-wide * 0.27, wide * 0.22):
        scene.box((x - 0.2, -0.3, -0.1), (x + 0.2, y + 0.15, high - 0.6), TWINE)


def carton(scene, wide=11.0, deep=9.0, high=8.5, seed=2):
    """An open carton with its flaps out, and paper in it."""
    w, d, t = wide / 2, deep / 2, 0.5
    for x0, x1, y0, y1 in ((-w, w, -d, -d + t), (-w, w, d - t, d), (-w, -w + t, -d, d), (w - t, w, -d, d)):
        scene.box((x0, y0, 0.0), (x1, y1, high), BOARD)
    scene.box((-w + t, -d + t, 0.1), (w - t, d - t, 0.6), EDGE)
    scene.box((-0.9, -d - 0.05, high * 0.3), (0.9, -d, high), TAPE)
    for (x0, y0), (x1, y1), (ox, oy), drop in (
        ((-w, -d), (w, -d), (0.0, -3.6), 2.2),
        ((-w, d), (w, d), (0.0, 3.4), -2.4),
        ((-w, -d), (-w, d), (-3.8, 0.0), 1.0),
        ((w, -d), (w, d), (3.6, 0.0), 2.6),
    ):
        points = [(x0, y0, high), (x1, y1, high), (x1 + ox, y1 + oy, high - drop), (x0 + ox, y0 + oy, high - drop)]
        points += [(x, y, z - 0.4) for x, y, z in points]
        scene.add(points, [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)], BOARD_DARK)
    chance = random.Random(seed)
    for k in range(4):
        x, y = (-2.6, 2.6)[k % 2], (-1.8, 1.8)[k // 2]
        held(
            scene,
            lambda s, k=k: crumple(s, (PAPER, KRAFT, PAPER_DARK, PAPER)[k], 2.5, seed + k),
            (x, y, high - 4.6 + chance.uniform(0, 1.4)),
        )


def held(scene, build, at):
    from bins import lay

    lay(scene, build, at, at[0], 0.2)


def chair(scene):
    """A kitchen chair of wood that lacks a leg, the rung beside it hanging loose."""
    for x, y, long in ((-4.6, -4.4, 11.0), (4.6, -4.4, 4.2), (-4.2, 4.6, 11.0), (4.2, 4.6, 11.0)):
        scene.box((x - 0.65, y - 0.65, 11.0 - long), (x + 0.65, y + 0.65, 11.0), WOOD)
    scene.box((-5.4, -5.2, 11.0), (5.4, 5.4, 12.2), WORN, 0.3)
    for x in (-4.6, 4.6):
        scene.tube([(x, 4.8, 12.0), (x, 5.5, 17.5), (x, 6.6, 22.5)], 0.7, WOOD, 8)
    for z, y in ((15.2, 5.2), (18.4, 5.8), (21.6, 6.4)):
        scene.box((-4.6, y - 0.35, z - 0.9), (4.6, y + 0.35, z + 0.9), WORN, 0.2)
    scene.tube([(-4.3, -4.2, 4.6), (-4.3, 4.4, 4.6)], 0.4, WOOD_DARK, 6)
    scene.tube([(4.3, 4.4, 4.6), (3.0, -1.5, 2.0)], 0.4, WOOD_DARK, 6)


# ---------------------------------------------------------------------------------- the litter ---


def crushed(points_at, across, along):
    """The points and faces of a sheet, `points_at(u, v)` for shares of its width and length."""
    points = [points_at(i / across, j / along) for j in range(along + 1) for i in range(across + 1)]
    faces = [
        (j * (across + 1) + i, j * (across + 1) + i + 1, (j + 1) * (across + 1) + i + 1, (j + 1) * (across + 1) + i)
        for j in range(along)
        for i in range(across)
    ]
    return points, faces


def sheet_of_paper(scene, seed=1, wide=6.6, long=8.4, color=PAPER, print_=True):
    """A sheet that was folded once and lies open, one corner up."""
    chance = random.Random(seed)
    up = [chance.uniform(0.2, 0.9) for _ in range(4)]

    def at(u, v):
        corner = up[0] * (1 - u) * (1 - v) + up[1] * u * (1 - v) + up[2] * (1 - u) * v + up[3] * u * v
        return ((u - 0.5) * wide, (v - 0.5) * long, 0.15 + corner + 0.5 * max(0.0, 1 - 5 * abs(v - 0.5)) + 1.4 * max(0.0, u + v - 1.6))

    points, faces = crushed(at, 8, 10)
    scene.add(points, faces, color)
    if print_:
        for v in (0.18, 0.32, 0.46, 0.66, 0.80):
            wide_ = chance.uniform(0.5, 0.72)
            corners = [(0.14, v), (0.14 + wide_, v), (0.14 + wide_, v + 0.055), (0.14, v + 0.055)]
            scene.add([(x, y, z + 0.08) for x, y, z in (at(*c) for c in corners)], [(0, 1, 2, 3)], PRINT)


def papers(scene):
    """Two sheets, one half on the other, and one pressed into a ball beside them."""
    from bins import lay

    lay(scene, lambda s: sheet_of_paper(s, 3, color=PAPER_DARK), (-2.6, 1.4, 0.0), 0.5)
    lay(scene, lambda s: sheet_of_paper(s, 5), (1.6, -0.8, 0.1), -0.35)
    lay(scene, lambda s: crumple(s, PAPER, 1.7, 6), (7.4, 2.4, 0.0), 0.0)


def flat_bag(scene, seed=4, color="bcc4c2", dark="98a3a3"):
    """A shop's bag of thin plastic, empty and trodden flat: a creased rag, one handle of it out to the side."""
    chance = random.Random(seed)
    waves = [(chance.uniform(2, 6), chance.uniform(2, 6), chance.uniform(0, TAU)) for _ in range(4)]
    edge = [(chance.randint(2, 6), chance.uniform(0, TAU), chance.uniform(0.04, 0.11)) for _ in range(4)]
    around, rows = 30, 9
    points = [(0.0, 0.0, 1.6)]
    for j in range(1, rows + 1):
        for i in range(around):
            a, share = TAU * i / around, j / rows
            far = 1.0 + sum(w * math.sin(n * a + p) for n, p, w in edge)
            x, y = 6.4 * share * far * math.cos(a), 3.9 * share * far * math.sin(a)
            fold = sum(abs(math.sin(0.45 * (p * x + q * y) + r)) for p, q, r in waves) / 4
            points.append((x, y, 0.15 + (1 - share**3) * (0.6 + 2.0 * (1 - fold))))
    faces = [(0, 1 + i, 1 + (i + 1) % around) for i in range(around)]
    for j in range(rows - 1):
        one, two = 1 + j * around, 1 + (j + 1) * around
        faces += [(one + i, two + i, two + (i + 1) % around, one + (i + 1) % around) for i in range(around)]
    creased = {f for f in faces if max(points[i][2] for i in f) - min(points[i][2] for i in f) > 0.34}
    scene.add(points, [f for f in faces if f not in creased], color)
    scene.add(points, sorted(creased), dark)
    scene.tube([(5.0, 1.0, 0.7), (8.2, 1.9, 0.7), (9.0, 0.2, 0.6), (6.0, -1.2, 0.6)], [0.7, 0.45, 0.45, 0.6], color, 6)


def open_pizza_box(scene):
    """A pizza's box left open: the tray with a crust and grease in it, the lid folded back flat behind it."""
    w, h = 4.9, 1.3
    scene.box((-w, -w, 0.0), (w, w, 0.35), LINER)
    for x0, x1, y0, y1 in ((-w, w, -w, -w + 0.4), (-w, -w + 0.4, -w, w), (w - 0.4, w, -w, w)):
        scene.box((x0, y0, 0.0), (x1, y1, h), BOARD_DARK)
    points = [(-w, w, 0.5), (w, w, 0.5), (w - 0.3, w + 8.6, 1.5), (-w + 0.2, w + 9.0, 0.7)]
    scene.add(
        [*points, *((x, y, z - 0.4) for x, y, z in points)], [(0, 1, 2, 3), (4, 7, 6, 5), (3, 2, 6, 7), (0, 3, 7, 4), (1, 5, 6, 2)], LINER
    )
    spot = [
        (0.6 + r * math.cos(TAU * k / 9), 0.2 + r * math.sin(TAU * k / 9), 0.42)
        for k, r in enumerate((2.6, 2.1, 3.0, 2.4, 1.9, 2.8, 2.2, 3.1, 2.0))
    ]
    scene.add(spot, [tuple(range(9))], BOARD_DARK)
    scene.tube([(-3.2, 1.6, 0.9), (-1.6, 3.0, 1.0), (0.6, 3.4, 0.9)], [0.5, 0.75, 0.5], "9a6b3f", 6)


def wide_newspaper(scene):
    """A newspaper at its true size, two leaves of it open."""
    from bins import lay

    lay(scene, newspaper, (0.0, 0.0, 0.0), 0.35, 0.0, 1.35)


def eaten_apple(scene):
    """An apple eaten down to its core: the skin left at both ends, the bitten flesh between them turned brown, the stem."""
    scene.turned((0, 0, 0), [(0.7, 0.0), (1.8, 0.4), (2.1, 1.2), (1.8, 1.7)], SKIN, 12)
    scene.turned((0, 0, 1.7), [(1.7, 0.0), (1.0, 0.8), (0.9, 1.5), (1.6, 2.3)], BITTEN, 12)
    scene.turned((0, 0, 4.0), [(1.8, 0.0), (2.3, 0.6), (2.1, 1.3), (1.1, 1.8), (0.4, 1.5)], SKIN, 12)
    scene.tube([(0.0, 0.0, 5.4), (0.3, 0.1, 6.6), (0.8, 0.1, 7.3)], [0.3, 0.3, 0.35], WOOD_DARK, 6)


def leaf(scene, seed=1):
    """A dry leaf, curled."""
    chance = random.Random(seed)
    long, wide = chance.uniform(1.6, 2.2), chance.uniform(0.9, 1.2)
    points = [
        (-long, 0, 0.3),
        (-long * 0.3, wide, 0.9),
        (long * 0.6, wide * 0.7, 0.7),
        (long, 0, 0.3),
        (long * 0.6, -wide * 0.7, 0.8),
        (-long * 0.3, -wide, 0.8),
        (0, 0, 0.25),
    ]
    scene.add(points, [(6, k, (k + 1) % 6) for k in range(6)], chance.choice(("7d6a4b", "6f5f45", "88704a")))
