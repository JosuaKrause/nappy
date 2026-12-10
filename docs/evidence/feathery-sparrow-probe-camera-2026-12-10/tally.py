#!/usr/bin/env python3
"""Rebuild tally.md from the gate runs and the probe sights beside it.

    python3 tally.py > tally.md          (run from this folder)

Reads gates/before/*.txt.gz and gates/after/*.txt.gz (the lines SHOWS, DOGTHOUGHT, REACHPEAK, DOGSENT and the
summaries of the gate probe's runs) and probes/{before,after}/curly_puffin_sight.txt.gz. A walk is paired by
walker and seed; a bubble by its place in the walk's order when the order of the bubbles' ids is the same on
both sides, and a walk whose order changed is listed as such. A step of the probe is 0.1 s.
"""

import collections
import glob
import gzip
import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))
LINE = re.compile(r"^(\w+) day (\d) seed (\d+) \[\w+\] (\w+): (.*)$")
SUMMARIES = ("HELD", "HELDNONE", "NTWSUMMARY", "BLOCKEDSUMMARY", "FIRSTASKSUMMARY", "DOGSENTSUMMARY")
RUNS = ("his1.5", "stand2.0", "day2", "instant")


def lines(path: str) -> list[str]:
    with gzip.open(path, "rt") as f:
        return f.read().splitlines()


def read_run(path: str) -> dict:
    run: dict = {"SHOWS": {}, "DOGTHOUGHT": {}, "REACHPEAK": {}, "DOGSENT": {}, "summary": []}
    for text in lines(path):
        m = LINE.match(text)
        if m and m.group(1) in ("SHOWS", "DOGTHOUGHT", "REACHPEAK", "DOGSENT"):
            run[m.group(1)][(m.group(4), int(m.group(3)))] = m.group(5)
        elif text.split(" ")[0] in SUMMARIES:
            run["summary"].append(text)
    return run


def bubbles(body: str) -> list[tuple[str, float]]:
    out = []
    for item in body.split(" | "):
        name, span = item.rsplit(" ", 1)
        hint, case, row = name.split("/", 2)
        out.append((hint if hint == "way_to_park" else f"{case}/{row}", float(span.split("..")[0])))
    return out


def thought(body: str) -> str:
    m = re.match(r"(\w+) at ([\d.]+)", body)
    return f"{m.group(1)} at {m.group(2)}" if m else body[:40]


def histogram(deltas: list[float]) -> str:
    if not deltas:
        return "-"
    count = collections.Counter(round(d, 1) for d in deltas)
    return ", ".join(f"{k}: {count[k]}" for k in sorted(count))


def peak(body: str) -> float:
    m = re.search(r"landing ([\d.]+) a second", body)
    return float(m.group(1)) if m else -1.0


