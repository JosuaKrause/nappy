"""Reads every vehicle's length, width and height off its own model, into measures.json.

    blender --background --factory-startup --python-exit-code 1 --python measure.py -- EVIDENCE OUT.json

EVIDENCE is a `docs/evidence` folder that holds the models' scripts, those of the open pull requests copied in
(README, "Make them again"). Each model is built by its own script and nothing is rendered or changed. All sizes are in
the game's pixels at real size, 25 to a metre:

- long: from the rearmost to the foremost point under 9 px of a model today, where mirrors are not. A ramp that rests on
  the ground counts.
- wide: over the wheels (the tire box).
- wide_mirrors: over the mirrors, where the model has any; else as wide as its widest piece near the ground.
- high: the highest point of the vehicle. The ice cream truck's cone and what is on it are left out; high_all has them.
- floor, ceiling, room: for a model with a room in it (ROOMS), how high its floor and its ceiling are over the ground
  and what lies between, found by rays up and down from a grid of points along the room's middle; the commonest pair
  counts, so that furniture in the way does not. Where the model has a part named floor, its top is the floor. The
  backing truck's box is closed, so its room is the space between the faces of a solid box.
- doors: from where to where each door or rear opening of a model reaches over the ground (DOORS), by its parts.
"""

import json
import sys
import types
from collections import Counter
from pathlib import Path

import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

sys.dont_write_bytecode = True
EVIDENCE = Path(sys.argv[sys.argv.index("--") + 1]).resolve()
OUT = Path(sys.argv[sys.argv.index("--") + 2])


def script(path):
    """A script as a module, without the closing line that runs it."""
    module = types.ModuleType(path.stem)
    module.__file__ = str(path)
    sys.modules[path.stem] = module
    sys.path.insert(0, str(path.parent))
    text = path.read_text(encoding="utf-8").rstrip()
    assert text.endswith("main()"), path.name
    exec(compile(text.removesuffix("main()"), str(path), "exec"), module.__dict__)
    return module


def taxi(m):
    police = m.wheels.script(m.wheels.POLICE, "police_car")
    root = police.car.build()
    m.Dress(police.car, root, **m.KINDS["checks"])
    return root


def police_car(m):
    getattr(m, "measures", lambda: None)()
    return m.build()


def repair_van(m):
    """The van with no work site, no hoses and no cones round it."""
    m.site.build = m.site.cone = m.site.rimmed = m.hoses = lambda *_: None
    return m.build()


# name: (script, how it is built, the game's pixels to a unit of the model)
MODELS = {
    "crowd car": ("rosy-dolphin-blender-car-2026-12-13/car.py", lambda m: m.build(), 1.9),
    "taxi": ("busy-koala-blender-taxi-2026-12-14/taxi.py", taxi, 1.9),
    "police car": ("brisk-toad-blender-police-car-2026-12-14/police_car.py", police_car, 1.9),
    "delivery van (planned)": ("brisk-toad-blender-delivery-van-2026-12-14/delivery_van.py", lambda m: m.build(), 1.9),
    "delivery van (real size)": (
        "golden-pelican-a-van-fills-its-sidewalk-2026-12-19/long_van.py",
        lambda m: m.build(),
        1.9,
    ),
    "boxy delivery truck": (
        "brisk-toad-boxy-delivery-truck-2026-12-14/boxy_truck.py",
        lambda m: m.build(m.INSIDE_LIGHT),
        1.9,
    ),
    "ice cream truck": (
        "rosy-kestrel-ice-cream-van-2026-12-14/ice_cream_van.py",
        lambda m: m.build(m.VERSIONS["without"], m.RIGHT),
        1.9,
    ),
    "repair van": ("quiet-bunny-sewer-repair-van-2026-12-14/sewer_van.py", repair_van, 1.9),
    "fire truck": ("brisk-toad-fire-truck-real-2026-12-14/fire_truck.py", lambda m: m.build(set(m.ADDED)), 1.9),
    "unmarked van": ("brisk-toad-blender-unmarked-van-2026-12-14/unmarked_van.py", lambda m: m.build(), 1.9),
    "army truck": ("brisk-toad-blender-army-truck-2026-12-14/army_truck.py", lambda m: m.build(), 1.9),
    "riot van": ("brisk-toad-blender-riot-van-2026-12-14/riot_van.py", lambda m: m.build(), 1.9),
    "moving van": ("brisk-toad-blender-moving-vans-2026-12-14/moving_van.py", lambda m: m.build(), 1.9),
    "backing truck": ("brisk-toad-blender-backing-truck-2026-12-14/backing_truck.py", lambda m: m.build(), 1.9),
    "mail truck": ("brisk-toad-a-mail-truck-2026-12-19/mail_truck.py", lambda m: m.build(), 1.0),
}


