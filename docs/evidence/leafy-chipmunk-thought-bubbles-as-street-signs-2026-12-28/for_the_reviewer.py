"""Composes what the reviewer looks at: old bubbles against new ones blurred, and a frame with the danger cues.

Run at the repository's root: `uv run python <this folder>/for_the_reviewer.py WORK`. WORK holds the PNGs
`tools/svg-preview.sh` writes at scale 1 of the old bubble's SVGs (`old1x/`) and at 3.25 of `compose.py`'s (`raw/`).
The old bubbles are laid by the numbers of src/player/hints/thought_bubble.gd; all of it is a mockup.
"""
import sys
from pathlib import Path
from PIL import Image, ImageFilter, ImageDraw
W=Path(sys.argv[1]); R=Path('art/illustrated'); K=3.25
def svg(n): return Image.open(W/'old1x'/f'{n}@1x.png').convert('RGBA')
def png(n): return Image.open(R/f'{n}.png').convert('RGBA')
class C:
    def __init__(s,w,h,ground='ground/sidewalk',k=K):
        s.k=k; s.w,s.h=w,h; s.im=Image.new('RGBA',(round(w*k),round(h*k)),(0,0,0,255))
        g=png(ground)
        for y in range(0,h,g.height):
            for x in range(0,w,g.width): s.lay(g,x,y,g.width,g.height)
    def lay(s,im,x,y,w,h):
        k=s.k; a,b=round(x*k),round(y*k); c,d=round((x+w)*k),round((y+h)*k)
        im=im.convert('RGBa').resize((max(1,c-a),max(1,d-b)),Image.BILINEAR).convert('RGBA')
        t=Image.new('RGBA',s.im.size); t.paste(im,(a,b)); s.im=Image.alpha_composite(s.im,t)
def fit(sz,box):
    bh=box[1]/sz[1]; least=.4 if bh>=.4 else 0
    return min(1,bh,max(box[0]/sz[0],least))
def pic(layers,size):
    im=Image.new('RGBA',size)
    for l,(x,y) in layers:
        t=Image.new('RGBA',size); t.paste(l,(x,y)); im=Image.alpha_composite(im,t)
    return im
def old(p,sign=None,turn=0,on=False,ground='ground/sidewalk',k=K):
    c=C(100,64,ground,k); fx,fy=50,58
    c.lay(svg('thought_bubble'),fx-33,fy-46,66,46); cx,cy=fx,fy-28
    def drawp(cx,box):
        f=fit(p.size,box); kept=min(p.width,box[0]/f); q=p.crop((round((p.width-kept)/2),0,round((p.width+kept)/2),p.height))
        c.lay(q,cx-kept*f/2,cy-p.height*f/2,kept*f,p.height*f)
    if sign:
        s=svg(sign)
        if turn: s=s.rotate(-90*turn,expand=True)
    if not sign: drawp(cx,(34,20))
    elif on: drawp(cx,(34,20)); c.lay(s,round(cx-s.width/2),round(cy-s.height/2),*s.size)
    else:
        seat=max(14,s.width); box=(44-2-seat,20); f=fit(p.size,box); w=min(p.width,box[0]/f)*f
        l=cx-(w+2+seat)/2; pl,sm=l,l+w+2+seat/2
        if sign.endswith('turn') and turn==0: pl=l+seat+2; sm=l+seat/2
        drawp(pl+w/2,box); c.lay(s,round(sm-s.width/2),round(cy-s.height/2),*s.size)
    return c.im.convert('RGB')
