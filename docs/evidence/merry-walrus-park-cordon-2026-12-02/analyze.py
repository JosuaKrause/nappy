"""The resistance and events buckets at the park cordon's named ticks, per windowed run, from the frame records.

  python3 analyze.py RUNS_DIR...   (each a measure.py output directory)

Per run: the three frames with the most `resistance_usec` after the first second of the day (physics
tick, resistance ms, events ms, whole frame ms); for each tick the headless laps name for the seed
(`NAMED_TICKS`), the frame within 40 physics ticks of it with the most resistance time (the record's
tick is the running sum of `physics_steps`, near the headless tick), its resistance, its events and
its whole frame; the count of frames whose resistance bucket is over 2 ms; and the dawn's cost, the
`day N started in X ms` line of the log.
"""

import gzip
import json
import re
import sys
from pathlib import Path

NAMED_TICKS = {4242: [383, 614, 624], 1234: [1068, 1204, 1214], 67: [2286, 2296, 2422]}


def main(dirs):
    print("| run | label | load/core | dawn ms | resistance over 2 ms | top resistance frames: tick, resistance ms, events ms, frame ms | at the named ticks: tick, resistance ms, events ms, frame ms |")
    print("|---|---|---:|---:|---:|---|---|")
    for directory in dirs:
        base = Path(directory)
        for entry in json.loads((base / "results.json").read_text()):
            label = entry["label"]
            data = json.loads(gzip.decompress((base / f"{label}.record.json.gz").read_bytes()))
            cols, rows = data["columns"], data["rows"]
            steps, res, ev, fr, st = (cols.index(c) for c in ("physics_steps", "resistance_usec", "events_usec", "frame_usec", "start_usec"))
            total, tick = 0, []
            for row in rows:
                total += row[steps]
                tick.append(total)
            first = rows[0][st]
            late = [i for i, r in enumerate(rows) if r[st] - first > 1_000_000]
            top = sorted(late, key=lambda i: -rows[i][res])[:3]
            over = sum(1 for i in late if rows[i][res] > 2000)
            cells = []
            for want in NAMED_TICKS[entry["seed"]]:
                near = [i for i in late if abs(tick[i] - want) <= 40]
                at = max(near, key=lambda i: rows[i][res]) if near else None
                cells.append(f"{want}: {tick[at]}, {rows[at][res] / 1000:.1f}, {rows[at][ev] / 1000:.1f}, {rows[at][fr] / 1000:.1f}" if at is not None else f"{want}: -")
            log = (base / f"{label}.log").read_text(errors="replace")
            dawn = re.search(r"day \d+ started in (\d+) ms", log)
            load = (entry.get("machine_before") or {}).get("load_per_core")
            tops = "; ".join(f"{tick[i]}, {rows[i][res] / 1000:.1f}, {rows[i][ev] / 1000:.1f}, {rows[i][fr] / 1000:.1f}" for i in top)
            print(f"| {base.name} | {label} | {load} | {dawn.group(1) if dawn else '?'} | {over} | {tops} | {'; '.join(cells)} |")


if __name__ == "__main__":
    main(sys.argv[1:])
