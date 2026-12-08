# policeman-warning: design (Fable planner)

For the entry gentle-tapir, the policeman's stop lands with no caret before it
(`docs/todo/2026-12-07-gentle-tapir/`). Written alone; the Opus plan is unread.

## The decision

**Change one thing: his stop becomes part of what his caret reads, so he carries the amber caret
from the frame he gets out until he stops her.** The policeman a patrol car lets out (the man who
gets out when an investigating patrol car stops near her, raises his hand for 1 s, runs at her at
130 px/s and, on reaching her, stops her for 40 points in 1 s and walks back) keeps his raised
hand, his 1 s, his 40 points and his catch. No mark over her head, no doubled red caret, no course
model, nothing projected along her street. No balance number moves, so `docs/COSTS.md` is not
regenerated.

Why the caret and not another cue: the amber caret already means "this will net her
`Tuning.EXPECTED_IMPACT_POINTS` (40)" and his stop is 40 points he is certain to land on a walker
(no pursuer gives up on a walker; he stops her in all 17 walks below where she walks or stands).
PLAYTEST-115 7 says the caret is what she very likely nets if she keeps doing what she does, so the
caret is the cue that is wrong today, and the others are right as they are.

## What I measured (my probe, as built at ba760f89b)

`probe-fable/gentle_tapir_officer.gd` (a planner's probe on `tests/probes/tall_otter_follow.gd`'s
walk, run in a detached checkout, since removed), `probe-fable/officer-raw.txt`,
`probe-fable/analyze.js`, `probe-fable/officer-analysis.txt`. Twenty walks: tall-otter's nine, and
she stands (3), walks straight away from him (3), walks at him (1), runs (3), walks with the baby
asleep (1).

