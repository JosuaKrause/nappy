"""The guards' booth of a checkpoint, on the sidewalk, with its sandbags, on the ground the game's hut stands on: 64 by 64 pixels.

A booth of steel plates for one man, as those at gates and garages are, with windows, a lamp over its door, a stove inside whose pipe goes out
through the roof, and the word CHECKPOINT over its front. Its front, with the door and the window a parent shows her papers at, is the side
the camera sees on a street running up and on the upper sidewalk of one running across. On the lower sidewalk the camera sees its back.
"""

import math

from frame import INKY, IRON, IRON_LIGHT, OLIVE, OLIVE_DARK, OLIVE_LIGHT, PIXEL_UP, RED, STEEL, STEEL_LIGHT, WHITE, Frame, bags, level, without_power
from pieces import BOARD, BOARD_DARK, BOARD_LIGHT, S, flat

WALL, WALL_LIGHT, WALL_DARK, ROOF, ROOF_DARK, ROOF_LIGHT = "a9ae97", "bfc3ae", "8a9079", "6c7460", "4a5142", "87907a"
HIGH = 58.0  # the walls, 2.3 m


def lamp(on, u, v, z):
    """A lamp under an enamel shade on a bent arm, over the door."""
    on.thing(2, 1)
    on.tube([(u, v, z), (u, v - 5.0, z + 2.5), (u, v - 8.0, z + 0.5)], 0.7, IRON, 8)
    x, y, top = on.at(u, v - 8.0, z - 3.2)
    on.scene.turned((x, y, top), [(4.6, 0.0), (3.8, 1.6), (1.4, 3.6), (0.8, 4.4)], "ded9c8", 20)
    on.thing(0, 0)
    on.scene.ball((x, y - 0.6, top - 0.2), (2.4, 2.4, 1.9), "ffe7a3" if on.powered else "8f8a7a", around=12, down=8)


def window(on, u0, u1, z0, z1, v, shelf=True):
    """A window in a steel frame, the lit room behind it, its one half slid open over a shelf papers are laid on."""
    on.thing(2, 1)
    for a, b, c, d in ((u0 - 1.4, u0, z0 - 1.4, z1 + 1.4), (u1, u1 + 1.4, z0 - 1.4, z1 + 1.4), (u0, u1, z0 - 1.4, z0), (u0, u1, z1, z1 + 1.4), ((u0 + u1) / 2 - 0.6, (u0 + u1) / 2 + 0.6, z0, z1)):
        on.box((a, v - 0.9, c), (b, v + 1.0, d), OLIVE_DARK)
    on.thing(0, 0)
    middle = (u0 + u1) / 2
    points = [on.at(a, v - 0.55, z) for a, z in ((u0 + 1.5, z0 + 3), (u0 + 3.6, z0 + 3), (middle - 1.4, z1 - 1.5), (middle - 3.5, z1 - 1.5))]
    on.scene.add(points, [(0, 1, 2, 3)], "dfeaea")
    if shelf:
        on.thing(2, 1)
        on.box((u0 - 2.0, v - 6.0, z0 - 3.2), (u1 + 2.0, v, z0 - 1.6), STEEL_LIGHT)
        on.thing(0, 0.5)
        on.box((u0 + 1.0, v - 5.0, z0 - 1.6), (u0 + 6.0, v - 1.6, z0 - 1.2), WHITE)


def inside(on, u0, u1, v0, v1):
    """The room: a floor, papered walls, a table with papers and a lamp, a stove with its pipe and a coat on a hook."""
    on.thing(0, 0.6)
    on.box((u0 + 1.2, v0 + 1.4, 1.6), (u1 - 1.2, v1 - 1.2, 2.2), "8a6d50")
    on.box((u0 + 1.2, v1 - 1.8, 2.2), (u1 - 1.2, v1 - 1.2, HIGH - 1), "e3cf9f")
    on.thing(1, 0.6)
    on.box((u0 + 14, v1 - 2.6, 30), (u0 + 24, v1 - 1.9, 42), "f2ecdc")
    on.box((u0 + 15, v1 - 2.8, 38), (u0 + 23, v1 - 2.6, 40), RED)
    # A table under the window with a lamp, papers and a cup, a chair, and the stove its pipe goes up from.
    on.thing(1.5, 0.8)
    on.box((u0 + 3, v0 + 4, 23.0), (u1 - 22, v0 + 16, 24.6), "9a7148")
    on.box((u0 + 5, v1 - 14, 2.0), (u0 + 16, v1 - 4, 22.0), "3c3a3c")
    on.box((u0 + 7, v1 - 14.4, 8.0), (u0 + 14, v1 - 13.9, 14.0), "e28a3c")
    on.box((u1 - 16, v1 - 9, 2.0), (u1 - 6, v1 - 3, 18.0), "7d5a3e")
    on.box((u1 - 13, v1 - 3.4, 26), (u1 - 7, v1 - 1.9, 44), OLIVE)
    if not on.powered:
        return
    on.scene.lamp(on.at((u0 + u1) / 2, v0 + 14.0, 50.0), 24.0, 3.0)
    on.scene.lamp(on.at(u1 - 12 if u1 > 24 else u0 + 12, v0 + 20.0, 46.0), 24.0, 3.0)


