import math
def fo(d,p,a,b):
    if d<=a: return p
    if d>=b: return 0
    t=(d-a)/(b-a); return p*(1-t*t)
# 1. caret projection: stretch frozen where the mover stands now, vs the true path
BLOCK,BOX=320,224
P=BLOCK+BOX
def share(x): # position along a street across; box is [0,224), segment [224,544)
    u=x%P
    if u<BOX: return 0
    m=min(u-BOX,P-u); return min(1,m/32)
def fac(x): return 1.2-.2*share(x)
def em(row,dx,dy,fy,v): # dx = her - it along heading (+ ahead)
    i,a,b,ci,cr=row
    ux,uy=dx/1.2,dy/fy; r=math.hypot(ux,uy); e=min(.5,v/500)
    d=r-e*ux
    return max(fo(d,i,a,b), fo(d,ci,a,cr) if ci else 0)
rows={ 'schoolchildren':((24*.856,34,120,0,0),120),'street_chase':((20*.861,26,110,0,0),150),'loose_dog':((39*.856*.625,30,140,0,0),132),
 'police_patrol':((10*.887,44,185,0,0),74),'military_convoy':((22*.858,76,300,0,0),120),'fire_truck':((26*.854,70,340,0,0),190)}
for dy in (112,128):
  for n,(row,v) in rows.items():
    worst=(0,)
    for x0 in range(0,P,8):
      for hx0 in range(0,1400,20): # her ahead by hx0, walking toward
        frozen=true=0
        for k in range(1,21):
            t=k*.25; x=x0+v*t; h=x0+hx0-92*t
            frozen+=em(row,h-x,dy,fac(x0),v)*.25; true+=em(row,h-x,dy,fac(x),v)*.25
        if abs(frozen-true)>abs(worst[0]): worst=(round(frozen-true,1),round(frozen,1),round(true,1),x0,hx0)
    print(dy,n,'caret frozen-true, frozen, true, x0, ahead',worst)
# 2 her rate while a thing she stands abreast of walks the fade
for n,(row,v) in rows.items():
    print(n,'128 px across: mid-block',round(em(row,0,128,1,v),1),'in box',round(em(row,0,128,1.2,v),1),'fade takes',round(32/v,2),'s')
for n,row,v in(('dog_walker',(33*.86,26,105,0,0),32),):
    for dy in (112,128): print(n,dy,round(em(row,0,dy,1,v),2),round(em(row,0,dy,1.2,v),2))
print('whole share of a street: across',(320-64)/544,'up',(320-64)/512,'box across',224/544,'up',192/512)
# convoy/fire truck pass on the far sidewalk when the pass spans boxes: mover pass net
def passing(row,v,dy,fr,f=None,x0=0,S=1.2):
    i,a,b,ci,cr=row; e=min(.5,v/500); inc=0;t=-900/(v+92)
    while t<900/(v+92)+2:
        x=x0+v*t;h=x0-92*t
        fy=f if f else fac(x)
        u=math.hypot((h-x)/S,dy/fy)
        if u<=b: inc+=(em(row,h-x,dy,fy,v) if S==1.2 else fo(u-e*(h-x),i,a,b))-fr and ((em(row,h-x,dy,fy,v)-fr)/60)
        t+=1/60
    return inc
for n,(row,v) in rows.items():
    vals=[passing(row,v,128,5.4,None,x) for x in range(0,P,17)]
    t0=passing((row[0]/{'schoolchildren':.856,'street_chase':.861,'loose_dog':.856,'police_patrol':.887,'military_convoy':.858,'fire_truck':.854}[n],)+row[1:],v,128,6,1,0,1.0)
    print(n,'far pass today',round(t0,1),'oval only',round(passing(row,v,128,5.4,1.0),1),'by place',round(min(vals),1),round(sum(vals)/len(vals),1),round(max(vals),1))
