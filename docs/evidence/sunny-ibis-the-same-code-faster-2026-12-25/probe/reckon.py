"""reckon.py: a lever's factor for each system on the desktop page, laid on the phone's own cost of that system (README of pull request 2857)."""
import sys,statistics as st
sys.argv,args=[sys.argv[0]],sys.argv[1:]
sys.path.insert(0,__import__('os').path.dirname(__import__('os').path.abspath(__file__)))
from ratio import rec
PH={'crowd':17.0,'events':4.7,'physics_rest':2.5,'influence':1.2,'physics_tail':1.3}; PP={'render':6.9,'cues':5.5,'scenery':3.2,'wait':2.6,'draw':2.3,'process_rest':1.8}
def med(f):
    d,ix,R=rec(f); S=[r for r in R if r[ix['crowd_agents']]==234 and 1<=r[ix['physics_steps']]<=2]
    t={b:st.median(r[ix[b+'_usec']]/r[ix['physics_steps']] for r in S)/1000 for b in PH}
    p={b:(st.mean if b=='scenery' else st.median)(r[ix[b+'_usec']] for r in S)/1000 for b in PP}
    return t,p
tag,base,*sites=args; runs=[w+i for i in '12345' for w in 'ab']
import os
for s in sites:
    F={}
    for b in list(PH)+list(PP):
        k=0 if b in PH else 1; q=[]
        for r in runs:
            a,c='out/%s-%s-%s.json'%(tag,base,r),'out/%s-%s-%s.json'%(tag,s,r)
            if os.path.exists(a) and os.path.exists(c): q.append((med(a)[k][b],med(c)[k][b]))
        F[b]=sum(y for _,y in q)/sum(x for x,_ in q)
    dt=sum(PH[b]*(1-F[b]) for b in PH); dp=sum(PP[b]*(1-F[b]) for b in PP if b not in('render','wait'))
    print('%-12s phone, reckoned: a tick %.1f less (of %.1f), a picture %.1f less (of %.1f; the renderer and the browser left out)'%(s,dt,sum(PH.values()),dp,sum(PP.values())),{b:round(F[b],2) for b in F})
