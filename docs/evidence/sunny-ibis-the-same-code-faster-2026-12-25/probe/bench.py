"""bench.py RESULT...: ns a piece, side by side."""
import json,sys
T=[next(json.loads(b)['bench'] for b in json.load(open(f))['blobs'] if 'bench' in b) for f in sys.argv[1:]]
print(' '*44,*('%14s'%f.split('/')[-1][:-5] for f in sys.argv[1:]))
for k in T[0]: print('%-44s'%k,*('%14.1f'%t[k] for t in T))
