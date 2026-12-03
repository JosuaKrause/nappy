
import re,sys,os,json
root=sys.argv[1]
lm=open(os.path.join(root,'src/crowd/lane_mover.gd')).read()
start=lm.index('class Lane:'); end=lm.index('# --------------------------------------------------------------------- events ---')
body=lm[start:end]
getters={}
for m in re.finditer(r'\tfunc (\w+)\(\) -> [\w.]+:\n\t\treturn _of\.(\w+)\n',body):
    getters[m[1]]=m[2]
print(len(getters),'pure getters:',getters)
counts={}
for f in ('car_strategy.gd','walker_strategy.gd','lane_strategy.gd'):
    p=os.path.join(root,'src/crowd',f)
    s=open(p).read()
    n=0
    for name,field in getters.items():
        s,k=re.subn(r'\b_lane\.'+name+r'\(\)', '_mover.'+field, s)
        n+=k
    open(p,'w').write(s)
    counts[f]=n
print(counts)
