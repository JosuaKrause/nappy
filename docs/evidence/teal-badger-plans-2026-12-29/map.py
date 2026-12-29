import json,sys
from PIL import Image,ImageDraw,ImageFont
src,out,*seeds=sys.argv[1:]
maps={}
for l in open(src):
    if l.startswith('MAP '):
        m=json.loads(l[4:]); maps[str(m['seed'])]=m
S=0.40
col={'X':(200,60,60),'P':(120,190,110),'p':(170,210,160),'r':(95,95,100),'a':(180,170,150),'H':(240,200,90),'t':(236,214,120),'s':(205,203,196),'b':(150,120,105)}
try: font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',17); big=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',19)
except OSError: font=big=ImageFont.load_default(17)
panels=[]
titles=dict(zip(seeds[::2],seeds[1::2]))
for s,title in titles.items():
    m=maps[s]; tw,th=m['tile']; X,Y=m['xs'],m['ys']; W=int(X[-1]*S); H=int(Y[-1]*S)
    im=Image.new('RGB',(W,H+44),'white'); d=ImageDraw.Draw(im)
    o=lambda p:(p[0]*S,p[1]*S+44)
    for y,row in enumerate(m['rows']):
        for x,c in enumerate(row):
            a=o((X[x],Y[y])); b=o((X[x+1],Y[y+1])); d.rectangle([a,b],fill=col[c])
    for i,bx,by,w,h,solid in m['bodies']:
        if solid: d.rectangle([o((bx,by)),o((bx+w,by+h))],fill=(170,30,30),outline='black')
    def line(ps,c,w):
        if len(ps)>1: d.line([o(p) for p in ps],fill=c,width=w,joint='curve')
    line([m['door'][0]]+m['route'],(30,90,200),6)
    line(m['straight'],(230,90,0),5)
    for p in m['door']:
        x,y=o(p); d.ellipse([x-8,y-8,x+8,y+8],fill='white',outline='black',width=3)
    d.text((6,2),f"City {s}: {title}",fill='black',font=big)
    d.text((6,23),"blue: the way the opening shot shows; orange: walked straight at the park",fill='black',font=font)
    panels.append(im)
W=sum(p.width for p in panels)+20*(len(panels)-1); H=max(p.height for p in panels)
im=Image.new('RGB',(W,H),'white'); x=0
for p in panels: im.paste(p,(x,0)); x+=p.width+20
im.save(out); print(im.size)
