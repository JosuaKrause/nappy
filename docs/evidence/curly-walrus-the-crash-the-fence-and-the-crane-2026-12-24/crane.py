"""The crane that shuts a street running across: a truck crane on its four feet in the road, that lifts a new water tank up the front of the
house above onto its roof. On the upper sidewalk lies what goes up after the tank: the iron stand it will rest on, the beams under it, its
pipes and a ladder. On the lower one lies what came down: the old tank's staves, its hoops and its lid; and what the crane brought.

It stands behind the barriers of a shut street (`works.py`). On a street running up its arm would lie over the street's own length, so there
is none there, as today. Its parts and where they sit are after photographs of truck cranes at work in American streets, looked at and not kept:
the red truck with its gray deck, the cream upper part with the cab, the engine behind louvers and the slabs of the counterweight, the red and
white stripes on whatever sticks out."""

import math
import random

from pieces import BOARD, BOARD_DARK, BOARD_LIGHT, IRON, IRON_LIGHT, RUBBER, beam, blend, clipped, cone, flat, turned
from street import ACROSS_CURB, ACROSS_WALL

RED, RED_LIGHT, RED_DARK, CREAM, CREAM_DARK = "b04a3c", "c4604f", "8d392f", "e8ddc8", "cbbfa8"
FRAME, STEEL, STEEL_LIGHT, GLASS, GLASS_LIGHT = "3a3b40", "8f9798", "b4bab7", "4f6274", "8fa5b0"
DECK, DECK_LIGHT, HOLLOW, AMBER, YELLOW, STRIPE = "6d7275", "868b8c", "26252a", "e79a2e", "e8b64a", "c4503c"
WOOD, WOOD_LIGHT, WOOD_DARK, ROOFING = "a37b54", "b58c62", "8a6645", "6f675d"
OLD_WOOD, RUST = ("8d8172", "7c7164", "9b8f7f", "6f6459"), "84583f"
AXLES = (-74.0, -46.0, 40.0, 68.0)
FEET = (-56.0, 84.0)
TURN = (22.0, 0.0, 36.0)  # what the upper part turns on
TIP, HOOK = (-46.0, 146.0, 196.0), 142.0  # the head of the arm, and how high the hook hangs under it


class Frame:
    """A place to build from: `at` in the scene, turned by `way`."""

    def __init__(self, scene, at=(0.0, 0.0, 0.0), way=0.0):
        self.scene, self.at, self.way = scene, at, way

    def put(self, u, v, z):
        x, y = turned((u, v), self.way)
        return self.at[0] + x, self.at[1] + y, self.at[2] + z

    def block(self, low, high, color, line=(3, 1.2), top=None):
        """A box between two corners. `top` draws its upper face in by so much on each side: (west, east, south, north)."""
        if line:
            self.scene.thing(*line)
        (a, b, c), (d, e, f) = low, high
        w, x, y, z = top or (0, 0, 0, 0)
        points = [self.put(*p) for p in ((a, b, c), (d, b, c), (d, e, c), (a, e, c), (a + w, b + y, f), (d - x, b + y, f), (d - x, e - z, f), (a + w, e - z, f))]
        self.scene.add(points, [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], color)

    def tube(self, path, r, color, sides=10, line=(2, 0.8)):
        if line:
            self.scene.thing(*line)
        self.scene.tube([self.put(*p) for p in path], r, color, sides)

    def stripes(self, a, b, low, high, out, wide=5.0):
        """Red and white stripes aslant on an upright plate from `a` to `b` (u, v), `out` before it."""
        long, way = math.dist(a, b), math.atan2(b[1] - a[1], b[0] - a[0])
        nu, nv = math.sin(way) * out, -math.cos(way) * out

        def at(t, z):
            return self.put(a[0] + math.cos(way) * t + nu, a[1] + math.sin(way) * t + nv, z)

        self.scene.thing(1, 0.8)
        self.scene.add([at(0, low), at(long, low), at(long, high), at(0, high)], [(0, 1, 2, 3)], CREAM)
        nu, nv = nu * 1.15, nv * 1.15
        self.scene.thing(0, 0)
        lean = (high - low) * 0.8
        t = -lean
        while t < long:
            ring = clipped([(t, low), (t + wide, low), (t + wide + lean, high), (t + lean, high)], 0.0, long)
            if len(ring) > 2:
                self.scene.add([at(p, z) for p, z in ring], [tuple(range(len(ring)))], STRIPE)
            t += wide * 2


def wheel(scene, x, side):
    y = side * 24
    scene.thing(3, 1)
    scene.tube([(x, y - 5.5, 12.5), (x, y + 5.5, 12.5)], 12.5, RUBBER, 32)
    scene.thing(1.2, 0.8)
    scene.tube([(x, y + side * 5.5, 12.5), (x, y + side * 6.0, 12.5)], 7.6, CREAM, 24)
    scene.thing(0.8, 0.6)
    scene.tube([(x, y + side * 6.0, 12.5), (x, y + side * 6.3, 12.5)], 4.9, CREAM_DARK, 20)
    scene.tube([(x, y + side * 6.3, 12.5), (x, y + side * 8.4, 12.5)], 2.5, RED_DARK, 14)
    scene.thing(0, 0)
    for k in range(8):
        a = math.tau * k / 8
        scene.ball((x + 6.2 * math.cos(a), y + side * 6.2, 12.5 + 6.2 * math.sin(a)), (0.7, 0.4, 0.7), IRON, around=8, down=6)


