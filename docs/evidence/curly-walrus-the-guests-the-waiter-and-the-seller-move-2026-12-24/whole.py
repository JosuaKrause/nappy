"""Renders every place whole with everybody in their pose of a few moments of the round, to hold `moves.py`
against.

    blender --background --factory-startup --threads 4 --python-exit-code 1 --python whole.py -- --out DIR

DIR gets `whole_<place>_<step>.png`; `check.py` lays the pictures of `moves.py` on the empty places and
compares the two.
"""

import argparse
import sys
import types
from pathlib import Path

sys.dont_write_bytecode = True
RECORD = Path(__file__).resolve().parent.parent / "sandy-penguin-the-market-stall-and-the-restaurant-2026-12-23"
sys.path.insert(0, str(RECORD))
places = types.ModuleType("places")
places.__file__ = str(RECORD / "places.py")
exec(
    compile((RECORD / "places.py").read_text(encoding="utf-8").removesuffix("\nmain()\n"), places.__file__, "exec"),
    places.__dict__,
)
STEPS = (0, 13, 22, 37, 46, 64)  # tenths of a second into the round


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    options = parser.parse_args(sys.argv[sys.argv.index("--") + 1 :])
    options.out.mkdir(parents=True, exist_ok=True)
    for name, (build, canvas, anchor, _ground) in places.PLACES.items():
        things, cast = build()
        stage = places.scene.Stage(things, canvas, anchor, options.out / f"_{name}.png")
        for step in STEPS:
            stage.struck([(one, places.held_at(poses, does, late, step * 0.1)) for one, poses, does, late in cast])
            places.scene.save(options.out / f"whole_{name}_{step:02d}.png", stage.picture())
        print("DONE", name, flush=True)


main()
