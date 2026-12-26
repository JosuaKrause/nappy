"""Noise on the player's streets (288 up, 240 across, blocks of 320): what a pass costs on her own sidewalk
and from the far one, with a px of street counting 1 (azure-elk as signed) and 0.8 (as a px of block does).
Arithmetic, no Godot: the rows, the curve and the pass are azure-elk's own copy, noise.py, held there
against docs/COSTS.md. Usage: noise_tiles.py <checkout> [the bar's fall, 5.1]
"""
import sys, pathlib, importlib.util
root = pathlib.Path(sys.argv[1])
src = root/"docs/evidence/azure-elk-the-shape-of-a-noise-2026-12-19/opus/noise.py"
spec = importlib.util.spec_from_file_location("noise", src); n = importlib.util.module_from_spec(spec); spec.loader.exec_module(n)
G = n.Ground
FALL = float(sys.argv[2]) if len(sys.argv) > 2 else 5.1
class Two(G):
    """A ground whose street counts `t` a px and whose block counts `w`."""
    def __init__(s, block, street, w, t): super().__init__(block, street, w); s.t = t
    def at(s, x):
        import math
        p = math.floor(x/(s.b+s.s)); o = x-p*(s.b+s.s)
        return p*(s.b*s.w+s.s*s.t) + (o*s.w if o < s.b else s.b*s.w+(o-s.b)*s.t)
TODAY, SIGNED = Two(256,192,1,1), Two(320,224,.8,1)
WIDE1, WIDE8 = Two(320,288,.8,1), Two(320,288,.8,.8)
names = "homeless_yeller busker leaf_blower ice_cream_van loudspeaker curfew_announce protest police_patrol military_convoy abduction night_raid fire_truck firefight reversing_lorry dog_walker poster_crew food_cart cafe_tables market_stall schoolchildren cyclist".split()
rows = {r.n: r for r in n.rows}
def peak(r, g, off, want):
    lo, hi = .4, 1.4
    for _ in range(16):
        m = (lo+hi)/2
        if n.avg(r, off, g, m, FALL)[0] < want: lo = m
        else: hi = m
    return (lo+hi)/2
print("what the city's lengths count to a noise (px): period along a street across / up; middle of her sidewalk to the far one's, street across / up")
for t, (px, py), (a, u) in (("today", (448,448), (128,128)), ("signed, street 1", (256+224, 256+192), (128,160)),
        ("these streets, street 1", (256+288, 256+240), (168,208)), ("these streets, street 0.8", (.8*608, .8*560), (.8*168, .8*208))):
    print(f"  {t:28s} {px:5.0f} / {py:5.0f}    {a:5.0f} / {u:5.0f}")
print("\npeak = the factor at which the pass on her own sidewalk costs today's; pass = points, near (20 px) and from the middle of the far sidewalk")
print(f"{'row':18s} {'today near far':>15s} | {'signed peak far':>16s} far up | {'street 1: peak far':>19s} far up | {'street .8: peak far':>19s} far up")
K = {}
for name in names:
    r = rows[name]; near = n.avg(r, 20, TODAY, 1, 6)[0]; far = n.avg(r, 128, TODAY, 1, 6)[0]
    out = []
    for g, share, offs in ((SIGNED,1,(128,160)), (WIDE1,1,(168,208)), (WIDE8,.8,(168,208))):
        k = peak(r, g, 20*share, near); K[name, share, offs[0]] = k
        out.append((k, *(n.avg(r, o*share, g, k, FALL)[0] for o in offs)))
    print(f"{name:18s} {near:7.1f} {far:7.1f} | " + " | ".join(f"{k:8.3f} {a:7.1f} {u:6.1f}" for k, a, u in out))
print("\nlines at a street share of 0.8, in px on the ground: loud reach (peak meets the fall) against the far lane (36 across, 40 up) and the way across (150, 188)")
for name in ("food_cart","poster_crew","cafe_tables","market_stall","dog_walker","schoolchildren","cyclist"):
    r = rows[name]; k = K[name,.8,168]
    print(f"  {name:16s} today {r.loud(1,6):6.1f}  peak kept {r.loud(1,FALL)/.8:6.1f}  peak {k:.3f}: {r.loud(k,FALL)/.8:6.1f}   street 1, peak kept {r.loud(1,FALL):6.1f}")
print("\nrow's reach in px, today and at 0.8 everywhere:", ", ".join(f"{x} {rows[x].b:.0f}->{rows[x].b/.8:.0f}" for x in names[:14]))
print("widest forward reach at 0.8 everywhere:", max((rows[x].b/(1-min(.5,rows[x].v/500))/.8, x) for x in names), "against a stream of 900")
