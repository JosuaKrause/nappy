"""Measures the ground a vehicle stands on: how far its tires reach from its middle to each side, at today's size.

    blender --background --factory-startup --python footprint.py -- OUT.json

The models and the measuring are those of `how-big-the-vehicles-are-2026-12-14/sized.py`; only the height up to which a
point counts is another one here, so that the tires alone are read and not the body over them.
"""

import sys
import types
from pathlib import Path

sys.dont_write_bytecode = True
SIZED = Path(__file__).resolve().parent.parent / "how-big-the-vehicles-are-2026-12-14" / "sized.py"
sized = types.ModuleType("sized")
sized.__file__ = str(SIZED)
exec(compile(SIZED.read_text(encoding="utf-8").removesuffix("main()\n"), str(SIZED), "exec"), sized.__dict__)
sized.NEAR_THE_GROUND = 1.5  # of a tire with a radius of about 4.5
sized.OTHERS = {name: sized.OTHERS[name] for name in ("delivery_truck", "fire_truck")}

out = Path(sys.argv[sys.argv.index("--") + 1]).resolve()
sized.measured(out.parent)
(out.parent / "measures.json").replace(out)
