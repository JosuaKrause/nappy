import json,sys,collections
for f in sys.argv[1:]:
    d=json.load(open(f)); s=collections.Counter(); c=collections.Counter()
    for x in d['spent']: s.update(x)
    for x in d['calls']: c.update(x)
    print('==',f.split('/')[-1],'ticks',sum(d['ticks']),'pair us %.2f'%d['pair'])
    for k in sorted(c):
        if k in s: print('  %-44s %7d times %8.1f us each'%(k,c[k],s[k]/c[k]-d['pair']))
        else: print('  %-60s %7d'%(k,c[k]))
