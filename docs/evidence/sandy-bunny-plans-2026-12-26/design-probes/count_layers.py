#!/usr/bin/env python3
"""Lines and scripts per layer of tools/layer_map.py, and how much of each layer extends an engine node.

  python3 count_layers.py <repo>
"""
import sys, os, json, re, collections
repo = sys.argv[1]
sys.path.insert(0, os.path.join(repo, "tools"))
import layer_map as lm
d = json.load(open(os.path.join(os.path.dirname(__file__), "graph.json")))
loc, g = d["loc"], d["graph"]
def layer(p):
    q = p[len("src/"):]
    files = getattr(lm, "FILES", {})
    if q in files: return files[q]
    if p in files: return files[p]
    folders = lm.FOLDERS
    parts = q.split("/")[:-1]
    while True:
        k = "/".join(parts)
        if k in folders: return folders[k]
        if "src/" + k in folders: return folders["src/" + k]
        if not parts: return "?"
        parts.pop()
NODE = re.compile(r'^extends\s+(Node2D|Node|CanvasLayer|Control|SubViewport|StaticBody2D|CharacterBody2D|RichTextLabel|Button)\b', re.M)
own = {}
for p in loc:
    t = open(os.path.join(repo, p), encoding="utf-8").read()
    m = re.search(r'^extends\s+(\w+)', t, re.M); own[p] = m.group(1) if m else "RefCounted"
names = {}
for p in loc:
    m = re.search(r'^class_name\s+(\w+)', open(os.path.join(repo, p), encoding="utf-8").read(), re.M)
    if m: names[m.group(1)] = p
ENGINE_NODES = {"Node2D", "Node", "CanvasLayer", "Control", "SubViewport", "StaticBody2D", "CharacterBody2D", "RichTextLabel", "Button"}
def is_node(p, seen=()):
    b = own[p]
    if b in ENGINE_NODES: return True
    q = names.get(b)
    return bool(q) and q not in seen and is_node(q, seen + (p,))
rows = collections.defaultdict(lambda: [0, 0, 0, 0])
lay = {}
for p in loc:
    l = layer(p); lay[p] = l
    r = rows[l]; r[0] += 1; r[1] += loc[p]
    if is_node(p): r[2] += 1; r[3] += loc[p]
print("layer        scripts  lines   of them engine nodes (scripts, lines)")
for l in list(lm.LAYERS) + ["?"]:
    if l in rows: print(f"{l:12} {rows[l][0]:6} {rows[l][1]:7} {rows[l][2]:6} {rows[l][3]:7}")
print("all          ", sum(r[0] for r in rows.values()), sum(r[1] for r in rows.values()), sum(r[2] for r in rows.values()), sum(r[3] for r in rows.values()))
json.dump(lay, open(os.path.join(os.path.dirname(__file__), "layers.json"), "w"), indent=0)
# per folder x layer
c = collections.Counter()
for p in loc: c[("/".join(p.split("/")[1:-1][:2]) or "(root)", lay[p])] += loc[p]
print("folder by layer (lines):")
for (f, l), n in sorted(c.items()): print(f"  {f:22} {l:11} {n:6}")
