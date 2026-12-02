"""Reads the runs of this folder's measurement and prints touch-frames.md and runs.md.

Usage: python3 analyze.py SCRATCH   (SCRATCH holds the run folders of measure.py, each with a
*.record.json.gz, a *.log and *.machine-before.json; the folders are not kept in the repository).

Folders: main-I-DAY-SEED (main), change-I-DAY-SEED (the first build: its draw at oversampling 1.0),
fin-I-DAY-SEED (the built cut, which draws at its viewport's oversampling), and big-main, big-change,
fin-big (1920x1080: 00 is day 8 seed 4242, 01 day 10 seed 67). The touch frame of a run is main's
frame of the largest physics_tail after the first 20 physics ticks, and the same physics tick
(within 2) in the other runs of the walk. 'Elsewhere' is the largest physics_tail outside the touch.
"""
import glob
import gzip
import json
import re
import sys

T = sys.argv[1]
PLAN = ["8-4242", "10-4242", "11-4242", "8-67", "10-67", "11-67"]


def frames(path):
    d = json.loads(gzip.decompress(open(path, "rb").read()))
    ix = {k: i for i, k in enumerate(d["columns"])}
    tick, out = 0, []
    for r in d["rows"]:
        tick += r[ix["physics_steps"]]
        out.append({"tick": tick, "frame": r[ix["frame_usec"]] / 1000, "tail": r[ix["physics_tail_usec"]] / 1000,
                    "res": r[ix["resistance_usec"]] / 1000})
    return out


def run(folder, label=None):
    rec = glob.glob(f"{folder}/{label or '*'}.record.json.gz")[0]
    base = rec[: -len(".record.json.gz")]
    machine = json.load(open(base + ".machine-before.json"))
    log = open(base + ".log", errors="replace").read()
    return {"frames": frames(rec), "load": machine.get("load_per_core"), "memory": machine.get("memory_level"),
            "seconds": json.load(open(folder + "/results.json"))[0]["seconds"],
            "engines": len(json.load(open(folder + "/results.json"))[0]["other_engines_seen"]),
            "warmup": [float(x) for x in re.findall(r"\[WARMUP\] ([\d.]+) ms", log)]}


def touch(main_frames):
    return max((f for f in main_frames if f["tick"] > 20), key=lambda f: f["tail"])


def at(frs, tick):
    return max((f for f in frs if abs(f["tick"] - tick) <= 2), key=lambda f: f["tail"])


def elsewhere(frs, tick):
    return max(f["tail"] for f in frs if abs(f["tick"] - tick) > 5 and f["tick"] > 30)


def table(title, sets, labels):
    print(f"## {title}\n")
    head = "| day / seed | touch tick | " + " | ".join(f"{n} tail ms | {n} frame ms" for n in labels) + " | elsewhere main / built ms | load per core (main / built) |"
    print(head)
    print("|" + "---|" * (head.count("|") - 1))
    for name, runs in sets:
        t = touch(runs[0]["frames"])
        cells = []
        for r in runs:
            c = at(r["frames"], t["tick"])
            cells.append(f"{c['tail']:.1f} | {c['frame']:.1f}")
        print(f"| {name} | {t['tick']} | " + " | ".join(cells)
              + f" | {elsewhere(runs[0]['frames'], t['tick']):.1f} / {elsewhere(runs[-1]['frames'], t['tick']):.1f}"
              + f" | {runs[0]['load']:.2f} / {runs[-1]['load']:.2f} |")
    print()


if __name__ == "__main__":
    sets = []
    for i, s in enumerate(PLAN):
        sets.append((s.replace("-", " / "), [run(f"{T}/main-{i}-{s}"), run(f"{T}/change-{i}-{s}"), run(f"{T}/fin-{i}-{s}")]))
    table("1280x720, the six walks", sets, ["main", "first build", "built cut"])
    print("## The dawn: what the HUD's warm-up of a mark on offer took (`[WARMUP]` lines of the built cut's runs)\n")
    print("| day / seed | the mark's offer ms | the task's offer ms |\n|---|---:|---:|")
    for name, runs in sets:
        w = runs[-1]["warmup"]
        print(f"| {name} | {w[0]:.2f} | {w[1]:.2f} |" if len(w) > 1 else f"| {name} | {w} | |")
    print()
    big = []
    for j, name in enumerate(["8 / 4242", "10 / 67"]):
        lab = ["00-windowed-day8-seed4242-r1", "01-windowed-day10-seed67-r1"][j]
        big.append((name, [run(f"{T}/big-main", lab), run(f"{T}/big-change", lab), run(f"{T}/fin-big", lab)]))
    table("1920x1080 (content scale 1.5)", big, ["main", "first build", "built cut"])
    print("## Machine\n")
    print("| run | seconds | load per core before | memory level | other engines seen |\n|---|---:|---:|---:|---:|")
    for n, runs in sets:
        for lab, r in zip(["main", "first build", "built cut"], runs):
            print(f"| {n} {lab} | {r['seconds']} | {r['load']} | {r['memory']} | {r['engines']} |")
    for n, runs in big:
        for lab, r in zip(["main", "first build", "built cut"], runs):
            print(f"| 1080p {n} {lab} | {r['seconds']} | {r['load']} | {r['memory']} | {r['engines']} |")
