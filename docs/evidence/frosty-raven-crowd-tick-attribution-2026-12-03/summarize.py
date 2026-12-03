"""Reads raw/ of this folder and prints the tables of frosty-raven's attribution of the crowd tick.
  T1  per tree: the whole-mode tick of every run (microseconds a tick: every column summed, so "agents + tick" on the
      trees whose probe times the agents apart; the mean over the 36 cases of each case's median per-tick time).
  T2  paired readings: the two trees of one batch ran at the same moment, so a step's cost is the later tree's
      time minus the earlier tree's in the same batch. Printed for the coarse ladder (t00 to t12) and for the fine
      one (the bisecting trees ta to td inserted); a reading from a batch that started with another agent's Godot
      running is marked F and left out of the "clean" median.
  T2b the same paired differences per part of the tick (split mode).
  T3  split mode, per tree: each part's microseconds a tick (median over the tree's runs).
  T4  every run's start: the 1-minute load, the foreign Godot processes at start, the run's exit and seconds.
  T5  the whole-mode chains: how many of the 36 cases of a run end in the first tree's chain.
Usage: python3 -I summarize.py [DIR]   (DIR holds results.json.gz, progress.txt and the .load files; python3 -I compact.py DIR
writes the first from a directory of logs; the default is raw/ beside this file, the recorded results)"""
import glob, gzip, json, os, re, statistics as st, sys
HERE = os.path.dirname(os.path.abspath(__file__))
RAW = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "raw")
TREES = json.load(open(os.path.join(HERE, "trees.json")))
LABEL = {t["id"]: t["label"] for t in TREES}
COARSE = [t["id"] for t in TREES if not t.get("bisect")]
FINE = [t["id"] for t in sorted(TREES, key=lambda t: t["position"])]

agent_count = {}

def read_run(cases):
    whole, split, chains, by_day, agents_by_day = [], {}, {}, {}, {}
    for j in cases:
        key = (j["seed"], j["day"], j["walk"], j["repetition"])
        if j["mode"] == "whole":
            whole.append(sum(j["medians"]))
            chains[key] = j["chain"]
            by_day.setdefault(j["day"], []).append(sum(j["medians"]))
        else:
            for c, m in zip(j["columns"], j["medians"]):
                split.setdefault(c, []).append(m)
                if c == "agents":
                    agents_by_day.setdefault(j["day"], []).append(m)
        agent_count[j["day"]] = j["agents"]
    if len(whole) < 36:  # a run still going, or one that was stopped: no result
        return None
    return {"whole": st.mean(whole), "split": {c: st.mean(v) for c, v in split.items()}, "chains": chains,
            "day": {d: st.mean(v) for d, v in by_day.items()}, "agents_day": {d: st.mean(v) for d, v in agents_by_day.items()}}

runs = {}  # (round, tree) -> result
with gzip.open(os.path.join(RAW, "results.json.gz"), "rt") as f:
    for tag, cases in json.load(f).items():
        m = re.match(r"r(\d+)-(\w+)", tag)
        got = read_run(cases)
        if got:
            runs[(int(m[1]), m[2])] = got

def foreign(rnd, tree):
    """Godot processes of other agents running when this run started (the pair's own live in fr-* worktrees)."""
    p = os.path.join(RAW, "r%d-%s.load" % (rnd, tree))
    if not os.path.exists(p):
        return 0
    return sum(1 for l in open(p) if "odot" in l and "/worktrees/fr-" not in l and "exit=" not in l)

def spread(v, d=0):
    f = "%%.%df" % d
    return (f + " (" + f + " to " + f + ")") % (st.median(v), min(v), max(v))

print("== T1. whole-mode tick, microseconds a tick, every run (round: us); median (min to max) per tree")
for t in FINE:
    rs = sorted((k[0], v["whole"]) for k, v in runs.items() if k[1] == t)
    if rs:
        print(t, LABEL[t], "|", ", ".join("%d: %.0f" % r for r in rs), "| median", spread([v for _, v in rs]))

