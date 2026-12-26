import gzip,re,collections,math,statistics
import os; p=os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "probes") + "/"
def load(f):
    tr=collections.defaultdict(list)
    for l in gzip.open(p+f+".txt.gz","rt",errors="replace"):
        m=re.match(r"CAMTRACK seed (\d+) (\S+) her (\S+) (\S+) cam (\S+) (\S+) dog (\S+) (\S+)",l)
        if m and m.group(7)!="inf": tr[int(m[1])].append([float(m[i]) for i in range(2,9)])
    return tr
def share(cx,cy,x,y):
    t,b=max(cy-180,y-42),min(cy+180,y); l,r=max(cx-320,x-9),min(cx+320,x+9)
    return max(0,r-l)*max(0,b-t)/(18*42)
def noise(h,d,head,moving=True):
    dx,dy=h[0]-d[0],h[1]-d[1]; r=math.hypot(dx,dy); e=32/500
    deff=r*(1-e*(dx*head[0]+dy*head[1])/r)
    if deff>=105: return 0,deff
    t=max(0,(deff-26)/(105-26)); return 33*(1-t*t),deff
def run(f,rule):
    tr=load(f); out=collections.defaultdict(list)
    for s,rows in tr.items():
        # where recorded stand begins, his heading
        i0=None
        for i in range(1,len(rows)):
            if rows[i][5:]==rows[i-1][5:]:
                i0=i-1;break
        if i0 is None or i0<1: continue
        hd=(rows[i0][5]-rows[i0-1][5],rows[i0][6]-rows[i0-1][6]); n=math.hypot(*hd)
        if n==0: continue
        hd=(hd[0]/n,hd[1]/n)
        bottom=rows[i0][6]>rows[i0][4]
        d=[rows[0][5],rows[0][6]]; stood=0; whole=0; peak=0;near=1e9;near_st=1e9
        for r in rows[1:]:
            her=(r[1],r[2]); gap=math.hypot(her[0]-d[0],her[1]-d[1])
            if stood<2.45 and stood>=0 and gap<=105: stood=9
            standing=False
            if stood<2.45 and (stood>0 or rule(share(r[3],r[4],*d),gap)):
                stood+=.1; standing=True
                if share(r[3],r[4],*d)>=.999: whole+=.1
                near_st=min(near_st,gap)
            if not standing: d[0]+=hd[0]*3.2; d[1]+=hd[1]*3.2
            v,_=noise(her,d,hd); 
            if abs(her[0]-d[0])<400: peak=max(peak,v)
            near=min(near,gap)
        out["bottom" if bottom else "top"].append((peak,whole,near_st))
    return {k:(len(v),"over6:",sum(x[0]>6 for x in v),"peak med %.1f"%statistics.median(x[0] for x in v),"whole s med %.1f"%statistics.median(x[1] for x in v),"nearest standing %.0f"%statistics.median(x[2] for x in v)) for k,v in out.items()}
for f in ("head-line-1-150","head-stand-1-150"):
    print(f)
    print("  third",run(f,lambda s,g:s>=1/3))
    print("  whole",run(f,lambda s,g:s>=.999))
    for N in (200,190,180,170,160,150): print("  whole or gap<=",N,run(f,lambda s,g:s>=.999 or (s>=1/3 and g<=N)))