def door(on, u0, u1, v, opened, hinge):
    """The door, shut in its frame or swung out against the wall, `hinge` at its left (-1) or its right (1). The room is seen behind it."""
    high, wide = 49.0, u1 - u0
    on.thing(2, 1)
    for a, b, c, d in ((u0 - 1.6, u0, 1.6, high + 1.6), (u1, u1 + 1.6, 1.6, high + 1.6), (u0, u1, high, high + 1.6)):
        on.box((a, v - 1.0, c), (b, v + 1.0, d), OLIVE_DARK)
    at = u0 if hinge < 0 else u1
    leaf = on.within(at, v - (1.2 if opened else 0.0), 0.0, math.radians(-118.0 * -hinge) if opened else 0.0)
    way = -hinge
    a, b = sorted((0.3 * way, (wide - 0.3) * way))
    leaf.thing(3, 1)
    if not opened:
        leaf.box((a, -0.6, 2.4), (b, 0.8, high), OLIVE)
        near = -0.8
    else:
        leaf.box((a, -0.7, 2.4), (b, 0.7, high), OLIVE_LIGHT)
        near = 0.0
    for face in (-0.95, 0.95) if opened else (near,):
        leaf.thing(1, 0.6)
        leaf.box((a + 3.0, face - 0.12, 29.0), (b - 3.0, face + 0.12, high - 4.0), OLIVE_DARK)
        leaf.box((a + 4.2, face - 0.22, 30.2), (b - 4.2, face + 0.22, high - 5.2), "93b2b8")
        leaf.box((a + 3.0, face - 0.12, 6.0), (b - 3.0, face + 0.12, 24.0), OLIVE_DARK)
        leaf.box((a + 3.8, face - 0.22, 6.8), (b - 3.8, face + 0.22, 23.2), OLIVE)
    leaf.thing(1, 0.5)
    knob = (wide - 2.6) * way
    leaf.box((knob - 0.8, -2.2, 24.6), (knob + 0.8, 2.0 if opened else 0.0, 27.4), STEEL_LIGHT)


def wall(on, u0, u1, v, holes, seams=()):
    """The front wall, two units thick, with `holes` (u0, u1, z0, z1) in it."""
    on.thing(3, 1)
    cuts = sorted({u0, u1, *(u for h in holes for u in h[:2])})
    for a, b in zip(cuts, cuts[1:], strict=False):
        spans = sorted((h[2], h[3]) for h in holes if h[0] <= a and b <= h[1])
        low = 0.0
        for z0, z1 in (*spans, (HIGH, HIGH)):
            if z0 > low:
                on.box((a, v, low), (b, v + 2.0, z0), WALL)
            low = z1
    on.thing(0, 0)
    free = [(a, b) for a, b in zip(cuts, cuts[1:], strict=False) if not any(h[0] <= a and b <= h[1] and h[2] < 14 for h in holes)]
    for a, b in free:  # a darker plate at its foot, where boots and carts knock it
        on.box((a, v - 0.25, 0.0), (b, v, 13.0), WALL_DARK)
        on.box((a, v - 0.35, 13.0), (b, v, 13.8), OLIVE_DARK)
    for u in seams:
        on.box((u - 0.35, v - 0.2, 13.8), (u + 0.35, v, HIGH - 8), WALL_DARK)


def roof(on, u0, u1, v0, v1, words):
    """A flat roof that stands out on every side, tarred, with the word on its front board, the stove's pipe and a flood lamp."""
    a, b, c, d = u0 - 4.0, u1 + 4.0, v0 - 6.0, v1 + 2.0
    on.thing(3.5, 1)
    on.box((a, c, HIGH), (b, d, HIGH + 9.6), ROOF_DARK)
    on.thing(0, 1)
    on.box((a + 1.6, c + 1.6, HIGH + 9.6), (b - 1.6, d - 1.6, HIGH + 9.9), ROOF)
    count = round((b - a - 3.2) / 6.0)
    for k in range(1, count):  # sheets of steel with a folded seam between, the rain running off to the back
        u = round(a + 1.6 + (b - a - 3.2) * k / count)
        on.thing(0, 0)
        on.box((u - 0.5, c + 1.6, HIGH + 9.9), (u + 0.5, d - 1.6, HIGH + 10.9), ROOF_LIGHT)
        on.box((u + 0.5, c + 1.6, HIGH + 9.9), (u + 1.5, d - 1.6, HIGH + 10.0), ROOF_DARK)
    if words:
        on.thing(0, 0)
        on.box((a + 0.6, c - 0.3, HIGH + 0.6), (b - 0.6, c, HIGH + 9.2), WHITE)
        on.words((words,), (a + b) / 2, level(on.at(0.0, c - 0.5)[1], HIGH + 8.0), c - 0.5, INKY)


