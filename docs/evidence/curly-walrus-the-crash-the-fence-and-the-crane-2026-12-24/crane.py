"""The crane that shuts a street running across: a red truck crane on its four feet in the road, that lifts a new water tank up the front of
the house above onto its roof. What came with the tank and what the crane needs lies on both sidewalks, from wall to curb.

It stands behind the barriers of a shut street (`works.py`). On a street running up its arm would lie over the street's own length, so there
is none there, as today."""

import math

from pieces import BOARD, BOARD_DARK, BOARD_LIGHT, IRON, IRON_LIGHT, RUBBER, beam, blend, cone, flat, stack
from street import ACROSS_CURB, ACROSS_WALL

RED, RED_LIGHT, RED_DARK, CREAM = "b04a3c", "c4604f", "8d392f", "e8ddc8"
FRAME, STEEL, STEEL_LIGHT, GLASS = "3a3b40", "8f9798", "b4bab7", "55687a"
WOOD, WOOD_LIGHT, WOOD_DARK, ROOFING = "a37b54", "b58c62", "8a6645", "6f675d"
AXLES = (-72.0, -44.0, 40.0, 68.0)
TURN = (22.0, 0.0, 36.0)  # what the upper part turns on
TIP, HOOK = (-46.0, 146.0, 196.0), 142.0  # the head of the arm, and how high the hook hangs under it


def wheel(scene, x, y, side):
    scene.thing(3, 1)
    scene.tube([(x, y - 5, 12.5), (x, y + 5, 12.5)], 12.5, RUBBER, 28)
    scene.thing(1.5, 0.6)
    scene.tube([(x, y + side * 5, 12.5), (x, y + side * 5.8, 12.5)], 6.6, STEEL, 20)
    scene.tube([(x, y + side * 5.8, 12.5), (x, y + side * 6.6, 12.5)], 2.6, FRAME, 14)


def carrier(scene):
    """The truck, 7.6 m long and 2.4 m wide, its cab to the left."""
    scene.thing(4, 1.5)
    scene.box((-92, -26, 13), (92, 26, 24), FRAME, 0.8)
    for x in AXLES:
        for side in (-1, 1):
            wheel(scene, x, side * 24, side)
    scene.thing(5, 1.8)  # the low cab before the arm
    scene.box((-104, -29, 14), (-62, 29, 34), RED, 1.4)
    scene.box((-102, -28, 34), (-64, 28, 58), RED, 2.0)
    scene.thing(1, 0.6)
    scene.box((-97, -28.6, 38), (-83, -28.0, 53), GLASS)
    scene.box((-80, -28.6, 38), (-69, -28.0, 53), GLASS)
    scene.box((-102.8, -24, 38), (-102.0, 24, 53), GLASS)
    scene.thing(0, 0)
    scene.box((-103, -29.4, 24), (-62, -29.0, 28), CREAM)
    scene.thing(1, 0.6)
    scene.box((-105, -25, 18), (-103.6, -17, 23), "f0d99a")
    scene.box((-105, 17, 18), (-103.6, 25, 23), "f0d99a")
    scene.box((-86, -14, 58), (-78, 14, 61.5), "e79a2e")  # the amber bar on the roof
    scene.thing(4, 1.5)  # the deck over the wheels, a box for the slings and the steps up to it
    scene.box((-60, -28, 24), (94, 28, 29), RED_DARK, 0.8)
    scene.thing(3, 1)
    scene.box((56, -27, 29), (90, 27, 40), RED, 1.0)
    scene.thing(0, 0)
    for k in range(4):
        scene.box((-56 + 30 * k, -28.4, 25.4), (-44 + 30 * k, -28.0, 27.8), CREAM)


