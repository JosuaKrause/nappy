"""What stands at the curb of a street: the hydrant and its posts, the two mailboxes, and six things nobody asked for.

One unit is 4 cm, one pixel across the picture; x runs east, y north, z up, and the middle of a foot is at (0, 0, 0).
A thing is built with its front to the south and turned from there. The hydrant, its posts and the box with no slot are
after `docs/reference/hydrant-*.jpg` and `mailbox-pole-alley-01.jpg`.
"""

import itertools
import math

from drawing import blend
from kit import swung
from stand import flat

TAU = math.tau
WAYS = {"south": 0.0, "east": TAU / 4, "north": TAU / 2, "west": -TAU / 4}
IRON, IRON_LIGHT, IRON_DARK = "41484a", "5d6668", "32383a"  # the street lamps' and the benches'
BLACK, BLACK_LIGHT = "3f4348", "6a7076"  # the hydrant's paint
SILVER, SILVER_LIGHT, SILVER_DARK = "989d9e", "b3b7b5", "787e80"
RUST, BRASS, HOLLOW = "7f6450", "96876a", "1e1d20"
STEEL, STEEL_LIGHT, STEEL_DARK = "8f9798", "b4bab9", "6c7475"
WHITE, BLUE = "dbd8cd", "3f5f94"  # the mail truck's
BLUE_DARK, BLUE_LIGHT = blend(BLUE, "000000", 0.22), blend(BLUE, "ffffff", 0.16)
GREEN = "3d5248"  # the box with no slot
GLASS_DARK, PAPER, PRINT = "2b3138", "d6d1c2", "8d8a82"
BOX_RED = "8c4d45"  # as dull as the playground's: the mark that ends a day is 8f2f38, and only marks have it


def lathe(scene, at, turn, profile, color, sides=20, smooth=True, closed=True):
    """A thing turned on a lathe whose axis lies level and points away from the south by `turn`: `profile` are (radius,
    how far out)."""
    x, y, z = at
    out, across = (math.sin(turn), -math.cos(turn)), (math.cos(turn), math.sin(turn))
    points = []
    for r, h in profile:
        for k in range(sides):
            a = TAU * k / sides
            u, v = r * math.cos(a), r * math.sin(a)
            points.append((x + out[0] * h + across[0] * u, y + out[1] * h + across[1] * u, z + v))
    scene._skin(points, len(profile), sides, color, smooth, "solid", [0, len(profile) - 1] if closed else [])


def patch(scene, r, middle, wide, low, high, color):
    """A stain or a light on an upright round of radius `r`: `wide` of the round, from one height to another."""
    n = 6
    ring = [middle - wide / 2 + wide * k / n for k in range(n + 1)]
    points = [(r * math.cos(a), r * math.sin(a), z) for z in (low, high) for a in ring]
    scene.add(points, [(k, k + 1, n + 2 + k, n + 1 + k) for k in range(n)], color, True)


def facing(scene, way, build):
    """Stands what `build` builds on the ground, turned from the south to `way`."""
    flat(scene)
    since = len(scene.lines)
    build(scene)
    swung(scene, since, (0, 0), WAYS[way])


# ---------------------------------------------------------------------------------- the hydrant ---


def chain(scene, path):
    """Links along points, each a small egg, every other one lighter."""
    scene.thing(0, 0)
    for k, (a, b) in enumerate(itertools.pairwise(path)):
        for part in (0.25, 0.75):
            at = tuple(p + (q - p) * part for p, q in zip(a, b, strict=True))
            light = (k + (part > 0.5)) % 2
            scene.ball(at, (0.42, 0.42, 0.55), STEEL_DARK if light else IRON, around=8, down=6)


