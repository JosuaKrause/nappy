"""Draws her home with a roof of 64 to 160 pixels, and the four blocks round a crossing at 10 tiles by 12.

    uv run python deeper.py --today DIR [--out DIR] [--only NAME ...]

Run from the repository root. `--today` holds the game's drawings of today as `tools/svg-preview.sh --scale 1` writes
them (the README has the command). Every part is that of `sandy-penguin-the-ground-2026-12-19` and the folders its
`town.py` names, and the ground of a block of any depth is that of `curly-marmot-blocks-less-deep-2026-12-21`; both are
run from there and changed in nothing. No picture is ever scaled.
"""

import argparse
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.dont_write_bytecode = True
FOLDER = Path(__file__).resolve().parent
sys.path.insert(0, str(FOLDER.parent / "curly-marmot-blocks-less-deep-2026-12-21"))

import less_deep  # noqa: E402
from less_deep import GROUND, sheets, town  # noqa: E402
from town import BAY, EAST, SOUTH, TILE, WEST, fronts, kit  # noqa: E402

ROW_M, CAP_ROWS = 25 * 0.6428, 7.04  # rows a metre of ground takes, and rows of a roof that are its raised far edge


def metres(roof):
    """How deep the house under a roof of so many rows is, from the outside of one wall to that of the other: the model
    of the far edge (`roof.py` of `quiet-gecko-roofs-and-water-tower-2026-12-19`) stands 7 rows higher than the wall's
    head."""
    return (roof - CAP_ROWS) / ROW_M


