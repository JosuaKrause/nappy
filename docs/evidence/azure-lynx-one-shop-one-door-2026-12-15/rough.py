"""Renders the rough shop and house door of the first pictures on the canvases of the new ones, to stand beside them.

    blender --background --factory-startup --python-exit-code 1 --python rough.py -- --out DIR

The models are those of `corner.py` in the folder `sandy-penguin-the-corner-at-peoples-scale-2026-12-14`, run from
there and changed in nothing; this file only says which of them stand in a piece of wall, and where.
"""

import argparse
import sys
from pathlib import Path

sys.dont_write_bytecode = True
CORNER = Path(__file__).resolve().parent.parent / "sandy-penguin-the-corner-at-peoples-scale-2026-12-14" / "corner.py"
source = CORNER.read_text(encoding="utf-8")
corner = {"__name__": "corner", "__file__": str(CORNER)}
if not source.endswith("\nmain()\n"):
    raise SystemExit("corner.py does not end as it did when this was written")
exec(compile(source.removesuffix("main()\n"), str(CORNER), "exec"), corner)  # its last line makes all its parts


def shop():
    house = corner["Front"](144, 2, 128, corner["OCHER"], None, 5)
    house.shop(8, "shop red", "shop red dark", "awning red", "bread")
    house.wall()
    return house.model


def door():
    house = corner["Front"](128, 3, 192, corner["OCHER"], None, 5)
    house.leaf_door(64, "door", "door panel")
    house.base([(0, 43), (85, 128)])
    house.window(32, 1)
    house.window(96, 1, True, 9)
    house.band(127)
    house.wall()
    return house.model


argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
parser.add_argument("--out", type=Path, required=True, help="the folder the two go to")
options = parser.parse_args(argv)
options.out.mkdir(parents=True, exist_ok=True)
for name, make, canvas in (("rough_shop", shop, (144, 94)), ("rough_door", door, (128, 144))):
    corner["render"](make(), canvas, (0, canvas[1] - 14), options.out / f"{name}.png")
    print("made", name)
