"""Lays the unmarked van beside her, the mail truck and the smaller one from before, on a street, with its side door
open and the man it lets out, and in its eight directions.

    uv run python sheets.py --evidence DIR --parts DIR [--out DIR] [--only SHEET]

Run from the repository root; the README makes the two folders. The streets, the vehicles and the people are drawn by
`crossing.py` of the mail truck's folder (brisk-toad) and the folders that loads. The van's pictures are in `models/`
and, with a door open, in `models-open/`. It prints how much room the van leaves, and stops when a mirror leaves its
half of the road.
"""

import argparse
import json
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.dont_write_bytecode = True
FOLDER = Path(__file__).resolve().parent
sys.path.insert(0, str(FOLDER.parent / "brisk-toad-a-mail-truck-2026-12-19"))
import crossing  # noqa: E402

MEASURES = json.loads((FOLDER / "measures.json").read_text())
BOX, MIRRORS = MEASURES["footprint, long and wide, over the bumpers and its box"][1], MEASURES["wide over its mirrors"]
NEW, MAIL = "unmarked_van", crossing.TRUCK
PEOPLE = Path("art/illustrated")
HIS_REACH, HOLDS = 9, 22  # how far the man's body reaches round his feet; how near him the one he takes is (`TakeSpec`)


class Streets(crossing.Streets):
    """The mail truck's streets, with the unmarked van driving on them."""

    models = FOLDER

    def vehicle(self, name, parked=True):
        if name == NEW:
            return self.base.Vehicle(self.models / "models", "1.00", name)
        return super().vehicle(name, parked)

    def stand(self, street, name, way, at, parked, paint=None):
        """Stands the van in the middle of its half of the road, where it drives and where it stops."""
        if name != NEW:
            return super().stand(street, name, way, at, parked, paint)
        ends_up = way in ("north", "south")
        band, down = (self.up, 1.0) if ends_up else (self.across, self.base.DOWN)
        middle = (band.road + band.far_walk) / 2
        low, high = (middle, band.far_walk) if way in ("north", "east") else (band.road, middle)
        free = (high - low - MIRRORS * down) / 2
        print(f"driving heading {way}: {free:.1f} free on each side of its mirrors, of {high - low:.0f}")
        print(f"    and {(high - low - BOX * down) / 2:.1f} on each side of its box")
        if free < 0:
            raise SystemExit("it is wider than its half of the road")
        spot = (low + high) / 2
        # `Street.vehicle()` takes the spot of the ground under the middle of the van.
        street.vehicle(self.vehicle(NEW), (spot, at) if ends_up else (at, spot), way)


def street(streets, out):
    up, across = streets.up, streets.across
    people = [
        ((50, across.begins + 12), "west", 5, True),
        ((up.begins + 38, across.begins - 6), "north", 2, False),
        ((up.far_walk + 44, 118), "south", 1, True),
        ((262, across.far_walk + 34), "east", 3, False),
    ]
    police = streets.chosen.police
    vehicles = [
        (MAIL, "west", 222, True),
        (NEW, "south", 114, False),
        (NEW, "east", 150, False),
        ("car", "north", 138, False, police.GREY),
        ("car", "west", 676, False, police.GREEN),
    ]
    streets.kit.keep(streets.crossing(vehicles, people), out / "street.png")


def person(streets, scene, name, at):
    """Somebody of the game's own pictures, the feet at `at`."""
    made = Image.open(PEOPLE / f"{name}.png").convert("RGBA")
    made = made.crop(made.getchannel("A").getbbox())
    streets.kit.stand(scene, made, at, (made.width / 2, made.height))


def larger(streets, scene, times):
    """A scene, which has two pixels for one of the game's, so many times as large, in hard pixels."""
    return scene.convert("RGB").resize((scene.width * times, scene.height * times), streets.kit.HARD)


def row(streets, columns, way, high):
    """What stands side by side on the road, all on one line and at one scale."""
    scene, x = crossing.on_road(streets, (sum(one[2] for one in columns), high)), 0
    for _words, one, room in columns:
        middle, foot = x + room / 2 + (8 if one else 4), high - 30
        if one:
            one.draw(scene, (middle, foot - one.near(way)), way)
        else:
            person(streets, scene, f"mother/run_{way}_0", (middle, foot))
        x += room
    return scene


def page(columns, rows, times):
    """The rows under each other, with the words over them."""
    head, scale = 60, 2 * times
    made = Image.new("RGB", (rows[0].width, head + sum(one.height for one in rows)), "#f2efe8")
    pen, x, y = ImageDraw.Draw(made), 0, head
    for words, one, room in columns:
        pen.text((x + (room / 2 + (8 if one else 4)) * scale, 14), words, "#1c1b1a", font_size=32, anchor="ma")
        x += room * scale
    for one in rows:
        made.paste(one, (0, y))
        y += one.height
    return made


