"""Rank what is inside the slow frames of the frame records a measure.py run kept.

Reads the results.json of one or more measure.py output folders (the records sit beside it as
NN-<mode>-day<D>-seed<S>-<trial>.record.json.gz) and prints Markdown tables:

  * per run: frames, ticks, the frame-time percentiles, slow frames (the record's own line: a frame
    longer than one and a half display budgets, 25ms at 60Hz) and the machine's load before and after.
    **A frame's length here leaves out `rig`**, the dev route rig's own planning, which a player's
    game never runs: `raw slow` counts the frames the record itself marked slow, rig included;
  * the cost inside slow frames by bucket, as the excess over an ordinary frame of the same kind (a
    frame that ran a physics tick, or one that did not), with the share of the total excess and the
    number of slow frames each bucket was the largest excess of;
  * the same split by day, by frame kind, by load, and the slow frames' shape (isolated or in a run);
  * how often two repeats of one seed and day are slow in the same second of game time;
  * the slowest frames, each with its dominant bucket.

The first second of a day (30 ticks) is ranked apart from the rest of it. A frame in which the rig
took 30 ms or more, and the three after it (where the engine runs the physics ticks the long frame
owed), are left out of every ranking: the crowd's cost there is the rig's.
Warmups and rejected runs are left out.

  python3 analyze.py RESULTS_DIR [RESULTS_DIR ...] [--slow-ms 25] [--top 12] [--mode windowed]
                     [--min-load L] [--max-load L]
"""

import argparse
import gzip
import json
import statistics
import sys
from collections import Counter, defaultdict
from pathlib import Path

BUCKETS = ["physics_rest", "physics_tail", "process_rest", "scenery", "crowd", "influence", "events",
           "cues", "draw", "render", "resistance", "unit_draw", "rig", "wait"]
DEV_ONLY = {"rig"}
TICK_RATE = 30  # project.godot common/physics_ticks_per_second


def load_runs(folders, mode):
    runs = []
    for folder in folders:
        folder = Path(folder)
        for entry in json.loads((folder / "results.json").read_text()):
            if entry["rejected"] or entry["trial"] == "warmup" or (mode and entry["mode"] != mode):
                continue
            entry["batch"] = folder.name.split("-")[0]
            data = json.loads(gzip.decompress((folder / f"{entry['label']}.record.json.gz").read_bytes()))
            columns = {name: index for index, name in enumerate(data["columns"])}
            rows = data["rows"]
            frames = []
            tick = 0
            for row in rows:
                tick += row[columns["physics_steps"]]
                frame = {name: row[columns[name + "_usec"]] for name in BUCKETS}
                frame.update(raw=row[columns["frame_usec"]], steps=row[columns["physics_steps"]],
                             tick=tick, drawn=row[columns["drawn"]], calls=row[columns["draw_calls"]],
                             agents=row[columns["crowd_agents"]], live=row[columns["live_events"]],
                             x=row[columns["player_x"]], y=row[columns["player_y"]],
                             jobs=sum(row[columns[name]] for name in (
                                 "jobs_ground", "jobs_building", "jobs_prop", "jobs_shadow",
                                 "jobs_decal", "guard_preparations")),
                             start=row[columns["start_usec"]])
                # A frame's length in play leaves out the dev route rig's own planning (zero in play).
                frame["length"] = frame["raw"] - frame["rig"]
                frames.append(frame)
            # A frame the rig's planning took, and the three after it: the engine runs the physics ticks the
            # long frame owed in the next frame, so the crowd's cost there is the rig's, not the game's.
            big = [index for index, frame in enumerate(frames) if frame["rig"] >= 30000]
            for index, frame in enumerate(frames):
                frame["rigged"] = any(0 <= index - other <= 3 for other in big)
            runs.append({"entry": entry, "frames": frames, "env": data["environment"]})
    return runs


def run_load(run):
    """The larger of the machine's load per core before and after a run."""
    readings = [(run["entry"][key] or {}).get("load_per_core") for key in ("machine_before", "machine_after")]
    return max(value for value in readings if value is not None)


