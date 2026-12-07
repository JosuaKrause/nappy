#!/usr/bin/env node
// Reads the ZT/ZP lines the temporary probe edit prints (probe-instrumentation.patch.txt) and
// compares each caret rule's projected net with what the same thing's rim reads five seconds on.
// usage: node analyze.js <raw.txt> [--things N]   (N: list things whose top figure is at least N, default 15)
const fs = require('fs');
const path = process.argv[2];
const ti = process.argv.indexOf('--things');
const listAt = ti > 0 ? Number(process.argv[ti + 1]) : 15;
const AMBER = 40;
const ticks = new Map();   // walk -> Map(t10 -> tick)
const things = new Map();  // walk|id -> {kind, rows: Map(t10 -> row)}
let mism = 0;
for (const line of fs.readFileSync(path, 'utf8').split('\n')) {
  if (line.startsWith('ZT|')) {
    const f = line.split('|');
    const walk = f[1] + '|' + f[2];
    const t = Math.round(Number(f[3]) * 10);
    if (!ticks.has(walk)) ticks.set(walk, new Map());
    ticks.get(walk).set(t, {bar: +f[4], incoming: +f[5], present: +f[6], sumG: +f[7], L: +f[8], T: +f[9], decwin: +f[10], totland: +f[11], decay: +f[12], sens: +f[13]});
    mism += Number(f[14]);
  } else if (line.startsWith('ZP|')) {
    const f = line.split('|');
    const walk = f[1] + '|' + f[2];
    const t = Math.round(Number(f[3]) * 10);
    const key = walk + '|' + f[5];
    if (!things.has(key)) things.set(key, {walk, kind: f[4], rows: new Map()});
    things.get(key).rows.set(t, {rate: +f[6], G: +f[7], F: +f[8], A: +f[9], C: +f[10], C2: +f[11], B: +f[12], landed: +f[13], halo: +f[14], gap: +f[15]});
  }
}
const RULES = ['A', 'C', 'C2', 'B'];
const haloAt = (th, t) => (th.rows.get(t) || {halo: 0}).halo;
const out = [];
out.push('projection mismatches against the as-built gross: ' + mism);
// per thing
const agg = {};
for (const r of RULES) agg[r] = {things: 0, ticks: 0, right: 0, notYet: {n: 0, err: 0, signed: 0}, onHer: {n: 0, err: 0, signed: 0}};
let fullRed = 0; const unwarned = {A: 0, C: 0, C2: 0, B: 0};
const list = [];
for (const [key, th] of things) {
  const ts = [...th.rows.keys()].sort((a, b) => a - b);
  const top = {A: 0, C: 0, C2: 0, B: 0, halo: 0, G: 0, F: 0};
  const up = {A: 0, C: 0, C2: 0, B: 0};
  const first = {A: -1, C: -1, C2: -1, B: -1};
  let firstRed = -1, barAtTopC = 0, haloAfterTopC = 0, tTopC = 0;
  const wt = ticks.get(th.walk);
  for (const t of ts) {
    const r = th.rows.get(t);
    const truth = haloAt(th, t + 50);
    for (const k of RULES) {
      if (r[k] > top[k]) { top[k] = r[k]; if (k === 'C') { barAtTopC = wt.get(t).bar; haloAfterTopC = truth; tTopC = t; } }
      if (r[k] >= AMBER) { up[k]++; if (first[k] < 0) first[k] = t; }
      if (Math.max(r.A, r.C, r.B, truth) >= 5) {
        const bucket = r.rate < 0.5 ? agg[k].notYet : agg[k].onHer;
        bucket.n++; bucket.err += Math.abs(r[k] - truth); bucket.signed += r[k] - truth;
      }
    }
    top.halo = Math.max(top.halo, r.halo); top.G = Math.max(top.G, r.G); top.F = Math.max(top.F, r.F);
    if (r.halo >= AMBER && firstRed < 0) firstRed = t;
  }
  // was the full red within 6 s after a caret tick?
  let maxHaloAfter = {};
  for (const k of RULES) {
    if (first[k] >= 0) {
      agg[k].things++; agg[k].ticks += up[k];
      let m = 0;
      for (const t of ts) if (t > first[k] && t <= first[k] + 60 + up[k]) m = Math.max(m, th.rows.get(t).halo);
      maxHaloAfter[k] = m;
      if (m >= AMBER * 0.75) agg[k].right++;
    }
  }
  if (firstRed >= 0) {
    fullRed++;
    for (const k of RULES) {
      let warned = false;
      for (const t of ts) if (t <= firstRed && t >= firstRed - 60 && th.rows.get(t)[k] >= AMBER) warned = true;
      if (!warned) unwarned[k]++;
    }
  }
  if (Math.max(top.A, top.C, top.B, top.halo) >= listAt)
    list.push({key, kind: th.kind, top, up, first, firstRed, barAtTopC, haloAfterTopC, tTopC, maxHaloAfter});
}
out.push('');
out.push('things (walk|id) listed when a top figure is at least ' + listAt + ': top projected net as built (A), stepped decay shared over all that lands (C), stepped decay shared over the gains only (C2), the projected rim (B); top rim net; seconds each caret is up');
for (const e of list.sort((a, b) => a.key < b.key ? -1 : 1)) {
  out.push([e.key.padEnd(34), e.kind.padEnd(16),
    'gross ' + e.top.G.toFixed(1).padStart(5), 'A ' + e.top.A.toFixed(1).padStart(5), 'C ' + e.top.C.toFixed(1).padStart(5), 'C2 ' + e.top.C2.toFixed(1).padStart(5), 'B ' + e.top.B.toFixed(1).padStart(5),
    'rim ' + e.top.halo.toFixed(1).padStart(5), 'full red at ' + (e.firstRed < 0 ? '  -  ' : (e.firstRed / 10).toFixed(1).padStart(5)),
    'up s A ' + (e.up.A / 10).toFixed(1) + ' C ' + (e.up.C / 10).toFixed(1) + ' C2 ' + (e.up.C2 / 10).toFixed(1) + ' B ' + (e.up.B / 10).toFixed(1),
    'first A ' + (e.first.A < 0 ? '-' : (e.first.A / 10).toFixed(1)) + ' C ' + (e.first.C < 0 ? '-' : (e.first.C / 10).toFixed(1)) + ' B ' + (e.first.B < 0 ? '-' : (e.first.B / 10).toFixed(1)),
    'top C at t=' + (e.tTopC / 10).toFixed(1) + ' bar ' + e.barAtTopC.toFixed(1) + ', rim 5 s on ' + e.haloAfterTopC.toFixed(1)].join(' | '));
}
out.push('');
out.push('per rule: things that raise an amber caret, seconds up, things whose rim then reads 30 or more within 6 s of it; mean absolute and signed difference to the rim 5 s on (ticks where any figure is 5 or more), for a thing not yet on her (rate under 0.5/s) and one on her');
for (const k of RULES) {
  const a = agg[k];
  out.push(k.padEnd(3) + ' things ' + a.things + ', seconds ' + (a.ticks / 10).toFixed(1) + ', rim follows ' + a.right +
    ' | not yet on her: n ' + a.notYet.n + ' abs ' + (a.notYet.err / Math.max(1, a.notYet.n)).toFixed(1) + ' signed ' + (a.notYet.signed / Math.max(1, a.notYet.n)).toFixed(1) +
    ' | on her: n ' + a.onHer.n + ' abs ' + (a.onHer.err / Math.max(1, a.onHer.n)).toFixed(1) + ' signed ' + (a.onHer.signed / Math.max(1, a.onHer.n)).toFixed(1));
}
out.push('things whose rim reaches full red (net 40): ' + fullRed + '; of them with no amber caret in the 6 s before: A ' + unwarned.A + ', C ' + unwarned.C + ', C2 ' + unwarned.C2 + ', B ' + unwarned.B);
// the bar: projected rise (L - T) against the real rise 5 s on, and the as-built sum of carets
let n = 0, eStep = 0, eNom = 0, calm = 0, calmStep = 0, calmNom = 0;
for (const [walk, wt] of ticks) for (const [t, k] of wt) {
  const later = wt.get(t + 50); if (!later) continue;
  const rise = later.bar - k.bar;
  const stepped = k.L - k.T, nominal = k.L - k.decay * 5;
  if (k.L < 1 && Math.abs(rise) < 1) continue;
  n++; eStep += Math.abs(stepped - rise); eNom += Math.abs(Math.max(nominal, -k.bar) - rise);
  if (k.bar < 30) { calm++; calmStep += Math.abs(stepped - rise); calmNom += Math.abs(Math.max(nominal, -k.bar) - rise); }
}
out.push('the bar 5 s on against the projection (ticks where something lands or the bar moves): n ' + n + ', mean abs error stepped ' + (eStep / Math.max(1, n)).toFixed(1) + ', nominal decay ' + (eNom / Math.max(1, n)).toFixed(1) + '; with the bar under 30: n ' + calm + ', stepped ' + (calmStep / Math.max(1, calm)).toFixed(1) + ', nominal ' + (calmNom / Math.max(1, calm)).toFixed(1));
console.log(out.join('\n'));

