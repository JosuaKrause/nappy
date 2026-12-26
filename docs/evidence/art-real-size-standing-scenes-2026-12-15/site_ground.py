"""Measures the ground the repair van and its work site take at real size, for the two places of its hole.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python site_ground.py -- --variant beside --out FILE.json

`beside` is the van with its hole beside it, as `sized.py` of `how-big-the-vehicles-are-2026-12-14` renders it at 1.90;
`behind` is the van with its hole behind it along the curb, as `hole_behind.py` of `sizes-at-example-places-2026-12-14`
does. Each is built by those scripts and grown to 1.90, and every point of it lower than `--low` (the cones' and the
posts' feet, the cover, the coil, the iron ring, the tires) is measured: how far it reaches from the van's middle to
the front, the rear, the left and the right, in pixels of the ground, and which part reaches furthest each way. The
left is the side of the hole in `beside`.
"""

import argparse
import json
import sys
import types
from pathlib import Path

import bpy

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
SIZED = EVIDENCE / "how-big-the-vehicles-are-2026-12-14" / "sized.py"
BEHIND = EVIDENCE / "sizes-at-example-places-2026-12-14" / "hole_behind.py"
SIZE = 1.9


def module_of(path, name, text):
    made = types.ModuleType(name)
    made.__file__ = str(path)
    sys.modules[name] = made
    exec(compile(text, str(path), "exec"), made.__dict__)
    return made


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="site_ground.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--variant", choices=("beside", "behind"), required=True, help="where the hole is")
    parser.add_argument("--low", type=float, default=2.0, help="how high a point counts as on the ground (2)")
    parser.add_argument("--out", type=Path, required=True, help="the file the measures go to")
    options = parser.parse_args(given)
    if options.variant == "beside":
        sized = module_of(SIZED, "sized", SIZED.read_text(encoding="utf-8").removesuffix("main()\n"))
        load = sized.script
    else:
        text = BEHIND.read_text(encoding="utf-8")
        behind = module_of(BEHIND, "hole_behind", text[: text.index("sized.script = script")])
        sized, load = behind.sized, behind.script
    sewer = load(sized.OTHERS["repair_van"], "repair_van")
    sized.site_for(sewer, types.SimpleNamespace(size=SIZE, worker=1.0, depth=26.0))
    bpy.ops.wm.read_factory_settings(use_empty=True)
    root = sized.grown(sewer.build, SIZE)()
    bpy.context.view_layer.update()
    graph = bpy.context.evaluated_depsgraph_get()
    far = {"front": (0.0, ""), "rear": (0.0, ""), "left": (0.0, ""), "right": (0.0, "")}
    for part in root.children:
        if part.type != "MESH" or part.name.startswith(("arch", "ground", "shaft")):
            continue
        shape = part.evaluated_get(graph)
        for at in (shape.matrix_world @ v.co for v in shape.data.vertices):
            if not -0.01 <= at.z < options.low:
                continue
            for side, reach in (("front", at.x), ("rear", -at.x), ("left", at.y), ("right", -at.y)):
                if reach > far[side][0]:
                    far[side] = (reach, part.name.split(".")[0])
    found = {side: {"reach": round(reach, 1), "part": name} for side, (reach, name) in far.items()}
    options.out.parent.mkdir(parents=True, exist_ok=True)
    options.out.write_text(json.dumps(found, indent=1) + "\n", encoding="utf-8")
    print(found)


main()
