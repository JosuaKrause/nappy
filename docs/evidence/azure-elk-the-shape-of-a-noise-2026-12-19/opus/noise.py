"""Noise on blocks of 10: what a pass costs when a block counts as 8 tiles to a noise.

Arithmetic, no Godot: rows read from docs/COSTS.md of the checkout given as argument 1, the curve and the
moving field's stretch as src/field.gd and GroundShape.eccentric_distance() have them, the pass as
tests/probes/m174_pass.gd walks it. Printed first: the same arithmetic on today's streets beside the
table's own figure, so the copy can be judged.
"""
import math, re, sys, pathlib
ROOT = pathlib.Path(sys.argv[1]); txt = (ROOT/"docs/COSTS.md").read_text()
WALK, DT = 92.0, 1/30

def table(title):
    sec = txt.split("## "+title+"\n")[1].split("\n## ")[0]
    out, head = {}, None
    for l in sec.splitlines():
        if not l.startswith("|") or "---" in l: continue
        c = [x.strip() for x in l.strip("|").split("|")]
        if head is None: head = c; continue
        out[c[0]] = dict(zip(head[1:], c[1:]))
    return out
geo, pas = table("Geometry and role"), table("The pass — awake")
f = lambda s: 0.0 if s == "—" else float(s)
HALF = {"protest": 31, "firefight": 6}          # spine half-lengths, lying along the street
CHASES = "alley_mouse pigeon_flock charging_dog door_guard alley_robbery robber_giving_chase van_guard_giving_chase policeman_giving_chase guardsman_giving_chase masked_pursuer finale_explosion basement_steam".split()
TOWARD = {"loose_dog","schoolchildren","street_chase","cyclist"}

class Ground:
    """Blocks and streets alternating along an axis; `share` is what a block's px counts for."""
    def __init__(s, block, street, share): s.b, s.s, s.w = block, street, share
    def at(s, x):                                  # 0 at the start of a block
        p = math.floor(x/(s.b+s.s)); o = x-p*(s.b+s.s)
        return p*(s.b*s.w+s.s) + (o*s.w if o < s.b else s.b*s.w+(o-s.b))
    def furthest(s, r):                            # the most px a noise distance covers, any start
        per = s.b*s.w+s.s; n = math.floor(r/per); q = r-n*per
        return n*(s.b+s.s) + min(q, s.b*s.w)/s.w + max(0.0, q-s.b*s.w)

def fall(d, i, a, b):
    if d <= a: return i
    if d >= b: return 0.0
    t = (d-a)/(b-a); return i*(1-t*t)

class Row:
    def __init__(s, n):
        g = geo[n]; s.n = n
        s.i, s.ci, s.cr, s.a, s.b, s.p, s.v = (f(g[k]) for k in ("intensity","core_intensity","core_radius","inner_radius","outer_radius","pulse_period","speed"))
        s.role, s.wtc, s.h = g["role"], f(g["walk_through_cost"]), HALF.get(n, 0)
    def em(s, d, k):
        v = fall(d, s.i*k, s.a, s.b)
        return max(v, fall(d, s.ci*k, s.a, s.cr)) if s.ci else v
    def mean(s): return 0.625 if s.p else 1.0
    def loud(s, k, fallrate):
        r = 0.0
        for i, a, b in ((s.i*k, s.a, s.b), (s.ci*k, s.a, s.cr)):
            if i > fallrate and b > a: r = max(r, a+math.sqrt(1-fallrate/i)*(b-a))
        return r
    def through(s, k, fr, stretch=1.0):
        N = 4000; m = sum(s.em(abs(-s.b+2*s.b*(j+.5)/N), k) for j in range(N))/N
        return (m-fr)*2*s.b*stretch/WALK            # unpulsed, as walk_through_cost() is

def passing(row, off, g, k, fr, x0):
    """x0: where the two are abreast. She walks -x, the row +x at its speed."""
    v = row.v if row.n not in CHASES else 0.0
    e = min(.5, v/500)
    lead = 180.0 if row.n in TOWARD else 900.0
    T0 = -lead/(v+WALK); t = T0; inc = dec = 0.0
    while t < 900.0/(v+WALK) + 2:
        rx, hx = x0+v*t, x0-WALK*t
        near = min(max(hx, rx-row.h), rx+row.h) if v == 0 else rx
        dx, r = g.at(hx)-g.at(near), 0
        r = math.hypot(dx, off)
        d = r - e*dx if v else r
        # as the table has it, charge and fall both count only within the plain outer radius of the centre
        if math.hypot(g.at(hx)-g.at(rx), off) <= row.b:
            inc += row.em(d, k)*DT*(row.mean() if row.n not in TOWARD else 1); dec += fr*DT
        t += DT
    return inc-dec

def avg(row, off, g, k, fr, n=8):
    xs = [g.b*(i+.5)/n for i in range(n)]
    v = [passing(row, off, g, k, fr, x) for x in xs]
    return sum(v)/n, min(v), max(v)

