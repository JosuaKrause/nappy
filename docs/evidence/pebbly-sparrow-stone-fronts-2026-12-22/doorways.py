"""Renders the doorways of the three entrances as they stand while a building burns, with nothing where one looks into
the house, for the fire to be seen there.

Run by Blender, with no window and nothing installed beside it, from the root of the repository:

    blender --background --factory-startup --threads 8 --python-exit-code 1 \
        --python doorways.py -- --out DIR [--card]

The models are the burnt ones of `stone.py`, one leaf gone and one charred, without the boards nailed across: nobody has
nailed them up yet. How the room is taken out is `openings.py`'s of `crisp-toad-the-fire-in-the-new-fronts-2026-12-22`.

DIR gets for each entrance, at the game's size and on its canvas, NAME.png, the burnt entrance with its room empty,
NAME_hole.png, white where the room is seen, and NAME_inside.png, white where the door and what is behind it are: all
that is not the entrance's stone.
"""

import argparse
import sys
from pathlib import Path

sys.dont_write_bytecode = True
RECORDS = Path(__file__).resolve().parent.parent
sys.path[:0] = [
    str(Path(__file__).resolve().parent),
    str(RECORDS / "crisp-toad-the-fire-in-the-new-fronts-2026-12-22"),
    str(RECORDS / "azure-lynx-all-the-fronts-2026-12-19"),
    str(RECORDS / "azure-lynx-one-shop-one-door-2026-12-15"),
]

import kit  # noqa: E402
import numpy as np  # noqa: E402
import openings  # noqa: E402
import stone  # noqa: E402
from drawing import EDGE, FINE, INK, outlines, rgb, save, smaller  # noqa: E402

kit.plank = lambda *_how, **_more: None
real_door, real_room = stone.arched_door, stone.room


def noted_door(scene, *how):
    first = len(scene.lines)
    real_door(scene, *how)
    scene.inside = set(range(first, len(scene.lines)))


def noted_room(scene, *how):
    first = len(scene.lines)
    real_room(scene, *how)
    scene.hollow = set(range(first, len(scene.lines) + 1))  # and the beam that fell in it


stone.arched_door, stone.room = noted_door, noted_room


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder the doorways go to")
    parser.add_argument("--samples", type=int, default=24, help="rays of light to a fine pixel")
    parser.add_argument("--card", action="store_true", help="render on the graphics card, through CUDA")
    options = parser.parse_args(argv)
    kit.Rendered.CARD = options.card
    options.out.mkdir(parents=True, exist_ok=True)
    inner = (slice(EDGE * FINE, -EDGE * FINE),) * 2
    for name in stone.ENTRANCES:
        build, west, foot, size, _row, _bays = stone.PARTS[f"{name}_burnt"]
        scene = build()
        fine = kit.Part(scene, west, foot, size, options.out, options.samples).fine
        seen = openings.seen_last
        hollow = np.isin(seen["things"], sorted(scene.hollow))
        # The lines of the front before one empty room, with none of what stands in it.
        empty = np.where(hollow, min(scene.hollow), seen["things"]), np.where(hollow, 9000.0, seen["far"])
        lines, room = outlines(*empty, seen["widths"])[inner], hollow[inner]
        fine[room & lines] = (*rgb(INK), 1.0)
        fine[room & ~lines] = 0.0
        save(smaller(fine), options.out / f"{name}.png")
        for what, where in (("hole", room), ("inside", np.isin(seen["things"], sorted(scene.inside))[inner])):
            mask = np.zeros_like(fine)
            mask[where] = 1.0
            save(smaller(mask), options.out / f"{name}_{what}.png")
        print("made", name, flush=True)


if __name__ == "__main__":
    main()
