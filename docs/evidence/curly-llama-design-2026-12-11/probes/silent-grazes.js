// Sorts the silent grazes of a set of probe runs (GRAZE lines with "thought none"): for each, whether the walk said a
// thought of the same row about another thing of it (the row's once-a-run count), and how large the graze was.
//   node silent-grazes.js <day> <LINE|CROSSING|HIS> <files>
const fs = require('fs'), zlib = require('zlib');
const rd = f => f.endsWith('.gz') ? zlib.gunzipSync(fs.readFileSync(f)).toString() : fs.readFileSync(f, 'utf8');
const [day, mode, ...files] = process.argv.slice(2);
const L = files.flatMap(f => rd(f).split('\n'));
const head = k => new RegExp('^' + k + ' day ' + day + ' seed (\\d+) \\[bare\\] ' + mode + ': (.*)$');
const shows = {}; for (const l of L) { const m = l.match(head('SHOWS')); if (m) shows[m[1]] = m[2]; }
const out = {walks: Object.keys(shows).length, silent: 0, silentWalks: new Set(), flagged: 0, byRow: {}};
for (const l of L) {
  const m = l.match(head('GRAZE')); if (!m || !/\| thought none \|/.test(m[2])) continue;
  const row = m[2].match(/^(\w+) at tile/)[1];
  const pts = +(m[2].match(/([\d.]+) points over the decay/) || [0, 0])[1];
  const landed = +(m[2].match(/([\d.]+) points landed/) || [0, 0])[1];
  const flagged = /flagged yes/.test(m[2]);
  out.silent++; out.silentWalks.add(m[1]); if (flagged) out.flagged++;
  const r = out.byRow[row] = out.byRow[row] || {n: 0, flagged: 0, rowSpokeOfAnother: 0, rowSilentAllWalk: 0, pts: [], landed: []};
  r.n++; if (flagged) r.flagged++;
  if (new RegExp('/' + row + ' ').test(shows[m[1]] + ' ')) r.rowSpokeOfAnother++; else r.rowSilentAllWalk++;
  r.pts.push(pts); r.landed.push(landed);
}
const med = a => { const s = [...a].sort((x, y) => x - y); return s.length ? s[Math.floor(s.length / 2)] : null; };
for (const r of Object.values(out.byRow)) { r.ptsMedian = med(r.pts); r.ptsMax = Math.max(...r.pts); r.landedMedian = med(r.landed); r.landedMax = Math.max(...r.landed); r.over3 = r.pts.filter(x => x > 3).length; r.over10 = r.pts.filter(x => x > 10).length; delete r.pts; delete r.landed; }
out.silentWalks = out.silentWalks.size;
console.log(JSON.stringify(out, null, 1));