// where the rules differ at the amber line, tick by tick
{
  const sec = {calm: {AnotC: 0, CnotA: 0, C2notA: 0, CnotC2: 0, BnotC: 0, both: 0}, loaded: {AnotC: 0, CnotA: 0, C2notA: 0, CnotC2: 0, BnotC: 0, both: 0}};
  let offFloor = 0, offFloorDiffer = 0;
  const earlier = [];
  const byKind = {};
  for (const [key, th] of things) {
    const wt = ticks.get(th.walk);
    let fA = -1, fC = -1, fC2 = -1;
    for (const t of [...th.rows.keys()].sort((a, b) => a - b)) {
      const r = th.rows.get(t), k = wt.get(t);
      const b = k.bar < 30 ? sec.calm : sec.loaded;
      if (r.A >= AMBER && r.C >= AMBER) b.both++;
      if (r.A >= AMBER && r.C < AMBER) b.AnotC++;
      if (r.C >= AMBER && r.A < AMBER) b.CnotA++;
      if (r.C2 >= AMBER && r.A < AMBER) b.C2notA++;
      if (r.C >= AMBER && r.C2 < AMBER) b.CnotC2++;
      if (r.B >= AMBER && r.C < AMBER) b.BnotC++;
      if (r.A >= AMBER && fA < 0) fA = t;
      if (r.C >= AMBER && fC < 0) fC = t;
      if (r.C2 >= AMBER && fC2 < 0) fC2 = t;
      if (k.T >= k.decay * 5 - 0.005) { offFloor++; if (Math.abs(r.C2 - r.A) > 0.05) offFloorDiffer++; }
      const truth = haloAt(th, t + 50);
      if (r.rate < 0.5 && Math.max(r.A, r.C, truth) >= 5) {
        const q = byKind[th.kind] || (byKind[th.kind] = {n: 0, a: 0, c: 0, aa: 0, ca: 0});
        q.n++; q.a += r.A - truth; q.c += r.C - truth; q.aa += Math.abs(r.A - truth); q.ca += Math.abs(r.C - truth);
      }
    }
    if (fA >= 0 || fC >= 0 || fC2 >= 0) earlier.push(th.kind + ' ' + key.split('|').slice(0, 2).join('/') + ': first amber as built ' + (fA < 0 ? 'never' : (fA / 10).toFixed(1)) + ', stepped (C) ' + (fC < 0 ? 'never' : (fC / 10).toFixed(1)) + ', stepped over the gains only (C2) ' + (fC2 < 0 ? 'never' : (fC2 / 10).toFixed(1)));
  }
  console.log('');
  console.log('seconds a caret is up, by the bar at that tick (under 30, or 30 and more):');
  for (const name of ['calm', 'loaded']) { const b = sec[name]; console.log('  bar ' + (name === 'calm' ? 'under 30' : '30 or more') + ': both A and C ' + (b.both / 10).toFixed(1) + ', C only ' + (b.CnotA / 10).toFixed(1) + ', A only ' + (b.AnotC / 10).toFixed(1) + ', C2 but not A ' + (b.C2notA / 10).toFixed(1) + ', C but not C2 ' + (b.CnotC2 / 10).toFixed(1) + ', B but not C ' + (b.BnotC / 10).toFixed(1)); }
  console.log('thing-ticks where the projected bar never touches its floor: ' + offFloor + '; of them C2 differs from as built: ' + offFloorDiffer);
  console.log('first amber tick per thing:');
  for (const e of earlier.sort()) console.log('  ' + e);
  console.log('per kind, not yet on her: ticks, signed and absolute difference to the rim 5 s on, as built and stepped (C)');
  for (const kind of Object.keys(byKind).sort()) { const q = byKind[kind]; console.log('  ' + kind.padEnd(16) + ' n ' + String(q.n).padStart(5) + ' | as built signed ' + (q.a / q.n).toFixed(1).padStart(6) + ' abs ' + (q.aa / q.n).toFixed(1).padStart(5) + ' | stepped signed ' + (q.c / q.n).toFixed(1).padStart(6) + ' abs ' + (q.ca / q.n).toFixed(1).padStart(5)); }
}
