#!/usr/bin/env node
// gentle-badger design probes: how many walks of one walker say the same thoughts at the same seconds in two sets of
// runs of tests/probes/walk_thoughts_by_seed.gd (the SHOWS lines alone; count.js same also compares the noise).
//   node same-thoughts.js <LINE|CROSSING|HIS> <files a> -- <files b>      (.gz files are read as they are)
const fs = require('fs'), zlib = require('zlib');
const args = process.argv.slice(2);
if (args.length < 4 || args.includes('--help') || args.includes('-h') || !args.includes('--')) {
  console.log('usage: node same-thoughts.js <LINE|CROSSING|HIS> <files a> -- <files b>'); process.exit(args.includes('--help') || args.includes('-h') ? 0 : 2);
}
const walker = args[0], cut = args.indexOf('--');
const read = (files) => {
  const m = new Map();
  for (const f of files) {
    const raw = fs.readFileSync(f), txt = (f.endsWith('.gz') ? zlib.gunzipSync(raw) : raw).toString('utf8');
    for (const l of txt.split('\n')) { const x = /^SHOWS day \d+ seed (\d+) \[bare\] (\w+): (.*)$/.exec(l); if (x && x[2] === walker) m.set(+x[1], x[3].trim()); }
  }
  return m;
};
const a = read(args.slice(1, cut)), b = read(args.slice(cut + 1));
let same = 0; const differ = [];
for (const [s, v] of a) { if (!b.has(s)) continue; if (b.get(s) === v) same++; else differ.push(s); }
console.log(JSON.stringify({walker, compared: same + differ.length, same, differ: differ.length, which: differ.sort((x, y) => x - y)}));
