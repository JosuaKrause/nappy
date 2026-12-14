"""Renders the long shadows of the crowd's car with its wheel arches closed.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python car_shadows.py -- --out DIR

It writes `car_<direction>.png` for the eight directions, and `shadows.json` with their canvas and the point on it the
car stands on. The car, the light, the camera and the way a picture is made are the scripts of the long shadows
(coral-hedgehog) and of the wheels (busy-koala), run from their own folders and not copied.

With its arches closed the car's tires reach lower than before in the model, while in the pictures the near ones stay on
the row they were on: so the car is stood back on the ground here, and its shadow is laid by the row its picture is laid by.
"""

import argparse
import json
import math
import sys
import types
from pathlib import Path

import bpy
from mathutils import Euler

sys.dont_write_bytecode = True
FOLDERS = Path(__file__).resolve().parent.parent
SHADOWS = FOLDERS / "coral-hedgehog-long-shadows-2026-12-14" / "shadows.py"
WHEELS = FOLDERS / "busy-koala-wheels-with-spokes-2026-12-14" / "wheels.py"


def module(path, name, closing):
    """A script as a module, without the closing lines that run it."""
    made = types.ModuleType(name)
    made.__file__ = str(path)
    sys.modules[name] = made
    exec(compile(path.read_text(encoding="utf-8").removesuffix(closing), str(path), "exec"), made.__dict__)
    return made


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="car_shadows.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--open", action="store_true", help="the car as it was, to check against the pictures it had")
    parser.add_argument("--length", type=float, help="how far a shadow falls, for one of its caster's height")
    options = parser.parse_args(given)
    out = options.out.resolve()
    out.mkdir(parents=True, exist_ok=True)

    shadows = module(SHADOWS, "shadows", "main()\n")
    length = options.length or shadows.LENGTH
    wheels = module(WHEELS, "wheels", "options = arguments()\nmain()\n")
    press = shadows.without_its_last_line(shadows.WALKER / "shadow.py", "shadow")
    _police, build, half = wheels.model("car")
    car = sys.modules["police_car"].car
    pitch = math.radians(car.PITCH)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    root = build()
    wheels.held(car, root)
    drop = 0.0
    if not options.open:
        before = wheels.spots(root)[0]
        wheels.close(car, root, half)
        after = wheels.spots(root)[0]
        drop = (before.up - before.radius) - (after.up - after.radius)
    shapes = {}
    for direction, (view, mirrored) in press.DIRECTIONS.items():
        root.location.z = 0.0
        root.rotation_euler = Euler((0.0, 0.0, math.radians(car.VIEWS[view][0])))
        # The ground under the car's middle is seen this far over the lowest row of its picture.
        over = shadows.CAR_OUTLINE - car.lowest_row(root, pitch) - drop * math.cos(pitch)
        root.location.z = drop
        points, faces = press.pressed(root, mirrored, length)
        shapes[f"car_{direction}"] = [(x, y + over / press.walker.DOWN, z) for x, y, z in points], faces
    shadows.falls_south_west(press, shapes)
    report = {"length": length, "car": shadows.render_all(press, shapes, out)}
    (out / "shadows.json").write_text(json.dumps(report, indent=1) + "\n", encoding="utf-8")
    print(json.dumps(report), "down by", round(drop, 3))


main()
