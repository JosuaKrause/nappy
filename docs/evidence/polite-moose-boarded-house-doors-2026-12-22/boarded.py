"""Renders the fronts' house doors boarded up: the same doors with no light behind them, under boards.

Run by Blender, with no window and nothing installed beside it, from the root of the repository:

    blender --background --factory-startup --threads 8 --python-exit-code 1 \
        --python boarded.py -- --out DIR [--only NAME ...] [--samples N] [--card]

The doors are those of `azure-lynx-all-the-fronts-2026-12-19`, run from there and changed in nothing, their lamps put
out by `sandy-penguin-the-fronts-as-pictures-2026-12-22/unlit.py`, and the boards are the planks of its window boarded
up (`missing.GivenUp`), nailed to the door's frame. DIR gets NAME_boarded.png at the game's size, on the canvas of
NAME.png, so the ground point is the same.
"""

import argparse
import sys
from pathlib import Path

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE.parent / "sandy-penguin-the-fronts-as-pictures-2026-12-22")]

import unlit  # noqa: E402  (it adds the folders of the models)

import kit  # noqa: E402
import make  # noqa: E402
from drawing import save, up  # noqa: E402
from shut import RAW  # noqa: E402

# The boards from the foot up: the middle of each over the sill in px of the picture, its tilt, and how much too short it
# is in the west and in the east. The glass over the leaves stays free, so that it reads as a door.
BOARDS = ((5.0, 0.5, 0, 0), (14.4, -0.6, 0, 3.0), (23.8, 0.3, 0, 0), (33.1, -0.4, 2.0, 0), (42.4, 0.7, 0, 0))
# As far to each side as the boards of the burnt door, so that a fire's frame covers them.
REACH, WIDE = 17.0, 10.9


def boarded(scene):
    """The scene with its lamps off and the boards over its door."""
    unlit.put_out(scene)
    scene.dx = make.MIDDLE
    for k, (middle, tilt, west, east) in enumerate(BOARDS):
        z = up(middle)
        kit.plank(scene, (-REACH + west, z - tilt), (REACH - east, z + tilt), WIDE, -2.6, 1.2, RAW[(k * 2 + 1) % 3])
    scene.dx = 0.0
    return scene


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder the parts go to")
    parser.add_argument("--only", nargs="*", help="these doors alone, by the names of the whole ones")
    parser.add_argument("--samples", type=int, default=24, help="rays of light to a fine pixel")
    parser.add_argument("--card", action="store_true", help="render on the graphics card, through CUDA")
    options = parser.parse_args(argv)
    unknown = set(options.only or ()) - set(unlit.HOUSE_DOORS)
    if unknown:
        parser.error(f"no such door: {', '.join(sorted(unknown))}")
    kit.Rendered.CARD = options.card
    options.out.mkdir(parents=True, exist_ok=True)
    for name in unlit.HOUSE_DOORS:
        if options.only is not None and name not in options.only:
            continue
        build, *where = make.PARTS[name]
        save(kit.Part(boarded(build()), *where, options.out, options.samples).small, options.out / f"{name}_boarded.png")
        print("made", f"{name}_boarded", flush=True)


if __name__ == "__main__":
    main()
