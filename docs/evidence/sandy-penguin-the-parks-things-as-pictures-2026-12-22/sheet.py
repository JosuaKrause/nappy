"""Puts the installed pictures of a park's things together: a garden with the hedge, the larger fountain and the pond, every
thing on lawn and on gravel, the water moving, and the hedge round a park of four blocks on the tiles the game's city lays there
(`four-blocks.json`, printed by `tests/probes/park_rim_tiles.gd`).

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


class Page:
    """A stretch of ground with shadows on it and things over them, sorted by their feet."""

    def __init__(self, art, wide, high):
        self.art, self.image = art, Image.new("RGBA", (wide, high))
        self.places = json.loads((art / "park-things/places.json").read_text())
        self.dark, self.things = [], []
        self.hedges = {(one["low"], one["links"], one["long"], name[-1] if one["links"] in (W | E, N | S) else ""): (name, one.get("post"))
                       for name, one in self.places["hedges"].items()}  # fmt: skip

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

    def way_in(self, side, x, y, gap):
        """The gravel of a gap `gap` px long, whose western or northern post is at (x, y) on the sidewalk's edge."""
        upright = side in "ns"
        along = lambda far: (x + far, y) if upright else (x, y + far)  # noqa: E731
        middle = self.open(f"park-things/way_in_{side}_middle")
        px, py = self.ground("pictures", f"way_in_{side}_middle")
        long = middle.width if upright else middle.height
        end = self.open(f"park-things/way_in_{side}_first").size[0 if upright else 1]
        for far in range(end, gap - end, long):
            short = min(long, gap - end - far)
            left, top = along(far)
            self.lay(middle.crop((0, 0, short, middle.height) if upright else (0, 0, middle.width, short)), left - px, top - py)
        for part, far in (("first", 0), ("last", gap), ("path", gap // 2)):
            self.flat(f"way_in_{side}_{part}", *along(far))

    def hedge(self, cells, x0, y0, low=False, columns=(32,) * 40, rows=(32,) * 40):
        """The hedge on the tiles `cells`; `columns` and `rows` are how wide and how high the tiles are."""
        for c, r in cells:
            links = sum(bit for bit, at in ((W, (c - 1, r)), (E, (c + 1, r)), (N, (c, r - 1)), (S, (c, r + 1))) if at in cells)
            x, y = x0 + sum(columns[:c]) + columns[c] // 2, y0 + sum(rows[:r]) + rows[r] // 2
            straight, long = links in (W | E, N | S), rows[r] if links in (N, S, N | S) else columns[c]
            name, post = self.hedges[low, links, long, "abc"[(c + 2 * r) % 3] if straight else ""]
            north = {(c - 1, r - 1), (c, r - 1)} <= cells and (c, r - 2) not in cells and (c + 1, r - 1) not in cells
            self.stand(name, x, y, (name[:-2] if straight else name) + ("_inner" if links == N | S and north else ""))
            if post:
                self.stand("gatepost", x + post[0], y + post[1], "")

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
        page.way_in(side, middle - 32, y, 64)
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
    times = page.places["times"]
    for n, name in enumerate("abcdefg"):
        at = (frame + times["breath_step"] * n) % times["breath_every"]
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


def four_blocks(art):
    """The hedge round a park of four blocks, on the tiles a generated city has there, with a way in of another width on each side."""
    tiles = json.loads((Path(__file__).resolve().parent / "four-blocks.json").read_text())
    columns, rows = tiles["columns"], tiles["rows"]
    wide, high, edge = sum(columns), sum(rows), 48
    page = Page(art, wide + 2 * edge, high + 2 * edge)
    page.fill("ground/sidewalk", 0, 0, page.image.width, page.image.height)
    page.lawn(edge, edge, edge + wide, edge + high)
    last_c, last_r = len(columns) - 1, len(rows) - 1
    cells = {(c, r) for c in range(last_c + 1) for r in range(last_r + 1) if c in (0, last_c) or r in (0, last_r)}
    for side, tiles_open in tiles["ways_in"].items():
        first, sizes = tiles_open[0], columns if side in "ns" else rows
        cells -= {{"n": (k, 0), "s": (k, last_r), "w": (0, k), "e": (last_c, k)}[side] for k in tiles_open}
        far, gap = edge + sum(sizes[:first]), sum(sizes[k] for k in tiles_open)
        at = {"n": (far, edge), "s": (far, edge + high), "w": (edge, far), "e": (edge + wide, far)}[side]
        page.way_in(side, *at, gap)
        path, middle = page.open(f"ground/path_{'up' if side in 'ns' else 'across'}"), far + gap // 2
        short = path.crop((0, 0, path.width, 90) if side in "ns" else (0, 0, 90, path.height))
        x, y = {"n": (middle - path.width // 2, edge + 76), "s": (middle - path.width // 2, edge + high - 76 - 90),
                "w": (edge + 76, middle - path.height // 2), "e": (edge + wide - 76 - 90, middle - path.height // 2)}[side]  # fmt: skip
        page.lay(short, x, y)
    page.hedge(cells, edge, edge, columns=columns, rows=rows)
    page.her(edge + 150, edge + 110)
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
    for name, one in (("garden", garden(options.art, 3)), ("things", every(options.art)),
                      ("four-blocks", four_blocks(options.art))):
        one.save(options.out / f"{name}.png", optimize=True)
        twice(one).save(options.out / f"{name}-twice.png", optimize=True)
    moving = [twice(garden(options.art, k).crop((140, 150, 850, 420))) for k in range(66)]
    still = round(json.loads((options.art / "park-things/places.json").read_text())["times"]["picture_seconds"] * 1000)
    moving[0].save(options.out / "water-moving.webp", save_all=True, append_images=moving[1:], duration=still, loop=0, quality=72, method=4)


if __name__ == "__main__":
    main()
