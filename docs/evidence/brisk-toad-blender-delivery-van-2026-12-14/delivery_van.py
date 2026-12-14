"""Models the delivery van in Blender and renders it in the game's eight directions.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python delivery_van.py -- --out DIR

The van's body is `van.py` beside this file, given this van's measures and paint. Here are those, and what makes it the
delivery van: the sliding door on its right side, the plain panel on its left, and the four blinkers lit.
"""

import argparse
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))

import van  # noqa: E402

# Today's measures and colors, from `art/events/delivery_van*.svg`. The paint of an upright side comes out at 0.957 of
# the paint in the side view, so that it is today's 6b7a8c there.
DELIVERY = van.Van(
    length=44.0,
    width=24.4,
    height=24.0,
    axle=13.0,
    paint="707f92",
    roof="7d8a9a",
    ribs="6f7c8c",
    skirt="221f28",
    glass="2f3742",
    rear_window="141419",
    headlamp="e8ddc8",
    tail_lamp="c4503c",
    blinker="e8b64a",
)
REFLECTION, CREASE = "aeb8c2", "4e5866"
LEFT, RIGHT = 1.0, -1.0

# (canvas width, canvas height, empty rows under the drawing).
CANVASES = van.headings(side=(48, 37, 0), aslant=(56, 52, 2), end=(34, 50, 2))


def build():
    root = van.build(DELIVERY)
    car = van.car
    line = car.material("door", car.LINE_INSIDE, flat=True)
    pale, crease = car.material("pale", REFLECTION, flat=True), car.material("crease", CREASE, flat=True)
    top, floor = DELIVERY.height - 1.8, car.SILL + 2.8
    # The sliding door, which shares the gap behind the cab, its handle, the light along its top, and the rail it
    # slides back on.
    door = (-4.8, DELIVERY.cab_seam[1])
    van.seam(DELIVERY, root, RIGHT, door, (floor, top), line)
    van.on_side(DELIVERY, root, "reflection", RIGHT, (door[0] + 1.6, door[1] - 1.8), (top - 2.6, top - 1.4), pale)
    van.on_side(DELIVERY, root, "handle", RIGHT, (door[1] - 3.6, door[1] - 1.8), (12.0, 13.1), line)
    van.on_side(DELIVERY, root, "rail", RIGHT, (-19.0, door[0] - 0.8), (12.2, 13.2), crease)
    # The left has no door behind the cab: two pressed panels.
    for along in ((-19.0, -5.8), (-4.6, 8.0)):
        van.seam(DELIVERY, root, LEFT, along, (floor + 5.4, top - 1.0), crease)
    return root


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="delivery_van.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size (16)")
    parser.add_argument("--blend", type=Path, help="also save the scene as this .blend file")
    van.render("delivery_van", build, CANVASES, parser.parse_args(given))


main()
