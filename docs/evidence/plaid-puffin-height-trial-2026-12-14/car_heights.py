"""Reads how high each pixel of the crowd car's five pictures is, off the model they were rendered from.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python car_heights.py -- --model CAR.PY --out DIR

`--model` is the model's own script, `docs/evidence/rosy-dolphin-blender-car-2026-12-13/car.py`, run
from where it stands and not copied. For each view one gray picture of the view's canvas is written,
`car_<view>_height.png`: a pixel's height over the road, in picture rows (the model's height times the
cosine of the camera's pitch), times 16. A pixel only the outline covers takes its nearest neighbor's.
"""

import argparse
import ast
import math
import sys
import types
from pathlib import Path

import bpy
import numpy as np
from mathutils import Vector

STEPS = 16.0
RAYS = 4


def model(path):
    tree = ast.parse(path.read_text(encoding="utf-8"), path.name)
    tree.body = tree.body[:-1]
    made = types.ModuleType("car")
    made.__file__ = str(path)
    exec(compile(tree, path.name, "exec"), made.__dict__)
    return made


def heights(car, scene, root, view):
    """Each canvas pixel's mean height over its rays that meet the car; NaN where none does."""
    _heading, width, height, _empty = car.VIEWS[view]
    car.aim(scene, root, view, 1)
    bpy.context.view_layer.update()
    graph = bpy.context.evaluated_depsgraph_get()
    turn = scene.camera.matrix_world.to_3x3()
    right, up, back = turn @ Vector((1, 0, 0)), turn @ Vector((0, 1, 0)), turn @ Vector((0, 0, 1))
    found = np.full((height, width), np.nan)
    for row in range(height):
        for column in range(width):
            met = []
            for step in range(RAYS * RAYS):
                x = column + (step % RAYS + 0.5) / RAYS - width / 2.0
                y = height / 2.0 - row - (step // RAYS + 0.5) / RAYS
                hit, at, *_rest = scene.ray_cast(graph, scene.camera.location + right * x + up * y, -back)
                if hit:
                    met.append(at.z)
            if met:
                found[row, column] = np.mean(met) * math.cos(math.radians(car.PITCH))
    while np.isnan(found).any():
        near = np.full((5, height, width), np.nan)
        near[0] = found
        near[1, 1:], near[2, :-1] = found[:-1], found[1:]
        near[3, :, 1:], near[4, :, :-1] = found[:, :-1], found[:, 1:]
        counted = ~np.isnan(near)
        filled = np.where(counted, near, 0.0).sum(axis=0) / np.maximum(counted.sum(axis=0), 1)
        found = np.where(np.isnan(found) & counted.any(axis=0), filled, found)
    return found


def main():
    parser = argparse.ArgumentParser(prog="car_heights.py", description=__doc__)
    parser.add_argument("--model", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    options = parser.parse_args(sys.argv[sys.argv.index("--") + 1 :])
    options.out.mkdir(parents=True, exist_ok=True)
    car = model(options.model.resolve())
    car.OUTLINE = 0.4
    bpy.ops.wm.read_factory_settings(use_empty=True)
    root = car.build()
    for part in root.children:
        part.hide_viewport = part.name.startswith("arch")
    scene = car.set_up(1)
    for view in car.VIEWS:
        found = heights(car, scene, root, view)
        levels = np.clip(np.rint(found * STEPS), 0, 255) / 255.0
        rows, columns = levels.shape
        picture = bpy.data.images.new(view, columns, rows)
        picture.colorspace_settings.name = "Non-Color"
        picture.pixels.foreach_set(
            np.dstack([levels, levels, levels, np.ones_like(levels)])[::-1].astype(np.float32).ravel()
        )
        picture.filepath_raw = str((options.out / f"car_{view}_height.png").resolve())
        picture.file_format = "PNG"
        picture.save()
        print(f"HEIGHTS {view} {columns}x{rows} lowest {found.min():.1f} highest {found.max():.1f}")


main()
