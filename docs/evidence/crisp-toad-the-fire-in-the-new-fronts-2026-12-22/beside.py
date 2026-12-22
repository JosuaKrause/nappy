"""Today's fire on today's front beside the new one on the new fronts, moving and still.

    uv run --with numpy==2.3.5 python beside.py --town DIR --today DIR --loops DIR --out DIR [--still]

Run from the root of the repository. `--town` holds the game's buildings and `--today` the merged loops of
`burning-building-fire-2026-12-14`, as that folder's README makes them; `--loops` is what `loops.py` wrote. Everything is as large
as on the screen, two of its pixels to one of the game's. The clip is one round of all the loops, 1.6 seconds, and goes on into itself.
"""

import argparse
import importlib.util
import sys
from pathlib import Path

from PIL import Image

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent / "burning-building-fire-2026-12-14")]

import house as houses  # noqa: E402

spec = importlib.util.spec_from_file_location("whole", HERE.parent / "burning-building-fire-2026-12-14" / "whole.py")
whole = importlib.util.module_from_spec(spec)
spec.loader.exec_module(whole)
Front, TILE, ZOOM = whole.Front, whole.TILE, whole.ZOOM

HOLE = 48  # how far over the wall's head the hole in the roof is
ROUND = 16  # pictures: the flames' loop twice, the smoke's once
THREE = houses.House(5, 3, ("shop_cafe", "window_lit_kitchen_bars", "door_green", "window_dark_cat_bars"), escape=2, hole=154)
LOW = houses.House(5.5, 1, ("window_dark_drawn_bars", "window_lit_lamp_bars", "window_dark_plant_bars",
                            "window_lit_books_bars", "window_dark_cat_bars"), color="a3746a", hole=170)  # fmt: skip


def streets(_x, y, foot):
    return "sidewalk" if y < foot + 1 else "sidewalk_kerb_s" if y == foot + 1 else "road_line_s"


class Shown:
    """One house in its surroundings: `one` says where its lot is, and the new front covers the old one's wall."""

    def __init__(self, town, today, one, size, house=None, fire=None):
        self.one, self.smoky = one, whole.Merged(today)
        self.house, self.fire, self.size = house, fire, size
        self.still = whole.compose.scenery(town, one, size, lambda x, y: streets(x, y, one.foot // TILE))

    def at(self, step):
        scene = self.still.copy()
        if self.house is None:
            self.smoky.draw(scene, self.one, step / 10)
            return scene.convert("RGB")
        self.smoky.draw(scene, self.one, step / 10, only=("smoke",))
        made, foot = self.fire.picture("roof", step)
        whole.kit.stand(scene, made, (self.one.west + self.house.hole, self.one.head() - HOLE), foot)
        page = self.house.still.copy()
        self.house.burning(page, self.fire, step)
        west, down = self.house.corner()
        big = page.resize((page.width * ZOOM, page.height * ZOOM), Image.Resampling.NEAREST)
        layer = Image.new("RGBA", scene.size)
        layer.paste(big, ((self.one.west - west) * ZOOM, (self.one.foot - down) * ZOOM))
        scene.alpha_composite(layer)
        return scene.convert("RGB")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    for name in ("town", "today", "loops", "out"):
        parser.add_argument(f"--{name}", type=Path, required=True)
    parser.add_argument("--still", action="store_true", help="the still alone")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    fire, high = houses.Fire(options.loops), 13 * TILE
    foot = 11 * TILE
    today = Front(TILE, foot, 10, 3, 4, door=6, spots=((-6, 34),), lit=((1, 1), (3, 2), (8, 1)))
    three = Front(TILE, foot, 10, 6, 4, spots=((-6, HOLE),))
    low = Front(TILE, foot, 11, 2, 4, paint="rust", spots=((-6, HOLE),))
    shown = [
        Shown(options.town, options.today, today, (12 * TILE, high)),
        Shown(options.town, options.today, three, (12 * TILE, high), THREE, fire),
        Shown(options.town, options.today, low, (13 * TILE, high), LOW, fire),
    ]
    for name, panels in (("beside", shown[:2]), ("one-floor", shown[2:])):
        frames = []
        for step in range(1 if options.still else ROUND):
            drawn = [one.at(step + 3) for one in panels]
            page = Image.new("RGB", (sum(p.width for p in drawn) + 16 * (len(drawn) - 1), drawn[0].height), "#f2efe9")
            x = 0
            for one in drawn:
                page.paste(one, (x, 0))
                x += one.width + 16
            frames.append(page if len(drawn) > 1 else page.crop((0, 6 * TILE, page.width, page.height)))
        if options.still:
            frames[0].save(options.out / f"{name}.png")
            continue
        frames[0].save(
            options.out / f"{name}.webp",
            save_all=True,
            append_images=frames[1:],
            duration=100,
            loop=0,
            quality=60,
            method=6,
        )


if __name__ == "__main__":
    main()