def pipe(on, u, v):
    foot = HIGH + 10.0
    on.thing(2, 1)
    on.scene.turned(on.at(u, v, foot), [(4.6, 0.0), (4.2, 1.0), (2.9, 1.6)], IRON, 18)
    on.thing(2.5, 1)
    on.post(u, v, foot, foot + 17.0, 2.4, STEEL, 18)
    on.thing(2, 1)
    on.scene.turned(on.at(u, v, foot + 8.0), [(2.8, 0.0), (2.8, 1.2)], STEEL_LIGHT, 18)
    on.scene.turned(on.at(u, v, foot + 18.4), [(4.8, 0.0), (3.6, 1.8), (0.4, 3.6)], IRON_LIGHT, 18)


def flood(on, u, v):
    foot = HIGH + 9.8
    on.thing(2, 1)
    on.post(u, v, foot, foot + 6.0, 0.8, IRON, 8)
    on.box((u - 4.2, v - 2.2, foot + 5.0), (u + 4.2, v + 1.8, foot + 11.0), IRON)
    on.thing(0, 0)
    on.box((u - 3.3, v - 2.5, foot + 5.9), (u + 3.3, v - 2.2, foot + 10.1), "f3ecc9")


def notice(on, u, v, z, wide=9.0, high=14.0):
    """What the city has to say: a sheet behind glass with a red bar and lines."""
    on.thing(1.5, 0.8)
    on.box((u - wide / 2, v - 0.9, z), (u + wide / 2, v, z + high), OLIVE_DARK)
    on.thing(0, 0)
    on.box((u - wide / 2 + 1, v - 1.1, z + 1), (u + wide / 2 - 1, v - 0.9, z + high - 1), WHITE)
    on.box((u - wide / 2 + 1, v - 1.25, z + high - 4.0), (u + wide / 2 - 1, v - 1.1, z + high - 1.6), RED)
    for k in range(3):
        on.box((u - wide / 2 + 2, v - 1.25, z + 2.2 + 2.6 * k), (u + wide / 2 - 2, v - 1.1, z + 3.3 + 2.6 * k), "6d6a66")


def duckboard(on, u0, u1, v0, v1):
    """The slats the guard stands on, off the wet stones."""
    for u in (u0 + 2, u1 - 2):
        on.thing(1, 0.6)
        on.box((u - 1.2, v0, 0.0), (u + 1.2, v1, 1.2), BOARD_DARK)
    count = max(3, round((v1 - v0) / 4.6))
    for k in range(count):
        v = v0 + (k + 0.5) * (v1 - v0) / count
        on.thing(1, 0.6)
        on.box((u0, v - 1.6, 1.2), (u1, v + 1.6, 2.0), (BOARD, BOARD_LIGHT)[k % 2])


def booth(on, wide, v0, v1, way, opened, narrow=False):
    """A booth from `-wide` to `wide`, its front at `v0`, its back at `v1`. The door is at the side `way` points to, the window at the other."""
    on.thing(3, 1)
    on.box((-wide - 1.0, v0 - 1.5, 0.0), (wide + 1.0, v1 + 1.0, 1.6), "7d7a72")
    side = 1.0 if way > 0 else -1.0
    leaf = 17.0 if narrow else 18.5
    d0, d1 = sorted((side * (wide - 3.4), side * (wide - 3.4 - leaf)))
    w0, w1 = sorted((side * (wide - 3.4 - leaf - (5.0 if narrow else 9.0)), side * (-wide + 3.6)))
    inside(on, -wide, wide, v0, v1)
    on.thing(3, 1)
    for u in (-wide, wide - 2.0):
        on.box((u, v0 + 2.0, 1.6), (u + 2.0, v1, HIGH), WALL)
    on.box((-wide, v1 - 1.2, 1.6), (wide, v1, HIGH), WALL)
    wall(on, -wide, wide, v0, [(d0, d1, 0.0, 49.0), (w0, w1, 27.0, 47.0)])
    window(on, w0, w1, 27.0, 47.0, v0)
    door(on, d0, d1, v0, opened, side)
    roof(on, -wide, wide, v0, v1, "CHECKPOINT")
    lamp(on, (d0 + d1) / 2 if not narrow else d0 - side * 0.0, v0, 53.5)
    if not narrow:
        notice(on, (d0 if side > 0 else d1) - side * 4.6 + 0.0, v0, 27.0, 6.6, 14.0)
    pipe(on, -side * wide * 0.5, v1 - 10.0)
    flood(on, side * (wide - 3.0), v0 - 1.0)


