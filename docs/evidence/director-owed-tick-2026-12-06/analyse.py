#!/usr/bin/env python3
"""Reads TICK_SWEEP_JSON lines (the probe's output, one line per run) from the logs named on the
command line, grouped as `label=path` (several paths per label are pooled), and prints, per label:
the runs' digests per seed and day, the owed step's own time (the `owed` column, microseconds per
tick) as the spike tick's time, the 99th percentile over every timed tick, the events step's total at that tick and
its worst tick of the window, and the sum of the owed step over a window. Writes one CSV row per run to --csv.

    python3 analyse.py --csv runs.csv before=a1.log before=a2.log after=c1.log ...
"""
import argparse
import csv
import json
import statistics
from collections import defaultdict


def runs_of(path):
    with open(path) as handle:
        for line in handle:
            if line.startswith("TICK_SWEEP_JSON "):
                yield json.loads(line[len("TICK_SWEEP_JSON "):])


def pct(values, share):
    ordered = sorted(values)
    return ordered[min(len(ordered) - 1, round(share * (len(ordered) - 1)))]


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--csv", required=True)
    parser.add_argument("logs", nargs="+")
    args = parser.parse_args()
    by_label = defaultdict(list)
    for spec in args.logs:
        label, path = spec.split("=", 1)
        for run in runs_of(path):
            by_label[label].append((path, run))
    rows = []
    for label, runs in by_label.items():
        digests = defaultdict(set)
        spike = defaultdict(list)
        spike_tick = defaultdict(set)
        worst_step = defaultdict(list)
        at_spike = defaultdict(list)
        every_tick = []
        window_sum = defaultdict(list)
        for path, run in runs:
            columns = run["columns"]
            owed_at = columns.index("owed")
            events_columns = len(columns) - len(["event_sources", "door", "crowd_sources", "baby", "crying"])
            key = "seed %d day %d" % (run["seed"], run["day"])
            digests[key].add(run["chain"])
            owed = [row[owed_at] for row in run["rows"]]
            events_step = [sum(row[:events_columns]) for row in run["rows"]]
            biggest = max(owed)
            spike[key].append(biggest)
            spike_tick[key].add(run["warmup_ticks"] + owed.index(biggest))
            worst_step[key].append(max(events_step))
            at_spike[key].append(events_step[owed.index(biggest)])
            window_sum[key].append(sum(owed))
            every_tick.extend(owed)
            rows.append([label, path, run["seed"], run["day"], run["repetition"], run["chain"][:16],
                         biggest, run["warmup_ticks"] + owed.index(biggest), sum(owed),
                         max(events_step), events_step[owed.index(biggest)]])
        print("== %s: %d runs" % (label, len(runs)))
        for key in sorted(spike):
            print("  %-22s digests %d (%s)  owed spike tick %s  spike us median %d (min %d, max %d)"
                  "  events step at the spike tick us median %d (min %d, max %d)"
                  "  window's worst tick us median %d (load outliers included)"
                  "  owed per window us median %d"
                  % (key, len(digests[key]), ",".join(sorted(d[:8] for d in digests[key])),
                     sorted(spike_tick[key]), statistics.median(spike[key]), min(spike[key]),
                     max(spike[key]), statistics.median(at_spike[key]), min(at_spike[key]),
                     max(at_spike[key]), statistics.median(worst_step[key]),
                     statistics.median(window_sum[key])))
        print("  every timed tick of the owed step: median %d us, p99 %d us, p99.9 %d us"
              % (statistics.median(every_tick), pct(every_tick, 0.99), pct(every_tick, 0.999)))
    with open(args.csv, "w", newline="") as handle:
        writer = csv.writer(handle)
        writer.writerow(["label", "log", "seed", "day", "repetition", "digest_prefix",
                         "owed_spike_us", "owed_spike_tick", "owed_window_sum_us",
                         "events_step_worst_tick_us", "events_step_at_spike_tick_us"])
        writer.writerows(rows)


main()
