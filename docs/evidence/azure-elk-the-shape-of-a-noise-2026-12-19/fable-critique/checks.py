"""Checks of the Opus plan's arithmetic, over its own noise.py (copied beside this file). Usage: checks.py <checkout>"""
import math, sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import noise as N
R = {r.n: r for r in N.rows}
WALK = 92.0

print("1. the protest's cost through its middle by which street the line is laid along (wall line 48)")
p = R["protest"]
for name, g in (("street across (junctions 224)", N.ACROSS), ("street up (junctions 192)", N.UP)):
    st = g.furthest(2 * p.b) / (2 * p.b)
    print("  ", name, "stretch %.3f" % st, " ".join("k=%.2f: %.1f" % (k, p.through(k, 5.4, st)) for k in (.87, .88, .89, .90)))
# a line through a protest standing in the middle of a junction, both ways
def px_each_way(half_street, r):  # r noise px from the junction's middle
    return half_street + (r - half_street) / .8
for name, half in (("in a junction, along the street across", 112), ("in a junction, along the street up", 96)):
    st = px_each_way(half, p.b) / p.b
    print("  ", name, "stretch %.3f" % st, " ".join("k=%.2f: %.1f" % (k, p.through(k, 5.4, st)) for k in (.87, .88, .89, .90)))
# the line "down the middle of a block", as the plan's text has it
half_px = 160 + (p.b - 128)  # 160 px of block count 128, the rest is street
print("   centred on the middle of a block: stretch %.3f" % (half_px / p.b), " ".join("k=%.2f: %.1f" % (k, p.through(k, 5.4, half_px / p.b)) for k in (.87, .88, .89, .90)))

print("\n2. a core that ends the day is a plain circle (the plan's section 3): what the telegraph owes then")
for n in ("reversing_lorry", "firefight"):
    r = R[n]
    for name, g in (("across", N.ACROSS), ("up", N.UP)):
        band_all_noise = g.furthest(r.b - r.a)
        band_plain_core = g.furthest(r.b) - r.a
        print("   %-16s %-6s band in noise px %.1f px -> %.2f s; outer in noise px less a plain core %.1f px -> %.2f s; today %.2f s"
              % (n, name, band_all_noise, 2 * band_all_noise / WALK, band_plain_core, 2 * band_plain_core / WALK, 2 * (r.b - r.a) / WALK))

print("\n3. FarSidewalk.pass_net_beside() with its bounds left at +-heard_within() px (as main has them) against the whole stretch heard")
print("   a standing row in the middle of a block of a street across, the far sidewalk's middle (128 px), fall 5.4, the plan's peak factor")
K = dict(homeless_yeller=.869, busker=.870, leaf_blower=.857, loudspeaker=.874, curfew_announce=.863, ice_cream_van=.880,
         night_raid=.887, reversing_lorry=.875, protest=.89, firefight=.894)
STEP = 8.0
def far_net(r, k, g, x0, bound):
    net, px = 0.0, x0 - bound
    while px <= x0 + bound:
        near = min(max(px, x0 - r.h), x0 + r.h)
        d = math.hypot(g.at(px) - g.at(near), 128.0)
        f = r.em(d, k)
        if f > 0: net += (f * r.mean() - 5.4) * STEP / WALK
        px += STEP
    return net
for n, k in K.items():
    r = R[n]
    for x0 in (160.0, 300.0):
        whole = far_net(r, k, N.ACROSS, x0, 2 * r.b)
        cut = far_net(r, k, N.ACROSS, x0, r.b)
        print("   %-16s at %3.0f px of its block: whole %6.1f   cut at +-%3.0f px %6.1f   %s" % (n, x0, whole, r.b, cut,
              "SIGN CHANGES" if (whole > 0) != (cut > 0) else ""))

print("\n4. how far along its own sidewalk a standing row is heard, by where in its block it stands (block 0..320, then a street of 224)")
def edge(g, x, s, r):
    lo, hi = 0.0, 1200.0
    for _ in range(50):
        m = (lo + hi) / 2
        if abs(g.at(x + s * m) - g.at(x)) < r: lo = m
        else: hi = m
    return lo
for n in ("dog_walker", "homeless_yeller", "curfew_announce", "night_raid"):
    r = R[n]
    print("   %-16s" % n, "  ".join("at %3d: %3.0f W %3.0f E" % (x, edge(N.ACROSS, x, -1, r.b), edge(N.ACROSS, x, 1, r.b)) for x in (0, 80, 160, 240, 320, 432)))

print("\n5. the share of a period a row covers on its own sidewalk against the period's growth")
for name, g, per0 in (("across", N.ACROSS, 448), ("up", N.UP, 448)):
    per = g.b + g.s
    print("   street %-6s period %d px (x%.3f of today's 448); to a noise %d px (x%.3f); mean stretch along %.3f"
          % (name, per, per / 448, g.b * g.w + g.s, (g.b * g.w + g.s) / 448, per / (g.b * g.w + g.s)))

print("\n6. the silent stretch of a period on her own sidewalk, px, for the man who shouts (reach 210 each way)")
for name, per, heard in (("today", 448, 420), ("Opus, street across (mean)", 544, None), ("6/5 along", 544, 504)):
    if heard is None:
        g = N.ACROSS; tot = 0
        for i in range(64):
            x0 = g.b * (i + .5) / 64; tot += edge(g, x0, -1, 210) + edge(g, x0, 1, 210)
        heard = tot / 64
    print("   %-28s heard %5.0f of %d px, silent %4.0f px = %.2f s of walking" % (name, heard, per, max(0, per - heard), max(0, per - heard) / WALK))
