"""Lays the repair van with its work site beside her, the mail truck and the smaller one from before, on a street, with
its site at either end, and in its eight directions.

    uv run python sheets.py --evidence DIR --parts DIR [--out DIR]

Run from the repository root; the README makes the two folders. The streets, the vehicles and the people are drawn by
`crossing.py` of the mail truck's folder (brisk-toad) and the folders that loads. The van's pictures are in `models/`.
It prints how much room van and site leave, and stops when the site reaches over the curb or into a house, a mirror
leaves its half of the road, or she could pass one that is parked.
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
BOX, MIRRORS = MEASURES["the van, wide over its box"], MEASURES["the van, wide over its mirrors"]
SITE, LONG = MEASURES["the site, wide over its cones and feet"], MEASURES["van and site, long"]
NEW, AHEAD, MAIL = "repair_van", "repair_van_ahead", crossing.TRUCK
MOTHER = Path("art/illustrated/mother")
WAYS = ("east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east")


class Streets(crossing.Streets):
    """The mail truck's streets, with the repair van on them."""

    def vehicle(self, name, parked=True):
        if name in (NEW, AHEAD):
            return self.base.Vehicle(FOLDER / "models", "1.00", name)
        return super().vehicle(name, parked)

    def stand(self, street, name, way, at, parked, paint=None):
        """Stands the van in the middle of the sidewalk beside the lane that drives its way, where the game parks it."""
        if name not in (NEW, AHEAD):
            return super().stand(street, name, way, at, parked, paint)
        ends_up = way in ("north", "south")
        band, down = (self.up, 1.0) if ends_up else (self.across, self.base.DOWN)
        near = way in ("south", "west")  # on the sidewalk to the left of the road, or up the screen from it
        low, high = (band.begins, band.road) if near else (band.far_walk, band.ends)
        free, room = (high - low - BOX * down) / 2, (high - low - SITE * down) / 2
        print(f"parked heading {way}: {free:.1f} free on each side of its box, {room:.1f} of its site")
        half = 64 if ends_up else 48
        print(f"driving heading {way}, it would have {(half - MIRRORS * down) / 2:.1f} beside its mirrors")
        if free >= self.chosen.HER_ROOM or room < 0 or MIRRORS * down > half:
            raise SystemExit(
                "she could pass, its site is not on the sidewalk, or it is wider than its half of the road"
            )
        spot = (low + high) / 2
        # `Street.vehicle()` takes the spot of the ground under the middle of van and site.
        street.vehicle(self.vehicle(name), (spot, at) if ends_up else (at, spot), way)


def corners(streets):
    """What is left of the crossing street's sidewalk when the middle of van and site is on the first tile after a
    junction, and on the second; she needs 28."""
    for street, tile, walk, long in (("up", 32, 72, LONG * streets.base.DOWN), ("across", 32, 80, LONG)):
        left = [walk - max(0.0, long / 2 - tile * (n + 0.5)) for n in (0, 1)]
        print(f"on a street running {street}, of {walk} at the corner: {left[0]:.1f} left from the first tile, "
              f"{left[1]:.1f} from the second")  # fmt: skip


def street(streets, out):
    up, across = streets.up, streets.across
    people = [
        ((50, across.begins + 12), "west", 5, True),
        ((up.begins + 38, across.begins + 20), "north", 2, False),
        ((up.far_walk + 60, across.far_walk + 44), "south", 1, True),
        ((262, across.far_walk + 34), "east", 3, False),
    ]
    police = streets.chosen.police
    vehicles = [
        (NEW, "west", 214, True),
        (AHEAD, "south", 126, True),
        (NEW, "north", 126, True),
        (MAIL, "south", 114, False),
        (MAIL, "east", 150, False),
        ("car", "north", 138, False, police.GREY),
        ("car", "west", 676, False, police.GREEN),
    ]
    scene = streets.crossing(vehicles, people)
    streets.kit.keep(scene, out / "street.png")
    piece = scene.crop((170, 330, 690, 640))
    streets.kit.keep(piece.resize((piece.width * 2, piece.height * 2), streets.kit.HARD), out / "close.png")


