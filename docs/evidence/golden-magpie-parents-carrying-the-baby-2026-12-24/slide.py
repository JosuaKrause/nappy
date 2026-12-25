"""Says how far a standing foot moves over the ground in what `planted.gd` wrote down of the running game.

    uv run python slide.py --rows FILE [FILE ...] --feet-mother FILE --feet-father FILE [--json FILE]

A standing is one foot over the frames in a row that show it down, at one gait and one way, at the full speed of that
gait with her body moving as it does that way (a frame at which a wall holds her, or bends her way, ends the stretch); the first and last standing of
each such stretch are left out, since a turn or a start cuts them. Its stray is how far
apart the two furthest places of the foot on the ground are, in the game's pixels. Printed per file, gait and way: how
many standings, the mean and the worst stray, and the most the foot moves from one frame to the next.
"""

import argparse
import itertools
import json
import math
import statistics
from pathlib import Path

VIEW = {
    "east": "side", "south-east": "front_diagonal", "south": "front", "south-west": "front_diagonal_west",
    "west": "side_west", "north-west": "back_diagonal_west", "north": "back", "north-east": "back_diagonal",
}
BELOW = {"carrying": 7.0, "pushing": 6.0}  # `CarryingFigure.BELOW_THE_GROUND`, `PushingFigure.PARENT_BELOW_THE_GROUND`
FULL = {"walk": 124.2, "run": 226.8}  # `Tuning.WALK_SPEED` and `RUN_SPEED`, px of ground a second
STILL = 1.0  # px of the screen in one tick: a full walk up the screen is about 2
ASTRAY = 0.5  # px of the screen in one tick off her usual move that way: further, and something bends or holds her


def parts(source):
    """`illustrated/mother-carrying/walk_south-east_5` as (mother, carrying, walk, south-east, 5)."""
    _root, folder, name = source.split("/")
    who, _dash, rig = folder.partition("-")
    pieces = name.split("_")
    if pieces[0] == "stand":
        return who, rig or "pushing", "stand", pieces[1], 0
    return who, rig or "pushing", pieces[0], pieces[1], int(pieces[2])


def standings(rows, feet):
    """The strays and the largest moves of every whole standing, by (gait, way)."""
    found = {}
    # Two frames back is one tick: she goes as she usually goes that way unless a wall holds her or bends her way,
    # whatever speed she is said to have.
    went = []
    for index, row in enumerate(rows):
        back = rows[index - 2]["body"] if index >= 2 else row["body"]
        went.append((row["body"][0] - back[0], row["body"][1] - back[1]))
    usual = {}
    for row, far in zip(rows, went, strict=True):
        _who, _rig, gait, way, _n = parts(row["picture"])
        if gait != "stand" and row["speed"] >= 0.98 * FULL[gait] and math.hypot(*far) > STILL:
            usual.setdefault((gait, way), []).append(far)
    usual = {key: tuple(statistics.median(axis) for axis in zip(*values, strict=True)) for key, values in usual.items()}
    keyed, stretch = [], 0
    for row, far in zip(rows, went, strict=True):
        who, rig, gait, way, n = parts(row["picture"])
        if gait == "stand" or row["speed"] < 0.98 * FULL[gait] or math.hypot(*far) <= STILL or math.dist(far, usual[gait, way]) > ASTRAY:
            stretch += 1
            continue
        keyed.append(((stretch, row["step"], gait, way), who, rig, n, row))
    for key, group in itertools.groupby(keyed, key=lambda item: item[0]):
        _stretch, _step, gait, way = key
        group = list(group)
        who, rig = group[0][1], group[0][2]
        table = feet[who][gait]["views"][VIEW[way]]
        count = 8 if rig == "pushing" and gait == "run" else len(table)
        for foot in "RL":
            runs, run = [], []
            for _key, _who, _rig, n, row in group:
                down = table[n * len(table) // count].get(foot)
                if down is None:
                    if run:
                        runs.append(run)
                        run = []
                    continue
                run.append((row["x"] + down["spot"][0], row["y"] - BELOW[rig] + down["spot"][1]))
            if run:
                runs.append(run)
            for spots in runs[1:-1]:
                stray = max(math.dist(a, b) for a in spots for b in spots)
                moves = max((math.dist(a, b) for a, b in itertools.pairwise(spots)), default=0.0)
                found.setdefault((gait, way), []).append((stray, moves))
    return found


def main():
    parser = argparse.ArgumentParser(prog="slide.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--rows", type=Path, nargs="+", required=True)
    parser.add_argument("--feet-mother", type=Path, required=True)
    parser.add_argument("--feet-father", type=Path, required=True)
    parser.add_argument("--json", type=Path, help="write the table here too")
    options = parser.parse_args()
    feet = {"mother": json.loads(options.feet_mother.read_text()), "father": json.loads(options.feet_father.read_text())}
    told = {}
    for path in options.rows:
        rows = json.loads(path.read_text())
        for (gait, way), values in sorted(standings(rows, feet).items()):
            strays = [v[0] for v in values]
            line = {"standings": len(values), "stray mean": round(sum(strays) / len(strays), 2), "stray worst": round(max(strays), 2), "one frame": round(max(v[1] for v in values), 2)}
            told.setdefault(path.stem, {})[f"{gait} {way}"] = line
            print(f"{path.stem:28} {gait:4} {way:10} n={line['standings']:3} mean {line['stray mean']:5.2f} worst {line['stray worst']:5.2f} frame {line['one frame']:5.2f}")
    if options.json:
        options.json.write_text(json.dumps(told, indent=1) + "\n")


if __name__ == "__main__":
    main()
