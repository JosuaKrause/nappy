
import sys
from PIL import Image
import numpy as np
def shift(d,a,b):
    A=np.asarray(Image.open(f"{d}/frame-{a:04d}.png").convert("L"),dtype=float)[20:120,200:440]
    Bf=np.asarray(Image.open(f"{d}/frame-{b:04d}.png").convert("L"),dtype=float)
    best=None
    for dy in range(-60,61):
        sub=Bf[20+dy:120+dy,200:440]
        if sub.shape!=A.shape: continue
        e=np.abs(sub-A).mean()
        if best is None or e<best[0]: best=(e,dy)
    return best[1]
for d in sys.argv[1:]:
    print(d.split('/')[-1],[ (n,shift(d,1,n)) for n in (6,12,18,24,30,35)])
