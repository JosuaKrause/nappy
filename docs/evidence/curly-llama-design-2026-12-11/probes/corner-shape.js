// For each CORNER line whose noise lands on her over the decay: whether she can take the box's other crossing.
// "entry" = she crosses the street on entering the box and turns at the corner square beside the thing's mouth with the
// rest of the box still ahead (the other crossing avoids that square); "exit" = the square beside the mouth is the one
// she leaves the box by, whichever crossing she takes (only her lane on it can change).
//   node corner-shape.js <files>
const fs = require('fs'), zlib = require('zlib');
const rd = f => f.endsWith('.gz') ? zlib.gunzipSync(fs.readFileSync(f)).toString() : fs.readFileSync(f, 'utf8');
const out = {entry: [], exit: [], other: []};
for (const f of process.argv.slice(2)) for (const l of rd(f).split('\n')) {
  const m = l.match(/^CORNER day (\d) seed (\d+) \[bare\] (\w+): (\w+) at tile/); if (!m || !/on her: over the decay \d/.test(l)) continue;
  const box = l.match(/box \[P: \((\d+), (\d+)\), S: \((\d+), (\d+)\)\]/).slice(1).map(Number);
  const way = [...l.match(/her way: (.*), the thing at/)[1].matchAll(/\(([\d.]+),([\d.]+)\)/g)].map(p => [+p[1], +p[2]]);
  const t = l.match(/the thing at \(([\d.]+),([\d.]+)\)/).slice(1).map(Number);
  let best = 0; way.forEach((p, i) => { if (Math.hypot(p[0] - t[0], p[1] - t[1]) < Math.hypot(way[best][0] - t[0], way[best][1] - t[1])) best = i; });
  const inBox = p => p && p[0] >= box[0] && p[0] <= box[0] + box[2] && p[1] >= box[1] && p[1] <= box[1] + box[3];
  const next = way[best + 1];
  const kind = !next ? 'other' : inBox(next) ? 'entry' : 'exit';
  out[kind].push('d' + m[1] + ' ' + m[3] + ' ' + m[2] + ' ' + m[4]);
}
for (const k of Object.keys(out)) console.log(k + ' (' + out[k].length + '): ' + out[k].join(', '));
