"""Renders the truck that backs into a yard as it was planned, at 1.9 times the first drawing, heading east and north.

    blender --background --factory-startup --python before.py -- --out DIR

Run by Blender. It is the truck of `brisk-toad-blender-backing-truck-2026-12-14` (pull request #2328) made larger by
`sized.py` (how-big-the-vehicles-are), as `sandy-lynx-every-vehicle-beside-a-person-2026-12-21` has it.
"""

import argparse
import sys
import types
from pathlib import Path

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
PATH = EVIDENCE / "how-big-the-vehicles-are-2026-12-14" / "sized.py"

parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
out = parser.parse_args(sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []).out.resolve()

sized = types.ModuleType("sized")
sized.__file__ = str(PATH)
exec(compile(PATH.read_text(encoding="utf-8").removesuffix("main()\n"), str(PATH), "exec"), sized.__dict__)
sized.OTHERS["backing_truck"] = EVIDENCE / "brisk-toad-blender-backing-truck-2026-12-14" / "backing_truck.py"
for folder in ("passes", "shadow"):
    (out / folder).mkdir(parents=True, exist_ok=True)
sized.vehicle("backing_truck", types.SimpleNamespace(out=out, size=1.9, view=["east", "north"], scale=16, blend=None))