def outlet(scene, turn, r, reach, capped):
    """One of the hydrant's two mouths, `reach` from its middle, with its cap screwed on and hanging on a chain from
    under it, or open with the chain hanging loose."""
    out, z = (math.sin(turn), -math.cos(turn)), 12.6

    def at(far, up, aside=0.0):
        return out[0] * far - out[1] * aside, out[1] * far + out[0] * aside, up

    scene.thing(2, 1)
    lathe(scene, (0, 0, z), turn, [(r + 0.5, 1.6), (r + 0.5, 2.9), (r, 3.4), (r, reach)], BLACK)
    scene.thing(2, 1)
    if capped:
        cap = r + 0.55
        lathe(scene, (0, 0, z), turn, [(cap, reach), (cap, reach + 1.5), (cap - 0.4, reach + 1.8)], BLACK_LIGHT)
        lathe(scene, (0, 0, z), turn, [(1.0, reach + 1.8), (0.85, reach + 3.2)], BLACK, 5, False)
        chain(
            scene,
            [
                at(reach + 0.6, z - cap, 0.2),
                at(reach + 0.9, z - cap - 2.4, 0.6),
                at(reach - 0.2, z - cap - 3.6, 0.9),
                at(reach - 1.6, z - cap - 2.4, 1.0),
            ],
        )
        return
    lathe(
        scene,
        (0, 0, z),
        turn,
        [(r + 0.35, reach - 0.6), (r + 0.35, reach + 0.5), (r - 0.35, reach + 0.5), (r - 0.4, reach - 1.4)],
        BRASS,
        closed=False,
    )
    scene.thing(0, 0)
    lathe(scene, (0, 0, z), turn, [(r - 0.38, reach - 1.4), (r - 0.38, reach - 1.3)], HOLLOW)
    chain(scene, [at(3.0, z - r - 0.3, 0.6), at(3.3, z - r - 2.6, 0.7), at(3.2, z - r - 5.0, 0.6)])


def hydrant(scene, way="south", caps=(True, True)):
    """A hydrant of 86 cm: a pipe out of the ground, the ring it is bolted on with, a black barrel with a wide mouth and
    a narrow one, both aslant to the road it faces, and a silver head with a nut on it. `caps` are the two mouths'."""

    def build(scene):
        scene.thing(4, 2)
        scene.turned((0, 0, 0), [(2.7, 0.0), (2.5, 2.0)], BLACK, 20)
        scene.turned((0, 0, 2.0), [(4.0, 0.0), (4.2, 0.2), (4.2, 0.9), (3.0, 1.0)], BLACK, 24)
        scene.turned((0, 0, 3.1), [(4.2, 0.0), (4.2, 0.8), (3.9, 1.0), (2.9, 1.4)], BLACK_LIGHT, 24)
        for k in range(8):
            a = TAU * (k + 0.5) / 8
            scene.turned((3.6 * math.cos(a), 3.6 * math.sin(a), 4.0), [(0.45, 0.0), (0.45, 0.5)], IRON_DARK, 6, False)
        scene.thing(4, 1)
        scene.turned((0, 0, 4.2), [(2.9, 0.0), (2.75, 1.0), (2.75, 12.2)], BLACK, 24)
        scene.thing(0, 0)
        patch(scene, 2.82, -TAU / 4, 0.5, 5.0, 15.6, BLACK_LIGHT)
        scene.thing(3, 1)
        scene.turned((0, 0, 16.2), [(2.9, 0.0), (3.0, 0.3), (3.0, 2.0), (2.8, 2.2)], SILVER, 24)
        scene.thing(0, 1)
        scene.turned((0, 0, 18.4), [(2.8, 0.0), (2.5, 0.8), (1.7, 1.4), (1.0, 1.5)], SILVER_LIGHT, 24)
        scene.thing(2, 1)
        scene.turned((0, 0, 19.8), [(1.0, 0.0), (0.85, 1.8)], SILVER_DARK, 5, False)
        scene.thing(0, 0)
        for a in (-2.6, -0.9):  # where the silver ran down on the black
            patch(scene, 2.8, a, 0.22, 15.1, 16.3, SILVER_DARK)
        outlet(scene, -TAU / 8, 2.4, 4.6, caps[0])
        outlet(scene, TAU / 8, 1.6, 4.4, caps[1])

    facing(scene, way, build)


def post(scene, worn=False):
    """One of the two posts that keep cars off a hydrant: a silver pipe of 76 cm with a flat cap, or one that has lost
    it and is hollow, rusted at its foot."""
    flat(scene)
    scene.thing(4, 2)
    if worn:
        scene.turned((0, 0, 0), [(2.5, 0.0), (2.5, 17.6)], SILVER, 22)
        scene.thing(0, 0)
        scene.turned((0, 0, 17.6), [(2.5, 0.0), (2.5, 0.1)], BRASS, 22)
        scene.turned((0, 0, 17.7), [(1.95, 0.0), (1.95, 0.1)], HOLLOW, 22)
        for middle, wide, low, high in (
            (-1.9, 0.9, 12.8, 14.4),
            (-1.2, 0.5, 8.0, 10.4),
            (-2.3, 0.8, 0.0, 3.0),
            (-1.1, 1.1, 0.0, 1.8),
        ):
            patch(scene, 2.56, middle, wide, low, high, RUST)
        return
    scene.turned((0, 0, 0), [(2.5, 0.0), (2.5, 17.2)], SILVER, 22)
    scene.thing(0, 0)
    patch(scene, 2.56, -1.9, 0.6, 2.0, 16.4, SILVER_LIGHT)
    patch(scene, 2.56, -1.0, 1.0, 0.0, 1.5, RUST)
    scene.thing(3, 1)
    scene.turned((0, 0, 17.0), [(2.95, 0.0), (2.95, 1.6), (2.6, 2.0), (0.1, 2.4)], SILVER_LIGHT, 22)