| | the nine walks | the other eleven |
|---|---|---|
| he stops her at | 1.20 to 3.75 s (the record's figures, reproduced) | standing 1.15 to 1.90; walking away 4.05, 6.15, 7.75; at him 1.15; asleep 3.15; running at him 1.00; running past or away: never, he turns away at 1.50 s |
| top rim | 37.4 to 59.4, 40 or more in 7 | standing 37.6 to 44.2; away 62.3 to 67.6; at him 37.3 walking, 34.3 running; asleep 22.2; outrun 1.5 and 0.0 |
| caret as built | none | none, but walking away from 60 and 140 px behind: amber for 3 and 12 ticks at the start (his field's own net, 43.0), then none for the 3 to 5.5 s up to the stop |

Four ways to put the stop into the caret, read on every tick before the stop:

| Rule | Result |
|---|---|
| **The stop written into his projected series from the catch time and netted as the caret nets today** (the entry's own first idea) | **Never amber**: top net 10.2 to 29.2 over the 19 awake walks, 0 ticks at 40, and 0.0 in the last ticks before the stop. Two reasons: the net is "gain above what he lands now, held 5 s", and 40 points followed by his silence is less than his chase field held 5 s; and the 6 points/s decay of the seconds after the stop is netted against it. Cutting the horizon where the stop has landed tops at 34.1 to 44.2, either side of 40. |
| **Catch = the projection's own two straight lines come within his catch's 26 px** | Up only 0.05 to 1.25 s before the stop in eight of the nine, never in one: he runs at where she is and the straight line passes behind her. |
| **Catch = his own course, her held fixed** (the doubled red caret's test) | Up on every tick from 0.05 s in all twenty, the two where she outruns him included (29 ticks each). |
| **Catch = the gap between them, closing at the rate it closes now, shuts inside 5 s** | Up on every tick from 0.05 s in the nine, standing, and at him; off while a tail chase is more than 5 s from the catch; 0 ticks running straight away, 9 ticks (to 0.45 s) running past him. |

## The rule to build

**A pursuer whose catch is a stop is projected to land his stop, whole, when the gap between them
is closing fast enough to shut inside the horizon.**

- *Whose*: a row with `PursuitSpec.stop_excitement()` above 0 (today only the copy
  `EventCatalogue.man_out_of()` makes for the patrol car: a policeman through day 8, a guardsman
  from day 9), while he is not waiting, not leaving, not gone, and has not stopped her yet
  (`EventInstance.has_stopped_her()`).
- *When*: with `gap` = his distance to her less `EventDef.lethal_reach()` (his catch, 26 px) and
  `closing` = (`EventInstance.caret_velocity()`, his heading at 130 px/s, his raised-hand second
  included, less her velocity as `ExcitementHalo` tells it each frame) along the line from him to
  her: `gap <= 0`, or `closing > 0` and `gap <= closing * Tuning.EXPECTED_IMPACT_HORIZON`. This is the
  test the mark over her head already uses for "closing" (`WarningBoard`, its `NOW` level), over the
  caret's 5 s. It holds the present closing rate as the projection holds present velocities; it is
  not a course.
- *How much*: `stop_excitement()` times her sensitivity, no decay netted against it and nothing
  written into `projected_series()`: a stop lands in a second, and the caret asks whether she is hit.
  `ExcitementSource.expected_impact_at()` answers the larger of today's net and this, so one number
  still decides the caret, and amber is still "40 or more". Asleep (sensitivity 0.55) it is 22, no
  caret, and the rim then tops at 22.2: the caret and the rim agree there too.
- *What shows*: nothing new is drawn. `EventLook` already draws an amber caret hollow and flashing
  while `is_telegraphing()` (his raised hand) and filled after. From the frame he has stopped her
  the stop is out of his caret and his rim reports it.

**Files.** `src/world/excitement_source.gd`: one overridable private hook beside
`_projection_velocity()`, `_expected_catch_at(player_position) -> float`, 0.0 for a base source;
`expected_impact_at()` returns `maxf(net, _expected_catch_at(...))` (its early return on a zero gross
goes). `src/events/simulation/event_excitement.gd`: the override above. No new public member, no
change to `will_be_lethal()`, `WarningBoard`, `EventOfficer`, the catalogue or `Tuning`.

## Tests

- `tests/test_event_carets.gd` (the suite of the mark a live event carries): the shipped man
  (`Shipped.rows().man_out_of(Shipped.investigating_patrol(), DaySpec.for_day(8))`) stood 96 px beside
  her, stepped as `test_excitement_source.gd`'s raised-hand case steps the van's man:
  (1) baby awake, she stands: `caret_strength()` is 1 on his first tick, with his hand up, on every
  tick until he has stopped her, and never 2; 0 once he walks back; (2) told asleep: 0 throughout;
  (3) her velocity told as `Tuning.RUN_SPEED` straight away from him: 0; as `Tuning.WALK_SPEED`
  straight away from 60 px: 1. Case (1) uses the shipped numbers on purpose: a stop retuned under the
  amber threshold fails it, and its message says the caret or the number is to be decided.
- `tests/test_event_parts.gd` (the warning board's rule): he raises no mark over her head through
  hand, chase and stop, if no check holds that yet.
- The hunting van's man stays doubled red and the man who takes a passer-by stays unmarked: held
  today (`test_excitement_source.gd`); a check is added only if a search finds none.
- Nothing asserts 40, 26 or a lead in seconds.

## Numbers, before and after

Instrument: `tools/test.sh probes/tall_otter_follow.gd`, then `node follow.js <raw> --walks officer`.
The probe changes with the build: its own figure of the net takes the larger of its net and its own
copy of the catch (so `ZFCHECK|mismatches|0` still holds), and its officer walks gain the three
standing and three walking-away cases.

| The nine walks | Before | After (expected) |
|---|---|---|
| first amber | none | 0.05 s in all nine, on every tick to the stop |
| amber before the stop / before rim 30 / before rim 40 | none | 1.15 to 3.70 s / 1.65 to 3.75 s / 2.30 to 3.90 s |
| `rim>=30` 9 and `rim>=40` 7: amber, red, neither | 0, 0, 9 and 0, 0, 7 | 9, 0, 0 and 7, 0, 0 |
| amber, rim never 30 | 0 | 0 |
| top caret net against top rim | 7.6 against 37.4 to 59.4 | 40.0 against the same rims (7.5 apart on average) |
| projected landing less what landed (-56.9) | | unchanged: the series is not touched |
| every other group's summary line | | identical (a diff of `follow-summary.txt` without the officer lines is empty) |

## Forks that do not block, with my pick

1. **How "he reaches her" is asked.** Pick: the gap closing as now (her velocity counts, so a
   runner going away has no caret, which is PLAYTEST-115 7's "if she keeps doing what she is
   doing"). Alternative: his course with her held fixed, the doubled red caret's own test and one
   shared helper; it shows a runner the caret for up to 1.45 s on a man she outruns, and reads
   PLAYTEST-115 7 as not reaching a catch. If the joint plan takes the alternative, that reading is
   stated to the player on the board.
2. **Scaled by her sensitivity** (pick; asleep no caret, rim 22) or amber for any stop.
3. **Inside `expected_impact_at()`** (pick; one number, the probe's net column and `follow.js`
   read it unchanged) or a second answer `caret_strength()` asks.
4. **The stop stays out of `projected_series()`** (pick): putting it in needs a catch time, which
   is the course model, and moves the decay other carets share.
5. **Hollow and flashing through his raised hand** (pick, no code) or held down through it as the
   unmarked van's man is; that rule exists so two vans look alike, and the patrol car has no twin.
6. **The probe gains six officer walks** (pick) or keeps the nine.

## Not picked, and what would go to the board

None of my picks overturns the player's words. These would, and are not proposed:

- **The mark over her head** for him: it means "this ends your day", and the player's verdict on a
  mark raised for a cost is that she can keep doing what she was doing (PLAYTEST-05 3).
- **The doubled red caret**: his catch does not end the day (the entry rules it out).
- **A longer raised hand, or a smaller or slower stop**: the hand is the one second a warning is
  up alone (`Tuning.WARNING_ALONE_MAX`; busy-quail #569), the stop is "a substantial cost but not
  lethal directly" (inbox #669 in coral-lark), and neither change gives a caret.
- **Every caret reading its rim's projected peak instead of the net at 5 s**: it would fix a spike
  for every row, changes all 179 walks' carets, and nothing but this man needs it.

## Documents the build corrects

`docs/EVENTS.md` (the caret's "Its colour" row, the heat section's paragraph on his stop, "The
pursuer on foot"), `EventCatalogue.man_out_of()`'s docstring ("his warning is the car stopping to
let him out and his raised hand"), the **cues** skill's amber bullet and
`references/halo-and-projection.md` ("carries neither caret before his stop": a skill sentence that
stops being true, flagged to the player as such), the probe's header, a pointer in the record
tall-otter, the new record gentle-tapir and its evidence folder with these probe files.
