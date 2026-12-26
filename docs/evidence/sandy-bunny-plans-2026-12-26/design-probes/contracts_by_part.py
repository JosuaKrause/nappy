#!/usr/bin/env python3
"""Writes contracts-by-part.md: for each part of the cut (opus-probes/cut.py), the classes it names in each of the five
contract crates, and the classes of other parts it names today, each with the kind of contract that has to meet it.

  python3 contracts_by_part.py <folder of opus-probes> <repo> > contracts-by-part.md

The kinds are cut.py's own (-k): a function or a number of the class alone (moves down into a contract), made there
(the making moves to the root, or its result becomes a value), held or handed (a trait in `ports`, with a fake).
"""
import sys, os, re, collections, io, contextlib
probes, repo = sys.argv[1], sys.argv[2]
sys.path.insert(0, probes); os.chdir(repo)
with contextlib.redirect_stdout(io.StringIO()):
    import cut as C
I, of, name = C.I, C.of, C.name
CON = C.CONTRACT
def kind(n, m):
    t = I[name[n]]['code']
    made = re.search(r'\b' + m + r'\.(?:new|for_|of|on|build|make)\w*\(', t)
    typed = re.search(r':\s*(?:Array\[)?' + m + r'\b|->\s*(?:Array\[)?' + m + r'\b|\bis ' + m + r'\b|\bas ' + m + r'\b|extends ' + m + r'\b|\[' + m + r'\]', t)
    return 'trait' if typed else 'made' if made else 'moved'
from_con = collections.defaultdict(lambda: collections.defaultdict(set))
from_part = collections.defaultdict(lambda: collections.defaultdict(set))
for n, p in name.items():
    a = of[n]
    for d in I[p]['deps']:
        m = I[d]['name']; b = of[m]
        if a == b: continue
        if b in CON and (a not in CON or CON.index(b) < CON.index(a)): from_con[a][b].add(m)
        elif a not in CON: from_part[a][m].add(kind(n, m))
size = collections.defaultdict(lambda: [0, 0])
for n, p in name.items(): size[of[n]][0] += 1; size[of[n]][1] += I[p]['loc']
parts = [k for k in list(C.P) + sorted(set(C.D.values()) - set(C.P)) if k in size and k not in CON]
print("# The contracts each part is handed, by name\n")
print("Made by `design-probes/contracts_by_part.py` from `opus-probes/cut.py` over `main` at d408e086c. A class named under a")
print("contract crate is one the part names there today. **Still to be met** are the classes of other parts it names today:")
print("each has to become, before the part's builder starts, what its mark says. *trait*: the part holds or is handed the")
print("object, so it gets a trait in `ports` with a fake. *made*: the part makes the object, so the making moves to the root")
print("or its result becomes a value in `facts`. *moved*: only a function or a number of the class is wanted, which moves")
print("down into a contract. The contracts' authors add the name of the function, value or trait that meets each (stage 0).\n")
tot = collections.Counter()
for k in parts:
    print(f"## {k} ({size[k][0]} scripts, {size[k][1]} lines)\n")
    for c in CON:
        if from_con[k][c]: print(f"- `{c}`: " + ", ".join(sorted(from_con[k][c])))
    need = from_part[k]
    if need:
        rank = {'trait': 0, 'made': 1, 'moved': 2}
        def mark(ks): return min(ks, key=lambda x: rank[x])
        by = collections.defaultdict(list)
        for m, ks in sorted(need.items()): by[mark(ks)].append(f"{m} ({of[m]})"); tot[mark(ks)] += 1
        for w in ('trait', 'made', 'moved'):
            if by[w]: print(f"- **still to be met, {w}:** " + ", ".join(by[w]))
    else:
        print("- still to be met: nothing")
    print()
print(f"In all, classes of other parts still named: trait {tot['trait']}, made {tot['made']}, moved {tot['moved']} (a class counted once for each part that names it).")
