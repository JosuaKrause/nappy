"""Draws the four blocks round a crossing with blocks that are less deep, beside today's 320 by 320.

    uv run python less_deep.py --today DIR [--out DIR] [--only NAME ...]

Run from the repository root. `--today` holds the game's drawings of today as `tools/svg-preview.sh --scale 1` writes them
(the README has the command). Every part, and the 320 deep town, is that of `sandy-penguin-the-ground-2026-12-19`, run from
there and changed in nothing. Here a block's rows of tiles are fewer, the houses are the ones that fit, and what stands
along a street running up moves together by the same share. No picture is ever scaled.
"""

import argparse
import itertools
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.dont_write_bytecode = True
FOLDER = Path(__file__).resolve().parent
GROUND = FOLDER.parent / "sandy-penguin-the-ground-2026-12-19"
sys.path.insert(0, str(GROUND))

import lay  # noqa: E402
import sheets  # noqa: E402
import town  # noqa: E402
from town import BAY, EAST, SOUTH, TILE, WEST, first, fronts, furniture, kit  # noqa: E402

TODAY = 320
ALLEY_MIDDLE = {320: 412, 256: 372}  # where somebody walks in the alley between two rows of houses


class Rows(lay.Band):
    """The streets running across, with blocks `deep` pixels between them: rows of 32, and a last one of what is left."""

    def __init__(self, deep):
        rows = [TILE] * (deep // TILE) + ([deep % TILE] if deep % TILE else [])
        super().__init__(lay.ACROSS, len(rows))
        self.lines = [0, *itertools.accumulate([*itertools.chain(*lay.ACROSS), *rows])]
        self.period, self.deep = self.lines[-1], deep


class Ground(lay.Ground):
    """The ground of `lay.py` with blocks `deep` pixels from north to south. A length of 32 that does not fit is cut."""

    def __init__(self, pieces, deep, **more):
        super().__init__(pieces, **more)
        self.ACROSS, self.deep = Rows(deep), deep

    @staticmethod
    def within(put, y0, y1):
        """`put` that leaves out what is under or over two rows of the city."""

        def cut(picture, x, y):
            top, end = max(y0 - y, 0), min(y1 - y, picture.height)
            if top < end:
                put(picture.crop((0, top, picture.width, end)), x, y + top)

        return cut

    def along(self, put, a, b, up):
        if not up:
            super().along(put, a, b, up)
            return
        bands, begins = self.UP, self.UP.begins(a)
        north, walk, road, long = self.corner(a, b)[1], bands.walk, bands.wide, self.deep
        inside, main, dyed = self.within(put, north, north + long), a in self.main, ("up", a, b) in self.route
        kind, line = ("curb_main", "line_main") if main else ("curb", "line_up")

        def at(over, far, name, curb=False):
            made = self.curb(name) if curb and dyed else self.picture(name)
            inside(made, begins + over, north + far)

        def spot(over, far, name):
            """A thing here or there, moved up where it would reach over the block's end."""
            at(over, min(far, long - self.picture(name).height), name)

        lengths = range(-(-long // TILE))
        for k in lengths:
            far, two, four = k * TILE, "ab"[k % 2], "abcd"[k % 4]
            at(walk - lay.SIDE, far, f"{kind}_e_{two}", True)
            at(walk + road, far, f"{kind}_w_{two}", True)
            at(walk, far, f"gutter_w_{four}")
            at(walk + road - lay.SIDE, far, f"gutter_e_{four}")
        if self.sparse:
            self.here_and_there(spot, random.Random(f"street {a} {b} {up}"), bands, long, up)
        for k in lengths:
            at(walk + (road - lay.LINE) // 2, k * TILE, f"{line}_{'ab'[k % 2]}")
        if self.stops:
            at(walk, long - TILE, "stop_south")
            at(walk + road // 2, 0, "stop_north")

    def mouths(self, put, x, y, lot):
        _floor, column, row, wide, high = lot
        for meets, side, dx, dy in (
            (row == 0, "n", 0, 0),
            (row + high == self.ACROSS.block, "s", 0, min(high * TILE, self.deep) - lay.THRESHOLD),
            (column == 0, "w", 0, 0),
            (column + wide == lay.BLOCK, "e", wide * TILE - lay.THRESHOLD, 0),
        ):
            if meets:
                put(self.picture(f"alley_mouth_{side}"), x + dx, y + dy)

    def passage(self, put, x, y, wide, high):
        north = y - (y - self.ACROSS.across) % self.ACROSS.period
        super().passage(self.within(put, north, north + self.deep), x, y, wide, high)

    def park(self, put, a, b):
        """The round place is the same picture, which has the camera's tilt in it; the lawn round it is less deep."""
        (x, y), long, deep = self.corner(a, b), lay.BLOCK * TILE, self.deep
        inside, middle = self.within(put, y, y + deep), deep // 2
        for far in range(0, long, 2 * TILE):
            inside(self.picture("lawn_edge_n"), x + far, y)
            inside(self.picture("lawn_edge_s"), x + far, y + deep - TILE)
        for far in range(0, deep, 2 * TILE):
            inside(self.picture("lawn_edge_w"), x, y + far)
            inside(self.picture("lawn_edge_e"), x + long - TILE, y + far)
        rest = middle - 3 * TILE  # of the path, over the round place's picture and under it
        for far in (0, deep - rest):
            put(self.picture("path_up").crop((0, 0, 2 * TILE, rest)), x + 4 * TILE, y + far)
        for far in (0, 8 * TILE):
            put(self.picture("path_across").crop((0, 0, 2 * TILE, 2 * TILE)), x + far, y + middle - TILE)
        for side, dx, dy in (
            ("n", 4 * TILE, 0), ("s", 4 * TILE, deep - TILE), ("w", 0, middle - TILE), ("e", 9 * TILE, middle - TILE),
        ):  # fmt: skip
            put(self.picture(f"mouth_{side}"), x + dx, y + dy)
        put(self.picture("clearing"), x + 2 * TILE, y + middle - 3 * TILE)


class View(town.View):
    """The view of `town.py`, that keeps the ways into a block free by the block's own depth."""

    def opens(self, block, lot):
        """`lot` in pixels from its block's corner, as (x0, y0, x1, y1)."""
        (x, y), (x0, y0, x1, y1) = self.ground.corner(*block), lot
        side, front, wide, deep = self.ground.UP.walk, self.ground.ACROSS.walk, lay.BLOCK * TILE, self.ground.deep
        for meets, way in (
            (y0 == 0, (x0, -front, x1, 0)),
            (y1 == deep, (x0, deep, x1, deep + front)),
            (x0 == 0, (-side, y0, 0, y1)),
            (x1 == wide, (wide, y0, wide + side, y1)),
        ):
            if meets:
                self.ways.append((x + way[0], y + way[1], x + way[2], y + way[3]))


class Town(town.Town):
    """The four blocks, `deep` pixels from north to south. `low` gives her home one floor and a whole roof."""

    def __init__(self, parts, renders, deep, low=False):
        self.parts, self.main, self.deep, self.low = parts, False, deep, low
        self.north, self.foot = -deep, SOUTH + deep
        rows = -(-deep // TILE)
        # Her steps end where the block ends, which at 208 is no whole row, so `view` lays them.
        lots = {(-1, -1): [("alley", 2, 0, 2, rows)], (0, 0): [("grass", 0, 0, 10, rows)]}
        if deep == 256:
            lots[(-1, 0)] = [("alley", 4, 3, 6, 2)]
        self.ground = Ground(renders, deep, lots=lots, parks=[(0, 0)])

    def view(self, corner, size):
        made = View(self.ground, corner, size, self.parts.things)
        kit.lay(
            made.scene,
            first.larger(self.ground.picture("her_steps"), town.ZOOM),
            tuple(v * town.ZOOM for v in made.at(EAST + 4 * TILE, -64)),
        )
        self.build(made)
        self.furnish(made)
        self.plant(made)
        self.fill(made)
        return made

    def up(self, y):
        """Where a place beside the northern blocks of today's 320 is beside these."""
        return round(y * self.deep / TODAY)

    def down(self, y):
        """The same beside the southern ones."""
        return SOUTH + round((y - SOUTH) * self.deep / TODAY)

    def build(self, view):
        parts, House, deep, foot = self.parts, fronts.House, self.deep, self.foot
        middle, ways = deep // 2, [((-1, -1), (64, 0, 128, deep)), ((0, -1), (128, deep - 64, 192, deep))]
        ways += [((0, 0), (128, 0, 192, deep)), ((0, 0), (0, middle - TILE, 320, middle + TILE))]
        two_rows = deep == 256
        if two_rows:
            ways.append(((-1, 0), (128, 96, 320, 160)))
        for block, lot in ways:
            view.opens(block, lot)
        behind = [(-192, SOUTH, 0, SOUTH + 96), (-192, SOUTH + 160, 0, foot)] if two_rows else [(-192, SOUTH, 0, foot)]
        view.shade(
            (WEST, self.north, -256, 0), (-192, self.north, 0, 0), (EAST, self.north, 608, -64),
            (WEST, SOUTH, -192, foot), *behind,
            but=town.HER_FRONT,
        )  # fmt: skip
        # The row house, the alley and the bread shop.
        floors = 3 if deep == 256 else 2
        narrow = House(parts.fronts, 1, floors, "umber").row("door_green").row("dark_cat", 1)
        if floors == 3:
            narrow.row("lit_books", 2)
        bread = House(parts.fronts, 3, 2, "straw").row("shop_bread - lit_kitchen").row("lit_lamp dark_plant dark_drawn", 1)
        over = [("water_tower", 66, 114), ("stair_house", 138, 92)] if deep == 256 else [("stair_house", 138, 68), ("chimney", 48, 54)]
        view.houses(
            parts, 0, (narrow, WEST, 0, deep, [("chimney_small", 32, 48)]), (bread, -192, 0, deep, over)
        )  # fmt: skip
        # Her home.
        hers = House(parts.fronts, 5, 1 if self.low else 2, "clay")
        hers.row("lit_lamp dark_plant her_door_shut dark_drawn dark_flowers")
        if not self.low:
            hers.row("dark_plant lit_kitchen dark_drawn dark_flowers lit_lamp", 1)
        flat = deep - 64 - hers.high < 64
        view.houses(parts, 0, (hers, EAST, 64, deep, [] if flat else [("chimney", 60, 48), ("skylight_long", 220, 40)]))
        for name, x in (("her_garden_west", EAST), ("her_garden_east", EAST + 3 * BAY)):
            view.stand(parts.fronts.part(name), (x, 0), parts.fronts.table[name]["foot"])
        view.cast(parts.fronts.table["shadow"], EAST, 0, town.HER_FRONT)
        # The corner house and the grocer, and behind that the second row where there is room for one.
        corner = House(parts.fronts, 2, 2, "dust").row("door_blue dark_cat").row("dark_plant lit_blind", 1)
        shop = House(parts.fronts, 3, 1, "wheat").row("shop_grocer - door_black")
        if two_rows:
            top, lot, things = [("skylight_long", 64, 40), ("air_handler", 76, 104)], 96, []
        else:
            top, lot, things = [("skylight_long", 64, 46)], deep, [("water_tower", 58, 122), ("condenser", 140, 60), ("skylight_small", 140, 114)]
        view.houses(parts, foot, (corner, WEST, 0, deep, top), (shop, -192, 0, lot, things))
        if two_rows:
            court = House(parts.fronts, 3, 1, "sand").row("dark_flowers door_green lit_lamp")
            view.houses(parts, SOUTH + 96, (court, -192, 0, 96, []))

    def furnish(self, view):
        """What `town.py` stands on the sidewalks, at the same places of a street running across and at the same share of
        the way along one running up."""
        up, down, over, under = self.up, self.down, self.north, self.foot
        north, south, east, west = 57, 184, 224, 64
        view.tree("street_acacia", 590, north).tree("street_birch", -150, south).tree("street_linden", 362, south)
        view.tree("street_acacia", east, up(-226)).tree("street_birch", west, down(352))
        view.put("street_lamp_south", -264, 64).put("street_lamp_north", -62, 177).put("street_lamp_north", 560, 177)
        view.put("street_lamp_west", 217, up(-90)).put("street_lamp_east", 71, down(486))
        curbside = town.curbside
        line, bench = curbside.Bench.at_curb, type("Table", (), {"parts": self.parts.things})
        view.put("mailbox_south", 312, line(bench, "mailbox_south", 168, "north"))
        x, y = 510, line(bench, "post", 72, "south") - curbside.NEARER * curbside.DOWN
        view.put("hydrant_south", x, y)
        for side in (-curbside.POSTS, curbside.POSTS):
            view.put("post", x + side, y + curbside.NEARER * curbside.DOWN)
        view.put("bin", 66, down(268)).put("bin", 222, up(-56))
        view.tree("street_birch", -130, over - 56).tree("street_linden", 500, over - 56)
        view.tree("street_linden", -104, under + 57).tree("street_acacia", 372, under + 57)
        view.tree("street_acacia", WEST - 64, up(-170)).tree("street_linden", WEST - 64, down(400))
        view.tree("street_linden", 672, up(-230))
        view.tree("street_birch", 672, SOUTH + self.deep // 2 - TILE - 6)  # north of the park's way in, south of it is no room
        view.put("street_lamp_south", -230, under + 64).put("street_lamp_north", 330, over - 63)
        view.put("street_lamp_west", WEST - 71, up(-34)).put("street_lamp_east", 679, up(-110))

    def plant(self, view):
        """The park's things, every one whole. The hedge has as many rows of 24 as fit, its ways in at the paths."""
        deep = self.deep
        rows = (deep - 4) // 24
        rows -= rows % 2  # so that its gap of two rows is in the middle, at the path
        gaps = [(c, r) for c in (4, 5) for r in (0, rows - 1)] + [(c, r) for c in (0, 9) for r in (rows // 2 - 1, rows // 2)]
        furniture.ring(view, EAST, SOUTH + (deep - 24 * rows) // 2, 10, rows, gaps)
        middle, last = deep // 2, deep - 320
        places = [
            ("round_bed", 160, middle), ("bench_south", 104, middle - 58), ("bench_south", 212, middle - 58),
            ("park_lamp", 134, middle - 58), ("park_lamp", 134, 262 + last), ("park_oak", 62, middle - 34),
            ("park_birch", 262, middle - 34), ("park_maple", 52, 266 + last), ("park_oak", 250, 268 + last),
            ("long_bed", 94, 258 + last),
        ]  # fmt: skip
        if deep == 208:
            places = [one for one in places if one[0] != "long_bed" and one != ("park_lamp", 134, 150)]
            places.append(("park_lamp", 134, 172))  # off the round place
        for name, x, y in places:
            view.put(name, EAST + x, SOUTH + y)

    def fill(self, view):
        """The vehicles and the people of `town.py`."""
        up, down = self.up, self.down
        view.parks("van", "west", 0, -48)
        if self.deep == 256:  # beside the park there are 96 pixels between its way in and the corner; the van is 114 long
            view.parks("van", "north", 0, 474)
        view.parks("mail_truck", "south", 0, up(-190) + (24 if self.deep == 208 else 0))  # and so off the corner
        view.drives("taxi", "east", 0, -200)
        view.drives("car", "west", 0, 420, town.BROWN)
        view.drives("car", "north", 0, down(330), town.GREY)
        view.drives("car", "south", 0, up(-84), town.GREEN)
        view.drives("car", "north", -600, down(330), town.BROWN)
        view.drives("car", "south", 610, up(-90), town.GREY)
        view.drives("car", "west", self.foot + 10, 470, town.GREEN)
        people = [
            (150, 34, "east", 1, 1), (-36, 210, "west", 5, 2), (34, 300 if self.deep == TODAY else down(300), "south", 2, 3),
            (256, up(-170), "north", 1, 0), (470, 212, "east", 3, 4), (-352, up(-60), "north", 2, 1),
            (-352, down(300), "south", 5, 4), (430, self.north - 36, "west", 3, 2), (-40, self.north - 30, "east", 1, 3),
            (-170, self.foot + 40, "west", 5, 1), (300, self.foot + 44, "east", 3, 0), (648, up(-20), "north", 4, 3),
            (650, down(270), "south", 1, 2), (-224, up(-150), "south", 2, 0), (EAST + 108, SOUTH + self.deep // 2 + 16, "east", 5, 1),
            (EAST + 164, self.foot - 16, "north", 2, 2),
        ]  # fmt: skip
        if self.deep in ALLEY_MIDDLE:
            people.append((-90, ALLEY_MIDDLE[self.deep], "east", 1, 0))
        for x, y, way, frame, coat in people:
            view.walks(x, y, way, frame, town.COATS[coat])


def made(parts, deep, **more):
    """The town with blocks of a depth: today's from the ground's folder."""
    renders = GROUND / "renders"
    return town.Town(parts, renders) if deep == TODAY else Town(parts, renders, deep, **more)


def blocks(parts, deep):
    """The four blocks as `four-blocks.webp` of the ground's folder shows them, as large as on the screen."""
    view = made(parts, deep).view((-456, -deep - 112), (1200, 2 * deep + 464))
    view.her(364, 44)
    return view.drawn()


def alone(parts, out):
    for deep in (256, 208):
        sheets.keep(blocks(parts, deep), out / f"four-blocks-{deep}.webp")


WORDS = {
    320: ("320 deep: today's plan", "Everything fits.", "Her home has three floors, steps, garden and roof."),
    256: (
        "256 deep, 8 tiles",
        "Her home loses its top floor. The two rows keep their alley, but each has",
        "only a strip of roof of 32 with nothing on it. The park loses two lamps and a bin.",
    ),
    208: (
        "208 deep, as deep as the camera shows 320",
        "Her home loses its top floor and nearly all of its roof, the row house its top floor.",
        "The second row and its alley are gone. The park loses two lamps, a bin and a flower bed.",
    ),
}


def beside(parts, out):
    """The three depths side by side in the game's own pixels, half as large as on the screen, their crossings in one row."""
    cut, gap, paper = (40, 1140), 28, kit.PAPER
    drawn = {}
    for deep in (320, 256, 208):
        whole = blocks(parts, deep)
        whole = whole.resize((whole.width // town.ZOOM, whole.height // town.ZOOM), Image.Resampling.NEAREST)
        drawn[deep] = whole.crop((cut[0], 0, cut[1], whole.height)).convert("RGB")
    wide, high = cut[1] - cut[0], drawn[320].height
    page = Image.new("RGB", (3 * wide + 4 * gap, high + 170), paper)
    pen = ImageDraw.Draw(page)
    for k, (deep, picture) in enumerate(drawn.items()):
        x = gap + k * (wide + gap)
        page.paste(picture, (x, gap + (high - picture.height) // 2))
        for line, words in enumerate(WORDS[deep]):
            kit.writer(32 if line == 0 else 27)(pen, (x + 2, high + gap + 28 + 40 * line), words, "lm")
    sheets.keep(page, out / "side-by-side.webp")


def screens(parts, out):
    """`screen-lower.png` of the ground's folder with less deep blocks: she walks on the lower sidewalk."""
    x, y = -250, 204
    for deep in (256, 208):
        view = made(parts, deep).view((x + sheets.AHEAD - 320, y - 180), sheets.SCREEN)
        view.her(x, y)
        kit.keep(view.drawn().convert("RGB"), out / f"screen-lower-{deep}.png")


def home(parts, out):
    """Her home at each depth, and the other form it could take at 208."""
    row = []
    for deep, low, words in (
        (320, False, "320: three floors, garden, roof of 64"),
        (256, False, "256: two floors, garden, roof of 64"),
        (208, False, "208: two floors, garden, a strip of 16"),
        (208, True, "208, other way: one floor, roof of 80"),
    ):
        view = made(parts, deep, **({"low": low} if deep != TODAY else {})).view((264, -deep - 40), (368, deep + 112))
        view.her(364, 44)
        row.append((view.drawn(), words))
    first.page([row[:2], row[2:]], out / "her-home.png")


PAGES = {"beside": beside, "alone": alone, "screens": screens, "home": home}


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--today", type=Path, required=True, help="the game's drawings as svg-preview.sh writes them")
    parser.add_argument("--out", type=Path, default=FOLDER, help="the folder the pictures go to")
    parser.add_argument("--only", nargs="*", choices=PAGES, help="these pages alone")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    parts = town.Parts(options.today, GROUND / "renders")
    for name, build in PAGES.items():
        if options.only is None or name in options.only:
            build(parts, options.out)


if __name__ == "__main__":
    main()
