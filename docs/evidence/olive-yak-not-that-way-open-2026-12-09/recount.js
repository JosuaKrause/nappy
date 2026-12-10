// Recounts the gates of this folder from the probe's lines (the files under gates/), one group of files at a time:
//   node recount.js <day> <mode> <file>...      mode: LINE, CROSSING or HIS
// e.g. node recount.js 1 LINE gates/ruling-1001/d1-mid-instant-line-1-150.txt.gz gates/ruling-1001/d1-mid-instant-line-1000-1149.txt.gz gates/ruling-1001/d1-mid-instant-line-1150-1299.txt.gz
// (day 2: node recount.js 2 LINE gates/ruling-1001/d2-*; the gates/ruling-1001 files are the runs on the ruling's code, gzipped; the gates/ files beside it are the runs before it)
// Every row of the README's tables is one key of what it prints:
//   walks, ntw (seeds with a not-that-way thought), ntwUnder1 / ntwUnder2 (those standing under 1 s / 2 s),
//   stall (the market stall's fine-far thought), stall38 (standing 3.8 s or more),
//   notFirst (the first thought is not the stall's), cross / keepAway (the dog walker's), kaAfterCross, blockedBefore
//   (a sidewalk-is-blocked thought before his), back (a thought pointing back over the street she crossed), stallFirstAsk,
//   twoTexts (frames holding two texts), reachOver6 (his loudest on her from the thought to the landing over 6 a second),
//   leafCross, vanQuiet, yellerBetween / yellerCross (the man shouting), crashNtw (day 2's crash).
// tally.js beside it is Opus's counting of the step-2 plan (tally() for his cross, keep away, blocked before, back, first ask
// and two texts; stats() for the not-that-way rows and the man shouting); recount.js counts those rows the same way and the rest.
const fs = require('fs');
const zlib = require('zlib');
const read = f => f.endsWith('.gz') ? zlib.gunzipSync(fs.readFileSync(f)).toString('utf8') : fs.readFileSync(f, 'utf8');
const [day, mode, ...files] = process.argv.slice(2);
const L = files.flatMap(f => read(f).split('\n'));
const mine = (kind) => L.filter(l => l.startsWith(kind + ' day ' + day + ' ') && l.includes('[bare] ' + mode + ':'));
const seedOf = l => +l.match(/seed (\d+)/)[1];
const parse = s => s.split(': ').slice(1).join(': ').split(' | ').map(x => { const m = x.trim().match(/^(\S+) ([\d.]+)\.\.([\d.]+)/); return m ? {id: x.trim().split(' ')[0], up: +m[2], down: +m[3]} : null; }).filter(Boolean);
const walks = mine('SHOWS').map(l => ({seed: seedOf(l), items: parse(l)}));
const r = {walks: walks.length, ntw: [], ntwUnder1: [], ntwUnder2: [], stall: 0, stall38: 0, notFirst: [], cross: 0, keepAway: [], kaAfterCross: [], blockedBefore: [], leafCross: 0, vanQuiet: [], yellerBetween: 0, yellerCross: [], crashNtw: 0};
for (const {seed, items} of walks) {
  const ntw = items.filter(i => i.id.includes('/not_that_way/'));
  if (ntw.length) r.ntw.push(seed);
  if (ntw.some(i => i.down - i.up < 1 - 1e-6)) r.ntwUnder1.push(seed);
  if (ntw.some(i => i.down - i.up < 2 - 1e-6)) r.ntwUnder2.push(seed);
  const stall = items.find(i => i.id === 'walk_past/fine_far/market_stall');
  if (stall) { r.stall++; if (stall.down - stall.up >= 3.8 - 1e-6) r.stall38++; }
  if (items.length && !/^walk_past\/fine_far\/market_stall$/.test(items[0].id)) r.notFirst.push(seed + ':' + items[0].id.replace('walk_wide/', '') + '@' + items[0].up);
  const ci = items.findIndex(i => i.id === 'walk_wide/cross/dog_walker'), ki = items.findIndex(i => i.id === 'walk_wide/keep_away/dog_walker');
  if (ci >= 0) r.cross++;
  if (ki >= 0) { r.keepAway.push(seed); if (ci >= 0 && ki === ci + 1) r.kaAfterCross.push(seed); }
  const di = ci >= 0 ? ci : ki;
  if (di >= 0 && items.slice(0, di).some(i => i.id.startsWith('cross_street'))) r.blockedBefore.push(seed);
  if (items.some(i => i.id === 'walk_wide/cross/leaf_blower')) r.leafCross++;
  if (items.some(i => i.id === 'walk_past/fine_quiet/delivery_van')) r.vanQuiet.push(seed);
  if (items.some(i => i.id === 'walk_wide/between/homeless_yeller')) r.yellerBetween++;
  if (items.some(i => i.id === 'walk_wide/cross/homeless_yeller')) r.yellerCross.push(seed);
  if (items.some(i => i.id === 'walk_wide/not_that_way/car_accident')) r.crashNtw++;
}
r.back = [...new Set(mine('BLOCKED').filter(l => / BACK,/.test(l)).map(seedOf))].length;
r.stallFirstAsk = mine('FIRSTASK').filter(l => /asked for by market_stall/.test(l)).map(seedOf);
r.twoTexts = mine('TEXT').reduce((a, l) => a + (+(l.match(/two texts (\d+)/) || [0, 0])[1]), 0);
r.reachOver6 = mine('REACHPEAK').filter(l => +l.match(/landing ([\d.]+) a second/)[1] > 6.0).map(seedOf);
if (day !== '1') { for (const k of ['notFirst', 'stall', 'stall38', 'cross', 'keepAway', 'kaAfterCross', 'blockedBefore', 'leafCross', 'vanQuiet', 'yellerBetween', 'yellerCross']) delete r[k]; r.ntw = r.ntw.length + ' walks'; }
for (const k of Object.keys(r)) if (Array.isArray(r[k])) r[k] = r[k].join(',');
console.log(JSON.stringify(r, null, 1));
