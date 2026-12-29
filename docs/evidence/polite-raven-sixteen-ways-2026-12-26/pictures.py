"""Reduces what `between.py` rendered to the game's pictures of the eight ways between.

    uv run python pictures.py --her DIR --him DIR --her-walk DIR --him-walk DIR --strollers DIR --out DIR

`--her` and `--him` hold the standing and running renders, the two `-walk` folders the walk of 32. It writes `mother/`,
`father/` and `stroller/` beside the eight ways that `golden-magpie-parents-in-game-2026-12-14/pictures.py` makes, reduced by that
script's own functions, with the ground in the middle across and as far from the lower edge as in those eight. It
prints the stroller's place before the parent for each way, which `PushingFigure.STROLLER_PLACES` holds.
"""

import argparse
import json
import sys
from pathlib import Path

sys.dont_write_bytecode = True
GAME = Path(__file__).resolve().parent.parent / "golden-magpie-parents-in-game-2026-12-14"
sys.path.insert(0, str(GAME))
from pictures import SCALE, WHEELS, reduced  # noqa: E402

BETWEEN = {
    "east-south-east": "front_by_the_side",
    "south-south-east": "front_by_the_front",
    "south-south-west": "front_by_the_front_west",
    "west-south-west": "front_by_the_side_west",
    "west-north-west": "back_by_the_side_west",
    "north-north-west": "back_by_the_back_west",
    "north-north-east": "back_by_the_back",
    "east-north-east": "back_by_the_side",
}
PARENT, STROLLER = (40, 50), (44, 41)  # the canvases of `between.py`, the ground in their middle across


def main():
    parser = argparse.ArgumentParser(
        prog="pictures.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    for name in ("her", "him", "her-walk", "him-walk", "strollers"):
        parser.add_argument(f"--{name}", type=Path, required=True, help=f"the renders of {name}")
    parser.add_argument("--out", type=Path, required=True, help="the folder the three folders go to")
    options = parser.parse_args()
    shown = {name: {} for name in ("mother", "father", "stroller")}
    for way, view in BETWEEN.items():
        for name, folder, walk in (
            ("mother", options.her, options.her_walk),
            ("father", options.him, options.him_walk),
        ):
            shown[name][f"stand_{way}"] = folder / f"mother_stand_{view}_0@{SCALE}x.png", PARENT
            for n in range(8):
                shown[name][f"run_{way}_{n}"] = folder / f"mother_run_{view}_{n}@{SCALE}x.png", PARENT
            for n in range(32):
                shown[name][f"walk_{way}_{n}"] = walk / f"mother_walk_{view}_{n}@{SCALE}x.png", PARENT
        for n in range(WHEELS):
            file = way if n == 0 else f"{way}_{n}"
            shown["stroller"][file] = options.strollers / f"stroller_{view}_{n}@{SCALE}x.png", STROLLER
    for name, pictures in shown.items():
        (options.out / name).mkdir(parents=True, exist_ok=True)
        for file, (render, canvas) in pictures.items():
            reduced(render, canvas).save(options.out / name / f"{file}.png", optimize=True)
        print(f"{name}: {len(pictures)} pictures")
    offsets = json.loads((options.strollers / "report.json").read_text())["offsets"]
    print(json.dumps({way: offsets[view] for way, view in BETWEEN.items()}))


if __name__ == "__main__":
    main()
