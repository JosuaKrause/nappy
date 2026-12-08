#!/usr/bin/env node
// Reads the GT lines of probe-fable/gentle_tapir_officer.gd: per walk of the policeman a patrol car lets out,
// when he stops her, when his rim reaches 30 and 40, the caret as built, and what each candidate rule reads
// before the stop. usage: node analyze.js <raw.txt>
const fs = require('fs');
const walks = new Map();
for (const l of fs.readFileSync(process.argv[2], 'utf8').split('\n')) {
  if (!l.startsWith('GT|')) continue;
  const p = l.split('|'); const n = p.length;
  const tag = p.slice(1, n - 14).join('|');
  const r = {t: +p[n-14], phase: p[n-13], gap: +p[n-12], rate: +p[n-11], bar: +p[n-10], rim: +p[n-9], built: +p[n-8],
    ca: p[n-7], ci: p[n-6], netA: +p[n-5], netI: +p[n-4], cutA: +p[n-3], caret: +p[n-2], b: +p[n-1]};
  if (!walks.has(tag)) walks.set(tag, []);
  walks.get(tag).push(r);
}
const f = x => (x === undefined || !isFinite(x) ? '-' : x.toFixed(2));
const mx = (a, k) => a.length ? Math.max(...a.map(r => r[k])) : undefined;
const span = a => a.length ? f(a[0].t) + '..' + f(a[a.length - 1].t) : '-';
console.log('walk | stops her | he turns away | rim 30 | rim 40 | top rim | as built: amber ticks (span), top net | before the stop, ticks in all | A: his course, her held fixed | I: the two straight lines (first, lead before the stop) | B: the gap closing as now (span, ticks) | the stop spliced into the series, netted as built: top net under A, ticks at 40 or more | horizon cut at the stop: top net');
for (const [tag, ticks] of walks) {
  const stop = ticks.find(r => r.phase.includes('s'));
  const stopT = stop ? stop.t : Infinity;
  const away = ticks.find(r => r.phase.includes('o'));
  const before = ticks.filter(r => r.t < stopT && !r.phase.includes('o'));
  const a = before.filter(r => r.ca !== '-'), i = before.filter(r => r.ci !== '-'), b = before.filter(r => r.b === 1);
  const amber = ticks.filter(r => r.caret === 1);
  const rim30 = ticks.find(r => r.rim >= 30), rim40 = ticks.find(r => r.rim >= 40);
  console.log([tag, f(stopT), f(away && away.t), f(rim30 && rim30.t), f(rim40 && rim40.t), f(mx(ticks, 'rim')),
    amber.length + ' (' + span(amber) + '), ' + f(mx(ticks, 'built')), before.length,
    a.length + ' (' + span(a) + ')', i.length + ' (' + f(i[0] && i[0].t) + ', ' + (i[0] ? f(stopT - i[0].t) : '-') + ')',
    b.length + ' (' + span(b) + ')', f(mx(a, 'netA')) + ', ' + a.filter(r => r.netA >= 40).length, f(mx(a, 'cutA'))].join(' | '));
}
