"""Opus round-2 probe: what a field costs when it is kept, stretched, or scaled in proportion.

Arithmetic over docs/COSTS.md's geometry table and Field.falloff() (intensity * (1 - t^2) between the
inner and outer radius, full inside the inner). Run: python3 -I r2_noise.py <docs/COSTS.md>
A standing disc is assumed (no ellipse, no pursuit, no swell), so it ranks and compares; docs/COSTS.md
after a change is the measurement. walk_through = at full emission through the centre (the number
EventScheduler.WALL_WORTH_OF_COST, 48, is held against). pass = the same walk with a pulsing row at its
mean (0.625), d px beside its centre.
"""
import math
import sys

WALK, WALL, FAR_MID, FAR_COL = 92.0, 48.0, 128.0, 112.0
rows = []
on = False
for line in open(sys.argv[1]):
    if line.startswith("## Geometry"):
        on = True
        continue
    if on and line.startswith("## "):
        break
    c = [x.strip() for x in line.split("|")]
    if on and len(c) > 11 and c[1] not in ("id", "") and not c[1].startswith("-"):
        f = lambda s: None if s == "—" else float(s)
        rows.append(dict(id=c[1], role=c[2], i=f(c[3]), ci=f(c[4]), cr=f(c[5]), inner=f(c[6]),
                         outer=f(c[7]), pulse=f(c[8]), cost=f(c[11])))


def fall(d, i, a, b):
    if d <= a:
        return i
    if d >= b:
        return 0.0
    t = (d - a) / (b - a)
    return i * (1 - t * t)


def walk(r, d, decay, rs=1.0, ps=1.0, mean=False):
    inner, outer, n, tot = r["inner"] * rs, r["outer"] * rs, 4000, 0.0
    if d >= outer:
        return 0.0
    half = math.sqrt(outer * outer - d * d)
    pm = 0.625 if (mean and r["pulse"]) else 1.0
    for k in range(n):
        x = -half + 2 * half * (k + 0.5) / n
        q = math.hypot(x, d)
        e = fall(q, r["i"] * ps, inner, outer)
        if r["ci"]:
            e = max(e, fall(q, r["ci"] * ps, inner, r["cr"] * rs))
        tot += e * pm
    return (tot / n - decay) * 2 * half / WALK


print(len(rows), "rows")
print("\n1. walk_through_cost against the wall line of 48 (EventScheduler.WALL_WORTH_OF_COST)")
print("   (the table's own number + the change worked out here)")
for name, rs, ps, dec in (("radii kept, fall 5.1 (the draft)", 1, 1, 5.1), ("radii kept, fall 4.5", 1, 1, 4.5),
                          ("radii x4/3, peak kept, fall 5.1", 4 / 3, 1, 5.1),
                          ("radii x4/3, peak x3/4, fall 5.1", 4 / 3, .75, 5.1),
                          ("radii x4/3, peak x3/4, fall 4.5", 4 / 3, .75, 4.5)):
    cross = []
    for r in rows:
        new = r["cost"] + walk(r, 0, dec, rs, ps) - walk(r, 0, 6.0)
        if (new >= WALL) != (r["cost"] >= WALL):
            cross.append("%s %.1f -> %.1f (%s)" % (r["id"], r["cost"], new, r["role"]))
    print("  ", name, "| rows that change side:", "; ".join(cross) or "none")

print("\n2. one pass at the same lane (20 px) and on the far sidewalk's middle (128 px), pulse at its mean")
print("   %-18s %15s %15s %15s %15s" % ("row", "today", "kept, 5.1", "x4/3, 5.1", "x4/3 x3/4, 5.1"))
for id_ in ("busker", "homeless_yeller", "loudspeaker", "leaf_blower", "ice_cream_van", "protest",
            "curfew_announce", "police_patrol", "reversing_lorry", "firefight"):
    r = next(x for x in rows if x["id"] == id_)
    out = []
    for rs, ps, dec in ((1, 1, 6.0), (1, 1, 5.1), (4 / 3, 1, 5.1), (4 / 3, .75, 5.1)):
        out.append("%6.1f /%6.1f" % (walk(r, 20, dec, rs, ps, True), walk(r, 128, dec, rs, ps, True)))
    print("   %-18s %15s %15s %15s %15s" % (id_, *out))

reach = [r for r in rows if r["outer"] > FAR_MID]
short = [r for r in rows if r["outer"] <= FAR_MID]
print("\n3. the far sidewalk: %d rows reach its middle (128 px) today, %d stop short" % (len(reach), len(short)))
loud = [r for r in short if r["i"] > 0]
print("   stop short and emit:", ", ".join("%s %g->%.0f" % (r["id"], r["outer"], r["outer"] * 4 / 3) for r in loud))
print("   of these reach 128 at x4/3:", ", ".join(r["id"] for r in loud if r["outer"] * 4 / 3 > FAR_MID))
silent = [r for r in rows if r["i"] == 0]
print("   rows that emit nothing at their middle (intensity 0):", len(silent), "| reach across today:",
      ", ".join(r["id"] for r in silent if r["outer"] > FAR_MID))
snd = [r for r in reach if r["i"] > 0]
print("   reach across and emit:", len(snd), ", ".join("%s %g->%.0f" % (r["id"], r["outer"], r["outer"] * 4 / 3) for r in snd))

print("\n4. the proposal: rows that sound at a place or along a street and already reach the far sidewalk: outer radius x4/3,")
print("   peak x0.8, inner x4/3 (kept where the core ends the day), fall 5.1; against the draft's radii kept, fall 5.1")
print("   %-18s %9s | %17s %17s %17s | %s" % ("row", "outer", "pass 20 px", "pass 128 px", "walk_through", "share of a period"))
NAMES = ("homeless_yeller", "busker", "leaf_blower", "ice_cream_van", "loudspeaker", "curfew_announce", "protest",
         "police_patrol", "military_convoy", "abduction", "night_raid", "fire_truck", "firefight", "reversing_lorry")
for id_ in NAMES:
    r = dict(next(x for x in rows if x["id"] == id_))
    lethal = id_ in ("firefight", "reversing_lorry")
    n = dict(r, outer=r["outer"] * 4 / 3, inner=r["inner"] * (1 if lethal else 4 / 3), i=r["i"] * .8,
             ci=r["ci"] * .8 if r["ci"] else None, cr=r["cr"] * 4 / 3 if r["cr"] else None)
    w = r["cost"] - walk(r, 0, 6.0)
    print("   %-18s %3g->%3.0f | %5.1f %5.1f %5.1f | %5.1f %5.1f %5.1f | %5.1f %5.1f %5.1f %s | %.0f%% %.0f%% %.0f%%" % (
        id_, r["outer"], n["outer"],
        walk(r, 20, 6, mean=True), walk(r, 20, 5.1, mean=True), walk(n, 20, 5.1, mean=True),
        walk(r, 128, 6, mean=True), walk(r, 128, 5.1, mean=True), walk(n, 128, 5.1, mean=True),
        r["cost"], w + walk(r, 0, 5.1), w + walk(n, 0, 5.1),
        "SIDE" if (w + walk(n, 0, 5.1) >= WALL) != (r["cost"] >= WALL) else "",
        200 * r["outer"] / 448, 200 * r["outer"] / 592, 200 * n["outer"] / 592))
print("   each triple: today, the draft (kept, 5.1), the proposal")
