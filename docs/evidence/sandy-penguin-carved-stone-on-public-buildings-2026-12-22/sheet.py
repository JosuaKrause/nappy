"""Puts public buildings together from the fronts' pictures and the carved stone, and writes the sheets of this folder.

    uv run python sheet.py --carved DIR --out DIR

`--carved` is the folder with the carved parts (`carved.py`), which is `art/illustrated/house-fronts/` once they are
installed. The parts are laid in the order of `docs/todo/2026-12-14-sandy-penguin/plan.md`, section 13, with the
carved stone at the places its `README.md` gives. Pillow and nothing else.
"""

import argparse
import json
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[3]
FRONTS = ROOT / "art/illustrated/house-fronts"
PLACES = json.loads((FRONTS / "places.json").read_text())
BAY = FLOOR = 64
BROWN, RED, YELLOW = (134, 108, 82), (150, 92, 74), (176, 150, 110)
GROUND, ROOF, ROOF_DARK = (150, 136, 116), (201, 160, 108), (176, 138, 92)
OVER_THE_HEAD = 46  # what the tallest head needs over the wall's head

# The three sets: what fills the wall over the portico, what runs along the wall's head, what stands on the lines
# beside the portico's bays, and what sits on the ledge at the other lines between two bays.
SETS = {
    "heads": {"filling": "ox", "edge": "cornice", "heads": True, "on_the_lines": None},
    "castle": {"filling": "eagle", "edge": "notched", "heads": False, "on_the_lines": "gargoyle"},
    "lions": {"filling": "wreaths", "edge": "cornice", "heads": False, "on_the_lines": "lion"},
}
WINDOWS = ("dark_plant", "dark_drawn", "lit_lamp", "dark_cat", "dark_plant", "lit_books", "dark_drawn")


def ground_points(carved):
    """The ground point of every part on its picture: the fronts' own, and the carved parts' beside their pictures."""
    places = PLACES | json.loads((carved / "places_carved.json").read_text())
    return {name: place["ground_point"] for name, place in places.items()}