# Batches: progress.txt names the pair each round started together. A tree named twice in one round wrote its
# files twice (the later batch overwrote the earlier), so only its last batch of that round has data.
batches = []
for line in open(os.path.join(RAW, "progress.txt")):
    m = re.match(r"batch done: (\d+) (\w+) (\w+)", line)
    if m:
        batches.append((int(m[1]), m[2], m[3]))
valid = []
for i, (r, a, b) in enumerate(batches):
    if any(a in x[1:] or b in x[1:] for x in batches[i + 1:] if x[0] == r):
        continue
    if (r, a) in runs and (r, b) in runs:
        valid.append((r, a, b))

def steps(order):
    index = {t: i for i, t in enumerate(order)}
    out = {}
    for r, a, b in valid:
        if a in index and b in index:
            lo, hi = (a, b) if index[a] < index[b] else (b, a)
            out.setdefault((lo, hi), []).append(
                (r, runs[(r, lo)]["whole"], runs[(r, hi)]["whole"], foreign(r, lo) + foreign(r, hi) > 0, runs[(r, lo)], runs[(r, hi)]))
    return index, out

def show(name, order):
    index, paired = steps(order)
    print("== T2 (%s). paired readings, later tree minus earlier tree in one batch: round: microseconds, ratio; F = another agent's Godot at the start" % name)
    chain = 1.0
    chain_us = 0.0
    detail = {}
    for (lo, hi), rs in sorted(paired.items(), key=lambda kv: (index[kv[0][0]], index[kv[0][1]])):
        adjacent = index[hi] == index[lo] + 1
        diffs = [h - l for _, l, h, _, _, _ in rs]
        ratios = [h / l for _, l, h, _, _, _ in rs]
        clean = [(h - l, h / l) for _, l, h, f, _, _ in rs if not f]
        txt = ", ".join("%d%s: %+.0f %.3f" % (r, "F" if f else "", h - l, h / l) for r, l, h, f, _, _ in rs)
        cm = ("clean median %+.0f us (%.3f, n=%d)" % (st.median(c[0] for c in clean), st.median(c[1] for c in clean), len(clean))) if clean else "no clean reading"
        print("%s -> %s %s | %s | all median %+.0f us (%+.0f to %+.0f), ratio %.3f | %s" % (
            lo, hi, "" if adjacent else "(not adjacent)", txt, st.median(diffs), min(diffs), max(diffs), st.median(ratios), cm))
        if adjacent and hi != "t12":
            chain *= (st.median(c[1] for c in clean) if clean else st.median(ratios))
            chain_us += st.median(c[0] for c in clean) if clean else st.median(diffs)
            detail[(lo, hi)] = rs
    print("%s ladder up to the step before main: sum of the adjacent steps' clean medians %+.0f us, product of their ratios %.3f" % (name, chain_us, chain))
    print("== T2b (%s). paired split-mode differences per part, adjacent steps, median over the step's batches (microseconds a tick)" % name)
    cols = ["agents", "signals", "pockets", "resolve", "keep_room", "index", "claims", "give_way", "gates", "doors", "player"]
    print("step".ljust(10) + "".join(c.rjust(10) for c in cols) + "n".rjust(4))
    for (lo, hi), rs in sorted(detail.items(), key=lambda kv: index[kv[0][0]]):
        row = ""
        for c in cols:
            d = [x[5]["split"].get(c, 0) - x[4]["split"].get(c, 0) for x in rs]
            row += ("%+.0f" % st.median(d)).rjust(10)
        print((lo + ">" + hi).ljust(10) + row + str(len(rs)).rjust(4))

show("coarse", COARSE)
show("fine", FINE)

