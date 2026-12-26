"""Probe t3 (the amendment for a block of 10): the noise arithmetic of the plan's 4.2 and 4.4 at the
block of 10's factors. Built on the plan's r2_noise.py, r3_checks.py and r4_checks.py, with the
radius factor, the peak factor and the bar's fall as arguments. Arithmetic on docs/COSTS.md's
geometry table and Field.falloff(); no Godot. A standing disc, a pulsing row at its mean (0.625):
it compares, the cost table (tools/cost-table.sh) measures.

Run:  python3 -I t3_noise_at_10.py <docs/COSTS.md> <radius factor> <peak factor> <fall> <mean period px>
      (the amendment: 1.2 0.88 5.4 528; the plan at a block of 12: 1.3333 0.8 5.1 592)
"""
import math
import sys

WALK, RUN, WALL, FAR_MID = 92.0, 168.0, 48.0, 128.0
FROM_RUNNING, DECAY_RUNNING = 14.0, 0.5  # Baby.EXCITEMENT_FROM_RUNNING, Baby.EXCITEMENT_DECAY_RUNNING
S, P, F, PERIOD = float(sys.argv[2]), float(sys.argv[3]), float(sys.argv[4]), float(sys.argv[5])
SCALED = ("homeless_yeller", "busker", "leaf_blower", "ice_cream_van", "loudspeaker", "curfew_announce",
          "protest", "police_patrol", "military_convoy", "abduction", "night_raid", "fire_truck",
          "firefight", "reversing_lorry")
DEADLY = ("firefight", "reversing_lorry")
PURSUES = ("alley_robbery", "robber_giving_chase", "van_guard_giving_chase", "policeman_giving_chase",
           "guardsman_giving_chase", "masked_pursuer", "door_guard", "charging_dog")

rows, on = [], False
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
                         outer=f(c[7]), pulse=f(c[8]), speed=f(c[10]) or 0.0, cost=f(c[11])))


def fall(d, i, a, b):
    if d <= a:
        return i
    if d >= b:
        return 0.0
    t = (d - a) / (b - a)
    return i * (1 - t * t)


def walk(r, d, decay, mean=False):
    inner, outer, n, tot = r["inner"], r["outer"], 4000, 0.0
    if d >= outer:
        return 0.0
    half = math.sqrt(outer * outer - d * d)
    pm = 0.625 if (mean and r["pulse"]) else 1.0
    for k in range(n):
        x = -half + 2 * half * (k + 0.5) / n
        q = math.hypot(x, d)
        e = fall(q, r["i"], inner, outer)
        if r["ci"]:
            e = max(e, fall(q, r["ci"], inner, r["cr"]))
        tot += e * pm
    return (tot / n - decay) * 2 * half / WALK


def scaled(r, s=None, p=None):
    s = S if s is None else s
    p = P if p is None else p
    if r["id"] not in SCALED:
        return r
    keep_inner = r["id"] in DEADLY
    return dict(r, outer=r["outer"] * s, inner=r["inner"] * (1 if keep_inner else s), i=r["i"] * p,
                ci=r["ci"] * p if r["ci"] else None, cr=r["cr"] * s if r["cr"] else None)


def crossing(peak, inner, outer, rate):
    if peak is None or peak <= rate or outer <= inner:
        return 0.0
    return inner + math.sqrt(1.0 - rate / peak) * (outer - inner)


def line_reach(r, rate):
    return max(crossing(r["i"], r["inner"], r["outer"], rate),
               crossing(r["ci"], r["inner"], r["cr"], rate) if r["cr"] else 0.0)


print("%d rows; radii x%.4g, peaks x%.3g, the bar's fall %.3g (6.0 today), a mean period of %.0f px (448 today)" % (
    len(rows), S, P, F, PERIOD))

print("\n1. the fall alone: rows whose walk_through_cost() changes side of the wall line of 48 (EventScheduler.WALL_WORTH_OF_COST)")
cross = []
near = []
for r in rows:
    new = r["cost"] + (6.0 - F) * 2 * r["outer"] / WALK
    if (new >= WALL) != (r["cost"] >= WALL):
        cross.append("%s %.1f -> %.1f (%s)" % (r["id"], r["cost"], new, r["role"]))
    if 40 <= r["cost"] <= 56 or 40 <= new <= 56:
        near.append("%s %.1f -> %.1f (%s)" % (r["id"], r["cost"], new, r["role"]))
