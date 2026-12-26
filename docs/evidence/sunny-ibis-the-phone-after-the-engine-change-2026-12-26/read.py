"""Prints what the records in this folder hold: python3 read.py"""

import glob
import gzip
import json
import os
import statistics

HERE = os.path.dirname(os.path.abspath(__file__))


def load(path):
    with gzip.open(path, "rt") as file:
        return json.load(file)


for path in sorted(glob.glob(os.path.join(HERE, "nappy-frames-*.json.gz"))):
    record = load(path)
    columns = record["columns"]
    rows = [dict(zip(columns, row)) for row in record["rows"]]
    print(os.path.basename(path), record["environment"]["build"])
    # The crowd's size tells the two halves of a walk apart: 200 people, then the 34 cars with them.
    for name, fewest, most in (("without cars", 0, 205), ("with 34 cars", 230, 10000)):
        part = [r for r in rows if fewest <= r["crowd_agents"] <= most and not r["opening_shot"]]
        seconds = sum(r["frame_usec"] for r in part) / 1e6
        steps = sum(r["physics_steps"] for r in part)
        crowd = [r["crowd_usec"] / r["physics_steps"] / 1000 for r in part if r["physics_steps"]]
        print(
            f"  {name}: {len(part)} pictures, {len(part) / seconds:.1f} a second, "
            f"speed {100 * steps / 30 / seconds:.0f} %, "
            f"crowd a step (median) {statistics.median(crowd):.1f} ms, "
            f"renderer a picture (median) "
            f"{statistics.median(r['render_usec'] for r in part) / 1000:.1f} ms"
        )

trial = load(os.path.join(HERE, "nappy-trial-4-runs-2026-12-26-05-06-25.json.gz"))
for run in trial["runs"]:
    print("trial run", run["run"], run["started"], "page", run["page_version"])
    for language, page in run["pages"].items():
        steps = ", ".join(f"{c['people']} people {c['step_ms']['middle']} ms" for c in page["counts"])
        print(
            f"  {language}: step {steps}; first thing seen {page['first_thing_seen_ms']} ms, "
            f"people there {page['all_pictures_there_ms']} ms"
        )
