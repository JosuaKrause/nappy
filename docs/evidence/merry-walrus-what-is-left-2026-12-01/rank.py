"""Rank the frames over the 16.7 ms and 25 ms lines of the frame records a measure.py run kept, by the bucket
that holds their excess and by the tick they come back at.

Reads the results.json of measure.py output folders (through analyze.load_runs, so a frame's length leaves out
the route rig and the rig's frames and the three after a long one, and each day's first second, are left out).
For every frame over a line it names the bucket with the largest excess over the median of an ordinary frame of
the same day and kind (analyze.py's own reference), and puts it in one of three classes by its work (the length
less render and wait) and by the record's own `render_cpu_usec` (the engine's measured CPU time for the render):
a **swap wait** (work under 16.7 ms and `render - render_cpu` of 16.7 ms or more: the buffer swap or present
waited a refresh, whatever the cause, which these records cannot tell apart), **short work, no swap wait** (work
under 16.7 ms and the swap under a refresh), or **script work** (work of 16.7 ms or more).
The line is 16 700 us here; lines.py uses 16 667 us, so a count at "16.7 ms" differs by a few frames between them. Then it lists the frames whose script work
is the cause (not render) and which of them come back at the same tick, within one, in a second run of the same
day and seed.

  python3 rank.py RESULTS_DIR [RESULTS_DIR ...] [--days 1,3,8,...] [--laps LAP_RESULTS_DIR ...] [--no-frames]

--no-frames leaves out the list of single frames and the attribution (the committed polite-plover file is that).

With --laps (the results folders of headless runs on a throwaway-instrumented checkout, whose logs hold
`[SPIKE] <call> <ms>ms tick=<n> <detail>` lines) it ends with a table that gives each such frame, joined by day and
seed over the two runs and the tick within one, the calls of 2 ms or more the laps name at that record tick (the
lap's tick less 10 is the record's tick).
"""

import argparse
import gzip
import json
import re
import statistics
import sys
from collections import defaultdict
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import analyze  # noqa: E402

