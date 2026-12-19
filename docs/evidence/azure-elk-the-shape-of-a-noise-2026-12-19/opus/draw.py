"""Draws the shape (PNG, standard library only): the edge (line) and the strength (shade) of one noise of 210 px at four places
on blocks of 10, the circle of today dashed. Walls are not cut out."""
import math, struct, zlib
B,SU,SA,W=320,224,192,.8                       # block, street running up (x), street running across (y), what a block counts
def at(v,s):
    p=math.floor(v/(B+s)); o=v-p*(B+s); return p*(B*W+s)+(o*W if o<B else B*W+o-B)
PW,PH=1000,760; panels=[("mid",160,352,0),("corner",300,352,0),("junction",432,416,0),("park",160,160,0),("mover",160,416,190),("wide street up",352,160,0)]
S=2; w,h=PW//S,PH//S
img=[[(255,255,255)]*(w*3+20) for _ in range(h*2+10)]
def ground(x,y):
    inx=(x%(B+SU))<B; iny=(y%(B+SA))<B
    ox=x%(B+SU)-B; oy=y%(B+SA)-B
    if inx and iny: return (206,200,190)
    roadx = not inx and 64<=ox<SU-64; roady = not iny and 64<=oy<SA-64
    return (150,150,155) if (roadx or roady) else (226,226,222)
for n,(name,ex,ey,v) in enumerate(panels):
    e=min(.5,v/500); px,py=(n%3)*(w+10),(n//3)*(h+10)
    for j in range(h):
        for i in range(w):
            x=ex+(i-w/2)*S; y=ey+(j-h/2)*S
            dx,dy=at(x,SU)-at(ex,SU),at(y,SA)-at(ey,SA); r=math.hypot(dx,dy); d=r-e*dx
            c=ground(x,y)
            t=min(1,max(0,(d-45)/165)); a=.55*(1-t*t)
            c=tuple(int(c[k]*(1-a)+(220,70,40)[k]*a) for k in range(3))
            if abs(d-210)<1.6: c=(170,20,10)
            q=math.hypot(x-ex,y-ey); q-=e*(x-ex)
            if abs(q-210)<1.4 and int(math.atan2(y-ey,x-ex)*20)%2: c=(20,60,170)
            if math.hypot(x-ex,y-ey)<9: c=(0,0,0)
            img[py+j][px+i]=c
raw=b"".join(b"\0"+bytes(v for p in row for v in p) for row in img)
H,Wd=len(img),len(img[0])
ch=lambda t,d: struct.pack(">I",len(d))+t+d+struct.pack(">I",zlib.crc32(t+d))
open("shape.png","wb").write(b"\x89PNG\r\n\x1a\n"+ch(b"IHDR",struct.pack(">IIBBBBB",Wd,H,8,2,0,0,0))+ch(b"IDAT",zlib.compress(raw))+ch(b"IEND",b""))
