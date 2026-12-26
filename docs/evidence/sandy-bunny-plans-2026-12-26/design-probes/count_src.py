#!/usr/bin/env python3
"""Counts src/: code lines by folder, scripts, the graph of scripts that name each other, its rings.

  python3 count_src.py <repo> [--ring N] [--edges-between A B]

A script names another when the other's class_name stands in its code as a whole word (comments and
strings stripped), or it preloads the other's path. Rings are strongly connected components.
"""
import re, sys, os, json, collections
repo = sys.argv[1]
src = os.path.join(repo, "src")
files = []
for d, _, fs in os.walk(src):
    for f in fs:
        if f.endswith(".gd"):
            files.append(os.path.join(d, f))
files.sort()
STR = re.compile(r'"(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\'')
def code_lines(path):
    out = []
    for line in open(path, encoding="utf-8"):
        s = line.strip()
        if not s or s.startswith("#"):
            continue
        out.append(line)
    return out
def strip(line):
    pre = re.findall(r'preload\("([^"]+)"\)', line)
    line = STR.sub('""', line)
    i = line.find("#")
    if i >= 0:
        line = line[:i]
    return line, pre
names, code, pre, loc = {}, {}, {}, {}
for p in files:
    ls = code_lines(p)
    loc[p] = len(ls)
    text, pres = [], []
    for l in ls:
        s, pr = strip(l)
        text.append(s); pres += pr
    code[p] = "\n".join(text)
    pre[p] = pres
    m = re.search(r'^class_name\s+(\w+)', code[p], re.M)
    if m:
        names[m.group(1)] = p
rel = lambda p: os.path.relpath(p, repo)
by_folder = collections.Counter()
for p in files:
    parts = rel(p).split("/")
    by_folder[parts[1] if len(parts) > 2 else "(src root)"] += loc[p]
word = re.compile(r'\b[A-Z]\w+\b')
graph = {p: set() for p in files}
for p in files:
    for w in set(word.findall(code[p])):
        q = names.get(w)
        if q and q != p:
            graph[p].add(q)
    for r in pre[p]:
        q = os.path.join(repo, r.replace("res://", ""))
        if q in graph and q != p:
            graph[p].add(q)
# Tarjan, iterative
def sccs(g):
    idx, low, on, st, out, n = {}, {}, set(), [], [], [0]
    for root in g:
        if root in idx: continue
        work = [(root, iter(g[root]))]
        idx[root] = low[root] = n[0]; n[0] += 1; st.append(root); on.add(root)
        while work:
            v, it = work[-1]
            for w in it:
                if w not in idx:
                    idx[w] = low[w] = n[0]; n[0] += 1; st.append(w); on.add(w)
                    work.append((w, iter(g[w]))); break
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
    return out
comps = sorted((c for c in sccs(graph) if len(c) > 1), key=len, reverse=True)
if len(sys.argv) == 2:
    print("scripts", len(files), "with class_name", len(names), "code lines", sum(loc.values()))
    for k, v in by_folder.most_common():
        print(f"  {k:14} {v:6}")
    print("rings:", [len(c) for c in comps], "scripts in rings", sum(len(c) for c in comps),
          "lines in rings", [sum(loc[p] for p in c) for c in comps])
    fan = collections.Counter()
    for p in files:
        for q in graph[p]: fan[q] += 1
    print("named by the most scripts:")
    for q, n in fan.most_common(25):
        print(f"  {n:4} {rel(q)}")
    json.dump({"graph": {rel(p): sorted(rel(q) for q in graph[p]) for p in files}, "loc": {rel(p): loc[p] for p in files},
               "rings": [sorted(rel(p) for p in c) for c in comps]}, open(os.path.join(os.path.dirname(__file__), "graph.json"), "w"), indent=0)
elif sys.argv[2] == "--ring":
    c = comps[int(sys.argv[3])]
    f = collections.Counter("/".join(rel(p).split("/")[1:-1][:3]) for p in c)
    l = collections.Counter()
    for p in c: l["/".join(rel(p).split("/")[1:-1][:3])] += loc[p]
    for k, v in f.most_common(): print(f"  {v:4} scripts {l[k]:6} lines  {k}")
