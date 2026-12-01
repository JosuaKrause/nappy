"""Measure what the danger cues cost before and after misty-raven's changes, one engine at a time.

Three parts, each run in rounds that rotate which revision goes first, so a drift in the machine's
load does not fall on one revision:

  probe    tests/probes/misty_raven_cues_cost.gd on both checkouts (the same probe file, copied over
           the base's): per-tick microseconds of the halo, the edge's measuring and the crowd's sweep
           on two seeds, days 1, 9 and 14, two walks, plus a digest of everything decided.
  frames   the whole game, headless, with --frame-record and the same walk, per seed and day: the
           frame record's buckets are read per frame.
  window   one windowed pair of the same run (the window is not raised, and a covered window may skip
           its draw step: the share of undrawn frames is kept beside it).

Each run is preceded by tools/machine-quiet.py's reading, kept beside it; a busy machine is warned of
and never waited for (inbox #1829). Both checkouts must be clean on their tracked files, and the
runtime files are hashed before the first run and checked again before every one.

usage: measure.py --base DIR --after DIR --output NEW_DIR --part probe|frames|window
                  [--rounds N] [--godot PATH] [--tools DIR_WITH_machine-quiet.py]
"""

import argparse
import gzip
import hashlib
import json
import os
import shutil
import statistics
import subprocess
import sys
import time
from pathlib import Path

PROBE = "tests/probes/misty_raven_cues_cost.gd"
RUNTIME_PATHS = ["src", "scenes", "project.godot", "assets"]
WALK = "2.6e15.5n1w4n1e11n11s1w4s1e15.5s"
SEEDS = [67, 4242]
DAYS = [1, 9, 14]
PLAY_SECONDS = 40
SKIP_SECONDS = 8.0
BUCKETS = ["frame_usec", "cues_usec", "influence_usec", "events_usec", "crowd_usec"]


def git(root, *args):
    return subprocess.check_output(["git", *args], cwd=root, text=True).strip()


def snapshot(root):
    if git(root, "status", "--porcelain", "--untracked-files=no"):
        raise SystemExit(f"checkout has tracked changes: {root}")
    digest = hashlib.sha256()
    for name in sorted(git(root, "ls-files", *RUNTIME_PATHS).splitlines()):
        digest.update(name.encode() + b"\0" + hashlib.sha256((root / name).read_bytes()).digest())
    return {"revision": git(root, "rev-parse", "HEAD"), "runtime_sha256": digest.hexdigest()}


def windowed_engines():
    found = []
    for line in subprocess.check_output(["ps", "-axo", "pid=,args="], text=True).splitlines():
        if "Godot.app" in line and "--headless" not in line and "godot-mcp" not in line:
            found.append(line.strip()[:160])
    return found


def machine(tools, path):
    result = subprocess.run([sys.executable, str(tools / "machine-quiet.py"), "--json",
                             "--record", str(path)], capture_output=True, text=True)
    try:
        return json.loads(result.stdout)
    except ValueError:
        return {"unreadable": result.stdout[:200]}


def quantile(values, share):
    ordered = sorted(values)
    return ordered[min(len(ordered) - 1, int(share * len(ordered)))]


def stats(values):
    if not values:
        return None
    return {"n": len(values), "mean": round(statistics.fmean(values), 2),
            "p50": quantile(values, 0.5), "p95": quantile(values, 0.95),
            "p99": quantile(values, 0.99), "max": max(values)}


def probe_part(args, roots, identity, out):
    results = []
    names = list(roots)
    for round_index in range(args.rounds):
        shift = round_index % len(names)
        for name in names[shift:] + names[:shift]:
            root = roots[name]
            if snapshot(root) != identity[name]:
                raise SystemExit(f"runtime changed before {name} round {round_index + 1}")
            label = f"probe-{name}-r{round_index + 1}"
            reading = machine(args.tools, out / f"{label}.machine.json")
            print(f"{time.strftime('%H:%M:%S')} {label} busy={reading.get('busy')}", flush=True)
            log = subprocess.run(["./tools/test.sh", "probes/misty_raven_cues_cost.gd"], cwd=root,
                                 capture_output=True, text=True, env=dict(os.environ, GODOT=args.godot))
            runs = [json.loads(line.split(" ", 1)[1]) for line in log.stdout.splitlines()
                    if line.startswith("CUES_COST_JSON ")]
            with gzip.open(out / f"{label}.jsonl.gz", "wt") as handle:
                for run in runs:
                    handle.write(json.dumps(run) + "\n")
            results.append({"label": label, "revision": name, "round": round_index + 1,
                            "exit": log.returncode, "runs": len(runs), "machine": reading,
                            "summary": [summarise_probe(run) for run in runs]})
            (out / "probe-results.json").write_text(json.dumps(results, indent=1) + "\n")


