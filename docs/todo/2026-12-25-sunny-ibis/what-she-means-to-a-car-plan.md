# What she means to a car's way, asked for less: the joint plan

**Sections 1 and 2 are as things stood before step 1**, which is built; what stands now is the record sunny-ibis-amber-hare.

For the builder. It stands alone: neither older plan is needed. Read against main at 3a72a0cf1. Drafted by the Opus planner from both
plans, both critiques and both answers of round 1, and changed as round 2 asked; both signed it. **Page**: headless Chrome on the desktop, the evidence of 2026-12-25
(`docs/evidence/sunny-ibis-phone-time-2026-12-25/`, and `sunny-ibis-the-same-code-faster-2026-12-25/` on the branch
perf-the-same-code-runs-faster). **Share**: measured headless on the desktop with a trial of the form proposed here, not on the page.
**Reckoned**: a share laid on the page's figure. Nothing was measured on a phone.

## 0. The shape

- **The rule is not touched.** Which car is asked, on which tick, in which order, and what it then does stay as they are.
- **The classes stay, and each sum stays in the class that owns it, once.** What goes is working the same number out again at every
  place, small objects made inside the question, and one sum made of eight calls. A line between classes costs almost nothing: a call of
  another object's method is 85 ns where an own one is 78.
- **Then the question ends early**, where it can know that the car keeps its own speed.
- Two pull requests. `Crowd._tell_the_cars_of_her()` goes from 1.5 ms a tick to about 0.9 on the page.

## 1. What is there today

`Crowd._tell_the_cars_of_her()` (`src/crowd/crowd.gd`) asks every car within `_asks_within` that drives, every tick, and the ones that
stand in turns under `MOST_ASKED` (4 in all, one standing at the least). `CarStrategy.way_past()` answers at once where a loose box round
its way is near nothing of hers. Otherwise it keeps over for her, picks the crosswalks near that box, lays its way (`its_way()`, a
`DrivenWay`), asks `WayPastHer.of()`, and for some `ask_to_set_off()`. About 5.3 cars a tick come that far, at 160 µs each for the
question and 16 for the way. An event's car asks the same with `WayPastHer.StandsAtOnce` (`EventCarDriving._asks_its_way()`).

- **For 74 to 79 in 100 the answer changes nothing the car does.** 44 to 46 in 100 of the crosswalks asked about are not under its way at all.
- **Who reads the answer.** `CarStrategy._give_way()` takes the lowest of its wants, the first being its lane's own speed, so a `pace()` at
  or above that is the same as `INF`. Its other read, `speed <= pace + 1` with a finite `room()`, is true for both, since a car is never
  faster than its own speed. `Crowd._give_way_at_junctions()` reads the hold. An event's car reads whether the pace is nought, and the
  lower of the pace and its own speed (`EventCarBerth.pace()`). Nothing else in `src/` reads it.
- **On the phone's two recorded walks no car that turns is asked, and no light is near.** They prove nothing about either.

## 2. Step 1: each number of the question is worked out once

The answers are the same **to the bit**. One pull request, since half of it would leave the same sums in two places.

**`src/her_ground.gd`, `HerGround`** (data). Constructor and methods stay.
- `_init()` works out her reach, how far her stroller's middle is from hers and which way she faces.
- `seconds_to_reach()` has its halving with the sum of `_reaches_in()` written in the loop; `_reaches_in()` goes. `_seconds_to_cover()`
  stays a method and `Tuning.quickness()` a call: that rule is `Tuning`'s.
- New: `has_stroller()`, `stroller()`, `stroller_radius()`. `circles()` stays for those who need the list.

**`src/vehicle_there.gd`, `VehicleThere`** (new, data): **a vehicle at a place, facing a heading**. It works out its ground as seen, its half
and its angle as it is made. It has what `VehicleTouch` answers for an `at` and a `heading` today: `side_touched()`,
`seconds_until_touched()`, `seconds_until_in_front()`, `is_past()`, `straight_on_until()`, `clear_beside()`, `gap()`, `where_she_walks()`.
- Those a stretch is asked take `on`, the px further along the heading: `is_past()`, `seconds_until_touched()`, `seconds_until_in_front()`.
- `seconds_until_touched()` answers `INF` where she touches its back alone. That is `WayPastHer._seconds_at()`'s two asks in one.
- `over(ground, length)`: `DrivenWay.Piece.over()`'s sum, its two axes written out.
- `where_she_walks()` answers one packed array, her place and her stroller's for each step, where it makes 10 `HerGround` or more today.
- New: `stays_clear_of_its_band(her, going)`, below.

