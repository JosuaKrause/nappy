
import re,sys,os
root=sys.argv[1]
lm=open(os.path.join(root,'src/crowd/lane_mover.gd')).read()
start=lm.index('class Lane:'); end=lm.index('# --------------------------------------------------------------------- events ---')
body=lm[start:end]
getters={m[1]:m[2] for m in re.finditer(r'\tfunc (\w+)\(\) -> [\w.]+:\n\t\treturn _of\.(\w+)\n',body)}
p=os.path.join(root,'src/crowd/crowd.gd'); s=open(p).read(); n=0
for name,field in getters.items():
    s,k=re.subn(r'\.lane\(\)\.'+name+r'\(\)', '.'+field, s); n+=k
s,k=re.subn(r'(\w+)\.lane\(\)\.find_no_junction_to_hold_at\(\)', r'\1.junction_hold = INF', s); n+=k
s,k=re.subn(r'(\w+)\.lane\(\)\.find_no_gate_to_hold_at\(\)', r'\1.gate_hold = INF', s); n+=k
open(p,'w').write(s); print('crowd.gd sites',n)
