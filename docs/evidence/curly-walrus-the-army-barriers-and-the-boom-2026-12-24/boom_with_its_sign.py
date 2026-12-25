"""The boom after the player's photographs: a yellow truss of two bars that run together at its end, red and white stripes along both, the STOP sign
fixed between them, and behind the pivot a short striped arm and the counterweight, on a block of concrete. It is one stiff thing: whatever is on
it goes where the arm goes and turns as the arm turns.

On a street running up, the sign lies on its side when the arm stands up. On one running across, the arm is seen from its end and a plate square to
the cars would show its edge alone, so two plates stand on the arm as a V, each turned toward the cars of its side and toward the viewer; when
the arm goes up they go with it and tip over backwards.
"""

import math

from boom import PIVOT, REACH, TURNS, fork
from frame import IRON, IRON_LIGHT, LETTERS, PIXEL_UP, RED, WHITE, Frame, without_power
from pieces import flat

YELLOW, YELLOW_DARK, BLOCK, BLOCK_DARK = "e9b92c", "b98a1d", "b3ada0", "8b8578"
APART = 15.0  # how far the second bar runs above the first


class Arm:
    """A frame that turns with the arm: `u` out along it from the pivot, `w` across it, upward while it lies, `v` toward the back."""

    def __init__(self, on, degrees, side):
        self.on, self.side, a = on, side, math.radians(degrees)
        self.c, self.s = math.cos(a), math.sin(a)

    def at(self, u, w, v):
        return self.on.at(u * self.c - w * self.s, self.side + v, PIVOT + u * self.s + w * self.c)

    def slab(self, outline, v0, v1, color):
        """The outline (u, w) from `v0` to `v1`."""
        n = len(outline)
        points = [self.at(u, w, v) for v in (v0, v1) for u, w in outline]
        faces = [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
        self.on.scene.add(points, [*faces, tuple(range(n))[::-1], tuple(range(n, 2 * n))], color)

    def bar(self, u0, w0, u1, w1, half, thick, color):
        self.slab([(u0, w0 - half), (u1, w1 - half), (u1, w1 + half), (u0, w0 + half)], -thick, thick, color)


def stop(arm, middle, radius, right, toward):
    """The American stop sign, its middle at `middle` (u, w, v) on the arm. With the arm down, `toward` is the way it faces and `right` the
    reader's right, both as (along the arm, toward the back)."""
    on = arm.on

    def at(p, q, near):  # on the plate: to the reader's right, upward, toward the reader
        return arm.at(middle[0] + p * right[0] + near * toward[0], middle[1] + q, middle[2] + p * right[1] + near * toward[1])

    for size, near0, near1, color in ((radius, -0.5, 0.5, WHITE), (radius - 1.2, -0.8, 0.8, RED)):
        on.thing(3 if size == radius else 0, 1 if size == radius else 0)
        ring = [(size * math.cos(math.radians(22.5 + 45 * k)), size * math.sin(math.radians(22.5 + 45 * k))) for k in range(8)]
        points = [at(p, q, near) for near in (near0, near1) for p, q in ring]
        faces = [(i, (i + 1) % 8, 8 + (i + 1) % 8, 8 + i) for i in range(8)]
        on.scene.add(points, [*faces, tuple(range(8))[::-1], tuple(range(8, 16))], color)
    on.thing(0, 0)
    left, top = -7.5, 2.5 * PIXEL_UP
    for letter in "STOP":
        for r, row in enumerate(LETTERS[letter]):
            for i, bit in enumerate(row):
                if bit == "1":
                    q1, q0 = top - r * PIXEL_UP, top - (r + 1) * PIXEL_UP
                    corners = [at(p, q, 1.1) for p, q in ((left + i, q0), (left + i + 1, q0), (left + i + 1, q1), (left + i, q1))]
                    on.scene.add(corners, [(0, 1, 2, 3)], WHITE)
        left += 4.0


def truss(on, long, degrees, side):
    """The arm, `side` toward the back of the pivot's middle."""
    arm = Arm(on, degrees, side)
    first, last = 15.0, long - 12.0  # where the second bar begins and where it bends down to the first
    on.thing(3, 0.6)
    arm.bar(-14.0, 0.0, long, 0.0, 3.2, 1.6, YELLOW)  # the lower one, its short end behind the pivot
    arm.slab([(4.0, 2.0), (first + 14.0, 2.0), (first + 4.0, APART), (first, APART + 2.2), (4.0, 6.0)], -1.3, 1.3, YELLOW)  # the plate they stand on
    arm.bar(first, APART, last, APART, 3.0, 1.6, YELLOW)
    arm.bar(last - 0.5, APART, long - 1.0, 1.5, 2.0, 1.6, YELLOW)
    on.thing(0, 0.4)
    for u in (long * 0.36, long * 0.8):
        arm.bar(u - 1.0, APART / 2, u + 1.0, APART / 2, APART / 2, 0.8, YELLOW_DARK)
    on.thing(0, 0)
    for w, u0, u1 in ((0.0, first + 12.0, long - 2.0), (APART, first + 6.0, last - 1.0), (0.0, -13.0, -4.0)):
        count = max(2, round((u1 - u0) / 5.0))
        for k in range(count):  # the stripes, on both faces, yellow left above and below them
            a, b = u0 + (u1 - u0) * k / count, u0 + (u1 - u0) * (k + 1) / count
            arm.slab([(a, w - 1.4), (b, w - 1.4), (b, w + 1.4), (a, w + 1.4)], -1.9, 1.9, RED if k % 2 == 0 else WHITE)
    # Its counterweight and the bolt it turns on.
    on.thing(3, 1)
    arm.slab([(-20.0, -5.0), (-12.0, -5.0), (-12.0, 4.0), (-20.0, 4.0)], -3.4, 3.4, IRON_LIGHT)
    on.thing(2, 1)
    arm.slab([(3.0 * math.cos(math.tau * k / 12), 3.0 * math.sin(math.tau * k / 12)) for k in range(12)], -2.6, 2.6, IRON)
    for u in (long * 0.5 - 17.0, long - 4.0):
        on.thing(1.5, 0.6)
        arm.slab([(u - 1.6, 3.0), (u + 1.6, 3.0), (u + 1.6, 5.4), (u - 1.6, 5.4)], -2.0, 2.0, "e2483a" if on.powered else "7a2f2a")
    return arm


def block(on, wide, deep):
    """The block of concrete it stands on, the box of its motor on that, with a lamp."""
    on.thing(3, 1)
    on.box((-wide, -deep, 0.0), (wide, deep, 15.0), BLOCK)
    on.box((-wide + 0.8, -deep + 0.8, 15.0), (wide - 0.8, deep - 0.8, 15.6), "cbc6ba")
    on.thing(0, 0)
    on.box((-wide, -deep - 0.15, 0.0), (wide, -deep, 2.4), BLOCK_DARK)
    on.thing(2.5, 1)
    on.box((-4.0, -3.0, 15.6), (4.0, 5.0, PIVOT + 3.0), YELLOW_DARK)
    on.thing(2, 1)
    on.scene.turned(on.at(0, 1.0, PIVOT + 3.0), [(2.6, 0.0), (2.9, 0.8), (2.9, 3.4), (1.9, 5.0), (0.3, 5.6)], "e79a2e" if on.powered else "7d5a34", 18)


def boom(across, degrees):
    def build(scene):
        flat(scene, far=500.0)
        out = REACH[across]
        long = 2 * out + 1.0
        if across:
            fork(Frame(scene, (0.0, -out, 0.0)))
            block(Frame(scene, (7.0, out, 0.0)), 8.5, 9.0)
            here = Frame(scene, (0.0, out, 0.0), -math.pi / 2)  # `u` runs down the picture, from the upper curb to the lower one
            arm = truss(here, long, degrees, 0.0)
            aside, down = math.sin(math.radians(30.0)), math.cos(math.radians(30.0))
            here.thing(1.5, 0.8)
            arm.bar(long / 2, APART, long / 2, APART + 1.0, 6.0, 1.0, IRON)
            for way in (-1.0, 1.0):  # each looks down the picture, along the arm, and 30 degrees to its own side
                stop(arm, (long / 2 + 3.0, APART + 7.0, way * 10.0), 11.0, (-way * aside, down), (down, way * aside))
        else:
            fork(Frame(scene, (-out, -5.5, 0.0)))
            block(Frame(scene, (out, 3.5, 0.0)), 9.0, 7.0)
            arm = truss(Frame(scene, (out, 0.0, 0.0), math.pi), long, degrees, 5.5)  # turned about, `u` runs from the right curb to the left one
            stop(arm, (long / 2, APART / 2, 3.0), 11.5, (-1.0, 0.0), (0.0, 1.0))

    return build


THINGS = {f"boom_{'across' if across else 'up'}_{k}": boom(across, degrees) for across in (False, True) for k, degrees in enumerate(TURNS)}
THINGS |= {f"{name}_dark": without_power(build) for name, build in THINGS.items()}
