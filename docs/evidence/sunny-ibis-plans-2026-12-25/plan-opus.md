# What she means to a car's way: the Opus plan

Read against main at 3a72a0cf1. **Measured here** means `probes-opus/` (section 9): headless Godot on the desktop, the debug
build, not the page. **Measured on the page** means the two evidence folders the brief names. **Reckoned** is a share of the one
laid on the other. Nothing was measured on a phone.

## 0. In short

- **Keep the classes. The flat script's saving does not come from its being one class.** What makes the question dear is that the
  same numbers are worked out again at every place, that small objects are made on the way, and that one sum is made of eight
  calls. Taking those three out, with every rule still in the class that owns it, brings the question from 101 and 116 µs to 47
  and 54 on the two walks; the flat script takes 36 and 41 in the same runs.
- **Then tell the question how fast the car would go anyway.** A pace above that means nothing to the car, and most cars get
  exactly such an answer. With it the question takes 32 and 36 µs, less than the flat script, with all classes standing.
- **Both give today's answers**: 12,055 questions of the two walks and 40,000 drawn ones, arcs and the events' brakes included.
- Two pull requests: **0.45 ms a tick, then 0.13 more** (page, reckoned), on the phone about **0.7 and 0.2**.
- No native code, no flat class, no cache of answers, no change in who is asked when. Nothing for the player to decide.

## 1. What is asked today

`Crowd._tell_the_cars_of_her()` goes through the cars once a tick. One further from her than `_asks_within` is told "nobody". Each
that drives is asked (`CarStrategy.way_past()`), and the ones that stand share what is left of `MOST_ASKED` (4), one at the least,
in turns. `way_past()` first asks whether a loose box round its way comes near her (`HerOnTheStreet.is_near()`), then picks the
crosswalks that box touches, lays its way (`its_way()`) and asks `WayPastHer.of()`, and for some also `ask_to_set_off()`.

**What the two walks ask** (measured here, 12,055 questions, each whole walk, with the cars in and before):

| | walk a | walk b |
|---|---|---|
| asked | 6689 | 5366 |
| the answer changes nothing the car does | 79 in 100 | 74 in 100 |
| of the crosswalks asked about: not under its way at all | 46 in 100 | 44 in 100 |
| under it, and she does not want to cross | 46 in 100 | 47 in 100 |
| under it, and she wants to | 9 in 100 | 9 in 100 |
| the way is one straight piece | 83 in 100 | 82 in 100 |
| the way has an arc in it | **0** | **0** |

**The last row matters for every proof.** In these walks no car turns near her. So equal answers on them, mine included, say nothing
of turns. The drawn cases do (section 5).

**Who reads the answer** (this is what "changes nothing" rests on):
- `CarStrategy._give_way()` takes the lowest of its wants, the first being the lane's own speed (`cruise_speed()`). So a `pace()`
  at or above that is the same as `INF`. Its other read, `speed <= pace + 1` where `room()` is finite, is true for both, since a
  car is never faster than its own speed (`_give_way()` eases toward a want no higher; 0 of 12,055 were).
- `Crowd._give_way_at_junctions()` reads `holds_before_the_junction()`. Nothing else in `src/` reads a crowd car's answer.
- An event's car reads whether `pace()` is nought, and `minf(pace, ...)` through `EventCarBerth.go_at()`, whose `pace()` takes the
  lower of it and the car's own speed. So the same holds for `RouteSpec.speed()`.

## 2. Fewer questions

**The pick: no car is left out; the question itself ends early.** I tried a look before the question, one rectangle for a straight
way. It spared 57 to 67 in 100 of the cars and was wrong for none, but it costs 10 µs a car, holds for straight ways alone, and is
a second statement of the rule beside the first. Told its own speed, the question comes to about the same with no second rule. Nor
can a car simply be skipped before its way is laid: `_keep_over_for()` writes how far over it keeps, and `its_way()` writes where
its arc begins (`CarTurn.begin_at()`).

**2.1 Its own speed instead of the fastest car's.** Today a stretch is passed over where even a car at `FASTEST` (185 px/s) would
stand before she could be there (`WayPastHer._is_too_far_off()`), measured from a circle round the car (50 px) and with nothing said
of the road the car still has. The new test, asked of one stretch and one crosswalk, for a car that would go at `own`:

- `far`: from her middle to all the ground the car covers on that stretch over her crosswalk, as a box along its heading, less her
  reach and the px that count as touching. She has at least that far to go, however she turns.