class Town(less_deep.Town):
    """The four blocks round a crossing, `deep` pixels from north to south. `over` is how far her roof goes on past her
    lot, over the sidewalk behind it."""

    def __init__(self, parts, renders, deep, over=0):
        super().__init__(parts, renders, deep)
        self.over = over

    def her_home(self, view):
        parts, deep = self.parts, self.deep
        hers = fronts.House(parts.fronts, 5, 3, "clay").row("lit_lamp dark_plant her_door_shut dark_drawn dark_flowers")
        hers.row("dark_plant lit_kitchen dark_drawn dark_flowers lit_lamp", 1)
        hers.row("lit_books dark_cat dark_plant lit_blind dark_drawn", 2)
        roof = deep - 64 - hers.high
        things = [("chimney", 60, 48), ("skylight_long", 220, 40)]
        if roof >= 128:  # the chimney stays at the front, the skylight over the stairs goes to the middle
            things = [("chimney", 60, 60), ("skylight_long", 220, roof // 2 + 14)]
        view.houses(parts, 0, (hers, EAST, 64, deep + self.over, [(n, x, y + self.over) for n, x, y in things]))
        for name, x in (("her_garden_west", EAST), ("her_garden_east", EAST + 3 * BAY)):
            view.stand(parts.fronts.part(name), (x, 0), parts.fronts.table[name]["foot"])
        view.cast(parts.fronts.table["shadow"], EAST, 0, town.HER_FRONT)


class Alone(Town):
    """Her home alone on its block, with somebody walking as near behind it as the wall lets her."""

    def build(self, view):
        view.opens((0, -1), (128, self.deep - 64, 192, self.deep))
        view.shade((EAST, self.north, 608, -64), but=town.HER_FRONT)
        self.her_home(view)

    def furnish(self, view):
        view.tree("street_acacia", 590, 57)

    def plant(self, view):
        pass

    def fill(self, view):
        view.her(EAST + 190, self.north - 14)  # `Tuning.PLAYER_BODY_RADIUS`


OVER = 16  # how far a roof goes over the sidewalk behind it, the player's pick


class Laid(Town):
    """The four blocks round the crossing south-west of her home as the generator lays them in the city 5423 on blocks
    of 10 by 12 tiles with a least of 4 rows (`generator/four-blocks.txt`): each lot is one house, with as many floors
    as the game rolls and at least three rows of roof. A roof goes over the sidewalk behind it, and over no alley."""

    def __init__(self, parts, renders):
        super().__init__(parts, renders, 384, over=OVER)
        lots = {(-1, -1): [("alley", 0, 4, 10, 2)], (-1, 0): [("square", 0, 8, 4, 4)]}
        self.ground = less_deep.Ground(renders, 384, lots=lots)

    def build(self, view):
        parts, House, foot = self.parts, fronts.House, self.foot
        view.opens((-1, -1), (0, 128, 320, 192))
        view.opens((0, -1), (128, 320, 192, 384))
        view.shade(
            (WEST, -384, 0, -256), (WEST, -192, 0, 0), (EAST, -384, 608, -64), (WEST, SOUTH, 0, SOUTH + 256),
            (-192, SOUTH + 256, 0, foot), (EAST, SOUTH, 608, foot),
            but=town.HER_FRONT,
        )  # fmt: skip

        def stands(line, x, deep, over, house, things):
            view.houses(parts, line, (house, x, 0, deep + over, [(name, at, y + over) for name, at, y in things]))

        # North-west: two rows of houses with an alley between them, 4 rows deep and 6.
        behind = House(parts.fronts, 5, 1, "sand").row("dark_flowers door_green lit_lamp dark_cat dark_drawn")
        stands(-256, WEST, 128, OVER, behind, [])
        row = House(parts.fronts, 5, 1, "straw").row("lit_books dark_plant door_black dark_flowers lit_kitchen")
        stands(0, WEST, 192, 0, row, [("chimney_small", 52, 56), ("stair_house", 258, 104), ("skylight_long", 150, 84)])
        self.her_home(view)
        # South-west: a plaza in the corner of a shops' block.
        shops = House(parts.fronts, 5, 2, "wheat").row("shop_bread - - - -")
        shops.row("dark_plant lit_blind dark_drawn dark_cat lit_lamp", 1)
        things = [("air_handler", 76, 84), ("condenser", 160, 60), ("skylight_long", 250, 78)]
        stands(SOUTH + 256, WEST, 256, OVER, shops, things)
        beside = House(parts.fronts, 3, 1, "dust").row("shop_grocer - door_green")
        stands(foot, -192, 128, 0, beside, [])
        # South-east: one house as deep as its block.
        whole = House(parts.fronts, 5, 2, "umber").row("dark_cat lit_kitchen door_blue dark_plant dark_drawn")
        whole.row("lit_books dark_drawn dark_flowers lit_lamp dark_cat", 1)
        things = [("water_tower", 72, 150), ("stair_house", 236, 112), ("skylight_long", 236, 196)]
        things.append(("chimney", 60, 226))
        stands(foot, EAST, 384, OVER, whole, things)

    def furnish(self, view):
        """Places picked by hand, as in `town.py`: no rule of the city has them yet."""
        foot, line, curb = self.foot, town.curbside.Bench.at_curb, town.curbside
        bench = type("Table", (), {"parts": self.parts.things})
        view.tree("street_acacia", 590, 57).tree("street_birch", -150, 184).tree("street_linden", 330, 184)
        view.tree("street_acacia", 224, -120).tree("street_birch", 64, 420).tree("street_linden", 224, 560)
        view.put("street_lamp_south", -264, 64).put("street_lamp_north", -62, 177).put("street_lamp_north", 560, 177)
        view.put("street_lamp_west", 217, -60).put("street_lamp_east", 71, 540)
        view.put("mailbox_south", 312, line(bench, "mailbox_south", 168, "north"))
        x, y = 510, line(bench, "post", 72, "south") - curb.NEARER * curb.DOWN
        view.put("hydrant_south", x, y)
        for side in (-curb.POSTS, curb.POSTS):
            view.put("post", x + side, y + curb.NEARER * curb.DOWN)
        view.put("bin", 66, 270).put("bin", 222, -30)
        view.tree("street_birch", -130, -440).tree("street_linden", 500, -440)
        view.tree("street_linden", -100, foot + 57).tree("street_acacia", 372, foot + 57)
        view.tree("street_acacia", WEST - 64, -70).tree("street_linden", WEST - 64, 400)
        view.tree("street_linden", 672, -230).tree("street_birch", 672, 480)
        view.put("street_lamp_south", -230, foot + 64).put("street_lamp_north", 330, -447)
        view.put("street_lamp_west", WEST - 71, -20).put("street_lamp_east", 679, -110)

    def plant(self, view):
        view.put("round_bed", WEST + 64, SOUTH + 354)

    def fill(self, view):
        view.parks("van", "west", 0, -60)
        view.parks("mail_truck", "south", 0, -60)
        view.drives("taxi", "east", 0, -200)
        view.drives("car", "west", 0, 420, town.BROWN)
        view.drives("car", "north", 0, 400, town.GREY)
        view.drives("car", "south", 0, -90, town.GREEN)
        view.drives("car", "north", -600, 400, town.BROWN)
        view.drives("car", "south", 610, -110, town.GREY)
        for x, y, way, frame, coat in (
            (150, 34, "east", 1, 1), (-36, SOUTH - 14, "west", 5, 2), (34, 330, "south", 2, 3),
            (256, -200, "north", 1, 0), (520, 212, "east", 3, 4), (-120, -218, "east", 1, 0),
            (-352, -150, "north", 2, 1), (-352, 330, "south", 5, 4), (430, -398, "west", 3, 2),
            (-60, -398, "east", 1, 3), (-170, self.foot + 40, "west", 5, 1),
            (300, self.foot + 44, "east", 3, 0), (648, -20, "north", 4, 3), (650, 300, "south", 1, 2),
            (WEST + 30, SOUTH + 366, "east", 5, 1),
        ):  # fmt: skip
            view.walks(x, y, way, frame, town.COATS[coat])


def sheet(rows, path):
    """Pictures in rows, each with its words under it, the first line larger. Those of a row stand on one line."""
    gap, line = 24, 34
    high = [max(p.height for p, _w in row) + line * max(len(w) for _p, w in row) + 18 for row in rows]
    wide = max(sum(p.width + gap for p, _w in row) for row in rows) + gap
    made = Image.new("RGB", (wide, sum(high) + gap * (len(rows) + 1)), kit.PAPER)
    pen, y = ImageDraw.Draw(made), gap
    for row, tall in zip(rows, high, strict=True):
        x, base = gap, y + max(p.height for p, _w in row)
        for picture, words in row:
            made.paste(picture.convert("RGB"), (x, base - picture.height))
            for k, text in enumerate(words):
                kit.writer(28 if k == 0 else 23)(pen, (x + 2, base + 24 + line * k), text, "lm")
            x += picture.width + gap
        y += tall + gap
    kit.keep(made, path)


def home(parts, out):
    row = []
    for letter, roof, over, holds in (
        ("A", 64, 0, "One room and no hallway."),
        ("B", 96, 0, "A room and a hallway."),
        ("C", 128, 0, "A room, a hallway and a small room."),
        ("D", 160, 0, "A room to each side of a hallway."),
        ("E", 128, 16, "Her shoes and the wheels are behind the roof."),
        ("F", 128, 32, "Her legs and half the stroller are behind it."),
    ):
        deep = 64 + 192 + roof
        view = Alone(parts, GROUND / "renders", deep, over=over).view((264, -deep - 58), (368, deep + 130))
        view.her(364, 44)
        size = f"roof {roof}, block {deep // TILE} tiles ({deep})" + (", the new streets" if roof == 64 else "")
        if over:
            size = f"as C, and the roof goes on {over} over the sidewalk"
        row.append((view.drawn(), (f"{letter}. House {metres(roof + over):.1f} m deep", size, holds)))
    sheet([row[:3], row[3:]], out / "her-home-deeper.png")


def crossing(parts, out):
    """The four blocks, as large as on the screen, with her on the lower sidewalk as near the houses as she can walk."""
    view = Laid(parts, GROUND / "renders").view((-456, -496), (1200, 1232))
    view.her(364, SOUTH - 14)
    sheets.keep(view.drawn(), out / "four-blocks-10-by-12.webp")


PAGES = {"home": home, "crossing": crossing}


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--today", type=Path, required=True, help="the game's drawings as svg-preview.sh writes them")
    parser.add_argument("--out", type=Path, default=FOLDER, help="the folder the picture goes to")
    parser.add_argument("--only", nargs="*", choices=PAGES, help="these pictures alone")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    parts = town.Parts(options.today, GROUND / "renders")
    for name, build in PAGES.items():
        if options.only is None or name in options.only:
            build(parts, options.out)


if __name__ == "__main__":
    main()
