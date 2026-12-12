#!/usr/bin/env node
// trade.js <WALKER> <run files...>   (plain or .gz)
// For one walker (LINE, CROSSING or HIS), whatever day the files hold: what a leaf blower's thought does on the walk.
//   thoughtWalks: walks on which a thought about a leaf blower is said (SHOWS);
//     warned: a leaf blower that lands (GRAZE) had its thought go up no later than its noise began
//       (the same "before" as count.js);
//     late: its thought went up only once the noise was on her;
//     neverLands: a thought is said and no leaf blower with a thought lands.
//   silent: landings no thought was said before (GRAZE "thought none", or a thought after the noise began),
//     their walks, and how many are over 10 points at the top of the pulse.
//   byRow: for every other row, the same silent count.
const fs = require('fs');
const zlib = require('zlib');
const [walker, ...files] = process.argv.slice(2);
if (!walker || files.length === 0 || walker.startsWith('-')) {
  console.error('usage: trade.js <LINE|CROSSING|HIS> <run files...>');
  process.exit(2);
}
const walks = new Map();
const of = (seed) => { if (!walks.has(seed)) walks.set(seed, {shows: '', grazes: []}); return walks.get(seed); };
const showsRe = /^SHOWS day \d+ seed (\d+) \[bare\] (\w+): (.*)$/;
const grazeRe = /^GRAZE day \d+ seed (\d+) \[bare\] (\w+): (\w+) at tile \((\d+), (\d+)\) \| on her: over the decay ([\d.]+)\.\.([\d.]+),.*?, ([\d.]+) points over the decay at the top of its beat.*?\| thought (none|\S+ at ([\d.]+)) \|/;
for (const f of files) {
  const raw = fs.readFileSync(f);
  const text = (f.endsWith('.gz') ? zlib.gunzipSync(raw) : raw).toString('utf8');
  for (const line of text.split('\n')) {
    let m = showsRe.exec(line);
    if (m && m[2] === walker) { of(+m[1]).shows = m[3]; continue; }
    m = grazeRe.exec(line);
    if (m && m[2] === walker) {
      of(+m[1]).grazes.push({row: m[3], tile: [+m[4], +m[5]], begins: +m[6], points: +m[8],
        thoughtAt: m[9] === 'none' ? null : +m[10]});
    }
  }
}
const out = {walker, walks: walks.size, thoughtWalks: 0, warned: 0, late: 0, neverLands: 0,
  warnedOver10: 0, silent: {n: 0, walks: 0, over10: 0}, byRow: {}};
for (const [, w] of walks) {
  const leaf = w.grazes.filter(g => g.row === 'leaf_blower');
  if (w.shows.includes('/leaf_blower ')) {
    out.thoughtWalks++;
    const named = leaf.filter(g => g.thoughtAt !== null);
    const ahead = named.filter(g => g.thoughtAt <= g.begins);
    if (ahead.length > 0) { out.warned++; if (ahead.some(g => g.points > 10)) out.warnedOver10++; }
    else if (named.length > 0) out.late++;
    else out.neverLands++;
  }
  const seen = new Set();
  for (const g of w.grazes) {
    if (g.thoughtAt !== null && g.thoughtAt <= g.begins) continue;
    const slot = g.row === 'leaf_blower' ? out.silent
        : (out.byRow[g.row] = out.byRow[g.row] || {n: 0, walks: 0, over10: 0});
    slot.n++;
    if (g.points > 10) slot.over10++;
    if (!seen.has(g.row)) { seen.add(g.row); slot.walks++; }
  }
}
console.log(JSON.stringify(out));
