"""Reads what measure.py wrote and prints the tables the README quotes.

usage: analyse.py RESULTS_DIR   (a directory holding probe-results.json, frames-results.json and/or
                                 window-results.json, each as measure.py wrote it)

For the probe: whether every workload's digest chain is the same before and after, and the ratio of
each timed column's median tick (changed / base, from the two runs of one round, which ran one after
the other) over every workload and round, with the sweep (CrowdSources.sources_at, which no change
touches) as the control. For the frames: the per-bucket distributions of the frame record, per
revision, and the paired ratio of each bucket's mean.
"""

import json
import statistics
import sys
from pathlib import Path


def quantile(values, share):
    ordered = sorted(values)
    return ordered[min(len(ordered) - 1, int(share * len(ordered)))]


def spread(values):
    return (f"median {statistics.median(values):.3f}, quartiles {quantile(values, 0.25):.3f} to "
            f"{quantile(values, 0.75):.3f}, below 1 in {sum(1 for v in values if v < 1)} of {len(values)}")


def probe(path):
    rounds = json.loads(path.read_text())
    runs = {}
    for entry in rounds:
        for run in entry["summary"]:
            key = (run["seed"], run["day"], run["walk"])
            runs.setdefault(key, {})[(entry["revision"], entry["round"])] = run
    same = all(len({run["chain"] for run in runs_of.values()}) == 1 for runs_of in runs.values())
    print(f"probe: {len(runs)} workloads, {len(rounds)} runs, one digest chain per workload: {same}")
    print(f"  most badges up on any tick: {max(r['most_badges'] for w in runs.values() for r in w.values())}"
          f", most positive contributions on any tick: "
          f"{max(r['positives_max'] for w in runs.values() for r in w.values())}")
    for column in ("halo", "edge", "sources", "pairs"):
        for stat in ("p50", "p95"):
            ratios = []
            for runs_of in runs.values():
                for round_number in sorted({n for _, n in runs_of}):
                    base = runs_of[("base", round_number)][column][stat]
                    after = runs_of[("after", round_number)][column][stat]
                    if base:
                        ratios.append(after / base)
            print(f"  {column} {stat}, changed over base: {spread(ratios)}")
    for revision in ("base", "after"):
        loads = [e["machine"].get("load_per_core") for e in rounds if e["revision"] == revision]
        print(f"  {revision} machine load per core before each run: {loads}")


def frames(path):
    entries = [e for e in json.loads(path.read_text()) if "frames" in e]
    print(f"{path.name}: {len(entries)} runs")
    for bucket in ("frame_usec", "cues_usec", "influence_usec", "events_usec", "crowd_usec"):
        for revision in ("base", "after"):
            of = [e[bucket] for e in entries if e["revision"] == revision]
            print(f"  {bucket} {revision}: mean of means {statistics.fmean(s['mean'] for s in of):.1f}, "
                  f"median p50 {statistics.median(s['p50'] for s in of):.0f}, median p95 "
                  f"{statistics.median(s['p95'] for s in of):.0f}, median p99 "
                  f"{statistics.median(s['p99'] for s in of):.0f}, worst {max(s['max'] for s in of)}")
        ratios = []
        keys = {(e["seed"], e["day"], e["round"]) for e in entries}
        for key in sorted(keys):
            pair = {e["revision"]: e for e in entries if (e["seed"], e["day"], e["round"]) == key}
            if len(pair) == 2 and pair["base"][bucket]["mean"]:
                ratios.append(pair["after"][bucket]["mean"] / pair["base"][bucket]["mean"])
        if ratios:
            print(f"    mean per run, changed over base: {spread(ratios)}")
    undrawn = sum(e["undrawn"] for e in entries)
    print(f"  undrawn frames kept: {undrawn} of {sum(e['frames'] for e in entries)}")


def main():
    if len(sys.argv) != 2 or sys.argv[1] in ("-h", "--help"):
        print(__doc__)
        raise SystemExit(0 if len(sys.argv) == 2 else 2)
    folder = Path(sys.argv[1])
    if (folder / "probe-results.json").exists():
        probe(folder / "probe-results.json")
    for name in ("frames-results.json", "window-results.json"):
        if (folder / name).exists():
            frames(folder / name)


if __name__ == "__main__":
    main()
