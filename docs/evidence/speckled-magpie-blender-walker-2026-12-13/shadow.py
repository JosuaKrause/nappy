"""Renders the shadows of the modelled walker and of the modelled car, from their models.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python shadow.py -- --out DIR --car PATH/car.py

A shadow is the model pressed flat onto the ground along the light, seen by the pictures' own camera.
The light stands to the north-east, as it does for the game's buildings: a point of the model falls
to the west and to the south of the spot it stands over, as far one way as the other on the game's
map. `LENGTHS` says how far for each pixel of its height.

A west view's figure is its east view mirrored, and so is the model here, but not the way its shadow
falls, so every one of the eight directions is a picture of its own. Each is a plain black shape on a
transparent ground, 16 times the game's size; `compose.py` beside this file reduces and tints them.
`walker.py` beside this file makes the walker, and the car is the one `--car` builds.
"""

import argparse
import ast
import json
import math
import sys
from pathlib import Path

import bpy
from mathutils import Euler, Matrix, Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))

import walker  # noqa: E402

LENGTHS = {"short": 0.22, "long": 0.5}

# The direction on the map, the view it draws and whether that view is mirrored.
DIRECTIONS = {
    "east": ("side", False),
    "south-east": ("front_diagonal", False),
    "south": ("front", False),
    "south-west": ("front_diagonal", True),
    "west": ("side", True),
    "north-west": ("back_diagonal", True),
    "north": ("back", False),
    "north-east": ("back_diagonal", False),
}


def car_module(path):
    """The car's own script with everything in it but its last line, which renders its pictures."""
    tree = ast.parse(path.read_text(), filename=path.name)
    tree.body = tree.body[:-1]
    made = {"__name__": "car", "__file__": str(path)}
    exec(compile(tree, path.name, "exec"), made)
    return made


def solid_parts(root):
    """Every mesh hung under a root, posed and turned, as its points and its faces."""
    bpy.context.view_layer.update()
    graph = bpy.context.evaluated_depsgraph_get()
    for part in root.children:
        if part.type == "MESH" and not part.hide_render:
            shape = part.evaluated_get(graph)
            points = [shape.matrix_world @ v.co for v in shape.data.vertices]
            yield points, [tuple(p.vertices) for p in shape.data.polygons]


def pressed(root, mirrored, length):
    """The model flat on the ground: its points where the light drops them, and its faces.

    The camera sees a step away from it at `walker.DOWN` of its length, so a step south on the map is
    longer than that in the model.
    """
    points, faces = [], []
    for own, its_faces in solid_parts(root):
        base = len(points)
        for at in own:
            across = -at.x if mirrored else at.x
            fall = length * max(at.z, 0.0)
            points.append((across - fall, at.y - fall / walker.DOWN, 0.0))
        faces += [tuple(base + i for i in face) for face in its_faces]
    return points, faces


def box_round(shapes):
    """The smallest canvas and anchor, in whole pixels, that hold every one of the shapes."""
    ats = [walker.on_canvas(Vector(p)) for points, _faces in shapes for p in points]
    left, right = math.floor(min(a.x for a in ats)) - 1, math.ceil(max(a.x for a in ats)) + 1
    top, bottom = math.floor(min(a.y for a in ats)) - 1, math.ceil(max(a.y for a in ats)) + 1
    return (right - left, bottom - top), (-left, -top)


def camera_at(canvas, anchor):
    pitch = math.radians(walker.PITCH)
    up, back = Vector((0, math.sin(pitch), math.cos(pitch))), Vector((0, -math.cos(pitch), math.sin(pitch)))
    camera = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    camera.data.type, camera.data.clip_end = "ORTHO", 1000.0
    camera.data.ortho_scale = max(canvas)
    camera.location = Vector((canvas[0] / 2.0 - anchor[0], 0, 0)) + up * (anchor[1] - canvas[1] / 2.0) + back * 200.0
    camera.rotation_euler = Matrix((Vector((1, 0, 0)), up, back)).transposed().to_euler()
    return camera


def render_all(shapes, out, scale):
    """Renders the named flat shapes in a scene of their own, on one canvas, and hands the canvas back."""
    canvas, anchor = box_round(shapes.values())
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine, scene.cycles.device = "CYCLES", "CPU"
    scene.cycles.samples, scene.cycles.use_denoising, scene.cycles.max_bounces = 4, False, 0
    scene.render.film_transparent, scene.render.dither_intensity = True, 0.0
    scene.render.resolution_x, scene.render.resolution_y = canvas[0] * scale, canvas[1] * scale
    scene.render.image_settings.color_mode = "RGBA"
    scene.view_settings.view_transform = "Standard"
    scene.camera = camera_at(canvas, anchor)
    scene.collection.objects.link(scene.camera)
    black = walker.material("black", "000000", flat=True)
    scratch = out / "pass.png"
    for name, (points, faces) in shapes.items():
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(points, [], faces)
        mesh.materials.append(black)
        made = bpy.data.objects.new(name, mesh)
        scene.collection.objects.link(made)
        pixels = walker.rendered(scene, scratch)
        pixels[..., 3] = (pixels[..., 3] > 0.5) * 1.0
        pixels[..., :3] = 0.0
        walker.save(out / f"{name}@{scale}x.png", pixels)
        bpy.data.objects.remove(made)
    return {"canvas": canvas, "anchor": anchor}


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    here = Path(__file__).resolve().parent
    parser = argparse.ArgumentParser(
        prog="shadow.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--car", type=Path, required=True, help="the script that models the car")
    parser.add_argument("--walk", type=Path, default=here / "walk_library.json", help="the walk's table")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size (16)")
    options = parser.parse_args(given)
    out = options.out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    walker.TABLE.update(json.loads(options.walk.read_text()))
    frames = 8

    shapes = {length: {} for length in LENGTHS}
    bpy.ops.wm.read_factory_settings(use_empty=True)
    rig = walker.build()
    walker.key_walk(rig, frames)
    for direction, (view, mirrored) in DIRECTIONS.items():
        rig.rotation_euler = Euler((0.0, 0.0, walker.heading(view)))
        for frame in range(frames):
            bpy.context.scene.frame_set(frame)
            for length, fall in LENGTHS.items():
                shapes[length][f"walker_shadow_{length}_{direction}_{frame}"] = pressed(rig, mirrored, fall)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    car = car_module(options.car)
    root = car["build"]()
    cars, ground = {length: {} for length in LENGTHS}, {}
    for direction, (view, mirrored) in DIRECTIONS.items():
        heading, _width, _height, _empty = car["VIEWS"][view]
        root.rotation_euler = Euler((0.0, 0.0, math.radians(heading)))
        # The car's pictures are set down by their lowest row; this is how far over it the ground under
        # the car's middle lies.
        ground[view] = round(car["OUTLINE"] - car["lowest_row"](root, math.radians(car["PITCH"])), 3)
        for length, fall in LENGTHS.items():
            cars[length][f"car_shadow_{length}_{direction}"] = pressed(root, mirrored, fall)

    report = {"car_ground": ground}
    for length in LENGTHS:
        report[f"walker_{length}"] = render_all(shapes[length], out, options.scale)
        report[f"car_{length}"] = render_all(cars[length], out, options.scale)
    (out / "shadows.json").write_text(json.dumps(report, indent=1) + "\n")
    print(json.dumps(report))


main()
