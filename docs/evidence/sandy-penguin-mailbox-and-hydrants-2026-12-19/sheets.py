"""Puts the pictures together from the things in `renders/`, and prints how much of a sidewalk each leaves.

    uv run python sheets.py --evidence DIR [--renders DIR] [--out DIR] [--only NAME ...]

Run from the repository root. `--evidence` is a copy of `docs/evidence` with the folders the README names: the streets,
the ground, the houses, the people and the way a thing stands with its shadow are those of `sheets.py` in
`sandy-penguin-the-streets-furniture-2026-12-19`, run from there, and the mail truck is that of
`brisk-toad-a-mail-truck-2026-12-19`. A picture has two pixels for each pixel of the game, the size on screen; the ones
named `-large` have six.
"""

import argparse
import importlib.util
import sys
from pathlib import Path

sys.dont_write_bytecode = True
FOLDER = Path(__file__).resolve().parent
WALK_UP, WALK_ACROSS, HER_ROOM = 80, 72, 28
CURB = 6  # how far behind the edge of the road a thing stands, just behind the curb's stone
POSTS, NEARER = 22, 8  # the two posts of a hydrant stand so far to its sides, and so much nearer to the road
DOWN = 0.643  # what the camera's tilt leaves of a length that runs up the screen


def script(path, name):
    spec = importlib.util.spec_from_file_location(name, path)
    made = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(made)
    return made


class Bench:
    """The scripts of the streets' furniture, its place for things, and the things of this folder."""

    def __init__(self, evidence, renders):
        self.old = script(evidence / "sandy-penguin-the-streets-furniture-2026-12-19" / "sheets.py", "furniture")
        self.parts = self.old.Kit(renders, None)
        self.chosen, self.coat = self.old.chosen, self.old.sheet.places.OTHER_COAT
        home = evidence / "brisk-toad-a-mail-truck-2026-12-19"
        self.truck = self.chosen.base.Vehicle(home / "models", "1.00", "mail_truck")
        self.driven = self.chosen.base.Vehicle(home / "models-driven", "1.00", "mail_truck")

    def walk(self, wide, high, large=False):
        return self.old.Place(self.parts, self.old.floor("sidewalk", (wide, high)), large)

    def guarded(self, place, name, x, y, worn=False):
        """A hydrant with its two posts beside it, along the curb of the road it faces."""
        place.put(name, x, y)
        way, first = name.rsplit("_", 1)[1], "post_worn" if worn else "post"
        if way in ("south", "north"):
            row = y + NEARER * DOWN * (1 if way == "south" else -1)
            place.put(first, x - POSTS, row).put("post", x + POSTS, row)
        else:
            column = x + NEARER * (1 if way == "east" else -1)
            place.put(first, column, y - POSTS * DOWN).put("post", column, y + POSTS * DOWN)

    def at_curb(self, name, road, way):
        """Where the middle of its foot is when it stands at the curb of a road that lies to its `way`: the column on a
        street running up, the row on one running across."""
        west, north, east, south = self.parts.table[name]["under"]
        near = {"east": east, "south": south, "west": west, "north": north}[way]
        return road - CURB - near if way in ("east", "south") else road + CURB - near

    def page(self, rows, path):
        self.old.first.page(rows, path)


