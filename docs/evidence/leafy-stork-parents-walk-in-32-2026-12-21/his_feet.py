"""Writes where the father's shoes stand in each picture of his walk, as `feet.py` of the earlier folder does the mother's.

    blender --background --factory-startup --python-exit-code 1 --python his_feet.py -- --out FILE
"""

import runpy
import sys
from pathlib import Path

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
sys.path[:0] = [str(EVIDENCE / name) for name in ("leafy-stork-planted-walk-2026-12-21", "golden-magpie-front-diagonals-2026-12-14", "golden-magpie-blender-mother-2026-12-13")]
import feet  # noqa: E402
import mother  # noqa: E402

out = Path(sys.argv[sys.argv.index("--out") + 1]).resolve()
model = EVIDENCE / "golden-magpie-front-diagonals-2026-12-14" / "his.py"
mother.main = lambda: feet.main(mother, out, 32)
sys.argv = [str(model), "--"]
runpy.run_path(str(model), run_name="__main__")
