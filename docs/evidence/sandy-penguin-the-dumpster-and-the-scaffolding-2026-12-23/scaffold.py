"""The scaffolding: steel tubes in couplers, decks of planks, braces, a fence of green boards round its foot that shuts the sidewalk.

y = 0 is the lower edge of the sidewalk. One floor of a house is 64 pixels on the screen, so a deck that meets it stands 83.6 units up."""

import math
import random

from pieces import (
    BOARD, BOARD_DARK, BOARD_LIGHT, C, IRON, ORANGE, PIPE, PIPE_LIGHT, SACK_LIGHT, beam, blend, bricks, flat, lamp, sack, stack, striped,
)  # fmt: skip

GREEN, GREEN_LIGHT, GREEN_DARK = "3f6b57", "548069", "2f5344"
STOREY = 64.0 / C
R = 1.15


def pole(scene, x, y, z0, z1):
    scene.thing(2, 1)
    scene.tube([(x, y, z0), (x, y, z1)], R, PIPE_LIGHT, 10)


def foot(scene, x, y):
    scene.thing(2, 1)
    scene.box((x - 4.5, y - 4.5, 0.0), (x + 4.5, y + 4.5, 1.6), BOARD_DARK, 0.2)
    scene.box((x - 2.6, y - 2.6, 1.6), (x + 2.6, y + 2.6, 2.2), IRON)


def bar(scene, a, b, color=PIPE, r=0.95):
    scene.thing(2, 1)
    scene.tube([a, b], r, color, 8)
    for p in (a, b):
        scene.ball(p, (1.9, 1.9, 1.9), IRON, around=10, down=8)


def cross(scene, a, b, z0, z1, out=(0.0, -1.6)):
    """Two braces crossed between two poles, (x, y) each."""
    for p, q in ((a, b), (b, a)):
        bar(scene, (p[0] + out[0], p[1] + out[1], z0), (q[0] + out[0], q[1] + out[1], z1), PIPE, 0.85)


