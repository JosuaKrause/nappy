"""downloads.py TEMPLATES RUNS: what a page downloads of each template and how long it takes to start.

TEMPLATES holds one folder per template (size, the engine files the page serves; sizethin, the template built
from the pins, its template.zip as built; speedthin, sizecalls, sizemod, callsmod; stock-nothreads_release and
stock-dlink_nothreads_release, Godot's own export templates). RUNS holds the raw page runs (out/*.json).
Packed is `gzip -9`. The start times are the page's clock from the navigation at the console's lines."""
import hashlib,json,pathlib,statistics as st,subprocess,sys,zipfile
if len(sys.argv)!=3 or sys.argv[1] in('-h','--help'): sys.exit(__doc__)
T,R=map(pathlib.Path,sys.argv[1:])
def packed(data): return len(subprocess.run(['gzip','-9','-n','-c'],input=data,stdout=subprocess.PIPE,check=True).stdout)
F={}
for site in('size','speedthin','sizecalls','sizemod','callsmod','stock-nothreads_release','stock-dlink_nothreads_release'):
    for name in('index.wasm','godot.side.wasm','index.js'):
        p=T/site/name
        if p.exists(): data=p.read_bytes(); F[site,name]=(len(data),packed(data),hashlib.sha256(data).hexdigest())
built=zipfile.ZipFile(T/'sizethin/template.zip').read('godot.wasm')
F['sizethin','godot.wasm']=(len(built),packed(built),hashlib.sha256(built).hexdigest())
print('%-30s %-16s %11s %11s  %s'%('template','file','bytes','packed','sha256, first 16'))
for (site,name),(raw,gz,sha) in F.items(): print('%-30s %-16s %11d %11d  %s'%(site,name,raw,gz,sha[:16]))
print('\nthe template built from the pins and the engine the page serves: the wasm is',
      'the same, byte for byte' if F['sizethin','godot.wasm'][2]==F['size','index.wasm'][2] else 'NOT the same')
def total(site,names): return sum(F[site,n][1] for n in names if (site,n) in F)
print('\nmore to download, packed bytes: the wasm, and in brackets the wasm with the engine\'s script beside it')
for site,base in(('sizecalls','size'),('speedthin','size'),('sizemod','size'),('callsmod','size'),('stock-dlink_nothreads_release','stock-nothreads_release')):
    w=('index.wasm','godot.side.wasm')
    print('  %-30s against %-24s %9d (%9d)'%(site,base,total(site,w)-total(base,w),total(site,w+('index.js',))-total(base,w+('index.js',))))
print('\nstart, seconds from the navigation, mean of the runs (each run in brackets); served from the same machine')
def times(run):
    marks=json.loads((R/(run+'.json')).read_text())['marks']
    at=lambda text:next(m for m in marks if text in m[1])
    return [at('Godot Engine v')[0]/1000,at('day 1 started')[0]/1000,float(at('day 1 started')[1].split('started in ')[1].split(' ms')[0])/1000]
for tag,sites,runs in(('t',('size','speedthin'),('a1','b1','a2','b2')),('c',('size','sizecalls'),('a1','b1')),('d',('stock','dlink'),('a1','b1'))):
    for site in sites:
        v=[times('%s-%s-%s'%(tag,site,run)) for run in runs]
        print('  %s-%-10s'%(tag,site),'; '.join('%s %.2f (%s)'%(what,st.mean(c),' '.join('%.2f'%x for x in c))
              for what,c in zip(("the engine's first line",'day 1 started','of it the day\'s own setup'),zip(*v))))