def main() -> None:
    rows = []
    moved = []
    reordered: dict[int, list[str]] = {}
    late = []
    for name in RUNS:
        for seeds in ("1-150", "1000-1149", "1150-1299"):
            b = read_run(f"{HERE}/gates/before/{name}-{seeds}.txt.gz")
            a = read_run(f"{HERE}/gates/after/{name}-{seeds}.txt.gz")
            dog, stall = [], []
            n_moved = n_thought = n_order = 0
            for key, body in b["SHOWS"].items():
                bb, ab = bubbles(body), bubbles(a["SHOWS"][key])
                if bb != ab:
                    n_moved += 1
                if [i for i, _ in bb] != [i for i, _ in ab]:
                    n_order += 1
                    if name == "instant":
                        reordered.setdefault(key[1], []).append(
                            f"{key[0]}|{','.join(i for i, _ in bb)}|{','.join(i for i, _ in ab)}")
                    continue
                for (ident, t0), (_, t1) in zip(bb, ab):
                    if ident.endswith("/dog_walker"):
                        dog.append(t1 - t0)
                    elif ident.endswith("/market_stall"):
                        stall.append(t1 - t0)
            for key, body in b["DOGTHOUGHT"].items():
                if thought(body) != thought(a["DOGTHOUGHT"][key]):
                    n_thought += 1
                    moved.append(f"{key[0]} {key[1]}: {thought(body)} -> {thought(a['DOGTHOUGHT'][key])}")
            landed = [peak(v) for v in b["REACHPEAK"].values() if peak(v) >= 0]
            landed_a = [peak(v) for v in a["REACHPEAK"].values() if peak(v) >= 0]
            over = lambda xs: sum(1 for x in xs if x > 6.0)  # noqa: E731
            differ = sum(1 for x, y in zip(b["summary"], a["summary"]) if x != y)
            rows.append(
                f"| {name} | {seeds} | {len(b['SHOWS'])} | {n_moved} | {histogram(dog)} | {histogram(stall)} | {n_thought} "
                f"| {over(landed)}/{len(landed)} -> {over(landed_a)}/{len(landed_a)} | {n_order} | {differ} |")
            if name == "instant":
                for key, body in b["DOGSENT"].items():
                    after = a["DOGSENT"][key]
                    if body.split("lesson streets")[0] != after.split("lesson streets")[0] and key[0] == "LINE":
                        tail = lambda s: s.split("|")[-1].strip()  # noqa: E731
                        late.append(f"- seed {key[1]}: before: {body.split('; lesson')[0]} ({tail(body)}); "
                                    f"after: {after.split('; lesson')[0]} ({tail(after)})")
    print("# Tally: the gates before and after the camera's move\n")
    print("Made by `tally.py` from the files beside it; see README.md.\n")
    print("## Per run\n")
    print("| gate run | seeds | walks | walks with a bubble moved | dog walker's thought: second moved by (steps: walks) "
          "| the stall's thought: second moved by | walks where his thought's case or second moved "
          "| his noise over the walking decay (6.0 a second) before -> after, of the landed walks "
          "| walks whose order of bubbles changed | summary lines that differ |")
    print("|---" * 10 + "|")
    print("\n".join(rows))
    print("\nA walk of the `instant` runs counts each of the three walkers (LINE, CROSSING, HIS) once per seed.\n")
    print("## Walks where his thought (the dog walker's) moved in case or second\n")
    print("\n".join(f"- {m}" for m in moved))
    print("\n## Walks whose order of bubbles changed (instant runs; the walkers, then the order before and after)\n")
    for seed in sorted(reordered):
        walkers = reordered[seed]
        before, after = walkers[0].split("|")[1:]
        print(f"- seed {seed} ({', '.join(w.split('|')[0] for w in walkers)}): {before}  ->  {after}")
    print("\n## Where the dog walker was created, on the LINE walker (DOGSENT), when it moved\n")
    print("\n".join(late) if late else "- none")
    print("\n## Probe curly_puffin_sight.gd (first sight of every thing along day 1's walk)\n")
    sights = {}
    for state in ("before", "after"):
        found = collections.defaultdict(list)
        for text in lines(f"{HERE}/probes/{state}/curly_puffin_sight.txt.gz"):
            m = re.match(r"SEEN day \d seed (\d+) (\S+) t=([\d.]+)", text)
            if m:
                found[(int(m.group(1)), m.group(2))].append(float(m.group(3)))
        sights[state] = found
    paired = same = step = 0
    longer = []
    groups = []
    for key in sorted(sights["before"]):
        bt, at = sorted(sights["before"][key]), sorted(sights["after"].get(key, []))
        if len(bt) != len(at):
            groups.append(f"{key[0]}/{key[1]}: {len(bt)} -> {len(at)}")
            continue
        for x, y in zip(bt, at):
            paired += 1
            d = round(y - x, 1)
            if d == 0:
                same += 1
            elif d == 0.1:
                step += 1
            else:
                longer.append(f"{key[0]}/{key[1]} +{d}")
    print(f"- Sights parsed: {sum(map(len, sights['before'].values()))} before, "
          f"{sum(map(len, sights['after'].values()))} after; paired within a seed and row by the sorted times: {paired}; "
          f"unchanged {same}, later by 0.1 s {step}, later by more: {', '.join(longer) or 'none'}.")
    print(f"- Seed-and-row groups with a different number of sights: {len(groups)} ({'; '.join(groups)}).")


if __name__ == "__main__":
    main()
