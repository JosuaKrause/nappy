"""Writes who stands where round the crash and what picture each shows when, 50 ms apart, for `shots.gd`: `people.json` beside the pictures
that `people.py` of `brisk-toad-crash-with-people-2026-12-14` made.

    uv run python arguing.py --scene FOLDER --people DIR

`--scene` is that record's folder, of pull request #2342, whose `scene.py` has the argument. The drivers stand where it has them, on the road
past the end of the wreck; those who look on stand in the middle of the lane that is open on each sidewalk of today's streets.
"""

import argparse
import json
import sys
from pathlib import Path

STEP = 50
WAYS = {"north-south": "up", "east-west": "across"}
LOOKING = {"north-south": {"phone": (-104.0, 14.0), "mouth": (104.0, -12.0)}, "east-west": {"phone": (6.0, 88.0), "mouth": (-4.0, -72.0)}}


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--scene", type=Path, required=True)
    parser.add_argument("--people", type=Path, required=True)
    options = parser.parse_args()
    sys.dont_write_bytecode = True
    sys.path.insert(0, str(options.scene.resolve()))
    import scene

    scene.at("real")
    report = json.loads((options.people / "report.json").read_text())
    rounds = {who: list(steps) for who, steps in scene.LOOKING_ON.items()}
    rounds["red driver"] = [(red, long) for red, _blue, long in scene.ARGUMENT]
    rounds["blue driver"] = [(blue, long) for _red, blue, long in scene.ARGUMENT]
    count = round(sum(long for *_which, long in scene.ARGUMENT) / STEP)
    table = {"pictures": count}
    for street, way in WAYS.items():
        table[way] = []
        for who, steps in rounds.items():
            shown, ends, at = [], [], 0
            for name, long in steps:
                at += long
                ends.append((at, name))
            for n in range(count):
                name = next((name for end, name in ends if n * STEP < end), ends[-1][1])
                shown.append(report["poses"][who][street][name])
            mirrored = str(scene.SEEN[street][who][1])
            table[way].append({"at": LOOKING[street].get(who) or scene.PLACES[street][who], "anchor": report["anchor"][mirrored],
                               "shadow": report["shadow"]["anchor"], "shows": shown})  # fmt: skip
    (options.people / "people.json").write_text(json.dumps(table) + "\n")
    print(count, "pictures")


if __name__ == "__main__":
    main()
