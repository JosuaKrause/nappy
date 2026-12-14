"""The ground a modelled vehicle covers below the top of the mother's head: the shape it would block her with.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python footprint.py -- --out DIR MODEL.py [MODEL.py ...]

A `MODEL.py` is the script of any vehicle modelled for the game: `build()` in it makes the vehicle with its nose toward
+x and hands back its root. The model is cut level just above the mother's height, what is over the cut is thrown away,
and every face of the rest is pressed straight down onto the ground. Nothing is rendered.

The mother is the one of `mother.py` (golden-magpie), stood with her stroller; her height is the highest point of her.
`footprints.json` in `--out` holds it, and for each model by the name of its script: the faces on the ground, in the
game's pixels from the vehicle's middle, its height, what the cut took off, and the lowest cut that would give the same
length and width. `compose.py` beside this file draws the outline and compares it with the game's shape.
"""

import argparse
import importlib.util
import json
import sys
import types
from pathlib import Path

import bmesh
import bpy

sys.dont_write_bytecode = True
MOTHER = Path(__file__).resolve().parent.parent / "golden-magpie-blender-mother-2026-12-13" / "mother.py"
ABOVE = 1.0  # how far over the top of her head the cut goes


def her_height():
    """The highest point of the mother over the ground, standing, in her model's pixels."""
    sys.path.insert(0, str(MOTHER.parent))
    spec = importlib.util.spec_from_file_location("mother", MOTHER)
    mother = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mother)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    parent = mother.Parent(mother.figure.MOTHER)
    parent.stand(mother.pose(mother.Gait(MOTHER.parent / "stand.json"), 0, 1)[0], "side")
    return max(vertex.co.z for made in parent.made.values() for vertex in made.data.vertices)


def model(path):
    """A vehicle's script as a module, without its closing call of its own `main()`."""
    sys.path.insert(0, str(path.parent))
    made = types.ModuleType(path.stem)
    made.__file__ = str(path)
    sys.modules[made.__name__] = made
    exec(compile(path.read_text(encoding="utf-8").removesuffix("main()\n"), str(path), "exec"), made.__dict__)
    return made


def below(root, cut):
    """The faces of all that is seen of the vehicle, cut off level at `cut`."""
    bpy.context.view_layer.update()
    graph = bpy.context.evaluated_depsgraph_get()
    faces = []
    for part in root.children:
        if part.hide_render:  # an arch, which only cuts the body
            continue
        shape = part.evaluated_get(graph)
        work = bmesh.new()
        work.from_mesh(shape.data)
        work.transform(shape.matrix_world)
        everything = [*work.verts, *work.edges, *work.faces]
        bmesh.ops.bisect_plane(work, geom=everything, plane_co=(0, 0, cut), plane_no=(0, 0, 1), clear_outer=True)
        faces += [[tuple(vertex.co) for vertex in face.verts] for face in work.faces]
        work.free()
    return faces


def bounds(faces):
    """The length and the width of what lies on the ground, from its rearmost to its foremost point."""
    xs, ys = ([point[axis] for face in faces for point in face] for axis in (0, 1))
    return [round(v, 2) for v in (min(xs), max(xs), min(ys), max(ys))]


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="footprint.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("models", type=Path, nargs="+", metavar="MODEL.py", help="the script of a modelled vehicle")
    parser.add_argument("--out", type=Path, required=True, help="the folder footprints.json goes to")
    parser.add_argument("--cut", type=float, help="cut at this height instead of just above the mother's")
    options = parser.parse_args(given)
    models = [path.resolve() for path in options.models]
    her = her_height()
    cut = options.cut or her + ABOVE
    report = {"the mother's height": round(her, 2), "cut at": round(cut, 2), "vehicles": {}}
    for path in models:
        made = model(path)
        bpy.ops.wm.read_factory_settings(use_empty=True)
        # The police car's script gives the crowd car's its own measures first.
        getattr(made, "measures", lambda: None)()
        root = made.build()
        whole, faces = below(root, 1e6), below(root, cut)
        high = max(point[2] for face in whole for point in face)
        same = next(z / 2.0 for z in range(1, 400) if (low := below(root, z / 2.0)) and bounds(low) == bounds(faces))
        report["vehicles"][path.stem] = {
            "height": round(high, 2),
            "taken off by the cut": round(max(0.0, high - cut), 2),
            "lowest cut with the same length and width": same,
            "rear, front, right, left": bounds(faces),
            "faces": [[[round(v, 3) for v in point[:2]] for point in face] for face in faces],
        }
        print(path.stem, {k: v for k, v in report["vehicles"][path.stem].items() if k != "faces"})
    options.out.mkdir(parents=True, exist_ok=True)
    (options.out / "footprints.json").write_text(json.dumps(report) + "\n", encoding="utf-8")
    print(f"the mother is {her:.2f} high; cut at {cut:.2f}")


main()