print("   change side:", "; ".join(cross) or "none")
print("   within 8 points of the line:", "; ".join(near))

print("\n2. the 14 rows: today | radii kept at the new fall | radii and peaks scaled at the new fall")
print("   %-18s %9s | %17s | %17s | %17s | %s" % ("row", "outer", "pass 20 px", "pass 128 px", "walk_through", "share of a period"))
exact = []
for id_ in SCALED:
    r = next(x for x in rows if x["id"] == id_)
    n = scaled(r)
    w = r["cost"] - walk(r, 0, 6.0)
    through = w + walk(n, 0, F)
    side = "SIDE" if (through >= WALL) != (r["cost"] >= WALL) else ""
    print("   %-18s %3g->%3.0f | %5.1f %5.1f %5.1f | %5.1f %5.1f %5.1f | %5.1f %5.1f %5.1f %s | %.0f%% %.0f%% %.0f%%" % (
        id_, r["outer"], n["outer"],
        walk(r, 20, 6, True), walk(r, 20, F, True), walk(n, 20, F, True),
        walk(r, 128, 6, True), walk(r, 128, F, True), walk(n, 128, F, True),
        r["cost"], w + walk(r, 0, F), through, side,
        200 * r["outer"] / 448, 200 * r["outer"] / PERIOD, 200 * n["outer"] / PERIOD))
    # the peak factor at which this row's pass at 20 px costs what it costs today
    target = walk(r, 20, 6, True)
    lo, hi = 0.5, 1.2
    for _ in range(40):
        mid = (lo + hi) / 2
        if walk(scaled(r, S, mid), 20, F, True) < target:
            lo = mid
        else:
            hi = mid
    exact.append((id_, (lo + hi) / 2))
