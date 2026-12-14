"""Models the two cars that met head on and shut a street, and renders what the game stands there.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python crashed_cars.py -- --out DIR [--blend FILE]

The two are the crowd's modelled car, wrecked by `wrecks.py` beside this file: a red one that drove east and a blue one
that drove west, each on the right of its road, so that their left halves met. It writes `crashed_car.png` (the cars lie
across the picture, for a street that runs north to south) and `crashed_car_vertical.png` (the same scene a quarter turn
on), both without steam; the two puffs of steam of each, `crashed_car*_steam_<0, 1>.png`, on the same canvas; the same
pictures at the size they are rendered at under `large/`; the long shadow under `shadow/`; and `report.json`.
"""

import math
import sys
from pathlib import Path

from mathutils import Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))

import wrecks  # noqa: E402
from wrecks import BAY, LEFT, RIGHT, Pieces, Studio, Wreck, car, eased, flat, rough  # noqa: E402

# The colors of today's drawing.
RED, BLUE = "a8503f", "5d6f8a"
DARK, GLINT, SPLINTER, CAP = "3a3436", "cfe3ea", "bfe0ea", "9aa4ac"
STEAM, STEAM_LINE = "e6e3dd", "8f8a84"
HOOD, UNDER = "c26552", "63383a"
# Where the red hood's corner is folded over: from where to where, across it and up it, and how far.
FOLD_FROM, FOLD_TO, FOLDED_BY = (7.4, 10.0), (15.2, 4.2), 158.0
BAY_BLACK, ROOM = "221f26", "2b2932"

# Name: (heading, canvas width, canvas height, rows up to the ground under the middle of the scene). The widths are
# today's, which the game measures the passage and the shadow by.
VIEWS = {"crashed_car": (0.0, 80, 44, 13.0), "crashed_car_vertical": (90.0, 40, 84, 33.0)}
# Two pictures of steam for each view: (across, up, radius) of every ball.
HEAPS = {
    "crashed_car": (
        [(-1.6, 17.0, 2.2), (0.8, 18.6, 2.6), (-1.8, 20.4, 2.7), (1.6, 22.0, 2.4), (-0.4, 24.0, 2.3), (2.6, 26.0, 1.5)],
        [(-0.6, 17.4, 2.5), (-2.2, 19.4, 2.2), (0.8, 20.8, 2.8), (-0.8, 23.0, 2.4), (1.6, 25.0, 2.0), (0.6, 28.0, 1.4)],
    ),
    "crashed_car_vertical": (
        [
            (6.4, 18.4, 2.6),
            (10.0, 21.0, 2.8),
            (9.2, 24.4, 2.6),
            (12.6, 25.2, 2.5),
            (11.2, 28.0, 2.3),
            (14.4, 29.4, 1.5),
        ],
        [
            (7.4, 19.4, 2.8),
            (8.4, 22.6, 2.4),
            (12.0, 23.8, 2.8),
            (10.6, 26.6, 2.4),
            (13.6, 28.0, 2.0),
            (12.8, 31.0, 1.4),
        ],
    ),
}


def crushed(deep, shallow, start, seed, fold=1.1):
    """How the front of a car gives way: by `deep` on its left, where the other car struck it, and by `shallow` on its
    right. The sheet between `start` and the nose is folded together like a bellows, and the fenders are pressed out."""
    reach = car.NOSE - start

    def field(at):
        share = max(0.0, (at.x - start) / reach)
        if not share:
            return at
        struck = eased(-9.0, 5.0, at.y)
        back = (shallow + (deep - shallow) * struck) * share**1.25
        fold_ = math.sin(share * math.tau * 1.9) * fold * share * (0.5 + 0.8 * struck)
        loose = rough(at, 4.0, seed) * share
        side = at.y / car.HALF_WIDTH
        return Vector(
            (
                at.x - back + loose.x * 1.1,
                at.y + side * (fold_ + 0.9 * share * struck) + loose.y * 0.6,
                at.z + fold_ * 0.9 * (1.0 if at.z > 6.0 else 0.2) + loose.z * 0.8 - 0.9 * share * struck,
            )
        )

    return field


def dented(at):
    """The dent in the door on either side: a crease that points forward, as today's chevron does."""
    near = abs(at.y) - (car.HALF_WIDTH - 1.5)
    if near < 0.0 or not 3.0 < at.z < 10.6:
        return at
    crease = 4.6 - abs(at.z - 6.8) * 0.8
    deep = max(0.0, 1.0 - abs(at.x - crease) / 2.4)
    return Vector((at.x, at.y - math.copysign(1.1 * deep, at.y), at.z))


SHEET = ("body", "strip", "grille", "bumper", "lamp")
XS = (-1.0, 0.8, 2.2, 3.4, 4.6, 6.6, 9.0, 11.0, 12.6, 13.9, 15.2, 16.5, 17.8, 19.1, 20.4, 21.6)
YS = (-9.0, -6.0, -3.0, 0.0, 3.0, 6.0, 9.0)
ZS = (4.6, 6.8, 8.3, 9.5)