def driver_cab(scene):
    """The low cab before the arm: a slanted windshield, doors with their handles, steps and rails, mirrors, wipers, lamps."""
    on = Frame(scene)
    on.block((-107, -29, 13), (-64, 29, 36), RED, (5, 1.6))
    on.block((-106, -28.4, 36), (-66, 28.4, 57), RED, (5, 1.6), (6, 0, 1.2, 1.2))
    on.block((-101, -27.6, 57), (-66, 27.6, 59), RED_LIGHT, (2, 0.8), (1, 1, 1, 1))
    for v, n in ((-28.9, 1), (28.9, -1)):  # the windows, set in dark rubber
        for a, b in ((-100.5, -86.0), (-83.0, -70.0)):
            scene.thing(1, 0.6)
            scene.add([on.put(a, v, 38.0), on.put(b, v, 38.0), on.put(b, v + n * 1.0, 54.0), on.put(a + (2.6 if a < -90 else 0), v + n * 1.0, 54.0)], [(0, 1, 2, 3)], HOLLOW)
            scene.thing(0, 0)
            scene.add([on.put(a + 1, v - n * 0.3, 39.2), on.put(b - 1, v - n * 0.3, 39.2), on.put(b - 1, v + n * 0.6, 52.8), on.put(a + (3.4 if a < -90 else 1), v + n * 0.6, 52.8)], [(0, 1, 2, 3)], GLASS)
            scene.add([on.put(a + 3, v - n * 0.5, 39.6), on.put(a + 5.4, v - n * 0.5, 39.6), on.put(a + 9.6, v + n * 0.4, 52.4), on.put(a + 7.2, v + n * 0.4, 52.4)], [(0, 1, 2, 3)], GLASS_LIGHT)
    scene.thing(1, 0.6)  # the windshield
    scene.add([(-106.6, -25, 38), (-106.6, 25, 38), (-101.4, 24, 55), (-101.4, -24, 55)], [(0, 1, 2, 3)], GLASS)
    for side in (-1, 1):
        y = side * 29.3
        for x in (-85.0, -68.4):  # the door's gaps
            on.block((x - 0.4, y - 0.2, 16), (x + 0.4, y + 0.2, 55), RED_DARK, (0, 0))
        on.block((-83.6, y - 0.4, 31), (-79.0, y + 0.4, 32.6), HOLLOW, (0, 0.4))
        on.block((-105, y - 0.2, 25), (-86, y + 0.2, 28), CREAM, (0, 0))
        on.block((-84, y - 0.2, 25), (-69, y + 0.2, 28), CREAM, (0, 0))
        for z in (6.0, 12.0):  # the steps and the rail beside the door
            on.block((-68, side * 29 - 2.4, z), (-59, side * 29 + 2.4, z + 1.4), STEEL, (1.5, 0.8))
        on.tube([(-66, side * 30.6, 27), (-66, side * 31.6, 29), (-66, side * 31.6, 50), (-66, side * 30.0, 52)], 0.8, STEEL_LIGHT, 8, (1.2, 0.6))
        on.tube([(-104, side * 28, 53), (-109, side * 33, 53), (-109, side * 33, 38), (-105, side * 29, 38)], 0.7, IRON, 8, (1.2, 0.6))  # a mirror
        on.block((-110.4, side * 33 - 2.6, 40), (-108.2, side * 33 + 2.6, 51), HOLLOW, (2, 0.8))
        on.block((-108.6, side * 22 - 4, 17), (-106.8, side * 22 + 4, 22.5), "f0d99a", (1, 0.6))
        on.block((-108.4, side * 28 - 1.4, 17), (-105.0, side * 28 + 1.6, 22.5), AMBER, (1, 0.6))
        scene.thing(2, 1)  # two beacons
        scene.turned((-92, side * 21, 59), [(3.4, 0.0), (3.4, 1.4), (2.9, 1.6)], IRON, 16)
        scene.turned((-92, side * 21, 60.6), [(2.9, 0.0), (2.9, 3.0), (1.8, 4.6), (0.1, 5.0)], AMBER, 16)
    on.block((-111, -30, 8), (-106, 30, 16), CREAM, (3, 1))  # the bumper
    on.stripes((-111, -30), (-104, -30), 8, 16, 0.3, 2.6)
    on.block((-88, -11, 59), (-72, 11, 62), "c9c2b3", (2, 0.8), (1, 1, 1, 1))  # the cooler on the roof with its grille
    for n in range(4):
        on.block((-86 + n * 3.6, -8.4, 62.0), (-84.4 + n * 3.6, 8.4, 62.3), "6f6a62", (0, 0))
    for y in (-12.0, 10.0):  # wipers
        on.tube([(-107.0, y, 38.5), (-104.0, y + 7, 48.0)], 0.4, HOLLOW, 6, (0, 0))