def outriggers(scene):
    """The four feet, out to the curbs on timber mats, that hold the crane level."""
    for x in (-54.0, 82.0):
        for side in (-1, 1):
            y = side * (ACROSS_CURB - 10)
            for k in range(4):
                scene.thing(2, 1)
                beam(scene, (x - 17, y + (k - 1.5) * 7.4, 2.0), (x + 17, y + (k - 1.5) * 7.4, 2.0), 6.8, 4.0, (BOARD, BOARD_LIGHT, BOARD, BOARD_DARK)[k])
            scene.thing(3, 1.2)
            scene.box((x - 5, min(side * 24, y + side * 5), 17), (x + 5, max(side * 24, y + side * 5), 26), RED, 0.5)
            scene.thing(2.5, 1)
            scene.tube([(x, y, 6), (x, y, 30)], 3.2, STEEL_LIGHT, 14)
            scene.turned((x, y, 4.0), [(10.0, 0.0), (10.0, 1.6), (4.0, 3.6), (0.1, 3.6)], STEEL, 20)


def arm(scene):
    """The upper part, the arm in three lengths that slide out of each other, the rope and the hook."""
    x0, y0, z0 = TURN
    scene.thing(4, 1.5)
    scene.turned((x0, y0, 29.0), [(21.0, 0.0), (21.0, 5.0), (18.0, 7.0), (0.1, 7.0)], FRAME, 32)
    way = math.atan2(TIP[1] - y0, TIP[0] - x0)
    c, s = math.cos(way), math.sin(way)

    def put(u, v, z):
        return x0 + c * u - s * v, y0 + s * u + c * v, z

    def block(low, high, color, line=(4, 1.5)):
        scene.thing(*line)
        (a, b, e), (f, g, h) = low, high
        points = [put(u, v, z) for z in (e, h) for u, v in ((a, b), (f, b), (f, g), (a, g))]
        scene.add(points, [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], color)

    block((-34, -18, z0), (14, 18, z0 + 9), RED)
    for v in (-17.0, 0.6):
        block((-46, v, z0 + 1), (-28, v + 16.4, z0 + 24), "8d8a84", (3, 1.2))  # its counterweight
    block((-6, 9, z0 + 9), (18, 25, z0 + 34), RED_LIGHT)  # where the one who leads it sits
    block((-3, 8.6, z0 + 17), (15, 9.0, z0 + 31), GLASS, (1, 0.6))
    block((18, 10.6, z0 + 14), (18.5, 23.4, z0 + 31), GLASS, (1, 0.6))
    foot, tip = put(-14.0, -3.0, z0 + 16), TIP
    long = math.dist(foot, tip)

    def along(t, up=0.0):
        k = t / long
        return tuple(a + (b - a) * k for a, b in zip(foot, tip, strict=True))[:2] + (foot[2] + (tip[2] - foot[2]) * k + up,)

    for a, b, wide, thick, color in ((0, 92, 14.0, 15.0, RED), (88, 158, 11.4, 12.2, RED_LIGHT), (154, long, 8.8, 9.6, CREAM)):
        scene.thing(4, 1.6)
        beam(scene, along(a), along(b), wide, thick, color)
        scene.thing(2.5, 1)
        beam(scene, along(b - 5), along(b), wide + 1.6, thick + 1.6, RED_DARK)
    scene.thing(3, 1)  # the ram that holds it up
    scene.tube([put(10, -3, z0 + 8), along(62, -7)], 4.0, FRAME, 14)
    scene.tube([put(14, -3, z0 + 18), along(66, -7)], 2.6, STEEL_LIGHT, 12)
    scene.thing(2.5, 1)
    scene.tube([(tip[0] - 5, tip[1], tip[2]), (tip[0] + 5, tip[1], tip[2])], 5.0, FRAME, 18)
    scene.thing(0.8, 0.5)
    for dx in (-1.6, 1.6):
        scene.tube([(tip[0] + dx, tip[1], tip[2] - 3), (tip[0] + dx, tip[1], HOOK + 9)], 0.55, FRAME, 6)
    scene.tube([along(4, 10), along(long, 8)], 0.5, FRAME, 6)
    scene.thing(2.5, 1)
    scene.box((tip[0] - 4, tip[1] - 3, HOOK), (tip[0] + 4, tip[1] + 3, HOOK + 10), "e8b64a", 0.8)


