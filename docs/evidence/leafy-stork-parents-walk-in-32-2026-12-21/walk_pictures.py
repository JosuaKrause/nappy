"""Reduces the walk of both parents, rendered in 32 pictures a cycle, to the pictures the game draws.

    uv run python walk_pictures.py --her DIR --him DIR --out DIR [--before DIR]

`--her` holds what `upright.py --gait walk --frames 32` wrote and `--him` what `his.py --gait walk --frames 32` wrote. It
writes `mother/walk_<way>_<0..31>.png` and `father/` beside it, on the canvases the game's pictures have. With `--before`,
a folder holding the walk of 8 pictures the game had (`mother/walk_east_0.png` and so on), it stops unless each of those is
every fourth of the 32, pixel for pixel: it is the same model, walking the same walk.
"""

import argparse
import json
import sys
from pathlib import Path

from PIL import Image

sys.dont_write_bytecode = True
GAME = Path(__file__).resolve().parent.parent / "golden-magpie-parents-in-game-2026-12-14"
sys.path.insert(0, str(GAME))
from pictures import SCALE, WAYS, place, reduced  # noqa: E402

PICTURES = 32


def main():
    parser = argparse.ArgumentParser(prog="walk_pictures.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--her", type=Path, required=True, help="the renders of upright.py")
    parser.add_argument("--him", type=Path, required=True, help="the renders of his.py")
    parser.add_argument("--out", type=Path, required=True, help="the folder mother/ and father/ go to")
    parser.add_argument("--before", type=Path, help="a folder with the walk of 8 pictures, to compare with")
    options = parser.parse_args()
    canvases = json.loads((GAME / "pictures.json").read_text())
    for name, folder in (("mother", options.her), ("father", options.him)):
        seen = json.loads((folder / "report.json").read_text())["her canvas"]
        (options.out / name).mkdir(parents=True, exist_ok=True)
        same = 0
        for way, view in WAYS.items():
            size, anchor = seen[view]
            canvas = (tuple(canvases[name][way]["canvas"]), tuple(canvases[name][way]["ground"]))
            for n in range(PICTURES):
                made = place(reduced(folder / f"mother_walk_{view}_{n}@{SCALE}x.png", size), anchor, canvas)
                made.save(options.out / name / f"walk_{way}_{n}.png", optimize=True)
                if options.before and n % 4 == 0:
                    old = Image.open(options.before / name / f"walk_{way}_{n // 4}.png").convert("RGBA")
                    if old.tobytes() != made.tobytes():
                        raise SystemExit(f"{name}: walk_{way}_{n // 4} of 8 is not picture {n} of 32")
                    same += 1
        print(f"{name}: {len(WAYS) * PICTURES} pictures" + (f", {same} of them the game's before, pixel for pixel" if same else ""))


if __name__ == "__main__":
    main()
