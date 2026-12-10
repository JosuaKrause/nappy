#!/usr/bin/env node
// Reads the GP lines of probe-fable/gentle_tapir_peak.gd: per walk and starting bar, when he stops her, the
// bar's rise over his stop, his rim's top, the pure-pursuit catch time against the real one, and the Opus
// plan's caret (peak of the running net, his stop written in) before the stop: as the prototype sums it and
// as the plan's text states it. usage: node analyze-peak.js <raw.txt>
const fs = require('fs');
const walks = new Map();
for (const l of fs.readFileSync(process.argv[2], 'utf8').split('\n')) {
  if (!l.startsWith('GP|')) continue;
  const p = l.split('|'); const n = p.length;
  const tag = p.slice(1, n - 10).join('|');
  const r = {t: +p[n-10], phase: p[n-9], rate: +p[n-8], bar: +p[n-7], rim: +p[n-6], landed: +p[n-5], caught: p[n-4] === '-' ? Infinity : +p[n-4], all: +p[n-3], above: +p[n-2], shared: +p[n-1]};
  if (!walks.has(tag)) walks.set(tag, []);
  walks.get(tag).push(r);
}
const f = (x, d = 2) => (x === undefined || !isFinite(x) ? '-' : x.toFixed(d));
console.log('walk | stops her | bar before the stop, at its top, rise | top rim (rim 30 at, rim 40 at) | pure-pursuit catch time said at 0.05 s and when the hand is down, real | peak, everything that arrives: top, first at 40, ticks at 40 / ticks before the stop | peak, above what lands now, the whole decay against it: top, first at 40, ticks ');
// The raw lines carry an eleventh figure (the decay shared by gain over arrival) that is not read here: it is
// unsound where his arrival at a sample is near nothing.
for (const [tag, ticks] of walks) {
  const stop = ticks.find(r => r.phase.includes('s'));
  const stopT = stop ? stop.t : Infinity;
  const before = ticks.filter(r => r.t < stopT && !r.phase.includes('o'));
  const barBefore = before.length ? before[before.length - 1].bar : NaN;
  const barTop = Math.max(...ticks.map(r => r.bar));
  const rimTop = Math.max(...ticks.map(r => r.rim));
  const r30 = ticks.find(r => r.rim >= 30), r40 = ticks.find(r => r.rim >= 40);
  const handDown = before.find(r => r.phase === 'L');
  const a = before.filter(r => r.all >= 40), b = before.filter(r => r.above >= 40), c = before.filter(r => r.shared >= 40);
  console.log([tag, f(stopT), f(barBefore, 1) + ', ' + f(barTop, 1) + ', +' + f(barTop - barBefore, 1),
    f(rimTop, 1) + ' (' + f(r30 && r30.t) + ', ' + f(r40 && r40.t) + ')',
    f(before[0].t + before[0].caught) + ' and ' + f(handDown && handDown.t + handDown.caught) + ', ' + f(stopT),
    f(Math.max(...before.map(r => r.all)), 1) + ', ' + f(a[0] && a[0].t) + ', ' + a.length + '/' + before.length,
    f(Math.max(...before.map(r => r.above)), 1) + ', ' + f(b[0] && b[0].t) + ', ' + b.length].join(' | '));
}
