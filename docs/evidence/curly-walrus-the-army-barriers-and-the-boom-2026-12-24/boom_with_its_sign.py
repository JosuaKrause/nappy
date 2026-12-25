"""The checkpoint's boom after the player's three photographs (`docs/reference/boom-gate-*.jpg`). Lying down it is a trapezoid, wide above and narrow
below: the gap over the road nearly closes, and what hangs lowest is short enough to clear the cabinet and the fork as it swings.

What each part does, and what follows for its shape:

- cabinet: holds the motor and carries the arm; plain steel, to her waist, a door with a handle for whoever repairs it, beside the lane.
- bearings: the two cheeks on the cabinet's lid that the arm turns between, with the bolt through them.
- counterweight: balances the arm, so the motor lifts little. A short arm behind the pivot, on the same shaft but outside the cabinet, on the
  viewer's side of it, so that it can sink past it as the long one rises; its weight ends just over the ground, and nothing else stands on the
  ground it sinks to (`booths.py`). A block of steel two and a half times as wide as the arm that carries it, since it has to balance the long one.
- upper beam: carries everything and reaches from the pivot to the fork; so it is thick, and deepest near the pivot, where the load is.
- lower beam: closes the gap a car or a pram could go under, 16 cm over the road; shorter at both ends, so that it hits nothing.
- gusset: the solid plate that takes the lower beam's load into the upper one, sloped toward the pivot to clear the cabinet.
- slanted end and crosspiece: tie the lower beam's far end back to the upper one, short of the fork.
- plates: red and white, let into the yellow, for a driver to see the arm from either side.
- STOP sign: for the driver, so lettered on both sides, in the arm's plane between the beams, fixed to it: it turns with the arm and widens nothing.
- signal: two red lenses to either side, lit while the way is shut, on a post of its own beside the cabinet.
- fork: takes the upper beam's end, so that the arm rests and cannot be pushed aside.

On a street running across the arm is seen from its end, where the plates on its faces do not show; there the red and white goes round its outer
edges as well.
"""

import math

from frame import IRON, LETTERS, PIXEL_UP, RED, STEEL, STEEL_LIGHT, WHITE, Frame, without_power
from pieces import flat

PIVOT = 27.0  # how high the arm turns, 1.1 m
TURNS = (0, 14, 36, 58, 76, 84)  # how far it is up, in degrees, a picture each
REACH = {False: 70.0, True: 50.5 / 0.64}  # from the middle of the road to the pivot, and to the fork
YELLOW, YELLOW_DARK, HOUSING = "f0c02a", "b98a1d", "e39a2c"
CABINET, CABINET_LID, CABINET_LINE, WEIGHT = "adb1b0", "c6cac8", "7f8584", "84909a"

# Across the arm from the pivot, upward while it lies.
TOP, UNDER, DEEP = 5.5, -2.6, -8.5  # the upper beam's two edges, and its lower one near the pivot
LOWER_TOP, LOWER = -18.4, -23.0  # the lower beam's
# Along it: where it grows deep, where the gusset's slope and its straight end begin and where that ends.
NECK, SLOPE, STRAIGHT, GUSSET = 12.0, 24.0, 35.0, 40.0
HALF, LOWER_HALF = 2.6, 1.9  # half of either beam's thickness
# The cabinet's boxes, each by its corners along the arm and across the street's way, the first the one with the bearings. None begins before the
# curb, since nothing solid stands there and she walks past it under the raised arm. On a street running up it goes on before the booth's wall.
CABINETS = {False: (((-5.4, -7.0), (5.0, 8.2)), ((-18.0, 8.2), (5.0, 12.0))), True: (((-19.0, -10.0), (3.2, 5.2)),)}
SIGNALS = {False: (68.0, 20.5), True: (-13.0, REACH[True] + 8.0)}  # on the sidewalk as well
BESIDE = {False: 13.2, True: 6.2}  # where the counterweight begins, across the street's way: past the cabinet, and past the booth's window ledge
LID = 20.4  # under the booth's window ledge


