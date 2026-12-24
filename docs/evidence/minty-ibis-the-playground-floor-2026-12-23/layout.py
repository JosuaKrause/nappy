"""Puts a whole park together round its playground, a large one and a small one, from the game's own pictures at the game's size.

    uv run python layout.py --play DIR --out DIR

DIR is what `make_play.py`, `make_swing.py` and `make_sandbox.py` render. Where each thing stands is written here, by the rules the
game stands them by: the playground beside a path, her 28 px between any two things that stop her, benches that face what is worth
looking at, trees that hide nothing.
"""

import argparse
import json
import random
import sys
from pathlib import Path

from PIL import Image, ImageChops

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import sheet  # noqa: E402

COATS = ("6b7a8c", "7d6a5b", "8a7d6b", "6e5f6b", "4f5b52", "94806a", "5c6a76")
HEAD = (8, 7)  # the middle of a head on its picture
SIDES = {"n": (0, -1), "s": (0, 1), "w": (-1, 0), "e": (1, 0)}


class Park(sheet.Play):
    def __init__(self, play, wide, high, curb=44):
        super().__init__(play, wide, high)
        self.curb, self.chance = curb, random.Random(5)
        self.heads = {kind: json.loads((sheet.ART / kind / "places.json").read_text())["heads"] for kind in ("park-people", "park-benches")}
        self.fill("ground/sidewalk", 0, 0, wide, high)
        x0, y0, x1, y1 = self.edge = (curb, curb, wide - curb, high - curb)
        self.lawn(*self.edge)
        for side, at in (("n", (x0, y0, x1, y0 + 6)), ("s", (x0, y1 - 6, x1, y1)), ("w", (x0, y0, x0 + 6, y1)), ("e", (x1 - 6, y0, x1, y1))):
            self.strip(self.open(f"ground/lawn_edge_{side}"), *at)

    def paths(self, x, y, place):
        """Four paths from the round place at (x, y) to the edges."""
        x0, y0, x1, y1 = self.edge
        self.strip(self.open("ground/path_up"), x - 20, y0, x + 20, y1)
        self.strip(self.open("ground/path_across"), x0, y - 21, x1, y + 21)
        around = self.open(f"ground/round_{place}")
        self.lay(around, x - around.width // 2, y - around.height // 2)
        for side, (right, down) in SIDES.items():
            one = self.open(f"ground/round_{place}_{side}")
            at = (x + ((around.width - one.width) // 2 + 12) * right, y + ((around.height - one.height) // 2 + 12) * down)
            self.lay(one, at[0] - one.width // 2, at[1] - one.height // 2)
        for side, at in (("n", (x - 20, y0)), ("s", (x - 20, y1 - 8)), ("w", (x0, y - 21)), ("e", (x1 - 8, y - 21))):
            self.lay(self.open(f"ground/mouth_{side}"), *at)

    def put(self, y, one, x, top):
        self.things.append((y, one, x, top))

    def dyed(self, name, coat):
        one = self.open(name)
        made = ImageChops.multiply(one.convert("RGB"), Image.new("RGB", one.size, f"#{coat}"))
        made.putalpha(one.getchannel("A"))
        return made

    def somebody(self, folder, pose, who, ground, x, y, coat, after=()):
        """A figure of coat, trim and head, whose feet are at (x, y)."""
        a, b = ground
        self.put(y, self.dyed(f"{folder}/{pose}_coat", coat), x - a, y - b)
        self.put(y, self.open(f"{folder}/{pose}_trim_{who}"), x - a, y - b)
        right, down = self.heads[folder][pose]
        way = pose.split("_")[1]
        self.put(y, self.open(f"{'park-benches' if way == 'north' and 'child' not in pose else 'park-people'}/head_{way}_{who}_open"),
                 x + right - HEAD[0], y + down - HEAD[1])  # fmt: skip
        for name, (c, d) in after:
            self.put(y, self.open(name), x - c, y - d)

    def dark_of(self, name, x, y, ground):
        self.dark.append((self.open(f"long-shadows/{name}"), x - ground[0], y - ground[1]))

    def bench(self, way, x, y, who="", pose="rests", coat="6b7a8c"):
        self.dark_of(f"bench_{way}" + (f"_{pose}" if who else ""), x, y, (36, 15))
        self.put(y, self.open(f"park-benches/bench_{way}"), x - 25, y - 34)
        if who and way == "south":
            self.somebody("park-people", f"sitter_{way}_{pose}", who, (9, 22), x, y, coat)
        elif who:
            before = [(f"park-benches/bench_{way}_before", (25, 34))]
            self.somebody("park-benches", f"sitter_{way}_{pose}", who, (21, 24), x, y, coat, before)

    def adult(self, way, x, y, who, coat, held="loose"):
        self.dark_of(f"park_stander_{way}_stands_{held}", x, y, (26, 3))
        self.somebody("park-people", f"stander_{way}_stands_{held}", who, (11, 30), x, y, coat)

    def child(self, way, x, y, who, coat, pose="digs_1"):
        """At play, or on foot, which is a canvas of its own."""
        self.dark_of(f"park_child_{way}_{pose.split('_')[0]}", x, y, (18, 4) if pose == "stands" else (16, 5))
        self.somebody("park-people", f"child_{way}_{pose}", who, (8, 17) if pose == "stands" else (15, 12), x, y, coat)

    def bin(self, x, y):
        self.dark_of("bin", x, y, (24, 5))
        self.put(y, self.open("street-fixtures/bin_half"), x - 11, y - 26)

    def fountain(self, x, y):
        self.stand("fountain", x, y, over=("fountain_water_0",))

    def sandbox(self, x, y, children):
        """The box behind the children in it and its front plank before them."""
        shade = self.play / "shadows/sandbox.png"
        self.dark.append((Image.open(shade).convert("RGBA"), x - 45, y - 32))
        self.put(y - 32, self.piece("sandbox"), x - 44, y - 45)
        self.put(y + 32, self.piece("sandbox_front"), x - 44, y - 45)
        for way, right, down, who, coat, pose in children:
            self.child(way, x + right, y + down, who, coat, pose)

    def trees(self, places):
        for name, x, y in places:
            self.stand(name, x, y)


KIDS = (("east", -21, 8, "fair", "94806a", "digs_1"), ("west", 23, 10, "tails", "6b7a8c", "smooths_1"), ("south", 1, -15, "fair", "6e5f6b", "digs_3"))


def playground(park, kind, x, y):
    """The large one, 8 by 6 tiles, its way in from the west."""
    park.strip(park.open("ground/path_across"), x - 28, y + 69, x, y + 111)
    park.floor(kind, x, y, 8, 6)
    park.lay(park.piece("play_mat"), x + 148 - 14, y + 53 - 10)
    park.stand("swing", x + 62, y + 52)
    park.stand("slide", x + 196, y + 52)
    park.stand("seesaw", x + 74, y + 150)
    park.sandbox(x + 204, y + 150, KIDS)
    park.stand("park_lamp", x - 9, y + 60)
    park.bench("west", x + 274, y + 134, "long", "leans", "7d6a5b")
    park.bin(x + 274, y + 108)
    park.bench("north", x + 76, y + 210)
    park.bench("south", x + 130, y - 12, "gray", "crosses", "5c6a76")
    park.adult("west", x + 268, y + 186, "brown", "4f5b52")


def large(play, kind):
    """A park of two by two blocks."""
    park = Park(play, 1000, 1080)
    x, y = 470, 590
    park.paths(x, y, "large")
    playground(park, kind, x + 38, 240)
    park.fountain(x, y)
    park.bench("east", x - 98, y - 44, "curls", "rests", "8a7d6b")
    park.bench("west", x + 98, y + 44)
    park.bin(x + 98, y + 70)
    park.bench("south", x - 160, y - 32)
    park.bench("north", x + 230, y + 34, "brown", "rests", "6e5f6b")
    park.bench("east", x - 34, 300)
    park.bench("west", x + 34, 880, "gray", "rests", "94806a")
    park.bin(x + 34, 906)
    for a, b in ((x - 28, 100), (x + 28, 980), (100, y - 28), (900, y - 28), (x + 78, y - 52), (x - 28, 800)):
        park.stand("park_lamp", a, b)
    park.stand("long_bed", 230, y + 40)
    park.stand("long_bed", 790, y - 36)
    park.stand("round_bed", x - 60, 210)
    park.adult("east", 176, y - 34, "brown", "6b7a8c")
    park.adult("west", 198, y - 34, "gray", "7d6a5b", "cup")
    park.adult("south", 560, 800, "curls", "94806a")
    park.trees(
        [("park_oak", 560, 200), ("park_oak", 640, 178), ("park_birch", 724, 206), ("park_birch", 762, 180), ("park_maple", 868, 260)]
        + [("park_maple", 900, 330), ("park_birch", 880, 430), ("park_oak", 110, 170), ("park_oak", 190, 200), ("park_maple", 100, 270)]
        + [("wood_beech", 250, 160), ("wood_pine", 90, 400), ("wood_pine", 140, 440), ("park_birch", 84, 740), ("park_birch", 120, 780)]
        + [("park_oak", 110, 900), ("park_oak", 200, 960), ("park_maple", 290, 980), ("bush", 150, 990), ("park_maple", 640, 980)]
        + [("park_oak", 720, 960), ("wood_beech", 880, 940), ("wood_beech", 830, 980), ("park_birch", 890, 760), ("bush", 860, 790)]
        + [("park_maple", 900, 700), ("bush", 230, 230)]
    )
    park.walks(x - 6, 372)
    return park.made()


def small(play, kind):
    """A park of one block."""
    park = Park(play, 408, 472)
    x, y = 220, 300
    park.paths(x, y, "middle")
    a, b = x - 38 - 96, 110
    park.strip(park.open("ground/path_across"), a + 96, b + 50, x - 10, b + 92)
    park.floor(kind, a, b, 3, 3)
    park.stand("swing", a + 48, b + 48)
    park.child("east", a + 14, b + 82, "fair", "94806a", "stands")
    park.child("west", a + 84, b + 80, "tails", "6e5f6b", "stands")
    park.stand("statue", x, y)
    park.bench("east", a - 17, b + 52, "long", "rests", "7d6a5b")
    park.bin(a - 17, b + 78)
    park.stand("park_lamp", x - 29, b + 46)
    park.stand("round_bed", x + 58, 150)
    park.bench("west", x + 66, y + 38, "gray", "crosses", "5c6a76")
    park.bench("south", x - 86, y - 32)
    park.stand("park_lamp", x + 28, 400)
    park.trees([("park_oak", 96, 104), ("park_oak", 160, 88), ("park_birch", 330, 110), ("park_birch", 338, 230), ("park_maple", 96, 400),
                ("bush", 136, 412), ("park_maple", 324, 408)])  # fmt: skip
    park.adult("west", x + 34, 226, "curls", "6b7a8c")
    park.walks(x - 4, 180)
    return park.made()


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--play", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    big, little = large(options.play, "tiles"), small(options.play, "poured")

    def save(name, rows, times):
        sheet.sheet(rows, times).save(options.out / f"{name}.webp", lossless=True)

    save("large-park-whole", [[(big, "A large park, rubber tiles")]], 1)
    save("playground-large", [[(big.crop((430, 130, 850, 480)), "Its playground, 8 by 6 tiles")]], 3)
    save("small-park", [[(little, "A small park, poured rubber")]], 2)


if __name__ == "__main__":
    main()