def percentile(sorted_values, fraction):
    return sorted_values[min(len(sorted_values) - 1, int(len(sorted_values) * fraction))]


def kind(frame):
    return "tick" if frame["steps"] >= 1 else "no-tick"


def reference(runs):
    """Per day and frame kind, the median of every bucket over the frames that are not slow (pooled over
    the day's runs): what an ordinary frame of that day and kind holds."""
    table = {}
    for day in sorted({run["entry"]["day"] for run in runs}):
        for which in ("tick", "no-tick"):
            pool = [frame for run in runs if run["entry"]["day"] == day for frame in run["frames"]
                    if kind(frame) == which and not frame["rigged"] and frame["tick"] > 30
                    and frame["length"] <= run["slow_usec"]]
            entry = {name: statistics.median(frame[name] for frame in pool) if pool else 0
                     for name in BUCKETS}
            entry["length"] = statistics.median(frame["length"] for frame in pool) if pool else 0
            table[(day, which)] = entry
    return table


def base_of(ref, run, frame):
    return ref[(run["entry"]["day"], kind(frame))]


def ms(value):
    return f"{value / 1000:.2f}"


def run_table(runs):
    print("### Per run\n")
    print("| run | frames | ticks | p50 | p95 | p99 | worst | slow | slow % | raw slow | rig ms in run | "
          "load/core before | after |")
    print("|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|")
    for run in runs:
        lengths = sorted(frame["length"] for frame in run["frames"])
        slow = sum(1 for frame in run["frames"] if frame["length"] > run["slow_usec"])
        entry = run["entry"]
        before = (entry["machine_before"] or {}).get("load_per_core")
        after = (entry["machine_after"] or {}).get("load_per_core")
        print(f"| {entry['batch']} {entry['label'][3:]} | {len(lengths)} | {sum(f['steps'] for f in run['frames'])} | "
              f"{ms(percentile(lengths, .5))} | {ms(percentile(lengths, .95))} | "
              f"{ms(percentile(lengths, .99))} | {ms(lengths[-1])} | {slow} | "
              f"{100 * slow / len(lengths):.1f} | "
              f"{sum(1 for f in run['frames'] if f['raw'] > run['slow_usec'])} | "
              f"{sum(f['rig'] for f in run['frames']) // 1000} | {before} | {after} |")


def excess_table(title, runs, ref):
    slow_frames = [(run, frame) for run in runs for frame in run["frames"] if frame["length"] > run["slow_usec"]]
    total_frames = sum(len(run["frames"]) for run in runs)
    print(f"### {title}\n")
    print(f"{len(slow_frames)} slow frames of {total_frames} "
          f"({100 * len(slow_frames) / max(1, total_frames):.1f} percent); "
          f"{sum(1 for _, f in slow_frames if kind(f) == 'tick')} of them ran a physics tick.\n")
    if not slow_frames:
        return
    excess = {name: 0.0 for name in BUCKETS}
    absolute = {name: 0.0 for name in BUCKETS}
    largest = Counter()
    for run, frame in slow_frames:
        base = base_of(ref, run, frame)
        pairs = {name: frame[name] - base[name] for name in BUCKETS if name not in DEV_ONLY}
        for name in BUCKETS:
            absolute[name] += frame[name]
            excess[name] += frame[name] - base[name]
        largest[max(pairs, key=pairs.get)] += 1
    ranked = [name for name in sorted(BUCKETS, key=lambda name: -excess[name])]
    total = sum(excess[name] for name in BUCKETS if name not in DEV_ONLY)
    count = len(slow_frames)
    print("| bucket | mean ms in a slow frame | ordinary tick frame of its day (mean of the day medians) | mean excess ms | "
          "share of the excess | slow frames it is the largest excess of |")
    print("|---|---:|---:|---:|---:|---:|")
    for name in ranked:
        share = "dev only" if name in DEV_ONLY else f"{100 * excess[name] / total:.0f}%"
        ordinary = statistics.fmean(base_of(ref, run, frame)[name] for run, frame in slow_frames)
        print(f"| {name} | {ms(absolute[name] / count)} | {ms(ordinary)} | "
              f"{ms(excess[name] / count)} | {share} | {largest[name] or ''} |")
    print()