- `there`: the greatest of `far / RUN_SPEED`, the seconds until the crosswalk is hers, and a least time to the crosswalk.
- `road`: the px before the car's ground is first over it.
- **It keeps its own pace there if** `there` is more than `NOTICES_WITHIN`, `comes_down_to(stands_in(there), road) >= own`, and
  either `stands_within(road) >= own` or `stands_in(there) >= own + SPARE`.

**Why that is the same answer.** She is nowhere on the stretch sooner than `there`, since she goes no faster than a run, and
`stands_in()` and `stands_within()` only grow with their argument. So:
- the first bound the question takes, `comes_down_to(stands_in(soonest), begins + level)`, is at least the one tested;
- the second (`_tightest()`, and `_before_she_is_in_front()` with her behind it) answers a speed at which one place holds and the
  next, a 64th of the stretch on, does not. That is at least `stands_within(road)`, or at least `stands_in(there)` less what a
  64th of the stretch is worth. **`SPARE` is that**: by my count the longest stretch over one of her grounds is about 360 px, a
  64th is under 6 px, and at 130 px/s a px of road is worth 2.1 px/s, so 12. It is set to 16, and a test holds it (section 5);
- `there > NOTICES_WITHIN` keeps "it has no pace at all", which holds a car before a junction however far off it is;
- whether it is past her, the hold and the room are worked out as today. They need no times, so she who wants to cross is never missed.

**A trap for the builder, which I fell into.** The time to the crosswalk asks `seconds_to_reach()` for her distance less her reach,
and that function counts her reach once more. The bound is therefore `(distance - 2 * reach) / RUN_SPEED`. With one reach every
question of the walks was still equal, and 80 of 40,000 drawn cases differed.

**2.2 The least time to the crosswalk is worked out only once a stretch needs it.** Today it is worked out for every crosswalk
under the way, before the first stretch is looked at. The value is the same; only when changes.

**2.3 One at its own speed is not asked whether it sets off.** `may_set_off()` false makes `_give_way()` take the lower of its want
and its present speed, and count `_stood_for_her`. At its own speed the first changes nothing, and the second is counted only for
one that has just begun to move, which it is not. That was 823 of 3,622 such questions. **It still counts as asked**: the skip comes
after the check that finds nothing to ask, so `is_worked_out()` answers as today.

**2.4 Left as it is, on purpose.**
- **The turns of the cars that stand.** `Crowd._ask()` counts who was worked out, and that says how many standing cars have their
  turn. A car taken out of that count would bring another's turn forward, and a car would set off some ticks sooner. That would be
  fair, since a fresher answer is nearer the rule, but it ends the proof that nothing moved. Every answer of `of()` keeps counting.
- **An answer kept while neither she nor the car moved.** Only 23 and 22 in 100 of the questions are of cars that stand. What would
  have to be compared (her facing, the seconds to her green, the car in front, its berth) is a list to keep true for a small saving.
- **A crosswalk too far off is not handed over.** The evidence tried it: 0.07 ms, under what its harness can show.

## 3. A cheaper answer

**3.1 Where the flat script's saving comes from.** The calls it still makes are ones the classes need too: one for a place, one for
the time she takes, one for a stretch over a ground. A call of another object's method costs 85 ns where an own one costs 78 (the
evidence's `pieces-of-a-script.txt`). So the line between classes costs nearly nothing. What costs is this, and it can go while they stay:

| Today | Instead |
|---|---|
| `VehicleFootprint.core_extents()` at every place, several calls deep, two or three times a place | once a stretch, as the way is laid |
| `HerGround.reach()`, her facing and her stroller's distance anew each time | once, as `HerGround` is made |
| `HerGround.circles()`: a new array at every question about her | her middle, her stroller and its radius asked for |
| `HerGround.seconds_to_reach()`: 8 calls of `_reaches_in()` in one answer | its sums written in the loop, in that same method |
| `where_she_walks()`: 10 new `HerGround` or more, each asked for its arrays | places in one packed array |
| `Piece.over()`: `position[axis]` in a loop over two axes | the two axes written out |

**3.2 The classes.** The layers stay as `tools/layer_map.py` has them.

