#!/usr/bin/env python3
"""Counts tests/: suites, lines, which layer's classes each suite names, and how each reaches the engine.

  python3 count_tests.py <repo>

A suite is a file tests/**/test_*.gd. Its "home" is the folder of src/ whose classes it names most often.
"scene": the suite awaits frames or adds a node to the tree (add_child, get_tree, await). "pure": neither.
"""
import re, sys, os, json, collections
repo = sys.argv[1]
here = os.path.dirname(__file__)
lay = json.load(open(os.path.join(here, "layers.json")))
names = {}
for p in lay:
    m = re.search(r'^class_name\s+(\w+)', open(os.path.join(repo, p), encoding="utf-8").read(), re.M)
    if m: names[m.group(1)] = p
suites, others = [], []
for d, _, fs in os.walk(os.path.join(repo, "tests")):
    for f in fs:
        if f.endswith(".gd"): (suites if f.startswith("test_") else others).append(os.path.join(d, f))
def code(p): return [l for l in open(p, encoding="utf-8") if l.strip() and not l.strip().startswith("#")]
tot = sum(len(code(p)) for p in suites); tot_o = sum(len(code(p)) for p in others)
print("suites", len(suites), "code lines", tot, "| other test files (rigs, fakes, fixtures, probes)", len(others), "code lines", tot_o)
print("by subfolder:", collections.Counter(os.path.relpath(os.path.dirname(p), repo) for p in suites).most_common())
home_n, home_l, kind = collections.Counter(), collections.Counter(), collections.Counter()
kind_by_home = collections.Counter(); layer_n = collections.Counter()
word = re.compile(r'\b[A-Z]\w+\b')
checks = 0
for p in suites:
    ls = code(p); t = "".join(ls)
    c = collections.Counter(w for w in word.findall(t) if w in names)
    f = collections.Counter(); L = collections.Counter()
    for w, n in c.items():
        q = names[w]; f["/".join(q.split("/")[1:-1][:2]) or "(root)"] += n; L[lay[q]] += n
    home = f.most_common(1)[0][0] if f else "(names no class)"
    scene = bool(re.search(r'\bawait\b|add_child\(|get_tree\(', t))
    real_city = bool(re.search(r'CityGenerator|City\.new|city\.tscn|generate\(', t))
    k = "scene" if scene else "pure"
    home_n[home] += 1; home_l[home] += len(ls); kind[k] += 1; kind_by_home[(home, k)] += 1
    top = max(L, key=lambda l: ["data","model","world","simulation","flow","observers","view","root"].index(l)) if L else "?"
    layer_n[(top, k)] += 1
    checks += len(re.findall(r'\bt\.(check|close_to|equal|is_true)\w*\(', t))
print("kinds:", dict(kind), "| check calls written:", checks)
print("home folder: suites, lines, pure, scene")
for h, n in home_n.most_common(): print(f"  {h:22} {n:4} {home_l[h]:7} {kind_by_home[(h,'pure')]:4} {kind_by_home[(h,'scene')]:4}")
print("highest layer a suite names: (layer, kind) -> suites")
for k in sorted(layer_n): print("  ", k, layer_n[k])
