"""The suites by what they stand on: how many checks, lines, and which build a city, a scene, or only values."""
import re,pathlib,collections
import graph as G
T=G.R/'tests'
S=sorted(T.rglob('*.gd'));suites=[p for p in S if p.name.startswith('test_')]
cls=G.cls;I=G.info
code={p:'\n'.join(l for l in G.strip(p.read_text()) if l.strip()) for p in S}
print('gd files',len(S),'lines of code',sum(c.count('\n')+1 for c in code.values()),'suites',len(suites),'lines',sum(code[p].count('\n')+1 for p in suites),'t.check/close',sum(len(re.findall(r'\bt\.(?:check|close_to|equal|eq)\w*\(',code[p])) for p in suites))
drawn=lambda c:re.search(r'Atlas|draw_|_look\b|Look\b|picture|Sprites|shader|\.texture',c)
b=collections.Counter();L=collections.Counter();ex=collections.defaultdict(list);lay=collections.Counter()
for p in suites:
    c=code[p]
    boot='booted_main' in c or 'main.tscn' in c
    city='CityGenerator' in c or 'city.tscn' in c or 'city_map_cache' in c or '_rig.gd' in c and re.search('city|crowd_rig|resistance_rig|full_run',c)
    probe='FileAccess' in c and 'src/' in c
    recipe='scene_recipe' in c.lower() or 'SceneRecipe' in c
    frames='await' in c
    nodes=re.search(r't\.add_child|add_child\(|get_tree',c)
    k='boots the whole game' if boot else 'plays a scene recipe' if recipe else 'reads the source text' if probe else 'generated city' if city else 'nodes and frames' if frames else 'nodes, no frames' if nodes else 'values only'
    b[k]+=1;L[k]+=c.count('\n')+1;ex[k].append(p.stem)
    ls=[I[cls[x]]['layer'] for x in set(re.findall(r'\b[A-Z]\w+\b',c)) if x in cls]
    order=['data','model','world','simulation','flow','observers','view','root']
    if ls: lay[max(ls,key=order.index)]+=1
for k,v in b.most_common():print(f'{k:26}{v:5}{L[k]:8} e.g.',' '.join(ex[k][:5]))
print('highest layer named',dict(lay))
print('dev/tool subject',sum(1 for p in suites if re.search(r'recipe|probe|dev_|debug|rig|snapshot|burst|telemetry|frame_',p.stem)))
print('art subject',sum(1 for p in suites if re.search(r'atlas|picture|kit|look|sprite|draw|art|shadow|halo|tile|sheet|front|window',p.stem)))