# ---------------------------------------------------------------------------------- the mailboxes ---

HALF, DEEP, LEGS, SPRING = 7.0, 6.4, 4.6, 25.4  # half as wide, half as deep, how high its floor is, where its top bends


def arched(scene, half, low, spring, y0, y1, color, steps=18):
    """A box with a round top that runs from its front to its back."""
    bend = [
        (half * math.cos(math.pi * k / steps), spring + half * math.sin(math.pi * k / steps)) for k in range(steps + 1)
    ]
    line = [(half, low), *bend, (-half, low)]
    n = len(line)
    points = [(x, y, z) for y in (y0, y1) for x, z in line]
    scene.add(points, [(k, k + 1, n + k + 1, n + k) for k in range(n - 1)], color, True)
    for y in (y0, y1):
        scene.add([(x, y, z) for x, z in line], [tuple(range(n))], color)
    scene.add([(half, y0, low), (-half, y0, low), (-half, y1, low), (half, y1, low)], [(0, 1, 2, 3)], color)


def envelope(scene, spot, wide, field):
    """The service's sign: a white envelope. `spot(a, b, lift)` puts a point of it, seen from before it."""
    half, high = wide / 2, wide * 0.33

    def lay(outline, color, lift):
        scene.add([spot(a, b, lift) for a, b in outline], [tuple(range(len(outline)))], color)

    scene.thing(0, 0)
    lay([(-half, -high), (half, -high), (half, high), (-half, high)], WHITE, 0.10)
    for side in (-1, 1):
        a, b, wide_line = (side * half, high), (0.0, -high * 0.25), 1.05
        long = math.dist(a, b)
        u, v = (b[1] - a[1]) / long * wide_line / 2, (a[0] - b[0]) / long * wide_line / 2
        lay([(a[0] + u, a[1] + v), (b[0] + u, b[1] + v), (b[0] - u, b[1] - v), (a[0] - u, a[1] - v)], field, 0.16)


def letter_body(scene, color, dark, light):
    """The box both kinds have: on four legs of angle iron, with a round top and a riveted rim at both ends."""
    for x in (-1, 1):
        for y in (-1, 1):
            scene.thing(3, 1)
            a, b = x * (HALF + 0.1), y * (DEEP - 0.2)
            scene.box((a - x * 1.5, b - y * 0.4, 0.4), (a, b, LEGS + 3.0), dark, 0.1)
            scene.box((a - x * 0.4, b - y * 1.5, 0.4), (a, b, LEGS + 3.0), dark, 0.1)
            scene.box((a - x * 2.0, b - y * 2.0, 0.0), (a + x * 0.5, b + y * 0.5, 0.5), dark)
    scene.thing(4, 1)
    arched(scene, HALF, LEGS, SPRING, -DEEP, DEEP, color)
    for y in (-DEEP, DEEP - 0.7):
        scene.thing(0, 1)
        arched_rim(scene, HALF + 0.35, HALF - 0.5, y - 0.15, y + 0.85, light)


def arched_rim(scene, outer, inner, y0, y1, color, steps=18):
    """A rim along the edge of an end."""

    def line(r):
        bend = [
            (r * math.cos(math.pi * k / steps), SPRING + r * math.sin(math.pi * k / steps)) for k in range(steps + 1)
        ]
        return [(r, LEGS), *bend, (-r, LEGS)]

    n = steps + 3
    points = [(x, y, z) for y in (y0, y1) for r in (outer, inner) for x, z in line(r)]
    faces = []
    for k in range(n - 1):
        for a, b in ((0, n), (2 * n, 3 * n), (0, 2 * n), (n, 3 * n)):
            faces.append((a + k, a + k + 1, b + k + 1, b + k))
    scene.add(points, faces, color)


