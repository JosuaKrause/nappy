const fs=require('fs');
const a=fs.readFileSync(process.argv[2],'utf8').split('\n').filter(Boolean), b=fs.readFileSync(process.argv[3],'utf8').split('\n').filter(Boolean);
const dbl=h=>Buffer.from(h,'hex').readDoubleLE(0);
let n=0; const out=[]; let maxd=0;
for (let i=0;i<a.length;i++){ if(a[i]===b[i]||!a[i].startsWith('XF ')) continue; const pa=a[i].split(' | '), pb=b[i].split(' | '); const ha=pa[3].split(' '), hb=pb[3].split(' ');
 const na=dbl(ha[2]), nb=dbl(hb[2]); if (!(nb>na) && !(nb<na-1e-12)) { n++; maxd=Math.max(maxd,Math.abs(nb-na)); if(out.length<4) out.push(a[i]+'\n'+b[i]); }
 if (pa[5]!==pb[5]) console.log('CARET', a[i], '=>', b[i]); }
console.log(n, maxd); console.log(out.join('\n'));