print("== T3. split mode, microseconds a tick per part (mean over the 36 cases), median over the tree's runs")
parts = ["agents", "signals", "pockets", "resolve", "keep_room", "index", "claims", "give_way", "gates", "doors", "player"]
print("tree".ljust(5) + "".join(c.rjust(10) for c in parts) + "sum".rjust(10))
for t in FINE:
    vs = [v for k, v in runs.items() if k[1] == t]
    if vs:
        row = {c: st.median(v["split"].get(c, 0) for v in vs) for c in parts}
        print(t.ljust(5) + "".join(("%.0f" % row[c]).rjust(10) for c in parts) + ("%.0f" % sum(row.values())).rjust(10))

print("== T4. every run's start")
for p in sorted(glob.glob(RAW + "/r*-*.load"), key=lambda p: (int(re.search(r"/r(\d+)-", p)[1]), os.path.basename(p))):
    txt = open(p).read()
    mm = re.search(r"load averages?: ([\d.]+)", txt)
    ex = re.search(r"exit=(\d+) seconds=(\d+)", txt)
    tag = os.path.basename(p)[:-5]
    r, t = re.match(r"r(\d+)-(\w+)", tag).groups()
    print(tag, "start", txt.splitlines()[0] if txt else "?", "1-min load", mm[1] if mm else "?", "exit", ex[1] if ex else "?",
          "seconds", ex[2] if ex else "?", "foreign Godot at start", foreign(int(r), t))

print("== T5. whole-mode chains over the 36 cases against the first tree's, per run")
ref = None
for t in FINE:
    for k in sorted(runs):
        if k[1] == t:
            ch = runs[k]["chains"]
            if ref is None:
                ref = ch
            print(t, "round", k[0], "cases equal to the first tree's", sum(1 for key in ch if ref.get(key) == ch[key]), "of", len(ch))

def by_day_pair(lo, hi):
    print("== T6 (%s beside %s). whole-mode tick by day (agents on the day: %s), microseconds a tick, every batch where both ran at the same moment" % (
        lo, hi, ", ".join("day %d: %d" % kv for kv in sorted(agent_count.items()))))
    for r, a, b in valid:
        if {a, b} == {lo, hi}:
            row = "round %d%s " % (r, "F" if foreign(r, lo) + foreign(r, hi) else "")
            for d in sorted(agent_count):
                x, y = runs[(r, lo)]["day"][d], runs[(r, hi)]["day"][d]
                row += "| day %d %s %.0f, %s %.0f (%+.0f, %.2f) " % (d, lo, x, hi, y, y - x, y / x)
            print(row)

by_day_pair("t00", "t12")
by_day_pair("t11", "t12")
by_day_pair("t08", "t09")
by_day_pair("t09", "t10")
by_day_pair("t06", "t07")
by_day_pair("t00", "ta")
by_day_pair("tc", "t08")

DIAG = {"dx": "main with the lane's 22 plain getters read as the mover's own fields in the two strategies (diagnostic_getters_read_directly.diff)",
        "dy": "dx, and also the lane's one-line delegations and the two position reads in the strategies and the crowd's own plain lane reads (diagnostic_lane_calls_read_directly.diff)"}
for d, what in DIAG.items():
    print("== T7 (%s). diagnostic %s beside main (t12): %s; nothing of it is proposed as a change" % (d, d, what))
    for r, a, b in valid:
        if d in (a, b):
            other = b if a == d else a
            x, y = runs[(r, d)], runs[(r, other)]
            same = sum(1 for k in x["chains"] if x["chains"][k] == y["chains"].get(k))
            row = "round %d%s: %s %.0f, %s %.0f (%+.0f us, ratio %.3f), chains equal in %d of 36 cases" % (
                r, "F" if foreign(r, d) + foreign(r, other) else "", d, x["whole"], other, y["whole"], x["whole"] - y["whole"], x["whole"] / y["whole"], same)
            row += " | by day (%s minus main): " % d + ", ".join("day %d %+.0f" % (dd, x["day"][dd] - y["day"][dd]) for dd in sorted(x["day"]))
            row += " | agents column %+.0f" % (x["split"]["agents"] - y["split"]["agents"])
            print(row)
