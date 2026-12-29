import json,sys
for f in sys.argv[1:]:
    d=json.load(open(f)); d=next((json.loads(b) for b in d['blobs'] if '"spent"' in b),d) if 'blobs' in d else d
    t={}
    for c in d['calls']:
        for k,v in c.items():
            if k in('same','differs','flat same','flat differs','has a pace','has none','may not set off'): t[k]=t.get(k,0)+v
    print(f,t)
