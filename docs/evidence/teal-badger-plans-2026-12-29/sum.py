import re,collections,sys
t=open(sys.argv[1]).read()
n=0;sw=ro=shut=d1shut=0;came=0;stop=[];farn=ownn=clo=0;far_seen=[];rem=[];partial=[];on=collections.Counter();whole=[];first=[];short=0;yl=0;detour=0
for b in t.split('SEED ')[1:]:
    if 'WALK' not in b: continue
    n+=1; s=b.split()[0]
    o=dict((k,v) for k,v in re.findall(r'STRAIGHT (sidewalks|with the road): (.*)',b))
    a=o['sidewalks'].startswith('OPEN'); r=o['with the road'].startswith('OPEN')
    sw+=a; ro+=r; shut+=not r
    if not r and int(re.search(r'after (\d+)',o['with the road']).group(1))<470: d1shut+=1; first.append(s)
    if a: whole.append(s)
    if r:
        if 'WALK straight: CAME' in b: came+=1
        else: stop.append(s)
    for d in (1,2,3): on[d]+=bool(re.search(r'  D%d \S+ ON-A-ROUTE'%d,b))
    yl+=bool(re.search(r'  D1 \S+ ON-A',b))
    q=re.findall(r'SHORTEST with the road: .*?, (\d) of',b)
    if not r and q and int(q[0])<4: detour+=1
    tt=re.findall(r'TURN (far|own) side:.*?both half seen at (\S+), bubble at (\S+), she stopped at (\d+), most seen of upper (\S+) lower (\S+),(.*)',b)
    ah=re.findall(r'    ahead: (.*)',b)
    c=ah[0].startswith('CLOSURE'); clo+=c
    for side,h,bu,st,u,lo,log in tt:
        if side=='far':
            farn+=bu!='never'
            if not c: far_seen.append(float(u))
        else: ownn+=bu!='never'
        if bu!='never': rem.append(int(st)-int(bu))
        if not c and bu=='never': partial.append((s,side,'turn_back' in log))
    
print('cities',n,'open on sidewalks',sw,whole[:20],'open with the road',ro,'shut',shut,'of these on the first street',d1shut,first,'shut but a detour skips lessons',detour)
print('walked: came',came,'stopped at a thing',stop); print('on a route',on)
print('bubble: van-free side',farn,'own side',ownn,'street ahead closed by barriers',clo); print('px left',collections.Counter(rem)); print('upper seen',min(far_seen),max(far_seen),sum(x<.2 for x in far_seen)); print('no bubble, no closure:',collections.Counter((a,b) for _,a,b in partial))