rows = [Row(n) for n in geo if f(geo[n]["intensity"]) > 0]
TODAY = Ground(256, 192, 1.0)
# along a street running across the screen the side streets are 224 wide; along one running up, 192
ACROSS, UP = Ground(320, 224, .8), Ground(320, 192, .8)
PLAIN = Ground(320, 224, 1.0)
if __name__ == "__main__":
    print(len(rows), "rows make a noise\n\n1. the copy against docs/COSTS.md, awake")
    for r in rows:
        if r.n in CHASES: continue
        a, b = avg(r, 20, TODAY, 1, 6)[0], pas[r.n]["20px"]; c, d = avg(r, 120, TODAY, 1, 6)[0], pas[r.n]["120px"]
        print(f"  {r.n:20s} 20px {a:6.1f} {b:>6s}   120px {c:6.1f} {d:>6s}   through {r.through(1,6):6.1f} {r.wtc:6.1f}")

    print("\n2. both passes: her own sidewalk (20 px) and the middle of the far one (128 px; 160 on a wide street running up)")
    print("   today: blocks of 8, fall 6.0. Others: blocks of 10, fall 5.4. circle kept = radii as today, peak as today.")
    print("   plan = 14 rows x6/5 all round, peak x0.87. shape = a block counts as 8 tiles, peak set per row so that the 20 px pass is today's.")
    print("   [a..b]: the least and the most by where along the block the two pass.")
    PLAN="homeless_yeller busker leaf_blower ice_cream_van loudspeaker curfew_announce protest police_patrol military_convoy abduction night_raid fire_truck firefight reversing_lorry".split()
    def own_peak(r):
        if r.n == "firefight": pass
        want = avg(r,20,TODAY,1,6)[0]; lo, hi = .5, 1.2
        for _ in range(18):
            m=(lo+hi)/2
            if avg(r,20,ACROSS,m,5.4)[0] < want: lo=m
            else: hi=m
        return (lo+hi)/2
    print(f"   {'row':20s} peakx | near: today circle  plan shape  [a..b]      | far: today circle  plan  shape [a..b]        | far, wide street: circle shape")
    K={}
    for r in rows:
        if r.n in CHASES+["cat_dash","checkpoint_hut","checkpoint_post","chatting_mother","car_accident"]: K[r.n]=own_peak(r) if r.n not in CHASES else .85; continue
        k=K[r.n]=own_peak(r)
        if r.n in PLAN:
            b=Row(r.n); b.a=r.a*1.2 if r.n not in("firefight","reversing_lorry") else r.a; b.b*=1.2; b.cr*=1.2
            pl=[avg(b,o,PLAIN,.87,5.4)[0] for o in (20,128)]
        else: pl=[avg(r,o,PLAIN,1,5.4)[0] for o in (20,128)]
        n=[avg(r,20,TODAY,1,6)[0],avg(r,20,PLAIN,1,5.4)[0],pl[0],*avg(r,20,ACROSS,k,5.4)]
        q=[avg(r,128,TODAY,1,6)[0],avg(r,128,PLAIN,1,5.4)[0],pl[1],*avg(r,128,ACROSS,k,5.4)]
        w=[avg(r,160,PLAIN,1,5.4)[0],avg(r,160,UP,k,5.4)[0]]
        print(f"   {r.n:20s} {k:.3f} | {n[0]:10.1f} {n[1]:6.1f} {n[2]:6.1f} {n[3]:6.1f} [{n[4]:5.1f}..{n[5]:5.1f}] | {q[0]:9.1f} {q[1]:6.1f} {q[2]:6.1f} {q[3]:6.1f} [{q[4]:5.1f}..{q[5]:5.1f}] | {w[0]:9.1f} {w[1]:6.1f}")
    print("\n3. roles and lines. through = walk_through_cost() with the line laid along the middle of a block; loud = px across at which the peak meets the fall (far lane 32, way across 112)")
    for r in rows:
        k=K[r.n]; m=(r.through(1,6)/(2*r.b/WALK)+6)
        st=2*(ACROSS.furthest(2*r.b)/2)/(2*r.b)
        print(f"   {r.n:22s} {r.role:9s} peak {r.i:5.1f} -> {r.i*k:5.1f}  through {r.through(1,6):6.1f} -> {r.through(k,5.4,st):6.1f} (plan's 48)  loud {r.loud(1,6):6.1f} -> {r.loud(k,5.4):6.1f}  mean {m:5.1f} -> {(m*k):5.1f} (runs past at 28.3)")
    print("\n4. furthest px heard along a street, today and with the shape, and the telegraph a standing or moving row owes")
    for r in rows:
        e=min(.5,r.v/500); S=1/(1-e); esc=(r.b if r.v>WALK else r.b-r.a)*S
        print(f"   {r.n:22s} reach {r.b:5.0f} forward {r.b*S:5.0f} -> {max(ACROSS.furthest(r.b*S),UP.furthest(r.b*S)):5.0f}   owes {esc/WALK:5.2f} -> {max(ACROSS.furthest(esc),UP.furthest(esc))/WALK:5.2f} s")
    print("\n5. share of a period in which a standing row is heard on its own sidewalk (its middle line)")
    for n in ("homeless_yeller","busker","dog_walker","schoolchildren","poster_crew","leaf_blower"):
        r=next(x for x in rows if x.n==n)
        def cover(g):
            N=1120; per=g.b+g.s; c=0
            for i in range(16):
                x0=g.b*(i+.5)/16
                c+=sum(abs(g.at(x0-per/2+per*(j+.5)/N)-g.at(x0))<r.b for j in range(N))/N
            return c/16
        print(f"   {n:18s} today {cover(TODAY):.0%}  circle kept {cover(PLAIN):.0%}  shape across {cover(ACROSS):.0%}  up {cover(UP):.0%}")
