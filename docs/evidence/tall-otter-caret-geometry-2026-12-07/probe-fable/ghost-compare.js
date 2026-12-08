
const fs = require('fs');
function load(files) {
  const m = new Map(); const sens = new Map();
  for (const f of files) for (const l of fs.readFileSync(f, 'utf8').split('\n')) {
    if (l.startsWith('ZT|')) { const p = l.split('|'); sens.set(p[1]+'|'+p[2]+'|'+p[3], +p[13]); continue; }
    if (!l.startsWith('ZP|')) continue;
    const p = l.split('|');
    const r = {day: +p[1], seed: p[2], t: +p[3], kind: p[4], id: p[5], rate: +p[6], gross: +p[7], whole: +p[8], net: +p[9], landed: +p[13], rim: +p[14], gap: +p[15], x: p[16], y: p[17]};
    const k = p[1]+'|'+p[2]+'|'+p[4]+'|'+p[5];
    if (!m.has(k)) m.set(k, []);
    m.get(k).push(r);
  }
  return m;
}
// usage: node ghost-compare.js <kept raw>... -- <retired raw>...   (the tutorial probe's ZP and ZT lines)
const argv = process.argv.slice(2);
const cut = argv.indexOf('--');
if (cut < 1 || cut === argv.length - 1) { console.error('usage: node ghost-compare.js <kept raw>... -- <retired raw>...'); process.exit(2); }
const not = load(argv.slice(0, cut));
const ret = load(argv.slice(cut + 1));
function stats(m, name) {
  const perDay = {};
  for (const [k, list] of m) {
    list.sort((a, b) => a.t - b.t);
    const d = list[0].day;
    const o = perDay[d] ??= {amberTicks: 0, amberThings: 0, rim40Ticks: 0, rim40Ghost: 0, rim20Ticks: 0, rim20Ghost: 0, rim5Ticks: 0, rim5Ghost: 0, fullThings: 0, fullGhostOnly: 0, kinds40: {}};
    let amber = false, full = false, fullReal = false;
    for (let i = 0; i < list.length; i++) {
      const r = list[i];
      // ghost: its own rate was zero at every printed tick of the last 5 s
      let landedRecently = false;
      for (let j = i; j >= 0 && list[j].t > r.t - 5.05; j--) if (list[j].rate > 0.01) { landedRecently = true; break; }
      const ghost = !landedRecently;
      if (r.net >= 40) { o.amberTicks++; amber = true; }
      if (r.rim >= 5) { o.rim5Ticks++; if (ghost) o.rim5Ghost++; }
      if (r.rim >= 20) { o.rim20Ticks++; if (ghost) o.rim20Ghost++; }
      if (r.rim >= 40) { o.rim40Ticks++; if (ghost) o.rim40Ghost++; else fullReal = true; full = true; o.kinds40[r.kind + (ghost ? '(ghost)' : '')] = (o.kinds40[r.kind + (ghost ? '(ghost)' : '')] || 0) + 1; }
    }
    if (amber) o.amberThings++;
    if (full) o.fullThings++;
    if (full && !fullReal) o.fullGhostOnly++;
  }
  console.log(name); for (const d of Object.keys(perDay)) console.log('  day ' + d + ' ' + JSON.stringify(perDay[d]));
}
stats(not, 'NOT RETIRED'); stats(ret, 'RETIRED');
// matched real ticks: same day, seed, t, kind, place
const idx = new Map();
for (const [k, list] of ret) for (const r of list) idx.set(r.day+'|'+r.seed+'|'+r.t.toFixed(1)+'|'+r.kind+'|'+r.x+'|'+r.y, r);
const per = {};
for (const [k, list] of not) for (const r of list) {
  if (r.rate <= 0.01) continue;
  const q = idx.get(r.day+'|'+r.seed+'|'+r.t.toFixed(1)+'|'+r.kind+'|'+r.x+'|'+r.y);
  const o = per[r.day] ??= {matched: 0, unmatched: 0, rimDiffSum: 0, rimDiffMax: 0, changed1: 0, netDiffMax: 0, cross20: 0, cross40: 0, worst: ''};
  if (!q) { o.unmatched++; continue; }
  o.matched++;
  const d = r.rim - q.rim;
  o.rimDiffSum += d; if (Math.abs(d) >= 1) o.changed1++;
  if (Math.abs(d) > Math.abs(o.rimDiffMax)) { o.rimDiffMax = d; o.worst = r.seed + ' ' + r.kind + ' t=' + r.t + ' rim ' + r.rim + ' vs ' + q.rim; }
  o.netDiffMax = Math.max(o.netDiffMax, Math.abs(r.net - q.net));
  if ((r.rim >= 20) !== (q.rim >= 20)) o.cross20++;
  if ((r.rim >= 40) !== (q.rim >= 40)) o.cross40++;
}
console.log('MATCHED ticks where the thing lands (not retired minus retired)');
for (const d of Object.keys(per)) { const o = per[d]; console.log('  day ' + d + ' matched ' + o.matched + ' unmatched ' + o.unmatched + ' mean rim diff ' + (o.rimDiffSum / Math.max(1, o.matched)).toFixed(2) + ' ticks differing by 1+ ' + o.changed1 + ' worst ' + o.rimDiffMax.toFixed(1) + ' (' + o.worst + ') crosses 20: ' + o.cross20 + ' crosses 40: ' + o.cross40 + ' max caret net diff ' + o.netDiffMax.toFixed(2)); }
