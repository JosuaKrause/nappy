import gzip,re,sys,collections
import os; p=os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "probes") + "/"
for f in ["head-line-1-150","head-stand-1-150","today-line-seeds-1-2-6"]:
    tr=collections.defaultdict(list)
    for l in gzip.open(p+f+".txt.gz","rt",errors="replace"):
        m=re.match(r"CAMTRACK seed (\d+) (\S+) her (\S+) (\S+) cam (\S+) (\S+) dog (\S+) (\S+)",l)
        if m and m.group(7)!="inf":
            tr[int(m[1])].append([float(m[i]) for i in range(2,9)])
    seen=collections.Counter()
    for s,rows in sorted(tr.items()):
        run=[];last=None
        for r in rows:
            if last and abs(r[5]-last[0])+abs(r[6]-last[1])<1e-6: run.append(r)
            elif len(run)>=5: break
            else: run=[]
            last=(r[5],r[6])
        if len(run)<5: continue
        def d(r): return "t%.1f dx_cam %.0f headtop %.0f feet %.0f (view 0..360) her-dog %.0f,%.0f"%(r[0],r[5]-r[3],r[6]-42-(r[4]-180),r[6]-(r[4]-180),r[1]-r[5],r[2]-r[6])
        seen[(d(run[0])[6:],d(run[-1])[6:])]+=1
    print(f)
    for k,v in seen.most_common(8): print("  ",v,"|",k[0],"->",k[1])
