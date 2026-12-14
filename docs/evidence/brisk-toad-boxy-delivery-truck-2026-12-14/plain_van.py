"""The plain delivery van (`delivery_van.py`, the record brisk-toad-velvet-swan) with glass in its rear windows, which
are black there, and with a parcel as a sign on its sides if asked for.

    blender --background --factory-startup --python plain_van.py -- --out DIR [--parcel]

The glass is the crowd's cars'. The parcel stands behind the sliding door on the right side, over the rail, and at the
same place on the left.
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
plain.DELIVERY = replace(plain.DELIVERY, rear_window=van.car.GLASS)
EDGE, PARCEL, TAPE = "4f3a2c", "b98d5a", "e3c795"


def parcel(root):
    """The sign: a parcel with a dark edge and a strip of tape."""
    edge, card, tape = (van.car.material("parcel", code, flat=True) for code in (EDGE, PARCEL, TAPE))
    for side in (-1.0, 1.0):
        van.on_side(plain.DELIVERY, root, "edge", side, (-17.4, -7.0), (10.8, 21.2), edge, 0.2)
        van.on_side(plain.DELIVERY, root, "card", side, (-16.4, -8.0), (11.9, 20.1), card, 0.25)
        van.on_side(plain.DELIVERY, root, "tape", side, (-13.3, -11.1), (16.2, 20.1), tape, 0.3)


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="plain_van.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size (16)")
    parser.add_argument("--blend", type=Path, help="also save the scene as this .blend file")
    parser.add_argument("--parcel", action="store_true", help="put the parcel on both sides")
    options = parser.parse_args(given)

    def build():
        root = plain.build()
        if options.parcel:
            parcel(root)
        return root

    van.render("delivery_van", build, plain.CANVASES, options)


main()