class Front:
    """One public building, laid from its west end on the sidewalk's line."""

    def __init__(self, carved, bays, floors, brick, which=None, burnt=False, posters=False, plate=False):
        self.carved, self.points = carved, ground_points(carved)
        self.size = (bays * BAY, floors * FLOOR + OVER_THE_HEAD + 16)
        self.foot = floors * FLOOR + OVER_THE_HEAD
        self.image = Image.new("RGBA", self.size)
        self.end = "_burnt" if burnt else ""
        self.burnt, self.drawn = burnt, 0
        how = SETS.get(which, {"filling": None, "edge": "cornice", "heads": False, "on_the_lines": None})
        door = (bays - 2) // 2
        self.lay_the_wall(bays, floors, brick)
        top = floors - 1
        self.windows([(b, f) for f in range(floors) for b in range(bays) if self.shows(b, f, door)], top, False)
        if how["filling"] and floors > 1:
            self.lay(f"over_portico_{how['filling']}{'_plate' if plate else ''}{self.end}", door, 1)
        for bay in range(bays):
            turn = ("_burnt_a", "_burnt_b")[bay % 2] if burnt else ""
            self.lay(how["edge"] + turn, bay, floors)
        self.windows([(b, f) for f in range(floors) for b in range(bays) if self.shows(b, f, door)], top, True)
        lines = range(1, bays)
        if how["heads"]:
            for n, line in enumerate((door, door + 2)):
                if not 0 < line < bays:
                    continue
                for floor in range(1, floors):
                    self.lay(("pier_foot" if floor == 1 else "pier") + self.end, line, floor)
                self.lay(("head_visor", "head_ribbed")[n] + self.end, line, floors)
        elif how["on_the_lines"]:
            # Where the filling is on the top floor, nothing hangs over it; and a gargoyle stands on every second line,
            # the two beside the portico first.
            every = 2 if how["on_the_lines"] == "gargoyle" else 1
            for line in (n for n in lines if (floors != 2 or n != door + 1) and (n - door) % every == 0):
                self.lay(how["on_the_lines"] + self.end, line, floors)
        if posters:
            for n, line in enumerate(line for line in range(1, bays) if line not in (door, door + 1, door + 2)):
                self.lay(("poster_leader", "poster_curfew")[n % 2], line, 0)
        self.lay("portico" + (("_burnt" if floors > 1 else "_burnt_top") if burnt else ""), door, 0)

    @staticmethod
    def shows(bay, floor, door):
        return bay not in (door, door + 1) or floor > 1

    def picture(self, name):
        path = self.carved / f"{name}.png"
        return Image.open(path if path.exists() else FRONTS / f"{name}.png").convert("RGBA")

    def lay(self, name, bay, floor, tint=None):
        made = self.picture(name)
        if tint:
            tinted = ImageChops.multiply(made.convert("RGB"), Image.new("RGB", made.size, tint)).convert("RGBA")
            tinted.putalpha(made.getchannel("A"))
            made = tinted
        x, y = self.points[name]
        whole = Image.new("RGBA", self.size)
        whole.paste(made, (bay * BAY - x, self.foot - floor * FLOOR - y))
        self.image = Image.alpha_composite(self.image, whole)
        self.drawn += 1

    def lay_the_wall(self, bays, floors, brick):
        wall = self.picture("bricks")
        whole = Image.new("RGBA", self.size)
        for x in range(0, self.size[0], wall.width):
            for y in range(self.foot - wall.height, -wall.height, -wall.height):
                whole.paste(wall, (x, y))
        cut = Image.new("L", self.size)
        cut.paste(255, (0, self.foot - floors * FLOOR, self.size[0], self.foot))
        shade = (105, 88, 76) if self.burnt else brick
        whole = ImageChops.multiply(whole.convert("RGB"), Image.new("RGB", self.size, shade)).convert("RGBA")
        whole.putalpha(cut)
        self.image = Image.alpha_composite(self.image, whole)
        for bay in range(bays):
            self.lay("plinth" + self.end, bay, 0)
            for floor in range(1, floors):
                turn = ("_burnt_a", "_burnt_b")[(bay + floor) % 2] if self.burnt else ""
                self.lay("course" + turn, bay, floor - 1)

    def windows(self, cells, top, over_the_ledge):
        for bay, floor in cells:
            if self.burnt != over_the_ledge:
                continue
            if self.burnt:
                name = "burnt" + ("_top" if floor == top else "")
            else:
                name = WINDOWS[(bay * 3 + floor * 2) % len(WINDOWS)]
            self.lay(f"window_{name}{'' if floor else '_bars'}", bay, floor)

    def on_the_street(self, sky=0):
        """The front with its roof behind it and the sidewalk before it."""
        width, height = self.size
        made = Image.new("RGBA", (width + 24, height + 30), (*GROUND, 255))
        draw = ImageDraw.Draw(made)
        head = self.foot - self.floors_high()
        draw.rectangle((12, 0, 12 + width - 1, head), fill=ROOF)
        draw.rectangle((0, self.foot, width + 24, height + 30), fill=tuple(int(c * 0.86) for c in GROUND))
        made.alpha_composite(self.image, (12, 0))
        for x in (12, 11 + width):
            draw.line((x, head, x, self.foot), fill=(51, 45, 51))
        return made

    def floors_high(self):
        return self.size[1] - OVER_THE_HEAD - 16


NOTCHES = 8  # what the teeth at the back stand over the roof's last row


