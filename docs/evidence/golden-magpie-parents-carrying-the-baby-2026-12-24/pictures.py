"""Makes the game's pictures of both parents carrying the baby from what `carry.py` rendered.

    uv run python pictures.py --made DIR --out DIR [--run-pictures 16]

`--made` holds `mother/` and `father/` with their `report.json`. Written are `<parent>-carrying/<gait>_<way>_<n>.png`, as
the game names them, and `pictures.json` with the canvases, the ground point and the bytes in memory. Each picture is the
render's `SCALE` by `SCALE` pixels averaged into one, as the pictures of the parents pushing are. A way has one canvas for
all of its pictures, the narrowest that holds them with the ground in the middle; every canvas has the same height.
"""

import argparse
import json
from pathlib import Path

from PIL import Image

SCALE = 16
WAYS = {
    "east": "side",
    "south-east": "front_diagonal",
    "south": "front",
    "south-west": "front_diagonal_west",
    "west": "side_west",
    "north-west": "back_diagonal_west",
    "north": "back",
    "north-east": "back_diagonal",
}
RENDERED = {"stand": 1, "walk": 32, "run": 32}


class Parent:
    """One parent's pictures at the game's size, each with the pixel that stands on the ground."""

    def __init__(self, folder, name):
        self.folder, self.name, self.made = folder / name, name, {}
        self.told = json.loads((self.folder / "report.json").read_text())
        self.canvas = self.told["her canvas"]

    def picture(self, way, gait, n=0):
        if (way, gait, n) not in self.made:
            large = Image.open(self.folder / f"{self.name}_{gait}_{WAYS[way]}_{n}@{SCALE}x.png").convert("RGBa")
            size = (large.width // SCALE, large.height // SCALE)
            self.made[way, gait, n] = large.resize(size, Image.Resampling.BOX).convert("RGBA")
        return self.made[way, gait, n]

    def ground(self, way):
        return self.canvas[WAYS[way]][1]

    def reach(self, way, counts):
        """How far the pictures go from the ground point: aside, up and down."""
        x, y = self.ground(way)
        boxes = [self.picture(way, gait, n).getchannel("A").getbbox() for gait, count in counts.items() for n in kept(gait, count)]
        return max(max(x - b[0], b[2] - x) for b in boxes), max(y - b[1] for b in boxes), max(b[3] - y for b in boxes)


def kept(gait, count):
    """Which of the rendered pictures the game has, evenly spaced from the first."""
    return range(0, RENDERED[gait], RENDERED[gait] // count)


def main():
    parser = argparse.ArgumentParser(prog="pictures.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--made", type=Path, required=True, help="what carry.py wrote, mother/ and father/")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--run-pictures", type=int, choices=[8, 16, 32], default=16, help="pictures of the run's cycle (16)")
    options = parser.parse_args()
    counts = {"stand": 1, "walk": 32, "run": options.run_pictures}
    parents = [Parent(options.made, name) for name in ("mother", "father")]
    reaches = {(p.name, way): p.reach(way, counts) for p in parents for way in WAYS}
    up, down = max(r[1] for r in reaches.values()), max(r[2] for r in reaches.values())
    told = {"height": up + down, "below the ground": down, "parents": {}}
    for p in parents:
        folder = options.out / f"{p.name}-carrying"
        folder.mkdir(parents=True, exist_ok=True)
        size, wide = 0, {}
        for way in WAYS:
            (x, y), half = p.ground(way), reaches[p.name, way][0]
            wide[way] = 2 * half
            for gait, count in counts.items():
                for n, rendered in enumerate(kept(gait, count)):
                    name = f"stand_{way}" if gait == "stand" else f"{gait}_{way}_{n}"
                    made = p.picture(way, gait, rendered).crop((x - half, y - up, x + half, y + down))
                    made.save(folder / f"{name}.png", optimize=True)
                    box = made.getchannel("A").getbbox()
                    size += (box[2] - box[0] + 2) * (box[3] - box[1] + 2) * 4
        told["parents"][p.name] = {"pictures": 8 * sum(counts.values()), "width by way": wide, "bytes in memory, cut to what is drawn": size}
    (options.out / "pictures.json").write_text(json.dumps(told, indent=1) + "\n")
    print(json.dumps(told))


if __name__ == "__main__":
    main()
