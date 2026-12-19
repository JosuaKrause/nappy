"""Probe of the design "the shape of a noise's reach" (azure-elk), the Fable planner's.

Arithmetic only, no Godot: the geometry table of docs/COSTS.md and Field.falloff()'s curve, as the
probe t3_noise_at_10.py of the plan of sandy-penguin has them (a standing source, a pulsing row at
the mean of its beat, 0.625), so its figures stand beside that plan's. The cost table
(tools/cost-table.sh) is the measurement; this compares.

The shape: a row's field is priced at the distance |(dx / sx, dy / sy)|, with (sx, sy) set by
where the thing stands: (S, 1) on a street running across between two junctions, (1, S) on one
running up, (S, S) in a junction box and off the streets. A pass along the street at `d` px across
from the thing is then today's pass at `d / s_across`, taking `s_along` times as long:

    net(d) = s_along * (dose_today(d / s_across) * peak_factor - fall * seconds_today(d / s_across))

Run:  python3 -I shape_numbers.py <docs/COSTS.md> <rows.out.txt of tests/probes/noise_shape_rows.gd>
"""
import math
import sys

WALK, WALL = 92.0, 48.0
S = 1.2            # the stretch along a street, the plan's 6/5
FALL_TODAY, FALL = 6.0, 5.4   # the bar's fall while walking, today and the plan's for a block of 10
FAR_ACROSS, FAR_UP = 128.0, 160.0  # her sidewalk's middle to the far one's: a street across, a street up at 7 tiles
PERIOD_TODAY, PERIOD_ACROSS = 448.0, 544.0
HALF_VIEW = 180.0  # Offscreen.min_boundary(), Tuning.VIEW_HALF_EXTENT.y
ECC_MAX, ECC_SPEED = 0.5, 500.0
FADE = 32.0        # one tile: the fade of the exception before a junction box

# The 14 rows the plan of sandy-penguin scales (its 4.4), and the rows it names as kept.
PLAN_SCALED = ("homeless_yeller", "busker", "leaf_blower", "ice_cream_van", "loudspeaker", "curfew_announce",
               "protest", "police_patrol", "military_convoy", "abduction", "night_raid", "fire_truck",
               "firefight", "reversing_lorry")
# Rows of the building (the escape's stairwell): they stand on the building's map, which has no streets.
INDOORS = ("masked_pursuer", "basement_steam")
PLAN_KEPT = ("dog_walker", "schoolchildren", "poster_crew", "cyclist", "loose_dog", "pigeon_flock",
             "cat_dash", "street_chase", "door_guard", "alley_robbery", "finale_explosion")


def geometry(path):
    rows, on = {}, False
    for line in open(path):
        if line.startswith("## Geometry"):
            on = True
            continue
        if on and line.startswith("## "):
            break
        c = [x.strip() for x in line.split("|")]
        if on and len(c) > 11 and c[1] not in ("id", "") and not c[1].startswith("-"):
            f = lambda s: None if s == "—" else float(s)
            rows[c[1]] = dict(id=c[1], role=c[2], i=f(c[3]), ci=f(c[4]), cr=f(c[5]), inner=f(c[6]),
                              outer=f(c[7]), pulse=f(c[8]), speed=f(c[10]) or 0.0, cost=f(c[11]))
    return rows


def catalogue(path):
    out, keys = {}, None
    for line in open(path):
        if not line.startswith("NS "):
            continue
        cells = line[3:].rstrip("\n").split("|")
        if keys is None:
            keys = cells
            continue
        out[cells[0]] = dict(zip(keys, cells))
    return out


def falloff(d, peak, inner, outer):
    if d <= inner:
        return peak
    if d >= outer:
        return 0.0
    t = (d - inner) / (outer - inner)
    return peak * (1 - t * t)


def emission(r, d, factor=1.0):
    e = falloff(d, r["i"] * factor, r["inner"], r["outer"])
    if r["ci"]:
        e = max(e, falloff(d, r["ci"] * factor, r["inner"], r["cr"]))
    return e


