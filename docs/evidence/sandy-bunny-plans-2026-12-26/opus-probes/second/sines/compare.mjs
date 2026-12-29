import fs from 'fs';const n=1e6;const w=(await WebAssembly.instantiate(fs.readFileSync(process.argv[2]))).instance.exports;const b=fs.readFileSync(process.argv[3]);
const names=['sin 64','cos 64','atan2 64','exp 64','pow 64','sin 32','cos 32','atan2 32','sin 64 kept in 32','cos 64 kept in 32'];
const p=w.room(n);for(let k=0;k<10;k++){w.fill(k,p,n);const a=new BigUint64Array(w.memory.buffer,p,n);let d=0;for(let i=0;i<n;i++)if(a[i]!==b.readBigUInt64LE((k*n+i)*8))d++;console.log(names[k].padEnd(20),d,'of',n,'differ')}
