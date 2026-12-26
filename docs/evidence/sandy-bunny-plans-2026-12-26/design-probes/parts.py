#!/usr/bin/env python3
"""Lays every script of src/ in one part of the plan, and shows which parts name each other.

  python3 parts.py [--pairs] [--list PART]

A part is a (folder, layer) group as PARTS says below; the layer is tools/layer_map.py's (layers.json). Prints each
part's scripts and lines, the parts it names, and the pairs of parts that name each other with the scripts that do it:
those names are what the contracts have to carry, since no part may depend on another part.
"""
import json, sys, os, collections
here = os.path.dirname(__file__)
d = json.load(open(os.path.join(here, "graph.json"))); lay = json.load(open(os.path.join(here, "layers.json")))
g, loc = d["graph"], d["loc"]
def part(p):
    q = p[4:]; L = lay[p]; top = q.split("/")[0] if "/" in q else ""
    sub = q.split("/")[2] if q.count("/") >= 3 else (q.split("/")[1] if q.count("/") >= 2 else "")
    if L == "data":
        if top == "events": return "D2 event rows"
        if top == "city": return "D3 city data"
        if top in ("visuals",) or q in ("sprites.gd", "palette.gd"): return "D4 art pages"
        return "D1 settings, enums, specs, texts"
    if L == "model":
        if top == "city": return "M1 city map and generator"
        if top == "routes": return "M2 routes and closures"
        if top == "events": return {"street_rules": "M3b street rules", "dawn_phases": "M3c dawn phases"}.get(sub, "M3 day plan")
        if top == "world": return "M0 map interface (world model)"
        if top in ("run", "autoload", "day", "ui", "crowd") or top == "": return "M4 run state"
        if top in ("interior", "finale"): return "M5 building and finale plans"
    if L == "world":
        if top == "city": return "W1 city ground, buildings, scenery"
        if top == "interior": return "W3 building world"
        return "W2 navigator, draw layers, world context"
    if L == "simulation":
        if top == "crowd": return "S1 crowd and traffic"
        if top == "events": return {"views": "S4 event looks", "behaviours": "S3 event behaviours"}.get(sub, "S2 event core")
        if top == "player": return "S6 hints" if "/hints/" in q else "S5 her and the baby"
        if top == "resistance": return "S7 resistance"
        if top == "city": return "S1 crowd and traffic" if "traffic" in q else "S8 city simulation bits"
    if L == "flow": return "F1 run flow"
    if L == "observers": return "O1 observers"
    if L == "view": return "V1 screens and HUD"
    if L == "root": return "R2 developer rigs" if top in ("dev",) else "R1 composition root"
    return "?? " + L + " " + top
P = {p: part(p) for p in loc}
n, l = collections.Counter(), collections.Counter()
for p in loc: n[P[p]] += 1; l[P[p]] += loc[p]
dep = collections.defaultdict(lambda: collections.defaultdict(list))
for p in loc:
    for q in g[p]:
        if P[p] != P[q]: dep[P[p]][P[q]].append((p, q))
if "--list" in sys.argv:
    w = sys.argv[sys.argv.index("--list") + 1]
    for p in sorted(loc):
        if P[p].startswith(w): print(loc[p], p)
    sys.exit()
print("part: scripts, lines -> parts it names (number of names)")
for k in sorted(n):
    print(f"{k:42} {n[k]:4} {l[k]:6}  -> " + ", ".join(f"{t.split()[0]} {len(v)}" for t, v in sorted(dep[k].items())))
print("total", sum(n.values()), sum(l.values()))
print("\npairs of parts that name each other (a -> b names, b -> a names), and the scripts of the thinner side:")
seen = set()
for a in sorted(n):
    for b in sorted(dep[a]):
        if a in dep[b] and (b, a) not in seen:
            seen.add((a, b)); ab, ba = dep[a][b], dep[b][a]
            thin = ab if len(ab) <= len(ba) else ba
            print(f"  {a.split()[0]} -> {b.split()[0]} {len(ab)}, back {len(ba)}")
            if "--pairs" in sys.argv:
                c = collections.Counter(f"{x.split('/')[-1]} names {y.split('/')[-1]}" for x, y in thin)
                for s, _ in c.most_common(8): print("        ", s)
