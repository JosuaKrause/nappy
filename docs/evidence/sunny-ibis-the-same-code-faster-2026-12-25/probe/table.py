"""table.py TAG BASE SITE...: medians a tick and a picture by system, mean of the runs, and each site as a share of BASE's run beside it."""
import sys,glob,statistics as st,re
sys.path.insert(0,__import__('os').path.dirname(__import__('os').path.abspath(__file__)))
tag,sites=sys.argv[1],sys.argv[2:]
from ratio import rec
TB=['crowd','events','influence','physics_rest','physics_tail','unit_draw']; FB=['cues','process_rest','scenery','draw','render','wait']
def get(f,ag):
    d,ix,R=rec(f); S=[r for r in R if r[ix['crowd_agents']]==ag and 1<=r[ix['physics_steps']]<=2]; o={}
    for b in TB: o['tick '+b]=st.median(r[ix[b+'_usec']]/r[ix['physics_steps']] for r in S)/1000
    o['tick, all']=st.median(sum(r[ix[b+'_usec']] for b in TB)/r[ix['physics_steps']] for r in S)/1000
    for b in FB: o['pic '+b]=(st.mean if b=='scenery' else st.median)(r[ix[b+'_usec']] for r in S)/1000
    o['pic, all']=st.median(sum(r[ix[b+'_usec']] for b in FB) for r in S)/1000
    return o
runs=sorted({re.search(r'-([ab]\d+)\.json',f).group(1) for f in glob.glob('out/%s-%s-*.json'%(tag,sites[0]))})
for ag in(200,234):
    g={s:{} for s in sites}
    for s in sites:
        for r in runs:
            try: g[s][r]=get('out/%s-%s-%s.json'%(tag,s,r),ag)
            except Exception as e: pass
    rr=[r for r in runs if all(r in g[s] for s in sites)]
    print('\n%d people%s, runs %s, ms'%(200,'' if ag==200 else ' and 34 cars',' '.join(rr)))
    for k in g[sites[0]][rr[0]]:
        line='  %-20s'%k
        for s in sites:
            m=st.mean(g[s][r][k] for r in rr); line+=' | %s %6.2f'%(s,m)
            if s!=sites[0]: line+=' x%.2f (%s)'%(m/max(1e-9,st.mean(g[sites[0]][r][k] for r in rr)),' '.join('%.2f'%(g[s][r][k]/max(1e-9,g[sites[0]][r][k])) for r in rr))
        print(line)