def dose_and_seconds(r, d, factor=1.0):
    """A walk past today's disc at `d` px from its middle: the points it lands and the seconds inside."""
    if d >= r["outer"]:
        return 0.0, 0.0
    half = math.sqrt(r["outer"] ** 2 - d * d)
    mean = 0.625 if r["pulse"] else 1.0
    n, total = 4000, 0.0
    for k in range(n):
        x = -half + 2 * half * (k + 0.5) / n
        total += emission(r, math.hypot(x, d), factor) * mean
    seconds = 2 * half / WALK
    return total / n * seconds, seconds


def net(r, d, fall, factor=1.0, along=1.0, across=1.0):
    dose, seconds = dose_and_seconds(r, d / across, factor)
    return along * (dose - fall * seconds)


def factor_for_todays_pass(r, d, along, across):
    """The peak factor at which the pass at `d` px costs under the shape what it costs today."""
    target = net(r, d, FALL_TODAY)
    lo, hi = 0.4, 1.3
    for _ in range(50):
        mid = (lo + hi) / 2
        if net(r, d, FALL, mid, along, across) < target:
            lo = mid
        else:
            hi = mid
    return (lo + hi) / 2


def crossing(peak, inner, outer, rate):
    if peak is None or peak <= rate or outer <= inner:
        return 0.0
    return inner + math.sqrt(1.0 - rate / peak) * (outer - inner)


def loud_reach(r, rate, factor=1.0):
    core = crossing(r["ci"] * factor, r["inner"], r["cr"], rate) if r["cr"] else 0.0
    return max(crossing(r["i"] * factor, r["inner"], r["outer"], rate), core)


def stands(c):
    """Where a row stands, read off the ground its catalogue row lists: 'street' where it lists a
    sidewalk or the road, 'placed' where it lists none (a mast, a door, a pursuer, a row of the
    building), else 'open' (a park, a square, a crossing, an alley)."""
    grounds = c["grounds"].split(",") if c["grounds"] else []
    if not grounds:
        return "placed"
    if any(g in ("SIDEWALK", "ROAD") for g in grounds):
        return "street"
    return "open"