def summarise_probe(run):
    columns = run["columns"]
    rows = [row for row in run["rows"] if not row[columns.index("crying")]]
    entry = {"seed": run["seed"], "day": run["day"], "walk": run["walk"], "chain": run["chain"],
             "most_badges": run["most_badges"], "ticks_counted": len(rows),
             "crying_ticks": run["crying_ticks"], "agents": run["agents"]}
    for column in ("halo", "edge", "sources", "pairs"):
        entry[column] = stats([row[columns.index(column)] for row in rows])
    entry["positives_max"] = max(row[columns.index("positives")] for row in run["rows"])
    return entry


def frame_flags(seed, day):
    return ["--seed", str(seed), "--day", str(day), "--no-title", "--invincible",
            "--no-focus-pause", "--no-save", "--no-telemetry", "--after", str(PLAY_SECONDS),
            "--walk", WALK, "--frame-record", "--disable-vsync"]


def frames_part(args, roots, identity, out, window):
    results = []
    names = list(roots)
    combos = [(67, 1)] if window else [(seed, day) for seed in SEEDS for day in DAYS]
    kind = "window" if window else "frames"
    for round_index in range(args.rounds):
        shift = round_index % len(names)
        for seed, day in combos:
            for name in names[shift:] + names[:shift]:
                root = roots[name]
                if snapshot(root) != identity[name]:
                    raise SystemExit(f"runtime changed before {name}")
                label = f"{kind}-{name}-s{seed}-d{day}-r{round_index + 1}"
                reading = machine(args.tools, out / f"{label}.machine.json")
                other = windowed_engines() if window else []
                print(f"{time.strftime('%H:%M:%S')} {label} busy={reading.get('busy')} "
                      f"other windowed engines={len(other)}", flush=True)
                command = [args.godot, "--path", str(root)] + ([] if window else ["--headless"])
                command += ["--", *frame_flags(seed, day)]
                log = subprocess.run(command, cwd=root, capture_output=True, text=True, timeout=400)
                record = None
                for line in log.stdout.splitlines():
                    if line.startswith("Frame record: "):
                        record = Path(line[len("Frame record: "):].strip())
                entry = {"label": label, "revision": name, "seed": seed, "day": day,
                         "round": round_index + 1, "exit": log.returncode, "machine": reading,
                         "other_windowed_engines": other, "window": window}
                if record and record.exists():
                    entry.update(summarise_record(json.loads(record.read_text())))
                    record.unlink()
                results.append(entry)
                (out / f"{kind}-results.json").write_text(json.dumps(results, indent=1) + "\n")


def summarise_record(data):
    columns = data["columns"]
    rows = data["rows"]
    first = rows[0][columns.index("start_usec")]
    kept = [row for row in rows if (row[columns.index("start_usec")] - first) / 1e6 >= SKIP_SECONDS
            and row[columns.index("crowd_agents")] > 0]
    entry = {"frames": len(kept), "undrawn": sum(1 for row in kept if not row[columns.index("drawn")]),
             "build": data["environment"].get("build"),
             "display_server": data["environment"].get("display_server"),
             "live_events_median": statistics.median(row[columns.index("live_events")] for row in kept),
             "crowd_median": statistics.median(row[columns.index("crowd_agents")] for row in kept)}
    for bucket in BUCKETS:
        entry[bucket] = stats([row[columns.index(bucket)] for row in kept])
    return entry


def main():
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--base", required=True, type=Path, help="checkout of the base revision")
    parser.add_argument("--after", required=True, type=Path, help="checkout of the changed revision")
    parser.add_argument("--output", required=True, type=Path, help="new scratch directory")
    parser.add_argument("--part", required=True, choices=["probe", "frames", "window"])
    parser.add_argument("--rounds", type=int, default=2)
    parser.add_argument("--godot", default=os.environ.get("GODOT")
                        or "/Applications/Godot.app/Contents/MacOS/Godot")
    parser.add_argument("--tools", type=Path, default=Path(__file__).resolve().parents[3] / "tools",
                        help="the directory holding machine-quiet.py")
    args = parser.parse_args()
    roots = {"base": args.base.resolve(), "after": args.after.resolve()}
    identity = {name: snapshot(root) for name, root in roots.items()}
    args.output.mkdir(parents=True)
    (args.output / "identity.json").write_text(json.dumps(identity, indent=1) + "\n")
    for root in roots.values():
        if not (root / PROBE).exists():
            shutil.copy(Path(__file__).resolve().parents[3] / PROBE, root / PROBE)
    if args.part == "probe":
        probe_part(args, roots, identity, args.output)
    else:
        frames_part(args, roots, identity, args.output, args.part == "window")


if __name__ == "__main__":
    main()
