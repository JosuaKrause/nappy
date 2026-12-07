const fs=require('fs');
function load(p){ const things=new Map(); const ticks=new Map();
  for (const l of fs.readFileSync(p,'utf8').split('\n')) {
    if (l.startsWith('ZT|')) { const f=l.split('|'); ticks.set(f[1]+'|'+f[2]+'|'+f[3], {incoming:+f[5]}); continue; }
    if (!l.startsWith('ZP|')) continue; const f=l.split('|');
    const walk=f[1]+'|'+f[2], id=f[5], t=Number(f[3]);
    const k=walk+'|'+id; if(!things.has(k)) things.set(k,{walk,kind:f[4],first:t,rows:[]});
    things.get(k).rows.push({t, rate:+f[6], gross:+f[7], A:+f[9], C:+f[10], landed:+f[13], halo:+f[14]});
  }
  const byKey=new Map(); for (const th of things.values()) byKey.set(th.walk+'|'+th.kind+'|'+th.first, th);
  return {byKey, ticks};
}
const [beforeP, afterP] = process.argv.slice(2);
const B=load(beforeP), A=load(afterP);
const res={things:0, bothAmber:0, lost:[], gained:[], equal:0, sooner:[], later:[], upBefore:0, upAfter:0, kinds:{}};
for (const [k, a] of A.byKey) {
  const b=B.byKey.get(k); if(!b) { res.missing=(res.missing||0)+1; continue; }
  const fa=a.rows.find(r=>r.A>=40), fb=b.rows.find(r=>r.A>=40);
  const upA=a.rows.filter(r=>r.A>=40).length*0.1, upB=b.rows.filter(r=>r.A>=40).length*0.1;
  res.upBefore+=upB; res.upAfter+=upA;
  if (fb && !fa) res.lost.push(k); else if (fa && !fb) res.gained.push(k);
  if (fa && fb) { res.bothAmber++; const d=fb.t-fa.t; if (Math.abs(d)<0.05) res.equal++; else if (d>0) res.sooner.push([k,+d.toFixed(1)]); else res.later.push([k,+d.toFixed(1)]); res.kinds[a.kind]=(res.kinds[a.kind]||0)+1; }
}
res.amberThingsAfter=[...A.byKey.values()].filter(th=>th.rows.some(r=>r.A>=40)).length;
res.amberThingsBefore=[...B.byKey.values()].filter(th=>th.rows.some(r=>r.A>=40)).length;
// game net vs probe column C
let n=0,off=0,offTicks=[]; for (const th of A.byKey.values()) for (const r of th.rows) { n++; if (Math.abs(r.A-r.C)>0.05) { off++; offTicks.push(th.walk+'|'+th.kind+'|'+r.t+'|A'+r.A+'|C'+r.C); } }
res.thingTicks=n; res.AnotC=off; res.sampleOff=offTicks.slice(0,8);
console.log(JSON.stringify(res,null,1));
