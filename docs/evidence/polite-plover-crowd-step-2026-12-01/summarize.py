"""Summarise the frame records in runs/: main against head, per day.

  python3 summarize.py            # prints the tables of README.md

A run's folder name says the revision (main or head) and the day. The tick frames are the frames that
ran one physics tick; a frame's length leaves out the dev route rig's own planning (`rig_usec`), and a
frame of the rig's 30 ms or more and the three after it are left out of every count, as the
polite-plover evidence does.
"""
import gzip
import json
import statistics
from pathlib import Path

RUNS = Path(__file__).parent / "runs"


def load(path):
    data = json.loads(gzip.decompress(path.read_bytes()))
    return data["columns"], data["rows"]


def run_rows():
    for record in sorted(RUNS.glob("*.record.json.gz")):
        name = record.name.split(".")[0]
        number, revision, day = name.split("-")
        before = json.loads(next(RUNS.glob(f"{name}.*machine-before.json")).read_text())
        after = json.loads(next(RUNS.glob(f"{name}.*machine-after.json")).read_text())
        columns, rows = load(record)
        col = {c: i for i, c in enumerate(columns)}
        skip = set()
        for i, row in enumerate(rows):
            if row[col["rig_usec"]] >= 30000:
                skip.update(range(i, i + 4))
        kept = [(i, r) for i, r in enumerate(rows) if i not in skip]
        frame = [(r[col["frame_usec"]] - r[col["rig_usec"]]) / 1000 for _, r in kept]
        ticks = [r for _, r in kept if r[col["physics_steps"]] == 1]
        crowd = [r[col["crowd_usec"]] / 1000 for r in ticks]
        agents = statistics.mean(r[col["crowd_agents"]] for r in ticks)
        yield {"revision": revision, "day": int(day[3:]), "run": name,
               "frames": len(frame), "ticks": len(ticks),
               "crowd_mean": statistics.mean(crowd), "crowd_median": statistics.median(crowd),
               "crowd_p95": sorted(crowd)[int(len(crowd) * 0.95)],
               "over_16_7": sum(f > 16.667 for f in frame) / len(frame) * 100,
               "over_25": sum(f > 25.0 for f in frame) / len(frame) * 100,
               "frame_p50": statistics.median(frame), "agents": agents,
               "load": (before or {}).get("load_per_core"), "load_after": (after or {}).get("load_per_core")}


def main():
    runs = list(run_rows())
    print("| run | frames | tick frames | agents | crowd mean ms | median | p95 | over 16.7 ms % | over 25 ms % | load per core before, after |")
    print("|---|---:|---:|---:|---:|---:|---:|---:|---:|---|")
    for r in runs:
        print(f"| {r['run']} | {r['frames']} | {r['ticks']} | {r['agents']:.0f} | {r['crowd_mean']:.2f} | "
              f"{r['crowd_median']:.2f} | {r['crowd_p95']:.2f} | {r['over_16_7']:.1f} | {r['over_25']:.1f} | "
              f"{r['load']}, {r['load_after']} |")
    print()
    print("| day | revision | runs | crowd mean ms (tick frames) | crowd median ms | over 16.7 ms % | over 25 ms % | mean load per core before |")
    print("|---|---|---:|---:|---:|---:|---:|---:|")
    for day in sorted({r["day"] for r in runs}):
        for revision in ("main", "head"):
            group = [r for r in runs if r["day"] == day and r["revision"] == revision]
            if not group:
                continue
            mean = lambda key: statistics.mean(r[key] for r in group)
            print(f"| {day} | {revision} | {len(group)} | {mean('crowd_mean'):.2f} | {mean('crowd_median'):.2f} | "
                  f"{mean('over_16_7'):.1f} | {mean('over_25'):.1f} | {statistics.mean(r['load'] for r in group):.2f} |")


if __name__ == "__main__":
    main()