def lift(scene, xs, ys, z0, z1, seed, above=0.0):
    """The poles and level tubes from one deck to the next, and the deck's planks along x."""
    for y in reversed(ys):
        for x in xs:
            pole(scene, x, y, z0, z1 + above)
        for a, b in zip(xs, xs[1:], strict=False):
            bar(scene, (a, y, z1 - 4.4), (b, y, z1 - 4.4))
    for x in xs:
        for a, b in zip(ys, ys[1:], strict=False):
            bar(scene, (x, a, z1 - 4.0), (x, b, z1 - 4.0))
    chance = random.Random(seed)
    x0, x1, y0, y1 = xs[0] - 2.0, xs[-1] + 2.0, ys[0] - 2.0, ys[-1] + 2.0
    rows = max(1, round((y1 - y0) / 8.6))
    for n in range(rows):
        y = y0 + (y1 - y0) * (n + 0.5) / rows
        joint = xs[len(xs) // 2] + chance.uniform(-9, 9)
        for a, b in ((x0 - chance.uniform(0, 2.5), joint - 0.5), (joint + 0.5, x1 + chance.uniform(0, 2.5))):
            scene.thing(2, 1)
            tone = chance.choice((BOARD, BOARD_LIGHT, blend(BOARD, BOARD_DARK, 0.45), blend(BOARD, "9a958a", 0.5)))
            beam(scene, (a, y, z1 - 1.1), (b, y, z1 - 1.1), (y1 - y0) / rows - 0.5, 2.2, tone)


def rails(scene, corners, z, high=25.0):
    """Two rails and a toe board over a deck, from corner to corner."""
    for a, b in zip(corners, corners[1:], strict=False):
        scene.thing(2, 1)
        beam(scene, (*a, z + 3.0), (*b, z + 3.0), 1.4, 6.0, BOARD) if abs(a[0] - b[0]) > 1 else beam(scene, (*a, z + 3.0), (*b, z + 3.0), 1.4, 6.0, BOARD)
        for up in (0.52, 1.0):
            bar(scene, (*a, z + high * up), (*b, z + high * up))


def fence(scene, a, b, high, seed, stripe=True):
    """Green boards on edge between two points (x, y), with a capping rail, battens, and a striped board along them."""
    chance = random.Random(seed)
    long = math.dist(a, b)
    ux, uy = (b[0] - a[0]) / long, (b[1] - a[1]) / long
    count = max(1, round(long / 31.0))
    for n in range(count):
        p, q = long * n / count + 0.25, long * (n + 1) / count - 0.25
        scene.thing(2, 1)
        tone = blend(GREEN, chance.choice((GREEN_LIGHT, GREEN_DARK)), chance.uniform(0.0, 0.3))
        beam(scene, (a[0] + ux * p, a[1] + uy * p, high / 2 + 0.6), (a[0] + ux * q, a[1] + uy * q, high / 2 + 0.6), 1.6, high - 1.2, tone)
    out = (uy, -ux)  # toward the viewer for a fence from west to east

    def rail(z, wide, tone, proud):
        scene.thing(2, 1)
        ends = [(p[0] + out[0] * proud, p[1] + out[1] * proud, z) for p in (a, b)]
        beam(scene, *ends, 1.6, wide, tone)

    rail(high, 3.0, GREEN_LIGHT, 0.9)
    rail(4.0, 4.4, GREEN_DARK, 0.9)
    if stripe:
        scene.thing(2.5, 1)
        ends = [(p[0] + out[0] * 1.9, p[1] + out[1] * 1.9) for p in (a, b)]
        striped(scene, *ends, high * 0.5, high * 0.5 + 9.0, 1.2, 7.0, 3.8)


def bucket(scene, at, color="4f6f86"):
    scene.thing(2.5, 1)
    scene.turned(at, [(2.6, 0.0), (3.5, 6.4), (3.7, 6.4), (3.7, 7.0), (3.1, 7.0), (3.0, 5.2)], color, 18)


def against_a_front(scene, floors=2):
    """On the upper sidewalk of a street running across: from curb to wall in three rows of poles up to the first floor over the ground
    floor, and from there on along the wall alone."""
    flat(scene)
    xs, rows, deck = (-47.0, 0.0, 47.0), (6.0, 57.0, 108.0), STOREY
    for x in xs:
        for y in rows:
            foot(scene, x, y)
    lift(scene, xs, rows, 1.6, deck, 1, 25.0)
    fence(scene, (-50.0, 107.0), (-50.0, 3.0), 60.0, 4, False)
    fence(scene, (50.0, 3.0), (50.0, 107.0), 60.0, 5, False)
    fence(scene, (-50.0, 3.0), (50.0, 3.0), 60.0, 3)
    for a, b in ((-47.0, 0.0), (0.0, 47.0)):
        cross(scene, (a, 57.0), (b, 57.0), 6.0, deck - 6.0)
    rails(scene, [(-47.0, 57.0), (-47.0, 6.0), (47.0, 6.0), (47.0, 57.0)], deck)
    for x in (-46.0, 46.0):
        lamp(scene, (x, 3.0, 62.0))
    # what lies on the lower deck
    for x, y, z, turn, seed in ((-33, 24, 0, 0.2, 1), (-31, 37, 0, -0.1, 2), (-32, 30, 5, 0.1, 3)):
        sack(scene, (x, y, deck + z), seed, turn, SACK_LIGHT)
    bucket(scene, (-14.0, 22.0, deck))
    on_deck(scene, deck, lambda s: bricks(s, (22.0, 28.0), (4, 4, 4), 6, 0.08))
    for n in range(1, floors):
        z0, z1 = STOREY * n, STOREY * (n + 1)
        lift(scene, xs, rows[1:], z0, z1, 7 + n, 25.0)
        cross(scene, (-47.0, 57.0), (0.0, 57.0), z0 + 4.0, z1 - 6.0)
        cross(scene, (0.0, 57.0), (47.0, 57.0), z0 + 4.0, z1 - 6.0)
        if n == floors - 1:
            rails(scene, [(-47.0, 108.0), (-47.0, 57.0), (47.0, 57.0), (47.0, 108.0)], z1)
            bucket(scene, (24.0, 74.0, z1), ORANGE)


def on_deck(scene, z, build):
    since = len(scene.lines)
    build(scene)
    for key, (points, _faces) in scene.parts.items():
        if key[0] >= since:
            points[:] = [(x, y, up + z) for x, y, up in points]


LOW, FENCE = 80.0, 40.0


def ladder(scene, foot, head, wide=9.0):
    """A ladder of wood from `foot` to `head`, its rungs level along x."""
    for side in (-wide / 2, wide / 2):
        scene.thing(2, 1)
        beam(scene, (foot[0] + side, foot[1], foot[2]), (head[0] + side, head[1], head[2]), 1.6, 2.4, "d9b45c")
    count = round(math.dist(foot, head) / 7.0)
    for k in range(1, count):
        t = k / count
        x, y, z = (p + (q - p) * t for p, q in zip(foot, head, strict=True))
        scene.thing(1.5, 0.5)
        scene.tube([(x - wide / 2, y, z), (x + wide / 2, y, z)], 0.8, "c39a48", 6)


def ends(scene, corners, z, chance):
    """The poles stand out over the rails by what was left of their length."""
    for x, y in corners:
        pole(scene, x, y, z, z + chance.uniform(6.0, 22.0))


def before_a_roof(scene):
    """On the lower sidewalk of a street running across: one lift between the wall and a fence at the curb. The edge of
    the roof lies over the lower 16 pixels of that sidewalk, so the lift stands that far from the wall."""
    flat(scene)
    xs, rows = (-47.0, 0.0, 47.0), (30.0, 78.0)
    fence(scene, (-50.0, 108.0), (50.0, 108.0), FENCE, 3, False)
    for x in xs:
        for y in rows:
            foot(scene, x, y)
    lift(scene, xs, rows, 1.6, LOW, 1, 25.0)
    fence(scene, (-50.0, 107.0), (-50.0, 27.0), FENCE, 4, False)
    fence(scene, (50.0, 27.0), (50.0, 107.0), FENCE, 5, False)
    fence(scene, (-50.0, 27.0), (50.0, 27.0), FENCE, 6)
    for a, b in ((-47.0, 0.0), (0.0, 47.0)):
        cross(scene, (a, 30.0), (b, 30.0), 6.0, LOW - 6.0)
    stack(scene, (-23.0, 56.0), 40.0, 30.0, 9, 2)
    stack(scene, (24.0, 58.0), 40.0, 24.0, 6, 3)
    rails(scene, [(-47.0, 30.0), (-47.0, 78.0), (47.0, 78.0), (47.0, 30.0)], LOW)
    for x, y, z, turn, seed in ((-33, 52, 0, 0.2, 1), (-31, 65, 0, -0.1, 2), (-32, 58, 5, 0.1, 3)):
        sack(scene, (x, y, LOW + z), seed, turn, SACK_LIGHT)
    bucket(scene, (-14.0, 48.0, LOW))
    on_deck(scene, LOW, lambda s: bricks(s, (18.0, 52.0), (4, 4, 4), 6, 0.08))
    ladder(scene, (37.0, 48.0, LOW), (37.0, 76.0, LOW + 58.0))
    ends(scene, [(x, y) for y in rows for x in xs], LOW + 25.0, random.Random(3))


def up(scene):
    """On a street running up: one lift over the whole sidewalk, 80 wide, fenced all round. y = 0 is the middle of its ground."""
    flat(scene)
    xs, rows = (-37.0, 0.0, 37.0), (-70.0, -23.0, 23.0, 70.0)
    for x in xs:
        for y in rows:
            foot(scene, x, y)
    fence(scene, (-39.0, 73.0), (39.0, 73.0), FENCE, 7)
    lift(scene, xs, rows, 1.6, LOW, 1, 25.0)
    fence(scene, (-39.0, 73.0), (-39.0, -73.0), FENCE, 4, False)
    fence(scene, (39.0, -73.0), (39.0, 73.0), FENCE, 5, False)
    fence(scene, (-39.0, -73.0), (39.0, -73.0), FENCE, 6)
    cross(scene, (-37.0, -70.0), (0.0, -70.0), 6.0, LOW - 6.0)
    cross(scene, (0.0, -70.0), (37.0, -70.0), 6.0, LOW - 6.0)
    stack(scene, (-19.0, -46.0), 30.0, 28.0, 9, 2)
    stack(scene, (19.0, -44.0), 30.0, 28.0, 6, 3)
    rails(scene, [(-37.0, 70.0), (37.0, 70.0)], LOW)
    rails(scene, [(-37.0, 70.0), (-37.0, -70.0), (37.0, -70.0), (37.0, 70.0)], LOW)
    for x, y, z, turn, seed in ((-22, -40, 0, 1.4, 1), (-9, -38, 0, 1.7, 2), (-15, -39, 5, 1.55, 3)):
        sack(scene, (x, y, LOW + z), seed, turn, SACK_LIGHT)
    bucket(scene, (20.0, -46.0, LOW), ORANGE)
    on_deck(scene, LOW, lambda s: bricks(s, (14.0, 18.0), (4, 5, 4), 6, 0.08))
    ladder(scene, (-20.0, 34.0, LOW), (-20.0, 68.0, LOW + 58.0))
    ends(scene, [(x, y) for y in rows for x in (xs[0], xs[-1])], LOW + 25.0, random.Random(4))


THINGS = {
    "scaffold_across_upper": against_a_front,
    "scaffold_across_lower": before_a_roof,
    "scaffold_up": up,
}
