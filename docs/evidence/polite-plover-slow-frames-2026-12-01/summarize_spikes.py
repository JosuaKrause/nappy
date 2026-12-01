"""Summarise an instrumented run folder (instrument.py applied, measure.py --mode headless or windowed).

Reads each run's log for the `[SPIKE]` lines (one per call that took its floor) and the last cumulative
`[MEAN]` report, and prints Markdown: per run, the day's first-tick calls, the day-start unit draws, and
every other call of 20 ms or more with its tick (`rel` is the physics frame counted from the first lap;
the frame record's own tick is rel - 10, which the headless records of this folder show: 736 = 746 for
day 8, seed 4242); and, with --means, the mean and the largest of the calls that ran every tick.

  python3 summarize_spikes.py RESULTS_DIR [--floor-ms 20] [--means]
"""

import argparse
import gzip
import json
import re
from pathlib import Path

SPIKE = re.compile(r"\[SPIKE\] (\S+) ([\d.]+)ms tick=(\d+)\s*(.*)")
MEAN = re.compile(r"\[MEAN\] (\S+) n=(\d+) mean_us=([\d.]+) max_us=(\d+)")
WRAPPERS = ("crowd.tick", "events.tick", "crowd.advance_the_world", "events.step_what_is_ahead",
            "events.step_the_encounters")


def main():
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("folder")
    parser.add_argument("--floor-ms", type=float, default=20.0)
    parser.add_argument("--means", action="store_true", help="print the cumulative mean laps too")
    args = parser.parse_args()
    folder = Path(args.folder)
    for entry in json.loads((folder / "results.json").read_text()):
        if entry["trial"] == "warmup":
            continue
        log = folder / f"{entry['label']}.log"
        text = log.read_text(errors="replace") if log.exists() \
            else gzip.decompress(log.with_name(log.name + ".gz").read_bytes()).decode(errors="replace")
        lines = text.splitlines()
        spikes = [(m.group(1), float(m.group(2)), int(m.group(3)), m.group(4))
                  for m in map(SPIKE.match, lines) if m]
        first = min((tick for _, _, tick, _ in spikes), default=0)
        load = (entry["machine_before"] or {}).get("load_per_core")
        print(f"#### day {entry['day']}, seed {entry['seed']} ({entry['mode']}, load per core {load})\n")
        day_start = [s for s in spikes if s[0] == "unit_draw.draw_alone" and s[2] <= first + 15]
        print(f"- the day's unit draws before the clock: {len(day_start)} draws, "
              f"{sum(s[1] for s in day_start):.0f} ms in all, the largest {max((s[1] for s in day_start), default=0):.0f} ms")
        for name, ms, tick, detail in spikes:
            if name in ("crowd.pockets_refresh", "resistance.start_the_day", "resistance.place_contact") \
                    and tick <= first + 15:
                print(f"- {name} at the day's first ticks: {ms:.1f} ms")
        for name, ms, tick, detail in spikes:
            if ms < args.floor_ms or name in WRAPPERS or tick <= first + 15:
                continue
            print(f"- {name} {ms:.1f} ms at rel {tick - first} (record tick {tick - first - 10}) {detail}".rstrip())
        if args.means:
            last = {}
            for line in lines:
                m = MEAN.match(line)
                if m:
                    last[m.group(1)] = (int(m.group(2)), float(m.group(3)), int(m.group(4)))
            print("\n| lap | runs | mean us | largest us |")
            print("|---|---:|---:|---:|")
            for name in sorted(last, key=lambda n: -last[n][1] * last[n][0]):
                count, mean, largest = last[name]
                if mean >= 10 and not name.startswith("step."):
                    print(f"| {name} | {count} | {mean:.1f} | {largest} |")
            print("\nOne agent in sixteen is timed inside its step; mean us a step by part:\n")
            print("| part of the step | runs | mean us |")
            print("|---|---:|---:|")
            for name in sorted(n for n in last if n.startswith("step.")):
                count, mean, _ = last[name]
                print(f"| {name[5:]} | {count} | {mean:.1f} |")
        print()


if __name__ == "__main__":
    main()
