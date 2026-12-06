# The director's owed-row step: what the spike tick costs, before and after

**Claim.** The one tick a sweep in which the event director sends its first row ahead of her (tick 725
on day 9, tick 470 on day 14, on both seeds of `tests/probes/m159_tick_sweep_events_cost.gd`) spent
about 1.3 to 1.6 ms in `EventsAhead.place_what_is_owed_ahead()`, the "owed" step; the change below
brings it to about 0.9 to 1.2 ms, and the director hands out the same rows on the same ticks in the
same places.

**Limits.** The spike is real work, not one wasted ms: the first handout of the sweep is the dog
walker, sent ahead (it comes at her down her line), and sending it is a siting (`_toward_her()`, about
0.3 ms: where it can stand out of sight, and its route trimmed), a check against the day's placed plans
(`clear_to_send()`) and creating the live event (about 0.2 ms). The change removes what that check
re-derived and nothing else; the siting and the creation are unchanged. The ticks around the spike
cost what they cost before (the owed step's median is 3 to 4 us). The figures are a headless
workload on one machine that was running another agent's Godot at the same time (load average 3 to
5, per run below), not a phone frame. The "before the vans" figure of 0.3 to 0.4 ms in the brief was
not reproduced: the tree before the vans (e1794a69f) was not run, so this folder does not say what
that tree handed out on those ticks.

## What costs the millisecond

Profiled by timing the pieces of the step inside one run (seed 4242, day 14, tick 470; temporary
timers, since removed), on the tree at `927515222`:

| piece of the handout | us |
|---|---|
| `_toward_her()`: the place just out of sight down her line, 150 to 215, and the trimmed route, about 125 | 300 to 360 |
| `clear_to_send()`: the region doors, 15 to 25 | 15 to 25 |
| `_clear_of_the_plans()` over the walk's 294 placed plans: listing them, about 110; `distance_from()` to each, 450 to 560; `keeps_its_field_clear()` of each, 100 to 120 | 700 to 800 |
| creating the dog walker (`EventSpawner.spawn()`), its age and its way on | 190 to 250 |

The check against the plans is the part that was re-deriving: `EventPlan.distance_from()` asks
`body_at()`, which re-runs `BodyStance.stands_without_a_map()` (three nested questions of the row, and
the lattice's `kerb_beside()`) for each of the 294 plans every time, and `keeps_its_field_clear()` asks
the row two questions again for each. Neither answer changes after the plan is made or moved. A second
call of each piece in the same tick cost nearly the same as the first, so it is not a cold cache.

## The change

`src/events/model/event_plan.gd`: `body_at()` is kept until the plan's place changes (`stand_where()`
and `came_at()`, the only writers of a plan's place after it is made, reset it), and
`keeps_its_field_clear()` reads the row's two answers once in `_init()`, as `_set_off_by_a_place`
already does for the streaming. `tests/test_event_plan.gd` holds that a plan's body follows a plan
stood where another was judged and a plan that came where she stands.

Tried and not kept: holding one `PlanBoxes` in the director and asking `near()` instead of every plan.
Warm, its question costs about 175 us for the 294 plans, no less than the scan after the caches above,
and built cold at the handout it costs about 1250 us.

## Results

Equal windows: 150 ticks of warmup and 600 timed, `split` mode of the sweep probe over the same four
(seed, day) cities, a street walk, 5 repetitions of each per log: **80 runs before and 80 after**
(`runs.csv` has one row per run). Order of the logs, each a 20-run pass of the probe, the machine's
one-minute load average when it began in brackets: before 1 (3.2), after 1 (4.7), before 2 (4.1),
after 2 (3.6), after 3 (3.9), after 4 (3.7), before 3 (3.5), before 4 (3.7).

`python3 -I analyse.py --csv runs.csv before=<log> ... after=<log> ...` prints (medians of the 20 runs
of a city, minimum and maximum in brackets):

| city | owed step at the spike tick, before | after | events step at the spike tick, before | after |
|---|---|---|---|---|
| seed 4242, day 9 (tick 725) | 1632 (1567 to 1794) | 1150 (1064 to 1327) | 2694 | 2310 |
| seed 4242, day 14 (tick 470) | 1397 (1315 to 1543) | 929 (819 to 1688) | 2417 | 2078 |
| seed 478156010, day 9 (tick 725) | 1441 (1349 to 1623) | 1058 (967 to 1315) | 2529 | 2260 |
| seed 478156010, day 14 (tick 470) | 1380 (1285 to 1897) | 903 (847 to 1035) | 2440 | 2037 |

Over every timed tick of the 80 runs, the owed step's median is 3 us before and 4 us after, its 99th
percentile 7 and 8 us, its 99.9th percentile 1421 and 967 us. The owed step summed over a window, a
tick's cost spread over the walk, is 3.4 to 3.7 ms before and 3.2 to 3.4 ms after. A window's worst
tick, read from the events step alone, is not in the table: another agent's Godot on the same machine
put single ticks of 9 to 36 ms into some runs of both sides, ticks where the owed step reads 4 us.

**The same handouts.** The probe chains a SHA-256 over every event's and every agent's state, her
alert and the baby's meters after every tick, and this copy adds the director's own state to it: what
is owed in order, what waits for room, its clock to the microsecond and the day's count of each row
handed out. The final digest of each city is identical in all 160 runs (`runs.csv`, `digest_prefix`):
`4242 day 9 8c9eb3c3`, `4242 day 14 07b065ce`, `478156010 day 9 8d4782c9`, `478156010 day 14 e3dfc9c4`
(the first 8 of 64 hex characters), and the chain every 150 ticks of every run agrees as well.

## Files kept, and what was left out

- `README.md` this file; `runs.csv`, one row per run (log, seed, day, repetition, digest, the spike
  tick and its owed time, the owed time summed over the window, the events step at the spike tick
  and its worst tick); `analyse.py`, which produced the tables above from the probes' logs.
- `director_owed_tick_probe.gd`: the measured probe, a copy of `m159_tick_sweep_events_cost.gd` with the
  split mode only, the days 9 and 14, the street walk and 5 repetitions, and the director's state in
  the digest. To run it again, copy it to `tests/probes/director_owed_tick.gd` and run
  `tools/test.sh probes/director_owed_tick.gd`; it is not left in `tests/probes/`, where the other
  agent's work on the tick probe is.
- Not kept: the 160 runs' raw lines (about 10 MB; every number the tables read is in `runs.csv` and
  the owed columns can be had again by the command above), the per-piece timers used to profile
  (temporary prints in `EventDirector` and `EventsAhead`).

## Source and command

Base `927515222` (main after #2035), the change on top of it in the same pull request. Engine
Godot 4.7.2, headless, on the machine's own `tools/test.sh probes/director_owed_tick.gd`, one Godot
process of mine at a time, the other agent's one running.
