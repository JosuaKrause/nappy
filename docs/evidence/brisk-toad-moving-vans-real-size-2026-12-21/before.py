"""Renders the moving van as it was modelled before, at 1.9 times today's drawing, heading east and north.

    blender --background --factory-startup --python before.py -- --model FILE --out DIR

Run by Blender. FILE is `moving_van.py` of pull request 2327, laid in a copy of `docs/evidence` as the README says. It
is made larger by `sized.py` (how-big-the-vehicles-are), as `sandy-lynx-every-vehicle-beside-a-person-2026-12-21` has
it.
"""

import argparse
import sys
import types
from pathlib import Path

sys.dont_write_bytecode = True
PATH = Path(__file__).resolve().parent.parent / "how-big-the-vehicles-are-2026-12-14" / "sized.py"

parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
parser.add_argument("--model", type=Path, required=True, help="the script of the van before")
parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
options = parser.parse_args(sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else [])
out = options.out.resolve()

sized = types.ModuleType("sized")
sized.__file__ = str(PATH)
exec(compile(PATH.read_text(encoding="utf-8").removesuffix("main()\n"), str(PATH), "exec"), sized.__dict__)
sized.OTHERS["moving_van"] = options.model.resolve()
for folder in ("passes", "shadow"):
    (out / folder).mkdir(parents=True, exist_ok=True)
sized.vehicle("moving_van", types.SimpleNamespace(out=out, size=1.9, view=["east", "north"], scale=16, blend=None))
