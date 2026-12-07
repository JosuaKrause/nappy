#!/usr/bin/env node
// Critique checks over the probe-fable raw files: things already on her, what the whole-landing rule (B)
// adds over the pick (C), and what a standing mother would mark under B.
// usage: node critique-check.js day5-raw.txt day8-raw.txt day11-raw.txt day1-raw.txt
const fs = require('fs');
const things = new Map(), ticks = new Map();
for (const path of process.argv.slice(2)) for (const line of fs.readFileSync(path, 'utf8').split('\n')) {
  const f = line.split('|');
  if (f[0] === 'ZT') { const w = f[1] + '|' + f[2]; if (!ticks.has(w)) ticks.set(w, new Map()); ticks.get(w).set(Math.round(+f[3] * 10), {bar: +f[4], decay: +f[12]}); }
  if (f[0] === 'ZP') { const key = f[1] + '|' + f[2] + '|' + f[5]; if (!things.has(key)) things.set(key, {walk: f[1] + '|' + f[2], kind: f[4], rows: new Map()});
    things.get(key).rows.set(Math.round(+f[3] * 10), {rate: +f[6], G: +f[7], F: +f[8], A: +f[9], C: +f[10], C2: +f[11], B: +f[12], landed: +f[13], halo: +f[14], gap: +f[15]}); }
}
const onHer = {}, redTicks = {n: 0, A: 0, C: 0, B: 0}, redThings = {n: 0, A: 0, C: 0, B: 0};
const bOnly = [], still = {};
for (const [key, th] of things) {
  const ts = [...th.rows.keys()].sort((a, b) => a - b);
  let firstRed = -1, any = {A: false, C: false, B: false};
  for (const t of ts) {
    const r = th.rows.get(t), later = (th.rows.get(t + 50) || {halo: 0}).halo;
    if (r.rate >= 0.5) { const q = onHer[th.kind] || (onHer[th.kind] = {n: 0, rim: 0, A: 0, C: 0, B: 0}); q.n++; q.rim += later; q.A += r.A; q.C += r.C; q.B += r.B; }
    if (r.halo >= 40) { redTicks.n++; for (const k of ['A', 'C', 'B']) if (r[k] >= 40) redTicks[k]++; if (firstRed < 0) firstRed = t; }
    if (r.B >= 40 && r.C < 40) bOnly.push(key + ' ' + th.kind + ' t=' + (t / 10).toFixed(1) + ' bar ' + ticks.get(th.walk).get(t).bar.toFixed(0) + ' rate ' + r.rate.toFixed(1) + ' gain ' + r.G.toFixed(1) + ' whole ' + r.F.toFixed(1) + ' C ' + r.C.toFixed(1) + ' B ' + r.B.toFixed(1) + ' rim now ' + r.halo.toFixed(1) + ' rim 5 s on ' + later.toFixed(1));
    const s = still[th.kind] || (still[th.kind] = {max: 0, sec8: 0, things: new Set()});
    s.max = Math.max(s.max, r.rate); if (r.rate >= 8) { s.sec8++; s.things.add(key); }
  }
  if (firstRed >= 0) { redThings.n++; for (const k of ['A', 'C', 'B']) { let w = false; for (const t of ts) if (t >= firstRed - 60 && th.rows.get(t)[k] >= 40) w = true; if (w) redThings[k]++; } }
}
console.log('things already on her (present rate 0.5/s or more): ticks, mean rim 5 s on, mean projected net as built / pick (C) / whole landing (B)');
for (const k of Object.keys(onHer).sort()) { const q = onHer[k]; if (q.n < 10) continue; console.log('  ' + k.padEnd(16) + ' n ' + String(q.n).padStart(4) + ' rim ' + (q.rim / q.n).toFixed(1).padStart(5) + ' | A ' + (q.A / q.n).toFixed(1).padStart(5) + ' C ' + (q.C / q.n).toFixed(1).padStart(5) + ' B ' + (q.B / q.n).toFixed(1).padStart(5)); }
console.log('thing-ticks with the rim at full red (net 40): ' + redTicks.n + '; with an amber caret on the same tick: A ' + redTicks.A + ', C ' + redTicks.C + ', B ' + redTicks.B);
console.log('things that reach full red: ' + redThings.n + '; with an amber caret at any tick from 6 s before the first full red on: A ' + redThings.A + ', C ' + redThings.C + ', B ' + redThings.B);
console.log('ticks amber under the whole landing (B) and not under the pick (C): ' + bOnly.length);
for (const l of bOnly) console.log('  ' + l);
console.log('a standing mother (idle decay 0) beside a still thing projects 5 x its rate under B: kinds whose rate at her reached 8/s while she walked by, top rate, seconds at 8/s or more, things');
for (const k of Object.keys(still).sort()) { const s = still[k]; if (s.max >= 8) console.log('  ' + k.padEnd(16) + ' top ' + s.max.toFixed(1).padStart(5) + '/s, ' + (s.sec8 / 10).toFixed(1).padStart(5) + ' s, ' + s.things.size + ' things'); }
