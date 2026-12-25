"""Puts scratch timers into a checkout of the game. Usage: patch.py CHECKOUT [--fine] ; run once on a clean tree."""
import re,sys,pathlib,shutil
root=pathlib.Path(sys.argv[1]); src=root/'src'; here=pathlib.Path(__file__).parent
(root/'pt').mkdir(exist_ok=True)
shutil.copy(here/'pt.gd',src/'pt.gd'); shutil.copy(here/'replay.gd',root/'pt/replay.gd'); shutil.copy(here/'replay.tscn',root/'pt/replay.tscn')
for w in here.glob('way-*.json'): shutil.copy(w,root/'pt'/w.name)
miss=[]
def sub(f,old,new,count=1):
    p=src/f; t=p.read_text()
    if t.count(old)<1: miss.append((f,old.strip()[:80])); return
    p.write_text(t.replace(old,new,count))
def line(f,l,key,fine=False):
    """wrap one whole statement line"""
    p=src/f; t=p.read_text(); m=re.search(r'^(\t+)'+re.escape(l)+r'$',t,re.M)
    if not m: miss.append((f,l)); return
    ind=m.group(1); v='_pt_'+re.sub(r'\W','_',key)
    if fine: new=f'{ind}var {v} := Time.get_ticks_usec() if PT.fine else 0\n{ind}{l}\n{ind}if PT.fine:\n{ind}\tPT.a(&"{key}", {v})'
    else: new=f'{ind}var {v} := Time.get_ticks_usec()\n{ind}{l}\n{ind}PT.a(&"{key}", {v})'
    p.write_text(t[:m.start()]+new+t[m.end():])
if '--bare' not in sys.argv:
    exec(compile(open(here/'timers.py').read(),'timers','exec'))
if '--protos' in sys.argv:
    exec(compile(open(here/'protos.py').read(),'protos','exec'))
if '--round2' in sys.argv:
    exec(compile(open(here/'protos2.py').read(),'protos2','exec'))
if '--round3' in sys.argv:
    exec(compile(open(here/'protos3.py').read(),'protos3','exec'))
# main scene and pack
pg=root/'project.godot'; t=pg.read_text(); pg.write_text(t.replace('run/main_scene="res://scenes/main.tscn"','run/main_scene="res://pt/replay.tscn"'))
ep=root/'export_presets.cfg'; t=ep.read_text(); ep.write_text(t.replace('assets/ground_layers.json,','pt/way-a.json,pt/way-b.json,assets/ground_layers.json,',1))
print('not found:',*miss,sep='\n  ')