tree=png('svg-transfer/props/tree_a')
bar=Image.open(R/'street-fillings/barrier_up_near.png').convert('RGBA').crop((82,1,208,79))
f=svg('barrier_across'); fence=pic([(f,(0,12)),(f,(22,12)),(f,(44,12)),(svg('park_sign'),(22,0))],(66,36))
pram=pic([(svg('hint_crosswalk_band_upright'),(0,0)),(png('stroller/east'),(15,-2))],(68,40))
p_=png('stroller/east'); z_=svg('baby_zzz'); zz=pic([(p_,(0,4)),(z_,(30,0))],(max(38,30+z_.width),max(45,z_.height)))
yel=png('shouter/rant_south-east_5'); dog=png('walked-dog/badge'); crash=png('car-crash/across')
SPEC=[('Wrong way',tree,'hint_sign_turn',False),('Way to the park',tree,'hint_sign_move',False),('Park, day 2',tree,None,False),
('Use the crosswalk',pram,None,False),('Cross the street',svg('hint_crosswalk_upright'),'hint_sign_move',True),
('Turn back, street',bar,'hint_sign_turn',False),('Turn back, park fence',fence,'hint_sign_turn',False),('Turn here',bar,'hint_sign_move',False),
('Man shouting, cross',yel,'hint_sign_move',False),('Dog, cross',dog,'hint_sign_move',False),('Crash, keep away',crash,'hint_sign_noise',False),('Walk home',zz,None,False)]
def olds(k=K,ground='ground/sidewalk'): return [(n,old(p,s,on=o,k=k,ground=ground)) for n,p,s,o in SPEC]

HERE=Path(__file__).parent
sys.path.insert(0,'tools')
from evidence_picture import save_still
NEW=dict(zip([n for n,*_ in SPEC],['the-wrong-way','the-way-to-the-park','the-park-is-there','use-the-crosswalk-a','cross-the-street','turn-back','turn-back','turn-here','the-man-who-shouts-a','the-dog-that-barks','keep-away-from-the-crash','the-walk-home']))
def new(name,ground='ground/sidewalk'):
    im=Image.open(W/'raw'/f'{name}@3.25x.png').convert('RGBA'); c=C(120,86,ground); t=Image.new('RGBA',c.im.size)
    t.paste(im,((t.width-im.width)//2,t.height-im.height-6)); return Image.alpha_composite(c.im,t).convert('RGB')
def against():
    blur=lambda im: im.filter(ImageFilter.GaussianBlur(6)); cells=[]
    for n,p,s,o in SPEC:
        a=old(p,s,on=o); b=new(NEW[n]); q=Image.new('RGB',(a.width*2+b.width*2,b.height),(60,60,60)); x=0
        for im in (a,blur(a),b,blur(b)): q.paste(im,(x,(q.height-im.height)//2)); x+=im.width
        ImageDraw.Draw(q).text((6,4),n,fill='white',font_size=26); cells.append(q)
    S=Image.new('RGB',(cells[0].width,sum(c.height for c in cells)))
    for i,c in enumerate(cells): S.paste(c,(0,i*c.height))
    S=S.resize((S.width*2//3,S.height*2//3),Image.LANCZOS); save_still(S,HERE/'for-the-reviewer-old-against-new.webp')
def caret(c,x,y,w,color):
    k=c.k*4; box=Image.new('RGBA',(round(40*k),round(40*k))); d=ImageDraw.Draw(box); m=20
    pts=[((m+a*w)*k,(m+b*w)*k) for a,b in ((-1,-.8),(1,-.8),(0,.5))]
    d.polygon(pts,fill=color); d.line([*pts,pts[0],pts[1]],fill='#221f28',width=round(2*k),joint='curve')
    c.lay(box.resize((round(40*c.k),round(40*c.k)),Image.LANCZOS),x-20,y-20,40,40)
def cues():
    c=C(300,230)
    for x in range(180,300,256): c.lay(png('ground/asphalt'),x,0,256,256)
    for y in range(0,230,64): c.lay(png('ground/curb_e'),172,y,8,64)
    def stand(im,x,y): c.lay(im,x-im.width/2,y-im.height,*im.size)
    stand(png('mother/walk_east_0'),70,212); stand(png('stroller/east'),97,210)
    stand(yel,140,190); caret(c,140,134,9,'#e8b64a')
    car=png('crowd-car/car_back_body'); stand(car,236,150)
    for y in (150-car.height-12,150-car.height-22): caret(c,236,y,9,'#8f2f38')
    im=Image.open(W/'raw'/'the-man-who-shouts-a@3.25x.png').convert('RGBA'); t=Image.new('RGBA',c.im.size)
    t.paste(im,(round(70*K-im.width/2),round((212-50)*K-im.height))); a=Image.alpha_composite(c.im,t).convert('RGB')
    S=Image.new('RGB',(a.width*2,a.height)); S.paste(a,(0,0)); S.paste(a.filter(ImageFilter.GaussianBlur(6)),(a.width,0))
    save_still(S,HERE/'for-the-reviewer-with-the-danger-cues.webp')
against(); cues()
