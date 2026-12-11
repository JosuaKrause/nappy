// Counts the curly-llama probe's lines (runs/*.txt, made by chain.sh with experiments-curly-llama.patch applied).
//   node corner-count.js corners <files>            every CORNER line as one row: seed, row, flag window, thought, graze, rim, lanes
//   node corner-count.js grazes <files>             GRAZE lines tallied: with a thought, without one, by row, flagged or not
//   node corner-count.js diff <base files> -- <variant files>   the walks whose SHOWS differ, both lines
//   node corner-count.js shows <files>              the gates' counts recount.js prints that still exist (walks, ntw, crashNtw, stall, cross, keepAway)
const fs = require('fs');
const zlib = require('zlib');
const read = f => f.endsWith('.gz') ? zlib.gunzipSync(fs.readFileSync(f)).toString('utf8') : fs.readFileSync(f, 'utf8');
const [cmd, ...rest] = process.argv.slice(2);
const lines = files => files.flatMap(f => read(f).split('\n'));
const tagOf = l => { const m = l.match(/^(\w+) day (\d) seed (\d+) \[\w+\] (\w+): /); return m ? {kind: m[1], day: +m[2], seed: +m[3], mode: m[4], rest: l.slice(m[0].length)} : null; };
const num = (s, re) => { const m = s.match(re); return m ? +m[1] : null; };
if (cmd === 'corners') {
  const rows = [];
  for (const l of lines(rest)) {
    const t = tagOf(l); if (!t || t.kind !== 'CORNER') continue;
    const p = t.rest.split(' | ');
    const lanes = {}; (p[5] || '').replace(/^lanes: /, '').split('; ').forEach(x => { const m = x.match(/^([+-]\d+) px: peak ([\d.]+), over the decay ([\d.]+) s, ([\d.]+) points/); if (m) lanes[m[1]] = {peak: +m[2], s: +m[3], points: +m[4]}; });
    const thought = p[2].replace(/^thought /, '');
    const firstThought = num(thought, /at ([\d.]+)/);
    const over = p[3].match(/over the decay ([\d.]+)\.\.([\d.]+), ([\d.]+) s, peak ([\d.]+) a second with her at tile (\(\d+, \d+\)), ([\d.]+) points over the decay at the top of its beat, ([\d.]+) points landed in all/);
    const rim = p[4].match(/rim ([\d.]+)\.\.([\d.]+), ([\d.]+) s/);
    const fl = p[1].match(/flagged ([\d.]+)\.\.([\d.]+) on (\d+) looks \(first sorted ([\d.]+)\), her tile then (\(\d+, \d+\)), the corner's tile (\(\d+, \d+\)) \(([^)]+)\), box \[P: (\(\d+, \d+\)), S: \(\d+, \d+\)\], loudest on the box ([\d.]+), its tiles over the decay \[(.*)\], tiles it is heard on (\d+)/);
    rows.push({day: t.day, seed: t.seed, mode: t.mode, row: p[0].split(' at tile ')[0], thing: p[0].split(' at tile ')[1],
      flagged: fl ? fl[1] + '..' + fl[2] : '?', flaggedFor: fl ? +(fl[2] - fl[1] + 0.1).toFixed(1) : null, her: fl && fl[5], box: fl && fl[8], boxLoud: fl && +fl[9], boxOver: fl ? fl[10].split('), (').length : 0, boxHeard: fl && +fl[11],
      thought, over: over ? over[1] + '..' + over[2] : 'never', overS: over ? +over[3] : 0, peak: over ? +over[4] : num(p[3], /peak ([\d.]+)/), points: over ? +over[6] : 0, landed: over ? +over[7] : null,
      rim: rim ? rim[1] + '..' + rim[2] : 'none', rimS: rim ? +rim[3] : 0,
      thoughtToOver: over && firstThought !== null ? +(over[1] - firstThought).toFixed(1) : null, thoughtToRim: rim && firstThought !== null ? +(rim[1] - firstThought).toFixed(1) : null,
      flagToOver: over && fl ? +(over[1] - fl[1]).toFixed(1) : null,
      lane0: lanes['+0'], lane6: lanes['+6'], lane12: lanes['+12'], lane16: lanes['+16'], lane18: lanes['+18'], laneToward18: lanes['-18']});
  }
  if (rest.includes('--json')) { console.log(JSON.stringify(rows)); process.exit(0); }
  for (const r of rows) console.log([ 'd' + r.day, r.seed, r.mode, r.row, 'thing ' + r.thing, 'flagged ' + r.flagged + ' (' + r.flaggedFor + ' s) her ' + r.her, 'box over ' + r.boxOver + '/36 heard ' + r.boxHeard, 'thought ' + r.thought, 'over ' + r.over + ' ' + r.overS + ' s peak ' + r.peak + ' pts ' + r.points + ' landed ' + r.landed, 'rim ' + r.rim, 'thought->over ' + r.thoughtToOver + ' thought->rim ' + r.thoughtToRim + ' flag->over ' + r.flagToOver,
    'lanes +0 ' + (r.lane0 && r.lane0.peak) + ' +6 ' + (r.lane6 && r.lane6.peak) + ' +12 ' + (r.lane12 && r.lane12.peak) + ' +16 ' + (r.lane16 && r.lane16.peak) + ' +18 ' + (r.lane18 && r.lane18.peak) + ' -18 ' + (r.laneToward18 && r.laneToward18.peak + '/' + r.laneToward18.points + 'pts')].join(' | '));
  const seeds = d => [...new Set(rows.filter(r => r.day === d).map(r => r.seed))].sort((a, b) => a - b);
  console.log('SEEDS day 1: ' + seeds(1).join(',') + ' (' + seeds(1).length + ')'); console.log('SEEDS day 2: ' + seeds(2).join(',') + ' (' + seeds(2).length + ')');
} else if (cmd === 'grazes') {
  const g = [];
  for (const l of lines(rest)) {
    const t = tagOf(l); if (!t || t.kind !== 'GRAZE') continue;
    const p = t.rest.split(' | ');
    const over = p[1].match(/over the decay ([\d.]+)\.\.([\d.]+), ([\d.]+) s, peak ([\d.]+) a second with her at tile (\(\d+, \d+\)), ([\d.]+) points over the decay at the top of its beat, ([\d.]+) points landed in all/);
    const thought = p[2].replace(/^thought /, '');
    const first = num(thought, /at ([\d.]+)/);
    const cases = [...thought.matchAll(/(\w+)\/(\w+) at ([\d.]+)/g)].map(m => ({case: m[2], at: +m[3]}));
    g.push({day: t.day, seed: t.seed, mode: t.mode, row: p[0].split(' at tile ')[0], from: +over[1], s: +over[3], peak: +over[4], points: +over[6], landed: +over[7], thought, cases,
      before: cases.some(c => c.at <= +over[1]), rim: p[3] !== 'rim none', flagged: p[4] === 'flagged yes'});
  }
  const walks = new Set(lines(rest).map(tagOf).filter(t => t && t.kind === 'SHOWS').map(t => t.day + ':' + t.seed + ':' + t.mode)).size;
  const stat = a => { const s = a.map(x => x.points).sort((x, y) => x - y); const l = a.map(x => x.landed).sort((x, y) => x - y); const q = (v, f) => v.length ? v[Math.min(v.length - 1, Math.floor(f * v.length))] : null; return {n: a.length, walks: new Set(a.map(x => x.day + ':' + x.seed + ':' + x.mode)).size, pointsMedian: q(s, 0.5), pointsMax: s[s.length - 1], landedMedian: q(l, 0.5), landedMax: l[l.length - 1], sMedian: q(a.map(x => x.s).sort((x, y) => x - y), 0.5)}; };
  const silent = g.filter(x => x.cases.length === 0), late = g.filter(x => x.cases.length > 0 && !x.before), warned = g.filter(x => x.before);
  const byRow = a => { const o = {}; for (const x of a) (o[x.row] = o[x.row] || []).push(x); return Object.fromEntries(Object.entries(o).map(([k, v]) => [k, stat(v)])); };
  console.log(JSON.stringify({walks, grazes: stat(g), warnedBefore: stat(warned), thoughtOnlyAfter: stat(late), noThought: stat(silent), noThoughtFlagged: stat(silent.filter(x => x.flagged)), noThoughtNotFlagged: stat(silent.filter(x => !x.flagged)),
    noThoughtByRow: byRow(silent), noThoughtNotFlaggedOver: {over1point: silent.filter(x => !x.flagged && x.points > 1.16).length, over3points: silent.filter(x => !x.flagged && x.points > 3).length, over10points: silent.filter(x => !x.flagged && x.points > 10).length}}, null, 1));
} else if (cmd === 'diff') {
  const cut = rest.indexOf('--');
  const shows = files => { const o = {}; for (const l of lines(files)) { const t = tagOf(l); if (t && t.kind === 'SHOWS') o[t.day + ':' + t.seed + ':' + t.mode] = t.rest; } return o; };
  const a = shows(rest.slice(0, cut)), b = shows(rest.slice(cut + 1));
  let same = 0, differ = 0, missing = 0;
  for (const k of Object.keys(b)) { if (!(k in a)) { missing++; continue; } if (a[k] === b[k]) same++; else { differ++; console.log('DIFF ' + k + '\n  base:    ' + a[k] + '\n  variant: ' + b[k]); } }
  console.log(JSON.stringify({compared: same + differ, same, differ, notInBase: missing}));
} else if (cmd === 'shows') {
  const parse = s => s.split(' | ').map(x => { const m = x.trim().match(/^(\S+) ([\d.]+)\.\.([\d.]+)/); return m ? {id: m[1], up: +m[2], down: +m[3]} : null; }).filter(Boolean);
  const by = {};
  for (const l of lines(rest)) { const t = tagOf(l); if (!t || t.kind !== 'SHOWS') continue; const k = 'd' + t.day + ' ' + t.mode; const r = by[k] = by[k] || {walks: 0, ntw: [], ntwUnder2: [], crashNtw: 0, stall: 0, stall38: 0, cross: 0, keepAway: [], keepAwayOf: {}, twoOfARow: []};
    const items = parse(t.rest); r.walks++;
    const ntw = items.filter(i => i.id.includes('/not_that_way/'));
    if (ntw.some(i => !i.id.endsWith('/car_accident'))) r.ntw.push(t.seed);
    if (ntw.some(i => i.down - i.up < 2 - 1e-6)) r.ntwUnder2.push(t.seed);
    if (items.some(i => i.id === 'walk_wide/not_that_way/car_accident')) r.crashNtw++;
    const stall = items.find(i => i.id === 'walk_past/fine_far/market_stall'); if (stall) { r.stall++; if (stall.down - stall.up >= 3.8 - 1e-6) r.stall38++; }
    if (items.some(i => i.id === 'walk_wide/cross/dog_walker')) r.cross++;
    if (items.some(i => i.id === 'walk_wide/keep_away/dog_walker')) r.keepAway.push(t.seed);
    for (const i of items) { const m = i.id.match(/^walk_wide\/keep_away\/(.+)$/); if (m) r.keepAwayOf[m[1]] = (r.keepAwayOf[m[1]] || 0) + 1; }
  }
  for (const k of Object.keys(by)) for (const f of ['ntw', 'ntwUnder2', 'keepAway']) by[k][f] = by[k][f].join(',');
  console.log(JSON.stringify(by, null, 1));
}
