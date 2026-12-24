"""Renders the hallways and the stairwell. Run by Blender, with no window and nothing installed beside it, from the root of
the repository:

    blender --background --factory-startup --threads 4 --python-exit-code 1 --python render.py -- --out DIR [--card]

`--room` renders one of them alone. Each picture is at the game's size. DIR gets, for each room and each mood, the picture
as it looks in the game, and under `held/` as the game would hold it, before the building's color is laid over it. What is
drawn over her (the chandelier, the rails toward the eye) is a picture of its own, on the canvas of its room.
"""

import argparse
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))

import inside  # noqa: E402  (it adds the folders of the shapes)

import kit  # noqa: E402
import numpy as np  # noqa: E402
from drawing import C, S, Scene, save, smaller  # noqa: E402
from hallway import Hallway  # noqa: E402
from lobby import DEEP, HIGH, LONG  # noqa: E402
from stairwell import Stairwell  # noqa: E402

MARGIN = 2


def hallway(options, fallen, name):
    scene = Scene()
    room = Hallway(scene, fallen)
    side = round(inside.THICK) + MARGIN
    foot = -20
    high = round((DEEP + inside.THICK) * S + HIGH * C) + MARGIN - foot
    house = inside.House(scene, room.unseen | room.hanging, -side, foot, (round(LONG) + 2 * side, high), options.out)
    look = inside.Look(house, room.lights(), options.samples)
    moods = {"lamps-on": inside.LAMPS_ON, "power-out": inside.POWER_OUT, "flash": inside.FLASH}
    keep(options, name, look, moods)
    if name == "hallway":
        house.look(room.unseen)
        over_her(options, "chandelier", inside.Look(house, room.lights(), options.samples), room.hanging, moods)


def stairwell(options):
    scene = Scene()
    room = Stairwell(scene)
    house = inside.House(scene, room.unseen | room.rails, *room.canvas(), options.out)
    moods = {"lamps-on": inside.LAMPS_ON, "power-out": inside.EMERGENCY}
    keep(options, "stairwell", inside.Look(house, room.lights(), options.samples), moods)
    house.look(room.unseen)
    over_her(options, "stairwell-rails", inside.Look(house, room.lights(), options.samples), room.rails, moods)


def keep(options, name, look, moods):
    for mood, how in moods.items():
        for folder, over in ((options.out, True), (options.out / "held", False)):
            folder.mkdir(exist_ok=True)
            save(smaller(look.picture(how, over)), folder / f"{name}-{mood}.png")


def over_her(options, name, look, numbers, moods):
    for mood, how in moods.items():
        for folder, over in ((options.out, True), (options.out / "held", False)):
            fine = look.picture(how, over)
            fine[..., 3] *= look.of(numbers)
            save(smaller(fine), folder / f"{name}-{mood}.png")


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--room", choices=("hallway", "hallway-top", "stairwell"), help="render this one alone")
    parser.add_argument("--samples", type=int, default=48, help="rays of light to a fine pixel")
    parser.add_argument("--card", action="store_true", help="render on the graphics card (CUDA)")
    options = parser.parse_args(argv)
    options.out.mkdir(parents=True, exist_ok=True)
    kit.Rendered.CARD = options.card
    np.seterr(all="ignore")
    if options.room in (None, "hallway"):
        hallway(options, False, "hallway")
    if options.room in (None, "hallway-top"):
        hallway(options, True, "hallway-top")
    if options.room in (None, "stairwell"):
        stairwell(options)


if __name__ == "__main__":
    main()