print("   the peak factor at which each row's pass at 20 px costs what it costs today: " + ", ".join("%s %.2f" % e for e in exact))
vals = sorted(v for _, v in exact)
print("   least %.2f, median %.2f, most %.2f" % (vals[0], vals[len(vals) // 2], vals[-1]))

print("\n3. the far sidewalk's middle (128 px from the middle of hers on a street across)")
emit = [r for r in rows if (r["i"] or 0) > 0]
reach = [r for r in emit if r["outer"] > FAR_MID]
short = [r for r in emit if r["outer"] <= FAR_MID]
print("   %d rows make noise; %d reach it today, %d stop short" % (len(emit), len(reach), len(short)))
would = [r for r in short if r["outer"] * S > FAR_MID]
print("   of those that stop short, %d would reach it at x%.4g: %s" % (len(would), S, ", ".join("%s %g->%.0f" % (r["id"], r["outer"], r["outer"] * S) for r in would)))
print("   and stay short: %s" % ", ".join("%s %g->%.0f" % (r["id"], r["outer"], r["outer"] * S) for r in short if r["outer"] * S <= FAR_MID))
kept_reach = [r["id"] for r in reach if r["id"] not in SCALED]
print("   reach it today and are kept (%d): %s" % (len(kept_reach), ", ".join(kept_reach)))

print("\n4. line_reach() (where the peak emission crosses the fall) against the far lane's 32 px and the way across's 112 px")
print("   %-22s %9s %7s %7s | %7s  %s" % ("row", "role", "6.0", "%.3g" % F, "scaled", ""))
for r in rows:
    if not r["i"] and not r["ci"]:
        continue
    a, b, s = line_reach(r, 6.0), line_reach(r, F), line_reach(scaled(r), F)
    note = []
    for name, line in (("the far lane, 32", 32.0), ("the way across, 112", 112.0)):
        if (b >= line) != (a >= line):
            note.append("the fall alone crosses %s" % name)
        if r["id"] in SCALED and (s >= line) != (a >= line):
            note.append("scaled, crosses %s" % name)
    if note or 24 <= a <= 40 or 96 <= a <= 124:
        print("   %-22s %9s %7.1f %7.1f | %7.1f  %s" % (r["id"], r["role"], a, b, s, "; ".join(note)))
dog = next(x for x in rows if x["id"] == "dog_walker")
print("   the dog walker, were it scaled: %.1f px at x%.4g (the bound is 112)" % (
    line_reach(dict(dog, outer=dog["outer"] * S, inner=dog["inner"] * S, i=dog["i"] * P), F), S))
print("   peaks between the falls (the hints call a row loud where its peak is over the fall): " + (
    ", ".join("%s %.1f" % (r["id"], r["i"]) for r in rows if r["i"] and F < r["i"] <= 6.0) or "none"))
under = max((r["i"], r["id"]) for r in rows if r["i"] and r["i"] <= F)
print("   the nearest peak under the new fall: %s %.1f" % (under[1], under[0]))
cart = next(x for x in rows if x["id"] == "food_cart")
lo, hi = 3.0, 6.0
for _ in range(40):
    mid = (lo + hi) / 2
    if line_reach(cart, mid) >= 32.0:
        lo = mid
    else:
        hi = mid
print("   the food cart's reach is %.1f px at the new fall and crosses 32 at a fall of %.2f" % (line_reach(cart, F), lo))
yeller = next(r for r in rows if r["id"] == "homeless_yeller")
print("   the man who shouts: a loud reach of %.0f px today, %.0f at the new fall with his radius kept, %.0f scaled"
      % (line_reach(yeller, 6.0), line_reach(yeller, F), line_reach(scaled(yeller), F)))

print("\n5. running against walking through a row (tests/test_events_costs.gd), and the cyclist's pinned pass")
thr = lambda f: (WALK * (FROM_RUNNING - DECAY_RUNNING) + RUN * f) / (RUN - WALK)
print("   a row is cheaper to run through where its mean emission on the line is over %.1f at a fall of 6.0, %.1f at %.3g" % (thr(6.0), thr(F), F))
for r in rows:
    if r["id"] in PURSUES or r["id"] == "car_accident":
        continue
    R = r["outer"]
    mean = r["cost"] / (2 * R / WALK) + 6.0
    m = mean * P if r["id"] in SCALED else mean
    if thr(F) - m < 3.0:
        flips = (m > thr(F)) != (mean > thr(6.0))
        print("   %-18s mean %5.1f today, %5.1f then%s" % (r["id"], mean, m, "  << crosses" if flips else ""))
dogrow = next(x for x in rows if x["id"] == "loose_dog")
mean = dogrow["cost"] / (2 * dogrow["outer"] / WALK) + 6.0
print("   the loose dog: peak %.0f, mean %.1f; under the line at a peak of %.1f or less" % (dogrow["i"], mean, dogrow["i"] * thr(F) / mean))
cyc = next(x for x in rows if x["id"] == "cyclist")
inside = 2 * cyc["outer"] / WALK
dose = 16.0 + 6.0 * inside
print("   the cyclist's full pass: 16.0 at 6.0, %.1f at %.3g; 16.0 again at a peak of %.1f (%.0f today)" % (
    dose - F * inside, F, cyc["i"] * (16.0 + F * inside) / dose, cyc["i"]))

print("\n6. the telegraph each scaled row owes (Tuning.required_telegraph_time(): the band, or the whole radius of a row faster")
print("   than she walks, times a moving field's stretch, twice where the core ends the day), and its forward reach")
widest = 0.0
for r in rows:
    if r["id"] in SCALED:
        s = 1 / (1 - min(0.5, r["speed"] / 500))
        m = 2 if r["id"] in DEADLY else 1
        owed = lambda i, o: (o if r["speed"] > WALK else o - i) * s * m / WALK
        ni = r["inner"] * (1 if r["id"] in DEADLY else S)
        widest = max(widest, r["outer"] * S * s)
        print("   %-18s %5.2f s -> %5.2f s   forward reach %4.0f -> %4.0f px%s" % (
            r["id"], owed(r["inner"], r["outer"]), owed(ni, r["outer"] * S), r["outer"] * s, r["outer"] * S * s,
            "  (x2, deadly core)" if m == 2 else ""))
print("   the widest forward reach, %.0f px, against the events' stream of 900 (Tuning.EVENT_STREAM_RADIUS)" % widest)