class Arm:
    """A frame that turns with the arm: `u` out along it from the pivot, `w` across it, upward while it lies, `v` toward the counterweight."""

    def __init__(self, on, degrees):
        self.on, a = on, math.radians(degrees)
        self.c, self.s = math.cos(a), math.sin(a)

    def at(self, u, w, v):
        return self.on.at(u * self.c - w * self.s, v, PIVOT + u * self.s + w * self.c)

    def slab(self, outline, v0, v1, color):
        """The convex outline (u, w) from `v0` to `v1`."""
        n = len(outline)
        points = [self.at(u, w, v) for v in (v0, v1) for u, w in outline]
        faces = [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
        self.on.scene.add(points, [*faces, tuple(range(n))[::-1], tuple(range(n, 2 * n))], color)

    def block(self, u0, u1, w0, w1, v0, v1, color):
        self.slab([(u0, w0), (u1, w0), (u1, w1), (u0, w1)], v0, v1, color)

    def plates(self, u0, u1, w0, w1, v0, v1, long=5.6):
        """Red and white plates one after the other, about `long` each."""
        count = max(2, round((u1 - u0) / long))
        for k in range(count):
            self.block(u0 + (u1 - u0) * k / count, u0 + (u1 - u0) * (k + 1) / count, w0, w1, v0, v1, RED if k % 2 == 0 else WHITE)


def stop(arm, u, w, half):
    """The American stop sign, one plate on the near face of the beams, lettered on both its sides, `half` from its middle to a side, its middle
    at (u, w). A second plate on the far face would show above this one as soon as the arm leans."""
    r, back, front = half / math.cos(math.radians(22.5)), HALF - 0.7, HALF + 0.3
    for size, near, far, color in ((r, front, back, WHITE), (r - 1.1, front + 0.15, back - 0.15, RED)):
        arm.on.thing(1.5 if size == r else 0, 0.6 if size == r else 0)
        ring = [(u + size * math.cos(math.radians(22.5 + 45 * k)), w + size * math.sin(math.radians(22.5 + 45 * k))) for k in range(8)]
        arm.slab(ring, far, near, color)
    arm.on.thing(0, 0)
    for way, v in ((1.0, front + 0.1), (-1.0, back - 0.3)):  # whoever reads the far side has his right the other way
        left, top = -7.5, 2.5 * PIXEL_UP
        for letter in "STOP":
            for r_, row in enumerate(LETTERS[letter]):
                for i, bit in enumerate(row):
                    if bit == "1":
                        p, q = left + i, top - (r_ + 1) * PIXEL_UP
                        a, b = sorted((u - way * p, u - way * (p + 1)))  # `u` runs to the left of whoever reads the near side
                        arm.block(a, b, w + q, w + q + PIXEL_UP, v, v + 0.2, WHITE)
            left += 4.0


def long_arm(arm, long, round_the_edges):
    """The two beams with what ties them together, `long` from the pivot to the end."""
    on, end, tip = arm.on, long * 0.865, long * 0.965
    on.thing(3, 0.6)
    arm.block(-4.0, long, UNDER, TOP, -HALF, HALF, YELLOW)
    arm.slab([(NECK - 4.0, UNDER), (NECK, DEEP), (SLOPE, DEEP), (SLOPE, UNDER)], -HALF, HALF, YELLOW)
    arm.slab([(SLOPE, UNDER), (SLOPE, DEEP), (STRAIGHT, LOWER), (GUSSET, LOWER), (GUSSET, UNDER)], -LOWER_HALF, LOWER_HALF, YELLOW)
    arm.block(GUSSET, end, LOWER, LOWER_TOP, -LOWER_HALF, LOWER_HALF, YELLOW)
    arm.slab([(end, LOWER), (tip, UNDER), (tip - 5.5, UNDER), (end - 1.0, LOWER_TOP), (end - 1.0, LOWER)], -LOWER_HALF, LOWER_HALF, YELLOW)
    arm.block(end - 5.5, end - 2.0, LOWER_TOP, UNDER, -LOWER_HALF, LOWER_HALF, YELLOW)
    on.thing(0, 0)
    for face in (1.0, -1.0):
        arm.plates(5.0, long - 6.0, -0.8, 3.8, *sorted((face * (HALF - 0.5), face * (HALF + 0.12))))
        arm.plates(GUSSET + 0.5, end - 1.0, LOWER + 1.3, LOWER_TOP - 0.2, *sorted((face * (LOWER_HALF - 0.5), face * (LOWER_HALF + 0.12))))
    if round_the_edges:
        arm.plates(5.0, long - 6.0, TOP - 0.5, TOP + 0.12, -HALF + 0.9, HALF - 0.9)
        arm.plates(GUSSET + 0.5, end - 1.0, LOWER - 0.12, LOWER + 0.5, -LOWER_HALF + 0.7, LOWER_HALF - 0.7)
    stop(arm, long * 0.55, (UNDER + LOWER_TOP) / 2, 9.4)


def counterweight(arm, beside):
    """The short arm behind the pivot, outside the cabinet from `beside` on, level above the long one and hanging as that one stands up."""
    on, thick = arm.on, 9.0
    middle = beside + thick / 2
    on.thing(2.5, 1)
    arm.block(-3.0, 1.8, -2.2, 2.6, HALF, middle + 2.0, IRON)
    on.thing(2.5, 1)
    arm.slab([(-3.4, 1.4), (-2.4, 0.4), (2.0, 0.4), (3.0, 1.4), (3.0, 8.8), (2.0, 9.8), (-2.4, 9.8), (-3.4, 8.8)], middle - 3.2, middle + 3.2, YELLOW)
    arm.block(-10.8, -3.4, 2.1, 8.1, middle - 2.4, middle + 2.4, YELLOW)
    on.thing(0, 0)
    for v0, v1 in ((middle + 2.1, middle + 2.55), (middle - 2.55, middle - 2.1)):
        arm.plates(-10.4, -3.6, 3.2, 7.0, v0, v1, 2.3)
    on.thing(3, 1)
    u0, u1, w0, w1, off = -20.0, -10.0, -2.4, 12.6, 1.7  # its corners are taken off, and it turns past the guard's sleeve
    arm.slab([(u0, w0 + off), (u0 + off, w0), (u1 - off, w0), (u1, w0 + off), (u1, w1 - off), (u1 - off, w1), (u0 + off, w1), (u0, w1 - off)], beside, beside + thick, WEIGHT)
    on.thing(0, 0)
    arm.block(-17.0, -14.8, 0.2, 2.4, beside + thick, beside + thick + 0.5, IRON)  # the bolt it hangs by


def cabinet(on, across):
    """The steel box of the motor with its door, the bearings on its lid."""
    on.thing(3, 1)
    for (u0, v0), (u1, v1) in CABINETS[across]:
        behind = 0.6 if v0 < 0.0 else 0.0  # where one box stands on another there is no edge
        on.box((u0 - 0.6, v0 - behind, 0.0), (u1 + 0.6, v1 + 0.6, 1.6), CABINET_LINE)
        on.box((u0, v0, 1.6), (u1, v1, LID - 1.2), CABINET)
        on.box((u0 - 0.6, v0 - behind, LID - 1.2), (u1 + 0.6, v1 + 0.6, LID), CABINET_LID)
    on.thing(0, 0)
    # The door, on the face toward whoever looks, and its handle and hinges.
    def face(a0, a1, z0, z1, out, color):
        if across:
            on.box((u1, a0, z0), (u1 + out, a1, z1), color)
        else:
            on.box((a0, v1, z0), (a1, v1 + out, z1), color)

    a0, a1 = (v0 + 2.0, v1 - 2.0) if across else (u0 + 1.4, u1 - 6.0)
    face(a0, a1, 3.6, LID - 2.6, 0.15, CABINET_LINE)
    face(a0 + 0.9, a1 - 0.9, 4.8, LID - 3.8, 0.25, CABINET)
    face(*((a1 - 5.0, a1 - 2.0) if across else (a0 + 1.4, a0 + 3.8)), 10.4, 12.0, 0.8, IRON)  # where the counterweight does not hang before it
    for v in (-HALF - 2.0, HALF + 0.3):  # the bearings, the arm between them
        on.thing(2, 1)
        on.prism(-3.6, 3.6, [(v, LID), (v + 1.7, LID), (v + 1.7, PIVOT + 2.6), (v, PIVOT + 2.6)], STEEL_LIGHT, 0.8)
    on.thing(0, 0)
    on.upright([(1.9 * math.cos(math.tau * k / 10), PIVOT + 1.9 * math.sin(math.tau * k / 10)) for k in range(10)], HALF + 1.9, HALF + 2.4, IRON)


def signal(on, across, shut):
    """The light beside the cabinet: its lenses face up and down the street that is shut."""
    on.thing(2, 1)
    on.box((-2.4, -2.4, 0.0), (2.4, 2.4, 1.4), STEEL)
    on.box((-0.9, -0.9, 1.4), (0.9, 0.9, 36.0), STEEL)
    on.thing(2.5, 1)
    wide, deep = (2.6, 3.4) if across else (3.4, 2.6)
    on.box((-wide, -deep, 34.0), (wide, deep, 50.0), HOUSING)
    lit = "ff4a36" if shut and on.powered else "2b2729"
    for z in (38.0, 46.0):
        for way in (-1.0, 1.0):
            on.thing(0, 0)
            ring = [(2.3 * math.cos(math.tau * k / 12), z + 2.3 * math.sin(math.tau * k / 12)) for k in range(12)]
            face = Frame(on.scene, on.at(0.0, 0.0), math.pi / 2 if across else 0.0)
            face.upright(ring, *sorted((way * 2.4, way * (4.4 if across else 2.9))), lit)
            on.thing(0.8, 0.4)
            hood = [(-2.7, z + 2.4), (2.7, z + 2.4), (2.7, z + 3.3), (-2.7, z + 3.3)]
            face.upright(hood, *sorted((way * 2.4, way * 5.0)), YELLOW_DARK)


def fork(on):
    """The post with the fork that takes the end of the upper beam."""
    on.thing(3, 1)
    on.box((-3.6, -4.6, 0.0), (3.6, 4.6, 1.6), STEEL)
    on.box((-1.7, -1.7, 1.6), (1.7, 1.7, PIVOT + UNDER - 2.0), STEEL_LIGHT)
    on.thing(2, 0.8)
    on.box((-2.2, -HALF - 1.8, PIVOT + UNDER - 2.0), (2.2, HALF + 1.8, PIVOT + UNDER - 0.2), STEEL)
    for v in (-HALF - 1.8, HALF + 0.4):
        on.box((-2.2, v, PIVOT + UNDER - 2.0), (2.2, v + 1.4, PIVOT + 4.0), STEEL)


def boom(across, degrees):
    def build(scene):
        flat(scene, far=500.0)
        out = REACH[across]
        long = 2 * out + 1.0
        # `u` runs out over the road from the pivot: down the picture from the upper curb, or to the left from the right one.
        here = Frame(scene, (0.0, out, 0.0), -math.pi / 2) if across else Frame(scene, (out, -1.0, 0.0), math.pi)
        fork(here.within(2 * out - (0.0 if across else 1.0), 0.0))
        signal(Frame(scene, (*SIGNALS[across], 0.0)), across, degrees < TURNS[-1])
        cabinet(here, across)
        arm = Arm(here, degrees)
        long_arm(arm, long, across)
        counterweight(arm, BESIDE[across])

    return build


THINGS = {f"boom_{'across' if across else 'up'}_{k}": boom(across, degrees) for across in (False, True) for k, degrees in enumerate(TURNS)}
THINGS |= {f"{name}_dark": without_power(build) for name, build in THINGS.items()}
