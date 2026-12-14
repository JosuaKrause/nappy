"""The plain delivery van (`delivery_van.py`, the record brisk-toad-velvet-swan) with glass in its rear windows, which
are black there. The glass is the crowd's cars'.

    blender --background --factory-startup --python plain_van.py -- --out DIR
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


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="plain_van.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size (16)")
    parser.add_argument("--blend", type=Path, help="also save the scene as this .blend file")
    van.render("delivery_van", plain.build, plain.CANVASES, parser.parse_args(given))


main()