def back(on, wide, v0, v1):
    """The booth from behind: a wall of plates with a small barred window, a vent and the stove's bottle of gas."""
    on.thing(3, 1)
    on.box((-wide - 1.0, v0 - 1.0, 0.0), (wide + 1.0, v1 + 1.0, 1.6), "7d7a72")
    inside(on, -wide, wide, v0, v1)
    on.thing(3, 1)
    for u in (-wide, wide - 2.0):
        on.box((u, v0 + 2.0, 1.6), (u + 2.0, v1, HIGH), WALL)
    wall(on, -wide, wide, v0, [(-7.0, 9.0, 32.0, 47.0)], (-wide * 0.55, wide * 0.72))
    window(on, -7.0, 9.0, 32.0, 47.0, v0, shelf=False)
    on.thing(1, 0.6)
    for u in (-4.0, 0.2, 4.6):
        on.tube([(u, v0 - 1.4, 31.0), (u, v0 - 1.4, 48.0)], 0.5, IRON, 6)
    roof(on, -wide, wide, v0, v1, "CHECKPOINT")
    pipe(on, wide * 0.5, v1 - 12.0)
    flood(on, -wide + 4.0, v1 - 6.0)


def rail(on, u0, u1, v):
    """Two striped boards on steel posts between the booth and the wall or the curb, where nobody is to slip past."""
    from pieces import striped

    for u in (u0 + 1.0, u1 - 1.0):
        on.thing(2, 1)
        on.box((u - 1.0, v + 0.8, 0.0), (u + 1.0, v + 2.6, 30.0), IRON_LIGHT)
    for low in (9.0, 21.0):
        on.thing(2.5, 1)
        a, b = on.at(u0, v), on.at(u1, v)
        striped(on.scene, a[:2], b[:2], low, low + 7.0, 1.4, 4.0, 2.2)


def up(scene, side, opened):
    """On a street running up, on the sidewalk to the left (-1) or to the right (1) of the road. The door is at the houses' side."""
    flat(scene)
    on = Frame(scene)
    v0, v1 = -7.0, 40.0  # no deeper, so that whoever comes from above is not long hidden behind it
    rail(on, 27.0, 39.5, 14.0)
    rail(on, -39.5, -27.0, 14.0)
    booth(on, 27.0, v0, v1, side, opened)
    duckboard(on, -13.0, 13.0, -32.0 / S + 3.0, -20.0)
    for u in (-1.0, 1.0):
        bags(Frame(scene, (u * 27.0, 0.0, 0.0), math.pi / 2), -32.0 / S + 1.0, -14.0, 0.0, 3, 21 + int(u), rows=1, long=11.5, deep=10.0)


def across(scene, lower, opened=False):
    """On a street running across: on the upper sidewalk its front is toward the road and the camera, on the lower one it is seen from behind and
    its foot goes on under the roof. The guard's place is to the right of it."""
    flat(scene)
    on = Frame(scene, (-10.0, 0.0, 0.0))
    if lower:
        back(on, 21.0, -32.0 / S + 1.0, 8.0)
        free = (16.0, 34.0 / S)
    else:
        booth(on, 21.0, -8.0, 32.0 / S - 1.0, -1, opened, narrow=True)
        free = (-34.0 / S, -16.0)
    # Sandbags from the booth to the curb on the left, and on the right before and behind the guard's place.
    bags(Frame(scene, (-26.0, 0.0, 0.0), math.pi / 2), *free, 0.0, 4 if not lower else 4, 31, rows=1, long=11.5, deep=10.0)
    for a, b, seed in ((-33.0 / S, -21.0, 41), (21.0, 33.0 / S, 42)):
        bags(Frame(scene, (23.0, 0.0, 0.0), math.pi / 2), a, b, 0.0, 3, seed, rows=2, long=11.5, deep=9.0)
    duckboard(Frame(scene, (22.0, 0.0, 0.0)), -9.0, 9.0, -12.0, 12.0)


THINGS = {
    "hut_left": lambda scene: up(scene, -1, False), "hut_left_open": lambda scene: up(scene, -1, True),
    "hut_right": lambda scene: up(scene, 1, False), "hut_right_open": lambda scene: up(scene, 1, True),
    "hut_upper": lambda scene: across(scene, False), "hut_upper_open": lambda scene: across(scene, False, True),
    "hut_lower": lambda scene: across(scene, True),
}  # fmt: skip
THINGS |= {f"{name}_dark": without_power(build) for name, build in THINGS.items()}
assert PIXEL_UP and WALL_LIGHT
