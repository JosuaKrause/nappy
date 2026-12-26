"""The crash that shuts a road, its two cars at the size the crowd's cars have, for today's streets.

It is the crash of `brisk-toad-crash-with-people-2026-12-14` (pull request #2342), whose cars and arguing drivers the player said yes to: the two
cars of `crashed_cars.py` (`brisk-toad-blender-crashed-cars-2026-12-14`), nose to nose along the street, 1.9 times the model. They shut
the road from curb to curb and stand on neither sidewalk, so that a lane for people stays open on each side. New here: the marks of the wheels
on the road, the wet road, the glass and the steam as a loop. The people are its `people.py` and `scene.py`, which stand beside this file with
other arms and the game's places.
"""

import ast
import math
import random
import sys
import types
from pathlib import Path

import bpy

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
EVIDENCE = HERE.parent
CRASHED = EVIDENCE / "brisk-toad-blender-crashed-cars-2026-12-14"
import pieces  # noqa: E402, F401
from pieces import flat, turned  # noqa: E402

REAL = 1.9  # the crowd's cars in the game are so many times the model
GLASS_BITS = ("bfe0ea", "dcedf0", "9cc3cf")
WET, OIL = "45424a", "35323a"
# Lines round a part of a car and where it touches the next, in fine pixels; what is not named has the first.
LINES = {"": (3.0, 1.2), "body": (5.0, 1.8), "cabin": (5.0, 1.8), "crack": (0, 0), "strip": (0, 0), "grille": (0, 0.8), "lamp": (1, 0.8), "hose": (1, 0.6),
         "windscreen": (0, 0.8), "rear_window": (0, 0.8), "front_door": (0, 0.8), "rear_door": (0, 0.8), "hub": (0, 0.8)}  # fmt: skip


def crashed_cars():
    """The script that models the two cars, without its closing call of its own `main()`."""
    path = CRASHED / "crashed_cars.py"
    tree = ast.parse(path.read_text(encoding="utf-8"), path.name)
    tree.body = tree.body[:-1]
    made = types.ModuleType("crashed_cars")
    made.__file__ = str(path)
    exec(compile(tree, path.name, "exec"), made.__dict__)
    return made


def code_of(stuff):
    """The color a material of the crowd's car was made with."""
    nodes = stuff.node_tree.nodes
    ramp = next((n for n in nodes if n.type == "VALTORGB"), None)
    color = ramp.color_ramp.elements[-1].color if ramp else next(n for n in nodes if n.type == "EMISSION").inputs["Color"].default_value
    return "".join(f"{round(255 * (12.92 * c if c <= 0.0031308 else 1.055 * c ** (1 / 2.4) - 0.055)):02x}" for c in color[:3])


_CARS = {}


def car_parts(which):
    """A wrecked car as plain shapes: (name, points, faces, color, smooth) of every part, in the crowd car's own pixels, on its wheels."""
    if not _CARS:
        model = crashed_cars()
        for name, build in (("red", model.red_car), ("blue", model.blue_car)):
            bpy.ops.wm.read_factory_settings(use_empty=True)
            made, parts = build(), []
            bpy.context.view_layer.update()
            graph = bpy.context.evaluated_depsgraph_get()
            for thing in made.root.children:
                mesh = bpy.data.meshes.new_from_object(thing.evaluated_get(graph))
                points = [tuple(v.co) for v in mesh.vertices]
                by_color = {}
                for face in mesh.polygons:
                    stuff = thing.data.materials[min(face.material_index, len(thing.data.materials) - 1)]
                    by_color.setdefault((code_of(stuff), face.use_smooth), []).append(tuple(face.vertices))
                for (color, smooth), faces in by_color.items():
                    used = sorted({i for face in faces for i in face})
                    at = {i: k for k, i in enumerate(used)}
                    kept = [(points[i][0], points[i][1], points[i][2] + made.sunk) for i in used]
                    parts.append((thing.name.split(".")[0], thing.name, kept, [tuple(at[i] for i in face) for face in faces], color, smooth))
            _CARS[name] = parts
    return _CARS[which]


def car(scene, which, at, heading):
    """A wrecked car with its middle at `at`, its nose toward `heading`."""
    last = None
    for kind, name, points, faces, color, smooth in car_parts(which):
        if name != last:
            scene.thing(*LINES.get(kind.split(".")[0], LINES[""]))
            last = name
        put = []
        for x, y, z in points:
            p, q = turned((x * REAL, y * REAL), heading)
            put.append((at[0] + p, at[1] + q, max(z * REAL, 0.0)))
        scene.add(put, faces, color, smooth)


# How the cars lie, as in the clips the player said yes to: along the street they drove on, nose to nose with their left front corners locked,
# each so far back from the middle, so far to its own side, and turned so many degrees out of its lane. A little further apart and turned a little
# more than there, since the roads are wider now.
ALONG, ASIDE, TURNED = 28.5, 23.0, 14.0
STAND = {
    "crash_up": {"blue": ((-ASIDE, ALONG), 270.0 + TURNED), "red": ((ASIDE, -ALONG), 90.0 + TURNED)},
    "crash_across": {"blue": ((ALONG, ASIDE), 180.0 + TURNED), "red": ((-ALONG, -ASIDE), TURNED)},
}


def cars(scene, name):
    """The two cars as they came to rest on that street."""
    for which, (at, heading) in STAND[name].items():
        car(scene, which, at, math.radians(heading))