def deck(scene, chance):
    """The truck from behind its cab to its tail: frame, mudguards, tanks, boxes, and a deck of ribbed plate."""
    on = Frame(scene)
    on.block((-64, -20, 13), (96, 20, 24), FRAME, (4, 1.5))
    for x in AXLES:
        for side in (-1, 1):
            wheel(scene, x, side)
    for a, b in ((-61.5, -30.0), (25.0, 84.0)):  # mudguards, whose ends come down behind the tires
        for side in (-1, 1):
            low, high = sorted((side * 17.0, side * 30.4))
            on.block((a, low, 25.6), (b, high, 28.4), RED_DARK, (3, 1))
            for x in (a, b):
                on.block((x - 1.0, low + 2, 13.0 if x == b else 18.0), (x + 1.0, high, 26), HOLLOW, (1.5, 0.8))
    on.block((-64, -26, 28.4), (96, 26, 31.0), DECK, (4, 1.4))
    for side in (-1, 1):
        on.block((-64, side * 26 - 1.2, 28.0), (96, side * 26 + 1.2, 32.0), RED, (1.5, 0.8))
    scene.thing(0, 0)
    for n in range(26):  # the ribs of the plate
        x = -61 + n * 6.1
        on.block((x, -23, 31.0), (x + 1.2, 23, 31.25), DECK_LIGHT, None)
    # South side: the fuel tank in its straps, and the boxes the slings and shackles travel in. The north side has the same.
    for side in (-1, 1):
        on.tube([(-27, side * 24, 17.0), (-3, side * 24, 17.0)], 7.6, STEEL, 24, (3, 1))
        for x in (-22, -8):
            on.tube([(x - 0.9, side * 24, 17.0), (x + 0.9, side * 24, 17.0)], 7.9, IRON, 24, (0, 0.6))
        on.block((1, min(side * 14, side * 30), 9.5), (22, max(side * 14, side * 30), 25), RED, (3, 1))
        y = side * 30.2
        on.block((2.4, y - 0.2, 11), (11, y + 0.2, 23.4), RED_LIGHT, (0, 0.8))
        on.block((12.2, y - 0.2, 11), (20.6, y + 0.2, 23.4), RED_LIGHT, (0, 0.8))
        for x in (6.8, 16.4):
            on.block((x - 1.6, y - 0.5, 19.4), (x + 1.6, y + 0.5, 21.0), HOLLOW, (0, 0))
    # On the deck: the exhaust, a spare tire, a box, a coil of rope, slings.
    on.tube([(-58, 19, 31), (-58, 19, 60), (-60, 19, 64)], 2.6, STEEL, 14, (3, 1))
    on.tube([(-58, 19, 38), (-58, 19, 55)], 3.4, STEEL_LIGHT, 14, (1.5, 0.8))
    on.tube([(-47, -10, 31), (-47, -10, 38)], 12.0, RUBBER, 30, (3, 1))
    on.tube([(-47, -10, 38), (-47, -10, 38.5)], 6.6, CREAM, 22, (0.8, 0.8))
    on.tube([(-47, -10, 38.5), (-47, -10, 39.0)], 2.6, IRON, 14, (0, 0.6))
    on.block((62, -22, 31), (90, -4, 41), RED, (3, 1.2), (0.8, 0.8, 0.8, 0.8))
    on.block((63.5, -20.6, 41), (88.5, -5.4, 41.6), RED_LIGHT, (0, 0.8))
    for x in (69, 83):
        on.block((x - 1.2, -22.5, 36), (x + 1.2, -21.8, 40.4), STEEL_LIGHT, (0, 0.4))
    for k in range(4):
        r = 8.5 - 0.3 * k
        ring = [(78 + r * math.cos(math.tau * n / 24), 11 + r * math.sin(math.tau * n / 24), 32.2 + 1.7 * k) for n in range(25)]
        on.tube(ring, 1.1, (YELLOW, "d3a13e")[k % 2], 6, (1.5, 0.7))
    # Its tail: lamps, stripes, a ladder up.
    on.block((95, -29, 12), (98, 29, 20), CREAM, (3, 1))
    on.stripes((92.5, -26.6), (98, -26.6), 20.5, 28, 0.3, 2.6)
    for side in (-1, 1):
        on.block((97, side * 24 - 4, 21), (98.8, side * 24 + 4, 25.5), "c4362c", (1.5, 0.6))
    for x in (-26, 0, 27, 56, 84):
        on.block((x - 1.2, -27.7, 29.0), (x + 1.2, -27.1, 30.8), AMBER, (0, 0))
    for _ in range(26):  # scuffs down to the primer, dust along its foot
        x, z = chance.uniform(-60, 92), chance.choice((28.2, 31.2))
        on.block((x, -27.5, z), (x + chance.uniform(1.0, 3.6), -26.2, z + 0.7), chance.choice((RED_DARK, "a9826d")), None)


def outriggers(scene):
    """The four feet that hold the crane level: a beam out of its box, a jack, a plate, and mats of timber under it."""
    on = Frame(scene)
    for x in FEET:
        for side in (-1, 1):
            y = side * (ACROSS_CURB - 10)
            for layer, count in ((0, 4), (1, 3)):
                for k in range(count):
                    scene.thing(2, 1)
                    off = (k - (count - 1) / 2) * 7.6
                    a, b = ((x - 18, y + off), (x + 18, y + off)) if layer == 0 else ((x + off, y - 13), (x + off, y + 13))
                    beam(scene, (*a, 2.0 + 4 * layer), (*b, 2.0 + 4 * layer), 7.0, 3.8, (BOARD, BOARD_DARK, BOARD_LIGHT, BOARD)[(k + layer) % 4])
            low, high = sorted((side * 21, y - side * 8))
            on.block((x - 6.4, low, 15), (x + 6.4, high, 28), RED, (3, 1.2))
            low, high = sorted((y - side * 8, y + side * 6))
            on.block((x - 4.8, low, 17), (x + 4.8, high, 26), CREAM, (3, 1.2))
            on.stripes((x - 6.4, min(y - 8 * side, y + 6 * side)) if side < 0 else (x - 6.4, 21.0), (x + 6.4, min(y - 8 * side, y + 6 * side)) if side < 0 else (x + 6.4, 21.0), 15.5, 27.5, 0.5, 3.0)
            on.tube([(x, y, 10), (x, y, 20)], 2.4, STEEL_LIGHT, 14, (2, 0.8))
            on.tube([(x, y, 16), (x, y, 33)], 4.0, RED_DARK, 16, (2.5, 1))
            on.tube([(x, y, 33), (x, y, 34.5)], 2.8, IRON_LIGHT, 12, (1.2, 0.6))
            on.tube([(x + 4.0, y, 31), (x + 7.0, y - side * 5, 30), (x + 5.5, y - side * 16, 28.6)], 0.8, HOLLOW, 6, (1, 0.5))
            scene.thing(2.5, 1)
            scene.turned((x, y, 8.0), [(9.6, 0.0), (9.6, 1.4), (4.2, 3.4), (0.1, 3.4)], STEEL, 20)


