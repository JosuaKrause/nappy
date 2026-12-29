"""Class graph of src/: lines, layers, extends, engine use, rings (strongly connected components). Reads only. Run from the root of a checkout."""
import re,sys,json,pathlib,collections
R=pathlib.Path.cwd(); sys.path.insert(0,str(R/'tools'))
import layer_map as L
files=sorted((R/'src').rglob('*.gd'))
def strip(t):
    out=[]
    for l in t.split('\n'):
        # drop comments outside strings
        s='';q=None;i=0
        while i<len(l):
            c=l[i]
            if q:
                if c=='\\': s+=c+(l[i+1] if i+1<len(l) else '');i+=2;continue
                if c==q:q=None
            elif c in '"\'':q=c
            elif c=='#':break
            s+=c;i+=1
        out.append(s)
    return out
info={}
cls={}
for f in files:
    t=f.read_text(); ls=strip(t); code=[l for l in ls if l.strip()]
    m=re.search(r'^class_name\s+(\w+)',t,re.M); e=re.search(r'^(?:class_name\s+\w+\s+)?extends\s+([\w."/:]+)',t,re.M)
    p=str(f.relative_to(R)); 
    lay=L.FILES.get(p)
    if not lay:
        d=f.parent
        while str(d.relative_to(R)) not in L.FOLDERS: d=d.parent
        lay=L.FOLDERS[str(d.relative_to(R))]
    n=m.group(1) if m else {'tuning':'Tuning','event_bus':'EventBus'}.get(f.stem,f.stem)
    info[p]=dict(name=n,loc=len(code),layer=lay,ext=e.group(1) if e else 'RefCounted',code='\n'.join(code),funcs=len(re.findall(r'^\s*(?:static )?func ',"\n".join(code),re.M)))
    if m or f.stem in('tuning','event_bus'): cls[n]=p
nos=lambda c:re.sub(r'"(?:\\.|[^"\\])*"','""',c)
for p,i in info.items():
    w=set(re.findall(r'\b[A-Za-z_]\w*\b',nos(i['code'])))
    i['deps']={cls[x] for x in w if x in cls and cls[x]!=p}
    for x in re.findall(r'res://(src/[\w/]+\.gd)',i['code']):
        if x in info and x!=p:i['deps'].add(x)
def scc(nodes,deps):
    sys.setrecursionlimit(9999);idx={};low={};st=[];on=set();out=[]
    def v(n):
        idx[n]=low[n]=len(idx);st.append(n);on.add(n)
        for d in deps(n):
            if d not in nodes:continue
            if d not in idx:v(d);low[n]=min(low[n],low[d])
            elif d in on:low[n]=min(low[n],idx[d])
        if low[n]==idx[n]:
            c=[]
            while True:
                x=st.pop();on.discard(x);c.append(x)
                if x==n:break
            out.append(c)
    for n in sorted(nodes):
        if n not in idx:v(n)
    return out
base=lambda p:info[p]['ext']
def root(p):
    s=set()
    while info[p]['ext'] in cls and p not in s: s.add(p);p=cls[info[p]['ext']]
    return info[p]['ext']
for p in info: info[p]['root']=root(p)
if __name__=='__main__':
    print('files',len(info),'code lines',sum(i['loc'] for i in info.values()),'functions',sum(i['funcs'] for i in info.values()))
    c=collections.defaultdict(lambda:[0,0])
    for i in info.values(): c[i['layer']][0]+=1;c[i['layer']][1]+=i['loc']
    print('by layer',dict(c))
    c=collections.defaultdict(lambda:[0,0])
    for p,i in info.items(): c['/'.join(p.split('/')[1:-1]) or '.'][0]+=1;c['/'.join(p.split('/')[1:-1]) or '.'][1]+=i['loc']
    print('by folder');[print('  ',k,v) for k,v in sorted(c.items())]
    c=collections.defaultdict(lambda:[0,0])
    for i in info.values(): c[i['root']][0]+=1;c[i['root']][1]+=i['loc']
    print('by engine base');[print('  ',k,v) for k,v in sorted(c.items(),key=lambda x:-x[1][1])]
    s=[x for x in scc(set(info),lambda p:info[p]['deps']) if len(x)>1]
    for x in sorted(s,key=len,reverse=True):
        print('RING',len(x),'lines',sum(info[p]['loc'] for p in x))
        g=collections.defaultdict(list)
        for p in x:g['/'.join(p.split('/')[1:-1])].append(info[p]['name']+':'+str(info[p]['loc']))
        for k,v in sorted(g.items()):print('   ',k,len(v),' '.join(sorted(v)))
