# The director's lane search on a refused van turn: what it costs, before and after

**Claim.** On seed 4242, day 9, with the unmarked van asked for every 5 seconds (`--force abduction 5`),
8 of the 20 turns that ask for the van are refused at the last step of the lane search, each spending
about 3 ms there (2.9 ms of a turn's 3.7 to 4.5 ms in the first profile below); the owed step's 99th
percentile over the window was 3.8 ms. After the change it is 2.2 ms (the sum of the owed step over
600 ticks, 36.2 ms to 21.9 ms), the other three cities' owed step is 13 to 14 percent lower in its p99, and the director
hands out the same rows on the same ticks in the same places: the forced-van and the unforced digests
of every city are the same before and after, and the same as the ones #2037's evidence records.

**Limits.** A headless workload on one machine that was running other work (the one-minute load
average is the column `load_avg_1min`, column `load_avg_1min` of `runs.csv`), not a phone frame. The
cost is not gone: a refused turn on 4242 day 9 still spends about 1.4 ms in the leg and the rest in
the sweep's own setup; the three remaining pieces are listed below. Only seed 4242, day 9 was
profiled piece by piece; the other three cities' turns were measured as a whole, and what they
refuse at was not read.

## What costs the 3 ms

Seed 4242, day 9, the street walk, tree `444073db0` with temporary timers (removed), the van
forced. Of the 20 turns that ask for the van, 8 are refused only at the last step of
`_in_the_lane_beside_her()` (the lane's leg down her street is found and then no place to set off
from can be driven); the rest are refused in about 6 us after the sweep's setup.

| piece of one of the 8 turns | us, median of 8 |
|---|---|
| the whole lane leg (`leg_in_the_lane()`, the convoy's `_past_her_through_the_next_box()`) | 2893 |
| of which `WayOn._drives_clear()` refusing 3 times (the 3 set-off places, one tile further up the lane each, `SETS_OFF_BACK`), the part of it that asks `Navigator.trim()` whether the route is kept whole | 3 x 527 |
| `WayOn._round_the_holes()` over a long stretch, first time its tiles are read in the sweep | up to 260 |
| `clear_to_go_on()` of the two legs that were found: the plans' list, widened once a sweep, on the first ask | 240 for the first, 11 + 7 for the second |
| `PendingWarning.in_its_lane()` | 64 |
| `_across_the_next_box()` after the lane in her street was refused | 397 |

**Why this city.** A closing roadblock (`closing_roadblock`, a solid body of 96 px reach on the carriageway)
stands at tile (87, 25), and its body covers tile (86, 25) of the lane (read by stopping the probe at
the blocked leg: the tile is `obstructed`, today's blocked record). Every one of the 24 refused legs of
the run (8 turns, 3 set-off places each) is stopped at that tile, so each is a leg that is open for
most of its length and shut near its end, which is what makes `trim()`'s search long. The set-off
places differ by a tile each, so none of them gets clear of it. The other three cities were not read
for what stops them.

**What the cost is.** `Navigator.trim()` cuts a route at the first leg its swept step does not
clear and then searches for the farthest open share of that leg (`_farthest_along()`, a halving of
about 10 swept steps). The director asks `trim()` only whether the route is kept whole
(`WayOn._is_kept_whole()`), which a refusal answers at the first blocked leg: the search for where
to cut it is all of the cost of a refusal, and a leg is refused here three times a turn, once for
each place it sets off from. **The seam is the world layer's `Navigator`**, the one place that
answers whether a route is walkable; the fix is a question it answers (`keeps_whole()`), not a cache
in the director.

## The change

- `src/world/navigator.gd`, `Navigator.keeps_whole()`: what `trim()` handing back the whole route
  is, without cutting it. `_first_shut_leg()` is the one place that says which leg of a route a solid
  stops, and `trim()` and `keeps_whole()` both ask it. A shut leg before the last ends the answer
  there; the last is cut by `_farthest_along()` as `trim()` cuts it, so the answer is `trim()`'s for
  every route (the search stops 0.5 to 1 px short of a leg's end, so on a map of ordinary size a cut
  last leg is never whole). `WayOn._is_kept_whole()` asks it. `tests/test_world_passability.gd`
  holds it against `trim()` over routes of one, two and three legs (three with an open first leg and
  a second into the wall) with the wall at every half pixel, and the cases `keeps_a_leg()` is held on.
- `src/events/model/plan_boxes.gd`, `rows_of()` and `near_in()`, and `src/events/simulation/nearby_plans.gd`:
  a sweep's `NearbyPlans` read every plan's entry when it was made (about 300 plans, a method call
  each) and again when its first route was asked, whether or not one was. It reads the plans once, at
  the first route asked (a turn refused before the plans are asked reads none), as one run of
  numbers, and the few it keeps are asked as that run, so a route asks no plan and no entry.
  `tests/test_plan_boxes.gd` holds `near_in()` against `near()` for 200 random boxes.

**Tried and not kept.** Reading the plans' run when the `NearbyPlans` is made (as its entries were):
the owed step of the three cities that never ask the plans in a refused turn was slower, p99 955 to
1003 us on seed 478156010 day 9, since the run is more work than the entries it replaced. A cache of
the lane search across sweeps was not tried: it would need to know when a plan, a body or the map
changes, which the sweep's own caches get by ending with the sweep. Spacing the refused turns out
changes when the director hands the row out, so it is not done.

**What is left** of a refused turn on 4242 day 9 (about 1.4 ms of the lane leg, measured after the
first change alone): the tile reads of `_round_the_holes()` (260 us for the first long stretch of a
sweep), `clear_to_go_on()`'s plans list, and `_drives_clear()` for the three set-off places, which
differ only in the first point.

## Results

Equal windows: 150 ticks of warmup and 600 timed, `split` mode of the probe over four (seed, day)
cities, the street walk, the unmarked van forced every 5 seconds, 3 repetitions of each city per
pass, 3 passes of before and after alternating (which went first alternates by pass): **36 runs
before and 36 after** (`runs.csv`). `python3 -I analyse.py runs.csv` prints it; medians of the 9 runs
of a city and side, p99 as (min..max):

| city | owed p99 us, before | after | worst tick us, before | after | owed summed over the window us, before | after |
|---|---|---|---|---|---|---|
| seed 4242, day 9 | 3759 (3512..3780) | 2187 (2059..2197) | 4520 | 2968 | 36216 | 21901 |
| seed 4242, day 14 | 930 (866..961) | 804 (751..811) | 1019 | 881 | 12740 | 10111 |
| seed 478156010, day 9 | 1095 (1021..1138) | 946 (913..982) | 1232 | 986 | 14054 | 11181 |
| seed 478156010, day 14 | 996 (940..1005) | 869 (815..882) | 1130 | 888 | 13223 | 10479 |

Ticks over 1 ms in a window (medians): 4242 day 9, 8 before and 8 after (the eight refused turns, now
each about 2 ms); 4242 day 14, 1 and 0; seed 478156010 day 9, 8 and 0; day 14, 4 and 0.

**The same handouts.** The probe chains a SHA-256 over every event's and agent's state, her alert, the
baby's meters and the director's own state (what is owed in order, what waits for room, its clock to
the microsecond, the day's count of each row handed out) after every tick. Every one of the 72 runs
of a city, both sides, has one final digest and the same chain every 150 ticks. Forced van (first 16 of
64 hex characters): seed 478156010 day 9 `16c8876141675522`, day 14 `9e0fa401627434bb`; seed 4242 day 9
`8169b43a1f349ca3`, day 14 `4b4fb45c0c74fe34`. Not forced, one repetition per city and side, before
and after identical at every 150 ticks: 478156010 day 9 `8d4782c9c722bc93`, day 14 `e3dfc9c4d048fe93`;
4242 day 9 `8c9eb3c3aca501d5`, day 14 `07b065ce77571dec`. All eight are the figures
`docs/evidence/director-owed-tick-2026-12-06/` records for the tree before.

## Files kept, and what was left out

- `README.md` this file; `runs.csv` one row per run (pass, side, load, seed, day, repetition, digest
  prefix, the owed step's p99, p99.9, worst tick, sum and ticks over 1 ms); `analyse.py` the table above.
- `director_lane_search_probe.gd`: the measured probe, `director_owed_tick_probe.gd` of the earlier folder
  with the forced van behind `--force-van` and 3 repetitions. To run it again, copy it to
  `tests/probes/director_lane_search.gd` and run `tools/test.sh probes/director_lane_search.gd --force-van`
  (or without the flag); it is not left in `tests/probes/`.
- Not kept: the raw lines (each run prints 600 rows of 21 columns), and the temporary timers of the
  profile (`EventDirector`, `WayOn`, `NearbyPlans`).

## Source and command

Before: `444073db0` (main after #2037), a detached worktree. After: `049418c72`, the commit of this pull
request whose `src/` the runs measured (the head adds this folder's files and no `src/` change).
Godot 4.7.2, headless, the repository's `tools/test.sh`, one Godot of mine at a time, the two trees'
runs alternating. The first draft of the change (`958631d01`, with `keeps_whole()` written beside
`trim()`) was measured the same way, 5 passes: 4242 day 9 p99 3393 to 1973 us; the figures above
replace it for the commit named.