def upper(scene, chance):
    """What turns: the ring, the cab of the one who leads it, the engine behind its louvers, the winch and the counterweight."""
    x0, y0, z0 = TURN
    way = math.atan2(TIP[1] - y0, TIP[0] - x0)
    on = Frame(scene, (x0, y0, 0.0), way)
    scene.thing(3, 1.2)
    scene.turned((x0, y0, 31.0), [(21.0, 0.0), (21.0, 2.6), (19.0, 3.0), (19.0, 5.0), (0.1, 5.0)], FRAME, 40)
    scene.thing(0, 0)
    for k in range(20):
        a = math.tau * k / 20
        scene.ball((x0 + 20.0 * math.cos(a), y0 + 20.0 * math.sin(a), 33.8), (0.8, 0.8, 0.6), STEEL_LIGHT, around=8, down=6)
    on.block((-34, -17, z0), (18, 17, z0 + 6), CREAM_DARK, (3, 1.2))
    # The engine, north of the arm's foot, and the oil tank on the other side.
    on.block((-30, -19, z0 + 6), (6, -7, z0 + 25), CREAM, (4, 1.4), (1, 1, 1, 1))
    scene.thing(0, 0)
    for k in range(7):
        on.block((-26 + k * 4.0, -17, z0 + 25), (-24 + k * 4.0, -9, z0 + 25.3), "77726a", None)
        on.block((-26 + k * 4.0, -19.3, z0 + 10), (-24 + k * 4.0, -18.9, z0 + 20), "77726a", None)
    on.block((-30, 6, z0 + 6), (-8, 17, z0 + 17), CREAM, (3, 1.2), (1, 1, 1, 1))
    on.tube([(-20, 11, z0 + 17), (-20, 11, z0 + 19)], 2.4, IRON, 12, (1.5, 0.6))
    # The winch with its rope.
    for v in (-6.4, 6.0):
        on.block((-31, v, z0 + 6), (-17, v + 1.6, z0 + 21), RED, (2.5, 1))
    on.tube([(-24, -5, z0 + 14), (-24, 6, z0 + 14)], 6.0, IRON_LIGHT, 22, (2, 0.8))
    for k in range(5):
        on.tube([(-24, -4 + k * 2.1, z0 + 14), (-24, -3.0 + k * 2.1, z0 + 14)], 6.4, "4b4844", 22, (0, 0.5))
    # The counterweight: four slabs hung on its tail, each with the eyes it is lifted by, stripes at its ends.
    for k in range(4):
        z = z0 - 2 + k * 6.4
        on.block((-49 + 0.8 * k, -24, z), (-34, 24, z + 5.8), ("a7a196", "b3ada1", "a29c91", "b9b3a7")[k], (3, 1.6), (0.6, 0, 0.6, 0.6))
        for v in (-15.0, 15.0):
            on.block((-49.6 + 0.8 * k, v - 2.2, z + 1.4), (-48.0 + 0.8 * k, v + 2.2, z + 4.4), HOLLOW, (0, 0.5))
    for v in (-13.0, 13.0):
        on.block((-44, v - 2.6, z0 + 23.6), (-39, v + 2.6, z0 + 25.2), IRON, (1.2, 0.6))
        on.tube([(-41.5, v - 1.8, z0 + 25), (-41.5, v - 1.4, z0 + 28.4), (-41.5, v + 1.4, z0 + 28.4), (-41.5, v + 1.8, z0 + 25)], 0.7, STEEL_LIGHT, 8, (1, 0.5))
    on.stripes((-46.6, 24), (-46.6, 16.5), z0 + 5.0, z0 + 22.6, 1.2, 3.0)
    on.stripes((-46.6, -16.5), (-46.6, -24), z0 + 5.0, z0 + 22.6, 1.2, 3.0)
    # The cab: glass all round in a cream frame, its door on the side that is seen.
    a, b, c, d, foot, high = -7.0, 21.0, 18.0, 33.0, z0 + 1.0, z0 + 35.0
    on.block((a, c, foot), (b, d, foot + 13), CREAM, (4, 1.4))
    on.block((a + 1, c + 1, foot + 13), (b - 1, d - 1, high - 2), HOLLOW, (2, 0.8), (0, 5, 0, 0))
    on.block((a - 0.6, c - 0.6, high - 2.4), (b - 4.4, d + 0.6, high), CREAM, (3, 1), (1, 1, 1, 1))
    on.block((a + 6, c + 3.4, high), (b - 9, d - 3.4, high + 0.3), GLASS, (0, 0.8))
    for u in (a + 0.9, a + 11.5):  # posts and panes on the side
        on.block((u - 0.9, d - 1.2, foot + 13), (u + 0.9, d + 0.1, high - 2), CREAM, (0, 0.6))
    on.tube([(b - 1.0, d - 0.6, foot + 13), (b - 5.8, d - 0.6, high - 2)], 1.0, CREAM, 8, (0, 0.6))
    scene.thing(0, 0)
    for u, w in ((a + 2.4, a + 10.2), (a + 13.0, a + 19.4)):
        on.block((u, d - 0.9, foot + 14.4), (w, d - 0.7, high - 3.4), GLASS, None)
        scene.add([on.put(u + 1.0, d - 0.6, foot + 15), on.put(u + 2.8, d - 0.6, foot + 15), on.put(u + 6.0, d - 0.6, high - 4), on.put(u + 4.2, d - 0.6, high - 4)], [(0, 1, 2, 3)], GLASS_LIGHT)
    on.block((a + 0.7, c + 2.4, foot + 14.4), (a + 0.9, d - 2.4, high - 3.4), GLASS, None)
    on.block((a + 1.6, d - 0.1, foot + 1.2), (a + 11.0, d + 0.2, foot + 12.2), "f2eada", (0, 0.8))
    on.block((a + 9.0, d + 0.1, foot + 9.0), (a + 10.4, d + 0.7, foot + 10.4), HOLLOW, (0, 0))
    on.block((a - 3, d - 0.4, foot - 1), (a + 13, d + 5, foot + 0.4), DECK_LIGHT, (1.5, 0.8))  # a step and a rail before the door
    on.tube([(a - 2.4, d + 4.6, foot), (a - 2.4, d + 4.6, foot + 15), (a + 1.6, d + 4.6, foot + 15), (a + 1.6, d + 4.6, foot)], 0.7, YELLOW, 8, (1, 0.5))
    x, y, z = on.put(a + 2.6, c + 3.0, high)
    scene.thing(1.5, 0.7)
    scene.turned((x, y, z), [(2.2, 0.0), (2.2, 2.6), (1.2, 4.0), (0.1, 4.2)], AMBER, 14)
    for u, v in ((0, -7.6), (4, 5.9), (8, 5.9)):  # hoses to the ram
        on.tube([(-10, v, z0 + 12), (-2 + u, v * 1.1, z0 + 22 + u * 0.4), (8 + u, v * 0.7, z0 + 13)], 0.8, HOLLOW, 7, (1, 0.5))
    assert chance


