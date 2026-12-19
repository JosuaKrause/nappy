"""The crossing with a delivery van of real size, beside the planned one: `j-wider-van.png`, `long-van.png`.

    uv run python long.py --ground DIR --fronts DIR [--out DIR]

Run from the repository root; the folders are those of `chosen.py`. The sidewalks are G's of `wider.py`, 80 and 72.
The van is `long_van.py`'s, whose pictures are in `models-long/`. On the street across it stands further down the
screen: what is free behind it is hidden by it and just too narrow for her, and the strip one sees in front of it is
the smaller one.
"""

import argparse
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import wider  # noqa: E402

chosen = wider.chosen
WALKS = (80, 72)
WIDE = 55.1  # over its tires, as `long_van.py` has it
BEHIND = 27  # what is free behind a van on a street across; she needs 28


def stand_vehicles(street):
    for name, way, at, (low, high), paint in chosen.VEHICLES:
        home = chosen.FOLDER if name == "delivery_van" else chosen.base.FOLDER
        folder = "models-long" if name == "delivery_van" else "models"
        one, middle = chosen.base.Vehicle(home / folder, chosen.sheet.REAL, name), (low + high) / 2
        if name == "delivery_van" and way == "west":
            deep = WIDE * chosen.base.DOWN
            near = low + BEHIND + deep
            print(f"behind it {BEHIND} free, in front of it {high - near:.1f}")
            if not 0 <= high - near < chosen.HER_ROOM:
                raise SystemExit("it stands in the road, or she could pass")
            street.vehicle(one, (at, near - one.near(way)), way)
        else:
            if name == "delivery_van":
                wide = WIDE * (1.0 if way in ("north", "south") else chosen.base.DOWN)
                print(f"van heading {way}, in {high - low}: {(high - low - wide) / 2:.1f} free on each side")
            street.vehicle(one, (middle, at) if way in ("north", "south") else (at, middle), way, paint)


def on_the_ground(shade):
    """Shadows that end at the foot of a house, as in the game, where the houses are drawn over them."""

    def made(scene, picture, corner):
        before = scene.copy()
        shade(scene, picture, corner)
        for wall in ((0, 0, chosen.UP.begins, chosen.LINE), (chosen.UP.ends, 0, chosen.SIZE[0], chosen.LINE)):
            box = tuple(side * chosen.ZOOM for side in wall)
            scene.paste(before.crop(box), box[:2])

    return made


def crossing(options, long):
    wider.lay_out(WALKS)
    if not long:
        return chosen.crossing(options.ground, options.fronts)
    before, shade = chosen.stand_vehicles, chosen.base.police.shade
    chosen.stand_vehicles, chosen.base.police.shade = stand_vehicles, on_the_ground(shade)
    chosen.VEHICLES = [
        (name, way, 226 if (name, way) == ("delivery_van", "west") else at, edges, paint)
        for name, way, at, edges, paint in chosen.VEHICLES
        if (name, way) != ("car", "south")
    ]
    up, across = chosen.UP, chosen.ACROSS
    chosen.VEHICLES += [  # two that drive, each in the middle of its half of the road
        ("delivery_van", "south", 100, (up.road, (up.road + up.far_walk) / 2), None),
        ("delivery_van", "east", 150, ((across.road + across.far_walk) / 2, across.far_walk), None),
    ]
    try:
        return chosen.crossing(options.ground, options.fronts)
    finally:
        chosen.stand_vehicles, chosen.base.police.shade = before, shade


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--ground", type=Path, required=True, help="the folder of the modelled ground")
    parser.add_argument("--fronts", type=Path, required=True, help="the folder of the modelled fronts")
    parser.add_argument("--out", type=Path, default=chosen.FOLDER, help="the folder the pictures go to")
    options = parser.parse_args()
    drawn = [crossing(options, long) for long in (False, True)]
    drawn[1].save(options.out / "j-wider-van.png", optimize=True)
    gap, head = wider.GAP, wider.HEAD
    wide, high = drawn[0].size
    both = Image.new("RGB", (2 * wide + 3 * gap, high + head + gap), wider.PAPER)
    for at, (one, title) in enumerate(
        zip(drawn, ("G: the van as it was", "J: a van of real size, parked and driving"), strict=True)
    ):
        x = gap + at * (wide + gap)
        ImageDraw.Draw(both).text((x, 8), title, wider.INK, ImageFont.load_default(34))
        both.paste(one, (x, head))
    both.save(options.out / "long-van.png", optimize=True)


if __name__ == "__main__":
    main()