def split(runs, start_ticks=30):
    """The runs again, as two sets: the frames of each day's first second, and the rest. A frame the
    route rig's planning took, or one of the three after it, is in neither (see `load_runs()`)."""
    first = []
    rest = []
    for run in runs:
        played = [f for f in run["frames"] if not f["rigged"]]
        first.append(dict(run, frames=[f for f in played if f["tick"] <= start_ticks]))
        rest.append(dict(run, frames=[f for f in played if f["tick"] > start_ticks]))
    return first, rest


def composition(runs):
    """What an ordinary tick frame holds, by day, and how many tick frames are slow."""
    print("### A tick frame by day (after the day's first second)\n")
    print("Median per bucket over the tick frames of a day, in ms; `>25` is the share of tick frames "
          "that are slow, and `no-tick >25` the share of the frames with no tick.\n")
    columns = ["crowd", "events", "cues", "render", "draw", "scenery", "process_rest", "physics_rest"]
    print("| day | agents | live events | tick frames | whole | " + " | ".join(columns) + " | >25 | no-tick >25 |")
    print("|---|---:|---:|---:|---:|" + "---:|" * len(columns) + "---:|---:|")
    groups = defaultdict(list)
    for run in runs:
        groups[run["entry"]["day"]].append(run)
    for day in sorted(groups):
        frames = [(run, f) for run in groups[day] for f in run["frames"]]
        ticks = [(r, f) for r, f in frames if f["steps"] >= 1]
        idle = [(r, f) for r, f in frames if f["steps"] == 0]
        cells = " | ".join(ms(statistics.median(f[c] for _, f in ticks)) for c in columns)
        slow_ticks = sum(1 for r, f in ticks if f["length"] > r["slow_usec"])
        slow_idle = sum(1 for r, f in idle if f["length"] > r["slow_usec"])
        print(f"| {day} | {statistics.median(f['agents'] for _, f in frames):.0f} | "
              f"{statistics.median(f['live'] for _, f in frames):.0f} | {len(ticks)} | "
              f"{ms(statistics.median(f['length'] for _, f in ticks))} | {cells} | "
              f"{100 * slow_ticks / max(1, len(ticks)):.1f}% | "
              f"{100 * slow_idle / max(1, len(idle)):.1f}% |")
    print()


def where_the_time_goes(runs):
    """The mean ms a frame spends in each bucket, by day, over every frame after the day's first second."""
    print("### Where the time goes: mean ms a frame, every frame, by day\n")
    names = ["crowd", "events", "cues", "render", "draw", "process_rest", "physics_rest", "physics_tail",
             "scenery", "unit_draw", "resistance", "influence"]
    print("| day | frames | whole | " + " | ".join(names) + " |")
    print("|---|---:|---:|" + "---:|" * len(names))
    groups = defaultdict(list)
    for run in runs:
        groups[run["entry"]["day"]].append(run)
    for day in sorted(groups):
        frames = [f for run in groups[day] for f in run["frames"]]
        whole = statistics.fmean(f["length"] for f in frames)
        cells = " | ".join(f"{ms(statistics.fmean(f[n] for f in frames))} "
                           f"({100 * statistics.fmean(f[n] for f in frames) / whole:.0f}%)" for n in names)
        print(f"| {day} | {len(frames)} | {ms(whole)} | {cells} |")
    print()


