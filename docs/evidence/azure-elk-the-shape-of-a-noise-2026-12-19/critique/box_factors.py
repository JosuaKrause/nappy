import sys,types
src=open('docs/evidence/azure-elk-the-shape-of-a-noise-2026-12-19/fable/shape_numbers.py').read().replace('\nmain()\n','\n')
exec(src)
g=geometry('docs/COSTS.md')
F=dict(homeless_yeller=.877,leaf_blower=.868,loudspeaker=.877,curfew_announce=.851,cafe_tables=.896)
for n,f in F.items():
    r=g[n]; print(n,'far today %.1f'%net(r,128,6), *['across x%.1f: near %.1f far %.1f'%(a,net(r,20,5.4,f,1.2,a),net(r,128,5.4,f,1.2,a)) for a in(1,1.1,1.2)])
r=g['curfew_announce']
for d in (192,208,224): print('curfew from a square',d,'today',round(emission(r,d),1),'fable',round(emission(r,d/1.2,.851),1),'ours',round(emission(r,160+(d-160)*.8,.863),1))
for c in (112,128): print('dog walker',c,'rate in box',round(emission(g['dog_walker'],c/1.2,.86),1), 'at mean beat',round(emission(g['dog_walker'],c/1.2,.86)*.625,1))