def arm(scene):
    """The arm: four lengths that slide out of each other, plated and flanged, the ram under it, the small arm folded along it, the head with its
    sheaves, the ropes and the hook block."""
    x0, y0, z0 = TURN
    way = math.atan2(TIP[1] - y0, TIP[0] - x0)
    base = Frame(scene, (x0, y0, 0.0), way)
    foot, tip = base.put(-16.0, -0.5, z0 + 19), TIP
    long = math.dist(foot, tip)
    ahead = [(q - p) / long for p, q in zip(foot, tip, strict=True)]
    side = (-math.sin(way), math.cos(way), 0.0)
    over = (ahead[1] * side[2] - ahead[2] * side[1], ahead[2] * side[0] - ahead[0] * side[2], ahead[0] * side[1] - ahead[1] * side[0])
    if over[2] < 0:
        over = tuple(-v for v in over)

    def at(t, v=0.0, up=0.0):
        """`t` along the arm, `v` to its side, `up` out of its upper face."""
        return tuple(p + ahead[n] * t + side[n] * v + over[n] * up for n, p in enumerate(foot))

    def length(a, b, half, deep, color, light, line=(4, 1.6)):
        """One length with six sides, its belly drawn in, flanges along its two upper edges."""
        ring = [(-half, deep), (half, deep), (half, -deep * 0.35), (half * 0.55, -deep), (-half * 0.55, -deep), (-half, -deep * 0.35)]
        points = [at(t, v, u) for t in (a, b) for v, u in ring]
        scene.thing(*line)
        scene.add(points, [tuple(range(6))[::-1], tuple(range(6, 12)), *((k, (k + 1) % 6, 6 + (k + 1) % 6, 6 + k) for k in range(6))], color)
        for s in (-1, 1):
            scene.thing(0, 0.7)
            beam(scene, at(a, s * (half - 0.7), deep + 0.3), at(b, s * (half - 0.7), deep + 0.3), 1.4, 0.7, light)
            beam(scene, at(a, s * (half + 0.2), deep * 0.1), at(b, s * (half + 0.2), deep * 0.1), 0.7, 1.4, light)
        scene.thing(2.5, 1)  # the collar at its end, with the pads the next one slides on
        points = [at(t, v * 1.16, u * 1.16) for t in (b - 5, b) for v, u in ring]
        scene.add(points, [tuple(range(6))[::-1], tuple(range(6, 12)), *((k, (k + 1) % 6, 6 + (k + 1) % 6, 6 + k) for k in range(6))], RED_DARK)
        for s in (-0.5, 0.5):
            scene.thing(0, 0.6)
            beam(scene, at(b - 4, s * half, deep * 1.16 + 0.3), at(b - 1, s * half, deep * 1.16 + 0.3), 2.2, 0.6, STEEL_LIGHT)

    length(0, 84, 7.4, 7.6, RED, RED_LIGHT)
    length(82, 132, 6.2, 6.4, RED_LIGHT, "d47a68")
    length(130, 172, 5.1, 5.3, CREAM_DARK, CREAM)
    length(170, long - 6, 4.1, 4.3, CREAM, "f4ecdc")
    scene.thing(0, 0)
    for t in range(14, 78, 16):  # the welds between its plates, and the marks of its length on the inner ones
        beam(scene, at(t, -7.2, 7.8), at(t, 7.2, 7.8), 0.8, 0.4, RED_DARK)
    for t in range(138, int(long) - 16, 8):
        half = 2.6
        beam(scene, at(t, -half, 5.6), at(t, half, 5.6), 1.0, 0.4, "6f675d")
    # The small arm, a lattice, folded along the first length.
    rails = [(7.0 + 3.2, 5.0), (7.0 + 9.0, 5.0), (7.0 + 6.0, -1.0)]
    for v, u in rails:
        scene.thing(1.5, 0.7)
        scene.tube([at(16, v, u), at(80, v, u)], 0.8, YELLOW, 7)
    for k in range(9):
        t = 16 + k * 7.1
        scene.thing(0.8, 0.5)
        scene.tube([at(t, *rails[k % 2]), at(t + 7.1, *rails[(k + 1) % 2])], 0.5, "d3a13e", 6)
        scene.tube([at(t, *rails[k % 2]), at(t + 3.5, *rails[2])], 0.5, "d3a13e", 6)
    # The ram: a red barrel, a bright rod.
    p, q = base.put(9, -0.5, z0 + 8), at(74, 0.0, -8.0)
    middle = tuple(a + (b - a) * 0.62 for a, b in zip(p, q, strict=True))
    scene.thing(3, 1)
    scene.tube([p, middle], 4.6, RED_DARK, 18)
    scene.thing(2, 0.8)
    scene.tube([middle, q], 2.8, "d3d8d6", 14)
    # The head: two plates with the sheaves between them, a lamp, and the ropes along the arm and down.
    for v in (-4.6, 4.6):
        scene.thing(2.5, 1)
        points = [at(t, v + w, u) for w in (-0.6, 0.6) for t, u in ((long - 12, 4.4), (long + 1, 6.4), (long + 4, 0.0), (long - 1, -6.6), (long - 12, -4.4))]
        scene.add(points, [tuple(range(5))[::-1], tuple(range(5, 10)), *((k, (k + 1) % 5, 5 + (k + 1) % 5, 5 + k) for k in range(5))], RED)
    for t, u, r in ((long - 0.6, 3.4, 3.8), (long, -1.6, 4.4)):
        scene.thing(1.5, 0.7)
        scene.tube([at(t, -3.4, u), at(t, 3.4, u)], r, IRON_LIGHT, 20)
    scene.thing(1.5, 0.7)
    scene.ball(at(long - 5, 0.0, 8.0), (1.8, 1.8, 1.8), "d8443a", around=12, down=8)
    for v in (-1.6, 1.6):
        scene.thing(0.8, 0.5)
        scene.tube([base.put(-24, v, z0 + 20), at(20, v, 10.6), at(long - 1, v, 7.4)], 0.55, "4b4844", 6)


