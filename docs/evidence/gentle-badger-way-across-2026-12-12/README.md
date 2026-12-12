# gentle-badger: WayAcrossRule, measured on the build

**Claim.** With `WayAcrossRule` asked of every row a unit draws or a dawn phase offers, and of the park spoilers and scars, no
junction box a route crosses (or an end of the home street) has a line of hers left with no way across the street that the
city's own ground and the standing seals and wall leave, and the day places a little less (inbox #2139 in gentle-badger).
**Limits.** 40 generated cities (seeds `90210 + 31 i`, i 0 to 39), days 1 to 14, heat 0, run seed 2, each day planned with its
tutorial route as the game plans it (`PlacementProbeDay`). Placement is counted at the dawn; a walk's own sitings, the
masts (exempt, inbox #684 in coral-lark), the region doors (deny nothing) and the seals and the region wall (stood before any row
is judged) are not asked. "main" is the same build with the rule's questions switched off by `scratch-switch.patch`.

**Source.** Branch `game-gentle-badger-way-across` on top of 027805d4f. Probe: `tests/probes/way_across_measures.gd`.

**Commands** (from a worktree with `git apply docs/evidence/gentle-badger-way-across-2026-12-12/scratch-switch.patch`; one Godot at a time):

    WA_DAYS=1:14 WA_SEEDS=40 tools/test.sh probes/way_across_measures.gd > measures-40.txt     (about 40 min)
    git apply <gentle-badger probes>/probe-only.patch   # scratch, never committed
    WALK_DAY=1 WALK_MODES=HIS WALK_SEEDS=1:150 tools/test.sh probes/walk_thoughts_by_seed.gd   # and 1000:1149, 1150:1299
    node <gentle-badger probes>/count.js gate d1-way-his-*.txt

**Files.**
- `measures-40.txt.gz`: every `WA <day> <main|rule> <key> <count>` line, summed over the day's 40 cities.
- `tables.txt`: the sums over the days: lines with no way across, rows placed, met on a route, live inside `EVENT_STREAM_RADIUS` (mean per cell of the route tree), on screen at once (mean per cell), walls by distance from a route box, used-park spoilers, rows the rule would refuse.
- `d1-his-walks.txt.gz`, `gate.json`: the gentle-badger gate, the his-side walker's 450 day-1 walks, the lines the gate counts and its result.
- `scratch-switch.patch`: the switch that gives the "main" reading.

**Results.**
- Lines with no way across: 2761 of 110828 on main, 42 with the rule; the 42 are lines the city's own ground leaves none (nothing placed decides them). Main's 2761: 2655 decided by one judged row or spoiler, 64 by several rows, 42 by the ground.
- Rows the rule refuses among main's placements: 2171 (homeless yeller 1279, leaf blower 506, ice cream van 325, the rest 61).
- Placed (560 city-days): 56319 to 54996 (-2.3%), homeless yeller 5752 to 4590, leaf blower 4884 to 4636, ice cream van 1553 to 1500; pigeon flock 4719 to 4807 and cafe tables, chatting mother, charging dog gain a few where a refused row left room. Met on a route (a placement on a route tile): 13791 to 13752. Live inside the stream radius, mean per cell: 8.73 to 8.48. On screen at once, mean per cell: 0.951 to 0.925.
- Used parks: spoiled on 40 of 40 on both. Spoilers standing: 284 on main, 277 with the rule; pigeon flocks 53 to 75 (the fallback to a row that counts against no line).
- Gate (the leaf blower's noise at the top of its beat over the decay within 3 s of the dog walker's thought, on the his-side walker): 47 of 450 on main, 36 of 450 with the rule, 17 of them over 10 points. The rule keeps the place across; it does not announce the leaf blower.
- Footprint: 6 files including this README, under 100 KB.
