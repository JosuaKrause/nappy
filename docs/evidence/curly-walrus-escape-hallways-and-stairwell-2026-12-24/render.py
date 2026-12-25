"""Renders the hallways and the stairwell. Run by Blender, with no window and nothing installed beside it, from the root of
the repository:

    blender --background --factory-startup --threads 4 --python-exit-code 1 --python render.py -- --out DIR [--card]

`--room` renders one of them alone. Each picture is at the game's size. DIR gets, for each room and each mood, the picture
as it looks in the game, and under `held/` as the game would hold it, before the building's color is laid over it. What is
drawn over her (the chandelier, the rails toward the eye) is a picture of its own, on the canvas of its room.
"""

import argparse
import itertools
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))

import inside  # noqa: E402  (it adds the folders of the shapes)

import kit  # noqa: E402
import numpy as np  # noqa: E402
from drawing import C, S, Scene, save, smaller  # noqa: E402
from hallway import Hallway  # noqa: E402
import lobby  # noqa: E402
import stairwell as stairs  # noqa: E402
from lobby import DEEP, LONG  # noqa: E402
from stairwell import Stairwell  # noqa: E402

MARGIN = 2


PIXELS = 16000  # of the game's in one strip: a render holds every fine pixel many times over, and memory is short


def in_strips(options, build, moods):
    """Renders a room from its top down, a strip at a time, and puts the strips together. `build()` answers the scene, its
    canvas (left edge, foot, size), its layers of light, and for every picture of `held` its name, what is unseen in it and
    which things alone it shows, or None for all."""
    _scene, (west, foot, (wide, high)), lights, pictures = build()
    step, made = max(PIXELS // wide, 24), {}
    for top in range(0, high, step):
        rows = min(step, high - top)
        scene, *_rest = build()
        house = inside.House(scene, frozenset(), west, foot + high - top - rows, (wide, rows), options.out)
        for name, unseen, alone in pictures:
            house.look(unseen)
            look = inside.Look(house, lights, options.samples)
            for (mood, how), over in itertools.product(moods.items(), (True, False)):
                fine = look.picture(how, over)
                if alone is not None:
                    fine[..., 3] *= look.of(alone)
                made.setdefault((name, mood, over), []).append(smaller(fine))
            del look
    for (name, mood, over), strips in made.items():
        folder = options.out if over else options.out / "held"
        folder.mkdir(exist_ok=True)
        save(np.concatenate(strips), folder / f"{name}-{mood}.png")


def hallway(options, fallen, name, burning=False):
    def build():
        scene = Scene()
        room = Hallway(scene, fallen, burning=burning)
        side = round(inside.THICK) + MARGIN
        foot = -30
        high = round((DEEP + inside.THICK) * S + inside.HIGH * C) + MARGIN - foot
        pictures = [(name, room.unseen | room.hanging, None)]
        if not fallen and not burning:
            pictures.append(("chandelier", room.unseen, room.hanging))
        return scene, (-side, foot, (round(LONG) + 2 * side, high)), room.lights(), pictures

    moods = {"lamps-on": inside.LAMPS_ON, "power-out": inside.POWER_OUT, "flash": inside.FLASH}
    in_strips(options, build, {"firelight": inside.FIRELIGHT, **moods} if burning else moods)


def stairwell(options, name="stairwell", burning=False):
    def build():
        scene = Scene()
        room = Stairwell(scene, burning)
        pictures = [(name, room.unseen | room.rails, None), (f"{name}-rails", room.unseen, room.rails)]
        return scene, room.canvas(), room.lights(), pictures

    moods = {"lamps-on": inside.LAMPS_ON, "power-out": inside.EMERGENCY}
    more = {"firelight": inside.FIRELIGHT, "walls": inside.Only((lobby.PLASTER, stairs.GREEN, stairs.GREEN_LINE))}
    in_strips(options, build, {**more, **moods} if burning else moods)


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--room", choices=("hallway", "hallway-top", "hallway-burning", "stairwell", "stairwell-burning"), help="render this one alone")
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
    if options.room in (None, "stairwell-burning"):
        stairwell(options, "stairwell-burning", burning=True)
    if options.room in (None, "hallway-burning"):
        hallway(options, False, "hallway-burning", burning=True)


if __name__ == "__main__":
    main()
