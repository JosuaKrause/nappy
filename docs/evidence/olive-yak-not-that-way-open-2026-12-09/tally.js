// The counts of plan-opus.md, read from the probe's SHOWS, BLOCKED, FIRSTASK and TEXT lines.
// tally(txt, mode) and stats(txt, mode), mode CROSSING or LINE.
const tally = (txt, mode='CROSSING') => {
  const L = txt.split('\n');
  const shows = L.filter(l => l.startsWith('SHOWS day 1') && l.includes(`[bare] ${mode}:`));
  const r = {walks: shows.length, cross:0, keepAway:0, kaAfterCross:0, kaInPlace:0, blockedBefore:0, stallNTWnext:0, fineFarStall:0, nextUnderHalf:0};
  for (const s of shows) {
    const items = s.split(': ').slice(1).join(': ').split(' | ').map(x=>{const m=x.trim().match(/^(\S+) ([\d.]+)\.\.([\d.]+)/); return m?{id:m[1],up:+m[2],down:+m[3]}:null}).filter(Boolean);
    const ci = items.findIndex(i=>i.id==='walk_wide/cross/dog_walker');
    const ki = items.findIndex(i=>i.id==='walk_wide/keep_away/dog_walker');
    if (ci>=0) r.cross++;
    if (ki>=0) { r.keepAway++; if (ci>=0 && ki===ci+1) r.kaAfterCross++; if (ci<0) r.kaInPlace++; }
    const di = ci>=0?ci:ki;
    if (di>=0) {
      if (items.slice(0,di).some(i=>i.id.startsWith('cross_street'))) r.blockedBefore++;
      const nx = items[di+1];
      if (nx && nx.id==='walk_wide/not_that_way/market_stall') r.stallNTWnext++;
      if (nx && nx.up - items[di].down < 0.5) r.nextUnderHalf++;
    }
    if (items.some(i=>i.id==='walk_past/fine_far/market_stall')) r.fineFarStall++;
  }
  r.back = L.filter(l=>l.startsWith('BLOCKED day 1') && l.includes(`[bare] ${mode}:`) && / BACK,/.test(l)).map(l=>l.match(/seed (\d+)/)[1]).filter((v,i,a)=>a.indexOf(v)===i).length;
  r.firstAsk = L.filter(l=>l.startsWith('FIRSTASK day 1') && l.includes(`[bare] ${mode}:`)).length;
  const tt = L.filter(l=>l.startsWith('TEXT day 1') && l.includes(`[bare] ${mode}:`)).map(l=>+l.match(/two texts (\d+)/)[1]);
  r.twoTexts = tt.reduce((a,b)=>a+b,0);
  return r;
};
const parse = s => s.split(': ').slice(1).join(': ').split(' | ').map(x=>{const m=x.trim().match(/^(\S+) ([\d.]+)\.\.([\d.]+)/); return m?{id:m[1],up:+m[2],down:+m[3]}:null}).filter(Boolean);
const stats = (txt, mode) => {
  const S = txt.split('\n').filter(l=>l.startsWith('SHOWS day 1') && l.includes(`[bare] ${mode}:`));
  const ntwRows = {}, yeller = {}, gaps=[];
  let ntwAfterUnderHalf=0, ntwAfterHalfTo2=0, ntwAfterOver2=0;
  for (const s of S) {
    const it = parse(s);
    const seen = new Set();
    for (const i of it) { const m = i.id.match(/^walk_wide\/not_that_way\/(.+)$/); if (m && !seen.has(m[1])) { seen.add(m[1]); ntwRows[m[1]]=(ntwRows[m[1]]||0)+1; } const y=i.id.match(/^walk_wide\/(\w+)\/homeless_yeller$/); if (y) yeller[y[1]]=(yeller[y[1]]||0)+1; }
    const di = it.findIndex(i=>/\/dog_walker$/.test(i.id));
    if (di>=0 && it[di+1]) { const nx=it[di+1]; if (nx.id==='walk_wide/not_that_way/market_stall') gaps.push(+(nx.up-it[di].down).toFixed(1));
      if (nx.id.includes('not_that_way')) { const g=nx.up-it[di].down; if (g<0.5) ntwAfterUnderHalf++; else if (g<=2) ntwAfterHalfTo2++; else ntwAfterOver2++; } }
  }
  gaps.sort((a,b)=>a-b);
  return {ntwRows, yeller, stallGapMin: gaps[0], stallGapMax: gaps[gaps.length-1], ntwNext: [ntwAfterUnderHalf, ntwAfterHalfTo2, ntwAfterOver2].join('/')};
};
