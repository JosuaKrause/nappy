"""Prints main's, v0.29.0's and the diagnostics' whole-mode tick by day over every complete run of the tree (microseconds a tick:
minimum, median, maximum and the number of runs), and the five t00-beside-t12 batches' day-1 differences.
Usage: python3 -I by_day.py [DIR]   (DIR holds results.json.gz; the default is raw/ beside this file)"""
import gzip, json, os, re, statistics as st, sys
HERE = os.path.dirname(os.path.abspath(__file__))
RAW = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "raw")
res = json.load(gzip.open(os.path.join(RAW, "results.json.gz"), "rt"))
runs = {}  # (tree, round) -> {day: mean whole-mode tick}
for tag, cases in res.items():
    r, t = re.match(r"r(\d+)-(\w+)", tag).groups()
    by = {}
    n = 0
    for c in cases:
        if c["mode"] == "whole":
            by.setdefault(c["day"], []).append(sum(c["medians"]))
            n += 1
    if n >= 36:
        runs[(t, int(r))] = {d: st.mean(v) for d, v in by.items()}
for t in ("t00", "t12", "dx", "dy"):
    rs = sorted((r, v) for (tt, r), v in runs.items() if tt == t)
    print("%s: %d runs (rounds %s)" % (t, len(rs), ", ".join(str(r) for r, _ in rs)))
    for d in (1, 9, 14):
        v = [x[d] for _, x in rs]
        print("  day %d: min %.0f, median %.0f, max %.0f" % (d, min(v), st.median(v), max(v)))
print("t12 minus t00, the batches that ran the two at the same moment (day 1 / day 9 / day 14):")
done = [(int(m[1]), m[2], m[3]) for m in (re.match(r"batch done: (\d+) (\w+) (\w+)", l) for l in open(os.path.join(RAW, "progress.txt"))) if m]
batches = set()
for i, (r, a, b) in enumerate(done):  # a tree named twice in a round wrote its files twice: only its last batch counts
    if {a, b} == {"t00", "t12"} and not any(a in x[1:] or b in x[1:] for x in done[i + 1:] if x[0] == r):
        batches.add(r)
for r in sorted(batches):
    print("  round %d: %s" % (r, " / ".join("%+.0f" % (runs[("t12", r)][d] - runs[("t00", r)][d]) for d in (1, 9, 14))))
