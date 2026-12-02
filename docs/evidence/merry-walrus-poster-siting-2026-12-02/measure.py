"""Take desktop frame records of whole route-rig days, one engine of ours at a time.

Each run is one day played by the dev route rig (`--route mark,task,calm,home`: the rig walks her to
the day's chalk mark, its task, the nearest calm area and home through the ordinary input path, so
the crowd, the events, the cues, the resistance and the scenery run as they do for a player) with
`--frame-record` and the frame the player sees (`--player-view`). A windowed run keeps the project's
own VSync setting, as a player has it; the harness never raises a window and never passes
`--always-on-top`. A headless run has no renderer, so its `draw`, `render` and `wait` are not costs.

Every run reads the machine (`tools/machine-quiet.py --record`) before and after, samples the other
engine processes during it, and is kept whatever the load: the load is recorded, not waited out
(inbox #1829 in misty-bison). A windowed run waits only for another *windowed* engine to end.

  python3 measure.py --root CHECKOUT --output NEW_DIR --mode windowed \\
      --plan 1:4242 3:4242 8:4242 --repeats 2
  python3 measure.py --help
"""

import argparse
import gzip
import json
import os
import subprocess
import sys
import threading
import time
from pathlib import Path

ROUTE = "mark,task,calm,home"
RUN_TIMEOUT_SECONDS = 330
AFTER_SECONDS = 300  # the default of `--after`
WAIT_FOR_WINDOWED_ENGINES_SECONDS = 900


def engines(own_pid):
    """The other Godot processes now: (pid, headless, command line)."""
    found = []
    for line in subprocess.check_output(["ps", "-axo", "pid=,args="], text=True).splitlines():
        parts = line.split(None, 1)
        if len(parts) < 2 or int(parts[0]) == own_pid:
            continue
        program = parts[1].split(None, 1)[0].rsplit("/", 1)[-1]
        if program == "Godot":
            found.append((int(parts[0]), "--headless" in parts[1], parts[1][:220]))
    return found


def machine(root, path):
    """Writes the machine-quiet reading to path; answers its short form."""
    subprocess.run(["uv", "run", "python", "tools/machine-quiet.py", "--record", str(path)], cwd=root,
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False)
    try:
        reading = json.loads(path.read_text())
    except (OSError, ValueError):
        return None
    return {key: reading.get(key) for key in ("load_1min", "load_per_core", "cores", "memory_level",
                                              "quiet", "busy_reasons")}


def capture(godot, root, flags, headless, log_path):
    command = [godot] + (["--headless"] if headless else ["--resolution", "1280x720"])
    command += ["--path", str(root), "--", *flags]
    seen = {}
    stop = threading.Event()
    with log_path.open("w") as log:
        process = subprocess.Popen(command, stdout=log, stderr=subprocess.STDOUT)

        def sample():
            while not stop.wait(2.0):
                for pid, other_headless, line in engines(process.pid):
                    seen[pid] = (other_headless, line)

        sampler = threading.Thread(target=sample, daemon=True)
        sampler.start()
        try:
            status = process.wait(timeout=RUN_TIMEOUT_SECONDS)
        except subprocess.TimeoutExpired:
            process.kill()
            status = "timeout"
        stop.set()
        sampler.join()
    return command, status, seen


def after_prefix(log_path, prefix):
    found = None
    for line in log_path.read_text(errors="replace").splitlines():
        if line.startswith(prefix):
            found = line[len(prefix):].strip()
    return found


def route_lines(telemetry_log):
    """The run log's lines about the route, the home and what was ahead: what the rig did."""
    if not telemetry_log or not Path(telemetry_log).exists():
        return []
    out = []
    for line in Path(telemetry_log).read_text(errors="replace").splitlines():
        fields = line.split(None, 2)
        if len(fields) == 3 and fields[1] in ("route", "home", "ahead", "plan"):
            out.append(line[:300])
    return out[:60]


