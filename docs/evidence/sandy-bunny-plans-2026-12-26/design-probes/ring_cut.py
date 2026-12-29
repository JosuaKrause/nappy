#!/usr/bin/env python3
"""For ring N of graph.json: which scripts, taken out of the graph, leave the smallest rings.

  python3 ring_cut.py N [--list] [--greedy K]
"""
import json, sys, collections, os
d = json.load(open(os.path.join(os.path.dirname(__file__), "graph.json")))
g, loc, rings = d["graph"], d["loc"], d["rings"]
def sccs(nodes, g):
    nodes = set(nodes)
    idx, low, on, st, out, n = {}, {}, set(), [], [], [0]
    for root in sorted(nodes):
        if root in idx: continue
        work = [(root, iter([w for w in g[root] if w in nodes]))]
        idx[root] = low[root] = n[0]; n[0] += 1; st.append(root); on.add(root)
        while work:
            v, it = work[-1]
            for w in it:
                if w not in idx:
                    idx[w] = low[w] = n[0]; n[0] += 1; st.append(w); on.add(w)
                    work.append((w, iter([x for x in g[w] if x in nodes]))); break
                elif w in on:
                    low[v] = min(low[v], idx[w])
            else:
                work.pop()
                if work: low[work[-1][0]] = min(low[work[-1][0]], low[v])
                if low[v] == idx[v]:
                    c = []
                    while True:
                        w = st.pop(); on.discard(w); c.append(w)
                        if w == v: break
                    out.append(c)
    return sorted((c for c in out if len(c) > 1), key=len, reverse=True)
ring = rings[int(sys.argv[1])]
if "--list" in sys.argv:
    ins = collections.Counter(); outs = {}
    for p in ring:
        outs[p] = [q for q in g[p] if q in ring]
        for q in outs[p]: ins[q] += 1
    for p in sorted(ring, key=lambda p: -ins[p]):
        print(f"{ins[p]:3} in {len(outs[p]):3} out {loc[p]:5} lines  {p}")
    sys.exit()
k = int(sys.argv[sys.argv.index("--greedy") + 1]) if "--greedy" in sys.argv else 8
left = set(ring); taken = []
for _ in range(k):
    best = None
    for p in sorted(left):
        cs = sccs(left - {p}, g)
        score = (sum(len(c) ** 2 for c in cs), )
        if best is None or score < best[0]: best = (score, p, [len(c) for c in cs])
    if best is None: break
    left.discard(best[1]); taken.append(best[1])
    print(f"take out {best[1]} ({loc[best[1]]} lines) -> rings left {best[2][:12]}")
    if not best[2]: break
