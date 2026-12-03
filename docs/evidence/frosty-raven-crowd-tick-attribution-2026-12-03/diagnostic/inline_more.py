
import re,sys,os
root=sys.argv[1]
lm=open(os.path.join(root,'src/crowd/lane_mover.gd')).read()
start=lm.index('class Lane:'); end=lm.index('# --------------------------------------------------------------------- events ---')
body=lm[start:end]
# the plain getters first
getters={m[1]:m[2] for m in re.finditer(r'\tfunc (\w+)\(\) -> [\w.]+:\n\t\treturn _of\.(\w+)\n',body)}
# the other one-line delegations: return _of.<method>(<args>) over the method's own parameters, and the two position reads
deleg={}
for m in re.finditer(r'\tfunc (\w+)\(([^)]*)\) -> [\w.]+:\n\t\treturn _of\.(_\w+)\(([^)]*)\)\n',body):
    name,params,target,args=m.groups()
    pnames=[p.split(':')[0].strip() for p in params.split(',') if p.strip()]
    anames=[a.strip() for a in args.split(',') if a.strip()]
    if pnames==anames:
        deleg[name]=(len(pnames),target)
print('delegations:',deleg)
counts={}
for f in ('car_strategy.gd','walker_strategy.gd','lane_strategy.gd'):
    p=os.path.join(root,'src/crowd',f)
    s=open(p).read(); n=0
    for name,field in getters.items():
        s,k=re.subn(r'\b_lane\.'+name+r'\(\)', '_mover.'+field, s); n+=k
    for name,(na,target) in deleg.items():
        s,k=re.subn(r'\b_lane\.'+name+r'\(', '_mover.'+target+'(', s); n+=k
    s,k=re.subn(r'\b_lane\.position_along\(\)', '(_mover.position.y if _mover._vertical else _mover.position.x)', s); n+=k
    s,k=re.subn(r'\b_lane\.position_across\(\)', '(_mover.position.x if _mover._vertical else _mover.position.y)', s); n+=k
    open(p,'w').write(s); counts[f]=n
print(counts)
