#!/usr/bin/env node
// thoughts.js <WALKER> <run files...>   (plain or .gz)
// Which thoughts one walker's day-1 walks say, read from the probe's SHOWS lines
// ("kind/case/row from..to | ..."): the market stall's (said; shown 3.8 s or more; under 2 s),
// the dog walker's by case, the man shouting's by whether it goes up after 12 s (the lesson's own
// man is met after that) or before (a stray one), the leaf blower's by case, "not that way",
// and the way-to-park thought under 2 s. Counts are walks.
const fs = require('fs');
const zlib = require('zlib');
const [walker, ...files] = process.argv.slice(2);
if (!walker || files.length === 0 || walker.startsWith('-')) {
  console.error('usage: thoughts.js <LINE|CROSSING|HIS> <run files...>');
  process.exit(2);
}
const showsRe = /^SHOWS day \d+ seed (\d+) \[bare\] (\w+): (.*)$/;
const out = {walker, walks: 0, stall: {said: 0, long: 0, short: 0}, dogWalker: {}, yeller: {after12: 0, before12: 0, cases: {}},
  leafBlower: {walks: 0, cases: {}}, notThatWay: {walks: 0, seeds: []}, wayToPark: {said: 0, under2: 0}, kinds: {}};
for (const f of files) {
  const raw = fs.readFileSync(f);
  const text = (f.endsWith('.gz') ? zlib.gunzipSync(raw) : raw).toString('utf8');
  for (const line of text.split('\n')) {
    const m = showsRe.exec(line);
    if (!m || m[2] !== walker) continue;
    out.walks++;
    const seen = {};
    const once = (k) => { if (seen[k]) return false; seen[k] = true; return true; };
    for (const part of m[3].split(' | ')) {
      const p = /^(\S+)\/(\S+)\/(\S+) ([\d.]+)\.\.([\d.]+)/.exec(part.trim());
      if (!p) continue;
      const [, kind, kase, row] = p;
      const from = +p[4], to = +p[5], dur = to - from;
      if (once('kind:' + kind)) out.kinds[kind] = (out.kinds[kind] || 0) + 1;
      if (row === 'market_stall' && kase !== 'not_that_way' && once('stall')) {
        out.stall.said++;
        if (dur >= 3.75) out.stall.long++;
        if (dur < 2.0) out.stall.short++;
      }
      if (row === 'dog_walker' && once('dog')) out.dogWalker[kase] = (out.dogWalker[kase] || 0) + 1;
      if (row === 'homeless_yeller') {
        if (from > 12.0 && once('yellerAfter')) { out.yeller.after12++; out.yeller.cases[kase] = (out.yeller.cases[kase] || 0) + 1; }
        if (from <= 12.0 && once('yellerBefore')) out.yeller.before12++;
      }
      if (row === 'leaf_blower' && once('leaf')) { out.leafBlower.walks++; out.leafBlower.cases[kase] = (out.leafBlower.cases[kase] || 0) + 1; }
      if (kase === 'not_that_way' && once('ntw')) { out.notThatWay.walks++; out.notThatWay.seeds.push(+m[1]); }
      if (kind === 'way_to_park' && once('wtp')) { out.wayToPark.said++; if (dur < 2.0) out.wayToPark.under2++; }
    }
  }
}
console.log(JSON.stringify(out));
