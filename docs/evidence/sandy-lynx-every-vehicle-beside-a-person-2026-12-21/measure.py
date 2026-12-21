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
"""

import json
import sys
import types
from pathlib import Path

import bpy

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
        found[name] = measured(build(module), k)
        print("MEASURE", name, found[name])
    OUT.write_text(json.dumps(found, indent=1) + "\n", encoding="utf-8")


main()
