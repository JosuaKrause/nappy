"""Fable round-3 probe: what the bar's fall and the scaled reaches do to the three lines the code
holds a row against. Arithmetic on docs/COSTS.md's geometry table; no Godot.

Run: python3 -I r3_checks.py <docs/COSTS.md>

The lines (main at 3b96351b8):
- EventScheduler.WALL_WORTH_OF_COST, 48: walk_through_cost() at or over it makes a row a wall
  (EventScheduler.role_for()). walk_through_cost() = (mean emission on the line - the fall) * 2R / 92,
  so the fall alone moves it by exactly (6.0 - fall) * 2R / 92.
- EventDef._THE_FAR_LANE, 32 px: a standing row whose line_reach() (where its peak emission crosses
  the fall, FieldSpec._band_crossing()) is 32 or more leaves no line along a sidewalk and is a wall
  (EventScheduler.leaves_no_line_along_a_sidewalk()).
- EventDef.WAY_ACROSS_REACH_BOUND, 112 px: a row slower than she walks that is sent ahead of her or
  comes down her line must keep its line_reach() under it (EventDef.validate()).
- the hints (SeenThings._case_of()): a row whose peak is over the fall is "loud" where it reaches.
The telegraph: a standing row owes (outer - inner) / 92 s (Tuning.required_telegraph_time()).
"""
import math
import sys

WALK = 92.0
SCALED = ("homeless_yeller", "busker", "leaf_blower", "ice_cream_van", "loudspeaker", "curfew_announce",
          "protest", "police_patrol", "military_convoy", "abduction", "night_raid", "fire_truck",
          "firefight", "reversing_lorry")
CORE_IS_A_BODYS = ("firefight", "reversing_lorry")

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
                         outer=f(c[7]), speed=f(c[10]), cost=f(c[11])))


def crossing(peak, inner, outer, rate):
    if peak is None or peak <= rate or outer <= inner:
        return 0.0
    return inner + math.sqrt(1.0 - rate / peak) * (outer - inner)


def line_reach(r, rate):
    return max(crossing(r["i"], r["inner"], r["outer"], rate),
               crossing(r["ci"], r["inner"], r["cr"], rate) if r["cr"] else 0.0)


def scaled(r):
    if r["id"] not in SCALED:
        return r
    keep_inner = r["id"] in CORE_IS_A_BODYS
    return dict(r, outer=r["outer"] * 4 / 3, inner=r["inner"] * (1 if keep_inner else 4 / 3),
                i=r["i"] * 0.8, ci=r["ci"] * 0.8 if r["ci"] else None,
                cr=r["cr"] * 4 / 3 if r["cr"] else None)


print("1. the fall alone: walk_through_cost() of every row within 8 points of the line of 48")
print("   %-22s %9s %8s %8s %8s %8s" % ("row", "role", "at 6.0", "at 5.1", "at 4.75", "at 4.5"))
for r in rows:
    span = 2 * r["outer"] / WALK
    costs = [r["cost"] + (6.0 - f) * span for f in (6.0, 5.1, 4.75, 4.5)]
    if any(40 <= c <= 56 for c in costs):
        marks = ["%8.1f%s" % (c, "*" if (c >= 48) != (r["cost"] >= 48) else " ") for c in costs]
        print("   %-22s %9s %s" % (r["id"], r["role"], "".join(marks)))
print("   * = on the other side of 48 than today")

print("\n2. line_reach() (px from its centre where the peak emission crosses the fall), rows that emit")
print("   %-22s %9s %7s %7s %7s %7s | %s" % ("row", "role", "6.0", "5.1", "4.75", "4.5", "5.1 with the 14 rows scaled"))
flips = []
for r in rows:
    if not r["i"] and not r["ci"]:
        continue
    at = [line_reach(r, f) for f in (6.0, 5.1, 4.75, 4.5)]
    s = line_reach(scaled(r), 5.1)
    note = []
    for name, line in (("the far lane, 32", 32.0), ("the way across, 112", 112.0)):
        for f, v in zip((5.1, 4.75, 4.5), at[1:]):
            if (v >= line) != (at[0] >= line):
                note.append("crosses %s at a fall of %s" % (name, f))
                break
        if r["id"] in SCALED and (s >= line) != (at[0] >= line):
            note.append("scaled, crosses %s" % name)
    print("   %-22s %9s %7.1f %7.1f %7.1f %7.1f | %7.1f  %s" % (
        r["id"], r["role"], at[0], at[1], at[2], at[3], s, "; ".join(note)))
    if note:
        flips.append((r["id"], note))
print("   rows that cross a line:", "; ".join("%s (%s)" % (i, ", ".join(n)) for i, n in flips) or "none")

print("\n3. a peak between the falls: rows the hints stop calling quiet (peak <= 6.0 and > the new fall)")
for f in (5.1, 4.75, 4.5):
    print("   fall %s:" % f, ", ".join("%s %.1f" % (r["id"], r["i"]) for r in rows
                                        if r["i"] and f < r["i"] <= 6.0) or "none")
print("   the nearest peak under 5.1:", max((r["i"], r["id"]) for r in rows if r["i"] and r["i"] <= 5.1))

print("\n4. the telegraph a standing row owes, (outer - inner) / 92 s, for the 14 rows if scaled")
print("   (a row faster than she walks owes its whole outer radius times its forward stretch instead)")
for r in rows:
    if r["id"] in SCALED:
        n = scaled(r)
        fast = (r["speed"] or 0) > WALK
        a = r["outer"] if fast else r["outer"] - r["inner"]
        b = n["outer"] if fast else n["outer"] - n["inner"]
        print("   %-18s %s %5.2f s -> %5.2f s%s" % (r["id"], "fast " if fast else "stand", a / WALK, b / WALK,
                                                   " (times its forward stretch)" if fast else ""))

print("\n5. the widest field against the stream radius (Tuning.EVENT_STREAM_RADIUS, 900 px)")
w = max(rows, key=lambda r: r["outer"])
ws = max((scaled(r) for r in rows), key=lambda r: r["outer"])
print("   today %s %.0f; with the 14 rows scaled %s %.0f (a moving row reaches up to twice its radius ahead at the cap)" % (
    w["id"], w["outer"], ws["id"], ws["outer"]))
for r in rows:
    if r["id"] in SCALED and (r["speed"] or 0) > 0:
        n = scaled(r)
        print("   moving and scaled: %-16s %.0f px at %.0f px/s" % (r["id"], n["outer"], r["speed"]))
