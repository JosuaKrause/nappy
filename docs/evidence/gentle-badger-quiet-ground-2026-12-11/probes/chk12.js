
const t=require('fs').readFileSync(process.argv[2],'utf8').split('\n');
const runs=[];let cur=null,side=null;
for(const l of t){ if(l.startsWith('## ')){cur={h:l.slice(3),branch:[],main:[]};runs.push(cur);} else if(l==='-- branch')side='branch'; else if(l==='-- main')side='main'; else if(cur&&side&&l.trim())cur[side].push(l);}
for(const r of runs){
 const tb=x=>x.filter(l=>/thought bubble/.test(l)), dg=x=>x.filter(l=>/ahead/.test(l));
 const same=JSON.stringify(tb(r.branch))===JSON.stringify(tb(r.main)), dsame=JSON.stringify(dg(r.branch))===JSON.stringify(dg(r.main));
 const kinds=x=>tb(x).map(l=>l.replace(/^\s*[\d.]+\s+cue\s+thought bubble: /,'').replace(/ after [\d.]+ s/,'').replace(/\(show \d+\)/,'')).join(' | ');
 console.log(r.h.slice(0,24),'thoughts identical:',same,'| same kinds in order:',kinds(r.branch)===kinds(r.main),'| dog lines identical:',dsame,'| leafblower thought branch/main:',tb(r.branch).some(l=>/leaf_blower/.test(l)),tb(r.main).some(l=>/leaf_blower/.test(l)));
}