**`src/vehicle_touch.gd`, `VehicleTouch`** (data) keeps what is asked of the vehicle alone: `there(at, heading)`, `reach()`, `half_extents()`,
`is_out_of_reach()`, `gap_in_a_turn()`, `moves()` and the constants. **The moved methods leave no forwarder.** Who follows:
`EventCarDriving.gap_to_her()`, `test_vehicle_touch`, `test_car_past_the_curb`, `test_event_car_past_the_curb`,
`test_event_car_step_out`, `tests/step_out_rig.gd` and `tests/probes/plush_lark_curb_clip.gd`.

**`src/world/driven_way.gd`, `DrivenWay`** (model) is made for a vehicle: `DrivenWay.new(vehicle)`.
- `Piece` keeps `begins_after()`, `length()`, `heading()` and `place()`, and `pieces()` stays for its readers. New: `there()`, its `VehicleThere`, **made when first
  asked for and kept**. So laying a way costs what it costs today, and an arc with nothing of hers near costs nothing more.
- **A `Piece` holds the vehicle, never its way, and a `VehicleThere` holds neither its piece nor its way**: a ring of `RefCounted` is never freed (**godot**), and five ways
  a tick would stay.
- Who makes one follows: `CarStrategy.its_way()`, `EventRouteWalk.its_way()`, `test_way_past_her`, `test_lane_berth`, `test_road_share`,
  `test_crowd_yields`. `RoadShare.asks()` and `room_along()` lose their `ground`, which the way has.
- **No way or piece is kept and filled anew**: `RoadShare` holds the way it is handed, and the crowd reads it later in the tick.

**`src/world/way_past_her.gd`, `WayPastHer`** (world). `of(way, brakes, her, going, crossings)`; `touch` goes from every function.
- **Its order and its comments stay.** `_ask()` asks `HerCrossing.ground_with()` itself, so both askers call the same thing.
- **The least time to the crosswalk** (`sooner_no`) is worked out when the first stretch needs it, not before the first is looked at.
- `_touched`, what it remembers of an arc's places, stays in the answer. `_walks_off()` stays here.
- **At the top of `_meets_her()`: is she, and does she stay, clear of the band its sides sweep?** For each piece within the road asked about
  (`begins_after() <= road`, the ones `DrivenWay.touches()` asks, the one that begins at its very end included),
  her circle and her stroller's are on the same side of that piece's line now and after `VehicleTouch.SEES_HER_COME`, and at both further
  from it than half its width, their radius, `TOUCHES_WITHIN` and **0.05 px**. Then it meets her nowhere and nothing more is asked. The side has to be
  asked: without it she walks through the band unseen (28 of 2,618). The 0.05 is for the steps of her walk: ten sums in 32-bit
  places, the stroller's twice over, up to ten steps of the float where she is, which is 0.005 px in today's city and 0.02 in one four times as large.
  It clears 62 to 77 in 100 of the asks about setting off.

**`src/world/her_on_the_street.gd`** works out `leans_over()` for each crosswalk once, as it is made. Nothing derived is kept on `HerCrossing`: the
events read it a tick later than the crowd, with her elsewhere.

**Where it bends the principles**: three sums written into the loop that uses them, each inside the class that owns it, with a comment that says in words
what it is (`seconds_to_reach()`, `over()`, `where_she_walks()`). No sum has two homes in `src/`.

## 3. Step 2: the question is told how fast the car would go anyway

`of(way, brakes, her, going, crossings, own := INF)`. The crowd's car hands `cruise_speed()`, the event's its `RouteSpec.speed()`.

**3.1 The test**, of one stretch over one crosswalk, after `is_past()` is known and before `_is_too_far_off()`, **only where `own < INF`**:
- `far`: from her middle to all the ground it covers between the first and the last place asked about there (`VehicleThere.far_from()`: a box
  along the heading), less her reach and `TOUCHES_WITHIN`. The last place is where its nose is level with her, or the stretch's end over the
  crosswalk with her behind it.
- `there`: the latest of `far / RUN_SPEED`, the seconds until the crosswalk is hers, and `(her distance to it - 2 * her reach) / RUN_SPEED`.
- `road`: the px along its way before **this stretch's** ground is first over the crosswalk as far as she leans (`begins_after() + over.x`, `over` of `leans_over`). **Not
  `comes_over_it`**, which is of the whole way over her ground alone: on the first stretch it comes later, and a road too long is the unsafe side.
