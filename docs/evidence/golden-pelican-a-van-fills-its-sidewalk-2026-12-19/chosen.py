"""Puts together the crossing the player chose: tiles 32 wide and 24 deep, the vehicles as planned in their middles.

    uv run python chosen.py --ground DIR --fronts DIR [--out DIR]

Run from the repository root. `--ground` is the folder `sandy-penguin-the-ground-2026-12-19` and `--fronts` the folder
`azure-lynx-all-the-fronts-2026-12-19`, each at the commit the README names. The people and the vehicles come as in
`ways.py`. Every street has two tiles of sidewalk, four of road and two of sidewalk: 64, 128 and 64 pixels where it runs
up the screen, 48, 96 and 48 where it runs across. It prints how much room the ground under each vehicle leaves on its
two sides, and stops when one is off its middle by more than a pixel and a half or she could pass a parked one.
"""

import argparse
import functools
import importlib.util
import sys
from pathlib import Path

from PIL import Image

sys.dont_write_bytecode = True
FOLDER = Path(__file__).resolve().parent


def script(path, name):
    spec = importlib.util.spec_from_file_location(name, path)
    made = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(made)
    return made


ways = script(FOLDER / "ways.py", "ways")
fronts, sheet, kit, TILE, ZOOM = ways.fronts, ways.sheet, ways.kit, ways.TILE, ways.ZOOM
base, police = sheet.base, sheet.police

DEEP, HER_ROOM = 24, 28  # a tile's depth up the screen; what she needs to pass
SIZE, LINE = (704, 19 * DEEP), 9 * DEEP
PARTS = (2, 4, 2)  # sidewalk, road, sidewalk, in tiles
UP = sheet.Band(320, 384, 512, 576)
ACROSS = sheet.Band(LINE, LINE + 2 * DEEP, LINE + 6 * DEEP, LINE + 8 * DEEP)


def ground(folder):
    """The streets from the pieces of the modelled ground, laid in square tiles and then pressed to the new depth.

    Its roads are 96 wide running up and 64 running across. For one of 128 a crossing gets more of the same bars, the
    line goes to the road's middle and the bar where a car waits is drawn out to its half, each from its own pixels."""
    lay = script(folder / "lay.py", "lay")
    lay.UP = lay.ACROSS = PARTS

    class Wider(lay.Ground):
        UP = ACROSS = lay.Band(PARTS, lay.BLOCK)

        @functools.cache  # noqa: B019
        def picture(self, name):
            def made(size, *pieces, of=name):
                whole = Image.open(self.folder / f"{of}.png").convert("RGBA")
                done = Image.new("RGBA", size)
                for box, at in pieces:
                    done.alpha_composite(whole.crop(box), at)
                return done

            def five():  # bars, 24 from one to the next, where there were four
                return made((128, 64), ((0, 0, 96, 64), (4, 0)), ((0, 0, 24, 64), (100, 0)), of="crossing_up")

            if name == "crossing_up":
                return five()
            if name == "crossing_across":
                return five().transpose(Image.Transpose.ROTATE_90)
            if name == "line_up":  # laid one tile into the road, whose middle is two in
                return made((64, 64), ((0, 0, 32, 64), (16, 0)))
            if name == "line_across":  # laid from the road's edge
                return made((64, 128), ((0, 0, 64, 64), (0, 32)))
            if name == "stop_north":
                return made((128, 32), ((54, 0, 92, 32), (70, 0)), ((76, 0, 92, 32), (108, 0)))
            if name == "stop_south":
                return made((128, 32), ((0, 0, 42, 32), (0, 0)), ((26, 0, 42, 32), (42, 0)))
            if name == "stop_west":
                return made((32, 128), ((0, 0, 32, 28), (0, 0)), ((0, 8, 32, 28), (0, 28)), ((0, 16, 32, 28), (0, 48)))
            if name == "stop_east":
                return made(
                    (32, 128), ((0, 32, 32, 56), (0, 64)), ((0, 38, 32, 56), (0, 88)), ((0, 42, 32, 60), (0, 106))
                )
            return Image.open(self.folder / f"{name}.png").convert("RGBA")

    wide, high = SIZE[0], SIZE[1] // DEEP * TILE
    line, below = LINE // DEEP * TILE, ACROSS.ends // DEEP * TILE
    laid = Wider(folder / "renders").laid((-UP.begins, -line, wide - UP.begins, high - line))
    scene = laid.resize((wide * ZOOM, high * ZOOM), kit.HARD)
    lots = [(a, y0, b, y1) for a, b in ((-TILE, UP.begins), (UP.ends, wide + TILE))
            for y0, y1 in ((-2 * TILE, line), (below, high + 2 * TILE))]  # fmt: skip
    sheet.Shade((wide, high)).under(lots, (0, 0)).fall(scene)
    pressed = scene.resize(SIZE, Image.Resampling.BOX)
    return pressed.resize((SIZE[0] * ZOOM, SIZE[1] * ZOOM), kit.HARD)


