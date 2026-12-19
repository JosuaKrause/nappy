"""Peaks set where each row stands: arithmetic over opus/noise.py. Usage: peaks_whole_period.py <checkout>
whole = a street row that may stand in a box, or moves, or a mast: the mean over 16 places of a whole period, box included, on
a street across and on one up, equal weight. block = a standing row the catalogue never puts in a box. box = protest, firefight.
open = the musician: in the middle of a block's own ground, where px across count 0.8 too."""
import noise as N
A,U,T=N.ACROSS,N.UP,N.TODAY
def places(g,kind,n=16):
    if kind=="block": return [g.b*(i+.5)/n for i in range(n)]
    if kind=="box": return [-g.s+g.s*(i+.5)/n for i in range(n)]
    if kind=="open": return [g.b/2]
    per=g.b+g.s; return [-g.s+per*(i+.5)/n for i in range(n)]
BLOCK={"cafe_tables","market_stall","ice_cream_van","food_cart","reversing_lorry","poster_crew"}
BOX={"protest","firefight"}; OPEN={"busker","poster_crew_square"}
def kind(n): return "block" if n in BLOCK else "box" if n in BOX else "open" if n in OPEN else "whole"
def vals(r,off,k,kd,gs=(A,U)):
    o=off*(.8 if kd=="open" else 1); return [N.passing(r,o,g,k,5.4,x) for g in gs for x in places(g,kd)]
mean=lambda v:sum(v)/len(v)
PLAIN={"charging_dog","door_guard","alley_robbery","robber_giving_chase","van_guard_giving_chase","policeman_giving_chase","guardsman_giving_chase","masked_pursuer","finale_explosion","basement_steam"}
print(f"{'row':20s} where  old k  new k | near today  mean [least..most]        | far across: today mean [least..most] | far up 160 | loud | through (most)")
for r in N.rows:
    if r.n in PLAIN: continue
    kd=kind(r.n); want=N.passing(r,20,T,1,6,100)
    lo,hi=.5,1.3
    for _ in range(16):
        m=(lo+hi)/2
        if mean(vals(r,20,m,kd))<want: lo=m
        else: hi=m
    k=(lo+hi)/2; a=vals(r,20,k,kd); q=vals(r,128,k,kd,(A,)); w=vals(r,160,k,kd,(U,))
    st=max(A.furthest(2*r.b),U.furthest(2*r.b))/(2*r.b)
    print(f"{r.n:20s} {kd:5s}        {k:.3f} | {want:6.1f}  {mean(a):6.1f} [{min(a):6.1f}..{max(a):6.1f}] | {N.passing(r,128,T,1,6,100):6.1f} {mean(q):6.1f} [{min(q):6.1f}..{max(q):6.1f}] | {mean(w):6.1f} | {r.loud(1,6):5.1f}->{r.loud(k,5.4):5.1f} | {r.through(1,6):5.1f}->{r.through(k,5.4,st):5.1f}")
p=next(r for r in N.rows if r.n=="protest")
for k in (.87,.88,.89,.9): print("protest",k,"pass in a box %.1f"%mean(vals(p,20,k,"box")))
