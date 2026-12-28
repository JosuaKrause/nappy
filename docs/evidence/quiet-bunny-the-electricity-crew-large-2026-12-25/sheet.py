import json,sys
from PIL import Image
S='art/illustrated/event-vehicles/'
D=(sys.argv[1] if len(sys.argv) > 1 else '.') + '/'
pl=json.load(open(S+'repair_van_power_places.json'))['overlays']
t=[(f'turns_{n:02d}',100) for n in range(1,7)]+[('turns_07',320)]+[(f'turns_{n:02d}',100) for n in range(6,0,-1)]
rnd=t+t+[('leans_1',150),('leans_2',1100),('leans_1',150)]+t+[('looks_right_1',100),('looks_right_2',900),('looks_right_1',100),('still',500)]
K=4; P=24
W=200*K+2*72*K+4*P; H=2*104*K+3*P
pos={'east':(P,P),'west':(P,2*P+104*K),'south':(2*P+200*K,P+20),'north':(3*P+272*K,P+20)}
def frame(step):
    c=Image.new('RGB',(W,H),(150,134,112))
    for w,(x,y) in pos.items():
        v=Image.open(S+f'repair_van_power_{w}.png').convert('RGBA')
        o=Image.open(S+f'repair_van_power_{w}_worker_{step}.png').convert('RGBA')
        v.alpha_composite(o,tuple(int(a) for a in pl[f'{w}_worker_{step}']))
        v=v.resize((v.width*K,v.height*K),Image.NEAREST); c.paste(v,(x,y),v)
    return c
cache={}
fr=[cache.setdefault(s,None) or cache.__setitem__(s,frame(s)) or cache[s] for s,_ in rnd]
fr[0].save(D+'power-van-large.webp',save_all=True,append_images=fr[1:],duration=[d for _,d in rnd],loop=0,quality=82,method=4)
frame('still').save(D+'power-van-large.png')
print(W,H,len(fr))