def struck(paint, deep, shallow, seed):
    """One of the two cars: its cabin open to look into, its engine under the hole where the hood was, its front
    crushed. The hood itself is each car's own."""
    made = Wreck(paint)
    muted = wrecks.wheels.DESIGNS["muted"]
    wrecks.wheels.fit(car, None, made.root, muted, 0.3 + seed, 16)
    made.hollow(ROOM)
    made.seats("6b5f58", "3d3a42")
    made.open_up(BAY, BAY_BLACK)
    made.engine("6d7078", "4e5058", "8d929b", "2b2a30", "b4483a")
    made.refine(SHEET, XS, YS, ZS)
    made.bend(dented, ("body", "strip"))
    made.field = crushed(deep, shallow, 10.0, seed)
    made.bend(made.field, but=("wheel", "hub", "seat", "dash", "steering", "cabin", "crack"))
    return made


def red_car():
    """Its hood stands up off the place the two met, its windshield is gone and its front bumper torn off."""
    made = struck(RED, 9.5, 6.4, 1)
    made.unglaze("windscreen")
    made.drop("bumper", where=lambda at: at.x > 0.0)
    for side, deg in ((RIGHT, 14.0), (LEFT, 24.0)):
        made.turn_wheel(True, side, out=deg, lean=-9.0 * side, move=(-2.0 if side > 0 else -1.4, 0.0, 0.0))

    def hood(u, v):
        """Hinged at the windshield, sprung open, and bent where it buckled: `u` across it, `v` from the hinge."""
        steep, knee = math.radians(74.0), 0.6
        first, then = min(v, knee) * 11.0, max(0.0, v - knee) * 11.0
        rise = math.radians(58.0 + 6.0 * u)
        along = first * math.cos(steep) + then * math.cos(rise)
        up = first * math.sin(steep) + then * math.sin(rise)
        across = -7.6 + 15.2 * u
        twist = (u - 0.5) * 2.2 * v
        ripple = rough((across, v * 10.0, 0.0), 4.5, 3)
        torn = 3.0 * (1.0 - u)
        return 12.7 + along - twist * 0.6, across * (1.0 - 0.06 * v), 10.6 + torn + up - twist + ripple.z * 0.7 * v

    def peeled(u, v):
        """The same, its corner over the right wheel torn loose and folded back, so that its black underside shows."""
        # Across the hood and up it, in pixels; the fold runs from one edge to the other.
        spot, start, way = Vector((15.2 * u, 10.0 * v)), Vector(FOLD_FROM), Vector(FOLD_TO) - Vector(FOLD_FROM)
        out = Vector((-way.y, way.x)).normalized()
        past = (spot - start).dot(out)
        if past <= 0.0:
            return Vector(hood(u, v))
        crease = spot - out * past
        at = Vector(hood(crease.x / 15.2, crease.y / 10.0))
        on = Vector(hood(crease.x / 15.2 + 0.02 * out.x / 1.52, crease.y / 10.0 + 0.02 * out.y))
        on = (on - at).normalized()
        along = Vector(hood(crease.x / 15.2 + 0.02 * way.x / 15.2, crease.y / 10.0 + 0.02 * way.y / 10.0)) - at
        off = along.cross(on).normalized()
        off = off if off.x < 0.0 else -off
        turn = math.radians(FOLDED_BY)
        return at + (on * math.cos(turn) + off * math.sin(turn)) * past

    made.sheet("body.hood", 48, 48, peeled, car.material("hood", HOOD), 0.45, back=car.material("under", UNDER))
    return made


def blue_car():
    """Its hood is buckled over the engine, its windshield cracked, one headlamp dark and its bumper hanging."""
    made = struck(BLUE, 9.5, 5.6, 2)
    made.unglaze("front_door", LEFT)
    glint = flat(GLINT)
    rays = [(8, 0.5), (60, 0.5), (110, 0.6), (165, 0.45), (215, 0.4), (262, 0.35), (318, 0.5)]
    made.crack("windscreen", 0, (0.58, 0.46), rays, glint, 0.42)
    made.turn_wheel(True, LEFT, out=-18.0, lean=-9.0, move=(-2.2, 0.0, 0.0))
    made.turn_wheel(True, RIGHT, out=-12.0, move=(-1.2, 0.0, 0.0))
    dark = flat(DARK)
    for lamp in made.named("lamp"):
        if wrecks.middle(lamp).x > 0.0 and wrecks.middle(lamp).y > 0.0:
            lamp.data.materials[0] = dark

    def hanging(at):
        """The bumper holds at its left end, and its right end is down on the road and out."""
        share = (9.8 - at.y) / 19.6
        return Vector((at.x + 3.4 * share, at.y, max(0.3, at.z - 3.4 * share)))

    for bumper in made.named("bumper"):
        if wrecks.middle(bumper).x > 0.0:
            for vertex in bumper.data.vertices:
                vertex.co = hanging(vertex.co)

    def hood(u, v):
        """Folded up in a ridge across its middle, its front edge askew over the engine."""
        across = -7.8 + 15.6 * u
        ridge = 1.0 - abs(v - 0.46) / (0.46 if v < 0.46 else 0.54)
        high = 4.0 + 1.6 * u
        ripple = rough((across, v * 9.0, 5.0), 4.0, 4)
        return 12.8 + (6.6 - 3.0 * u) * v, across, 10.7 + high * ridge + ripple.z * 0.8 * v + 1.2 * u * v

    made.sheet("body.hood", 6, 6, hood, made.the("body").data.materials[0], 0.45)
    return made


