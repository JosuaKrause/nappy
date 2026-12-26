"""Opus round-4 probe: two lines a lower bar's fall meets that the plan did not name, and the
telegraphs with the stretch a moving field adds and the double a deadly core owes.
Arithmetic on docs/COSTS.md's geometry table; no Godot.   python3 -I r4_checks.py <docs/COSTS.md>

1. Running against walking through a row (tests/test_events_costs.gd): running must cost more for every
   row but car_accident. mean = walk_through_cost() / (2R/92) + fall; running = (mean - decay running + from running) x 2R/168, with
   Baby's own rates, passed below.
2. The cyclist's pinned full pass (the same suite: 16.0, within 0.1).
3. Tuning.required_telegraph_time(): band or whole radius, times Field.scale(e) = 1 / (1 - speed / 500,
   at most 0.5), times 2 where its core ends the day.
"""
import sys
WALK, RUN = 92.0, 168.0
FROM_RUNNING, DECAY_RUNNING = float(sys.argv[2]), float(sys.argv[3])
SCALED = ("homeless_yeller", "busker", "leaf_blower", "ice_cream_van", "loudspeaker", "curfew_announce",
          "protest", "police_patrol", "military_convoy", "abduction", "night_raid", "fire_truck",
          "firefight", "reversing_lorry")
DEADLY = ("firefight", "reversing_lorry")
PURSUES = ("alley_robbery", "robber_giving_chase", "van_guard_giving_chase", "policeman_giving_chase",
           "guardsman_giving_chase", "masked_pursuer", "door_guard", "charging_dog")
rows, on = [], False
for line in open(sys.argv[1]):
    if line.startswith("## Geometry"):
        on = True; continue
    if on and line.startswith("## "):
        break
    c = [x.strip() for x in line.split("|")]
    if on and len(c) > 11 and c[1] not in ("id", "") and not c[1].startswith("-"):
        f = lambda s: None if s == "—" else float(s)
        rows.append(dict(id=c[1], inner=f(c[6]), outer=f(c[7]), speed=f(c[10]) or 0.0, cost=f(c[11])))

print("1. running less walking through the middle, in points (over 0: running costs more, as the suite holds)")
print("   fall 6.0 today; fall 5.1 with the row kept; fall 5.1 with the 14 rows' mean x0.8 and radius x4/3")
def margin(mean, R, fall):
    return (mean - DECAY_RUNNING + FROM_RUNNING) * 2 * R / RUN - (mean - fall) * 2 * R / WALK
for r in rows:
    if r["id"] in PURSUES: continue
    R = r["outer"]; mean = r["cost"] / (2 * R / WALK) + 6.0
    a, b = margin(mean, R, 6.0), margin(mean, R, 5.1)
    c = margin(mean * 0.8, R * 4 / 3, 5.1) if r["id"] in SCALED else None
    if min(a, b, c if c is not None else 99) < 12:
        print("   %-18s mean %5.1f  %7.1f %7.1f %s" % (r["id"], mean, a, b, "%7.1f" % c if c is not None else "      -"))
thr = lambda fall: (WALK * (FROM_RUNNING - DECAY_RUNNING) + RUN * fall) / (RUN - WALK)
print("   a row is cheaper to run through where its mean emission is over %.1f at a fall of 6.0, %.1f at 5.1" % (thr(6.0), thr(5.1)))
print("2. the cyclist's full pass: 16.0 at 6.0, %.1f at 5.1" % (16.0 + 0.9 * 180 / WALK))
print("3. the telegraph owed, with the moving field's stretch and the double of a deadly core")
for r in rows:
    if r["id"] in SCALED:
        s = 1 / (1 - min(0.5, r["speed"] / 500)); m = 2 if r["id"] in DEADLY else 1
        def owed(i, o): return (o if r["speed"] > WALK else o - i) * s * m / WALK
        ni = r["inner"] * (1 if r["id"] in ("firefight", "reversing_lorry") else 4 / 3)
        print("   %-18s %5.2f s -> %5.2f s   forward reach %4.0f -> %4.0f px%s" % (r["id"], owed(r["inner"], r["outer"]),
              owed(ni, r["outer"] * 4 / 3), r["outer"] * s, r["outer"] * 4 / 3 * s, "  (x2, deadly core)" if m == 2 else ""))