def whole(carved, bays, floors, tiles, brick, reach=16, notches=NOTCHES):
    """A building of set B from the street with all its roof: `tiles` deep, and with its teeth `reach` px over the
    sidewalk behind, so that the roof itself ends `notches` px before that."""
    front, points, tile = Front(carved, bays, floors, brick, "castle"), ground_points(carved), BAY // 2
    width, deep = bays * BAY, tiles * tile + reach - notches
    made = Image.new("RGBA", (width + 48, deep + floors * FLOOR + 90), (*GROUND, 255))
    x0, head = 24, 40 + deep
    ImageDraw.Draw(made).rectangle((x0, 40, x0 + width - 1, head), fill=ROOF)

    def lay(name, x, y, rows=None):
        picture = Image.open(carved / f"{name}.png").convert("RGBA")
        if rows:  # the south part of the last tile of a side
            picture.paste((0, 0, 0, 0), (0, 0, picture.width, picture.height - rows))
        made.alpha_composite(picture, (x0 + x - points[name][0], y - points[name][1]))

    up_to = deep - (tile - NOTCHES)  # a side ends under the corner's tile
    for y in range(0, up_to, tile):
        for name, x in (("notched_side_west", 0), ("notched_side_east", width - tile)):
            lay(name, x, head - y, min(tile, up_to - y))
    for x in range(tile, width - tile, tile):
        lay("notched_back", x, 40)
    lay("notched_corner_west", 0, 40)
    lay("notched_corner_east", width - tile, 40)
    made.alpha_composite(front.image, (x0, head - OVER_THE_HEAD))
    return made


def label(draw, at, words, size=15):
    draw.text(at, words, fill=(245, 240, 230), font=ImageFont.load_default(size))


def sheet(rows, scale=1, head=""):
    """Rows of (picture, words) one under the other, each picture enlarged in hard pixels."""
    gap, line = 18, 24
    grown = [
        [(p.resize((p.width * scale, p.height * scale), Image.Resampling.NEAREST), w) for p, w in row] for row in rows
    ]
    width = max(sum(p.width + gap for p, _w in row) + gap for row in grown)
    height = 34 + sum(max(p.height for p, _w in row) + line + gap for row in grown)
    made = Image.new("RGB", (width, height), (62, 58, 60))
    draw = ImageDraw.Draw(made)
    label(draw, (gap, 8), head, 17)
    y = 34
    for row in grown:
        tall, x = max(p.height for p, _w in row), gap
        for picture, words in row:
            label(draw, (x, y), words)
            made.paste(picture.convert("RGB"), (x, y + line + tall - picture.height))
            x += picture.width + gap
        y += tall + line + gap
    return made


def photographed(name, box, high):
    """A piece of a photograph of `docs/reference/`, `high` px high."""
    piece = Image.open(ROOT / "docs/reference" / f"{name}.jpg").convert("RGBA").crop(box)
    return piece.resize((round(piece.width * high / piece.height), high), Image.Resampling.LANCZOS)


def before_and_now(before, now):
    """Set B before and now, at the game's size and three times as large, with what it is after beside it, and one whole
    building with its roof."""
    fronts = [Front(carved, 4, 3, YELLOW, "castle").on_the_street() for carved in (before, now)]
    heads = [f.crop((0, 0, f.width, 170)) for f in fronts]
    three = [h.resize((h.width * 3, h.height * 3), Image.Resampling.NEAREST) for h in heads]
    eagle, corner = "rooftop-eagle-parapet-01", "facade-art-deco-parapet-carvings-01"
    photos = [
        (photographed(eagle, (25, 175, 140, 315), 420), "photo: the eagle on a parapet's corner"),
        (photographed(corner, (245, 495, 375, 665), 420), "photo: the eagle under the giant heads"),
        (photographed(corner, (0, 235, 320, 475), 420), "photo: the notched parapet"),
    ]
    return sheet(
        [
            photos,
            [(three[1], "now, three times as large")],
            [(three[0], "before, three times as large")],
            [(fronts[0], "before, at the game's size"), (fronts[1], "now, at the game's size")],
        ],
        1,
        "B: the crouched eagles and the notches after the photographs",
    )


