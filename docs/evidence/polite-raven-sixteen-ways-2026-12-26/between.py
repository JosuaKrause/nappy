"""Renders the parents or the stroller in the eight ways between the eight the game had.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python-exit-code 1 --python between.py -- --of her|him|stroller --out DIR

It runs the script that makes the eight ways, `upright.py`, `his.py` or `strollers.py`, with eight more views to
turn the pair by and with those alone asked for. Nothing of the models, the steps, the camera, the light or the checks
is changed, and no script of theirs is edited. The other options are theirs (`--gait walk --frames 32`).

A view that goes away from the camera is named `back...` and one to the west `..._west`, since those scripts read from the
name which of the parents' sides is nearer and whether the stroller is the farther of the two.
"""

import runpy
import sys
from pathlib import Path

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
HEADS = EVIDENCE / "golden-magpie-front-diagonals-2026-12-14"
SCRIPTS = {
    "her": EVIDENCE / "amber-tapir-her-torso-upright-2026-12-15" / "upright.py",
    "him": HEADS / "his.py",
    "stroller": EVIDENCE / "golden-magpie-parents-in-game-2026-12-14" / "strollers.py",
}
sys.path.insert(0, str(HEADS))
import heads  # noqa: E402, F401  isort: skip  (it puts the folder of the figure on the path)
import mother  # noqa: E402

# View name: how far the pair is turned from walking east, in degrees against the clock.
BETWEEN = {
    "front_by_the_side": -22.5,
    "front_by_the_front": -67.5,
    "back_by_the_side": 22.5,
    "back_by_the_back": 67.5,
    "front_by_the_side_west": -157.5,
    "front_by_the_front_west": -112.5,
    "back_by_the_side_west": 157.5,
    "back_by_the_back_west": 112.5,
}
# One canvas for all of them, wide enough for the widest: the sheet holds only what is on it.
PARENT = ((40, 50), (20, 44))
STROLLER = ((44, 41), (22, 34))

MAIN = mother.main


def with_the_ways_between():
    """`mother.main()`, once the script that calls it has put its own canvases in place."""
    mother.HER_CANVAS |= {view: PARENT for view in BETWEEN}
    MAIN()


if __name__ == "__main__":
    at = sys.argv.index("--of")
    script = SCRIPTS[sys.argv[at + 1]]
    del sys.argv[at : at + 2]
    mother.VIEWS |= BETWEEN
    mother.STROLLER_CANVAS |= {view: STROLLER for view in BETWEEN if not view.endswith("_west")}
    mother.main = with_the_ways_between
    for view in BETWEEN:
        sys.argv += ["--view", view]
    sys.path.insert(0, str(script.parent))
    runpy.run_path(str(script), run_name="__main__")
