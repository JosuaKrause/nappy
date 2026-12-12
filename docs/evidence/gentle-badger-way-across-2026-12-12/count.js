// Counts the gentle-badger probe's lines (runs/*.txt or *.txt.gz, made by chain.sh with experiments-gentle-badger.patch
// applied; the curly-llama runs read the same way, without PLACED lines).
//   node count.js gate <files>     per walker: the walks on which a leaf blower's noise at the top of its beat is over the
//                                  walking decay on her with no thought of it said before the noise begins, sorted by when
//                                  the noise begins against the dog walker's thought (DOGTHOUGHT): "under" is from the
//                                  thought going up to UNDER seconds after (default 3.0, the time his thought is up).
//                                  Also the same count for every other row, and the whole walk's silent leaf blowers.
//   node count.js placed <files>   what the dawn places, one count per seed: mean per row, and the seeds' totals
//   node count.js sent <files>     the DOGSENTSUMMARY lines
//   node count.js same <files a> -- <files b>   whether the SHOWS, GRAZE and DOGTHOUGHT lines of the walks both hold agree
const fs = require('fs'), zlib = require('zlib');
const read = f => f.endsWith('.gz') ? zlib.gunzipSync(fs.readFileSync(f)).toString('utf8') : fs.readFileSync(f, 'utf8');
const [cmd, ...rest] = process.argv.slice(2);
const UNDER = +(process.env.UNDER || 3.0);
const lines = files => files.flatMap(f => read(f).split('\n'));
const tagOf = l => { const m = l.match(/^(\w+) day (\d) seed (\d+) \[\w+\] (\w+): /); return m ? {kind: m[1], day: +m[2], seed: +m[3], mode: m[4], rest: l.slice(m[0].length)} : null; };
function walks(files) {
  const W = {};
  for (const l of lines(files)) {
    const t = tagOf(l); if (!t) continue;
    const w = W[t.mode + ':' + t.seed] = W[t.mode + ':' + t.seed] || {mode: t.mode, seed: t.seed, grazes: [], dog: null, shows: null, placed: null};
    if (t.kind === 'DOGTHOUGHT') { const d = t.rest.match(/^(\w+) at ([\d.]+)/); if (d) w.dog = {kind: d[1], at: +d[2]}; }
    else if (t.kind === 'SHOWS') w.shows = t.rest;
    else if (t.kind === 'PLACED') w.placed = t.rest;
    else if (t.kind === 'GRAZE') {
      const g = t.rest.match(/^(\w+) at tile \((\d+), (\d+)\) \| on her: over the decay ([\d.]+)\.\.([\d.]+), ([\d.]+) s, peak ([\d.]+) a second with her at tile \((\d+), (\d+)\), ([\d.]+) points over the decay at the top of its beat, ([\d.]+) points landed in all.*?\| thought (.*?) \| rim (.*?) \| flagged (\w+)/);
      if (!g) continue;
      const said = g[12].match(/at ([\d.]+)/);
      w.grazes.push({row: g[1], tile: g[2] + ',' + g[3], from: +g[4], to: +g[5], peak: +g[7], her: g[8] + ',' + g[9], pts: +g[10], landed: +g[11],
        named: said ? (+said[1] <= +g[4] ? 'before' : 'after') : 'none', flagged: g[14] === 'yes'});
    }
  }
  return W;
}
if (cmd === 'gate') {
  const W = walks(rest), out = {};
  for (const w of Object.values(W)) {
    if (w.shows === null) continue;
    const o = out[w.mode] = out[w.mode] || {walks: 0, noDogThought: 0, leafBlowerUnder: {walks: [], over10: [], flagged: [], points: {}}, otherRowsUnder: {}, leafBlowerSilentWholeWalk: {grazes: 0, walks: new Set(), over10: 0, before: 0, under: 0, after: 0}, anyRowSilentWholeWalk: {}};
    o.walks++;
    if (!w.dog) o.noDogThought++;
    for (const g of w.grazes) {
      if (g.named === 'before') continue;
      const dt = w.dog ? g.from - w.dog.at : null;
      const under = dt !== null && dt >= -1e-6 && dt <= UNDER + 1e-6;
      const a = o.anyRowSilentWholeWalk[g.row] = o.anyRowSilentWholeWalk[g.row] || {grazes: 0, over10: 0, over3: 0};
      a.grazes++; if (g.pts > 10) a.over10++; if (g.pts > 3.2) a.over3++;
      if (g.row === 'leaf_blower') {
        const s = o.leafBlowerSilentWholeWalk; s.grazes++; s.walks.add(w.seed); if (g.pts > 10) s.over10++;
        if (dt !== null && dt < 0) s.before++; else if (under) s.under++; else s.after++;
        if (under) { const u = o.leafBlowerUnder; if (!u.walks.includes(w.seed)) u.walks.push(w.seed); if (g.pts > 10) u.over10.push(w.seed); if (g.flagged) u.flagged.push(w.seed); u.points[g.pts] = (u.points[g.pts] || 0) + 1; }
      } else if (under && g.row !== 'dog_walker') {
        const r = o.otherRowsUnder[g.row] = o.otherRowsUnder[g.row] || {walks: 0, over10: 0, max: 0};
        r.walks++; if (g.pts > 10) r.over10++; r.max = Math.max(r.max, g.pts);
      }
    }
  }
  for (const o of Object.values(out)) { const u = o.leafBlowerUnder; u.n = u.walks.length; u.nOver10 = u.over10.length; u.nFlagged = u.flagged.length; u.walks = u.walks.sort((a, b) => a - b).join(','); u.over10 = u.over10.join(','); u.flagged = u.flagged.join(','); o.leafBlowerSilentWholeWalk.walks = o.leafBlowerSilentWholeWalk.walks.size; }
  console.log(JSON.stringify(out, null, 1));
} else if (cmd === 'placed') {
  const W = walks(rest), bySeed = {};
  for (const w of Object.values(W)) if (w.placed) bySeed[w.seed] = w.placed;
  const rows = {dawn: {}, later: {}}; let n = 0, dawn = 0, later = 0;
  for (const p of Object.values(bySeed)) {
    const m = p.match(/^dawn (\d+): (.*) \| later (\d+): (.*)$/); if (!m) continue;
    n++; dawn += +m[1]; later += +m[3];
    for (const [k, s] of [['dawn', m[2]], ['later', m[4]]]) for (const x of s.split(', ')) { const r = x.match(/^(\w+) (\d+)$/); if (r) rows[k][r[1]] = (rows[k][r[1]] || 0) + +r[2]; }
  }
  const mean = o => Object.fromEntries(Object.entries(o).sort().map(([k, v]) => [k, +(v / n).toFixed(3)]));
  console.log(JSON.stringify({seeds: n, dawnMean: +(dawn / n).toFixed(2), laterMean: +(later / n).toFixed(2), dawnTotals: Object.fromEntries(Object.entries(rows.dawn).sort()), dawnRowsMean: mean(rows.dawn), laterRowsMean: mean(rows.later)}, null, 1));
} else if (cmd === 'sent') {
  for (const l of lines(rest)) if (/^DOGSENTSUMMARY/.test(l)) console.log(l);
} else if (cmd === 'same') {
  const cut = rest.indexOf('--');
  const key = files => { const o = {}; for (const l of lines(files)) { const t = tagOf(l); if (t && ['SHOWS', 'GRAZE', 'DOGTHOUGHT'].includes(t.kind)) (o[t.mode + ':' + t.seed] = o[t.mode + ':' + t.seed] || []).push(t.kind + ' ' + t.rest); } return o; };
  const a = key(rest.slice(0, cut)), b = key(rest.slice(cut + 1));
  let same = 0; const differ = [];
  for (const k of Object.keys(b)) { if (!(k in a)) continue; if (a[k].join('\n') === b[k].join('\n')) same++; else differ.push(k); }
  console.log(JSON.stringify({compared: same + differ.length, same, differ: differ.length, which: differ.slice(0, 60)}));
}
