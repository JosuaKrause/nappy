"""Lays the moving van beside her, the mail truck and the smaller one from before, on both kinds of street, seen from
behind with her beside its ramp, and in its eight directions.

    uv run python sheets.py --evidence DIR --parts DIR [--out DIR] [--only SHEET]

Run from the repository root; the README makes the two folders. The streets, the vehicles and the people are drawn by
`crossing.py` of the mail truck's folder (brisk-toad) and the folders that loads. The van's pictures are in `models/`.
It prints how much room the van leaves, and stops when she could pass it on its sidewalk or too little is left of the
sidewalk that crosses at the corner.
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

NEW, MAIL = "moving_van", crossing.TRUCK
PEOPLE = Path("art/illustrated")
PAPER, INK = "#f2efe8", "#1c1b1a"
TILE = 32


class Streets(crossing.Streets):
    """The mail truck's streets, with the moving vans on their sidewalks."""

    models = FOLDER

    def vehicle(self, name, parked=True):
        if name == NEW:
            return self.base.Vehicle(self.models / "models", "1.00", name)
        return super().vehicle(name, parked)

    def stand(self, street, name, way, tile, parked, paint=None):
        """Stands the van in the middle of the sidewalk beside the lane it heads along, its ramp down, the middle of
        van and ramp on the middle of the `tile`th tile from the corner."""
        if name != NEW:
            return super().stand(street, name, way, tile, parked, paint)
        measured = json.loads((self.models / "measures.json").read_text())
        ends_up = way in ("north", "south")
        band, down = (self.up, 1.0) if ends_up else (self.across, self.base.DOWN)
        corner, along = (self.across, self.base.DOWN) if ends_up else (self.up, 1.0)
        low, high = (band.begins, band.road) if way in ("west", "south") else (band.far_walk, band.ends)
        free = (high - low - measured["wide, its box"] * down) / 2
        at = corner.begins - (tile - 0.5) * TILE
        whole = corner.road - corner.begins
        left = min(whole, corner.road - (at + measured["long, with its ramp down"] * along / 2))
        print(
            f"heading {way}: {free:.1f} free on each side of its box, of {high - low:.0f}; at the corner "
            f"{left:.1f} left of the {whole:.0f} of the sidewalk that crosses"
        )
        if free >= self.chosen.HER_ROOM or left < self.chosen.HER_ROOM:
            raise SystemExit("she could pass, or too little is left at the corner")
        spot = (low + high) / 2
        street.vehicle(self.vehicle(NEW), (spot, at) if ends_up else (at, spot), way)

    def crossing(self, vehicles, walkers, her):
        """The scene of the mail truck's crossing, with her where `her` says."""
        chosen = self.chosen
        scene = chosen.ground(self.ground)
        chosen.houses(scene, chosen.fronts.Parts(self.fronts / "renders", None))
        street = self.base.Street(scene, None)
        for one in vehicles:
            self.stand(street, *one)
        chosen.fronts.parent(street, her, 2)
        for at, way, frame, coat in walkers:
            street.walks(at, way, frame, *([self.sheet.places.OTHER_COAT] if coat else []))
        scene = street.drawn()
        for x in (0, self.up.ends):
            self.kit.stand(scene, chosen.fronts.roof(320), (x, self.across.ends), (0, 0))
        return scene.convert("RGB")


def street(streets, out):
    """A pair on each kind of street, as the game shuts the two sidewalks: each van heads the way its lane goes.
    They stand along the block, clear of the corner, and she walks in the road between two of them."""
    up, across = streets.up, streets.across
    people = [
        ((18, across.begins + 40), "east", 5, True),
        ((up.far_walk + 18, across.begins + 32), "south", 1, True),
        ((up.begins + 52, across.begins + 34), "north", 2, False),
        ((640, across.far_walk + 34), "east", 3, False),
    ]
    police = streets.chosen.police
    vehicles = [
        (NEW, "west", 4, True),
        (NEW, "east", 5, True),
        (NEW, "south", 3, True),
        (NEW, "north", 3, True),
        (MAIL, "west", 654, False),
        ("car", "south", 110, False, police.BROWN),
    ]
    streets.kit.keep(streets.crossing(vehicles, people, (170, across.road + 34)), out / "street.png")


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
    made = Image.new("RGB", (rows[0].width, head + sum(one.height for one in rows)), PAPER)
    pen, x, y = ImageDraw.Draw(made), 0, head
    for words, one, room in columns:
        pen.text((x + (room / 2 + (8 if one else 4)) * scale, 14), words, INK, font_size=32, anchor="ma")
        x += room * scale
    for one in rows:
        made.paste(one, (0, y))
        y += one.height
    return made