def main():
    geo, cat = geometry(sys.argv[1]), catalogue(sys.argv[2])
    noisy = [geo[i] for i in cat if i in geo]
    missing = [i for i in cat if i not in geo]
    print("%d rows of the catalogue make a noise (a peak above zero)%s; stretch %.3g along, fall %.3g (%.3g today)" % (
        len(cat), ", %d of them not in the cost table (%s)" % (len(missing), ", ".join(missing)) if missing else "",
        S, FALL, FALL_TODAY))

    print("\n1. Both passes, today and with the shape on a street across (along x%.3g, across x1), the peak set"
          "\n   so that the pass at 20 px costs today's. * = a row the plan of sandy-penguin scales; k = one it names as kept."
          "\n   Left out: the 7 rows that chase her and the 2 of the building, which keep today's disc in this design."
          "\n   ~ = a row that waits for her: the cost table has no pass for it, so this arithmetic is all there is; the flock of"
          "\n   pigeons is priced here as one disc, which reads it far too wide (EventDef.emission_at() sums its birds)." % S)
    print("   %-24s %5s %5s | %6s %7s | %6s %6s %7s | %8s %8s | %s" % (
        "row", "outer", "peak", "20 now", "far now", "factor", "20 new", "far new", "thru now", "thru new", "share of a period now, new"))
    factors = {}
    for r in noisy:
        c = cat[r["id"]]
        if c["pursues"] == "true" or r["id"] in INDOORS:
            continue
        f = factor_for_todays_pass(r, 20.0, S, 1.0)
        factors[r["id"]] = f
        through_now = net(r, 0.0, FALL_TODAY)
        through_new = net(r, 0.0, FALL, f, S, 1.0)
        mark = "*" if r["id"] in PLAN_SCALED else ("k" if r["id"] in PLAN_KEPT else " ")
        if c["waits"] == "true":
            mark = "~"
        side = " SIDE" if (through_now >= WALL) != (through_new >= WALL) else ""
        print("  %s%-24s %5.0f %5.1f | %6.1f %7.1f | %6.3f %6.1f %7.1f | %8.1f %8.1f%s | %3.0f%% %3.0f%%" % (
            mark, r["id"], r["outer"], r["i"], net(r, 20.0, FALL_TODAY), net(r, FAR_ACROSS, FALL_TODAY),
            f, net(r, 20.0, FALL, f, S, 1.0), net(r, FAR_ACROSS, FALL, f, S, 1.0), through_now, through_new, side,
            200 * r["outer"] / PERIOD_TODAY, 200 * r["outer"] * S / PERIOD_ACROSS))
    vals = sorted(factors.values())
    print("   the peak factor: least %.3f, median %.3f, most %.3f" % (vals[0], vals[len(vals) // 2], vals[-1]))

    print("\n2. The same rows where the reach is x%.3g both ways (a junction box, a park, a square), each at its factor of section 1." % S)
    print("   %-24s %6s | %6s %7s | %8s %8s | %s" % ("row", "stands", "20 new", "far new", "thru now", "thru new", "the factor at which the pass at 20 px is today's here"))
    for r in noisy:
        c = cat[r["id"]]
        if c["pursues"] == "true" or r["id"] in INDOORS:
            continue
        f = factors[r["id"]]
        through_now = net(r, 0.0, FALL_TODAY)
        through_new = net(r, 0.0, FALL, f, S, S)
        side = " SIDE" if (through_now >= WALL) != (through_new >= WALL) else ""
        print("   %-24s %6s | %6.1f %7.1f | %8.1f %8.1f%s | %6.3f" % (
            r["id"], stands(c), net(r, 20.0, FALL, f, S, S), net(r, FAR_ACROSS, FALL, f, S, S),
            through_now, through_new, side, factor_for_todays_pass(r, 20.0, S, S)))

    print("\n3. The far sidewalk: which rows are heard at its middle (%.0f px on a street across, %.0f on one up at seven tiles)" % (FAR_ACROSS, FAR_UP))
    everything = [dict(id=i, outer=float(c["outer"])) for i, c in cat.items()]
    reach_now = [r for r in everything if r["outer"] > FAR_ACROSS]
    print("   today %d of %d are heard at %.0f px and %d stop short; with the shape, between two junctions, the same %d and %d" % (
        len(reach_now), len(everything), FAR_ACROSS, len(everything) - len(reach_now), len(reach_now), len(everything) - len(reach_now)))
    print("   on a street up at seven tiles %d are heard at %.0f px; no longer: %s" % (len([r for r in everything if r["outer"] > FAR_UP]), FAR_UP,
          ", ".join("%s %g" % (r["id"], r["outer"]) for r in everything if FAR_ACROSS < r["outer"] <= FAR_UP)))
    grown = [r for r in everything if r["outer"] <= FAR_ACROSS < r["outer"] * S]
    print("   every reach x%.3g (the plan's second option, and the shape inside a junction box): %d more would be heard %.0f px off: %s" % (S, len(grown), FAR_ACROSS,
          ", ".join("%s %g->%.0f" % (r["id"], r["outer"], r["outer"] * S) for r in grown)))

    print("\n4. The lines a reach is held against across the street (the level itself; the fall %.3g, each peak at its factor)" % FALL)
    print("   %-24s %9s %9s %9s  %s" % ("row", "loud now", "loud new", "x%.3g" % S, "(the far lane 32, the way across 112)"))
    for r in noisy:
        f = factors.get(r["id"], 1.0)
        a, b = loud_reach(r, FALL_TODAY), loud_reach(r, FALL, f)
        note = []
        for name, line in (("the far lane 32", 32.0), ("the way across 112", 112.0)):
            if (a >= line) != (b >= line):
                note.append("crosses %s" % name)
        if note or 24 <= a <= 40 or 90 <= a <= 124:
            print("   %-24s %9.1f %9.1f %9.1f  %s" % (r["id"], a, b, b * S, "; ".join(note)))
    print("   peaks at or under the fall today (never loud): " + ", ".join("%s %.1f" % (r["id"], r["i"]) for r in noisy if r["i"] <= FALL_TODAY))
    print("   peaks at or under the new fall at their factor: " + ", ".join(
        "%s %.1f" % (r["id"], r["i"] * factors.get(r["id"], 1.0)) for r in noisy if r["i"] * factors.get(r["id"], 1.0) <= FALL))

    print("\n5. The telegraph: the walk out of the field along its street (the band, or the whole reach of a row faster than she"
          "\n   walks, times the stretch ahead of a mover, twice where it ends the day), today and at x%.3g" % S)
    print("   %-24s %7s %7s %8s  %s" % ("row", "warns", "owes", "owes new", ""))
    short = []
    for i, c in cat.items():
        warns, owes = float(c["warning_time"]), float(c["minimum"])
        flat = c["warned_first"] == "true" or c["pursues"] == "true" or c["ambient"] == "true"
        unheld = c["mode"] == "2" and c["warned_first"] != "true"
        stretch_ahead = 1 / (1 - min(ECC_MAX, float(c["speed"]) / ECC_SPEED))
        if flat:
            new = owes
        elif c["ends_day"] == "true":
            # the catch is a circle of the inner radius and does not stretch: S x outer - inner, doubled
            new = owes + (S - 1) * float(c["outer"]) * stretch_ahead * 2 / WALK
        else:
            new = owes * S
        if flat:
            note = "a flat minimum, no walk out"
        elif unheld:
            note = "met with its telegraph spent: held to no minimum"
        elif new > warns + 0.001:
            note = "SHORT by %.2f s" % (new - warns)
            short.append("%s %.2f (%.2f)" % (i, new, warns))
        else:
            note = ""
        print("   %-24s %7.2f %7.2f %8.2f  %s" % (i, warns, owes, new, note))
    print("   %d rows owe more than they warn for at x%.3g (what each warns for in brackets): %s" % (len(short), S, ", ".join(short)))

    print("\n5b. The cost through the middle as the row answers it (EventDef.walk_through_cost(): at the peak, no mean of the"
          "\n   beat), against the wall line of %.0f: today, at the factor of section 1, and the factor that keeps it" % WALL)
    for r in noisy:
        if r["cost"] is None:
            continue
        seconds = 2 * r["outer"] / WALK
        mean = r["cost"] / seconds + FALL_TODAY
        f = factors.get(r["id"], 0.87)
        new = S * (f * mean - FALL) * seconds
        keep = (r["cost"] / (S * seconds) + FALL) / mean
        if abs(r["cost"] - WALL) <= 10 or abs(new - WALL) <= 10 or (r["cost"] >= WALL) != (new >= WALL):
            print("   %-24s %9s %6.1f -> %6.1f at %.3f%s; today's again at %.3f" % (
                r["id"], r["role"], r["cost"], new, f, "  SIDE" if (r["cost"] >= WALL) != (new >= WALL) else "", keep))
    pr = geo["protest"]
    seconds = 2 * pr["outer"] / WALK
    mean = pr["cost"] / seconds + FALL_TODAY
    for f in (0.88, 0.87, 0.86):
        print("   the protest at %.2f: through its middle %.1f, its pass at 20 px %.1f (%.1f today)" % (
            f, S * (f * mean - FALL) * seconds, net(pr, 20.0, FALL, f, S, S), net(pr, 20.0, FALL_TODAY)))
    thr = lambda fall: (WALK * (14.0 - 0.5) + 168.0 * fall) / (168.0 - WALK)
    print("   running: a row is cheaper to run through where its mean on the line is over %.1f at a fall of 6.0, %.1f at %.3g" % (thr(6.0), thr(FALL), FALL))
    for name in ("loose_dog", "car_accident", "schoolchildren", "curfew_announce", "fire_truck"):
        r = geo[name]
        mean = r["cost"] / (2 * r["outer"] / WALK) + FALL_TODAY
        print("   %-24s mean on its line %.1f today, %.1f at its factor %.3f" % (name, mean, mean * factors.get(name, 0.87), factors.get(name, 0.87)))

    print("\n6. A row that comes at her is created outside its own field: its reach against the %.0f px it is created at" % HALF_VIEW)
    for i, c in cat.items():
        if c["mode"] == "2":
            print("   %-24s reach %5.0f now, %5.0f along a street" % (i, float(c["outer"]), float(c["outer"]) * S))

    print("\n7. The widest reach ahead of a mover against the events' stream of 900 px (Tuning.EVENT_STREAM_RADIUS)")
    def ahead(c):
        return float(c["outer"]) / (1 - min(ECC_MAX, float(c["speed"]) / ECC_SPEED))
    i, c = max(cat.items(), key=lambda kv: ahead(kv[1]) if kv[1]["moves"] == "true" else 0.0)
    widest = max(float(c2["outer"]) for c2 in cat.values())
    print("   %s: %.0f px today, %.0f px along a street" % (i, ahead(c), ahead(c) * S))
    print("   silent beyond ((level + 1) / (1 - 0.5), times %.3g): %.0f px today and %.0f px for the widest level of a row on a street (firefight 374); %.0f and %.0f for the escape's explosion (%g)" % (
        S, 375 * 2, 375 * 2 * S, (widest + 1) * 2, (widest + 1) * 2 * S, widest))

    print("\n8. A thing in the last tiles before a junction box: how far across it is heard and is loud, at the fade (%.0f px)" % FADE)
    for name in ("dog_walker", "schoolchildren", "poster_crew", "cat_dash", "street_chase"):
        r = geo[name]
        f = factors.get(name, 1.0)
        cells = []
        for from_box in (80, 48, 16, 0):
            a = min(1.0, from_box / FADE)
            across = S - (S - 1) * a
            cells.append("%d px from the box: heard %.0f, loud %.0f" % (from_box, r["outer"] * across, loud_reach(r, FALL, f) * across))
        print("   %-16s %s" % (name, "; ".join(cells)))

    print("\n9. What a thing in a junction box lands at today's edge across (the level / %.3g), as a share of its peak, and a second" % S)
    for name in ("homeless_yeller", "dog_walker", "schoolchildren", "military_convoy", "protest"):
        r = geo[name]
        f = factors.get(name, 1.0)
        mean = 0.625 if r["pulse"] else 1.0
        e = emission(r, r["outer"] / S, f) * mean
        print("   %-16s %.0f%% of its peak, %.1f a second at the mean of its beat (the fall is %.3g)" % (
            name, 100 * emission(r, r["outer"] / S, 1.0) / r["i"], e, FALL))

    print("\n10. A walk across the end of a thing's street: she walks the cross street, the thing stands on its own street"
          "\n    between two junctions, so many px up it from her line (walls left out, as in every pass here; with them she"
          "\n    hears it only in the street's mouth). Today | with the shape, the peak at its factor")
    for name in ("homeless_yeller", "dog_walker", "leaf_blower", "curfew_announce", "schoolchildren", "loudspeaker"):
        r = geo[name]
        f = factors.get(name, 1.0)
        cells = []
        for up in (80, 120, 160, 208, 240):
            cells.append("%d px: %.1f | %.1f" % (up, net(r, up, FALL_TODAY), net(r, up, FALL, f, 1.0, S)))
        print("    %-16s %s" % (name, "; ".join(cells)))


main()
