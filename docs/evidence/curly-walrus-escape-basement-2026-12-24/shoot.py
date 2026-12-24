"""Renders the basement. Run by Blender, with no window and nothing installed beside it, from the root of the repository:

    blender --background --factory-startup --threads 4 --python-exit-code 1 --python shoot.py -- --out DIR [--card]

DIR gets `basement.png` at the game's size as it looks in the game, and under `held/` as the game would hold it, before the
building's color is laid over it. `--rows A B` renders those rows of the picture alone.
"""

import argparse
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))

from basement import BULB, WATER, Basement  # noqa: E402  isort: skip  (it adds the folders of the shapes)
import inside  # noqa: E402
import kit  # noqa: E402
import numpy as np  # noqa: E402
from drawing import EDGE, FINE, WARM, Scene, _material, rgb, save, seen, smaller  # noqa: E402

PIXELS = 16000
# What the game would lay over the basement and her: `Palette.ESCAPE_BASEMENT_GLOOM` is (0.33, 0.34, 0.44), in which neither
# she nor the way is seen at a glance.
GLOOM = (0.76, 0.77, 0.84)
STEPS = [
    (0.0, 0.30),
    (0.006, 0.36),
    (0.014, 0.43),
    (0.03, 0.51),
    (0.06, 0.60),
    (0.12, 0.70),
    (0.24, 0.82),
    (0.45, 0.95),
    (0.9, 1.08),
    (2.0, 1.22),
]
EMERGENCY = inside.Mood(
    {"lamps": 1.0, "exit": 1.0}, STEPS, {"lamps": (WARM + 1.0) / 2.0, "exit": np.array([0.62, 1.22, 0.80])}, GLOOM
)


class House(inside.House):
    """The renders, with water that mirrors what stands behind it and the light on that."""

    def _dress(self, choose):
        matte, mirror = _material("matte"), _material("mirror")

        def chosen(kind):
            stuff = choose(kind)
            return mirror if kind == "water" and stuff is matte else stuff

        super()._dress(chosen)

    def mirrored(self):
        color, mirror = _material("color"), _material("mirror")
        super()._dress(lambda kind: mirror if kind == "water" else color)
        self._sky(0.0)
        return seen(self._shot("mirrored", 1)[..., :3])


class Look(inside.Look):
    def __init__(self, house, lights, samples):
        super().__init__(house, lights, samples)
        self.water = self.kind("water")
        self.bulbs = np.zeros_like(self.water)
        if self.water.any():
            shown, (high, wide) = house.mirrored(), self.water.shape
            rows, columns = np.mgrid[
                0:high, 0:wide
            ]  # the drip keeps the water moving: what it mirrors is drawn out sideways
            moved = np.clip(
                columns + np.rint(7.0 * np.sin(rows / 3.1) + 4.0 * np.sin(rows / 8.7 + 1.0)).astype(int), 0, wide - 1
            )
            moved = np.where(self.water[rows, moved], moved, columns)
            shown = shown[rows, moved]
            bulbs = np.abs(shown - rgb(BULB)).max(axis=2) < 0.02
            for reach in (4, 8, 12):  # a lamp in it is a few bright lines across, not a second lamp
                bulbs |= np.roll(bulbs, reach, 1) | np.roll(bulbs, -reach, 1)
            self.own[self.water] = (shown * 0.36 + rgb(WATER) * 0.64)[self.water]
            self.bulbs = self.water & bulbs & (rows % 17 < 6)
            self.layers["exit"][self.water] = 0.0  # else the sign's green is on every lamp in it
            self.layers["lamps"][self.water] = np.minimum(self.layers["lamps"][self.water], 0.4)

    def picture(self, mood, over=True):
        made = super().picture(mood, over)
        made[self.bulbs[EDGE * FINE : -EDGE * FINE, EDGE * FINE : -EDGE * FINE], :3] = rgb(BULB) * 0.92
        return made


def render(options):
    def build():
        scene = Scene()
        return scene, Basement(scene)

    _scene, room = build()
    west, foot, (wide, high) = room.canvas()
    first, last = options.rows or (0, high)
    step, made = PIXELS // wide, {True: [], False: []}
    for top in range(first, last, step):
        rows = min(step, last - top)
        scene, room = build()
        house = House(scene, room.unseen, west, foot + high - top - rows, (wide, rows), options.out)
        look = Look(house, room.lights(), options.samples)
        for over, strips in made.items():
            strips.append(smaller(look.picture(EMERGENCY, over)))
    for over, strips in made.items():
        folder = options.out if over else options.out / "held"
        folder.mkdir(exist_ok=True)
        save(np.concatenate(strips), folder / "basement.png")


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--rows", type=int, nargs=2, help="the first row of the picture and the one after the last")
    parser.add_argument("--samples", type=int, default=24, help="rays of light to a fine pixel")
    parser.add_argument("--card", action="store_true", help="render on the graphics card (CUDA)")
    options = parser.parse_args(argv)
    options.out.mkdir(parents=True, exist_ok=True)
    kit.Rendered.CARD = options.card
    np.seterr(all="ignore")
    render(options)


if __name__ == "__main__":
    main()