def beside(streets, out):
    """Her, the mail truck, the one from before and the new one, heading east and heading north."""
    old = streets.base.Vehicle(streets.models / "models", "1.90", NEW)
    columns = [
        ("Her", None, 32),
        ("The mail truck", streets.vehicle(MAIL), 176),
        ("Before", old, 126),
        ("Now", streets.vehicle(NEW), 242),
    ]
    rows = [larger(streets, row(streets, columns, *one), 2) for one in (("east", 140), ("north", 240))]
    streets.kit.keep(page(columns, rows, 2), out / "beside.png")


def side(streets, out):
    """The side view the game shows, beside her and the mail truck: three times as large as on the screen, and as large
    as on it."""
    columns = [("Her", None, 40), ("The mail truck", streets.vehicle(MAIL), 180), ("Now", streets.vehicle(NEW), 246)]
    scene = row(streets, columns, "west", 140)
    whole = page(columns, [larger(streets, scene, 3)], 3)
    made = Image.new("RGB", (whole.width, whole.height + scene.height + 20), PAPER)
    made.paste(whole, (0, 0))
    made.paste(scene.convert("RGB"), (0, whole.height + 20))
    streets.kit.keep(made, out / "side.png")


def load(streets, out):
    """The openings that show the load: from behind with her beside the ramp, and either side."""
    scene, one = crossing.on_road(streets, (490, 240)), streets.vehicle(NEW)
    down = streets.base.DOWN
    one.draw(scene, (66, 140), "north")
    person(streets, scene, "mother/run_north_0", (90, 140 + 96 * down))
    for y, way in ((92, "west"), (206, "east")):
        one.draw(scene, (354, y), way)
        person(streets, scene, "mother/run_north_0", (350 + (24 if way == "west" else -24), y + 40 * down))
    streets.kit.keep(larger(streets, scene, 2), out / "load.png")


def directions(streets, out):
    """The eight directions with their long shadows, three times as large as the game's."""
    cell, times = (268, 240), 3
    ways = ("east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east")
    scene, one = crossing.on_road(streets, (4 * cell[0], 2 * cell[1])), streets.vehicle(NEW)
    for n, way in enumerate(ways):
        x, y = (n % 4 + 0.5) * cell[0] + 14, (n // 4 + 1) * cell[1] - 30
        one.draw(scene, (x, y - one.near(way)), way)
    large = scene.resize((scene.width * times // 2, scene.height * times // 2), streets.kit.HARD)
    streets.kit.keep(large.convert("RGB"), out / "eight-directions.png")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sheets = {"side": side, "beside": beside, "load": load, "street": street, "directions": directions}
    parser.add_argument("--evidence", type=Path, required=True, help="the copy of docs/evidence")
    parser.add_argument("--parts", type=Path, required=True, help="the folder of the ground and the fronts")
    parser.add_argument("--models", type=Path, default=FOLDER, help="the folder `models/` is in (this one)")
    parser.add_argument("--out", type=Path, default=FOLDER, help="the folder the pictures go to (this one)")
    parser.add_argument("--only", action="append", choices=tuple(sheets), help="one sheet (repeatable; all)")
    options = parser.parse_args()
    Streets.models = options.models.resolve()
    streets = Streets(options.evidence.resolve(), options.parts.resolve())
    for name in options.only or sheets:
        sheets[name](streets, options.out)


if __name__ == "__main__":
    main()
