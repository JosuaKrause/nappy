import sys
import pathlib; sys.argv=['x']+sys.argv[1:2]
sys.path.insert(0,str(pathlib.Path(__file__).resolve().parent))
import noise as N, math
R={r.n:r for r in N.rows}
K=dict(homeless_yeller=.869,dog_walker=.847,schoolchildren=.842,curfew_announce=.863,leaf_blower=.857,loudspeaker=.874,busker=.87)
# side street mouth: thing `up` px into a block (street up), she walks along the street across, her line her sidewalk middle 32 px from building line
def net(row,k,fr,dist,stand=1):
    t=0;dt=1/60
    for i in range(-1200,1200):
        x=i*92*dt; d=dist(x)
        if d<=row.b: t+=(row.em(d,k)*row.mean()-fr)*dt
    return t
def gx(x): # thing in the middle of the side street 192/224 wide: across x: first 112 full, then .8 for 320
    a=abs(x); return a if a<112 else 112+(a-112)*.8
for n in K:
    r=R[n]; out=[]
    for up in (80,120,160):
        today=net(r,1,6,lambda x:math.hypot(x,up))
        ours=net(r,K[n],5.4,lambda x:math.hypot(gx(x),32+(up-32)*.8))
        fab=net(r,K[n],5.4,lambda x:math.hypot(x,up/1.2))
        out.append("%d: %.1f | ours %.1f | fable %.1f"%(up,today,ours,fab))
    print(n,"; ".join(out))
# a thing in a park, `in_` px inside the building line of the street beside it, heard from the middle of the far sidewalk (160 px of street, or 192 on a wide one)
for n in ('busker','leaf_blower'):
    r=R[n]
    for in_ in (16,32,48,64,96):
        D=160+in_
        share=max(0,1-in_/32); f=1.2-.2*share
        print(n,in_,'px in: today d',D,'net %.1f'%net(r,1,6,lambda x:math.hypot(x,D)),'ours net %.1f'%net(r,K[n],5.4,lambda x:math.hypot(x*.82,160+in_*.8)),'fable net %.1f'%net(r,K[n],5.4,lambda x:math.hypot(x/1.2,D/f)), 'rate abreast today %.1f ours %.1f fable %.1f'%(r.em(D,1)*r.mean(),r.em(160+.8*in_,K[n])*r.mean(),r.em(D/f,K[n])*r.mean()))
print()
for n in ('curfew_announce','loudspeaker','dog_walker','schoolchildren','homeless_yeller','leaf_blower'):
    r=R[n]
    for name,g,w in(('across',N.ACROSS,224),('up',N.UP,192)):
        for o in (20,128):
            v=[N.passing(r,o,g,K[n],5.4,-w+w*(i+.5)/8) for i in range(8)]
            print(n,name,o,'thing in the box: %.1f..%.1f mean %.1f'%(min(v),max(v),sum(v)/8),' mid-block mean %.1f'%N.avg(r,o,g,K[n],5.4)[0])
