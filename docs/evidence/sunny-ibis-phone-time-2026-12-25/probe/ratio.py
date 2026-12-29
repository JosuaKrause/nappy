"""ratio.py PHONE.json PAGE.json...: medians of each bucket, a tick (rows of 1 and 2 ticks) and a picture, phone beside this PC's page."""
import json,sys,statistics as st
TB=['crowd','influence','physics_rest','physics_tail','unit_draw']; FB=['cues','process_rest','scenery','draw','render','wait']
def rec(f):
    d=json.load(open(f))
    if 'blobs' in d: d=next(json.loads(x) for x in d['blobs'] if '"rows"' in x)
    ix={c:i for i,c in enumerate(d['columns'])}; R=d['rows']
    if 'opening_shot' in ix: R=[r for r in R if not r[ix['opening_shot']]]
    return d,ix,R
def table(f):
    d,ix,R=rec(f); out={}
    for name,ag in(('no cars',200),('34 cars',234)):
        S=[r for r in R if r[ix['crowd_agents']]==ag]
        P1=[r for r in S if 1<=r[ix['physics_steps']]<=2]
        if len(P1)<20: continue
        o={}
        for b in TB+['events']: o['tick '+b]=st.median(r[ix[b+'_usec']]/r[ix['physics_steps']] for r in P1)/1000
        for b in FB: o['pic '+b]=st.median(r[ix[b+'_usec']] for r in S if r[ix['physics_steps']]<=2)/1000
        S2=[r for r in S if r[ix['physics_steps']]<=2]
        for b in FB: o['mean '+b]=st.mean(r[ix[b+'_usec']] for r in S2)/1000
        z=[r[ix['events_usec']] for r in S if r[ix['physics_steps']]==0]
        o['pic events (0 ticks)']=st.median(z)/1000 if len(z)>8 else float('nan')
        for c in('draws_crowd','draws_events','draws_halos','draws_scenery','draws_badges','draws_player','draws_other','draw_calls','render_objects','primitives','live_events','render_cpu_usec'): o['n '+c]=st.mean(r[ix[c]] for r in S2)
        o['rows']=len(S); out[name]=o
    return out
if __name__!="__main__": sys.argv=sys.argv[:1]
T=[table(f) for f in sys.argv[1:]]
for name in(("no cars","34 cars") if T else ()):
    print('\n'+name); keys=list(T[0][name])
    for k in keys: print('  %-24s'%k,' '.join('%9.2f'%t[name][k] if name in t else '        -' for t in T))