NAMES = {
    "heads": "A  the two giant heads and the ox skull",
    "castle": "B  the notched edge and the eagles",
    "lions": "C  the lions and the wreaths",
}


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--carved", type=Path, default=FRONTS, help="the folder with the carved parts")
    parser.add_argument("--out", type=Path, required=True, help="the folder the sheets go to")
    parser.add_argument("--before", type=Path, help="a folder with the parts as they were, for set B before and now")
    parser.add_argument("--burnt", action="store_true", help="the burnt buildings too, once their parts are there")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    bricks = {"heads": BROWN, "castle": YELLOW, "lions": RED}

    def front(which, bays, floors, **how):
        return Front(options.carved, bays, floors, bricks.get(which, BROWN), which, **how).on_the_street()

    today = [[(front(None, 5, n), f"today, {n} floor{'s' if n > 1 else ''}") for n in (1, 2, 3)]]
    rows = [[(front(which, 5, n, posters=n == 3), NAMES[which] if n == 1 else f"{n} floors") for n in (1, 2, 3)]
            for which in SETS]  # fmt: skip
    sheet(today + rows, 1, "Public buildings of one, two and three floors, at the game's size").save(
        options.out / "public-buildings-2.png"
    )
    for which in SETS:
        pair = [[(front(which, 4, 2), "two floors"), (front(which, 4, 3), "three floors")]]
        sheet(pair, 2, NAMES[which] + ", twice as large").save(options.out / f"public-buildings-{which}-large-2.png")
    three = [[(front(None, 4, 3), "today"), *((front(which, 4, 3), NAMES[which][:1]) for which in SETS)]]
    sheet(three, 1, "The wall over the portico").save(options.out / "side-by-side-2.png")
    both = []
    for which in SETS:
        plated, bare = front(which, 4, 2, plate=True), front(which, 4, 2)
        double = [p.resize((p.width * 2, p.height * 2), Image.Resampling.NEAREST) for p in (plated, bare)]
        both.append([(plated, NAMES[which][:1] + "  on a plate"), (bare, "on the brick"), (double[0], "on a plate, x2"),
                     (double[1], "on the brick, x2")])  # fmt: skip
    sheet(both, 1, "Over the portico: on a framed plate, or straight on the brick").save(
        options.out / "plate-or-brick-2.png"
    )
    walls = {"yellow": YELLOW, "red": RED, "brown": BROWN}
    rows = [[(Front(options.carved, 4, 2, brick, which).on_the_street(), f"{NAMES[which][:1]}  {color}")
             for color, brick in walls.items()] for which in SETS]  # fmt: skip
    sheet(rows, 1, "Straight on the brick, in the three colors").save(options.out / "on-three-bricks-2.png")
    roofs = [[(whole(options.carved, 5, 3, 5, YELLOW), "B from the street, roof and all"),
              (whole(options.carved, 3, 2, 3, RED), "a smaller one")]]  # fmt: skip
    sheet(roofs, 1, "The notched edge round the whole roof").save(options.out / "notched-all-round-2.png")
    sheet([[(whole(options.carved, 3, 2, 3, YELLOW), "B")]], 2, "The same, twice as large").save(
        options.out / "notched-all-round-large-2.png"
    )
    if options.before:
        before_and_now(options.before, options.carved).save(options.out / "crouched-eagles-before-and-now.png")
    if options.burnt:
        rows = [[(front(which, 4, n, burnt=True), NAMES[which] if n == 1 else f"{n} floors") for n in (1, 2, 3)]
                for which in SETS]  # fmt: skip
        sheet(rows, 1, "The same after a fire").save(options.out / "burnt-2.png")
    for bays in (5, 7):  # the widest front of a block of 10 tiles, the game's, and of 14, the widest it can be given
        for which in (None, *SETS):
            print(f"{bays} bays, 3 floors,", which or "today:", Front(options.carved, bays, 3, BROWN, which).drawn)


if __name__ == "__main__":
    main()
