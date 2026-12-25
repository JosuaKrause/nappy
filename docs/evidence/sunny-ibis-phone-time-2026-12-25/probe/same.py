"""same.py A B...: whether two replays did and drew the same on every tick (the digests), pair by pair."""
import json,sys
def g(n): return json.load(open('out/%s-pt.json'%n))['digests']
for a,b in zip(sys.argv[1::2],sys.argv[2::2]):
    try: x,y=g(a),g(b)
    except FileNotFoundError: print(a,b,'not there yet'); continue
    d=[i for i,(p,q) in enumerate(zip(x,y)) if p!=q]; print(a,b,'ticks',len(x),len(y),'distinct',len(set(x)),'differ',len(d),'first',d[:1])
