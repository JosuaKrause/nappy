"""Renders the pieces of the ground.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --threads 8 --python-exit-code 1 --python make.py -- --out DIR \
        [--only NAME ...] [--fine FOLDER] [--samples N] [--card]

DIR gets NAME.png at the game's size for each piece, and FOLDER the same eight times finer. A piece that lies along a street
is cut into lengths of one tile, NAME_a.png and on.
"""

import argparse
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))

import ground  # noqa: E402
import pieces  # noqa: E402
from drawing import save  # noqa: E402

WIDE, HALF, WALKS = (256, 256), (128, 128), (256, 320)
COOL = ["5b5d61"] * 4 + ["5e6064", "585a5e"]
WARM = ["a6917a"] * 4 + ["aa957e", "a08b74"]
CLAY = ["ae9274"] * 3 + ["b19577", "aa8e71", "ad8f73"]
# The floors: how each is built, and its size.
FLOORS = {
    "asphalt": (ground.asphalt, WIDE),
    "sidewalk": (ground.sidewalk, WALKS),
    "alley": (ground.alley, HALF),
    "alley_brick": (ground.alley_of_brick, HALF),
    "alley_concrete": (ground.alley_of_concrete, (64, 128)),
    "square": (ground.flags(21, 64, (0, 32), COOL, "4d4f53", bond=32), HALF),
    "quiet_square": (ground.hexagons, HALF),
    "courtyard": (ground.flags(22, 32, (0, 16), WARM, "8a7660", bond=16), HALF),
    "precinct": (ground.flags(23, 16, (0, 11, 21, 32), CLAY, "967c62", bond=8, specks=4), HALF),
}
PIECES = pieces.PIECES


def parts(name, picture):
    """A piece whole, or its lengths of one tile from the west or from the north."""
    count = pieces.CUT.get(name)
    if not count:
        return [(name, picture)]
    along = 1 if picture.shape[1] > picture.shape[0] else 0
    return [(f"{name}_{'abcd'[k]}", one) for k, one in enumerate(np.split(picture, count, axis=along))]


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder the pieces go to")
    parser.add_argument("--fine", type=Path, help="a folder for the same eight times finer")
    parser.add_argument("--only", nargs="*", help="these pieces alone")
    parser.add_argument("--samples", type=int, default=24, help="rays of light to a fine pixel")
    parser.add_argument("--card", action="store_true", help="render on the graphics card, through CUDA")
    options = parser.parse_args(argv)
    ground.Rendered.CARD = options.card
    unknown = set(options.only or ()) - {*FLOORS, *PIECES}
    if unknown:
        parser.error(f"no such piece: {', '.join(sorted(unknown))}")
    for folder in (options.out, options.fine):
        if folder:
            folder.mkdir(parents=True, exist_ok=True)
    for name, (build, size) in {**FLOORS, **PIECES}.items():
        if options.only is not None and name not in options.only:
            continue
        made = ground.Made(build(), size, options.out, options.samples, floor=name in FLOORS)
        for part, picture in parts(name, made.small):
            save(picture, options.out / f"{part}.png")
        if options.fine:
            save(made.fine, options.fine / f"{name}.png")
        print("made", name, flush=True)


if __name__ == "__main__":
    main()
