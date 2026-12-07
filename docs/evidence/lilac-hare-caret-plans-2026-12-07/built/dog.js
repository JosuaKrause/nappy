const fs=require('fs');
function load(p){ const out={}; for (const l of fs.readFileSync(p,'utf8').split('\n')) { if(!l.startsWith('ZP|')) continue; const f=l.split('|'); if(f[4]!=='dog_walker') continue; const k=f[2]; const o=out[k]||(out[k]={gross:0,A:0,landed:0,halo:0}); o.gross=Math.max(o.gross,+f[7]); o.A=Math.max(o.A,+f[9]); o.landed=Math.max(o.landed,+f[13]); o.halo=Math.max(o.halo,+f[14]); } return out; }
const b=load(process.argv[2]), a=load(process.argv[3]);
for (const k of Object.keys(a).sort()) console.log(k, 'gross', a[k].gross.toFixed(1), 'landed', a[k].landed.toFixed(1), 'top rim net', a[k].halo.toFixed(1), 'top net before', (b[k]||{A:NaN}).A.toFixed(1), 'after', a[k].A.toFixed(1));