def mailbox(scene, way="south"):
    """A box for letters of the mail truck's service: blue, its envelope on all four sides, with a drawer one pulls
    down by its bar to throw a letter in."""

    def build(scene):
        letter_body(scene, BLUE, BLUE_DARK, BLUE_LIGHT)
        scene.thing(2, 1)
        scene.box((-5.3, -DEEP - 0.9, 21.6), (5.3, -DEEP + 0.4, 27.6), WHITE, 0.4)
        scene.thing(0, 0)
        scene.box((-4.6, -DEEP - 1.0, 26.2), (4.6, -DEEP - 0.8, 27.2), GLASS_DARK)  # the gap the drawer opens at
        scene.thing(1.5, 0)
        scene.tube(
            [(-3.6, -DEEP - 0.9, 23.4), (-3.4, -DEEP - 2.2, 23.4), (3.4, -DEEP - 2.2, 23.4), (3.6, -DEEP - 0.9, 23.4)],
            0.5,
            STEEL,
            8,
        )
        envelope(scene, lambda a, b, lift: (a, -DEEP - 0.15 - lift, 14.6 + b), 9.6, BLUE)
        envelope(scene, lambda a, b, lift: (-a, DEEP + 0.15 + lift, 17.0 + b), 9.6, BLUE)
        for side in (-1, 1):
            envelope(scene, lambda a, b, lift, s=side: (s * (HALF + lift), s * a, 18.0 + b), 9.0, BLUE)
            scene.thing(0, 0)
            scene.box((side * HALF, -DEEP + 0.9, 7.4), (side * (HALF + 0.12), DEEP - 0.9, 9.2), WHITE)
        for low, high in ((-DEEP - 0.2, -DEEP), (DEEP, DEEP + 0.2)):
            scene.box((-HALF + 0.6, low, 7.4), (HALF - 0.6, high, 9.2), WHITE)

    facing(scene, way, build)


def relay_box(scene, way="south"):
    """The box of the photograph: the same iron in dark green and no slot, where the carriers of the service find the
    bags for the rest of their round. A door with two hinges and a lock."""

    def build(scene):
        letter_body(scene, GREEN, blend(GREEN, "000000", 0.25), blend(GREEN, "ffffff", 0.12))
        scene.thing(1.5, 1)
        scene.box((-5.5, -DEEP - 0.6, 6.4), (5.5, -DEEP + 0.2, 24.2), blend(GREEN, "ffffff", 0.05), 0.3)
        scene.thing(0, 0)
        for z in (9.0, 20.6):
            scene.box((-6.2, -DEEP - 0.9, z), (-4.4, -DEEP - 0.5, z + 1.6), blend(GREEN, "ffffff", 0.2))
        scene.ball((4.0, -DEEP - 0.7, 15.4), (0.9, 0.4, 0.9), BRASS, around=12, down=8)
        for k in range(7):  # the rivets over the door
            a = math.pi * (k + 0.5) / 7
            scene.ball(
                (5.6 * math.cos(a), -DEEP - 0.2, SPRING + 5.6 * math.sin(a)),
                (0.35, 0.3, 0.35),
                blend(GREEN, "ffffff", 0.25),
                around=8,
                down=6,
            )

    facing(scene, way, build)


# ---------------------------------------------------------------------------------- nobody asked for these ---


def news_boxes(scene, way="south"):
    """Three boxes that sell newspapers, side by side, each with a window, a paper in it and a slot for coins."""

    def build(scene):
        for x, high, color in ((-12.4, 29.0, "5c7361"), (0.0, 27.0, "a39c8a"), (12.4, 29.0, "566d7c")):
            dark, light = blend(color, "000000", 0.22), blend(color, "ffffff", 0.16)
            scene.thing(4, 2)
            scene.box((x - 4.4, -4.0, 0.0), (x + 4.4, 4.2, 9.0), dark, 0.4)
            scene.box((x - 5.6, -5.0, 9.0), (x + 5.6, 5.0, high - 5.0), color, 0.5)
            scene.thing(3, 1)
            scene.box((x - 5.6, -3.4, high - 5.0), (x + 5.6, 5.0, high), light, 0.8)
            scene.thing(1.5, 0)
            scene.frame(x - 4.7, x + 4.7, 11.2, high - 6.0, -5.5, -4.9, 0.8, light)
            scene.thing(0, 0)
            scene.box((x - 4.0, -5.1, 12.0), (x + 4.0, -5.0, high - 6.8), GLASS_DARK)
            scene.box((x - 3.1, -5.2, 12.0), (x + 3.1, -5.1, high - 8.0), PAPER)
            top = high - 9.2
            scene.box((x - 2.6, -5.3, top - 0.6), (x + 2.6, -5.2, top + 0.6), PRINT)
            scene.box((x - 2.6, -5.3, 12.4), (x + 0.2, -5.2, top - 1.8), PRINT)
            scene.box((x + 1.2, -3.6, high - 3.4), (x + 3.6, -3.4, high - 1.4), dark)
            scene.tube([(x - 2.6, -5.6, high - 5.6), (x + 2.6, -5.6, high - 5.6)], 0.4, STEEL_LIGHT, 6)

    facing(scene, way, build)