def everything(bench, out):
    """Every thing from every side it can stand, beside her, a walker and the mail truck."""
    ways = ("south", "east", "north", "west")
    one = bench.walk(640, 84)
    for k, way in enumerate(ways):
        one.put(f"hydrant_{way}", 24 + 34 * k, 52)
    for k, name in enumerate(("hydrant_open_south", "hydrant_open_east", "hydrant_bare_south", "hydrant_bare_west")):
        one.put(name, 176 + 34 * k, 52)
    bench.guarded(one, "hydrant_south", 342, 50)
    bench.guarded(one, "hydrant_bare_south", 422, 50, True)
    bench.guarded(one, "hydrant_open_east", 480, 46)
    one.her(544, 56).walks(614, 56, "west", 5)

    two = bench.walk(640, 132)
    for k, way in enumerate(ways):
        two.put(f"mailbox_{way}", 24 + 34 * k, 84)
        two.put(f"relay_box_{way}", 176 + 34 * k, 84)
    two.her(324, 96).walks(384, 92, "east", 1)
    two.street.vehicle(bench.truck, (500, 90), "west")
    two.put("mailbox_south", 608, 84)

    three = bench.walk(640, 132)
    for k, way in enumerate(ways):
        three.put(f"news_boxes_{way}", (34, 78, 122, 166)[k], 80)
        three.put(f"telephone_{way}", 206 + 32 * k, 84)
        three.put(f"parking_meter_{way}", 336 + 20 * k, 84)
        three.put(f"fire_alarm_{way}", 424 + 24 * k, 84)
    three.put("street_sign", 528, 92).her(556, 100).walks(612, 98, "west", 5)

    four = bench.walk(640, 116)
    four.put("bike_stand_across", 30, 80).put("bike_stand_up", 72, 80)
    for k, way in enumerate(("east", "west", "north", "south")):
        four.put(f"bicycle_{way}", (124, 190, 240, 276)[k], 82)
    four.walks(316, 84, "south", 1).her(360, 86)
    four.street.vehicle(bench.truck, (520, 78), "east")

    drawn = [place.drawn() for place in (one, two, three, four)]
    words = (
        "Hydrant: four sides; a cap missing; both missing; with its posts, a worn one, and facing east",
        "Mailbox from four sides; a box with no slot, for the carriers; beside the mail truck",
        "Nobody asked for: newspaper boxes, telephone, parking meter, fire alarm, street sign",
        "Nobody asked for: a stand for bicycles, empty and with one",
    )
    bench.page([[pair] for pair in zip(drawn, words, strict=True)], out / "things.png")
    cut, keep = bench.old.three, bench.old.kit.keep
    keep(cut(drawn[0], (0, 4, 320, 80)), out / "hydrants-large.png")
    keep(cut(drawn[0], (306, 4, 626, 80)), out / "hydrants-posts-large.png")
    keep(cut(drawn[1], (0, 20, 320, 128)), out / "mailboxes-large.png")
    keep(cut(drawn[1], (300, 4, 640, 128)), out / "mailbox-and-truck-large.png")
    keep(cut(drawn[2], (4, 4, 324, 124)), out / "papers-telephone-large.png")
    keep(cut(drawn[2], (320, 4, 640, 124)), out / "meter-alarm-sign-large.png")
    keep(cut(drawn[3], (4, 34, 324, 114)), out / "bicycles-large.png")


def street(bench, out):
    """One street running across and one running up, with a few of the things at the curb."""
    old, chosen = bench.old, bench.chosen
    old.wider.lay_out((WALK_UP, WALK_ACROSS))
    up, across = chosen.UP, chosen.ACROSS
    evidence = old.FOLDER.parent
    scene = chosen.ground(evidence / "sandy-penguin-the-ground-2026-12-19")
    chosen.houses(scene, old.Fronts(evidence / "azure-lynx-all-the-fronts-2026-12-19" / "renders", None))
    place = old.Place(bench.parts, scene, True)
    long = script(old.STREETS / "long.py", "long")  # its shadows end at the foot of the houses, as the game's do
    long.wider.lay_out((WALK_UP, WALK_ACROSS))
    chosen.base.police.shade = long.on_the_ground(chosen.base.police.shade)

    north = lambda name: bench.at_curb(name, across.road, "south")  # noqa: E731
    south = lambda name: bench.at_curb(name, across.far_walk, "north")  # noqa: E731
    bench.guarded(place, "hydrant_south", 138, north("post") - NEARER * DOWN)
    place.put("bicycle_west", 262, north("bicycle_west"))
    place.put("mailbox_south", 252, south("mailbox_south"))
    place.put("news_boxes_south", 34, south("news_boxes_south"))
    east = lambda name: bench.at_curb(name, up.far_walk, "west")  # noqa: E731
    bench.guarded(place, "hydrant_open_west", east("post") + NEARER, 66)
    place.put("telephone_east", east("telephone_east"), 150)
    place.put("street_sign", up.far_walk + 12, across.far_walk + 12)

    for one, way, spot in (
        (bench.truck, "north", ((up.begins + up.road) / 2, 110)),
        (bench.driven, "east", (148, (across.road + across.far_walk) / 2 + 24)),
    ):
        place.street.vehicle(one, spot, way)
    car, police = chosen.base.Vehicle(chosen.base.FOLDER / "models", chosen.sheet.REAL, "car"), chosen.police
    place.street.vehicle(car, (up.road + 96, 126), "north", police.GREY)
    place.street.vehicle(car, (676, across.road + 24), "west", police.GREEN)
    place.her(86, across.road - 30).walks(196, across.road - 38, "west", 5, bench.coat)
    place.walks(288, across.far_walk + 44, "west", 5).walks(up.far_walk + 48, 116, "south", 1, bench.coat)
    whole = place.drawn().convert("RGBA")
    for x in (0, up.ends):
        old.kit.stand(whole, old.fronts.roof(320), (x, across.ends), (0, 0))
    whole = whole.convert("RGB")
    old.kit.keep(whole, out / "street.png")
    old.kit.keep(old.three(whole, (0, 190, 310, 440)), out / "street-across-large.png")
    old.kit.keep(old.three(whole, (320, 0, 640, 250)), out / "street-up-large.png")