LINES = (16700, 25000)
SCRIPT = [b for b in analyze.BUCKETS if b not in ("render", "wait", "rig")]


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("folders", nargs="+")
    parser.add_argument("--days", help="comma list of days to keep")
    parser.add_argument("--laps", nargs="*", default=[], help="results folders of lap runs (headless)")
    parser.add_argument("--no-frames", action="store_true", help="print the summary tables only")
    parser.add_argument("--min-script-ms", type=float, default=4.0,
                        help="a script frame is one whose non-render excess in one bucket is this much or more")
    args = parser.parse_args()
    runs = analyze.load_runs(args.folders, "windowed")
    attach_render_cpu(runs, args.folders)
    keep = {int(d) for d in args.days.split(",")} if args.days else None
    runs = [r for r in runs if keep is None or r["entry"]["day"] in keep]
    for run in runs:
        run["slow_usec"] = 25000
    ref = analyze.reference(runs)
    days = sorted({r["entry"]["day"] for r in runs})
    total = defaultdict(int)
    count = {(line, day): defaultdict(int) for line in LINES for day in days}
    frames_of = defaultdict(int)
    script_frames = []
    swap_cpu = []
    swap_wait = []
    per_run = []
    for run in runs:
        entry = run["entry"]
        stat = defaultdict(int)
        per_run.append((run, stat))
        for frame in run["frames"]:
            if frame["rigged"] or frame["tick"] <= 30:
                continue
            frames_of[entry["day"]] += 1
            total["all"] += 1
            base = analyze.base_of(ref, run, frame)
            excess = {b: frame[b] - base[b] for b in analyze.BUCKETS if b not in ("rig", "wait")}
            top = max(excess, key=lambda b: excess[b])
            top_script = max(SCRIPT, key=lambda b: excess[b])
            work = frame["length"] - frame["render"] - frame["wait"]
            swap = frame["render"] - frame["render_cpu"]
            stat["frames"] += 1
            for line in LINES:
                if frame["length"] > line:
                    kind = "script work" if work >= 16700 else ("swap wait" if swap >= 16700 else "short work")
                    if line == 25000 and kind == "swap wait":
                        swap_cpu.append(frame["render_cpu"])
                        swap_wait.append(swap)
                    stat[f"over{line}"] += 1
                    stat[f"{kind}{line}"] += 1
                    count[(line, entry["day"])][f"{kind}"] += 1
                    count[(line, entry["day"])]["top:" + top] += 1
                    count[(line, entry["day"])]["n"] += 1
            if frame["length"] > 16700 and excess[top_script] >= args.min_script_ms * 1000:
                script_frames.append((entry["day"], entry["seed"], entry["trial"], frame["tick"], frame["length"],
                                      top_script, excess[top_script], frame["render"], frame["steps"], entry["label"]))
    print("### Frames over a line, by day: how many, swap wait, short work or script work, and the largest-excess bucket\n")
    for line in LINES:
        print(f"**Over {line / 1000:g} ms**\n")
        print("| day | frames | over | % | swap wait | short work, no swap wait | script work | largest excess (count) |")
        print("|---|---:|---:|---:|---:|---:|---:|---|")
        pooled = defaultdict(int)
        for day in days:
            c = count[(line, day)]
            for key, value in c.items():
                pooled[key] += value
            tops = sorted(((v, k[4:]) for k, v in c.items() if k.startswith("top:")), reverse=True)[:4]
            n = c["n"]
            print(f"| {day} | {frames_of[day]} | {n} | {100 * n / frames_of[day]:.2f} | {c['swap wait']} | "
                  f"{c['short work']} | {c['script work']} | {', '.join(f'{k} {v}' for v, k in tops)} |")
        tops = sorted(((v, k[4:]) for k, v in pooled.items() if k.startswith("top:")), reverse=True)[:5]
        print(f"| all | {total['all']} | {pooled['n']} | {100 * pooled['n'] / total['all']:.2f} | "
              f"{pooled['swap wait']} | {pooled['short work']} | {pooled['script work']} | "
              f"{', '.join(f'{k} {v}' for v, k in tops)} |\n")
    if swap_wait:
        cuts = statistics.quantiles(swap_wait, n=10)
        print(f"Of the {len(swap_wait)} swap-wait frames over 25 ms, the render's own CPU time (`render_cpu_usec`) has a median of "
              f"{statistics.median(swap_cpu) / 1000:.1f} ms; `render - render_cpu` has a median of "
              f"{statistics.median(swap_wait) / 1000:.1f} ms (10th to 90th percentile {cuts[0] / 1000:.1f} to {cuts[-1] / 1000:.1f}), "
              "one 60 Hz refresh.\n")
    print_groups(per_run)
    if args.no_frames:
        return
    print(f"### Frames over 16.7 ms with {args.min_script_ms:g} ms or more of script excess in one bucket, "
          "and whether the other run of the day and seed has one at the same tick (within 1)\n")
    print("| day | seed | trial | tick | frame ms | bucket | its excess ms | render ms | steps | at the same tick in another run |")
    print("|---|---:|---|---:|---:|---|---:|---:|---:|---|")
    for item in sorted(script_frames):
        day, seed, trial, tick, length, bucket, excess, render, steps, label = item
        twins = [o for o in script_frames if o[0] == day and o[1] == seed and o[2] != trial and abs(o[3] - tick) <= 1]
        twin = "; ".join(f"{o[2]} {o[4] / 1000:.1f} ms {o[5]}" for o in twins) or "no"
        print(f"| {day} | {seed} | {trial} | {tick} | {length / 1000:.1f} | {bucket} | {excess / 1000:.1f} | "
              f"{render / 1000:.1f} | {steps} | {twin} |")
    if args.laps:
        print_attribution(script_frames, args.laps, keep)


def attach_render_cpu(runs, folders):
    """Gives every frame of every run its `render_cpu` (the record's render_cpu_usec), read again from the record."""
    for run in runs:
        name = f"{run['entry']['label']}.record.json.gz"
        path = next(Path(f) / name for f in folders if (Path(f) / name).exists())
        data = json.loads(gzip.decompress(path.read_bytes()))
        index = data["columns"].index("render_cpu_usec")
        for frame, row in zip(run["frames"], data["rows"], strict=True):
            frame["render_cpu"] = row[index]