def hook_block(scene, at):
    """The block the ropes run round: two yellow cheeks with black stripes, three sheaves, a swivel and the hook."""
    x, y, z = at
    on = Frame(scene, at)
    for v in (-3.4, 2.4):
        on.block((-4.6, v, 6.0), (4.6, v + 1.0, 18.0), YELLOW, (2.5, 1), (1.4, 1.4, 0, 0))
    scene.thing(0, 0)
    for k in range(3):
        low = 7.0 + k * 3.8
        scene.add([on.put(-4.2, -3.6, low), on.put(4.2, -3.6, low + 2.0), on.put(4.0, -3.6, low + 3.6), on.put(-4.2, -3.6, low + 1.6)], [(0, 1, 2, 3)], "2f2c30")
    for v in (-1.6, 0.0, 1.6):
        on.tube([(0, v - 0.6, 13.0), (0, v + 0.6, 13.0)], 5.2, IRON_LIGHT, 20, (1, 0.6))
    on.tube([(0, 0, 6.5), (0, 0, 2.4)], 1.7, IRON, 12, (1.5, 0.8))
    path = [(0.0, 0.0, 3.0)] + [(3.0 * math.sin(a), 0.0, -1.4 + 3.0 * math.cos(a)) for a in (0.0, 0.7, 1.5, 2.3, 3.1, 3.9, 4.6)]
    scene.thing(1.5, 0.8)
    scene.tube([on.put(*p) for p in path], 1.1, STEEL, 9)
    assert x + y + z


def tank(scene, at, r=25.0, high=46.0):
    """A water tank as those on the roofs: staves in iron hoops with their bolts, a hatch in its flat cone, the stub its pipe goes on."""
    x, y, z = at
    count = 34
    chance = random.Random(6)
    for k in range(count):
        a, b = math.tau * k / count, math.tau * (k + 1) / count
        ring = [(x + q * math.cos(t), y + q * math.sin(t)) for q, t in ((r, a), (r, b), (r - 2, b), (r - 2, a))]
        scene.thing(4, 0.6)
        points = [(p, q, h) for h in (z, z + high) for p, q in ring]
        scene.add(points, [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], chance.choice((WOOD, WOOD_LIGHT, WOOD, WOOD_DARK, blend(WOOD, WOOD_LIGHT, 0.5))))
    scene.thing(4, 1)
    scene.turned((x, y, z - 1.5), [(0.1, 0.0), (r - 1, 0.0), (r - 1, 1.5), (0.1, 1.5)], WOOD_DARK, 30)
    for n, h in enumerate((3.0, 9.0, 16.0, 24.0, 33.0, 42.0)):
        scene.thing(1.2, 0.6)
        scene.turned((x, y, z + h), [(r, 0.0), (r + 0.8, 0.2), (r + 0.8, 1.5), (r, 1.7)], IRON, 34)
        a = -1.9 + 0.35 * (n % 3)
        scene.thing(1, 0.6)
        scene.ball((x + (r + 1.2) * math.cos(a), y + (r + 1.2) * math.sin(a), z + h + 0.8), (1.6, 1.2, 1.3), IRON_LIGHT, around=10, down=8)
    scene.thing(4, 1.5)
    scene.turned((x, y, z + high), [(r + 3, 0.0), (r + 3, 1.2), (2.0, 13.0), (0.1, 13.4)], ROOFING, 12, smooth=False)
    scene.thing(2, 1)
    on = Frame(scene, (x + 5, y - 13, z + high + 5.0), 0.0)
    on.block((-4.5, -3.5, 0), (4.5, 3.5, 3.4), WOOD_DARK, (2, 1), (0.4, 0.4, 0.4, 0.4))


def goes_up(scene, chance):
    """On the upper sidewalk: the iron stand the tank will rest on, laid out flat, the beams under it, its pipes and a ladder."""
    for k, x in enumerate((-104.0, -78.0)):  # two sides of the stand, each two legs with their braces
        z, color = 2.6 + 0.4 * k, (IRON, "4c5557")[k]
        legs = [((x - 9, 88), (x - 6, 178)), ((x + 9, 88), (x + 6, 178))]
        for (a, b), (c, d) in legs:
            scene.thing(2.5, 1)
            beam(scene, (a, b, z), (c, d, z), 4.4, 4.4, color)
        for b, d in ((92, 128), (132, 172)):
            scene.thing(1.5, 0.8)
            scene.tube([(x - 8, b, z + 2), (x + 8, d, z + 2)], 0.9, IRON_LIGHT, 8)
            scene.tube([(x + 8, b, z + 3), (x - 8, d, z + 3)], 0.9, IRON_LIGHT, 8)
        for y in (89, 130, 177):
            scene.thing(2, 0.8)
            beam(scene, (x - 9, y, z + 2.6), (x + 9, y, z + 2.6), 3.6, 2.4, IRON_LIGHT)
    # The beams for its floor: one layer crosswise on another, tied with a yellow strap.
    for y in (120.0, 150.0):
        scene.thing(2, 1)
        beam(scene, (44, y, 2.2), (100, y, 2.2), 4.0, 4.0, BOARD_DARK)
    for layer, count in ((0, 7), (1, 6), (2, 3)):
        for n in range(count):
            x = 50 + n * 7.6 + 1.6 * layer
            slip = chance.uniform(-3, 3)
            scene.thing(2.5, 1.2)
            beam(scene, (x, 106 + slip, 7.0 + 6.4 * layer), (x + 1.5, 176 + slip, 7.0 + 6.4 * layer), 6.6, 6.0, chance.choice((WOOD, WOOD_LIGHT, BOARD, BOARD_LIGHT)))
    # Pipes and their elbows, two of them wrapped, and a ladder.
    for n, (y, z) in enumerate(((92, 2.6), (97.4, 2.6), (102.8, 2.6), (94.7, 7.2), (100.1, 7.2))):
        scene.thing(2, 0.9)
        scene.tube([(36 + 3 * (n % 2), y, z), (108 - 4 * (n % 3), y + 1, z)], 2.5, "a8704f" if n % 3 else STEEL_LIGHT, 14)
    for s in (0.0, 10.0):
        scene.thing(1.5, 0.8)
        beam(scene, (6 + s, 92, 1.6), (14 + s, 176, 1.6), 1.8, 2.6, STEEL_LIGHT)
    for n in range(11):
        scene.thing(1, 0.5)
        scene.tube([(7 + n * 0.75, 96 + n * 7.6, 2.0), (15.6 + n * 0.75, 95.2 + n * 7.6, 2.0)], 0.8, STEEL, 7)


