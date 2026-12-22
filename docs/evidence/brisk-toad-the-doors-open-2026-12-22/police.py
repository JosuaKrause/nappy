"""Renders the police car heading west at the size it is planned at beside the people, its wheels in three steps.

    blender --background --factory-startup --python police.py -- --out DIR

`sized.py` (how-big-the-vehicles-are) builds and renders it, from its own folder; it writes one picture of the wheels, and
a clip needs three. DIR gets `police_car_west_<0 to 2>.png`, the long shadow in `shadow/` and `report.json`.
"""

import json
import math
import sys
import types
from pathlib import Path

import bpy

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
SIZE = 1.9
path = EVIDENCE / "how-big-the-vehicles-are-2026-12-14" / "sized.py"
sized = types.ModuleType("sized")
sized.__file__ = str(path)
exec(compile(path.read_text(encoding="utf-8").removesuffix("main()\n"), str(path), "exec"), sized.__dict__)

out = Path(sys.argv[sys.argv.index("--out") + 1]).resolve()
for folder in ("passes", "shadow"):
    (out / folder).mkdir(parents=True, exist_ok=True)
options = types.SimpleNamespace(out=out, size=SIZE, scale=16)
kept = {}


def script(where, name, closing="main()\n", its=sized.script):
    """`sized.py` renders one step of the wheels; here its wheels are taken on their way first."""
    module = its(where, name, closing)
    if name == "wheels":
        stage = module.stage

        def staged(*given):
            police, root, rendered, moved = stage(*given)
            design = module.DESIGNS["muted"]
            for step in range(3):
                small = rendered("west", design, math.tau / design.spokes * step / 3)
                whole = police.one_body({"body": police.one_body(small), "trim": small["wheels"]})
                police.cut.save(out / f"police_car_west_{step}.png", *whole)
            return police, root, rendered, moved

        module.stage = staged
    return module


sized.script = script
sized.WAYS = ("west",)
sized.with_spokes("police_car", options)
print(json.loads((out / "report.json").read_text(encoding="utf-8"))["shadow"]["middle"], bpy.app.version_string)
