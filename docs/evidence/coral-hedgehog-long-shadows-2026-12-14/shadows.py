"""Renders the long shadows of the crowd's pedestrian and of its car, from the models their pictures are from.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python shadows.py -- --out DIR

A shadow is the model pressed flat onto the ground along the light, seen by the pictures' own camera,
as the trial's `shadow.py` (speckled-magpie) presses it. The pedestrian is the one `walkers.py`
(teal-osprey) poses, with the head it has in each view, in both walks and standing; the car is the
trial's, at the height `parts.py` (tiny-badger) stands it. This script runs those scripts from their
own folders and holds no copy of them.

It writes `walker_<direction>_<walk>_<0 to 7>.png`, `walker_<direction>_stand.png` and
`car_<direction>.png`, for the eight directions something can face on the map: white, with the share
of each pixel the shadow covers as its alpha, for the game to tint. Every picture of a kind has one
canvas, and `shadows.json` says where on it the figure stands.

A west view's figure is its east view mirrored, so the model is mirrored here too, but not the way
its shadow falls: every shadow falls to the west and to the south.
"""

import argparse
import ast
import json
import math
import sys
import types
from pathlib import Path

import bpy
import numpy as np
from mathutils import Euler, Vector

FOLDERS = Path(__file__).resolve().parent.parent
WALKER = FOLDERS / "speckled-magpie-blender-walker-2026-12-13"
WALKERS = FOLDERS / "teal-osprey-modelled-pedestrians-2026-12-13" / "walkers.py"
CAR = FOLDERS / "rosy-dolphin-blender-car-2026-12-13" / "car.py"

# How far a point's shadow falls to the west, and as far to the south, for each pixel of its height.
LENGTH = 0.5
# How far the line round the game's car reaches outside its edge (`STYLES["street"]` of `parts.py`):
# the car's picture is set down by the lowest row of that line.
CAR_OUTLINE = 0.4
# Times the game's size a shadow is rendered at.
SCALE = 16


def without_its_last_line(path, name):
    """A script as a module, without the closing call that runs it."""
    tree = ast.parse(path.read_text(encoding="utf-8"), path.name)
    tree.body = tree.body[:-1]
    made = types.ModuleType(name)
    made.__file__ = str(path)
    exec(compile(tree, path.name, "exec"), made.__dict__)
    return made


def walker_shadows(press, walkers, length):
    """Every pose of the pedestrian in every direction, pressed flat, by the name of its picture."""
    walker = press.walker
    shapes = {}
    poses = [(walk, json.loads((WALKER / f"walk_{walk}.json").read_text()), walkers.FRAMES) for walk in walkers.WALKS]
    for walk, table, frames in [*poses, ("stand", walkers.STANDING, 1)]:
        walker.TABLE.clear()
        walker.TABLE.update(table)
        if walk == "stand":
            walker.standing_foot = lambda phase: (
                walkers.FEET_APART if phase < 4.0 else -walkers.FEET_APART,
                walker.ANKLE,
                0.0,
                0.0,
            )
        studio = walkers.Studio(walker)
        walker.key_walk(studio.rig, frames)
        for direction, (view, mirrored) in press.DIRECTIONS.items():
            studio.rig.rotation_euler = Euler((0.0, 0.0, walker.heading(view)))
            studio.show_head(view)
            for frame in range(frames):
                bpy.context.scene.frame_set(frame)
                name = f"walker_{direction}_{walk}" + ("" if walk == "stand" else f"_{frame}")
                shapes[name] = press.pressed(studio.rig, mirrored, length)
    return shapes


def car_shadows(press, car, length):
    """The car in every direction, pressed flat, with the middle of its picture's ground row at the anchor."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    root = car.build()
    shapes = {}
    for direction, (view, mirrored) in press.DIRECTIONS.items():
        heading = car.VIEWS[view][0]
        root.rotation_euler = Euler((0.0, 0.0, math.radians(heading)))
        # The ground under the car's middle is seen this far over the lowest row of its picture.
        over = CAR_OUTLINE - car.lowest_row(root, math.radians(car.PITCH))
        points, faces = press.pressed(root, mirrored, length)
        shapes[f"car_{direction}"] = [(x, y + over / press.walker.DOWN, z) for x, y, z in points], faces
        print(f"car {direction}: the ground under its middle {over:.3f} over its picture's lowest row")
    return shapes


def falls_south_west(press, shapes):
    """Stops when a shadow reaches further east or north of the figure than its body on the ground could."""
    for name, (points, _faces) in shapes.items():
        ats = [press.walker.on_canvas(Vector(p)) for p in points]
        low, high = min(a.x for a in ats), max(a.x for a in ats)
        if -low <= high:
            raise SystemExit(f"{name} reaches {-low:.1f} west and {high:.1f} east: it falls the wrong way")


def render_all(press, shapes, out):
    """Renders each shape on one canvas at the game's size, and hands back the canvas and the anchor on it."""
    walker = press.walker
    canvas, anchor = press.box_round(shapes.values())
    # The bare pixel `box_round` leaves at each side holds no shadow.
    canvas, anchor = (canvas[0] - 2, canvas[1] - 2), (anchor[0] - 1, anchor[1] - 1)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine, scene.cycles.device = "CYCLES", "CPU"
    scene.cycles.samples, scene.cycles.use_denoising, scene.cycles.max_bounces = 1, False, 0
    # One ray through the middle of each large pixel, so that a pixel is in the shadow or out of it.
    scene.cycles.filter_width = 0.01
    scene.render.film_transparent, scene.render.dither_intensity = True, 0.0
    scene.render.resolution_x, scene.render.resolution_y = canvas[0] * SCALE, canvas[1] * SCALE
    scene.render.image_settings.color_mode = "RGBA"
    scene.view_settings.view_transform = "Standard"
    scene.camera = press.camera_at(canvas, anchor)
    scene.collection.objects.link(scene.camera)
    black = walker.material("black", "000000", flat=True)
    for name, (points, faces) in shapes.items():
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(points, [], faces)
        mesh.materials.append(black)
        made = bpy.data.objects.new(name, mesh)
        scene.collection.objects.link(made)
        covered = (walker.rendered(scene, out / "pass.png")[..., 3] > 0.5) * 1.0
        blocks = covered.reshape(canvas[1], SCALE, canvas[0], SCALE).mean(axis=(1, 3))
        levels = np.rint(blocks * 255.0) / 255.0
        walker.save(out / f"{name}.png", np.dstack([np.ones((*levels.shape, 3)) * (levels > 0)[..., None], levels]))
        bpy.data.objects.remove(made)
        bpy.data.meshes.remove(mesh)
    return {"canvas": canvas, "anchor": anchor, "pictures": len(shapes)}


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="shadows.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument(
        "--length",
        type=float,
        default=LENGTH,
        help=f"how far a shadow falls west, and south, for each pixel of height ({LENGTH})",
    )
    options = parser.parse_args(given)
    out = options.out.resolve()
    out.mkdir(parents=True, exist_ok=True)

    sys.dont_write_bytecode = True
    press = without_its_last_line(WALKER / "shadow.py", "shadow")
    sys.path.insert(0, str(WALKERS.parent))
    import walkers

    report = {"length": options.length}
    for kind, shapes in (
        ("walker", walker_shadows(press, walkers, options.length)),
        ("car", car_shadows(press, without_its_last_line(CAR, "car"), options.length)),
    ):
        falls_south_west(press, shapes)
        report[kind] = render_all(press, shapes, out)
    (out / "shadows.json").write_text(json.dumps(report, indent=1) + "\n")
    print(json.dumps(report))


main()
