"""Renders a modelled vehicle's side view at 1.9 times today's size by the way of sized.py, for the models
with no committed picture at that size, and of the repair van without its work site.

    blender --background --factory-startup --python side.py -- --evidence DIR/docs/evidence --vehicle NAME --out DIR
"""

import sys
import types
from pathlib import Path

sys.dont_write_bytecode = True
given = sys.argv[sys.argv.index("--") + 1 :]
opts = dict(zip(given[::2], given[1::2], strict=True))
E = Path(opts["--evidence"]).resolve()
MODELS = {
    "riot_van": ("brisk-toad-blender-riot-van-2026-12-14/riot_van.py", "east"),
    "army_truck": ("brisk-toad-blender-army-truck-2026-12-14/army_truck.py", "east"),
    "moving_van": ("brisk-toad-blender-moving-vans-2026-12-14/moving_van.py", "west"),
    "backing_truck": ("brisk-toad-blender-backing-truck-2026-12-14/backing_truck.py", "east"),
    "repair_van_alone": ("quiet-bunny-sewer-repair-van-2026-12-14/sewer_van.py", "west"),
}
name = opts["--vehicle"]
path = E / "how-big-the-vehicles-are-2026-12-14" / "sized.py"
sized = {"__file__": str(path), "__name__": "sized"}
exec(compile(path.read_text(encoding="utf-8").removesuffix("main()\n"), str(path), "exec"), sized)
plain = sized["script"]


def without_the_site(path, called):
    module = plain(path, called)
    if called == "repair_van_alone":
        module.site.build = module.site.cone = module.site.rimmed = module.hoses = lambda *_: None
    return module


sized["script"] = without_the_site
script, way = MODELS[name]
sized["OTHERS"][name] = E / script
options = types.SimpleNamespace(out=Path(opts["--out"]).resolve(), size=1.9, view=[way], scale=16, blend=None)
for folder in ("passes", "shadow"):
    (options.out / folder).mkdir(parents=True, exist_ok=True)
sized["vehicle"](name, options)