def houses(scene, parts):
    west = fronts.House(parts, 5, 3, "straw")
    west.row("dark_plant_bars door_green shop_bread - dark_flowers_bars")
    west.row("lit_lamp dark_plant dark_drawn lit_books dark_cooler", 1)
    west.row("dark_cat lit_kitchen dark_plant dark_drawn lit_blind", 2)
    east = fronts.House(parts, 5, 3, "clay")
    east.row("door_blue lit_kitchen_bars shop_cafe - dark_plant_bars")
    east.row("dark_plant lit_kitchen dark_cat dark_flowers lit_lamp", 1)
    east.row("lit_books dark_drawn lit_lamp lit_blind dark_drawn", 2)
    for house, x in ((west, 0), (east, UP.ends)):
        over = fronts.roof(house.wide)
        kit.stand(scene, over, (x, LINE - house.high), (0, over.height))
        house.stand(scene, (x, LINE))


# Every vehicle by the spot under the middle of its ground: its name, the way it heads, where it is along its street,
# the edges of what it is in the middle of, and its paint.
WALK = (ACROSS.begins, ACROSS.road)
LINES = (ACROSS.road + 2 * DEEP, UP.road + 2 * TILE)  # the yellow ones
VEHICLES = [
    ("delivery_van", "west", 212, WALK, None),
    ("delivery_van", "north", 116, (UP.begins, UP.road), None),
    ("car", "west", 654, (ACROSS.road, LINES[0]), police.GREEN),
    ("car", "east", 630, (LINES[0], ACROSS.far_walk), police.BROWN),
    ("car", "south", 84, (UP.road, LINES[1]), police.BROWN),
    ("car", "north", 132, (LINES[1], UP.far_walk), police.GREY),
]


def stand_vehicles(street):
    for name, way, at, (low, high), paint in VEHICLES:
        one, middle = base.Vehicle(base.FOLDER / "models", sheet.REAL, name), (low + high) / 2
        wide = sum(base.MEASURES[name][side] for side in ("left", "right")) * one.size
        if way in ("east", "west"):
            near = middle + one.near(way)  # the row the near tires stand on, read off the render
            free, spot = (near - wide * base.DOWN - low, high - near), (at, middle)
        else:
            free, spot = (middle - wide / 2 - low, high - middle - wide / 2), (middle, at)
        print(f"{name} heading {way}, in {high - low}: {free[0]:.1f} and {free[1]:.1f} free")
        if abs(free[0] - free[1]) / 2 > 1.5 or (name == "delivery_van" and max(free) >= HER_ROOM):
            raise SystemExit("it is not in the middle, or she could pass")
        street.vehicle(one, spot, way, paint)


def crossing(ground_folder, fronts_folder):
    """The whole crossing with everything that stands on it, as large as on the screen."""
    scene = ground(ground_folder)
    houses(scene, fronts.Parts(fronts_folder / "renders", None))
    street = base.Street(scene, None)
    stand_vehicles(street)
    fronts.parent(street, (80, ACROSS.road - 12), 2)
    street.walks((64, LINE + 12), "west", 5, sheet.places.OTHER_COAT)  # passing her
    street.stands((274, LINE + 28), "west")
    street.walks((352, 204), "north", 2)
    street.walks((UP.far_walk + 40, 120), "south", 1, sheet.places.OTHER_COAT)
    street.walks((256, ACROSS.far_walk + 30), "east", 3)
    scene = street.drawn()
    for x in (0, UP.ends):
        kit.stand(scene, fronts.roof(320), (x, ACROSS.ends), (0, 0))
    return scene.convert("RGB")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--ground", type=Path, required=True, help="the folder of the modelled ground")
    parser.add_argument("--fronts", type=Path, required=True, help="the folder of the modelled fronts")
    parser.add_argument("--out", type=Path, default=FOLDER, help="the folder the pictures go to")
    options = parser.parse_args()
    scene = crossing(options.ground, options.fronts)
    kit.keep(scene, options.out / "d-chosen.png")
    piece = scene.crop(tuple(v * ZOOM for v in (30, 40, 390, 370)))
    kit.keep(piece.resize((piece.width * 3, piece.height * 3), kit.HARD), options.out / "d-chosen-large.png")


if __name__ == "__main__":
    main()
