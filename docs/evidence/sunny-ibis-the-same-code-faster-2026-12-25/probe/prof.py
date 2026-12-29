"""prof.py FILE.cpuprofile [N]: self time by wasm function, % of the busy samples."""
import json,sys,collections
p=json.load(open(sys.argv[1])); n={x['id']:x for x in p['nodes']}
self=collections.Counter(); dt=p['timeDeltas']
for i,s in enumerate(p['samples']): self[s]+=dt[i]
by=collections.Counter()
for i,t in self.items(): by[n[i]['callFrame']['functionName']]+=t
idle=by.pop('(idle)',0)+by.pop('(program)',0); tot=sum(by.values())
print('busy ms %.0f idle/program %.0f'%(tot/1000,idle/1000))
for k,v in by.most_common(int(sys.argv[2]) if len(sys.argv)>2 else 60): print('%5.1f%% %s'%(100*v/tot,k[:150]))