def on_the_road(root):
    """What came off: the red car's bumper, a hubcap, glass, and the water and oil under the two noses."""
    wet = Pieces(root, "wet")
    wet.blot((-0.5, -3.0), (10.0, 8.0), flat("57545a"), 3, ragged=0.5)
    wet.blot((2.0, -7.0), (4.6, 4.0), flat("45424a"), 5, high=0.08, ragged=0.5)
    loose = Pieces(root, "loose")
    bar = car.material("torn", car.CHROME)
    loose.tube("torn", [(12.6, -15.0, 1.0), (17.0, -16.0, 1.0), (22.0, -15.4, 1.1), (25.4, -13.4, 1.8)], 1.0, bar)
    loose.disc_up("cap", (29.6, -16.4), 0.1, 0.8, 2.4, car.material("cap", CAP), 24)
    loose.disc_up("cap", (29.6, -16.4), 0.8, 1.1, 0.9, flat("6f6d77"), 16)
    near = [(8.4, -10.6), (4.8, -18.4), (8.8, -17.0), (12.0, -11.4), (16.4, -8.8), (7.2, -14.2)]
    far = [(-8.6, 14.6), (-3.8, 12.0), (-14.6, 11.4), (-9.6, 10.4)]
    glass = Pieces(root, "glass")
    glass.shards([*near, *far], 1.5, flat(SPLINTER), 7)


def steam(root):
    """Two pictures of the steam over the noses for each view, each a heap of balls that has drifted on from the other.
    Where a ball is seen is given, across the picture and up from the ground under the middle of the scene: steam goes
    where the wind takes it, whichever way the cars lie, and here it keeps off the hoods and the cracked windshield."""
    cloud = car.material("steam", STEAM)
    for view, heaps in HEAPS.items():
        back = math.radians(-VIEWS[view][0])
        for n, heap in enumerate(heaps):
            puff = Pieces(root, f"{view} steam {n}")
            for across, up, radius in heap:
                at = (across * math.cos(back), across * math.sin(back), up / math.cos(math.radians(car.PITCH)))
                ball(puff, at, radius, cloud)


def ball(pieces, at, radius, stuff, around=28, rows=14):
    points = [(at[0], at[1], at[2] - radius)]
    for r in range(1, rows):
        down = math.pi * r / rows
        for n in range(around):
            turn = math.tau * n / around
            wide = radius * math.sin(down)
            x, y, z = wide * math.cos(turn), wide * math.sin(turn), -radius * math.cos(down)
            points.append((at[0] + x, at[1] + y, at[2] + z))
    points.append((at[0], at[1], at[2] + radius))
    last = len(points) - 1
    faces = [(0, 1 + n, 1 + (n + 1) % around) for n in range(around)]
    faces += [(last, last - around + n, last - around + (n + 1) % around) for n in range(around)]
    for r in range(rows - 2):
        a = 1 + r * around
        faces += [(a + n, a + (n + 1) % around, a + around + (n + 1) % around, a + around + n) for n in range(around)]
    pieces.add("ball", points, faces, stuff)


def main():
    given = wrecks.options("crashed_cars.py", __doc__)
    studio = Studio(VIEWS, given.out, given.scale)
    red_car().place(studio.root, "red", (-15.2, -5.4), 5.0)
    blue_car().place(studio.root, "blue", (15.2, 5.4), 180.0 + 5.0)
    on_the_road(studio.root)
    steam(studio.root)
    reach = {name: wrecks.extent(studio.root, name) for name in ("red", "blue", "wet", "loose", "glass")}
    cars = wrecks.extent(studio.root, "red", "blue")
    print(reach, cars)
    studio.ready(given.blend)
    for view in VIEWS:
        wet = studio.layer(view, ("wet",), outside=0.0, inside=0.0, solid=0.55)
        loose = studio.layer(view, ("loose",), outside=0.25, inside=0.2)
        glass = studio.layer(view, ("glass",), "5f7f8c", outside=0.2, inside=0.0)
        far, near = studio.layer(view, ("blue",)), studio.layer(view, ("red",))
        studio.save(view, [wet, loose, glass, far, near])
        for n in range(len(HEAPS[view])):
            color, alpha = studio.layer(view, (f"{view} steam {n}",), STEAM_LINE, solid=0.94)
            # It rises behind the red car's hood.
            studio.save(f"{view}_steam_{n}", [(color, alpha * (1.0 - near[1]))])
    studio.press([{view: (view, ("red", "blue")) for view in VIEWS}], {"reach": reach, "the two cars": cars})


main()
