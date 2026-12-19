"""What was weighed, in numbers (arithmetic over noise.py): the filer's 6/5 along the street for a thing that stands on it,
and a road that counts half again (the fork for the player). Usage: forks.py <checkout>"""
import noise as N
R={r.n:r for r in N.rows}
class Along:                                   # 6/5 along the street everywhere, crossings too
    b,s=320,224
    def at(self,x): return x/1.2
names="homeless_yeller busker leaf_blower loudspeaker curfew_announce protest police_patrol night_raid dog_walker schoolchildren".split()
K=dict(homeless_yeller=.869,busker=.870,leaf_blower=.857,loudspeaker=.874,curfew_announce=.863,protest=.89,police_patrol=.884,night_raid=.887,dog_walker=.847,schoolchildren=.842)
print("middle of the far sidewalk on a street running across, points of a pass, awake; fall 5.4 (6.0 today)")
print(f"{'row':18s} today | shape | road counts x1.5 | 6/5 along: near far (peak as the shape's)")
for n in names:
    r=R[n];k=K[n]
    print(f"{n:18s} {N.avg(r,128,N.TODAY,1,6)[0]:6.1f} {N.avg(r,128,N.ACROSS,k,5.4)[0]:6.1f} {N.avg(r,160,N.ACROSS,k,5.4)[0]:8.1f}        {N.avg(r,20,Along(),k,5.4)[0]:6.1f} {N.avg(r,128,Along(),k,5.4)[0]:6.1f}")
p=R["protest"]; st=N.ACROSS.furthest(2*p.b)/(2*p.b)
for k in (.87,.88,.89,.90): print("protest at",k,"through",round(p.through(k,5.4,st),1),"pass",round(N.avg(p,20,N.ACROSS,k,5.4)[0],1),"today",round(N.avg(p,20,N.TODAY,1,6)[0],1))
g=N.ACROSS
print("\nthe man who shouts (210): px heard west / east along his sidewalk, by where he stands in a block of 320 (0 = its west end)")
def edge(g,x,s):
    lo,hi=0,900
    for _ in range(40):
        m=(lo+hi)/2
        if abs(g.at(x+s*m)-g.at(x))<210: lo=m
        else: hi=m
    return lo
for x in (-112,-32,0,32,80,160,240,288,320): print(f"  at {x:4d}: {edge(g,x,-1):4.0f} west {edge(g,x,1):4.0f} east")
