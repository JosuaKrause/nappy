"""The plain delivery van's model painted as today's unmarked van, to hold the delivery truck against.

    blender --background --factory-startup --python unmarked_van.py -- --out DIR

It is a stand-in and no proposal for the unmarked van: the plain van's body (`van.py`, brisk-toad) in today's charcoal,
with today's blacked-out glass and the side door standing open on the dark inside, and with its hazard lamps out.
"""

import argparse
import sys
from dataclasses import replace
from pathlib import Path

sys.dont_write_bytecode = True
PLAIN = Path(__file__).resolve().parent.parent / "brisk-toad-blender-delivery-van-2026-12-14"
sys.path.insert(0, str(PLAIN))

import van  # noqa: E402

plain = van.police.script(PLAIN / "delivery_van.py", "delivery_van")
# From `art/events/unmarked_van*.svg`.
PAINT, ROOF, GLASS, INSIDE = "4a4e56", "5a5f68", "191b21", "141419"
UNMARKED = replace(
    plain.DELIVERY, paint=PAINT, roof=ROOF, ribs="50555e", glass=GLASS, rear_window=INSIDE, blinker=PAINT
)


def build():
    root = van.build(UNMARKED)
    inside = van.car.material("inside", INSIDE, flat=True)
    van.on_side(
        UNMARKED, root, "open_door", plain.RIGHT, (-9.0, 5.6), (van.car.SILL + 2.8, UNMARKED.height - 2.4), inside
    )
    return root


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="unmarked_van.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size (16)")
    parser.add_argument("--blend", type=Path, help="also save the scene as this .blend file")
    van.render("unmarked_van", build, plain.CANVASES, parser.parse_args(given))


main()
