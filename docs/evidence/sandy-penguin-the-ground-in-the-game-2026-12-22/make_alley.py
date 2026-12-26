"""Renders the alley's floor, gutter and drain again in lighter and warmer stones than the model was first shown in.

    blender --background --factory-startup --threads 8 --python-exit-code 1 \
        --python docs/evidence/sandy-penguin-the-ground-in-the-game-2026-12-22/make_alley.py -- --out DIR --card

The model is `alley` of `docs/evidence/sandy-penguin-the-ground-2026-12-19/`, its `ground.py` and `pieces.py`; only the colors
of its stones are given here. `--card` renders on the graphics card, as the pictures kept in `alley/` were.
"""

import sys
from pathlib import Path

sys.dont_write_bytecode = True
MODEL = str(Path(__file__).resolve().parent.parent / "sandy-penguin-the-ground-2026-12-19")
sys.path.insert(0, MODEL)

import ground  # noqa: E402

sys.path.insert(0, MODEL)  # `ground` puts folders with a `make.py` of their own before it

import make  # noqa: E402
import pieces  # noqa: E402

ground.STONES = ["7a664b"] * 3 + ["7e6a4f", "756147"]
ground.STONE_JOINT = "594a35"
pieces.LAID, pieces.LAID_DARK, pieces.WET = ("7a664b", "7d694e", "766248"), "4f4330", "635338"

if __name__ == "__main__":
    sys.argv += ["--only", "alley", "alley_gutter_up", "alley_gutter_across", "alley_drain"]
    make.main()
