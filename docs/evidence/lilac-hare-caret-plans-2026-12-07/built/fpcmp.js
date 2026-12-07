const fs=require('fs');
const a=fs.readFileSync(process.argv[2],'utf8').split('\n').filter(Boolean), b=fs.readFileSync(process.argv[3],'utf8').split('\n').filter(Boolean);
const dbl=h=>{const buf=Buffer.from(h,'hex'); return buf.readDoubleLE(0);};
let diffLines=0, othersDiffer=0, netLower=0, caretChanged=0, netHigher=0, lethalOrRim=0, babyDiff=0, whereDiff=0;
for (let i=0;i<a.length;i++){
  if (a[i]===b[i]) continue;
  if (!a[i].startsWith('XF ')) { if (a[i].startsWith('XF_BABY')) babyDiff++; else whereDiff++; continue; }
  diffLines++;
  const pa=a[i].split(' | '), pb=b[i].split(' | ');
  if (pa[0]!==pb[0]||pa[1]!==pb[1]||pa[2]!==pb[2]) { othersDiffer++; continue; }
  const ha=pa[3].split(' '), hb=pb[3].split(' ');
  if (ha[0]!==hb[0]||ha[1]!==hb[1]||ha[3]!==hb[3]) othersDiffer++;
  if (pa[4]!==pb[4]||pa[6]!==pb[6]) lethalOrRim++;
  if (pa[5]!==pb[5]) caretChanged++;
  const na=dbl(ha[2]), nb=dbl(hb[2]);
  if (nb<na-1e-12) netLower++; else if (nb>na) netHigher++;
}
console.log(JSON.stringify({lines:a.length,diffLines,netHigher,netLower,caretChanged,othersDiffer,lethalOrRim,babyDiff,whereDiff}));
