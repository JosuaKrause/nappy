"""The boom between a checkpoint's two booths: a red and white arm on a cabinet at the curb, its counterweight behind the pivot, bars hanging from
it, lamps on it and the sign STOP; and the forked post it comes down on across the road.

On a street running across, the cabinet stands at the upper curb: an arm rising from the lower one would cover the road it has just opened, since
on the screen a thing 6 m high is as long as one that lies 6 m up the picture.
"""

import math

from frame import IRON, IRON_LIGHT, OLIVE, OLIVE_DARK, PIXEL_UP, RED, STEEL_LIGHT, WHITE, Frame, without_power
from pieces import S, flat

PIVOT = 27.0  # how high the arm lies, 1.1 m
TURNS = (0, 14, 36, 58, 76, 84)  # how far it is up, in degrees, a picture each
REACH = {False: 70.0, True: 50.5 / S}  # from the middle of the road to the middle of either post


def stop(on, lean=0.0):
    """The American stop sign, seen from both sides."""
    r = 11.5
    for size, v0, v1, color in ((r, -0.5, 0.5, WHITE), (r - 1.1, -0.8, 0.8, RED)):
        on.thing(3 if size == r else 0, 1 if size == r else 0)
        ring = [(size * math.cos(math.radians(22.5 + 45 * k) + lean), size * 1.12 * math.sin(math.radians(22.5 + 45 * k) + lean)) for k in range(8)]
        on.upright(ring, v0, v1, color)
    on.thing(0, 0)
    on.words(("STOP",), 0.0, 2.5 * PIXEL_UP, -1.0, WHITE)


def cabinet(on, high=PIVOT + 4.0):
    """The box the motor is in, with its door, its lock and a lamp on top, on a foot of concrete."""
    on.thing(3, 1)
    on.box((-6.5, -7.0, 0.0), (6.5, 7.0, 2.0), "a39e92")
    on.box((-5.0, -5.5, 2.0), (5.0, 5.5, high), OLIVE)
    on.thing(1, 0.6)
    on.box((-3.8, -5.8, 5.0), (3.8, -5.5, high - 9.0), OLIVE_DARK)
    on.box((-5.6, -6.1, high), (5.6, 6.1, high + 1.6), OLIVE_DARK)
    on.thing(0, 0)
    on.box((1.8, -6.2, 13.0), (3.0, -5.8, 16.0), STEEL_LIGHT)
    on.thing(2, 1)
    on.scene.turned(on.at(0, 0, high + 1.6), [(2.6, 0.0), (2.9, 0.8), (2.9, 3.4), (1.9, 5.0), (0.3, 5.6)], "e79a2e" if on.powered else "7d5a34", 18)


def fork(on):
    """The post the arm comes down on."""
    on.thing(3, 1)
    on.box((-4.5, -5.5, 0.0), (4.5, 5.5, 2.0), "a39e92")
    on.box((-2.2, -2.6, 2.0), (2.2, 2.6, PIVOT - 4.0), OLIVE)
    on.thing(2, 0.8)
    for v in (-2.6, 1.6):
        on.box((-2.2, v, PIVOT - 4.0), (2.2, v + 1.0, PIVOT + 4.0), IRON)