def tank(scene, at, r=25.0, high=46.0):
    """A water tank as those on the roofs: staves in iron hoops under a flat cone."""
    x, y, z = at
    count = 30
    for k in range(count):
        a, b = math.tau * k / count, math.tau * (k + 1) / count
        ring = [(x + q * math.cos(t), y + q * math.sin(t)) for q, t in ((r, a), (r, b), (r - 2, b), (r - 2, a))]
        scene.thing(4, 0.5)
        points = [(p, q, h) for h in (z, z + high) for p, q in ring]
        scene.add(points, [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], (WOOD, WOOD_LIGHT, WOOD, WOOD_DARK, WOOD)[k * 7 % 5])
    scene.thing(4, 1)
    scene.turned((x, y, z - 1.5), [(0.1, 0.0), (r - 1, 0.0), (r - 1, 1.5), (0.1, 1.5)], WOOD_DARK, 30)
    for h in (4.0, 12.0, 21.0, 31.0, 41.0):
        scene.thing(1.2, 0.6)
        scene.turned((x, y, z + h), [(r, 0.0), (r + 0.8, 0.2), (r + 0.8, 1.6), (r, 1.8)], IRON, 30)
    scene.thing(4, 1.5)
    scene.turned((x, y, z + high), [(r + 3, 0.0), (r + 3, 1.2), (2.0, 13.0), (0.1, 13.4)], ROOFING, 30, smooth=False)


def crane_across(scene):
    flat(scene)
    carrier(scene)
    outriggers(scene)
    arm(scene)
    low = HOOK - 30.0 - 46.0
    tank(scene, (TIP[0], TIP[1], low))
    for a in (0.6, 2.2, 3.8, 5.4):  # the slings under its foot, and up to the hook
        x, y = TIP[0] + 28.6 * math.cos(a), TIP[1] + 28.6 * math.sin(a)
        scene.thing(1, 0.6)
        scene.tube([(TIP[0], TIP[1], HOOK + 1), (x, y, low + 47.0), (TIP[0] + 26 * math.cos(a), TIP[1] + 26 * math.sin(a), low - 1.0)], 0.9, "e8b64a", 6)
    # On the upper sidewalk what the tank will stand on; on the lower one the crane's spare weights and mats, to the wall.
    stack(scene, (52.0, 104.0), 84.0, 30.0, 4, 5, 0.04, 3.4)
    stack(scene, (64.0, 158.0), 70.0, 34.0, 6, 6, -0.05, 3.0)
    for k, x in enumerate((-96.0, -118.0)):  # iron legs for it, lying
        scene.thing(2.5, 1)
        beam(scene, (x, 92.0 + 4 * k, 3.0), (x + 6, 178.0, 3.0), 5.0, 6.0, IRON_LIGHT)
        beam(scene, (x + 11, 96.0, 3.0), (x + 15, 180.0, 3.0), 5.0, 6.0, IRON)
    for x, y, count in ((-66.0, -104.0, 3), (-34.0, -104.0, 2), (-60.0, -164.0, 3), (-26.0, -160.0, 3)):
        for n in range(count):
            scene.thing(3, 1.2)
            scene.box((x - 14, y - 18, n * 11.0), (x + 14, y + 18, n * 11.0 + 10.4), blend("a8a398", "8d887e", 0.35 * n), 0.8)
            scene.thing(1, 0.6)
            scene.box((x - 4, y - 2, n * 11.0 + 10.4), (x + 4, y + 2, n * 11.0 + 12.0), IRON)
    stack(scene, (40.0, -106.0), 74.0, 34.0, 4, 7, 0.0, 4.0)
    stack(scene, (44.0, -160.0), 82.0, 30.0, 3, 8, 0.03, 4.0)
    for x, y in ((-112.0, -62.0), (108.0, -60.0), (-116.0, 60.0), (110.0, 62.0), (100.0, -120.0), (-104.0, -140.0)):
        cone(scene, (x, y))


THINGS = {"crane_across": crane_across}
assert ACROSS_WALL > 180.0
