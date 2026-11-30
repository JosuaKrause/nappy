# Run from the project root after tools/bake-atlases.sh; writes members.json into the current directory.

import json,hashlib,subprocess,re,collections
import numpy as np
from PIL import Image
r=json.load(open('assets/atlases/baked/regions.json'))
page=np.array(Image.open('assets/atlases/baked/events.png').convert('RGBA'))
H,W=page.shape[:2]
regs={k:v for k,v in r['regions'].items() if v['group']=='events'}
print('page',W,H,'members',len(regs))
tot=0;trim=0;rows=[]
dup=collections.defaultdict(list)
for k,v in regs.items():
    x,y,w,h=v['rect']
    a=page[y:y+h,x:x+w]
    area=w*h;tot+=area
    ys,xs=np.nonzero(a[:,:,3]>0)
    if len(ys)==0: bb=(0,0);ba=0
    else:
        bw=xs.max()-xs.min()+1;bh=ys.max()-ys.min()+1;ba=bw*bh
    trim+=area-ba
    rows.append((area,area-ba,k,w,h))
    dup[hashlib.md5(a.tobytes()+bytes([w,h%256])).hexdigest()].append(k)
print('member area',tot,'page area',W*H,'fill %.1f'%(100*tot/(W*H)),'transparent-margin px',trim,'(%.1f%% of members)'%(100*trim/tot))
rows.sort(reverse=True)
print('largest 25'); 
for a,t,k,w,h in rows[:25]: print(a,t,k,w,h)
print('biggest margins');
for a,t,k,w,h in sorted(rows,key=lambda x:-x[1])[:15]: print(a,t,k,w,h)
print('dups',[v for v in dup.values() if len(v)>1])
# prefix groups
pref=collections.Counter(); parea=collections.Counter()
for a,t,k,w,h in rows:
    p=k.split('/')[1].split('_')[0] if '/' in k else k
    pref[p]+=1;parea[p]+=a
print(parea.most_common(25))
json.dump([(k) for a,t,k,w,h in rows],open('members.json','w'))