def print_groups(per_run):
    """Frames over the two lines by seed and load, and by whether another engine was seen beside the run."""
    def group_rows(title, keyfn):
        groups = defaultdict(lambda: defaultdict(int))
        orders = defaultdict(list)
        for run, stat in per_run:
            key = keyfn(run)
            orders[key].append(run["entry"]["order"])
            groups[key]["runs"] += 1
            for name, value in stat.items():
                groups[key][name] += value
        print(f"**{title}**\n")
        print("| group | runs | run order | frames | over 16.7 ms | % | swap wait | script work | over 25 ms | % | swap wait | script work |")
        print("|---|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|")
        for key in sorted(groups):
            g = groups[key]
            order = f"{min(orders[key])} to {max(orders[key])}"
            f = g["frames"]
            print(f"| {key} | {g['runs']} | {order} | {f} | {g['over16700']} | {100 * g['over16700'] / f:.2f} | "
                  f"{g['swap wait16700']} | {g['script work16700']} | {g['over25000']} | "
                  f"{100 * g['over25000'] / f:.2f} | {g['swap wait25000']} | {g['script work25000']} |")
        print()

    print("### By seed and the machine's load (the larger of before and after, per core)\n")
    group_rows("seed and load", lambda r: f"seed {r['entry']['seed']}, load " + ("under 0.65" if analyze.run_load(r) < 0.65 else "0.65 or more"))
    print("### By whether another engine was seen beside the run (`other_engines_seen`), with the runs' order\n")
    group_rows("another engine", lambda r: "another engine seen" if r["entry"]["other_engines_seen"] else "none seen")


# The laps that wrap another lap, or that fire on every tick, are left out of the attribution.
WRAPPERS = re.compile(r"whole_tick|step_what_is_ahead|step_the_encounters|reached_the|ahead\.due|ahead\.place_what"
                      r"|ahead\.site_what|ahead\.director_site|res\.complete_the_contact|ev\.ground_and_doors")


def read_laps(folder):
    """{(day, seed): [(record tick, call, ms, detail)]} of one lap folder: every `[SPIKE]` in its run logs."""
    found = defaultdict(list)
    for entry in json.loads((Path(folder) / "results.json").read_text()):
        path = Path(folder) / f"{entry['label']}.log"
        text = path.read_text(errors="replace") if path.exists() else \
            gzip.decompress(path.with_name(path.name + ".gz").read_bytes()).decode(errors="replace")
        for line in text.splitlines():
            for part in line.split("[SPIKE] ")[1:]:
                m = re.match(r"(\S+) ([\d.]+)ms tick=(\d+)\s*(.*)$", part)
                if m:
                    found[(entry["day"], entry["seed"])].append(
                        (int(m.group(3)) - 10, m.group(1), float(m.group(2)), m.group(4).strip()))
    return found


def print_attribution(script_frames, lap_folders, keep):
    laps = defaultdict(list)
    for folder in lap_folders:
        for key, value in read_laps(folder).items():
            laps[key].extend(value)
    groups = defaultdict(list)
    for day, seed, trial, tick, length, bucket, excess, render, steps, label in sorted(script_frames):
        for group in groups[(day, seed)]:
            if abs(group["tick"] - tick) <= 1:
                group["runs"].append(f"{trial} {length / 1000:.1f}")
                break
        else:
            groups[(day, seed)].append({"tick": tick, "bucket": bucket, "runs": [f"{trial} {length / 1000:.1f}"]})
    print("\n### The same frames, with the calls the headless laps name at their tick\n")
    print("| day | seed | tick | frame ms by run | bucket | calls of 2 ms or more at that tick (headless laps) |")
    print("|---|---:|---:|---|---|---|")
    for (day, seed), found in sorted(groups.items()):
        for group in sorted(found, key=lambda g: g["tick"]):
            names = []
            for tick, call, ms, detail in laps[(day, seed)]:
                if abs(tick - group["tick"]) <= 1 and ms >= 2.0 and not WRAPPERS.search(call):
                    text = f"{call} {ms:.1f}" + (f" {re.sub(r' laid=.*', '', detail)[:24]}" if detail else "")
                    if text not in names:
                        names.append(text)
            print(f"| {day} | {seed} | {group['tick']} | {', '.join(group['runs'])} | {group['bucket']} | "
                  f"{'; '.join(names[:3]) or '-'} |")


if __name__ == "__main__":
    main()
