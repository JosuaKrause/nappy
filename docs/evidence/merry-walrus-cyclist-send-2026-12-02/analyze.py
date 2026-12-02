"""The events' bucket at the cyclist's sending ask, per windowed run, from the frame records.

  python3 analyze.py RUNS_DIR...   (each a measure.py output directory)

Per run: the three frames with the most `events_usec` after the first second of the day, each with
its physics tick (the running sum of `physics_steps`), the events bucket and the whole frame; the
frame nearest the ask's known tick; and the dawn's cost, the `day N started in X ms` line of the
log. The ask's tick by day and seed is the headless lap's (day 11 seed 67 713, day 14 seed 4242 1163,
the ask that refuses after a stretch with none), the record's tick being near it.
"""

import gzip
import json
import re
import sys
from pathlib import Path

ASK_TICK = {(11, 67): 713, (14, 4242): 1163}


def ticks(rows, cols):
    steps = cols.index("physics_steps")
    total = 0
    out = []
    for row in rows:
        total += row[steps]
        out.append(total)
    return out


def main(dirs):
    print("| run | label | load/core | dawn ms | ask tick | events at it (ms) | frame at it (ms) | top events frames: tick, events ms, frame ms |")
    print("|---|---|---:|---:|---:|---:|---:|---|")
    for directory in dirs:
        base = Path(directory)
        results = json.loads((base / "results.json").read_text())
        for entry in results:
            label = entry["label"]
            data = json.loads(gzip.decompress((base / f"{label}.record.json.gz").read_bytes()))
            cols = data["columns"]
            rows = data["rows"]
            tick = ticks(rows, cols)
            events = cols.index("events_usec")
            frame = cols.index("frame_usec")
            start = cols.index("start_usec")
            first = rows[0][start]
            late = [i for i, r in enumerate(rows) if r[start] - first > 1_000_000]
            top = sorted(late, key=lambda i: -rows[i][events])[:3]
            want = ASK_TICK[(entry["day"], entry["seed"])]
            near = [i for i in late if abs(tick[i] - want) <= 40]
            at = max(near, key=lambda i: rows[i][events]) if near else None
            log = (base / f"{label}.log").read_text(errors="replace")
            dawn = re.search(r"day \d+ started in (\d+) ms", log)
            load = (entry.get("machine_before") or {}).get("load_per_core")
            tops = "; ".join(f"{tick[i]}, {rows[i][events] / 1000:.1f}, {rows[i][frame] / 1000:.1f}" for i in top)
            print(f"| {base.name} | {label} | {load} | {dawn.group(1) if dawn else '?'} | {tick[at] if at is not None else '-'} | "
                  f"{rows[at][events] / 1000:.1f} | {rows[at][frame] / 1000:.1f} | {tops} |"
                  if at is not None else f"| {base.name} | {label} | {load} | {dawn.group(1) if dawn else '?'} | - | - | - | {tops} |")


if __name__ == "__main__":
    main(sys.argv[1:])