| Class | Today | Then |
|---|---|---|
| `HerGround` (data) | keeps three values, works the rest out | the same methods and constructor. It works out what follows from the three as it is made. `seconds_to_reach()` holds the halving with its sums; `_reaches_in()` goes. New: `has_stroller()`, `stroller()`, `stroller_radius()` |
| `VehicleThere` (new, data, `src/vehicle_there.gd`) | `DrivenWay.Piece`, and those questions of `VehicleTouch` that take a place and a heading | **a vehicle on one straight stretch, nought px long for a single place**: its ground as seen there is worked out as it is made. It answers `over()`, `is_past()`, `side_touched()`, `seconds_until_touched()`, `seconds_until_in_front()`, `far_from()`, `straight_on_until()`, `where_she_walks()`, `walks_off()`, `gap()` |
| `VehicleTouch` (data) | every question, each with `at` and `heading` | the vehicle alone: `there(at, heading)`, `reach()`, `is_out_of_reach()`, `gap_in_a_turn()`, and the constants |
| `DrivenWay` (model) | knows no vehicle, so every asker is handed the way and the vehicle | made for a vehicle (`DrivenWay.new(vehicle)`), so its stretches are `VehicleThere`. Otherwise its interface stays |
| `WayPastHer` (world) | hands `touch` through every function | the same functions without `touch`, and `of()` is told `own` (step 2). The answer stays an object of its own |
| `WayPastHer.Brakes`, `StandsAtOnce` | | untouched |

**Where the sums live: once each.** `VehicleTouch`'s questions move and are not copied. What asked `touch.side_touched(at, heading,
her)` asks `touch.there(at, heading).side_touched(her)`: `EventCarDriving.gap_to_her()`, four suites, `tests/step_out_rig.gd` and
one probe.

**3.3 How `_ask()` then reads**, for one crosswalk, in the order of the rules it holds:

```
where the way first comes over her ground; nowhere: done
from when it is hers; never, or so late that the fastest car stands in time: done
for each stretch over it, as far as she leans:
    a place of an arc before the next that can matter: next
    it keeps its own pace here (2.1): note whether it is past her, next
    she is behind it from here on: it stands before she is in front of it
    else: no faster than it stands from before she is there, at the place that holds it down most