def came_down(scene, chance):
    """On the lower sidewalk: the old tank in pieces, and what the crane brought, on under the roof to the wall."""
    x, y = -72.0, -132.0
    for n in range(34):  # its staves, thrown on a heap, gray from the weather
        a = chance.gauss(0.15, 0.35)
        cx, cy, z = x + chance.gauss(0, 9), y + chance.uniform(-34, 30), 1.6 + 11.0 * max(0.0, 1 - n % 9 / 6) * chance.random() + (n // 9) * 2.6
        dx, dy = 23 * math.cos(a), 23 * math.sin(a)
        tilt = chance.uniform(-1.4, 1.4)
        scene.thing(1.6, 0.9)
        beam(scene, (cx - dx, cy - dy, max(z - tilt, 1.0)), (cx + dx, cy + dy, max(z + tilt, 1.0)), chance.uniform(3.8, 5.0), 1.8, chance.choice(OLD_WOOD))
    for n, (hx, hy, r) in enumerate(((-24.0, -104.0, 22.0), (-18.0, -108.0, 23.0), (-26.0, -112.0, 21.0))):  # hoops
        ring = [(hx + r * math.cos(math.tau * k / 40), hy + r * math.sin(math.tau * k / 40), 1.0 + 1.6 * n + 0.8 * math.sin(math.tau * k / 40 + n)) for k in range(41)]
        scene.thing(1.5, 0.8)
        scene.tube(ring, 0.9, (RUST, "6f4a36", "96694c")[n], 7)
    # Its lid, tipped on the edge of the heap.
    points, sides = [], 12
    for r, h in ((24.0, 0.0), (24.0, 1.4), (1.6, 11.5)):
        for k in range(sides):
            a = math.tau * k / sides
            u, v = r * math.cos(a), r * math.sin(a)
            c, s = math.cos(0.42), math.sin(0.42)
            points.append((-22 + u * c - h * s, -156 + v, 10.0 + u * -s + h * c))
    scene.thing(3.5, 1.3)
    faces = [(j * sides + k, j * sides + (k + 1) % sides, (j + 1) * sides + (k + 1) % sides, (j + 1) * sides + k) for j in range(2) for k in range(sides)]
    scene.add(points, [*faces, tuple(range(sides))[::-1], tuple(range(2 * sides, 3 * sides))], "7d756a")
    # What the crane brought: two slabs of its counterweight it does not need for this lift, on bearers, and mats.
    for u in (24.0, 56.0):
        scene.thing(2, 1)
        beam(scene, (u, -126, 2.0), (u, -92, 2.0), 5.0, 4.0, BOARD_DARK)
    on = Frame(scene, (40.0, -109.0, 4.0), 0.06)
    for k in range(2):
        on.block((-24, -8, k * 6.2), (24, 8, k * 6.2 + 5.8), ("a7a196", "b3ada1")[k], (3, 1.6), (0.6, 0.6, 0.6, 0.6))
        for u in (-15.0, 15.0):
            on.block((u - 2.2, -8.5, k * 6.2 + 1.4), (u + 2.2, -7.6, k * 6.2 + 4.4), HOLLOW, (0, 0.5))
    on.stripes((-24, -8), (-17.5, -8), 0.4, 12.0, 0.7, 3.0)
    on.stripes((17.5, -8), (24, -8), 0.4, 12.0, 0.7, 3.0)
    for u in (-13.0, 13.0):
        on.tube([(u - 1.8, 0, 12), (u - 1.4, 0, 15.6), (u + 1.4, 0, 15.6), (u + 1.8, 0, 12)], 0.7, STEEL_LIGHT, 8, (1, 0.5))
    for n, (long, slip) in enumerate(((34, 0), (34, 2), (30, -3))):
        for k in range(3):
            scene.thing(2, 1)
            beam(scene, (92 + slip - long / 2, -118 + k * 7.6, 2.0 + 4 * n), (92 + slip + long / 2, -118 + k * 7.6, 2.0 + 4 * n), 7.0, 3.8, (BOARD, BOARD_LIGHT, BOARD_DARK)[(n + k) % 3])
    on = Frame(scene, (46.0, -157.0, 0.0), -0.08)  # the crew's box of slings, its lid up
    on.block((-17, -9, 0), (17, 9, 14), "4f6b5c", (3, 1.2))
    on.block((-15.6, -7.6, 13.6), (15.6, 7.6, 14.3), HOLLOW, (0, 0.8))
    on.block((-17, 8.4, 14), (17, 10, 27), "5f7d6c", (3, 1.2))
    for u, color in ((-9, YELLOW), (-2, "c4503c"), (5, "4f7aa0"), (11, YELLOW)):
        on.tube([(u - 3, -8, 12), (u, -4, 15.6), (u + 2, 3, 15.2), (u + 1, -9.6, 7)], 1.2, color, 7, (1.2, 0.6))
    for (px, py), turn in (((90.0, -156.0), 0.3), ((97.0, -163.0), 1.2)):  # two sacks of bolts, a drum of oil
        scene.thing(2.5, 1.2)
        scene.ball((px, py, 4.4), (8.0, 5.4, 4.6), "cbbfa8" if turn < 1 else "b8ab93", turn=turn, flat=0.1)
    scene.thing(3, 1)
    scene.turned((76.0, -164.0, 0.0), [(7.4, 0.0), (7.4, 22.0), (6.8, 22.4), (6.8, 21.6), (0.1, 21.6)], "3f5f94", 24)
    for h in (7.0, 14.6):
        scene.thing(0, 0.6)
        scene.turned((76.0, -164.0, h), [(7.4, 0.0), (7.9, 0.5), (7.4, 1.0)], "5676ab", 24)


# The load as a pendulum. From the head of the arm to the middle of the tank are 111 units of 4 cm, 4.4 m of rope, so it swings once in
# 2 pi sqrt(4.44 / 9.81) = 4.23 seconds: 84 pictures of 50 ms. A light wind moves it 4 degrees to a side along the house and 1.2 toward it
# and away, so what it draws from above is a slight oval, and turns it 5 degrees about its rope, a sixth of a round behind the swing.
LOOP = 84
SWING, OVAL, SLANT, TWIST = math.radians(4.0), math.radians(1.2), math.radians(10.0), math.radians(5.0)
UNDER = 1.12  # below the hook it leans a little further than the ropes above it, as a load on slings does


def swung(point, phase):
    """Where a point of the load, hanging still at `point`, is at `phase` of the loop, 0 to 1."""
    now = math.tau * phase
    along, off = SWING * math.cos(now), OVAL * math.sin(now)
    lean = along * math.cos(SLANT) - off * math.sin(SLANT), along * math.sin(SLANT) + off * math.cos(SLANT)
    top = TIP[2] - 3.0
    x, y, down = point[0] - TIP[0], point[1] - TIP[1], top - point[2]
    x, y = turned((x, y), TWIST * math.sin(now - math.tau / 6) * min(1.0, max(0.0, down / (top - HOOK))))

    def tipped(u, v, deep, share):
        """(u, v, deep) below a pivot, leaned by `share` of the swing."""
        angle = math.hypot(*lean) * share
        if angle < 1e-9:
            return u, v, deep
        a, b = (w / math.hypot(*lean) for w in lean)
        out, side = u * a + v * b, v * a - u * b
        out, deep = out * math.cos(angle) + deep * math.sin(angle), deep * math.cos(angle) - out * math.sin(angle)
        return out * a - side * b, out * b + side * a, deep

    if point[2] > HOOK + 3.0:
        x, y, down = tipped(x, y, down, 1.0)
    else:
        hook = tipped(0.0, 0.0, top - HOOK, 1.0)
        rest = tipped(x, y, down - (top - HOOK), UNDER)
        x, y, down = (p + q for p, q in zip(hook, rest, strict=True))
    return TIP[0] + x, TIP[1] + y, top - down


def load(scene, phase):
    """What hangs from the head of the arm: the ropes, the block, the hook, the slings and the tank, and the line it is steadied by from
    below, which hangs slack to the sidewalk and lies there."""
    x, y, z = TIP
    since = len(scene.lines)
    for dx in (-3.0, -1.0, 1.0, 3.0):
        scene.thing(0.8, 0.4)
        scene.tube([(x + dx, y, z - 3), (x + dx * 0.9, y, HOOK + 15)], 0.5, "4b4844", 6)
    hook_block(scene, (x, y, HOOK))
    low = HOOK - 34.0 - 46.0
    tank(scene, (x, y, low))
    for a in (0.6, 2.2, 3.8, 5.4):  # the slings under its foot, and up to the hook
        out = x + 28.6 * math.cos(a), y + 28.6 * math.sin(a)
        scene.thing(1, 0.6)
        scene.tube([(x, y, HOOK - 3), (*out, low + 47.0), (x + 26 * math.cos(a), y + 26 * math.sin(a), low - 1.0)], 0.9, YELLOW, 6)
    for key, (points, _faces) in scene.parts.items():
        if key[0] >= since:
            points[:] = [swung(p, phase) for p in points]
    held, late = swung((x + 22, y - 14, low), phase), swung((x + 22, y - 14, low), phase - 0.12)
    foot = x + 30, y - 48, 0.6
    path = [held]
    for k in range(1, 9):  # a slack curve: more upright near the ground, its middle a little behind the tank
        s = k / 9
        hung = [late[i] + (foot[i] - late[i]) * s for i in (0, 1)]
        path.append((hung[0] + 5.0 * math.sin(math.pi * s), hung[1] - 6.0 * math.sin(math.pi * s), held[2] + (foot[2] - held[2]) * s**0.86))
    scene.thing(0.6, 0.4)
    scene.tube([*path, foot, (x + 22, y - 52, 0.6)], 0.5, "e9e2d0", 6)


def crane_across(scene):
    """The crane and what lies about it, without its load, which hangs behind the arm and is a loop of its own (`load()`)."""
    flat(scene)
    chance = random.Random(17)
    driver_cab(scene)
    deck(scene, chance)
    outriggers(scene)
    upper(scene, chance)
    arm(scene)
    goes_up(scene, chance)
    came_down(scene, chance)
    for x, y in ((-118.0, -60.0), (112.0, -58.0), (-118.0, 62.0), (113.0, 64.0), (114.0, -132.0), (-112.0, -170.0)):
        cone(scene, (x, y))


THINGS = {"crane_across": crane_across}
assert ACROSS_WALL > 180.0