def counterfactual(runs, cut=0.2):
    """How many slow frames would be left if one bucket cost `cut` less in every frame (plain arithmetic:
    the frame is the sum of its buckets and nothing else moves)."""
    print(f"### What a bucket {int(cut * 100)} percent cheaper would buy\n")
    names = ["crowd", "events", "cues", "render", "draw", "process_rest", "physics_rest", "scenery",
             "unit_draw", "resistance"]
    groups = defaultdict(list)
    for run in runs:
        groups[run["entry"]["day"]].append(run)
    total = sum(1 for run in runs for f in run["frames"] if f["length"] > run["slow_usec"])
    print(f"Slow frames now (pooled): {total}. Each cell is the slow frames left after the bucket is "
          f"{int(cut * 100)} percent cheaper in every frame, and the share removed.\n")
    print("| bucket | pooled | " + " | ".join(f"day {day}" for day in sorted(groups)) + " |")
    print("|---|---:|" + "---:|" * len(groups))
    base = {day: sum(1 for run in members for f in run["frames"] if f["length"] > run["slow_usec"])
            for day, members in groups.items()}
    for name in names:
        left = {day: sum(1 for run in members for f in run["frames"]
                         if f["length"] - cut * f[name] > run["slow_usec"])
                for day, members in groups.items()}
        everything = sum(left.values())
        cells = " | ".join(f"{left[day]} (-{100 * (1 - left[day] / max(1, base[day])):.0f}%)" for day in sorted(groups))
        print(f"| {name} | {everything} (-{100 * (1 - everything / max(1, total)):.0f}%) | {cells} |")
    print()


def recurring(runs, ref, floor_ms=50.0):
    """Frames of at least floor_ms at the same tick (within one) in both repeats of a seed and day."""
    print(f"### Frames of {floor_ms:.0f} ms or more that come back at the same tick in both repeats\n")
    groups = defaultdict(list)
    for run in runs:
        groups[(run["entry"]["batch"], run["entry"]["day"], run["entry"]["seed"])].append(run)
    print("| batch | day | seed | tick | ms, A | ms, B | largest excess in A | in B | agents | live events |")
    print("|---|---|---:|---:|---:|---:|---|---|---:|---:|")
    found = total = 0
    for (batch, day, seed), members in sorted(groups.items()):
        if len(members) < 2:
            continue
        big = [{f["tick"]: f for f in run["frames"] if f["length"] >= floor_ms * 1000} for run in members[:2]]
        total += len(big[0]) + len(big[1])
        for tick in sorted(big[0]):
            other = next((big[1][t] for t in (tick, tick - 1, tick + 1) if t in big[1]), None)
            if other is None:
                continue
            frame = big[0][tick]
            found += 2

            def dominant(f, run=members[0]):
                base = base_of(ref, run, f)
                pairs = {b: f[b] - base[b] for b in BUCKETS if b not in DEV_ONLY}
                top = max(pairs, key=pairs.get)
                return f"{top} {ms(pairs[top])}"

            print(f"| {batch} | {day} | {seed} | {tick} | {ms(frame['length'])} | {ms(other['length'])} | "
                  f"{dominant(frame)} | {dominant(other)} | {frame['agents']} | {frame['live']} |")
    print(f"\n{found} of the {total} frames of {floor_ms:.0f} ms or more (two repeats of each seed and day) "
          "are at a tick the other repeat's long frame shares.\n")