def parking_meter(scene, way="south"):
    """A meter for one parked car: a post and a head with a round top and a window with a hand in it."""

    def build(scene):
        scene.thing(3, 2)
        scene.turned((0, 0, 0), [(2.6, 0.0), (2.6, 0.8), (1.6, 1.2)], STEEL_DARK, 16)
        scene.thing(3, 1)
        scene.turned((0, 0, 1.2), [(1.25, 0.0), (1.25, 23.6)], STEEL_DARK, 14)
        scene.turned((0, 0, 24.0), [(1.7, 0.0), (2.1, 1.0), (2.1, 1.8)], STEEL, 14)
        scene.thing(4, 1)
        lathe_head(scene, 3.3, 25.8, 32.0, 2.1, STEEL)
        scene.thing(0, 0)
        half = [(2.3 * math.cos(math.pi * k / 10), -2.2, 31.6 + 2.3 * math.sin(math.pi * k / 10)) for k in range(11)]
        scene.add(half, [tuple(range(11))], PAPER)
        scene.tube([(0, -2.3, 31.7), (1.1, -2.3, 33.2)], 0.28, HOLLOW, 5)
        scene.box((-2.3, -2.3, 29.4), (2.3, -2.2, 30.6), GLASS_DARK)
        scene.box((-1.0, -2.3, 26.9), (1.0, -2.2, 28.4), STEEL_LIGHT)
        scene.ball((0, -2.5, 27.7), (0.5, 0.4, 0.5), IRON_DARK, around=8, down=6)

    facing(scene, way, build)


def lathe_head(scene, half, low, spring, deep, color):
    """The head of a meter: upright sides and a round top, `deep` to the front and as much to the back."""
    steps = 12
    bend = [
        (half * math.cos(math.pi * k / steps), spring + half * math.sin(math.pi * k / steps)) for k in range(steps + 1)
    ]
    line = [(half * 0.8, low), (half, low + 1.4), *bend, (-half, low + 1.4), (-half * 0.8, low)]
    n = len(line)
    points = [(x, y, z) for y in (-deep, deep) for x, z in line]
    faces = [(k, (k + 1) % n, n + (k + 1) % n, n + k) for k in range(n)]
    scene.add(points, [*faces, tuple(range(n)), tuple(range(n, 2 * n))], color)


def hoop(scene):
    """The stand: a steel pipe bent to a hoop, 80 cm wide and high, its long way east and west."""
    for x in (-10.0, 10.0):
        scene.thing(2, 2)
        scene.turned((x, 0, 0), [(2.2, 0.0), (2.2, 0.5)], STEEL_DARK, 14)
    path = [(-10.0, 0, 0.5), (-10.0, 0, 15.0)]
    path += [
        (-5.0 - 5.0 * math.cos(math.pi / 2 * k / 6), 0, 15.0 + 5.0 * math.sin(math.pi / 2 * k / 6)) for k in range(1, 7)
    ]
    path += [
        (5.0 + 5.0 * math.sin(math.pi / 2 * k / 6), 0, 15.0 + 5.0 * math.cos(math.pi / 2 * k / 6)) for k in range(7)
    ]
    scene.thing(3, 1)
    scene.tube([*path, (10.0, 0, 0.5)], 0.95, STEEL_LIGHT, 10)