def main():
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--root", required=True, type=Path, help="the checkout to measure")
    parser.add_argument("--output", required=True, type=Path, help="a new scratch directory")
    parser.add_argument("--godot", help="Godot executable (else GODOT, else the macOS app)")
    parser.add_argument("--mode", choices=["windowed", "headless"], required=True)
    parser.add_argument("--plan", nargs="+", required=True, help="DAY:SEED pairs, e.g. 3:4242")
    parser.add_argument("--repeats", type=int, default=2, help="rounds over the whole plan")
    parser.add_argument("--warmup", action="store_true", help="one discarded run first")
    parser.add_argument("--after", type=int, default=300, help="seconds the rig plays before it quits")
    args = parser.parse_args()
    root = args.root.resolve()
    output = args.output.resolve()
    if output.exists():
        parser.error(f"output already exists: {output}")
    godot = args.godot or os.environ.get("GODOT") or "<godot>"
    if not os.access(godot, os.X_OK):
        parser.error(f"not executable: {godot}")
    scenarios = []
    for item in args.plan:
        day, seed = item.split(":")
        scenarios.append((int(day), int(seed)))
    schedule = []
    if args.warmup:
        schedule.append((scenarios[0], "warmup"))
    for round_index in range(args.repeats):
        shift = round_index % len(scenarios)
        for scenario in scenarios[shift:] + scenarios[:shift]:
            schedule.append((scenario, f"r{round_index + 1}"))
    output.mkdir(parents=True)
    revision = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=root, text=True).strip()
    dirty = subprocess.check_output(["git", "status", "--porcelain", "--untracked-files=no"],
                                    cwd=root, text=True).strip()
    provenance = {"command": sys.argv, "revision": revision, "tracked_changes": dirty,
                  "godot": godot, "mode": args.mode, "route": ROUTE,
                  "schedule": [[list(s), t] for s, t in schedule],
                  "started": time.strftime("%Y-%m-%dT%H:%M:%S")}
    (output / "provenance.json").write_text(json.dumps(provenance, indent=2) + "\n")
    results = []
    headless = args.mode == "headless"
    for order, ((day, seed), trial) in enumerate(schedule):
        label = f"{order:02d}-{args.mode}-day{day}-seed{seed}-{trial}"
        flags = ["--seed", str(seed), "--day", str(day), "--route", ROUTE, "--invincible", "--no-title",
                 "--no-focus-pause", "--no-save", "--frame-record", "--player-view",
                 "--after", str(args.after)]
        deadline = time.time() + WAIT_FOR_WINDOWED_ENGINES_SECONDS
        while not headless and any(not h for _, h, _ in engines(-1)):
            if time.time() > deadline:
                raise SystemExit("another windowed Godot kept running")
            time.sleep(5)
        before = machine(root, output / f"{label}.machine-before.json")
        started = time.strftime("%Y-%m-%dT%H:%M:%S")
        wall = time.time()
        command, status, seen = capture(godot, root, flags, headless, output / f"{label}.log")
        seconds = round(time.time() - wall, 1)
        after = machine(root, output / f"{label}.machine-after.json")
        record_path = after_prefix(output / f"{label}.log", "Frame record: ")
        telemetry = after_prefix(output / f"{label}.log", "[Telemetry] ")
        reasons = []
        if status != 0:
            reasons.append(f"exit {status}")
        if "SCRIPT ERROR" in (output / f"{label}.log").read_text(errors="replace"):
            reasons.append("script error in log")
        if not record_path or not Path(record_path).exists():
            reasons.append("no frame record written")
        else:
            data = json.loads(Path(record_path).read_text())
            columns = data["columns"]
            drawn = sum(row[columns.index("drawn")] for row in data["rows"])
            if not headless and drawn < len(data["rows"]) * 0.995:
                reasons.append(f"{len(data['rows']) - drawn} of {len(data['rows'])} frames not drawn")
            kept = output / f"{label}.record.json.gz"
            kept.write_bytes(gzip.compress(Path(record_path).read_bytes(), mtime=0))
        entry = {"label": label, "order": order, "day": day, "seed": seed, "trial": trial,
                 "mode": args.mode, "started": started, "seconds": seconds, "status": status,
                 "machine_before": before, "machine_after": after,
                 "other_engines_seen": sorted({f"{'headless' if h else 'WINDOWED'}: {text}"
                                                for h, text in seen.values()})[:8],
                 "other_windowed_seen": any(not h for h, _ in seen.values()),
                 "route_lines": route_lines(telemetry), "rejected": bool(reasons),
                 "reasons": reasons, "command": command}
        results.append(entry)
        (output / "results.json").write_text(json.dumps(results, indent=2) + "\n")
        load = before["load_per_core"] if before else None
        print(f"{started} {label} {seconds}s load/core {load} "
              f"{'REJECTED ' + '; '.join(reasons) if reasons else 'ok'}", flush=True)
    print(f"results: {output / 'results.json'}")


if __name__ == "__main__":
    main()
