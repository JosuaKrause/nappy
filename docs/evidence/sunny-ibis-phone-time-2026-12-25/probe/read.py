"""read.py RESULT...: the scratch timers of one or more replays, in us a tick and a picture (F. and halo), by phase and by timers running."""
import json,sys,statistics as st
def load(f):
    d=json.load(open(f))
    if 'blobs' in d:
        b=[json.loads(x) for x in d['blobs']]; return next(x for x in b if 'spent' in x),next((x for x in b if 'rows' in x),None),d
    return d,None,{}
PIC=('F.','halo','look.')
def table(f):
    pt,rec,d=load(f); pair=pt['pair']; out={}
    for k in set().union(*[s.keys() for s in pt['spent']],*[s.keys() for s in pt['calls']]):
        out[k]=[]
        for s in range(6):
            n=pt['pictures' if k.startswith(PIC) else 'ticks'][s]; c=pt['calls'][s].get(k,0)
            out[k].append(((pt['spent'][s].get(k,0)-c*pair)/n,c/n) if n else (0,0))
    return pt,d,out
if __name__=='__main__':
    T=[table(f) for f in sys.argv[1:]]
    for pt,d,_ in T: print('ticks',pt['ticks'],'pictures',pt['pictures'],'pair %.2f'%pt['pair'],'load',d.get('load'))
    keys=sorted(set().union(*[t[2].keys() for t in T]))
    print('%-28s| no cars: plain kinds  fine | 34 cars: plain kinds  fine | calls a tick/picture with cars'%'mean of the runs, us')
    for k in keys:
        v=[st.mean(t[2].get(k,[(0,0)]*6)[s][0] for t in T) for s in range(6)]; c=st.mean(t[2].get(k,[(0,0)]*6)[5][1] for t in T)
        if max(v)>=4 or c>=1: print('%-28s| %14.0f %6.0f %6.0f | %14.0f %6.0f %6.0f | %6.1f'%(k,*v,c))