def bicycle(scene, y, paint="6f8178"):
    """A bicycle 1.7 m long that heads east, leaning a little on the hoop, with mudguards, a rack and a lock."""
    r, back, front = 8.2, -12.6, 13.0

    def at(x, z, aside=0.0):
        return x, y + aside + (z - 12.0) * 0.06, z

    for x in (back, front):
        scene.thing(1.5, 0)
        ring = [at(x + r * math.cos(TAU * k / 28), r + 0.4 + r * math.sin(TAU * k / 28)) for k in range(29)]
        scene.tube(ring, 0.62, HOLLOW, 7)
        scene.thing(0, 0)
        ring = [
            at(x + (r - 1.0) * math.cos(TAU * k / 28), r + 0.4 + (r - 1.0) * math.sin(TAU * k / 28)) for k in range(29)
        ]
        scene.tube(ring, 0.32, STEEL_LIGHT, 6)
        for k in range(10):
            a = TAU * k / 10
            scene.tube(
                [at(x, r + 0.4), at(x + (r - 1.0) * math.cos(a), r + 0.4 + (r - 1.0) * math.sin(a))], 0.12, STEEL, 4
            )
        scene.ball(at(x, r + 0.4), (0.9, 1.2, 0.9), STEEL_DARK, around=10, down=8)
        guard = [
            at(x + (r + 1.1) * math.cos(a), r + 0.4 + (r + 1.1) * math.sin(a))
            for a in (math.radians(d) for d in range(50, 171, 12))
        ]
        scene.tube(guard, 0.45, blend(paint, "000000", 0.2), 6)
    crank, seat, head, hub = (-1.6, 7.4), (-4.6, 18.6), (9.4, 19.4), (back, r + 0.4)
    scene.thing(1.5, 0)
    for a, b, wide in (
        (crank, seat, 0.7),
        (crank, (9.9, 17.4), 0.8),
        (seat, head, 0.7),
        (hub, crank, 0.5),
        (hub, seat, 0.5),
        (head, (front, r + 0.4), 0.6),
    ):
        scene.tube([at(*a), at(*b)], wide, paint, 8)
    scene.thing(1.5, 0)
    scene.tube([at(*seat), at(-5.4, 22.0)], 0.45, STEEL_LIGHT, 7)
    scene.ball(at(-5.6, 22.8), (3.0, 1.7, 0.8), "4a3b34", around=14, down=8)
    scene.thing(1.5, 0)
    scene.tube([at(*head), at(8.8, 23.6)], 0.45, STEEL_LIGHT, 7)
    scene.tube(
        [at(7.0, 23.4, -5.2), at(9.4, 23.9, -3.2), at(9.8, 23.9), at(9.4, 23.9, 3.2), at(7.0, 23.4, 5.2)], 0.5, STEEL, 7
    )
    for side in (-1, 1):
        scene.tube([at(6.4, 23.3, side * 5.4), at(8.0, 23.6, side * 4.6)], 0.75, "4a3b34", 7)
    scene.thing(0, 0)
    lathe(scene, at(*crank, -0.9), 0.0, [(2.0, 0.0), (2.0, 0.3)], STEEL_DARK)
    for side in (-1, 1):
        a, b = at(*crank, side * 1.2), at(crank[0] + side * 1.4, crank[1] - side * 3.4, side * 1.4)
        scene.tube([a, b], 0.35, STEEL, 6)
        scene.box((b[0] - 1.2, b[1] + side * 0.2, b[2] - 0.3), (b[0] + 1.2, b[1] + side * 2.0, b[2] + 0.3), HOLLOW)
    scene.thing(1, 0)
    for side in (-1.4, 1.4):
        scene.tube([at(-5.6, 18.4, side), at(-18.0, 18.6, side)], 0.35, STEEL_DARK, 6)
    for x in (-9.0, -12.0, -15.0, -18.0):
        scene.tube([at(x, 18.6, -1.4), at(x, 18.6, 1.4)], 0.3, STEEL_DARK, 6)
    scene.tube([at(-15.0, 18.4), at(back, r + 0.4)], 0.3, STEEL_DARK, 6)
    scene.thing(1.5, 0)  # the lock, round the hoop and the frame
    ring = [
        (-10.0 + 1.9 * math.cos(TAU * k / 14), 0.5 * y + (abs(y) * 0.5 + 1.2) * math.sin(TAU * k / 14), 11.6)
        for k in range(15)
    ]
    scene.tube(ring, 0.5, IRON_DARK, 6)