def row(streets, way, high, columns, left=0):
    """One row of a sheet, two pixels for one of the game's: things side by side on the road with their feet level.
    A column is its words, its vehicle (or none for her) and its room."""
    scene, x = crossing.on_road(streets, (sum(one[2] for one in columns), high)), 0
    for _words, one, room in columns:
        middle, foot = x + room / 2 + (left if one else 0), high - 30
        if one:
            one.draw(scene, (middle, foot - one.near(way)), way)
        else:
            made = Image.open(MOTHER / f"run_{way}_0.png").convert("RGBA")
            made = made.crop(made.getchannel("A").getbbox())
            streets.kit.stand(scene, made, (middle, foot), (made.width / 2, made.height))
        x += room
    return scene.convert("RGB")


def page(streets, columns, rows, times, path, left=0):
    """The rows under each other, each column under its words."""
    head = 60
    rows = [one.resize((one.width * times, one.height * times), streets.kit.HARD) for one in rows]
    made = Image.new("RGB", (rows[0].width, head + sum(one.height for one in rows)), "#f2efe8")
    pen, x, y = ImageDraw.Draw(made), 0, head
    for words, one, room in columns:
        at = (x + room / 2 + (left if one else 0)) * 2 * times
        pen.text((at, 14), words, "#1c1b1a", font_size=32, anchor="ma")
        x += room
    for one in rows:
        made.paste(one, (0, y))
        y += one.height
    streets.kit.keep(made, path)


def beside(streets, out):
    """Her, the mail truck, the one from before and the new one, heading east and heading north, all at one scale."""
    old = streets.base.Vehicle(FOLDER / "models", streets.sheet.REAL, NEW)
    columns = [("Her", None, 32), ("The mail truck", streets.vehicle(MAIL), 176)]
    columns += [("Before", old, 124), ("Now", streets.vehicle(NEW), 230)]
    rows = [row(streets, way, high, columns, 8) for way, high in (("east", 142), ("north", 226))]
    page(streets, columns, rows, 2, out / "beside.png", 8)


def ends(streets, out):
    """The van heading down the screen with its site behind it, which it hides, and with the site in front of it."""
    columns = [("Her", None, 40), ("The site behind it, hidden", streets.vehicle(NEW), 128)]
    columns += [("The site in front of it", streets.vehicle(AHEAD), 128)]
    page(streets, columns, [row(streets, "south", 226, columns, 12)], 2, out / "facing-down.png", 12)


def directions(streets, out):
    """The eight directions, three times as large as the game's, each with its shadow; down the screen the site is in
    front of the van, since it would be hidden behind it."""
    cell, times = (236, 226), 3
    scene = crossing.on_road(streets, (4 * cell[0], 2 * cell[1]))
    for n, way in enumerate(WAYS):
        one = streets.vehicle(AHEAD if way == "south" else NEW)
        x, y = (n % 4 + 0.5) * cell[0] + 16, (n // 4 + 1) * cell[1] - 32
        one.draw(scene, (x, y - one.near(way)), way)
    large = scene.resize((scene.width * times // 2, scene.height * times // 2), streets.kit.HARD)
    streets.kit.keep(large.convert("RGB"), out / "eight-directions.png")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--evidence", type=Path, required=True, help="the copy of docs/evidence")
    parser.add_argument("--parts", type=Path, required=True, help="the folder of the ground and the fronts")
    parser.add_argument("--out", type=Path, default=FOLDER, help="the folder the pictures go to")
    options = parser.parse_args()
    streets = Streets(options.evidence.resolve(), options.parts.resolve())
    for sheet in (beside, ends, street, directions):
        sheet(streets, options.out)
    corners(streets)


if __name__ == "__main__":
    main()
