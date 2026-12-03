"""Turns the crowd tick probe's logs of a directory into results.json.gz, the compact form summarize.py reads.

Usage: python3 -I compact.py DIR      (DIR holds r<round>-<tree>.log or .log.gz files)

Each log has one CROWD_TICK_JSON line per case and mode (the probe's output, tests/probes/m159_crowd_tick_cost.gd). A case
keeps what the tables read: its seed, day, walk and repetition, its agent count, the median over the 600 timed ticks of
each column (whole mode: one column, or two on the trees that time the agents apart; split mode: one per part of the
tick), and its chain (the SHA-256 over every agent's position and speed, which says two runs moved everybody alike).
The per-tick rows stay in the logs, which are not kept in the repository; every figure the tables print is one of these
medians or a mean of them."""
import glob, gzip, json, os, re, statistics as st, sys

def lines(path):
    return (gzip.open(path, "rt") if path.endswith(".gz") else open(path))

def main(directory):
    out = {}
    for path in sorted(glob.glob(os.path.join(directory, "r*-*.log")) + glob.glob(os.path.join(directory, "r*-*.log.gz"))):
        tag = re.match(r"(r\d+-\w+)\.log", os.path.basename(path).replace(".gz", ""))[1]
        cases = []
        for line in lines(path):
            if line.startswith("CROWD_TICK_JSON "):
                j = json.loads(line[len("CROWD_TICK_JSON "):])
                cases.append({"seed": j["seed"], "day": j["day"], "walk": j["walk"], "repetition": j["repetition"],
                              "mode": j["mode"], "agents": j["agents"], "columns": j["columns"],
                              "medians": [st.median(r[i] for r in j["rows"]) for i in range(len(j["columns"]))],
                              "chain": j["chain"], "engine": j["engine"], "processor": j["processor"]})
        out[tag] = cases
    with gzip.open(os.path.join(directory, "results.json.gz"), "wt") as f:
        json.dump(out, f, separators=(",", ":"))
    print(len(out), "runs,", sum(len(v) for v in out.values()), "cases written to", os.path.join(directory, "results.json.gz"))

if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    main(sys.argv[1])