def bike_stand(scene, way="east", used=False):
    """The stand, with a bicycle that heads `way` or none."""
    flat(scene)
    since = len(scene.lines)
    hoop(scene)
    if used:
        bicycle(scene, -2.6)
    swung(scene, since, (0, 0), WAYS[way] - TAU / 4)


def street_sign(scene):
    """The names of two streets on a post 2.9 m high. Where the letters would be is a row of pale strokes, since the
    city's streets have no names. It looks the same from a street as from the one that crosses it."""
    flat(scene)
    scene.thing(3, 2)
    scene.turned((0, 0, 0), [(2.4, 0.0), (2.4, 0.8), (1.5, 1.4)], IRON_DARK, 16)
    scene.thing(3, 1)
    scene.turned((0, 0, 1.4), [(1.15, 0.0), (1.15, 77.0)], IRON, 14)
    scene.ball((0, 0, 79.0), (1.6, 1.6, 1.6), IRON_LIGHT, around=12, down=8)
    sign, pale = "3c5a4e", "cfd0c2"
    for z, turn in ((63.0, 0.0), (70.6, TAU / 4)):
        since = len(scene.lines)
        scene.thing(3, 1)
        scene.box((-13.0, -1.9, z), (13.0, -1.2, z + 6.6), pale, 0.1)
        scene.thing(0, 0)
        scene.box((-12.3, -2.0, z + 0.7), (12.3, -1.8, z + 5.9), sign)
        for a, b in ((-10.4, -6.4), (-5.2, -2.8), (-1.6, 3.6), (4.8, 7.2), (8.4, 10.2)):
            scene.box((a, -2.1, z + 2.4), (b, -1.9, z + 4.2), pale)
        scene.thing(1.5, 0)
        scene.box((-1.7, -2.2, z - 0.8), (1.7, 1.4, z), IRON_LIGHT, 0.2)
        swung(scene, since, (0, 0), turn)


def fire_alarm(scene, way="south"):
    """A post to call the firemen from: cast iron, with a small house of dull red on it that has a handle behind a
    pane."""

    def build(scene):
        scene.thing(4, 2)
        scene.turned((0, 0, 0), [(5.0, 0.0), (5.0, 1.6), (4.0, 2.6), (3.6, 6.0), (2.4, 8.4)], IRON, 8, False)
        scene.thing(3, 1)
        scene.turned((0, 0, 8.4), [(2.4, 0.0), (1.9, 1.4), (1.7, 11.0), (2.6, 12.4), (3.6, 13.6)], IRON, 8, False)
        scene.thing(4, 1)
        scene.box((-4.4, -3.2, 22.0), (4.4, 3.2, 33.4), BOX_RED, 0.5)
        scene.thing(3, 1)
        red = blend(BOX_RED, "ffffff", 0.1)
        roof = [(x, y, 33.2) for x, y in ((-5.2, -3.9), (5.2, -3.9), (5.2, 3.9), (-5.2, 3.9))] + [
            (0, -3.9, 37.0),
            (0, 3.9, 37.0),
        ]
        scene.add(roof, [(0, 1, 4), (2, 3, 5), (1, 2, 5, 4), (3, 0, 4, 5), (0, 1, 2, 3)], red)
        scene.thing(0, 0)
        scene.box((-2.9, -3.4, 25.8), (2.9, -3.2, 31.6), PAPER)
        scene.box((-2.2, -3.5, 26.5), (2.2, -3.4, 30.9), GLASS_DARK)
        scene.tube([(-1.1, -3.8, 28.4), (1.1, -3.8, 28.4)], 0.45, STEEL_LIGHT, 6)
        scene.box((-2.9, -3.4, 23.2), (2.9, -3.2, 24.4), blend(BOX_RED, "000000", 0.25))

    facing(scene, way, build)


def receiver(scene, spot, color, field):
    """The sign of a telephone, an old one with its receiver on top: `spot(a, b, lift)` puts a point of it, seen from
    before it."""
    scene.thing(0, 0)
    scene.add([spot(a, b, 0.12) for a, b in ((-4.0, 2.0), (4.0, 2.0), (4.0, 3.7), (-4.0, 3.7))], [(0, 1, 2, 3)], color)
    for side in (-1, 1):
        ends = ((side * 4.0, 0.6), (side * 2.4, 0.6), (side * 2.4, 2.0), (side * 4.0, 2.0))
        scene.add([spot(a, b, 0.12) for a, b in ends], [(0, 1, 2, 3)], color)
    scene.add(
        [spot(a, b, 0.12) for a, b in ((-3.5, -3.7), (3.5, -3.7), (1.8, 1.1), (-1.8, 1.1))], [(0, 1, 2, 3)], color
    )
    dial = [spot(1.15 * math.cos(TAU * k / 12), -1.5 + 1.15 * math.sin(TAU * k / 12), 0.2) for k in range(12)]
    scene.add(dial, [tuple(range(12))], field)


