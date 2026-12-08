// Reads the ZG lines of the caret-geometry decomposition probe (curly_puffin_sight.gd with
// probe-geo.patch.txt) and prints, per row, the mean signed and absolute difference between each
// variant's projected landing over five seconds and what the thing landed in those five seconds,
// on ticks before it is on her (present rate under 0.5 a second) where any figure is 5 or more.
// Usage: node analyze-geo.js day1-raw.txt day5-raw.txt ...
const fs = require('fs');
const V = ['S0', 'Sher', 'Sit', 'SitI', 'Sboth', 'Scur'];
const rows = [];
for (const path of process.argv.slice(2)) {
  for (const l of fs.readFileSync(path, 'utf8').split('\n')) {
    if (!l.startsWith('ZG|')) continue;
    const f = l.split('|');
    rows.push({day: +f[1], seed: +f[2], t: +f[3], kind: f[4], id: f[5], dist: +f[6], rate: +f[7],
      gross: +f[8], S0: +f[9], Sher: +f[10], Sit: +f[11], SitI: +f[12], Sboth: +f[13], Scur: +f[14],
      landed: +f[15], strayed: +f[17], speed: +f[18]});
  }
}
const byKind = {};
for (const r of rows) {
  if (r.rate >= 0.5) continue;
  if (Math.max(...V.map(v => r[v]), r.landed) < 5) continue;
  const k = byKind[r.kind] ??= {n: 0, s: Object.fromEntries(V.map(v => [v, 0])), a: Object.fromEntries(V.map(v => [v, 0]))};
  k.n++;
  for (const v of V) { k.s[v] += r[v] - r.landed; k.a[v] += Math.abs(r[v] - r.landed); }
}
console.log('columns: S0 as built (both straight, its rate held); Sher her real course; Sit its real course; SitI its real course and rate; Sboth both real; Scur both real at the rate it really had (the check against what landed)');
console.log('row               ticks | signed: ' + V.map(v => v.padStart(6)).join(' ') + ' | absolute: ' + V.map(v => v.padStart(6)).join(' '));
for (const [k, o] of Object.entries(byKind).sort((a, b) => b[1].n - a[1].n)) {
  if (o.n < 10) continue;
  console.log(k.padEnd(16) + String(o.n).padStart(7) + ' | signed: ' + V.map(v => (o.s[v] / o.n).toFixed(1).padStart(6)).join(' ') + ' | absolute: ' + V.map(v => (o.a[v] / o.n).toFixed(1).padStart(6)).join(' '));
}
// The stretches where she walked straight: her real course never strayed more than STRAY px from her
// straight line over the five seconds, so her real course is the one the caret assumes and whatever
// is left between S0 and what landed is the thing's own course and rate.
for (const STRAY of [16, 48]) {
  const k2 = {};
  for (const r of rows) {
    if (r.rate >= 0.5 || r.strayed > STRAY) continue;
    if (Math.max(...V.map(v => r[v]), r.landed) < 5) continue;
    const k = k2[r.kind] ??= {n: 0, s: Object.fromEntries(V.map(v => [v, 0])), a: Object.fromEntries(V.map(v => [v, 0]))};
    k.n++;
    for (const v of V) { k.s[v] += r[v] - r.landed; k.a[v] += Math.abs(r[v] - r.landed); }
  }
  console.log('\nshe walked straight (strayed at most ' + STRAY + ' px over the five seconds), same columns');
  for (const [k, o] of Object.entries(k2).sort((a, b) => b[1].n - a[1].n)) {
    if (o.n < 5) continue;
    console.log(k.padEnd(16) + String(o.n).padStart(7) + ' | signed: ' + V.map(v => (o.s[v] / o.n).toFixed(1).padStart(6)).join(' ') + ' | absolute: ' + V.map(v => (o.a[v] / o.n).toFixed(1).padStart(6)).join(' '));
  }
}
// Things that landed 40 or more in some five seconds: the best gain each variant showed in the six
// seconds before the first such window began (gain = projected landing less the present rate x 5).
const things = {};
for (const r of rows) (things[r.day + '|' + r.seed + '|' + r.id] ??= []).push(r);
console.log('\nthings that landed 40 or more in five seconds: top gain in the 6 s before that window, per variant, against what landed');
for (const [key, list] of Object.entries(things)) {
  const red = list.find(r => r.landed >= 40);
  if (!red) continue;
  const before = list.filter(r => r.t >= red.t - 6 && r.t <= red.t);
  const top = v => Math.max(0, ...before.map(r => r[v] - r.rate * 5)).toFixed(1);
  console.log(key.padEnd(28) + ' ' + red.kind.padEnd(16) + ' window from t=' + red.t.toFixed(1) + ' landed ' + red.landed.toFixed(1) + ' | ' + V.map(v => v + ' ' + top(v)).join('  '));
}
