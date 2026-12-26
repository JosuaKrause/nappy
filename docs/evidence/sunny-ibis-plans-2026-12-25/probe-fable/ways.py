"""ways.py EVIDENCE_DIR OUT_DIR: her way of each phone frame record as lag_steps.gd reads it, a json list of [tick, x, y],
the tick being the running sum of the record's physics_steps from the first row she plays in (no opening shot, day 1)."""
import gzip, json, pathlib, sys
src, out = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
for f in sorted(src.glob('nappy-frames-*.json.gz')):
    d = json.load(gzip.open(f)); ix = {c: i for i, c in enumerate(d['columns'])}
    tick, way, first = 0, [], None
    for r in d['rows']:
        if 'opening_shot' in ix and r[ix['opening_shot']]: continue
        at = (r[ix['player_x']], r[ix['player_y']])
        if first is None: first = at
        if not way and at == first and 'opening_shot' not in ix:
            way = [[0, *at]]; continue
        tick += r[ix['physics_steps']]; way.append([tick, *at])
    seed = f.name.split('seed')[1].split('-')[0]
    (out / f'way-{seed}.json').write_text(json.dumps(way))
    print(seed, len(way), 'rows', tick, 'ticks', way[0], way[-1])
