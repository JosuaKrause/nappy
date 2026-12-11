// Compares the SHOWS lines of two sets of probe runs seed by seed (day and walker given), ignoring nothing:
//   node gate-compare.js <day> <LINE|CROSSING|HIS> <files A> -- <files B>
// Prints how many walks say the same thoughts at the same seconds, how many the same thoughts at other seconds, and
// how many other thoughts, with the first few of each kind.
const fs = require('fs'), zlib = require('zlib');
const rd = f => f.endsWith('.gz') ? zlib.gunzipSync(fs.readFileSync(f)).toString() : fs.readFileSync(f, 'utf8');
const [day, mode, ...rest] = process.argv.slice(2);
const cut = rest.indexOf('--');
const shows = files => { const o = {}; for (const f of files) for (const l of rd(f).split('\n')) { const m = l.match(new RegExp('^SHOWS day ' + day + ' seed (\\d+) \\[bare\\] ' + mode + ': (.*)$')); if (m) o[m[1]] = m[2]; } return o; };
const a = shows(rest.slice(0, cut)), b = shows(rest.slice(cut + 1));
let same = 0; const kinds = {}; const ex = {};
for (const s of Object.keys(b)) {
  if (!(s in a)) { kinds['not in A'] = (kinds['not in A'] || 0) + 1; continue; }
  if (a[s] === b[s]) { same++; continue; }
  const strip = x => x.replace(/ [\d.]+\.\.[\d.]+/g, '');
  const k = strip(a[s]) === strip(b[s]) ? 'same thoughts, other seconds' : 'other thoughts';
  kinds[k] = (kinds[k] || 0) + 1; (ex[k] = ex[k] || []).push(s + '\n  A: ' + a[s] + '\n  B: ' + b[s]);
}
console.log(JSON.stringify({walks: Object.keys(b).length, same, ...kinds}));
for (const k of Object.keys(ex)) { console.log('-- ' + k + ' (' + ex[k].length + '), seeds ' + ex[k].map(x => x.split('\n')[0]).join(',')); console.log(ex[k].slice(0, +(process.env.SHOW || 4)).join('\n')); }