# What each is called, and its picture at the curb of a street running across and of one running up.
KINDS = [
    ("Hydrant", "hydrant_south", "hydrant_east"),
    ("One of its posts", "post", "post"),
    ("Mailbox", "mailbox_south", "mailbox_east"),
    ("Box with no slot", "relay_box_south", "relay_box_east"),
    ("Three newspaper boxes", "news_boxes_south", "news_boxes_east"),
    ("Parking meter", "parking_meter_south", "parking_meter_east"),
    ("Bicycle stand", "bike_stand_across", "bike_stand_up"),
    ("The same with a bicycle", "bicycle_east", "bicycle_north"),
    ("Street sign", "street_sign", "street_sign"),
    ("Fire alarm", "fire_alarm_south", "fire_alarm_east"),
    ("Telephone", "telephone_south", "telephone_east"),
]


def sizes(bench, _out):
    """What each takes of a sidewalk when it stands at the curb. Stops when she could not pass one."""
    table = bench.parts.table

    def size(box):
        return f"{box[2] - box[0]:.0f} by {box[3] - box[1]:.0f}"

    def row(words, deep, rise):
        free = WALK_UP - CURB - rise, WALK_ACROSS - CURB - deep
        if min(free) < HER_ROOM:
            raise SystemExit(f"she could not pass: {words}")
        print(f"| {words} | {free[0]:.0f} | {free[1]:.0f} |")

    print("| Thing | Picture | High, m | Foot | All below her head | Free of 80 | Free of 72 |\n" + "|---" * 7 + "|")
    for words, across, up in KINDS:
        one, under, picture = table[across], table[across]["under"], bench.parts.picture(across)
        what = (
            f"{picture.width} by {picture.height}",
            f"{one['units high'] * 0.04:.2f}",
            size(one["covers"]),
            size(under),
        )
        row(" | ".join((words, *what)), under[3] - under[1], table[up]["under"][2] - table[up]["under"][0])
    post, across, up = (table[name]["under"] for name in ("post", "hydrant_south", "hydrant_east"))
    deep, wide = NEARER * DOWN + post[3] - across[1], 2 * POSTS + post[2] - post[0]
    row(f"Hydrant and its two posts | | | | {wide:.0f} by {deep:.0f}", deep, NEARER + post[2] - up[0])


PAGES = {"things": everything, "street": street, "sizes": sizes}


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--evidence", type=Path, required=True, help="the copy of docs/evidence")
    parser.add_argument("--renders", type=Path, default=FOLDER / "renders", help="the folder of the things")
    parser.add_argument("--out", type=Path, default=FOLDER, help="the folder the pictures go to")
    parser.add_argument("--only", nargs="*", choices=PAGES, help="these alone")
    options = parser.parse_args()
    bench = Bench(options.evidence.resolve(), options.renders)
    for name, make in PAGES.items():
        if not options.only or name in options.only:
            make(bench, options.out)


if __name__ == "__main__":
    main()