- `spare`: what a 64th of the stretch, `(last - first) / 2 ** HALVINGS`, is worth in speed.
- **It keeps its own speed there, and the stretch says nothing of the pace, if** `there > NOTICES_WITHIN`, and `comes_down_to(stands_in(there), road) >= own`,
  and either `stands_within(road) >= own` or `stands_in(there) >= own + spare`.

Whether it is past her, the hold and the room are worked out as today, so somebody who wants to cross is never missed.

**`spare` is the brakes'**: a new `Brakes.gains_within(px, from)` answers `px * hard / (from + hard * NOTICES_WITHIN)`, the most `stands_within()` rises over
`px` from the speed `from` on, since it rises ever more slowly. `StandsAtOnce` answers nought: its `stands_in()` is `INF` there.

**Why the car does the same.** Nobody goes faster than a run, so she is nowhere on the stretch before `there`, and the sums of the brakes only grow.
- The first bound today is `comes_down_to(stands_in(soonest), begins + level)`, at least the one tested.
- The second (`_tightest()`, and `_before_she_is_in_front()`) ends its halving between a place that holds and one, a 64th on, that does not. So it answers at
  least `stands_within(road)`, and at least `stands_in(there)` less `spare`.
- `there > NOTICES_WITHIN` keeps "no pace at all", which holds a car before a junction however far off it is.
- **An arc's place passed over sets no `goes_on_at`**, so places today skips are looked at. That they say no less than its own speed is the bound that skip
  rests on: she nears a car on its arc by no more than `NEARS_HER_AT`.

**3.2 One at its own speed is not asked whether it sets off** (`CarStrategy.way_past()`): `may_set_off()` could only keep it from going faster, and
`_stood_for_her` counts only for one that has just begun to move. That is 23 in 100 of those asks. **It still counts as asked**: the skip stands after the check
that finds nothing to ask, so the standing cars' turns fall on the same ticks.

**`pace()`'s comment says** that no pace means none under the speed that was told. A standing car keeps its answer some ticks, and its own speed does not change meanwhile.

**Traps.** (a) The reach is taken off twice, since `seconds_to_reach()` counts it once more. With one, both walks were equal in every question and 80 of 40,000 drawn
cases were not. (b) `_is_too_far_off()` stays: without it a stretch that failed the new test could answer just under 185. (c) Without the guard at `INF` an event's car
passes the test on what should be the long path, and the comparison compares nothing.

## 4. What holds it

**In CI, for good: `tests/test_way_past_her_unchanged.gd`.** 6,000 cases drawn from a seed, about 4 s, both sides in one run.
- **Step 1, against a reference.** There is no path without the change, so the question as it reads on main is kept as `tests/fixtures/way_past_her_reference.gd`, with
  the sums it reaches and a header that says so, as `prediction_reference.gd` is (**writing-tests**, "A copy of the code written out again"). Pace, room, hold and setting
  off equal with `==`. **Its price**: a mend of the rule is made there too.
- **Step 2, two paths and no copy.** `of()` told a speed against `of()` told `INF`: `minf(pace, own)`, room, hold and setting off equal with `==`.
- **What is drawn.** Ways straight, laid over in steps, round quarter and half arcs of 24 to 90 px; the crowd's car and three events'; both brakes; own speeds of 130 to 185,
  and 74 to 300 for the events'; with her stroller and without; standing, walking, running; one to three crosswalks, hers now, soon or never, **their ground up to 360 px
  deep**: at 180 nothing reaches `spare`.
- **A stated share of each, or it compares nothing**: a pace, a hold, room, no pace at all, may not set off, she behind it, `_tightest()` reached, clear of the band, a
  stretch that keeps its own speed, an arc's place passed over.

**Rows.** `test_car_strategy`: told 300 px/s it drives as told `INF`; at its own speed with her in its way it keeps it and counts as asked; it is never faster than its own
speed. `test_vehicle_touch`: the band, with her walking through it and along it.

**Before each merge, on the branch and on main:**
- **`tests/probes/plush_lark_table.gd`, seeds 1 and 2, line for line the same**, and `plush_lark_off_the_main_road.gd`. These alone have real turns and lights at her.
- `leafy_magpie_who_meets_whom.gd`, the same counts.
- `tests/probes/lag_steps.gd`, mode `whole`: the same digests on days 1, 3, 5, 9, 13 and 14 of two cities and day 3 with `STEPS_TRUCK`. She walks in it.
- `tests/probes/plush_lark_tick_cost.gd`: a junction full of cars that turn is not dearer, the one place where the new objects could cost.

