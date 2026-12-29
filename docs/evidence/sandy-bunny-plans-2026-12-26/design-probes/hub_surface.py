#!/usr/bin/env python3
"""For each hub script: its public methods, how many are called from another script, and from which folders.

  python3 hub_surface.py <repo> <script>...

A call is `.name(` in another script's code (comments and strings stripped). A name another class also has is
counted for both, so the figures are an upper bound for each hub.
"""
import re, sys, os, collections
repo = sys.argv[1]
STR = re.compile(r'"(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\'')
code = {}
for d, _, fs in os.walk(os.path.join(repo, "src")):
    for f in fs:
        if f.endswith(".gd"):
            p = os.path.join(d, f); out = []
            for line in open(p, encoding="utf-8"):
                if line.strip().startswith("#"): continue
                line = STR.sub('""', line); i = line.find("#"); out.append(line[:i] if i >= 0 else line)
            code[os.path.relpath(p, repo)] = "\n".join(out)
calls = collections.defaultdict(set)
for p, t in code.items():
    for m in set(re.findall(r'\.([a-z]\w*)\(', t)): calls[m].add(p)
for hub in sys.argv[2:]:
    t = code[hub]
    pub = [m for m in re.findall(r'^(?:static )?func ([a-z]\w*)\(', t, re.M)]
    used = {m: {p for p in calls[m] if p != hub} for m in pub}
    outside = [m for m in pub if used[m]]
    folders = collections.Counter()
    for m in outside:
        for f in {"/".join(p.split("/")[1:-1][:2]) or "(root)" for p in used[m]}: folders[f] += 1
    print(f"{hub}: {len(pub)} public methods, {len(outside)} called from another script, {len(pub) - len(outside)} from none")
    print("   methods asked, by the asking folder:", ", ".join(f"{f} {n}" for f, n in folders.most_common(12)))
