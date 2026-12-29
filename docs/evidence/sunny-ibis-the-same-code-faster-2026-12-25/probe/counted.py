"""counted.py RESULT OPCODES: interpreter entries and instructions in one crowd tick, without and with the 34 cars."""
import json,sys
d=json.load(open(sys.argv[1])); r=next(json.loads(b) for b in d['blobs'] if '"spent"' in b)
ops=[l.strip() for l in open(sys.argv[2])]
A,B=[[x/n for x in c] if n else [0]*259 for c,n in zip(r['counted'],r['tick_counts'])]
print('ticks',r['tick_counts'],'; a tick of the crowd: without the cars, with them')
for n,i in(('script calls',0),('stack slots laid out',1),('arguments',2)): print('%-44s %8.0f %8.0f'%(n,A[i],B[i]))
print('%-44s %8.0f %8.0f'%('instructions',sum(A[3:]),sum(B[3:])))
for i in sorted(range(len(ops)),key=lambda i:-B[3+i])[:28]: print('  %-42s %8.0f %8.0f'%(ops[i][7:],A[3+i],B[3+i]))
