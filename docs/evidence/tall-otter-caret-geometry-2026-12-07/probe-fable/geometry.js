#!/usr/bin/env node
// Reads the raw lines of tests/probes/curly_puffin_sight.gd with the geometry instrumentation
// (probe-geometry.patch.txt): what moved off the caret's straight line in the five seconds after
// each tick, her or the thing, and what that does to the caret's projected landing.
// usage: node geometry.js <raw.txt>... [--dev <px>] [--err <points>]
const fs = require('fs');
const args = process.argv.slice(2);
const files = [];
let DEV = 48, ERR = 10;
for (let i = 0; i < args.length; i++) {
  if (args[i] === '--dev') DEV = Number(args[++i]);
  else if (args[i] === '--err') ERR = Number(args[++i]);
  else files.push(args[i]);
}
const H = 5.0, TICK = 0.1;
const walks = new Map();
for (const f of files) {
  for (const line of fs.readFileSync(f, 'utf8').split('\n')) {
    if (line.startsWith('ZT|')) {
      const p = line.split('|');
      const w = p[1] + '|' + p[2];
      if (!walks.has(w)) walks.set(w, {ticks: new Map(), things: new Map()});
      walks.get(w).ticks.set(p[3], {t: +p[3], bar: +p[4], sens: +p[13], hx: +p[16], hy: +p[17], vx: +p[18], vy: +p[19]});
    } else if (line.startsWith('ZP|')) {
      const p = line.split('|');
      const w = p[1] + '|' + p[2];
      if (!walks.has(w)) walks.set(w, {ticks: new Map(), things: new Map()});
      const things = walks.get(w).things;
      const id = p[4] + '|' + p[5];
      if (!things.has(id)) things.set(id, new Map());
      things.get(id).set(p[3], {t: +p[3], kind: p[4], rate: +p[6], gross: +p[7], whole: +p[8], net: +p[9],
        landed: +p[13], rim: +p[14], gap: +p[15], x: +p[16], y: +p[17], vx: +p[18], vy: +p[19],
        phase: p[20], live: +p[21], now: +p[22], lethal: +p[23]});
    }
  }
}
const key = (t) => t.toFixed(1);
// How far she is from the straight line the caret projected at t, at the worst of each second to t + 5.
function herDev(walk, t) {
  const a = walk.ticks.get(key(t));
  if (!a) return null;
  let worst = 0;
  for (let s = 1; s <= 5; s++) {
    const b = walk.ticks.get(key(t + s));
    if (!b) return null;
    worst = Math.max(worst, Math.hypot(b.hx - (a.hx + a.vx * s), b.hy - (a.hy + a.vy * s)));
  }
  return worst;
}
function itsDev(rows, r) {
  let worst = 0, seen = false;
  for (let s = 1; s <= 5; s++) {
    const q = rows.get(key(r.t + s));
    if (!q) continue;
    seen = true;
    worst = Math.max(worst, Math.hypot(q.x - (r.x + r.vx * s), q.y - (r.y + r.vy * s)));
  }
  return seen ? worst : null;
}
// What the thing landed on her in (t, t + 5], from its own rate at each tick: a finished thing's
// landed() does not drain, so the ledger is not read.
function landedAfter(walk, rows, t) {
  let sum = 0;
  for (let s = 1; s <= 50; s++) {
    const k = key(t + s * TICK);
    const q = rows.get(k), z = walk.ticks.get(k);
    if (q && z) sum += q.rate * z.sens * TICK;
  }
  return sum;
}
const per = new Map();
const cell = (kind) => { if (!per.has(kind)) per.set(kind, {straight: {n: 0, s: 0, a: 0, under: 0, over: 0, itMoved: 0}, turned: {n: 0, s: 0, a: 0, under: 0, over: 0, itMoved: 0}, things: 0, amber: 0}); return per.get(kind); };
const fullRed = [], ambers = [];
let ghostTicks = 0;
for (const [w, walk] of walks) {
  for (const [id, rows] of walk.things) {
    const kind = id.split('|')[0];
    const c = cell(kind);
    c.things++;
    let firstAmber = Infinity, firstFull = Infinity, topRim = 0, topNet = 0;
    const list = [...rows.values()].sort((a, b) => a.t - b.t);
    for (const r of list) {
      if (r.net >= 40 && r.t < firstAmber) firstAmber = r.t;
      // A rim counts only while the thing still lands or has landed in the last five seconds by its own rate.
      const real = landedAfter(walk, rows, r.t - H);
      if (r.rim >= 5 && real < 0.5) ghostTicks++;
      const rim = real < 0.5 ? 0 : r.rim;
      if (rim > topRim) topRim = rim;
      if (r.net > topNet) topNet = r.net;
      if (rim >= 40 && r.t < firstFull) firstFull = r.t;
    }
    if (firstAmber < Infinity) {
      c.amber++;
      let follows = 0;
      for (const r of list) if (r.t >= firstAmber && r.t <= firstAmber + 6 + 5) { const real = landedAfter(walk, rows, r.t - H); if (real >= 0.5) follows = Math.max(follows, r.rim); }
      let lastAmber = firstAmber;
      for (const r of list) if (r.net >= 40) lastAmber = r.t;
      const dev = herDev(walk, lastAmber);
      ambers.push({w, id, firstAmber, lastAmber, follows, dev, topNet});
    }
    if (firstFull < Infinity) {
      let caret = 'none', best = 0, bestT = 0;
      for (const r of list) if (r.t <= firstFull && r.t >= firstFull - 6) { if (r.net >= 40) caret = 'amber'; else if (r.lethal && caret === 'none') caret = 'red'; if (r.net > best) { best = r.net; bestT = r.t; } }
      // Her worst distance off the line she walked 5 s before the rim went full red.
      const dev = herDev(walk, Math.round((firstFull - H) * 10) / 10);
      const r0 = rows.get(key(firstFull - H));
      fullRed.push({w, id, firstFull, caret, best, bestT, dev, topRim, bar: (walk.ticks.get(key(firstFull - H)) || {}).bar, rateThen: r0 ? r0.rate : 0, wholeThen: r0 ? r0.whole : 0});
    }
    for (const r of list) {
      const dev = herDev(walk, r.t);
      if (dev === null) continue;
      const after = landedAfter(walk, rows, r.t);
      if (r.whole < 5 && after < 5) continue;
      const e = r.whole - after;
      const b = dev <= DEV ? c.straight : c.turned;
      b.n++; b.s += e; b.a += Math.abs(e);
      if (e <= -ERR) b.under++;
      if (e >= ERR) b.over++;
      const id5 = itsDev(rows, r);
      if (Math.abs(e) >= ERR && id5 !== null && id5 > DEV) b.itMoved++;
    }
  }
}
console.log('walks ' + walks.size + '; thing-ticks whose rim reads 5 or more with nothing landed by the thing in the last 5 s (a finished thing whose ledger no longer drains): ' + ghostTicks);
console.log('\nper kind: the projected landing over the next 5 s less what the thing then landed (its rate at her each tick), on ticks where either is 5 or more;');
console.log('"she kept her line": she is never more than ' + DEV + ' px off the straight line the caret projected, at each second to 5 s on; "she turned": she is');
console.log('kind             things amber | she kept her line: ticks  signed  abs  under' + ERR + '  over' + ERR + ' (it left its course) | she turned: ticks  signed  abs  under' + ERR + '  over' + ERR + ' (it left its course)');
for (const kind of [...per.keys()].sort()) {
  const c = per.get(kind);
  if (c.straight.n + c.turned.n === 0) continue;
  const part = (b) => String(b.n).padStart(5) + ' ' + (b.n ? (b.s / b.n).toFixed(1) : '-').padStart(6) + ' ' + (b.n ? (b.a / b.n).toFixed(1) : '-').padStart(5) + ' ' + String(b.under).padStart(5) + ' ' + String(b.over).padStart(5) + ' (' + b.itMoved + ')';
  console.log(kind.padEnd(16) + ' ' + String(c.things).padStart(5) + ' ' + String(c.amber).padStart(5) + ' | ' + part(c.straight) + ' | ' + part(c.turned));
}
console.log('\nrims that reach full red (net 40) while the thing lands: the caret in the 6 s before, the top projected net then, the bar 5 s before, how far she went off the line she walked 5 s before');
for (const r of fullRed) console.log('  ' + r.w + ' ' + r.id.split('|')[0] + ' full red at ' + r.firstFull.toFixed(1) + ' | caret before: ' + r.caret + ' | top net in the 6 s before ' + r.best.toFixed(1) + ' at ' + r.bestT.toFixed(1) + ' | bar 5 s before ' + (r.bar === undefined ? '-' : r.bar.toFixed(1)) + ', its rate then ' + r.rateThen.toFixed(1) + ' | she is ' + (r.dev === null ? '-' : r.dev.toFixed(0)) + ' px off her line of 5 s before');
console.log('\namber carets: the top rim of the thing in the 11 s after its first amber tick, and how far she went off the line she walked at its last amber tick');
for (const a of ambers) console.log('  ' + a.w + ' ' + a.id.split('|')[0] + ' amber ' + a.firstAmber.toFixed(1) + ' to ' + a.lastAmber.toFixed(1) + ' top net ' + a.topNet.toFixed(1) + ' | rim after ' + a.follows.toFixed(1) + ' | she is ' + (a.dev === null ? '-' : a.dev.toFixed(0)) + ' px off her line within 5 s of the last amber tick');
