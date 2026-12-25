"""builds.py: the two phone builds on the same ways on this PC's page, means a tick and a picture by bucket, beside the phone's own: builds.py OLD.json NEW.json, with the pages' results in out/."""
import json,sys,statistics as st,glob
from ratio import rec
PH={'old':sys.argv[1],'new':sys.argv[2]}
T=['crowd','events','physics_rest','influence','physics_tail','unit_draw']; F=['cues','process_rest','scenery','draw','render','wait']
def get(f,ag):
    d,ix,R=rec(f); S=[r for r in R if r[ix['crowd_agents']]==ag and 1<=r[ix['physics_steps']]<=2]; o={}
    for b in T: o['tick '+b]=st.median(r[ix[b+'_usec']]/r[ix['physics_steps']] for r in S)/1000
    for b in F: o['pic '+b]=st.median(r[ix[b+'_usec']] for r in S)/1000
    return o
for ag in(200,234):
    print('\nagents',ag,'            a old | a new | ratio by run    b old | b new | ratio by run    phone old(a) new(b) ratio')
    g={(c,w):[get(f,ag) for f in sorted(glob.glob('out/b-%s-%s?.json'%(c,w)))] for c in('old','new') for w in 'ab'}
    p={c:get(PH[c],ag) for c in PH}
    for k in g['old','a'][0]:
        s='%-20s'%k
        for w in 'ab':
            o=[x[k] for x in g['old',w]]; n=[x[k] for x in g['new',w]]
            s+=' %6.2f %6.2f  %-12s'%(st.mean(o),st.mean(n),' '.join('%.2f'%(b/a) if a else '-' for a,b in zip(o,n)))
        a,b=p['old'][k],p['new'][k]; print(s,'  %6.2f %6.2f %.2f'%(a,b,b/a if a else 0))
