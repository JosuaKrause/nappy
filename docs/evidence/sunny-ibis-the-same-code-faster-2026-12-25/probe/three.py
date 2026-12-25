"""three.py RESULT...: the classes, native and flat in turns inside each run, us a tick; then us a car asked."""
import json,sys,statistics as st
R=[]
for f in sys.argv[1:]:
    d=json.load(open(f)); R.append(next(json.loads(b) for b in d['blobs'] if '"spent"' in b))
names=['classes','native','flat']
print('ticks',[r['ticks'][:3] for r in R],'pair us',['%.2f'%r['pair'] for r in R])
for k in ['of.1way','of.2question','her.asked_worked_out','her.asked_not_near','her.wish','crowd.cars_of_her','crowd.world_all','P.crowd']:
    row=[]
    for s in range(3):
        v=[(r['spent'][s].get(k,0)-r['calls'][s].get(k,0)*r['pair'])/r['ticks'][s] for r in R]
        c=[(r['spent'][s].get(k,0)/max(1,r['calls'][s].get(k,0))-r['pair']) for r in R]
        row.append('%s %7.0f (%s) each %6.1f'%(names[s],st.mean(v),' '.join('%.0f'%x for x in v),st.mean(c)))
    print('%-22s'%k,' | '.join(row))
print('asked a tick',[['%.1f'%(r['calls'][s].get('of.2question',0)/r['ticks'][s]) for s in range(3)] for r in R])
