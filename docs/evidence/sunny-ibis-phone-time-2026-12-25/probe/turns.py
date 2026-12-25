"""turns.py RESULT...: two builds in turns inside each run, us a tick (or a picture), off / on, saving."""
import json,sys,statistics as st
from read import load,PIC
R=[load(f)[0] for f in sys.argv[1:]]
keys=sorted(set().union(*[s.keys() for r in R for s in r['spent'][:2]]))
print('ticks',[r['ticks'][:2] for r in R],'pictures',[r['pictures'][:2] for r in R])
for k in keys:
    v=[]
    for r in R:
        row=[]
        for s in(0,1):
            n=r['pictures' if k.startswith(PIC) else 'ticks'][s]; row.append((r['spent'][s].get(k,0)-r['calls'][s].get(k,0)*r['pair'])/n if n else 0)
        v.append(row)
    a=st.mean(x[0] for x in v); b=st.mean(x[1] for x in v)
    if max(a,b)>=40: print('%-26s off %6.0f on %6.0f less %6.0f | by run'%(k,a,b,a-b),' '.join('%5.0f'%(x[0]-x[1]) for x in v))
