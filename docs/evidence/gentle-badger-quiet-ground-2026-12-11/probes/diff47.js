
const fs=require('fs'),zlib=require('zlib');
const rd=f=>f.endsWith('.gz')?zlib.gunzipSync(fs.readFileSync(f)).toString():fs.readFileSync(f,'utf8');
const get=(files,mode)=>{const m=new Map();for(const f of files)for(const l of rd(f).split('\n')){const x=l.match(/^SHOWS day 1 seed (\d+) \[\w+\] (\w+): (.*)$/);if(x&&x[2]===mode)m.set(+x[1],x[3].split(' | '));}return m;};
const [,, mode, a, b]=process.argv;
const A=get(a.split(','),mode),B=get(b.split(','),mode);
const out={};let n=0;
for(const [s,la] of A){const lb=B.get(s);if(JSON.stringify(la)===JSON.stringify(lb))continue;n++;
 const ka=new Map(la.map(t=>[t.split(' ')[0],t])),kb=new Map((lb||[]).map(t=>[t.split(' ')[0],t]));
 const added=[...ka.keys()].filter(k=>!kb.has(k)),removed=[...kb.keys()].filter(k=>!ka.has(k));
 const moved=[...ka.keys()].filter(k=>kb.has(k)&&ka.get(k)!==kb.get(k));
 out[s]={branch:la,main:lb,addedOnBranch:added,removedOnBranch:removed,moved};}
console.log(JSON.stringify({n,out}));
