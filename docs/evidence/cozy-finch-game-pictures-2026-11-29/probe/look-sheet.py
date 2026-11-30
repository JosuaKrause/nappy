import json
from PIL import Image, ImageDraw
rows=json.load(open('/private/tmp/nappy-cozy-looks.json'))
reg=json.load(open('assets/atlases/baked/regions.json'))['regions']
pages={}
def page(g):
    if g not in pages: pages[g]=Image.open(f'assets/atlases/baked/{g}.png').convert('RGBA')
    return pages[g]
def region(name):
    r=reg[name]; x,y,w,h=r['rect']; return page(r['group']).crop((x,y,x+w,y+h))
frame=region('ui/thought_bubble')
Z=4
cols=7
cw,ch=56*Z+20,46*Z+34
rowsn=(len(rows)+cols-1)//cols
sheet=Image.new('RGBA',(cols*cw,rowsn*ch),(120,120,110,255))
d=ImageDraw.Draw(sheet)
PAPER=(34,20)
for i,(name,names,w,h) in enumerate(rows):
    w=int(w);h=int(h)
    fit=min(1.0,min(PAPER[1]/h,max(PAPER[0]/w,0.4)))
    kept=min(w,PAPER[0]/fit)
    x0=(w-kept)/2
    cx=(i%cols)*cw+10; cy=(i//cols)*ch+4
    cell=Image.new('RGBA',(56*Z,46*Z),(0,0,0,0))
    cell.alpha_composite(frame.resize((56*Z,46*Z),Image.BILINEAR))
    pic=Image.new('RGBA',(w,h),(0,0,0,0))
    for n in names.split(','):
        layer=region(n).resize((w,h),Image.BILINEAR) if region(n).size!=(w,h) else region(n)
        pic.alpha_composite(layer)
    pic=pic.crop((int(round(x0)),0,int(round(x0+kept)),h))
    sw,sh=int(round(pic.size[0]*fit*Z)),int(round(pic.size[1]*fit*Z))
    pic=pic.resize((max(1,sw),max(1,sh)),Image.BILINEAR)
    # paper centre in the frame: (28,18)
    px=int(28*Z-pic.size[0]/2); py=int(18*Z-pic.size[1]/2)
    cell.alpha_composite(pic,(px,py))
    sheet.alpha_composite(cell,(cx,cy))
    d.text((cx,cy+46*Z+2),f'{name} {w}x{h} @{fit:.2f}',fill=(255,255,255,255))
sheet.convert('RGB').save('/private/tmp/nappy-cozy-looksheet.png')
print(len(rows))
