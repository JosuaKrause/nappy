# Which events members does no source file under src/ name? Run from the project root after tools/bake-atlases.sh.
# A member counts as named when its basename (the part after "events/" etc.) occurs as a substring of any src/**/*.gd text.
import json, pathlib
regions = json.load(open('assets/atlases/baked/regions.json'))['regions']
names = sorted(k for k, v in regions.items() if v['group'] == 'events')
text = '\n'.join(p.read_text() for p in pathlib.Path('src').rglob('*.gd'))
unnamed = [n for n in names if n.split('/', 1)[1] not in text]
print(len(unnamed), 'of', len(names), 'events members have a basename that occurs in no src/**/*.gd')
for n in unnamed:
    print(n)
