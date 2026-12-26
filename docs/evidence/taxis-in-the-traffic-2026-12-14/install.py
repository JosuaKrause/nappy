"""Installs the taxi's ten pictures from the busy-koala model's renders into the game's folder.

    uv run python docs/evidence/taxis-in-the-traffic-2026-12-14/install.py --renders DIR

DIR is where `taxi.py` of `docs/evidence/busy-koala-blender-taxi-2026-12-14/` wrote its pictures with
`--kind plain` (the taxi whose sign is the pale cream of a lit one, which the game's light dims at dusk). Of everything
that script writes, the game takes the white body and the trim of each of the five views and nothing else: the wheels
and the long shadows are the crowd car's own. Each picture is copied byte for byte into `art/illustrated/crowd-taxi/`,
and the script stops when a picture is not on the canvas its view draws on (the crowd car's, but for two rows more over
the side, where the sign stands over the roof's far edge).
"""

import argparse
import shutil
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
INTO = ROOT / "art" / "illustrated" / "crowd-taxi"
CROWD = ROOT / "art" / "illustrated" / "svg-transfer" / "crowd"
VIEWS = ("front", "back", "side", "front_diagonal", "back_diagonal")
SIDE_IS_TALLER_BY = 2


def size(path: Path) -> tuple[int, int]:
    """The width and height of a PNG, from its header."""
    head = path.read_bytes()[:24]
    return struct.unpack(">II", head[16:24])


def main() -> int:
    parser = argparse.ArgumentParser(prog="install.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--renders", type=Path, required=True, help="the folder taxi.py wrote its pictures to")
    options = parser.parse_args()
    INTO.mkdir(parents=True, exist_ok=True)
    for view in VIEWS:
        crowd = size(CROWD / f"car_{view}_body.png")
        wanted = (crowd[0], crowd[1] + (SIDE_IS_TALLER_BY if view == "side" else 0))
        for part, source in (("body", options.renders / f"taxi_{view}_body.png"), ("trim", options.renders / "plain" / f"taxi_{view}_trim.png")):
            if size(source) != wanted:
                print(f"{source} is {size(source)} and the {view} view draws on {wanted}", file=sys.stderr)
                return 1
            shutil.copyfile(source, INTO / f"taxi_{view}_{part}.png")
    print(f"10 pictures in {INTO.relative_to(ROOT)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
