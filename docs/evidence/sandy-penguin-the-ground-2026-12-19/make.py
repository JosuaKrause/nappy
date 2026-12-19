"""Renders the pieces of the ground.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --threads 8 --python-exit-code 1 --python make.py -- --out DIR \
        [--only NAME ...] [--fine FOLDER] [--samples N] [--card]

DIR gets NAME.png at the game's size for each piece, and FOLDER the same eight times finer.
"""

import argparse
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))

import ground  # noqa: E402
import pieces  # noqa: E402
from drawing import save  # noqa: E402

WIDE, HALF = (256, 256), (128, 128)
COOL = ["5b5d61"] * 4 + ["5e6064", "585a5e"]
WARM = ["a6917a"] * 4 + ["aa957e", "a08b74"]
CLAY = ["ae9274"] * 3 + ["b19577", "aa8e71", "ad8f73"]
SAND = ["a98e70"] * 3 + ["ad9274", "a4896b"]
# The floors: how each is built, and its size.
FLOORS = {
    "asphalt": (ground.asphalt, WIDE),
    "sidewalk": (ground.sidewalk, WIDE),
    "alley": (ground.alley, HALF),
    "square": (ground.flags(21, 64, (0, 32), COOL, "4d4f53", bond=32), HALF),
    "quiet_square": (ground.hexagons, HALF),
    "courtyard": (ground.flags(22, 32, (0, 16), WARM, "8a7660", bond=16), HALF),
    "precinct": (ground.flags(23, 16, (0, 11, 21, 32), CLAY, "967c62", bond=8, specks=4), HALF),
    "doorstep": (ground.flags(24, 32, ground.ROWS, SAND, "8b7258"), HALF),
}
PIECES = pieces.PIECES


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
        save(made.small, options.out / f"{name}.png")
        if options.fine:
            save(made.fine, options.fine / f"{name}.png")
        print("made", name, flush=True)


if __name__ == "__main__":
    main()
