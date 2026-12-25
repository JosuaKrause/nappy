"""Splits each bucket of a phone's frame record into what a tick costs and what a picture costs.

Least squares of a bucket's time on the row's ticks (0, 1, 2) over rows alike in agents, with rows over
two ticks and the slowest twentieth left out; medians by tick count beside it."""
import json,sys,statistics as st
B=['crowd','events','cues','influence','physics_rest','physics_tail','unit_draw','process_rest','scenery','draw','render','wait']
for f in sys.argv[1:]:
    d=json.load(open(f)); ix={c:i for i,c in enumerate(d['columns'])}; R=d['rows']
    if 'opening_shot' in ix: R=[r for r in R if not r[ix['opening_shot']]]
    for name,ag in(('no cars',200),('34 cars',234)):
        S=[r for r in R if r[ix['crowd_agents']]==ag and r[ix['physics_steps']]<=(2 if 'opening_shot' in ix else 8)]
        S.sort(key=lambda r:r[ix['frame_usec']]); S=S[:int(len(S)*.95)]
        print('\n==',d['environment']['build'],name,len(S),'rows; live events %.0f'%st.mean(r[ix['live_events']] for r in S))
        for b in B:
            x=[r[ix['physics_steps']] for r in S]; y=[r[ix[b+'_usec']]/1000 for r in S]
            mx,my=st.mean(x),st.mean(y); sxx=sum((a-mx)**2 for a in x)
            k=sum((a-mx)*(c-my) for a,c in zip(x,y))/sxx if sxx else 0
            by={n:st.median([c for a,c in zip(x,y) if a==n]) for n in (0,1,2) if sum(a==n for a in x)>8}
            print('  %-13s tick %6.2f  picture %6.2f | medians by ticks '%(b,k,my-k*mx),{n:round(v,1) for n,v in by.items()})
