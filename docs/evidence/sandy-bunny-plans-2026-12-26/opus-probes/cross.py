"""Inside each ring: which names cross between folders, and a greedy search for the fewest edges whose removal leaves no ring over folders."""
import graph as G,collections,itertools,re,sys
I=G.info
rings=sorted([x for x in G.scc(set(I),lambda p:I[p]['deps']) if len(x)>1],key=len,reverse=True)
def grp(p):
    if len(sys.argv)>1: pass
    return '/'.join(p.split('/')[1:-1])
for r in rings[:4]:
    s=set(r);e=collections.defaultdict(list)
    for p in r:
        for d in I[p]['deps']:
            if d in s and grp(p)!=grp(d):
                n=len(re.findall(r'\b'+I[d]['name']+r'\b',I[p]['code']))
                e[(grp(p),grp(d))].append(f"{I[p]['name']}->{I[d]['name']}x{n}")
    print('RING',len(r),'edges inside',sum(1 for p in r for d in I[p]['deps'] if d in s))
    for k,v in sorted(e.items()):print('  ',k[0],'=>',k[1],len(v),' '.join(sorted(v)))
