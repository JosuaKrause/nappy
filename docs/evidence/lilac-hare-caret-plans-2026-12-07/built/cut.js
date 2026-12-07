const fs=require('fs');
const [beforeP, afterP, outP] = process.argv.slice(2);
const maxT = new Map();
for (const l of fs.readFileSync(afterP,'utf8').split('\n')) if (l.startsWith('ZT|')) { const f=l.split('|'); const k=f[1]+'|'+f[2]; maxT.set(k, Math.max(maxT.get(k)||0, Number(f[3]))); }
const out=[]; let cut=new Map();
for (const l of fs.readFileSync(beforeP,'utf8').split('\n')) {
  if (l.startsWith('ZT|')||l.startsWith('ZP|')) { const f=l.split('|'); const k=f[1]+'|'+f[2]; if (Number(f[3]) > (maxT.get(k)||0)+1e-9) { cut.set(k,(cut.get(k)||0)+1); continue; } }
  out.push(l);
}
fs.writeFileSync(outP,out.join('\n'));
console.log(JSON.stringify([...cut.entries()]));
