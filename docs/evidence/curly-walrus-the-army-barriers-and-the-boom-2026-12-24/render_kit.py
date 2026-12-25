"""Renders the whole kit of what the police and the army put across a street: the booths of the first version, the police's
roadblock of `police.py`, the army's of `army.py` or `fence_on_wall.py` and the boom of `boom_with_its_sign.py`. Run as `render.py` of the first version is, with the same arguments, and
`KIND` in the surroundings (A, B or C of `army.py`, F of `fence_on_wall.py`, FC the same with a coil) for the army's roadblock; the game has the one of `CHOSEN`.
"""

import os
import sys
from pathlib import Path

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
FIRST = HERE.parent / "curly-walrus-the-roadblock-and-the-checkpoint-2026-12-24"
sys.path[:0] = [str(HERE), str(FIRST)]

import render  # noqa: E402

CHOSEN = "FC"

if __name__ == "__main__":
    import army
    import boom_with_its_sign
    import police
    import fence_on_wall

    kind = os.environ.get("KIND", CHOSEN)
    booths = {name: build for name, build in render.THINGS.items() if name.startswith("hut_")}
    render.THINGS = police.THINGS | booths | (army.things(kind) if kind in "ABC" else fence_on_wall.things(kind == "FC")) | boom_with_its_sign.THINGS
    render.main()
