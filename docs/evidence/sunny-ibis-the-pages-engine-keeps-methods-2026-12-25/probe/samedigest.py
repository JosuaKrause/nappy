"""samedigest.py A B...: whether two replays on a page are the same on every tick, each kind by itself."""
import json, sys
O = "out/"
def load(n):
    d = json.load(open(O + n + ".json"))
    e = [l for l in d["logs"] if "ERROR" in l] + d["errors"]
    return next(json.loads(b) for b in d["blobs"] if '"digests"' in b), e
for a, b in zip(sys.argv[1::2], sys.argv[2::2]):
    (x, ex), (y, ey) = load(a), load(b)
    row = []
    for k in x["digests"]:
        p, q = x["digests"][k], y["digests"][k]
        bad = [i for i, (m, n) in enumerate(zip(p, q)) if m != n]
        row.append(f"{k} {len(bad)}" + (f" (first {bad[0]})" if bad else ""))
    print(f"{a} {b}: ticks {len(x['digests']['her'])} {len(y['digests']['her'])}; distinct {', '.join(f'{k} {len(set(v))}' for k, v in x['digests'].items())}; differ: {', '.join(row)}; errors {len(ex)} {len(ey)}")