def classify(runs, refresh_usec=16667):
    """Slow frames by the CPU work in them (the frame less the renderer's own part and the idle)."""
    print("### Slow frames by the work in them\n")
    print("A frame's work is its length less `render` (the renderer's part, which holds the buffer swap's "
          "wait on a VSync'd window) and `wait`. A slow frame whose work is under one refresh "
          f"({refresh_usec / 1000:.1f} ms) is slow because the renderer held it (a swap that missed a "
          "refresh, a GPU or OS stall); one whose work is between one and one and a half refreshes "
          "missed the refresh by a little; more is work.\n")
    groups = [("work under one refresh", 0, refresh_usec), ("one to one and a half refreshes",
              refresh_usec, refresh_usec * 3 // 2), ("one and a half refreshes or more",
              refresh_usec * 3 // 2, 10**9)]
    print("| class | slow frames | share | mean length ms | mean work ms | mean render ms | crowd | events | cues |")
    print("|---|---:|---:|---:|---:|---:|---:|---:|---:|")
    slow = [f for run in runs for f in run["frames"] if f["length"] > run["slow_usec"]]
    for label, low, high in groups:
        members = [f for f in slow if low <= f["length"] - f["render"] - f["wait"] < high]
        if not members:
            print(f"| {label} | 0 | 0% | | | | | | |")
            continue
        mean = lambda key: statistics.fmean(f[key] for f in members)
        work = statistics.fmean(f["length"] - f["render"] - f["wait"] for f in members)
        print(f"| {label} | {len(members)} | {100 * len(members) / len(slow):.0f}% | {ms(mean('length'))} | "
              f"{ms(work)} | {ms(mean('render'))} | {ms(mean('crowd'))} | {ms(mean('events'))} | {ms(mean('cues'))} |")
    print()


def shape(runs):
    print("### The shape of the slow frames\n")
    isolated = in_run = 0
    longest = 0
    for run in runs:
        flags = [frame["length"] > run["slow_usec"] for frame in run["frames"]]
        index = 0
        while index < len(flags):
            if flags[index]:
                end = index
                while end + 1 < len(flags) and flags[end + 1]:
                    end += 1
                length = end - index + 1
                longest = max(longest, length)
                if length == 1:
                    isolated += 1
                else:
                    in_run += length
                index = end + 1
            else:
                index += 1
    total = isolated + in_run
    print(f"{isolated} of {total} slow frames stand alone between ordinary ones; {in_run} sit in a run of "
          f"two or more (the longest is {longest}).\n")
    buckets = [(">100 ms", 100000, 10**9), ("50-100 ms", 50000, 100000), ("33-50 ms", 33333, 50000),
               ("25-33 ms", 25000, 33333)]
    print("| length of the slow frame | frames |")
    print("|---|---:|")
    for label, low, high in buckets:
        count = sum(1 for run in runs for frame in run["frames"]
                    if low <= frame["length"] > run["slow_usec"] - 1 and frame["length"] < high)
        print(f"| {label} | {count} |")
    print()


def by_group(title, runs, ref, key):
    groups = defaultdict(list)
    for run in runs:
        groups[key(run)].append(run)
    print(f"### {title}\n")
    print("| group | runs | frames | slow | slow % | worst ms | top three of the excess (ms per slow frame) |")
    print("|---|---:|---:|---:|---:|---:|---|")
    for name in sorted(groups):
        members = groups[name]
        frames = [f for run in members for f in run["frames"]]
        slow = [(run, f) for run in members for f in run["frames"] if f["length"] > run["slow_usec"]]
        excess = {b: 0.0 for b in BUCKETS if b not in DEV_ONLY}
        for run, frame in slow:
            for b in excess:
                excess[b] += frame[b] - base_of(ref, run, frame)[b]
        top = sorted(excess, key=lambda b: -excess[b])[:3]
        text = ", ".join(f"{b} {ms(excess[b] / max(1, len(slow)))}" for b in top)
        print(f"| {name} | {len(members)} | {len(frames)} | {len(slow)} | "
              f"{100 * len(slow) / max(1, len(frames)):.1f} | {ms(max(f['length'] for f in frames))} | {text} |")
    print()


def reproducibility(runs):
    print("### Are the slow frames at the same moment in two repeats of one seed and day?\n")
    groups = defaultdict(list)
    for run in runs:
        groups[(run["entry"]["batch"], run["entry"]["day"], run["entry"]["seed"])].append(run)
    print("Game time in one-second bins (30 physics ticks); a bin is slow when it holds a slow frame. "
          "Chance is the product of the two runs' shares of slow bins.\n")
    print("| batch | day | seed | bins | slow bins, run A | slow bins, run B | slow in both | expected by chance |")
    print("|---|---|---:|---:|---:|---:|---:|---:|")
    both_all = chance_all = 0
    for (batch, day, seed), members in sorted(groups.items()):
        if len(members) < 2:
            continue
        sets = []
        horizon = min(max(f["tick"] for f in run["frames"]) for run in members[:2]) // TICK_RATE + 1
        for run in members[:2]:
            sets.append({f["tick"] // TICK_RATE for f in run["frames"]
                         if f["length"] > run["slow_usec"] and f["tick"] // TICK_RATE < horizon})
        both = len(sets[0] & sets[1])
        chance = len(sets[0]) * len(sets[1]) / horizon
        both_all += both
        chance_all += chance
        print(f"| {batch} | {day} | {seed} | {horizon} | {len(sets[0])} | {len(sets[1])} | {both} | {chance:.1f} |")
    print(f"\nIn all, {both_all} bins are slow in both repeats; chance alone gives {chance_all:.1f}.\n")


def slowest(runs, ref, top):
    print(f"### The {top} slowest frames\n")
    print("| run | tick | ms | largest excess | its ms | second | its ms | agents | live events | draw calls "
          "| scenery jobs |")
    print("|---|---:|---:|---|---:|---|---:|---:|---:|---:|---:|")
    everything = [(run, frame) for run in runs for frame in run["frames"]]
    everything.sort(key=lambda pair: -pair[1]["length"])
    for run, frame in everything[:top]:
        base = base_of(ref, run, frame)
        pairs = sorted(((frame[b] - base[b], b) for b in BUCKETS if b not in DEV_ONLY), reverse=True)
        print(f"| {run['entry']['batch']} {run['entry']['label'][3:]} | {frame['tick']} | {ms(frame['length'])} | {pairs[0][1]} | "
              f"{ms(pairs[0][0])} | {pairs[1][1]} | {ms(pairs[1][0])} | {frame['agents']} | "
              f"{frame['live']} | {frame['calls']} | {frame['jobs']} |")
    print()


def main():
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("folders", nargs="+")
    parser.add_argument("--slow-ms", type=float, default=25.0)
    parser.add_argument("--top", type=int, default=12)
    parser.add_argument("--mode", choices=["windowed", "headless"])
    parser.add_argument("--min-load", type=float, default=0.0,
                        help="keep runs whose load per core, the larger of before and after, is at least this")
    parser.add_argument("--max-load", type=float, default=1000.0,
                        help="keep runs whose load per core, the larger of before and after, is at most this")
    args = parser.parse_args()
    runs = [run for run in load_runs(args.folders, args.mode)
            if args.min_load <= run_load(run) <= args.max_load]
    if not runs:
        sys.exit("no accepted runs")
    for run in runs:
        run["slow_usec"] = int(args.slow_ms * 1000)
    ref = reference(runs)
    run_table(runs)
    print()
    first, rest = split(runs)
    every = sum(len(run["frames"]) for run in runs)
    rigged = sum(1 for run in runs for f in run["frames"] if f["rigged"])
    slow_rigged = sum(1 for run in runs for f in run["frames"] if f["rigged"] and f["length"] > run["slow_usec"])
    print(f"{every} frames in {len(runs)} runs; {rigged} are the rig's own or the three after one of its "
          f"long frames, of which {slow_rigged} would count as slow, and are left out below.\n")
    excess_table("What is inside the slow frames (all runs, the day's first second left out)", rest, ref)
    excess_table("The day's first second (30 ticks) on its own", first, ref)
    composition(rest)
    where_the_time_goes(rest)
    counterfactual(rest)
    by_group("By day (first second left out)", rest, ref, lambda run: f"day {run['entry']['day']}")
    by_group("By seed (first second left out)", rest, ref, lambda run: f"seed {run['entry']['seed']}")
    by_group("By the machine's load (the larger of before and after the run)", rest, ref,
             lambda run: "load/core under 0.65" if run_load(run) < 0.65
             else "load/core 0.65 to 1.5" if run_load(run) < 1.5 else "load/core 1.5 or more")
    classify(rest)
    shape(rest)
    reproducibility(rest)
    played = [dict(run, frames=[f for f in run["frames"] if not f["rigged"]]) for run in runs]
    recurring(played, ref)
    slowest(rest, ref, args.top)
    print("Ordinary frame references (median of the frames under the line), ms:\n")
    for (day, which), values in sorted(ref.items()):
        text = ", ".join(f"{b} {ms(values[b])}" for b in BUCKETS if values[b])
        print(f"- day {day}, {which} frame: whole {ms(values['length'])}; {text}")


if __name__ == "__main__":
    main()
