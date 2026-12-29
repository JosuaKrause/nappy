"""ways.py EVIDENCE_DIR OUT_DIR: way-a.json and way-b.json from the two phone records, the tick being the running sum of
physics_steps once she plays (the crowd is in and, where the record says so, the opening shot is over)."""
import json,gzip,glob,sys,pathlib
ev,out=pathlib.Path(sys.argv[1]),pathlib.Path(sys.argv[2])
for name,seed in (('a',1362152294),('b',3210610068)):
    d=json.load(gzip.open(next(ev.glob(f'nappy-frames-seed{seed}*.gz'))))
    ix={c:i for i,c in enumerate(d['columns'])}; way=[]; tick=0
    for r in d['rows']:
        if r[ix['crowd_agents']]==0 or ('opening_shot' in ix and r[ix['opening_shot']]): continue
        tick+=r[ix['physics_steps']]; way.append([tick,r[ix['player_x']],r[ix['player_y']]])
    (out/f'way-{name}.json').write_text(json.dumps({'seed':seed,'way':way})); print(name,len(way),tick,way[0],way[-1])
