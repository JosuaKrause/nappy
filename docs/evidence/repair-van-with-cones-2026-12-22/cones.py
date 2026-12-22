import sys
from PIL import Image, ImageDraw
W,E=sys.argv[1:3]
c=Image.open(E+"/west.png").convert("RGBA").crop((188,84,199,104)); c=c.crop(c.getbbox()); c=c.resize((c.width*2,c.height*2),0)
def put(im,x,bottom):
    # its shadow, to the lower left, as the site's cones have it
    s=Image.new("RGBA",im.size,(0,0,0,0)); d=ImageDraw.Draw(s)
    d.polygon([(x-8,bottom-4),(x+8,bottom-4),(x-10,bottom+8),(x-16,bottom+8)],fill=(20,16,28,80)); im.alpha_composite(s)
    im.alpha_composite(c,(x-c.width//2,bottom-c.height))
def one(name,low,x):
    im=Image.open(W+"/old.png").convert("RGBA")
    for y in (104,148,192,236): put(im,x,y)
    for at in (152,206,260,314,368): put(im,at,low)
    im.convert("RGB").save(f"{W}/{name}.png",optimize=True); return im
print(c.size)
a=one("cones-on-the-sidewalk",514,960); b=one("cones-on-the-road",530,934)
p=Image.new("RGB",(1130,1166)); p.paste(a.convert("RGB"),(0,0)); p.paste(b.convert("RGB"),(0,586)); p.save(W+"/cones.png")
