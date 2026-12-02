"""Day 10's neighbor start, main against the change: from each windowed run's frame record, the frame
of the touch (the frame with the largest `resistance` bucket: `ResistanceDirector._begin_step()` placing the
neighbor's task is the largest call of the resistance bucket on day 10) and the run's three largest frames.

  python3 analyze.py OUT_DIR...        (each a directory measure.py wrote: *.record.json.gz, *.machine-before.json)
"""
import gzip
import json
import sys
from pathlib import Path


def rows_of(path):
    data = json.loads(gzip.decompress(Path(path).read_bytes()))
    columns = data["columns"]
    return [dict(zip(columns, row)) for row in data["rows"]]


def describe(path):
    rows = rows_of(path)
    touch = max(range(len(rows)), key=lambda i: rows[i]["resistance_usec"])
    frames = sorted(range(len(rows)), key=lambda i: -rows[i]["frame_usec"])[:3]
    row = rows[touch]
    return {
        "run": Path(path).name.replace(".record.json.gz", ""),
        "frames": len(rows),
        "touch_frame": touch,
        "touch_resistance_ms": round(row["resistance_usec"] / 1000, 1),
        "touch_unit_draw_ms": round(row["unit_draw_usec"] / 1000, 1),
        "touch_frame_ms": round(row["frame_usec"] / 1000, 1),
        "largest_frames_ms": [round(rows[i]["frame_usec"] / 1000, 1) for i in frames],
        "largest_frame_resistance_ms": [round(rows[i]["resistance_usec"] / 1000, 1) for i in frames],
        "over_25ms": sum(1 for r in rows if r["frame_usec"] > 25000),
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
        key = (entry["set"].rsplit("-r", 1)[0], entry["run"].split("-")[2])
        by.setdefault(key, []).append(entry)
    print()
    for (which, seed), entries in sorted(by.items()):
        print(which, seed, "touch resistance ms", [e["touch_resistance_ms"] for e in entries],
              "touch frame ms", [e["touch_frame_ms"] for e in entries])


main()
