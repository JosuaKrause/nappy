
import glob,gzip,json,os,re,statistics as st,sys
if len(sys.argv) != 2:
    sys.exit("usage: python3 -I verify_compact.py DIR   (DIR holds the logs and results.json.gz)")
raw=sys.argv[1]
res=json.load(gzip.open(os.path.join(raw,'results.json.gz'),'rt'))
bad=0;n=0
for p in sorted(glob.glob(raw+'/r*-*.log')):
    tag=re.match(r'(r\d+-\w+)\.log',os.path.basename(p))[1]
    tot=[]; split=[]
    for line in open(p):
        if line.startswith('CROWD_TICK_JSON '):
            j=json.loads(line.split(' ',1)[1])
            if j['mode']=='whole':
                tot.append(sum(st.median(r[i] for r in j['rows']) for i in range(len(j['columns']))))
    mine=[sum(c['medians']) for c in res[tag] if c['mode']=='whole']
    n+=1
    if tot!=mine or len(tot)!=36: bad+=1; print('MISMATCH',tag,len(tot),len(mine))
print('runs checked',n,'mismatches',bad)
