// Compares two sets of walk_thoughts_by_seed.gd outputs (before = main, after = this branch) walk by walk:
//   node compare.js <before-files...> -- <after-files...>
// Prints, per day and walker, every walk whose SHOWS line differs in a thought's hint/case/row (the times left out), what each
// changed thought was before and is after, and the walks whose only difference is a time.
const fs = require('fs'), zlib = require('zlib');
const read = f => f.endsWith('.gz') ? zlib.gunzipSync(fs.readFileSync(f)).toString('utf8') : fs.readFileSync(f, 'utf8');
const args = process.argv.slice(2), cut = args.indexOf('--');
const load = files => { const m = new Map(); for (const f of files) for (const l of read(f).split('\n')) {
  const k = l.match(/^SHOWS day (\d+) seed (\d+) \[bare\] (\w+): ?(.*)$/); if (!k) continue;
  const items = k[4].split(' | ').filter(Boolean).map(s => { const x = s.trim().match(/^(\S+) ([\d.]+)\.\.([\d.]+)/); return x ? {id: x[1], up: +x[2], down: +x[3]} : null; }).filter(Boolean);
  m.set(k[1] + ' ' + k[3] + ' ' + k[2], items); } return m; };
const before = load(args.slice(0, cut)), after = load(args.slice(cut + 1));
const out = {walks: 0, changedCase: [], timeOnly: [], same: 0, byChange: {}};
for (const [key, b] of before) {
  const a = after.get(key); if (!a) { out.changedCase.push(key + ' MISSING after'); continue; }
  out.walks++;
  const ids = x => x.map(i => i.id).join(' | ');
  if (ids(a) !== ids(b)) {
    out.changedCase.push(key + ': ' + ids(b) + '  =>  ' + ids(a));
    const n = Math.max(a.length, b.length);
    for (let i = 0; i < n; i++) { const x = b[i] ? b[i].id : '-', y = a[i] ? a[i].id : '-'; if (x !== y) { const c = x + ' -> ' + y; out.byChange[c] = (out.byChange[c] || 0) + 1; } }
  } else if (JSON.stringify(a) !== JSON.stringify(b)) out.timeOnly.push(key);
  else out.same++;
}
console.log(JSON.stringify({walks: out.walks, same: out.same, caseChanged: out.changedCase.length, timeOnly: out.timeOnly.length, byChange: out.byChange}, null, 1));
console.log('CASE-CHANGED WALKS');
for (const l of out.changedCase) console.log(l);
console.log('TIME-ONLY WALKS: ' + out.timeOnly.join(', '));
