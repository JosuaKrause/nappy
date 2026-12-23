"""Puts the installed pictures of a park's things together: a garden with the hedge, the larger fountain and the pond, every
thing on lawn and on gravel, and the water moving.

    tools/svg-preview.sh --scale 1 --out TODAY art/props/{fountain,statue,swing_frame,tree_a}.svg
    uv run python sheet.py --today TODAY --out DIR [--art ART]
"""

import argparse
import json
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[3]
TODAY = []  # the folder of today's pictures that have no PNG
W, E, N, S = 1, 2, 4, 8
PIECE = {3: "across", 12: "up", 2: "end_west", 1: "end_east", 8: "end_north", 4: "end_south",
         10: "corner_north_west", 9: "corner_north_east", 6: "corner_south_west", 5: "corner_south_east"}  # fmt: skip
POST = {W: (8, 0), E: (-8, 0), N: (0, 11), S: (0, -11)}  # from the middle of the tile of a hedge's end


class Page:
    """A stretch of ground with shadows on it and things over them, sorted by their feet."""

    def __init__(self, art, wide, high):
        self.art, self.image = art, Image.new("RGBA", (wide, high))
        self.places = json.loads((art / "park-things/places.json").read_text())
        self.dark, self.things = [], []

    def open(self, name):
        for base in (self.art, ROOT / "art/illustrated"):
            if (base / f"{name}.png").exists():
                return Image.open(base / f"{name}.png").convert("RGBA")
        raise SystemExit(f"no picture {name}")

    def ground(self, kind, name):
        return next(tuple(row["ground"]) for row in self.places[kind].values() if name in row["names"])

    def lay(self, one, x, y):
        sx, sy = max(-x, 0), max(-y, 0)
        if sx < one.width and sy < one.height and x < self.image.width and y < self.image.height:
            self.image.alpha_composite(one, (max(x, 0), max(y, 0)), (sx, sy))

    def fill(self, name, x0, y0, x1, y1):
        one = self.open(name)
        for x in range(x0, x1, one.width):
            for y in range(y0, y1, one.height):
                self.lay(one.crop((0, 0, min(one.width, x1 - x), min(one.height, y1 - y))), x, y)

    def lawn(self, x0, y0, x1, y1):
        self.fill("svg-transfer/tiles/layers/grass_base", x0, y0, x1, y1)
        for n, (x, y) in enumerate((x, y) for y in range(y0, y1, 32) for x in range(x0, x1, 32)):
            if n * 7 % 11 < 3 and x + 32 <= x1 and y + 32 <= y1:
                self.lay(self.open(f"svg-transfer/tiles/layers/grass_feature_{'abc'[n * 5 % 3]}"), x, y)

    def gravel(self, x0, y0, x1, y1):
        one = self.open("park-things/round_wide").crop((62, 42, 202, 142))
        turned = [one, one.transpose(Image.FLIP_LEFT_RIGHT), one.transpose(Image.FLIP_TOP_BOTTOM), one.transpose(Image.ROTATE_180)]
        for i, x in enumerate(range(x0, x1, one.width)):
            for j, y in enumerate(range(y0, y1, one.height)):
                self.lay(turned[i % 2 + 2 * (j % 2)].crop((0, 0, min(one.width, x1 - x), min(one.height, y1 - y))), x, y)

    def flat(self, name, x, y):
        a, b = self.ground("pictures", name)
        self.lay(self.open(f"park-things/{name}"), x - a, y - b)

    def shadow(self, name, x, y):
        a, b = self.ground("shadows", f"in_park_{name}")
        self.dark.append((self.open(f"long-shadows/in_park_{name}"), x - a, y - b))

    def stand(self, name, x, y, shadow=None, over=()):
        if shadow != "":
            self.shadow(shadow or name, x, y)
        for k, one in enumerate((name, *over)):
            a, b = self.ground("pictures", one)
            self.things.append((y + k * 0.01, self.open(f"park-things/{one}"), x - a, y - b))

    def today(self, name, x, y):
        kept = ROOT / f"art/illustrated/svg-transfer/props/{name}.png"
        one = Image.open(kept if kept.exists() else next(TODAY[0].glob(f"{name}@1x.png"))).convert("RGBA")
        self.things.append((y, one, x - one.width // 2, y - one.height + 2))

    def her(self, x, y):
        for name, dx, dy in (("stroller/east", 25, 0.1), ("mother/walk_east_1", 0, 0)):
            one = self.open(name)
            self.things.append((y + dy, one, x + dx - one.width // 2, y - one.height + 6))

    def hedge(self, cells, x0, y0, low=False):
        kind = "hedge_low" if low else "hedge"
        for c, r in cells:
            links = sum(bit for bit, at in ((W, (c - 1, r)), (E, (c + 1, r)), (N, (c, r - 1)), (S, (c, r + 1))) if at in cells)
            x, y, piece = x0 + c * 32 + 16, y0 + r * 32 + 16, PIECE[links]
            north = {(c - 1, r - 1), (c, r - 1)} <= cells and (c, r - 2) not in cells and (c + 1, r - 1) not in cells
            shadow = f"{kind}_{piece}" + ("_inner" if links == 12 and north else "")
            self.stand(f"{kind}_{piece}" + (f"_{'abc'[(c + 2 * r) % 3]}" if links in (3, 12) else ""), x, y, shadow)
            if not low and links in POST:
                self.stand("gatepost", x + POST[links][0], y + POST[links][1], "")

    def made(self):
        for one, x, y in self.dark:
            black = Image.new("RGBA", one.size, (0, 0, 0, 255))
            black.putalpha(one.getchannel("A").point([round(v * 0.22) for v in range(256)]))
            self.lay(black, x, y)
        for _y, one, x, y in sorted(self.things, key=lambda t: t[0]):
            self.lay(one, x, y)
        return self.image.convert("RGB")


def garden(art, frame=0):
    """A hedged garden of 27 by 15 tiles on its sidewalk: the larger fountain in the wide round, and the pond."""
    page = Page(art, 27 * 32 + 64, 15 * 32 + 64)
    x0, y0 = 32, 32
    page.fill("ground/sidewalk", 0, 0, page.image.width, page.image.height)
    page.lawn(x0, y0, x0 + 27 * 32, y0 + 15 * 32)
    cells = {(c, r) for c in range(27) for r in range(15) if c in (0, 26) or r in (0, 14)}
    cells -= {(c, r) for c in (7, 8) for r in (0, 14)}
    middle, across = x0 + 8 * 32, y0 + 240
    up = page.open("ground/path_up")
    for y in (y0 + 76, y0 + 480 - 76 - 74):
        page.lay(up.crop((0, 0, up.width, 74)), middle - up.width // 2, y)
    for side, y in (("n", y0), ("s", y0 + 480)):
        page.flat(f"way_in_{side}", middle, y)
    page.flat("round_wide", middle, across)
    for side in "ns":
        page.flat(f"round_wide_{side}", middle, across)
    page.hedge(cells, x0, y0)
    page.stand("fountain_large", middle, across, over=(f"fountain_large_water_{frame % 6}",))
    pond = (x0 + 640, across + 4)
    page.shadow("pond", *pond)
    page.made()
    page.dark = []
    page.flat("pond", *pond)
    for n, name in enumerate("abcdefg"):
        at = (frame + 11 * n) % 34
        if at < 8:
            page.flat(f"pond_ripple_{name}_{at}", *pond)
    for name, (dx, dy) in page.places["reeds"].items():
        page.stand(f"pond_reeds_{name}", pond[0] + dx, pond[1] + dy, "")
    for name, x, y in (("park_lamp", 320, 100), ("park_lamp", 214, 440), ("round_bed", 130, 120), ("long_bed", 390, 440),
                       ("park_oak", 480, 150), ("park_maple", 96, 420), ("park_birch", 70, 260), ("park_birch", 780, 130),
                       ("park_maple", 780, 420)):  # fmt: skip
        page.shadow(name, x0 + x, y0 + y)
    for name, x, y in (("park_lamp", 320, 100), ("park_lamp", 214, 440), ("round_bed", 130, 120), ("long_bed", 390, 440),
                       ("park_oak", 480, 150), ("park_maple", 96, 420), ("park_birch", 70, 260), ("park_birch", 780, 130),
                       ("park_maple", 780, 420)):  # fmt: skip
        page.stand(name, x0 + x, y0 + y, "")
    page.her(middle - 104, across + 30)
    return page.made()


def every(art):
    """Each thing on lawn, and the same on gravel, with today's of the game before them."""
    row, wide = 330, 960
    page = Page(art, wide, 2 * row)
    page.lawn(0, 0, wide, row)
    page.gravel(0, row, wide, 2 * row)
    for top in (0, row):
        y = top + 128
        for name, x in zip(("park_oak", "park_maple", "park_birch", "wood_pine", "wood_beech", "bush"), (54, 142, 214, 286, 364, 432), strict=True):
            page.stand(name, x, y)
        page.stand("park_lamp", 486, y)
        page.stand("park_lamp_lit", 526, y, "park_lamp")
        page.stand("statue", 582, y)
        page.stand("fountain", 664, y - 10, over=("fountain_water_0",))
        page.stand("fountain_large", 774, y - 26, over=("fountain_large_water_0",))
        page.today("fountain", 870, y - 10)
        page.today("statue", 928, y)
        y = top + 210
        for name, x in (("swing", 56), ("slide", 152), ("seesaw", 246), ("sandbox", 334), ("round_bed", 420), ("long_bed", 506)):
            page.stand(name, x, y)
        page.today("swing_frame", 868, y)
        page.today("tree_a", 928, y)
        page.her(576, y + 8)
        page.hedge({(c, r) for c in range(6) for r in range(3) if (r != 1 or c in (0, 5)) and (c, r) not in ((2, 2), (3, 2))}, 640, top + 168)
        page.hedge({(c, 0) for c in range(8)} | {(0, 1), (7, 1)}, 40, top + 246, low=True)
        page.flat("pit", 340, top + 280)
        for name, x in (("a", 390), ("b", 430)):
            page.stand(f"pond_reeds_{name}", x, top + 296)
    return page.made()


def main():
    parser = argparse.ArgumentParser(prog="sheet.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--art", type=Path, default=ROOT / "art/illustrated", help="where the family is installed")
    parser.add_argument("--today", type=Path, required=True, help="where today's drawings are, as pictures")
    options = parser.parse_args()
    TODAY.append(options.today)
    options.out.mkdir(parents=True, exist_ok=True)
    twice = lambda one: one.resize((one.width * 2, one.height * 2), Image.NEAREST)  # noqa: E731
    for name, one in (("garden", garden(options.art, 3)), ("things", every(options.art))):
        one.save(options.out / f"{name}.png", optimize=True)
        twice(one).save(options.out / f"{name}-twice.png", optimize=True)
    moving = [twice(garden(options.art, k).crop((140, 150, 850, 420))) for k in range(66)]
    moving[0].save(options.out / "water-moving.webp", save_all=True, append_images=moving[1:], duration=110, loop=0, quality=72, method=4)


if __name__ == "__main__":
    main()