def beside(streets, out):
    """Her, the mail truck, the one from before and the new one, heading east and heading north."""
    before = streets.base.Vehicle(streets.models / "models", "1.90", NEW)
    columns = [
        ("Her", None, 32),
        ("The mail truck", streets.vehicle(MAIL), 176),
        ("Before", before, 112),
        ("Now", streets.vehicle(NEW), 168),
    ]
    rows = [larger(streets, row(streets, columns, *one), 2) for one in (("east", 134), ("north", 188))]
    streets.kit.keep(page(columns, rows, 2), out / "beside.png")


def side(streets, out):
    """The side view beside her and the mail truck: as large as on the screen, and three times as large."""
    columns = [("Her", None, 40), ("The mail truck", streets.vehicle(MAIL), 180), ("Now", streets.vehicle(NEW), 170)]
    scene = row(streets, columns, "east", 134)
    whole = page(columns, [larger(streets, scene, 3)], 3)
    made = Image.new("RGB", (whole.width, whole.height + scene.height + 20), "#f2efe8")
    made.paste(whole, (0, 0))
    made.paste(scene.convert("RGB"), (0, whole.height + 20))
    streets.kit.keep(made, out / "side.png")


def opened(streets, way):
    """The van with the door open that this heading shows."""
    side_of = "left" if "west" in way else "right"
    return streets.base.Vehicle(streets.models / "models-open" / side_of, "1.00", NEW)


def door(streets, out):
    """Heading east: its door shut; open; and open with the man where the game puts him beside this van, and with the
    man and the one he takes, clear of the opening."""
    room, high = 170, 140
    spot, scene = 86, crossing.on_road(streets, (2 * room, 2 * high))
    away = (BOX / 2 + HIS_REACH + 1) * streets.base.DOWN
    places = [(room * (n % 2) + room / 2 + 8, high * (n // 2) + spot) for n in range(4)]
    streets.vehicle(NEW).draw(scene, places[0], "east")
    for at in places[1:]:
        opened(streets, "east").draw(scene, at, "east")
    (x, y), (far_x, far_y) = places[2:]
    person(streets, scene, "policeman/stand_south", (x, y + away))
    walkers = streets.base.Street(scene, None)
    walkers.stands((far_x + 26 + HOLDS, far_y + away), "south")
    scene = walkers.drawn()
    person(streets, scene, "policeman/stand_south", (far_x + 26, far_y + away))
    streets.kit.keep(larger(streets, scene, 2), out / "door.png")


def headings(streets, out):
    """Every heading with its door shut and, beside it, with the door open that this heading shows."""
    ways = ("east", "west", "south-east", "south-west", "north-east", "north-west", "south", "north")
    wide, tall, times = (172, 172, 172, 172, 172, 172, 86, 86), (124, 124, 196, 196, 196, 196, 196, 196), 3
    lines = (ways[:2], ways[2:4], ways[4:6], ways[6:])
    size = {way: (wide[n], tall[n]) for n, way in enumerate(ways)}
    scene = crossing.on_road(streets, (4 * 172, sum(size[line[0]][1] for line in lines)))
    top = 0
    for line in lines:
        high, x = size[line[0]][1], 0
        for way in line:
            for one in (streets.vehicle(NEW), opened(streets, way)):
                cell = 172
                one.draw(scene, (x + cell / 2 + 14, top + high - 34 - one.near(way)), way)
                x += cell
        top += high
    large = scene.resize((scene.width * times // 2, scene.height * times // 2), streets.kit.HARD)
    streets.kit.keep(large.convert("RGB"), out / "door-in-every-heading.png")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sheets = {
        "side": side,
        "beside": beside,
        "door": door,
        "headings": headings,
        "street": street,
        "directions": crossing.directions,
    }
    parser.add_argument("--evidence", type=Path, required=True, help="the copy of docs/evidence")
    parser.add_argument("--parts", type=Path, required=True, help="the folder of the ground and the fronts")
    parser.add_argument("--models", type=Path, default=FOLDER, help="the folder `models/` is in (this one)")
    parser.add_argument("--out", type=Path, default=FOLDER, help="the folder the pictures go to (this one)")
    parser.add_argument("--only", action="append", choices=tuple(sheets), help="one sheet (repeatable; all)")
    options = parser.parse_args()
    Streets.models = options.models.resolve()
    streets = Streets(options.evidence.resolve(), options.parts.resolve())
    for name in options.only or sheets:
        if name == "directions":
            crossing.TRUCK = NEW  # whose eight directions `crossing.py` lays out
        sheets[name](streets, options.out)


if __name__ == "__main__":
    main()
