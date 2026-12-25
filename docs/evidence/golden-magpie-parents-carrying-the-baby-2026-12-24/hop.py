"""Says how far the whole parent hops beside the camera, and how far they tremble where something holds them, in what
`planted.gd` wrote down of the running game in a window (its frames drawn between two ticks, as they are when played).

    uv run --with numpy python hop.py --rows FILE [FILE ...] --art DIR [--json FILE]

**In the open**: a stretch is one gait and one way at the full speed of that gait, at least 25 frames long, with the body
moving. `place` is where the screen shows the ground point the parent is drawn on, `head` the middle of the top of the
picture drawn there (`--art` is the checkout's `art/`), and `body` what `place` would be if nobody were planted. Each is told
as how far it strays from its own smooth course (a curve of the fifth degree through the stretch, which is the camera's
easing) from end to end, along the way they go, in px of the screen; the worst stretch. Last it prints, for a parent and a
gait, the middle and the range of `place` over the ways and places **where the camera is steady itself: `body` at most 2 px**
(`STEADY`). Elsewhere the camera's own easing, or something they brush, is in the number too.

**Held**: the frames in which the legs go on and the body moves neither since the frame before nor until the next one (under
0.05 px of the game); the one frame in which it comes to stand or sets off again is a step of the walk and not told here.
Told is how far from the body the parent is drawn over a script's step, from end to end, in px of the game. **Along
something**: the frames in which the body goes another way than the legs, by more than 20 degrees; told is how far the parent
is drawn aside of the way the body goes, from end to end, in px of the game.
"""

import argparse
import functools
import itertools
import json
import math
import statistics
from pathlib import Path

import numpy as np
from PIL import Image

FULL = {"walk": 124.2, "run": 226.8}  # `Tuning.WALK_SPEED` and `RUN_SPEED`, px of ground a second
WAYS = {"east": (1, 0), "south-east": (1, 1), "south": (0, 1), "south-west": (-1, 1), "west": (-1, 0), "north-west": (-1, -1), "north": (0, -1), "north-east": (1, -1)}
LEAST = 25
STEADY = 2.0  # px of the screen that `body` may stray for a stretch to count in the summary
BELOW = {"carrying": 7.0, "pushing": 6.0}  # `CarryingFigure.BELOW_THE_GROUND`, `PushingFigure.PARENT_BELOW_THE_GROUND`


@functools.cache
def head(art, source):
    """The middle of the head's rows from the picture's middle, in the game's pixels."""
    solid = np.asarray(Image.open(art / f"{source}.png").convert("RGBA"))[..., 3] > 128
    top = int(np.flatnonzero(solid.any(axis=1))[0])
    rows = [np.flatnonzero(row) for row in solid[top + 2 : top + 10]]
    return float(np.mean([(row[0] + row[-1] + 1) / 2 for row in rows])) - solid.shape[1] / 2


def strays(values):
    """How far `values`, one for a frame, stray from their smooth course, from end to end."""
    frames = np.arange(len(values)) / len(values)
    off = values - np.polyval(np.polyfit(frames, values, 5), frames)
    return float(off.max() - off.min())


def moved(row, before):
    return math.dist(row["body"], before["body"])


def drawn_aside(row, before):
    """How far aside of the body's way the parent is drawn, where that is not the way the legs go; None elsewhere."""
    went = np.subtract(row["body"], before["body"])
    if np.hypot(*went) < 0.5:
        return None
    went = went / np.hypot(*went)
    legs = np.array(WAYS[row["picture"].split("/")[-1].split("_")[1]], dtype=float)
    if went @ legs / np.hypot(*legs) > math.cos(math.radians(20.0)):
        return None
    off = np.subtract((row["x"], row["y"]), row["body"])
    return float(off @ (-went[1], went[0]) - BELOW["carrying" if "-carrying" in row["picture"] else "pushing"] * went[0])


def main():
    parser = argparse.ArgumentParser(prog="hop.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--rows", type=Path, nargs="+", required=True)
    parser.add_argument("--art", type=Path, required=True)
    parser.add_argument("--json", type=Path, help="write the table here too")
    options = parser.parse_args()
    told, folders = {}, {}
    for path in options.rows:
        rows = json.loads(path.read_text())
        folders[path.stem] = rows[0]["picture"].split("/")[1]
        found = told.setdefault(path.stem, {"open": {}, "held": {}, "along": {}})
        keyed = []
        for before, row in itertools.pairwise(rows):
            gait, way = row["picture"].split("/")[-1].split("_")[:2]
            going = gait in FULL and row["speed"] >= 0.98 * FULL[gait] and moved(row, before) > 0.5
            keyed.append(((row["step"], gait, way, going), row))
        for (_step, gait, way, going), group in itertools.groupby(keyed, key=lambda item: item[0]):
            stretch = [row for _key, row in group]
            if not going or len(stretch) < LEAST:
                continue
            along = np.array(WAYS[way]) / math.hypot(*WAYS[way])
            heads = np.array([[2.0 * head(options.art, row["picture"]), 0.0] for row in stretch])
            place, body = (np.array([row[name] for row in stretch]) for name in ("seen", "seen_body"))
            line = {"place": strays(place @ along), "head": strays((place + heads) @ along), "body": strays(body @ along)}
            kept = found["open"].setdefault(f"{gait} {way}", dict.fromkeys(line, 0.0))
            for name, value in line.items():
                kept[name] = max(kept[name], round(value, 1))
        for (step, way), group in itertools.groupby(rows, key=lambda row: (row["step"], row["way"])):
            pairs = [(before, row) for before, row in itertools.pairwise(group) if row["speed"] > 5.0 and "/stand_" not in row["picture"]]
            aside = [found_aside for before, row in pairs if (found_aside := drawn_aside(row, before)) is not None]
            if len(aside) >= 3:
                found["along"][f"{step} {way}"] = {"frames": len(aside), "aside": round(max(aside) - min(aside), 2)}
            still = [row for (before, row), (_same, after) in itertools.pairwise(pairs) if max(moved(row, before), moved(after, row)) < 0.05]
            if len(still) < 3:
                continue
            off = np.array([[row["x"] - row["body"][0], row["y"] - row["body"][1]] for row in still])
            found["held"][f"{step} {way}"] = {"frames": len(still), "pictures": len({row["picture"] for row in still}), "trembles": round(float(np.hypot(*(off.max(axis=0) - off.min(axis=0)))), 2)}
        for name, line in sorted(found["open"].items()):
            print(f"{path.stem:26} {name:16} " + "  ".join(f"{key} {value:5.1f}" for key, value in line.items()))
        for kind in ("held", "along"):
            for name, line in found[kind].items():
                print(f"{path.stem:26} {kind} {name:12} {line}")
    steady = {}
    for name, found in told.items():
        for key, line in found["open"].items():
            if line["body"] <= STEADY:
                steady.setdefault((folders[name], key.split()[0]), []).append(line["place"])
    for (folder, gait), places in sorted(steady.items()):
        print(f"{folder} {gait}: {statistics.median(places):.2f} ({min(places)} to {max(places)}) over {len(places)}")
    if options.json:
        options.json.write_text(json.dumps(told, indent=1) + "\n")


if __name__ == "__main__":
    main()
