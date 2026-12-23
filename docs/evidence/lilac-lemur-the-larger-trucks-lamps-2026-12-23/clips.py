"""Makes the clips of the larger fire truck's lamps, with four and with two on each corner of its cab.

    uv run python clips.py --renders DIR --cuts DIR [--out DIR]

`--renders` is where `render.sh` wrote and `--cuts` where `cut_lamps.py` of the flashing lamps did, each a folder `4`
and a folder `2`. How a lamp is laid over a vehicle and how a clip is written are that folder's `compose.py`.
"""

import argparse
import importlib.util
from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent.parent
FOUND = importlib.util.spec_from_file_location(
    "compose", HERE.parent / "lilac-lemur-flashing-lights-2026-12-22" / "compose.py"
)
assert FOUND and FOUND.loader
compose = importlib.util.module_from_spec(FOUND)
FOUND.loader.exec_module(compose)

# The order in which the lamps of the roof come on, by how many a corner has, numbered from left to right as one looks
# at the truck's front.
ORDER = {4: "5 7 4 2 6 8 3 1", 2: "3 2 4 1"}
PAIRS = ("m_left m_right", "front_left front_right", "rear_red rear_blue")
# Seconds a lamp of the row is on, and one of a pair. The second is a multiple of the first, so that everything changes
# on one beat and every picture of a clip lasts as long as the next.
TURN, PAIR = 0.1, 0.3
LONG = 2.4  # seconds in which the rows and the pairs all come round
# The part of each picture the close clip shows: from the left, from the top, how wide and how high.
CLOSE = {"south-east": (76, 58, 98, 88), "south": (0, 96, 74, 84), "north-west": (102, 80, 80, 88)}


def truck(renders, cuts, corner):
    """The truck with `corner` lamps on each corner."""
    return compose.Vehicle(
        ((TURN, ORDER[corner], compose.SHORT), *((PAIR, pair, compose.OFF) for pair in PAIRS)),
        compose.cached(lambda way: compose.opened(renders / str(corner) / "dark" / f"fire_truck_{way}.png")),
        compose.cached(lambda way, lamp: compose.opened(cuts / str(corner) / f"fire_truck_{way}_{lamp}.png")),
    )


def her():
    """Her, on a piece of the road."""
    made = Image.open(ROOT / "art" / "illustrated" / "mother" / "run_south_0.png").convert("RGBA")
    made = made.crop(made.getbbox())
    stands = Image.new("RGBA", (made.width + 12, made.height + 6), (*compose.ROAD, 255))
    stands.alpha_composite(made, (8, 0))
    return stands


def main():
    parser = argparse.ArgumentParser(prog="clips.py", description=__doc__)
    parser.formatter_class = argparse.RawDescriptionHelpFormatter
    parser.add_argument("--renders", type=Path, required=True, help="where render.sh wrote")
    parser.add_argument("--cuts", type=Path, required=True, help="where cut_lamps.py wrote")
    parser.add_argument("--out", type=Path, default=HERE, help="the folder the clips go to (this one)")
    options = parser.parse_args()
    compose.HERE = options.out
    options.out.mkdir(parents=True, exist_ok=True)
    kinds = [
        (f"{letter}, {said} on each side", truck(options.renders, options.cuts, corner))
        for letter, said, corner in (("A", "four", 4), ("B", "two", 2))
    ]
    beside_it = her()

    def whole(vehicle, seconds):
        return compose.beside([beside_it, *(vehicle.at(way, seconds) for way in CLOSE)], 2)

    def close(vehicle, seconds):
        parts = []
        for way, (left, top, wide, high) in CLOSE.items():
            parts.append(vehicle.at(way, seconds).crop((left, top, left + wide, top + high)))
        return compose.beside(parts, 4)

    for name, said, picture in (
        ("whole", "As large as on the screen", whole),
        ("close", "Twice as large as on the screen", close),
    ):

        def scene(seconds, said=said, picture=picture):
            return compose.stacked([(f"{said}: {what}", picture(vehicle, seconds)) for what, vehicle in kinds])

        compose.clip(f"larger-truck-{name}-true-speed.webp", scene, LONG, TURN)
        compose.clip(f"larger-truck-{name}-quarter-speed.webp", scene, LONG, TURN, 4)


if __name__ == "__main__":
    main()