def telephone(scene, way="south"):
    """A public telephone under a hood of steel on one post, 2.1 m high, open to the front."""

    def build(scene):
        scene.thing(4, 2)
        scene.box((-4.6, -2.6, 0.0), (4.6, 3.6, 1.0), STEEL_DARK, 0.2)
        scene.box((-2.8, -0.8, 1.0), (2.8, 3.2, 27.0), STEEL_DARK, 0.4)
        scene.thing(4, 1)
        scene.box((-8.4, 4.2, 25.0), (8.4, 5.0, 47.0), STEEL, 0.2)
        for side in (-1, 1):
            scene.thing(3, 1)
            x0, x1 = sorted((side * 8.4, side * 7.5))
            scene.box((x0, -3.6, 25.0), (x1, 5.0, 47.0), STEEL_LIGHT, 0.2)
            receiver(scene, lambda a, b, lift, s=side: (s * (8.4 + lift), 0.7 + s * a, 37.0 + b), IRON, STEEL_LIGHT)
        receiver(scene, lambda a, b, lift: (-a, 5.0 + lift, 37.0 + b), IRON, STEEL)
        scene.thing(3, 1)
        scene.box((-7.5, -3.0, 25.0), (7.5, 4.2, 26.0), STEEL_LIGHT, 0.2)
        scene.thing(4, 1)
        scene.box((-9.0, -4.2, 47.0), (9.0, 5.6, 52.0), "56666d", 0.8)
        scene.thing(2, 1)
        scene.box((-5.4, 1.8, 28.6), (5.4, 4.2, 44.0), STEEL_DARK, 0.4)
        scene.thing(0, 0)
        scene.box((-0.6, 1.5, 32.0), (4.2, 1.8, 37.4), WHITE)
        for k in range(9):
            x, z = 0.3 + 1.5 * (k % 3), 33.0 + 1.7 * (k // 3)
            scene.box((x - 0.45, 1.3, z - 0.45), (x + 0.45, 1.5, z + 0.45), HOLLOW)
        scene.box((-0.6, 1.5, 39.6), (4.2, 1.8, 42.4), BLUE_DARK)
        scene.thing(1.5, 0)
        scene.tube(
            [(-3.2, 1.0, 42.0), (-3.2, -0.2, 40.8), (-3.2, -0.2, 33.6), (-3.2, 1.0, 32.4)],
            [1.5, 1.1, 1.1, 1.5],
            HOLLOW,
            8,
        )
        cord = [(-3.2, 0.4, 32.0), (-4.0, -0.6, 29.6), (-2.2, -1.0, 27.6), (0.6, 0.2, 28.2), (1.4, 1.6, 30.0)]
        scene.tube(cord, 0.35, STEEL_LIGHT, 6)

    facing(scene, way, build)


THINGS = {"post": post, "post_worn": lambda s: post(s, True), "street_sign": street_sign}
for _way in WAYS:
    THINGS |= {
        f"hydrant_{_way}": lambda s, w=_way: hydrant(s, w),
        f"hydrant_open_{_way}": lambda s, w=_way: hydrant(s, w, (False, True)),
        f"hydrant_bare_{_way}": lambda s, w=_way: hydrant(s, w, (False, False)),
        f"mailbox_{_way}": lambda s, w=_way: mailbox(s, w),
        f"relay_box_{_way}": lambda s, w=_way: relay_box(s, w),
        f"news_boxes_{_way}": lambda s, w=_way: news_boxes(s, w),
        f"parking_meter_{_way}": lambda s, w=_way: parking_meter(s, w),
        f"bicycle_{_way}": lambda s, w=_way: bike_stand(s, w, True),
        f"fire_alarm_{_way}": lambda s, w=_way: fire_alarm(s, w),
        f"telephone_{_way}": lambda s, w=_way: telephone(s, w),
    }
THINGS |= {"bike_stand_across": lambda s: bike_stand(s, "east"), "bike_stand_up": lambda s: bike_stand(s, "north")}