past her, or not hers yet: done
she wants to cross: it holds.  She steps out and does not walk off: it stops short of her
```

`_is_too_far_off()` goes in step 2, where the new test takes its place. The rest are today's functions with fewer arguments.

**3.4 Where this keeps the principles, and where it bends them.**
- Kept: a fact is derived once, by the object that owns it, and handed round. No field is read across classes. The two kinds of
  brakes stay two implementations of one interface, which a flat form written for the crowd's brakes alone breaks.
- Bent, in three places: the halving in `seconds_to_reach()` has the sum of `_reaches_in()` inside it; `over()` has its few lines
  once for each axis; `where_she_walks()` keeps her and her stroller as places in an array. Each is inside one method of the class
  that owns the rule, and its comment says in words what the sum is.
- `Tuning.quickness()` stays a call, since the sum is `Tuning`'s, and `_seconds_to_cover()` an own method. The times above have both.

**3.5 Not done.**
- **No object is kept and filled anew.** Filling one is a call with as many arguments as making it, and laying the way cost the
  flat script on the page what it costs the classes (83 and 85 µs a tick). It would also be wrong for the events:
  `RoadShare.asks()` keeps the way it is handed, and the crowd reads it later in the tick.
- **No packed columns in `DrivenWay`.** An own field is read in 4 ns, a packed array in 20, and its readers would know how it is stored.

## 4. Both askers

One `WayPastHer.of()` for both. The crowd's car hands `cruise_speed()` as `own`, the event's its `RouteSpec.speed()`
(`EventCarDriving._asks_its_way()`), with `StandsAtOnce`. For that one `stands_in()` is `INF` past `NOTICES_WITHIN`, so the test of
2.1 comes down to "she cannot touch it within two ticks". 15,811 of the drawn cases are of `StandsAtOnce`, with a crawl and without,
on the ground of four kinds of vehicle, at 74 to 300 px/s: all equal.

`EventRouteWalk.its_way()` lays its way for the row's ground. An event's car lays it up to four times a step, for different lengths.
That is dear for one car, but they are few beside the crowd's 34. What they cost was not measured, and it is not touched here.

## 5. Proof

**In CI, for good.** `writing-tests` names this case ("A copy of the code written out again, to check an optimization of it"):
where the code has a path without the shortcut, the two paths are compared; where it has none, a reference is kept among the fixtures.

1. **`tests/test_way_past_her_unchanged.gd`, the reference** (step 1). `tests/fixtures/way_past_her_plainly.gd` has the question as
   the rules say it, with nothing kept between two places: today's sums in one file, its header saying what it is, as
   `tests/fixtures/prediction_reference.gd` does for the projection. 6,000 drawn cases, both sides in one run, so no platform's
   rounding is in it: pace, room, hold and setting off equal **to the bit**. Drawn as `probes-opus/drawn.gd` draws them: straight,
   moved over in steps, a quarter and a half arc of 24 to 90 px; four vehicles; both brakes; with her stroller and without;
   standing, walking, running; one to three crosswalks. About 4 s. It checks that enough of the answers ask something of the car.
   **Its price**: whoever changes the rule changes it there too.
2. **The same suite, its own speed told or not** (step 2): `of()` with `own` against `of()` with `INF`, no copy needed. Equal is the
   pace as the car takes it, `minf(pace, own)`; room, hold and setting off to the bit. The mistake of 2.1 would show about 12 times in 6,000.
3. **A row for `SPARE`**: the longest ground `CrosswalkWish` can lay and the longest car that brakes, and what a 64th of it is worth.
4. **Rows in `tests/test_car_strategy.gd`**: a car told 300 px/s and one told `INF` drive alike; one at its own speed with her in
   its way keeps it and is counted as asked.

**Before each merge, on the branch and on main:**
- `tests/probes/plush_lark_table.gd`, seeds 1 and 2, every line of its output the same and not only its sums. It is the check
  with real cars that turn at her.
- `tests/probes/lag_steps.gd`, mode `whole`: the digests of everybody's place and speed, days 1, 3, 5, 9, 13 and 14 of two cities,
  and day 3 with `STEPS_TRUCK`. She walks in it, which `test_crowd_plans_unchanged` lacks.
- `tests/probes/plush_lark_tick_cost.gd`, the full junction, for the dearest tick.

**The fairness suites stay green unedited**, but for the constructor and the moved calls: `test_way_past_her`, `test_vehicle_touch`,
`test_tuning_fairness` with its three tables, `test_crosswalk_step_out` with its companion past a junction, `test_event_car_step_out`,
`test_car_past_the_curb`, `test_event_car_past_the_curb`, `test_car_turns_round_beside_her`, `test_police_car`,
`test_long_car_in_traffic`, `test_road_share`, `test_lane_berth`. No number of `Tuning` moves, so `docs/COSTS.md` does not.

**Determinism.** Nothing draws, nothing is kept from one tick to the next, no order changes.

## 6. The steps

| | Pull request | The question, a tick on the page | Saves here | Phone, reckoned |
|---|---|---|---|---|
| today | | 840 µs, measured | | |
| **1** | the question's numbers are worked out once: section 3, without section 2 | about 390 | **0.45 ms** | about 0.7 |
| **2** | it is told its own speed: 2.1 to 2.3; what `HerOnTheStreet` can say of a crosswalk once a tick (`leans_over()`, its ground with her on it) it works out as it is made | about 260 | **0.13 more** | about 0.2 |

How reckoned: 840 µs times the shares measured here (0.47, then 0.31). The flat script's share was 0.35 here and is 0.31 on the page,
so the page looks no worse than this says. `_tell_the_cars_of_her()` would go from 1.5 ms to about 0.9, where the flat script brings it;
native code comes to 0.65. The phone's figures use the evidence's own step from page to phone (0.5 to 0.8). **With the kept method
lookup in, each is about an eighth less**, since it makes the same calls cheaper.

- **Step 1 is one pull request, not three.** `VehicleThere` moves the questions and works the values out at once; half of it would
  leave two homes for the same sums.
- **The order beside sunny-ibis' steps.** Step 1 first: its saving is measured as a share, where sunny-ibis' step 2 (about 1 ms) and
  step 4 (about 0.35) are worked out, and it is proven by equal answers. Its files (`src/her_ground.gd`, `src/vehicle_touch.gd`,
  `src/world/`, one or two functions each of `CarStrategy`, `EventRouteWalk` and `EventCarDriving`) are in neither of their plans, so it
  can be built beside their step 2. Then this step 2, then their step 4.
- **It stops here.** The rest of `_tell_the_cars_of_her()` is spread over six places. The largest is what `way_past()` does round the
  question, about 0.2 ms a tick at 40 µs a car with the timers in it: the box, the berth, picking the crosswalks. I did not look inside it.
- **What stops a step:** an answer that differs, which is found and never tolerated. Or step 1 saving under 0.3 ms of the crowd's tick
  on the page, in turns inside one run: then the shares do not carry over, and step 2 is weighed again.

## 7. What it teaches for the rest

**The rule for a builder: a piece may be written this way when all of these hold.**
1. **It is measured on the page** at 0.3 ms a tick or a picture, or more. Below that the harness cannot show the saving.
2. **It is sums, not decisions**: it is handed values, answers values, writes to nobody, and asks neither the map nor a node in its loop.
3. **It is asked less first.** Is the answer read at all, and can a bound the code already has be told more? Only what is left is made cheaper.
4. **Then in this order, stopping when it is enough:** what is the same for the whole question is worked out once by the object that
   owns it; no object or array is made inside the loop; last, a small rule's sum is written into the loop that calls it, only inside
   the class that owns the rule, and only where one answer calls it five times or more.
5. **No sum has two homes in `src/`**, and no classes are merged for speed: the call between them is not what costs.
6. **A suite compares it to the bit over drawn cases**, and the drawing covers what the recorded walks do not contain.

**Which pieces are of the kind** (page, with timers, so too high; read as shares; the last column is by reading, not by trying):

| Piece | A tick, cars in | Of this kind? |
|---|---|---|
| people on a car's road (`PeopleOnTheRoad.ask()`, `CarOverALine.look()`) | 0.55 ms, 11 asks of 50 µs | **Yes, the next one.** Sums over one car and one line, reached through `car.lane()` and `lane.turn()` again and again. What is the same for all who walk there is the car's: worked out once a car. `GapInTheTraffic` asks the same `CarOverALine`, so it would gain too |
| a car's speed (`CarStrategy._give_way()`) | 1.2 ms, 33 of 35 µs | Half. About ten wants, most of them a few short calls. First ask which of them can be none: no figure near, no turn, no pocket |
| the halo's projection (`ExcitementSource._sample_expected_landed()`) | 1.9 ms **a picture** | **Yes, and it is the largest**, though not of the crowd: a loop over samples with a call for the field in each. It asks a wall grid where the field is not nought, so only its sums count. It has a reference suite already (`tests/test_prediction_reuse.gd`) |
| who is at which junction and who goes, the lanes' queues | 0.7 and 0.3 to 0.4 ms | No. Lists and sorting: sunny-ibis' step 4 keeps them |
| the curb's look (`WaitAtTheCurb.advance()`) | about 1.3 ms with the rest of those ticks | Not before sunny-ibis' step 2. It asks the map and the lights and writes places |
| the end of a car's tick, the figures' gathering | 0.85 and 0.45 ms | No. They write to nodes and fill grids |

Each is a pull request of its own with its own measurement. None is designed here.

## 8. For the player, and what I am least certain of

**For the player: nothing.** No car stops, goes or honks otherwise, so there is nothing to see and nothing to choose. That cars which
stand in a crowded junction are asked in turns is already open to their overturn (the record plush-lark), and stays as it is.

**Least certain, most first:**
1. **That the shares hold on the page and on the phone.** They are from the debug build on the desktop. The one check I have, the flat
   script's share on both, speaks for it.
2. **What step 2 brings beyond step 1.** 0.13 ms is under what the crowd's whole tick can show; only the question's own timer will
   show it.
3. **`SPARE`.** The argument is in 2.1, the longest stretch counted by hand. The probe ran with 10 where the plan says 16; 16 only
   ends the question early less often, so the equal answers hold for it too.
4. **Arcs.** Equal in 19,923 drawn cases with made-up arcs. A real `CarTurn` near her is in `plush_lark_table`, which I did not run.
5. **How the reference ages.** It is a second statement of a rule, and five pull requests touched its four files in the last three
   days. The other way is to delete it once both steps are in and keep the comparison of step 2 alone. My pick is to keep it, as the
   projection's is kept.

## 9. The probe

`probes-opus/`, on 3a72a0cf1, the machine's load 6 to 35:
- `shaped.gd`: the form of section 3 with the test of 2.1, as inner classes of one scratch file. No proposal for its layout; it keeps
  its stretches and fills them anew, which 3.5 then drops.
- `census.py`: has each question of a crowd's car asked of today's form, the flat one and the new one twice, compared and timed, and
  says who asks what. `ways.py`: the walks of the two phone records. Both go with the harness of
  `docs/evidence/sunny-ibis-phone-time-2026-12-25/probe/` (`patch.py --bare`).
- `drawn.gd`: the 40,000 drawn cases. `read.py` prints what a run wrote.
- `census.txt`, `drawn.txt`: what they printed. `census-first-runs.txt`: the same walks before the question was told its own speed.

| Measured here, µs a question | today | flat script | section 3 | with its own speed told |
|---|---|---|---|---|
| walk a, 6689 | 101 | 36 | 47 | 32 |
| walk b, 5366 | 116 | 41 | 54 | 36 |
| drawn, 40,000 (setting off always asked) | 307 | | 112 | 104 |
| of those with an arc, 19,923 | 473 | | 171 | 160 |

The laying of the way is in none of them. The crosswalk's ground with her on it was worked out outside the timer for the last two
columns, and inside it for the first two. Step 2 makes that so, once a tick; in step 1 the question is a little dearer than shown.
