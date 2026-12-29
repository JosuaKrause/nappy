"""levers.py: the README's table of all levers, from the raw page runs in out/ (run beside the harness's ratio.py).

Here: the desktop page with 34 cars, ms. A template: the sum of the medians of its systems, mean of its runs,
less the same of the template beside it (table.py's 'tick, all' and 'pic, all'). The car question: what the
crowd's tick loses in turns inside one run. The phone: each system's share here laid on its cost there, as
reckon.py does it; the question: the crowd's share here laid on the crowd's cost there."""
import json,statistics as st,sys
if len(sys.argv)>1: sys.exit(__doc__)
from ratio import rec
TB=['crowd','events','influence','physics_rest','physics_tail','unit_draw']; FB=['cues','process_rest','scenery','draw','render','wait']
PH={'crowd':17.0,'events':4.7,'physics_rest':2.5,'influence':1.2,'physics_tail':1.3}
PP={'render':6.9,'cues':5.5,'scenery':3.2,'wait':2.6,'draw':2.3,'process_rest':1.8}
def one(run):
    d,ix,R=rec('out/%s.json'%run); S=[r for r in R if r[ix['crowd_agents']]==234 and 1<=r[ix['physics_steps']]<=2]
    o={b:st.median(r[ix[b+'_usec']]/r[ix['physics_steps']] for r in S)/1000 for b in TB}
    o.update({b:(st.mean if b=='scenery' else st.median)(r[ix[b+'_usec']] for r in S)/1000 for b in FB})
    o['tick']=st.median(sum(r[ix[b+'_usec']] for b in TB)/r[ix['physics_steps']] for r in S)/1000
    o['picture']=st.median(sum(r[ix[b+'_usec']] for b in FB) for r in S)/1000
    return o
def mean(tag,site,runs): v=[one('%s-%s-%s'%(tag,site,r)) for r in runs]; return {k:st.mean(x[k] for x in v) for k in v[0]}
def template(tag,base,site,runs):
    a,b=mean(tag,base,runs),mean(tag,site,runs); saved=lambda table,names:sum(table[n]*(1-b[n]/a[n]) for n in names)
    four=[n for n in PP if n not in('render','wait')]
    return {'here':(a['tick']-b['tick'],a['picture']-b['picture']),'base':(a['tick'],a['picture']),
            'phone':(saved(PH,PH),saved(PP,four)),'six':saved(PP,PP)}
def turns(template_name):
    crowd={}
    for r in('a3','b3','a4','b4'):
        d=json.load(open('out/turns-%s-%s.json'%(template_name,r))); p=next(json.loads(x) for x in d['blobs'] if '"spent"' in x)
        for s,name in enumerate(('classes','native','flat')):
            crowd.setdefault(name,[]).append((p['spent'][s]['P.crowd']-p['calls'][s]['P.crowd']*p['pair'])/p['ticks'][s]/1000)
    return {k:st.mean(v) for k,v in crowd.items()}
two=['a1','b1']
T={'kept method lookup':template('c','size','sizecalls',two),'engine built for speed':template('t','size','speedthin',two+['a2','b2']),
   'template with extensions':template('d','stock','dlink',two)}
print('a template: saved here a tick, a picture (of); phone, reckoned: a tick, a picture over four parts (over all six)')
for k,v in T.items():
    print('  %-26s %5.2f %5.2f (of %.2f, %.2f) | phone %5.2f %5.2f (%5.2f)'%(k,*v['here'],*v['base'],*v['phone'],v['six']))
W=turns('native'); K=turns('callsmod')
print("\nthe crowd's tick in turns, ms: template   classes  native  flat")
print('  with the module (today\'s settings)      %7.2f %7.2f %5.2f'%(W['classes'],W['native'],W['flat']))
print('  with the module and the kept lookup     %7.2f %7.2f %5.2f'%(K['classes'],K['native'],K['flat']))
print('\nthe car question: saved a tick here; phone, reckoned')
L=T['kept method lookup']
for name,form in(('flat script','flat'),('native code','native')):
    here=W['classes']-W[form]; phone=PH['crowd']*here/W['classes']
    print('  %-26s %5.2f | phone %5.2f'%(name,here,phone))
    print('  %-26s %5.2f %5.2f | phone %5.2f %5.2f   (the two added up, not a run)'%('lookup and '+name,L['here'][0]+here,L['here'][1],L['phone'][0]+phone,L['phone'][1]))
