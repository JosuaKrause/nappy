"""Day 10's units drawn along the neighbor's walk, main against the change: from each windowed run's frame
record, the frame of the touch (the frame with the largest `resistance` bucket: `ResistanceDirector._begin_step()`
placing the neighbor's task is the largest call of the resistance bucket on day 10), every bucket of that frame
and their sum with the rig's (a `--route` record's `rig` bucket is the walker's own cost and nothing in play:
`tools/decisions.sh merry-walrus-coral-lynx`), the run's three largest frames, and the dawn's cost read off the log.

  python3 analyze.py DIR...      (each a directory measure.py wrote: *.record.json.gz, *.machine-before.json, *.log)
"""
import gzip
import json
import re
import sys
from pathlib import Path

START_FRAMES = 60
BUCKETS = ["physics_rest", "physics_tail", "process_rest", "scenery", "crowd", "influence", "events", "cues",
           "draw", "render", "wait", "rig", "resistance", "unit_draw"]


def rows_of(path):
    data = json.loads(gzip.decompress(Path(path).read_bytes()))
    columns = data["columns"]
    return [dict(zip(columns, row)) for row in data["rows"]]


def ms(value):
    return round(value / 1000, 1)


def describe(path):
    rows = rows_of(path)
    # The record's first frames are the start's own (the first frame of a record is the debug
    # readout's and the walker's first plan); the touch is the largest resistance frame after them.
    settled = list(range(START_FRAMES, len(rows)))
    touch = max(settled, key=lambda i: rows[i]["resistance_usec"])
    frames = sorted(range(len(rows)), key=lambda i: -rows[i]["frame_usec"])[:3]
    row = rows[touch]
    buckets = {name: ms(row[name + "_usec"]) for name in BUCKETS}
    log = Path(str(path).replace(".record.json.gz", ".log"))
    started = None
    if log.exists():
        found = re.findall(r"day 10 started in (\d+) ms", log.read_text(errors="replace"))
        started = int(found[-1]) if found else None
    return {
        "run": Path(path).name.replace(".record.json.gz", ""),
        "frames": len(rows),
        "touch_tick_frame": touch,
        "touch_resistance_ms": ms(row["resistance_usec"]),
        "touch_events_ms": ms(row["events_usec"]),
        "touch_unit_draw_ms": ms(row["unit_draw_usec"]),
        "touch_frame_ms": ms(row["frame_usec"]),
        "touch_buckets_ms": buckets,
        "touch_buckets_sum_with_rig_ms": round(sum(buckets.values()), 1),
        "touch_buckets_sum_without_rig_ms": round(sum(buckets.values()) - buckets["rig"], 1),
        "largest_frames_ms": [ms(rows[i]["frame_usec"]) for i in frames],
        "largest_frame_resistance_ms": [ms(rows[i]["resistance_usec"]) for i in frames],
        "over_25ms": sum(1 for r in rows if r["frame_usec"] > 25000),
        "day_started_in_ms": started,
    }


def main():
    results = []
    for directory in sys.argv[1:]:
        for record in sorted(Path(directory).glob("*.record.json.gz")):
            entry = describe(record)
            before = json.loads(Path(str(record).replace(".record.json.gz", ".machine-before.json")).read_text())
            entry["load_per_core_before"] = before.get("load_per_core")
            entry["quiet_before"] = before.get("quiet")
            entry["set"] = Path(directory).name
            results.append(entry)
    for entry in results:
        print(json.dumps(entry))
    by = {}
    for entry in results:
        key = (entry["set"].split("-", 1)[1], entry["run"].split("-")[2])
        by.setdefault(key, []).append(entry)
    print()
    for (which, seed), entries in sorted(by.items()):
        print(which, seed,
              "touch resistance ms", [e["touch_resistance_ms"] for e in entries],
              "touch events ms", [e["touch_events_ms"] for e in entries],
              "touch frame ms", [e["touch_frame_ms"] for e in entries],
              "buckets with rig ms", [e["touch_buckets_sum_with_rig_ms"] for e in entries],
              "day started ms", [e["day_started_in_ms"] for e in entries])


main()
