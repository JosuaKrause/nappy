#!/usr/bin/env node
// Reads the ZF lines of tests/probes/tall_otter_follow.gd for the policeman's nine walks: per walk, when his
// raised hand is up (phase T), when he stops her (the first tick whose phase carries an s), when his rim first
// reads 40, and whether any caret (the amber net at 40 or more, or the doubled red one) is up by then.
// usage: node officer-stops.js <raw.txt>
const fs = require('fs');
const walks = new Map();
for (const line of fs.readFileSync(process.argv[2], 'utf8').split('\n')) {
  if (!line.startsWith('ZF|officer')) continue;
  const p = line.split('|');
  const n = p.length;
  const tag = p.slice(1, n - 15).join('|');
  if (!walks.has(tag)) walks.set(tag, []);
  walks.get(tag).push({t: +p[n - 15], net: +p[n - 11], lethal: +p[n - 10], rim: +p[n - 8], phase: p[n - 5]});
}
for (const [tag, ts] of walks) {
  const stop = ts.find((r) => r.phase.includes('s'));
  const hand = ts.filter((r) => r.phase.startsWith('T'));
  const rim40 = ts.find((r) => r.rim >= 40);
  const before = rim40 ? ts.filter((r) => r.t <= rim40.t) : ts;
  const caret = before.find((r) => r.net >= 40 || r.lethal);
  const any = ts.find((r) => r.net >= 40 || r.lethal);
  const f = (x) => (x === undefined ? '-' : x.toFixed(2));
  console.log([tag, 'hand up ' + f(hand[0] && hand[0].t) + '-' + f(hand.length ? hand[hand.length - 1].t : undefined),
    'stops her ' + f(stop && stop.t),
    'hand down ' + (stop && hand.length ? f(stop.t - hand[hand.length - 1].t) : '-') + ' s before the stop',
    'rim 40 at ' + f(rim40 && rim40.t),
    'caret before rim 40: ' + (caret ? 'yes at ' + f(caret.t) : 'no'),
    'any caret in the walk: ' + (any ? 'yes' : 'no'),
    'top net ' + Math.max(...ts.map((r) => r.net)).toFixed(1)].join(' | '));
}