def splinters(scene, chance, at, reach, count, size=(1.0, 2.4)):
    """Splinters of glass strewn round a spot."""
    for _ in range(count):
        a, r = chance.uniform(0, math.tau), chance.random() ** 0.7
        x, y, big = at[0] + reach[0] * r * math.cos(a), at[1] + reach[1] * r * math.sin(a), chance.uniform(*size)
        b = chance.uniform(0, math.tau)
        scene.thing(0.6, 0.4)
        scene.add([(x + big * math.cos(b + k), y + 1.3 * big * math.sin(b + k), 0.4 + 0.5 * n) for n, k in enumerate((0.0, 1.9, 3.9))], [(0, 1, 2)], chance.choice(GLASS_BITS))


def blot(scene, chance, at, reach, color, z=0.15):
    """A wet stain, `z` above the road, which tells one that lies on another from it."""
    scene.thing(0, 0)
    waves = [(n, chance.uniform(0, math.tau), chance.uniform(0.04, 0.16)) for n in (2, 3, 5, 7)]
    ring = []
    for k in range(44):
        a = math.tau * k / 44
        r = 1.0 + sum(w * math.sin(n * a + p) for n, p, w in waves)
        ring.append((at[0] + reach[0] * r * math.cos(a), at[1] + reach[1] * r * math.sin(a), z))
    scene.add(ring, [tuple(range(44))], color)


def tracks(scene, start, bend, end, apart=26.0):
    """The two black marks of a car that skidded, from `start` round `bend` to `end`."""
    for side in (-apart / 2, apart / 2):
        left, right = [], []
        for k in range(25):
            t = k / 24
            x, y = ((1 - t) ** 2 * a + 2 * t * (1 - t) * b + t * t * c for a, b, c in zip(start, bend, end, strict=True))
            dx, dy = (2 * (1 - t) * (b - a) + 2 * t * (c - b) for a, b, c in zip(start, bend, end, strict=True))
            long = math.hypot(dx, dy)
            nx, ny = -dy / long, dx / long
            w = 0.3 + 2.3 * min(1.0, 2.5 * t)
            left.append((x + nx * (side - w), y + ny * (side - w), 0.08))
            right.append((x + nx * (side + w), y + ny * (side + w), 0.08))
        scene.thing(0, 0)
        scene.add([*left, *right], [(k, k + 1, 26 + k, 25 + k) for k in range(24)], "39363b")


def parts_off(scene, chance, spots):
    """Pieces that came off the cars: a hubcap, the red one's bumper, lengths of trim."""
    (cx, cy), (bx, by, bend) = spots
    scene.thing(2, 1)
    scene.turned((cx, cy, 0.0), [(6.0, 0.0), (6.2, 0.8), (4.0, 1.8), (1.6, 1.2), (0.1, 1.8)], "9aa4ac", 20)
    scene.thing(3, 1)
    path = [turned((u, 5.0 * (u / 19.0) ** 2), bend) for u in (-19, -13, -6, 0, 6, 13, 19)]
    scene.tube([(bx + p[0], by + p[1], 2.8 + 0.06 * k * k) for k, p in enumerate(path)], 2.6, "6b747f", 10)


def road_up(scene):
    """What lies on a street that runs up: the marks of the wheels, water and oil, glass and what came off."""
    flat(scene)
    chance = random.Random(11)
    tracks(scene, (36.0, -175.0), (37.0, -95.0), (27.0, -45.0))
    tracks(scene, (-36.0, 175.0), (-37.0, 95.0), (-27.0, 45.0))
    blot(scene, chance, (-8.0, -16.0), (21.0, 26.0), WET)
    blot(scene, chance, (-22.0, -30.0), (10.0, 11.0), OIL, 0.3)
    splinters(scene, chance, (-24.0, -38.0), (22.0, 34.0), 34)
    parts_off(scene, chance, ((-46.0, -50.0), (-26.0, -72.0, 1.35)))


def road_across(scene):
    """The same on a street that runs left to right."""
    flat(scene)
    chance = random.Random(12)
    tracks(scene, (-175.0, -36.0), (-95.0, -37.0), (-45.0, -27.0))
    tracks(scene, (175.0, 36.0), (95.0, 37.0), (45.0, 27.0))
    blot(scene, chance, (16.0, -12.0), (26.0, 20.0), WET)
    blot(scene, chance, (30.0, -24.0), (12.0, 9.0), OIL, 0.3)
    splinters(scene, chance, (36.0, -26.0), (30.0, 22.0), 34)
    parts_off(scene, chance, ((22.0, -50.0), (56.0, -52.0, 0.15)))


def wreck(name):
    """The two cars alone; what lies on the road is a picture of its own, under everybody's feet."""

    def build(scene):
        flat(scene)
        cars(scene, name)

    return build


# Where the steam leaves the hoods, in units: across, along and up.
VENTS = {"crash_up": (13.0, 3.0, 28.0), "crash_across": (-3.0, -12.0, 32.0)}
LOOP, PUFFS = 24, 9


def steam(scene, name, share):
    """The steam at `share` of its loop: puffs that leave the hood one after the other, grow, drift west and thin out."""
    x, y, z = VENTS[name]
    chance = random.Random(5)
    for k in range(PUFFS):
        t = (share + k / PUFFS) % 1.0
        big = 6.0 * min(1.0, 0.35 + 1.4 * t) * min(1.0, (1.0 - t) * 2.2)
        sway = 4.0 * math.sin(math.tau * (t + k * 0.31))
        for n in range(3):
            a, off = chance.uniform(0, math.tau), chance.uniform(0.4, 1.1)
            r = big * chance.uniform(0.6, 0.95)
            if r > 0.5:
                scene.thing(0, 0)
                scene.ball((x - 15.0 * t + sway + off * big * math.cos(a), y, z + 40.0 * t + off * big * math.sin(a)), (r, r, r), "e6e3dd", around=22, down=14)


THINGS = {"crash_up": wreck("crash_up"), "crash_across": wreck("crash_across"), "crash_up_road": road_up, "crash_across_road": road_across}