**Green:** the suites that follow above, `test_tuning_fairness` and its three tables, `test_crosswalk_step_out` and the one past a junction,
`test_car_turns_round_beside_her`, `test_long_car_in_traffic`, `test_police_car`. Beyond the moved calls none is edited. No `Tuning` number moves, so `docs/COSTS.md` does not.

## 5. What it saves

| Pull request | The question a tick, page | Saves here | Phone, reckoned |
|---|---|---|---|
| today | 840 µs, measured | | |
| 1 | about 390 | **about 0.45 ms** | about 0.7 |
| 2 | about 260 | **about 0.13 more** | about 0.2 |

- The shares are 0.47 and 0.31 of today's question, over 12,055 asks of two walks. The flat script's was 0.35 there and is 0.31 on the page.
- **Not exact for this form.** The trial had the lazy least time in the second share, which is now in step 1; it had no band test, which saves more; and
  a piece here makes one more object when it is first asked, which costs a µs or two an ask.
- **The kept method lookup takes about an eighth off both**: the question fell from 160 to 142 µs with it. Its own figure is being measured again.
- Step 2 is below what the crowd's whole tick can show. It is read off the pass's own timer.

**How it is timed:** in turns of 24 ticks inside one run on the page, with the harness of the first folder; a scratch build asks the reference on one turn and the module on the
other (step 2: `INF` and `own`).

**When to stop.**
- An answer, a line of the table or a digest that differs: found and reported, never tolerated, no suite loosened.
- Step 1 saves under 0.3 ms of the crowd's tick: reported before the pull request is opened, and step 2 is weighed again.
- After step 2, stop. What is left of the pass is spread: keeping over and picking the crosswalks about 0.2 ms, the loop over the cars up to 0.2, laying the way and her wish about 0.1 each.

## 6. Beside sunny-ibis' plan

This is the third row of its section 6, "telling the cars of her". **Step 1 first, beside its step 2** (the walkers' longer plan and the curb): they share no file and no proof. Then
step 2 here, then its step 4 (the lanes' queues and who is at which junction). Its section 2.4 holds: `_tell_the_cars_of_her()` still measures every car each tick.

**What follows it, each measured first and designed on its own:**
- **People on a car's road** (`PeopleOnTheRoad.ask()`, `CarOverALine.look()`): 0.55 ms, 11 asks of 50 µs, one car and one line reached through the same getters again and again.
- **The halo's projection** (`ExcitementSource._sample_expected_landed()`): 1.9 ms a picture with timers in, the largest of the kind, though not the crowd's.
- A third to a half of `CarStrategy._give_way()` (1.2 ms). Not the junctions, the curb's look or the ends of the steps: they decide, read the map or write to nodes.

**A builder may write a piece this way when** it costs 0.3 ms or more on the page; it is sums over values handed to it, with no map, node or draw in its loop; and calls outnumber
sums. **In this order, stopping when it is enough:** ask first what needs least; work out once what does not change in the ask, in the class that owns it; make no object in the loop;
last, write a small sum into the loop that calls it five times or more, inside its own class. Never a sum in two classes, never classes merged for speed. A suite
compares to the bit over drawn cases that hold what the walks do not.

## 7. Rejected

- **One flat class**: 36 to 41 µs where this takes 32 to 36 with step 2, and it would write the sums of four classes a second time and hold the crowd's brakes alone.
- **Native code now**: the orchestrating session's pick; about 0.3 ms more, for the same rule in two languages.
- **A look in the car before its way is laid.** It would save about 0.05 ms. It is a second statement of the rule, no suite would reach it, and `its_way()` sets where a turn begins
  (`CarTurn.begin_at()`), which the horn and the people's rule read.
- **Whole crosswalks tested against the fastest car's speed**: spares less than a stretch tested against its own.
- **A way in columns**: hands out how it is stored, and saves nothing.
- **Asking the standing cars sooner, since asks are cheaper**: fair, but cars would move on other ticks, and the proof that nobody moved would be gone.
- **Keeping an answer while nothing changed**: 22 in 100 of the asks are of cars that stand, and the list of what must not have changed is long.

## 8. For the player

Nothing. No car stops, goes or honks otherwise. The phone's next frame record is the one sunny-ibis' plan already asks for.

## 9. Least certain

1. Whether the desktop's shares hold on the page and on the phone.
2. What the band test and the piece's own object do to step 1's figure; neither was timed.
3. Real turns: equal in 19,923 drawn cases with made-up arcs. The table has yet to be run.
4. How the reference ages: five pull requests touched its four files in three days.

**Signed: Fable, Opus. 2026-12-25.**
