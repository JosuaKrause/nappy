# gentle-badger: WayAcrossRule, measured on the build

**Claim.** With `WayAcrossRule` asked of every row a unit draws or a dawn phase offers, and of the park spoilers and scars, no
junction box a route crosses (or an end of the home street) has a line of hers left with no way across the street that the
city's own ground and the standing seals and wall leave, and the day places a little less; a used park loses the spoilers the rule
leaves no tile (inbox #2139 in curly-bison).
**Limits.** 40 generated cities (seeds `90210 + 31 i`, i 0 to 39), days 1 to 14, heat 0, run seed 2, each day planned with its
tutorial route as the game plans it (`PlacementProbeDay`). Placement is counted at the dawn; a walk's own sitings, the
masts (exempt, inbox #684 in coral-lark), the region doors (deny nothing) and the seals and the region wall (stood before any row
is judged) are not asked. "main" is the same build with the rule's questions switched off by `scratch-switch.patch`; no fallback is
built in either reading.

**Source.** Branch `game-gentle-badger-way-across` (pull request 2143; its commits stay fetchable as `refs/pull/2143/head`).
- The 40-city measures, the gate and `tables.txt` were taken on commit `40c378f1d39de120f5504ec13b61d07add15f01f`, before the dawn shared one ground between its two judges.
- The used-park readings and the dawn times were taken on commit `6ab6838660a6bee28d1a5160df57a6cd538cdbfc` (the shared ground, no fallback) with `scratch-switch.patch` applied (`git apply --check` passes on it, and it applies and reverses). The `UP_SCHEDULER` case of the probe was added after the 24-city run and changes nothing on the path that run took.
Probes: `tests/probes/way_across_measures.gd`, `tests/probes/used_park_spoilers.gd`.

**Commands** (from a worktree on the commit above; one Godot at a time):

    git apply docs/evidence/gentle-badger-way-across-2026-12-12/scratch-switch.patch
    WA_DAYS=1:14 WA_SEEDS=40 tools/test.sh probes/way_across_measures.gd > measures-40.txt     (about 40 min)
    UP_N=24 UP_DAYS=2:14 tools/test.sh probes/used_park_spoilers.gd > up.txt                  (about 40 min on a loaded machine)
    UP_SEEDS=4242,14040,14077,14114,14151,14188,14225 UP_DAYS=2:14 tools/test.sh probes/used_park_spoilers.gd
    UP_USED=1,4 UP_SCHEDULER=1 UP_SEEDS=4242 UP_DAYS=2:14 tools/test.sh probes/used_park_spoilers.gd
    git apply -R docs/evidence/gentle-badger-way-across-2026-12-12/scratch-switch.patch

**The gate's probe** (the his-side walker's 450 day-1 walks) is gentle-badger's, kept here with its copy-back (a `.gd` under `docs/` would be loaded by the engine, so the copies end in `.txt`):

    git apply docs/evidence/gentle-badger-way-across-2026-12-12/probe-only.patch      # the probe lines in SeenThings, its watcher and the probe
    # or copy the three patched files back, each without its suffix:
    cp docs/evidence/gentle-badger-way-across-2026-12-12/walk_thoughts_by_seed.gd.txt tests/probes/walk_thoughts_by_seed.gd
    cp docs/evidence/gentle-badger-way-across-2026-12-12/seen_things.gd.txt src/player/hints/seen_things.gd
    cp docs/evidence/gentle-badger-way-across-2026-12-12/seen_thing_watcher.gd.txt src/player/hints/seen_thing_watcher.gd
    WALK_DAY=1 WALK_MODES=HIS WALK_SEEDS=1:150 tools/test.sh probes/walk_thoughts_by_seed.gd   # and 1000:1149, 1150:1299
    node docs/evidence/gentle-badger-way-across-2026-12-12/count.js gate d1-way-his-*.txt
    git checkout src/player/hints tests/probes/walk_thoughts_by_seed.gd                       # takes the probe off

**Files.**
- `measures-40.txt.gz`: every `WA <day> <main|rule> <key> <count>` line, summed over the day's 40 cities.
- `tables.txt`: the sums over the days: lines with no way across, rows placed, met on a route, live inside `EVENT_STREAM_RADIUS`, on screen at once, walls by distance from a route box, used-park spoilers, rows the rule would refuse.
- `d1-his-walks.txt.gz`, `gate.json`: the gate's 450 walks, the lines the gate counts and its result.
- `used-parks-24-cities.txt`: the `UP` sums and `UPAREA` line of every used area, 24 cities from 61003 in steps of 41, days 2 to 14.
- `used-parks-spent-park-and-scheduler-cities.txt`: the same for the suites' pinned cities.
- `scratch-switch.patch`: the switch that gives the "main" reading.
- `probe-only.patch`, `walk_thoughts_by_seed.gd.txt`, `seen_things.gd.txt`, `seen_thing_watcher.gd.txt`, `count.js`: the gate's probe.

**Results.**
- Lines with no way across: 2761 of 110828 on main, 42 with the rule (the city's own ground). Rows the rule refuses among main's placements: 2171.
- Placed (560 city-days): 56319 to 54996 (-2.3%), homeless yeller 5752 to 4590, leaf blower 4884 to 4636, ice cream van 1553 to 1500. Met on a route 13791 to 13752. Live inside the stream radius, mean per cell: 8.73 to 8.48. On screen at once, mean per cell: 0.951 to 0.925.
- **Used parks, no fallback** (24 cities from 61003 in steps of 41, days 2 to 14, one calm block used, 312 dawns a reading, 147 used areas calm that day): events standing in them 745 to 686 (-7.9%); spoilers 912 to 882; 33 areas lose a spoiler (51 in all); areas with no spoiler 0 to 0; areas with nothing placed inside their ground 0 to 1 (seed 61249 day 2, block (9,6), a one-cell park); areas with fewer spoilers than the grid has cells (`DawnSpoilers._spoiling_grid()`, 652 cells offered on both) 0 to 10.
- The scheduler suite's pinned city (seed 4242, its one-cell park at block (1,4) used): its only spoiler goes on days 5, 7, 11 and 13; 9 of 13 days spoiled.
- `test_spent_park`'s six cities (14040 + 37 i), days 2 to 14: 45 areas, events in them 255 to 235, spoilers 326 to 302, no area empty; on its days 3, 6, 10 and 13 (12 areas) events 57 to 43, spoilers 73 to 60.
- Dawn time (`EventScheduler.build_day()` through `GameDawn.plan()`, main and the rule planned back to back on every sample, 312 dawns, a machine another agent was also loading): 293.7 s on main, 284.9 s with the rule (-3.0%; the order main then rule favors the second by what the first warms). The 7 pinned cities, 91 dawns: 45.2 s and 43.9 s.
- Gate (the leaf blower's noise over the decay within 3 s of the dog walker's thought, on the his-side walker): 47 of 450 on main, 36 with the rule, 17 of them over 10 points.
- Footprint: 13 files including this README, under 450 KB.