# name: (from, to, the height the rays start at), along the vehicle and over the ground, in the game's pixels
ROOMS = {
    "boxy delivery truck": (-40, -5, 35),
    "ice cream truck": (-36, -4, 35),
    "repair van": (-21, -2, 28),
    "unmarked van": (-36, 2, 24),
    "army truck": (-48, 2, 36),
    "riot van": (-40, 5, 28),
    "moving van": (-24, 20, 38),
    "backing truck": (-45, 20, 45),
    "mail truck": (24, 40, 40),  # the cab
}
# name: {door: (the part that gives its foot, or a height; the part that gives its top; which end of that part)}
DOORS = {
    "boxy delivery truck": {"rear opening": ("floor", "rolled_door", 0)},
    "ice cream truck": {"rear door": ("rear_door", "rear_door", 1)},
    "fire truck": {"crew cab door": ("door_seam", "door_seam", 1)},
    "unmarked van": {"side door": ("door", "door", 1)},
    "riot van": {"side door": ("door", "door", 1)},
    "moving van": {"rear door": ("rear_door", "rear_door", 1), "side door": ("side_door", "side_door", 1)},
    "backing truck": {"cab door": ("door_seam", "door_seam", 1)},
    "mail truck": {"cab door": ("door", "door", 1)},
}


def shown(root):
    """Every part that is seen, by name, with its points and faces in the game's pixels before scaling."""
    bpy.context.view_layer.update()
    graph = bpy.context.evaluated_depsgraph_get()
    for part in root.children:
        if part.type != "MESH" or part.hide_render:
            continue
        shape = part.evaluated_get(graph)
        points = [shape.matrix_world @ v.co for v in shape.data.vertices]
        yield part.name.split(".")[0], points, [list(face.vertices) for face in shape.data.polygons]


def room(root, k, spot):
    """The floor and the ceiling of the room, in the game's pixels."""
    points, faces, boards = [], [], []
    for name, own, polygons in shown(root):
        if name == "floor":
            boards += [p.z * k for p in own]
        faces += [[len(points) + at for at in face] for face in polygons]
        points += [p * k for p in own]
    tree = BVHTree.FromPolygons(points, faces)
    first, last, height = spot
    pairs = Counter()
    for x in range(first, last + 1, 2):
        for y in (-7.3, -4.1, -1.7, 1.7, 4.1, 7.3):
            for shift in (0.0, -17.0 if spot == ROOMS["repair van"] else 0.0):
                start = Vector((x, y + shift, height))
                down, up = (tree.ray_cast(start, Vector((0, 0, way)))[0] for way in (-1, 1))
                if down is not None and up is not None:
                    pairs[round(down.z, 1), round(up.z, 1)] += 1
    floor, ceiling = pairs.most_common(1)[0][0]
    if boards:
        floor = round(max(boards), 1)
        ceilings = Counter()
        for (_low, high), count in pairs.items():
            ceilings[high] += count
        ceiling = ceilings.most_common(1)[0][0]
    return {"floor": floor, "ceiling": ceiling, "room": round(ceiling - floor, 1)}


def doors(root, k, asked, floor):
    heights = {}
    for name, own, _faces in shown(root):
        heights.setdefault(name, []).extend(p.z * k for p in own)
    found = {}
    for door, (foot, top, end) in asked.items():
        low = floor if foot == "floor" else min(heights[foot])
        high = (min, max)[end](heights[top])
        found[door] = [round(low, 1), round(high, 1)]
    return found


def span(points, axis):
    return max(p[axis] for p in points) - min(p[axis] for p in points)


def measured(root, k):
    bpy.context.view_layer.update()
    graph = bpy.context.evaluated_depsgraph_get()
    every, near, wheels, mirrors, roofed = [], [], [], [], []
    for part in root.children:
        name = part.name.split(".")[0]
        if part.type != "MESH" or part.hide_render or name.startswith(("arch", "ground", "shaft", "leaf")):
            continue
        shape = part.evaluated_get(graph)
        points = [shape.matrix_world @ v.co for v in shape.data.vertices]
        points = [tuple(p * k) for p in points if p.z >= -0.01]
        every += points
        near += [p for p in points if p[2] < 9 * 1.9]
        if name.startswith("wheel") and not name.startswith("wheel_box"):
            wheels += points
        if name.startswith("mirror"):
            mirrors += points
        if not name.startswith(("cone", "scoop", "drip", "foot")):
            roofed += points
    found = {
        "long": span(near, 0),
        "wide": span(wheels, 1),
        "wide_mirrors": span(mirrors, 1) if mirrors else span(near, 1),
        "high": max(p[2] for p in roofed),
        "high_all": max(p[2] for p in every),
    }
    return {what: round(value, 1) for what, value in found.items()}


def main():
    found = {}
    for name, (path, build, k) in MODELS.items():
        for loaded in list(sys.modules):
            if str(EVIDENCE) in str(getattr(sys.modules[loaded], "__file__", "")):
                del sys.modules[loaded]
        module = script(EVIDENCE / path)
        bpy.ops.wm.read_factory_settings(use_empty=True)
        root = build(module)
        found[name] = measured(root, k)
        if name in ROOMS:
            found[name] |= room(root, k, ROOMS[name])
        if name in DOORS:
            found[name]["doors"] = doors(root, k, DOORS[name], found[name].get("floor"))
        print("MEASURE", name, found[name])
    OUT.write_text(json.dumps(found, indent=1) + "\n", encoding="utf-8")


main()