def arm(on, long, degrees, sign, side):
    """The arm, `u` out over the road from the pivot, raised by `degrees`. `side` is the face the pivot has it on, before the cabinet."""
    a = math.radians(degrees)
    c, s = math.cos(a), math.sin(a)

    def at(u, w, v):  # along the arm, across it upward, and toward the back
        return on.at(u * c - w * s, side + v, PIVOT + u * s + w * c)

    def bar(u0, u1, low, high, v0, v1, color, ends=None):
        """A length of the arm; `ends` narrows its far end to these."""
        l1, h1 = ends or (low, high)
        points = [at(u, w, v) for v in (v0, v1) for u, w in ((u0, low), (u1, l1), (u1, h1), (u0, high))]
        on.scene.add(points, [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)], color)

    # The bars that hang from it and their rail: always upright, so they fold onto the arm as it rises.
    drop, count = 17.0, round((long - 16) / 9.5)
    for k in range(count + 1):
        u = 10.0 + (long - 16.0) * k / count
        on.thing(0, 0.4)
        x, z = u * c + 1.6 * s, PIVOT + u * s - 1.6 * c
        on.tube([(x, side, z), (x, side, z - drop)], 0.45, STEEL_LIGHT, 6)
    on.thing(1.2, 0.6)
    ends = [(u * c + 1.6 * s, side, PIVOT + u * s - 1.6 * c - drop) for u in (10.0, long - 6.0)]
    on.tube(ends, 0.75, WHITE, 8)
    # Its counterweight, behind the pivot.
    on.thing(3, 1)
    bar(-11.0, 0.0, -1.5, 1.5, -1.0, 1.0, IRON_LIGHT)
    bar(-14.0, -6.5, -5.5, 4.5, -3.0, 3.0, IRON)
    # The arm itself, in stripes.
    on.thing(3, 0)
    count = round(long / 13.0)
    for k in range(count):
        u0, u1 = long * k / count, long * (k + 1) / count
        h0, h1 = 3.2 - 1.2 * k / count, 3.2 - 1.2 * (k + 1) / count
        bar(u0, u1, -h0, h0, -1.7, 1.7, RED if k % 2 == 0 else WHITE, (-h1, h1))
    for u in (long * 0.3, long * 0.72, long - 3.0):
        on.thing(1.5, 0.6)
        bar(u - 1.6, u + 1.6, 2.4, 5.0, -1.8, 1.8, "e2483a" if on.powered else "7a2f2a")
    on.thing(2.5, 1)
    x, y, z = at(0.0, 0.0, 0.0)
    if on.turn == 0.0 or on.turn == math.pi:
        on.tube([(0, side - 2.4, PIVOT), (0, side + 2.0, PIVOT)], 3.0, IRON, 16)
    else:
        on.scene.ball((x, y, z), (2.6, 2.6, 2.8), IRON)
    if sign:
        middle = long / 2
        here = Frame(on.scene, at(middle, 0.0, 0.0))
        here = here.within(0.0, -2.2)
        stop(here, 0.0 if degrees == 0 else -a)


def boom(across, degrees):
    def build(scene):
        flat(scene, far=500.0)
        out = REACH[across]
        if across:
            # `u` runs down the picture, from the upper curb to the lower one.
            here = Frame(scene, (0.0, out, 0.0), -math.pi / 2)
            cabinet(Frame(scene, (9.0, out, 0.0)))
            fork(Frame(scene, (0.0, -out, 0.0)))
            arm(here, 2 * out + 1.0, degrees, False, 0.0)
            # Both signs stand at the lower curb, clear of the booth above, each turned to those who come from its side.
            for x, turn in ((-22.0, -24.0), (22.0, 24.0)):
                post = Frame(scene, (x, 1.0 - out, 0.0), math.radians(turn))
                post.thing(2, 1)
                post.post(0.0, 1.4, 0.0, 52.0, 0.9, IRON_LIGHT, 10)
                stop(post.within(0.0, 0.0, 44.0))
        else:
            fork(Frame(scene, (-out, -5.5, 0.0)))
            # Turned about, `u` runs to the left, from the right curb to the left one.
            cabinet(Frame(scene, (out, 3.5, 0.0)))
            arm(Frame(scene, (out, 0.0, 0.0), math.pi), 2 * out + 1.0, degrees, True, 5.5)

    return build


THINGS = {f"boom_{'across' if across else 'up'}_{k}": boom(across, degrees) for across in (False, True) for k, degrees in enumerate(TURNS)}
THINGS |= {f"{name}_dark": without_power(build) for name, build in THINGS.items()}
