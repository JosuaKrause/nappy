"""Makes the game's pictures of `art/illustrated/escape-rooms/` from what `render.py` and `burning.py` wrote, under the names the game
knows them by:

    uv run --with numpy --with pillow python install.py --rooms ROOMS --fire FIRE --out DIR

- The rooms, the rails, the hanging lamp and the fire's light are taken as they are, but for one thing: the glass of a wall lamp takes
  the fire's light in the render however far off it hangs, so in the lower hallway it is dimmed as the wall beside it is.
- The smoke is written at half its size, its forms being soft, and the game draws it twice as large.
- The haze under the lower hallway's ceiling is sixteen of the forty-eight pictures `lay.haze()` goes through, in the fire's middle light.
"""

import argparse
import shutil
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))

from lay import HALL_CORNER, TILE, haze  # noqa: E402

ROOMS = {
    "stairwell-power-out": "stairwell",
    "stairwell-rails-power-out": "stairwell_rails",
    "hallway-top-power-out": "hallway_top",
    "hallway-top-flash": "hallway_top_flash",
    "hallway-burning-power-out": "hallway_lower",
    "hallway-burning-flash": "hallway_lower_flash",
    "chandelier-power-out": "chandelier",
    "chandelier-flash": "chandelier_flash",
}
BURNING = {
    "stairwell-burning-power-out": "stairwell_burning",
    "stairwell-burning-firelight": "stairwell_burning_firelight",
    "stairwell-burning-rails-upper-power-out": "stairwell_burning_rail_upper",
    "stairwell-burning-rails-upper-firelight": "stairwell_burning_rail_upper_firelight",
    "stairwell-burning-rails-lower-power-out": "stairwell_burning_rail_lower",
    "stairwell-burning-rails-lower-firelight": "stairwell_burning_rail_lower_firelight",
}
FLAMES, SPARKS, SMOKES, HAZES = 8, 16, 16, 16
LAMPS = (1, 3, 5, 9, 11, 13)  # the columns the wall lamps hang in
GLASS = (36, 54)  # the rows of a hallway's picture their shades are in


def dimmed(light):
    """The lower hallway's firelight with the shade of each lamp lit as the wall at its column is, the first one as it is."""
    made = np.array(light.convert("RGBA"), float)
    beside, at = [], []
    for column in LAMPS:
        left = HALL_CORNER[0] + TILE * column
        at.append(left)
        beside.append((made[GLASS[0] : GLASS[1], left, 0].mean() + made[GLASS[0] : GLASS[1], left + TILE - 1, 0].mean()) / 2)
    for left, wall in zip(at[1:], beside[1:], strict=True):
        shade = made[GLASS[0] : GLASS[1], left + 1 : left + TILE - 1, :3]
        glass = shade[..., 0] > wall + 4
        shade[glass] *= wall / beside[0]
    return Image.fromarray(made.round().astype(np.uint8), "RGBA")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--rooms", type=Path, required=True, help="what render.py wrote")
    parser.add_argument("--fire", type=Path, required=True, help="what burning.py wrote")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    for folder, names in ((options.rooms / "held", ROOMS), (options.fire / "held", BURNING)):
        for made, name in names.items():
            shutil.copyfile(folder / f"{made}.png", options.out / f"{name}.png")
    light = Image.open(options.rooms / "held" / "hallway-burning-firelight.png")
    dimmed(light).save(options.out / "hallway_lower_firelight.png", optimize=True)
    for loop, many in (("fire", FLAMES), ("sparks", SPARKS)):
        for n in range(many):
            shutil.copyfile(options.fire / f"{loop}_{n}.png", options.out / f"{loop}_{n}.png")
    for n in range(SMOKES):
        whole = Image.open(options.fire / f"smoke_{n}.png").convert("RGBA")
        whole.resize((whole.width // 2, whole.height // 2), Image.Resampling.BOX).save(options.out / f"smoke_{n}.png", optimize=True)
    for n in range(HAZES):
        haze(n * 48 // HAZES, 1.0).save(options.out / f"haze_{n}.png", optimize=True)


if __name__ == "__main__":
    main()
