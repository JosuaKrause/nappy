#!/usr/bin/env node
// Reads the ZF lines of tests/probes/tall_otter_follow.gd (she walks straight past a real thing):
// per walk and per group of walks, the caret's projected landing against what then landed, the
// caret's net against the rim's net five seconds on, and which came first, the caret or the red rim.
// usage: node follow.js <raw.txt> [--walks <kind>]
const fs = require('fs');
const args = process.argv.slice(2);
const file = args[0];
const showWalks = args.includes('--walks') ? args[args.indexOf('--walks') + 1] : null;
const walks = new Map();
const ends = new Map();
for (const line of fs.readFileSync(file, 'utf8').split('\n')) {
  if (line.startsWith('ZFEND|')) { const p = line.split('|'); ends.set(p.slice(1, p.length - 2).join('|'), p[p.length - 1] + '@' + p[p.length - 2]); continue; }
  if (!line.startsWith('ZF|')) continue;
  const p = line.split('|');
  const n = p.length;
  const tag = p.slice(1, n - 15).join('|');
  if (!walks.has(tag)) walks.set(tag, []);
  walks.get(tag).push({t: +p[n - 15], rate: +p[n - 14], gross: +p[n - 13], whole: +p[n - 12], net: +p[n - 11], lethal: +p[n - 10],
    bar: +p[n - 9], rim: +p[n - 8], landed: +p[n - 7], gap: +p[n - 6], phase: p[n - 5]});
}
const STEP = 0.05, AHEAD = Math.round(5 / STEP);
const groups = new Map();
const rowsOut = [];
for (const [tag, ticks] of walks) {
  const s = {tag, n: ticks.length, maxNet: 0, maxNetT: 0, maxRim: 0, maxRimT: 0, amber: Infinity, red: Infinity, rim40: Infinity, rim30: Infinity,
    geoN: 0, geoSum: 0, geoAbs: 0, geoMin: 0, geoMinT: 0, geoMax: 0, geoMaxT: 0, crN: 0, crAbs: 0, crSum: 0, end: ends.get(tag) || '-', maxGross: 0, maxWhole: 0, total: 0};
  for (let i = 0; i < ticks.length; i++) {
    const r = ticks[i];
    if (r.net > s.maxNet) { s.maxNet = r.net; s.maxNetT = r.t; }
    if (r.gross > s.maxGross) s.maxGross = r.gross;
    if (r.whole > s.maxWhole) s.maxWhole = r.whole;
    if (r.rim > s.maxRim) { s.maxRim = r.rim; s.maxRimT = r.t; }
    if (r.net >= 40 && r.t < s.amber) s.amber = r.t;
    if (r.lethal && r.t < s.red) s.red = r.t;
    if (r.rim >= 40 && r.t < s.rim40) s.rim40 = r.t;
    if (r.rim >= 30 && r.t < s.rim30) s.rim30 = r.t;
    s.total += r.rate * STEP;
    const q = ticks[i + AHEAD];
    if (!q) continue;
    if (r.whole >= 5 || q.landed >= 5) {
      const e = r.whole - q.landed;
      s.geoN++; s.geoSum += e; s.geoAbs += Math.abs(e);
      if (e < s.geoMin) { s.geoMin = e; s.geoMinT = r.t; }
      if (e > s.geoMax) { s.geoMax = e; s.geoMaxT = r.t; }
    }
    if (r.net >= 5 || q.rim >= 5) { const d = r.net - q.rim; s.crN++; s.crAbs += Math.abs(d); s.crSum += d; }
  }
  rowsOut.push(s);
  const parts = tag.split('|');
  const gk = parts[0] === 'yeller' ? parts.slice(0, 3).join('|') : (parts[0] === 'loosedog' ? parts[0] + '|' + parts[2] : parts.slice(0, parts.length).join('|'));
  for (const g of [parts[0], gk]) {
    if (!groups.has(g)) groups.set(g, []);
    if (g !== parts[0] || true) groups.get(g).push(s);
  }
}
const f = (x, d = 1) => (x === Infinity ? '-' : x.toFixed(d));
console.log('per group of walks: walks; whose rim reaches 30 / 40; of those, with an amber caret before it / a doubled red caret before it / neither; walks with an amber caret whose rim never reaches 30; the projected landing less what landed in the next 5 s (mean signed, mean abs, worst under, worst over); the caret net less the rim net 5 s on (mean signed, mean abs); top caret net; top rim net');
const seen = new Set();
for (const [g, list] of groups) {
  if (seen.has(g)) continue; seen.add(g);
  const n = list.length;
  const r30 = list.filter(s => s.rim30 < Infinity), r40 = list.filter(s => s.rim40 < Infinity);
  const before = (s, lim) => (s.amber < lim ? 'amber' : (s.red < lim ? 'red' : 'none'));
  const c30 = {amber: 0, red: 0, none: 0}, c40 = {amber: 0, red: 0, none: 0};
  for (const s of r30) c30[before(s, s.rim30)]++;
  for (const s of r40) c40[before(s, s.rim40)]++;
  const falseAmber = list.filter(s => s.amber < Infinity && s.rim30 === Infinity).length;
  let gn = 0, gs = 0, ga = 0, gmin = 0, gmax = 0, cn = 0, cs = 0, ca = 0, topNet = 0, topRim = 0;
  for (const s of list) { gn += s.geoN; gs += s.geoSum; ga += s.geoAbs; gmin = Math.min(gmin, s.geoMin); gmax = Math.max(gmax, s.geoMax); cn += s.crN; cs += s.crSum; ca += s.crAbs; topNet = Math.max(topNet, s.maxNet); topRim = Math.max(topRim, s.maxRim); }
  console.log(g.padEnd(26) + ' walks ' + String(n).padStart(3) + ' | rim>=30 ' + r30.length + ' (amber ' + c30.amber + ', red ' + c30.red + ', neither ' + c30.none + ') | rim>=40 ' + r40.length + ' (amber ' + c40.amber + ', red ' + c40.red + ', neither ' + c40.none + ') | amber, rim never 30: ' + falseAmber +
    ' | landing: signed ' + (gn ? (gs / gn).toFixed(1) : '-') + ' abs ' + (gn ? (ga / gn).toFixed(1) : '-') + ' worst ' + gmin.toFixed(1) + ' / +' + gmax.toFixed(1) +
    ' | net-rim: signed ' + (cn ? (cs / cn).toFixed(1) : '-') + ' abs ' + (cn ? (ca / cn).toFixed(1) : '-') + ' | top net ' + topNet.toFixed(1) + ' top rim ' + topRim.toFixed(1));
}
if (showWalks) {
  console.log('\nwalks of ' + showWalks + ': top gross, top whole landing, top net (at), top rim (at), all it landed, first amber, first red, rim 30 at, rim 40 at, landing error worst under (at) and over (at), end');
  for (const s of rowsOut) {
    if (!s.tag.startsWith(showWalks)) continue;
    console.log(s.tag.padEnd(34) + ' gross ' + f(s.maxGross) + ' whole ' + f(s.maxWhole) + ' net ' + f(s.maxNet) + ' (' + f(s.maxNetT) + ') rim ' + f(s.maxRim) + ' (' + f(s.maxRimT) + ') landed ' + f(s.total) + ' | amber ' + f(s.amber) + ' red ' + f(s.red) + ' rim30 ' + f(s.rim30) + ' rim40 ' + f(s.rim40) + ' | under ' + f(s.geoMin) + ' (' + f(s.geoMinT) + ') over +' + f(s.geoMax) + ' (' + f(s.geoMaxT) + ') | ' + s.end);
  }
}
