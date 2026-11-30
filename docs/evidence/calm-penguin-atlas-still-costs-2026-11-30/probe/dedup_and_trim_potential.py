# Run from the project root after tools/bake-atlases.sh.

import json,hashlib,collections
import numpy as np
from PIL import Image
r=json.load(open('assets/atlases/baked/regions.json'))
page=np.array(Image.open('assets/atlases/baked/events.png').convert('RGBA'))
regs={k:v for k,v in r['regions'].items() if v['group']=='events'}
d=collections.defaultdict(list)
for k,v in regs.items():
    x,y,w,h=v['rect'];a=page[y:y+h,x:x+w]
    d[hashlib.md5(a.tobytes()+bytes([w,h%256]))  .hexdigest()].append((k,(w+2)*(h+2)))
save=sum((len(v)-1)*v[0][1] for v in d.values() if len(v)>1)
n=sum(len(v)-1 for v in d.values() if len(v)>1)
print('dup members removable',n,'padded px saved',save, 'of page',810*1127,'=%.1f%%'%(100*save/(810*1127)))
# trim potential with 1px kept padding
trim=0
for k,v in regs.items():
    x,y,w,h=v['rect'];a=page[y:y+h,x:x+w];ys,xs=np.nonzero(a[:,:,3]>0)
    if len(ys)==0: continue
    bw=xs.max()-xs.min()+1;bh=ys.max()-ys.min()+1
    trim+=(w+2)*(h+2)-(bw+2)*(bh+2)
print('trim px saved',trim,'%.1f%%'%(100*trim/(810*1127)))
