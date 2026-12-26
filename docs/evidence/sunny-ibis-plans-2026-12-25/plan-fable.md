# What she means to a car's way, asked by fewer cars and answered without its many calls: the Fable planner's plan

For the debate. Read against main at 3a72a0cf1. **Measured** means the two evidence folders
(`docs/evidence/sunny-ibis-phone-time-2026-12-25/`, and `docs/evidence/sunny-ibis-the-same-code-faster-2026-12-25/` on the branch
perf-the-same-code-runs-faster). **Counted** means this plan's own probe (`probe/` beside this file: both of the phone's walks
replayed natively through `tests/probes/lag_steps.gd` with counters in a scratch checkout; it times nothing on a page and
builds nothing). **Worked out** means arithmetic on those. Nothing here was built.

## 0. The shape

- **The rule is not touched**: no clause, no number, no order among the cars. Two things change: which clause of it is asked
  first, and how its sums are reached.
- **Cheaper first, fewer second.** The cheaper answer is the same to the bit and is most of the saving. Fewer questions is
  small after it, and is the half that touches the fairness contract's edge.
- **The classes stay, and every sum stays in its class, once.** What goes is the object made for one sum, the question asked
  a part at a time, and the fact worked out again at every call. The flat script of the evidence is not the proposal.
- **An early answer is a clause of the rule, asked before the way is laid.** Never a rule by street, light, turn or distance
  from her: the record plush-lark has what those cost.
- **One question for both askers**, whose brakes are what differs, and **both halves held in CI** against the question as it
  reads today, kept among the fixtures.

## 1. What is asked today, and what an ask is made of

`Crowd._tell_the_cars_of_her()` (`src/crowd/crowd.gd`) goes through every car once a tick. One further off than `_asks_within`
(`Tuning.CAR_JUNCTION_SIGHT` and the longest block) is told nobody. Every car that drives is asked
(`CarStrategy.way_past()`), and the ones that stand share what is left of `MOST_ASKED` (4), one at the least, in turns.
`way_past()` (`src/crowd/car_strategy.gd`) answers at once where a box round all the car will drive over (`_ground_ahead()`)
meets nothing of hers (`HerOnTheStreet.is_near()`). Otherwise it keeps over for her (`_keep_over_for()`), picks the crosswalks
whose grown ground that box meets, lays its way (`its_way()`, a `DrivenWay`), asks `WayPastHer.of()` and, where it stands or
has only begun to move with her near, `ask_to_set_off()`.

| A tick on the desktop page, 34 cars (measured) | cars | each | a tick |
|---|---|---|---|
| told nobody, too far off, or standing and not its turn | about 18 | | in the 0.2 ms the loop costs |
| asked, no way needed | 10.8 | 8.6 us | 0.09 to 0.12 ms |
| asked, the way worked out | 5.4 | 218 us: the way 16, the question 160, the rest 42 | 1.15 to 1.24 ms |
| her wish, once (`CrosswalkWish.follow()`) | | | 0.09 ms |

**Inside the 5.4, counted** on the two walks (12,674 asks; the replay has 20 to 23 cars, 3.0 to 3.2 asks a tick):

- **Every way asked about was straight.** No car on a turn was asked on either walk, and no crosswalk of a main road with its
  light: day 1 of these two cities has neither near her. So nothing counted here says anything of arcs or lights.
- An ask has 2.0 to 2.1 crosswalks and 1.8 to 2.0 pieces of way. **On 42 to 43 in 100 of the crosswalks the way is over none of
  her ground** and `WayPastHer._ask()` returns at its first test. In the rest it asks 1.4 to 1.5 places how soon she could touch
  the car there and 1.3 to 1.4 how soon she could be in front of it.
- **Whether it sets off is asked in 28 to 31 in 100 of the asks**, and costs about as much as the crosswalks' question when it
  is (70 to 85 us against 80 to 85, native, counters in). A car at a steady speed counts as "not speeding up", so every car
  that drives past her on the sidewalk is asked it.
- **By time, native:** the crosswalks' question 58 to 60 in 100 of an ask, setting off 15 to 17, laying the way 9 to 10, keeping
  over 8, picking the crosswalks 7.
- **What comes out:** nothing at all, to the bit, in 40 to 44 in 100; no hold, no room and no pace under the fastest car's
  speed (`WayPastHer.FASTEST`, 185 px/s) in 74 to 75; nothing the car's own speed is below in 76 to 78, the evidence's 4 of 5.

**So the 160 us is not many places.** It is a few places, each reached through thirty-odd calls, with a new array of her circles
made at every one. `VehicleTouch` calls `HerGround.circles()`, which builds an `Array[Vector3]`, in seven of its methods and
`HerCrossing.ground_with()` does in an eighth; each of them asks `VehicleFootprint.core_extents()` again, two or three calls deep;
`HerGround.seconds_to_reach()` calls `_reaches_in()` eight times and `_seconds_to_cover()` twice; and `WayPastHer`'s helpers are
statics handed six to nine things each (`_tightest()` nine). The evidence says the same from the other side: two thirds calls
and small objects, a quarter the interpreter's sums.

## 2. A cheaper answer (step A)

**Four moves, each in the class whose sum it is**, so each stays on its layer (`tools/layer_map.py`): her ground and the touch
are data, the way is model, the question is world. No dependency turns round and nothing is fetched.

1. **Her ground derives once what every sum asks again** (`src/her_ground.gd`). `_init()` works out her circles (a
   `PackedVector3Array`, which `circles()` hands out with nothing made), her reach, how far her stroller's middle is from hers,
   and the way she faces. `seconds_to_reach()` becomes one method with its halving written out: the reach at nought seconds
   once, and the sum of `_reaches_in()` inside the loop. `_seconds_to_cover()` stays, asked twice. `Tuning.quickness()` is still
   called: it is the game's rule of how she speeds up and is written nowhere else.
2. **The touch answers a place in one call, and remembers its ground along the heading it was last asked about**
   (`src/vehicle_touch.gd`). A new `seconds_before_she_touches(at, heading, her, going)` is `WayPastHer._seconds_at()`'s two
   asks in one, `INF` where she touches its back alone, with her seen from the vehicle once instead of twice. `_core_along(heading)`
   keeps one answer of `VehicleFootprint.core_extents()`: a way's pieces mostly share a heading. Every other method keeps its
   name and its meaning, so `tests/test_vehicle_touch.gd` and the strike's `gap()` do not change.
3. **A way holds its pieces in columns** (`src/world/driven_way.gd`): where each begins, its heading, its length and how far
   along it begins (the last two as `PackedFloat64Array`: a 32-bit column would change the answers). `goes_straight()`,
   `passes()`, `turns_onto()`, `touches()`, `turns_after()` and `length()` stay. `Piece` goes; `over(i, ground, half)` is the
   way's own; the question takes the four columns once an ask. `pieces()` has three other readers, which read the columns:
   `RoadShare.room_along()` and `_drives_into()` (`src/world/road_share.gd`), and `EventCarDriving._berth_for_her()` and
   `_clears_its_way()`. **This is the move for cars that turn**: an arc is a place every 4 px (`PLACES_EVERY`), one or two dozen
   objects on a quarter turn, each asked a dozen calls for each crosswalk. The two walks have none, so its saving is shown by
   `tests/probes/plush_lark_tick_cost.gd`, the junction staged full of cars that turn.
4. **The answer holds what it is asked about for as long as it is asked** (`src/world/way_past_her.gd`). `of()` already makes the
   answer and calls its `_ask()` for each crosswalk. It puts the way's columns, the touch, the brakes, her ground and her
   velocity into the answer's own fields first and takes them out last, so `_seconds_at()`, `_tightest()`,
   `_before_she_is_in_front()`, `_stands_before_her()` and `_is_too_far_off()` are methods with two or three arguments. `_touched`,
   a dictionary by piece, becomes a column by index. `_ask()` keeps its order, its comments and its shape.

**And one outside the question:** `HerOnTheStreet` (`src/world/her_on_the_street.gd`) works out each crosswalk's grown ground
once a tick, where `way_past()` asks `leans_over()` for every car and crosswalk and `_ask()` grows the same rectangle again.

**What stays an object, and why**

| Stays | What it costs | What it buys |
|---|---|---|
| `Brakes` and `StandsAtOnce`, four methods, asked by the question | about 8 calls an ask, 1 us | one question for both askers with no branch in it (section 4) |
| `VehicleTouch`, `HerGround`, `HerCrossing`, `DrivenWay` | 3 to 5 calls a place where there were thirty-odd | each sum once, in the class that owns it, held by that class's suite |

**"Objects kept and filled anew" is not used.** A tick has five asks of two objects each. The many an ask made were her
circles and an arc's pieces, which moves 1 and 3 take away. A kept answer for each car would save about 2 us a tick and
would let the answer a car was told change under whoever still holds it.

**Where one flat script would break the principles, and what this keeps**

| designing-classes | The flat script of the evidence | This plan |
|---|---|---|
| a sum in one place | copies the sums of `VehicleTouch`, `HerGround`, `DrivenWay` and `HerCrossing`; the originals stay for the strike, the berth and the road share, so each is written twice | each stays where it is |
| fields are not API | its harness reads `ground._at`, `crossing._ground`, `_car._core` | values are handed over by methods, once an ask or once a tick |
| handed what it depends on | a vehicle is six numbers; no suite can hand it a touch or brakes of its own | `of(way, touch, brakes, her, going, crossings)` as it is; `tests/test_way_past_her.gd` unchanged |
| a mode is configuration | the crowd's brakes only; the events' would be a second script or a branch at twelve sums | `StandsAtOnce` is the configuration |
| the layers | one file under `src/crowd/`, the simulation, with sums of data, model and world in it | each sum on the layer it is on |

**Its interface after:** `WayPastHer`'s as today, `of()` and `ask_to_set_off()` with their arguments. `DrivenWay.pieces()` and
`pieces_near()` go with their last readers. **The saving, worked out:** an ask keeps about 60 calls of other objects where the flat script keeps none: about 8 us over its
52, so **about 60 us against 160, and 0.5 ms a tick here** (the flat script measured 0.6 in the pass); with the engine's kept
method lookup in, a tenth less. **Phone, reckoned: 0.75.** It is not measured, and the builder says before the pull request is
opened if the question costs more than 75 us.

## 3. Fewer questions (step B)

**What bounds an answer** is in the question's own words (`WayPastHer`'s header): a place is reached no sooner than she can
touch the vehicle there, no sooner than she can be on that ground, and no sooner than she has the right to it. The first
needs the way. The other two need her place, her speed, her right and the car's brakes, and are asked first.

| A crosswalk can hold nothing of this car when | It is | The answer against today's |
|---|---|---|
| **N0** its way is over none of her ground on it | `_ask()`'s first return (`comes_over_it == INF`) | the same to the bit |
| **N1** it is not hers in time | `_ask()`'s second and third returns (`hers_in` never, or so late that `brakes.stands_in(hers_in)` is `FASTEST` or more) | the same to the bit |
| **N2** she wants nothing there and cannot be on it in time for this car | `_ask()`'s pace sum with both its numbers at their least | no pace, where today's is one of `FASTEST` or more |

**N2 in full.** `sooner_no` is the later of her right and `her.seconds_to_reach()` to the crosswalk's nearest place, as `_ask()`
works it out; `S` is `brakes.stands_in(sooner_no)`; `d` is the road the car has before any of its ground is over the crosswalk's
grown ground. The crosswalk is none when `not wants_to_cross()`, `not steps_out()`, `sooner_no > NOTICES_WITHIN`, and either
`S >= FASTEST + slack`, or both `brakes.comes_down_to(S, d)` and `brakes.stands_within(d)` are `FASTEST` or more.

- **No hold and no room**: `_ask()` sets them only for a crosswalk she wants or steps out on.
- **No "no pace at all"**: that needs a place she could touch within `NOTICES_WITHIN`, and every place counts from `sooner_no` on.
- **No pace under `FASTEST` from a place she is not behind**: each is `comes_down_to(stands_in(soonest), road)` with
  `soonest >= sooner_no` and `road >= d`, and both sums only grow with their numbers, for both kinds of brakes.
- **Nor from one she is behind** (`_before_she_is_in_front()`): it answers `INF` or `stands_within()` of a road of `d` or more,
  and with `S` over `FASTEST` its halving ends within a 64th of the piece below where the two meet. **`slack` is that 64th
  turned into speed**: what `stands_within()` rises over it from `FASTEST`, about 10 px/s for a straight of 430 px, about what
  a car on no turn lays (`_straight_ahead()`). It is worked out from the brakes and the way's length, and is no tuned number.

**Who sees the difference, and why it is fair.** Nobody. A crowd's car wants its lane's speed at the most
(`CarStrategy._give_way()` begins from `_lane.cruise_speed()`, drawn from `Tuning.CAR_SPEED`, 130 to 185) and takes the least of
its wants, so a pace of 185 or more and no pace are one speed. It reads the pace twice more: with room, which N2 never has,
and under 1 px/s. **An event's car gets the same answer to the bit**: `StandsAtOnce.stands_in()` is `INF` past
`NOTICES_WITHIN`, so every place answers `INF` today. That matters, since the fire engine drives at 190 and a pace of 185
would hold it.

**Setting off, N7: she is and stays clear of the band its sides sweep.** For each piece of the way within the road asked about
and each of her circles: on the same side of that piece's line now and after `VehicleTouch.SEES_HER_COME` (0.6 s), and further
from it than half the vehicle's width, her circle and `TOUCHES_WITHIN` at both. Then `DrivenWay.touches()` finds no circle
within reach beside it at any step of her walk, and she pushes against nothing. It is `WayPastHer._meets_her()`'s first test,
and the same to the bit. **The same side has to be asked**: without it the probe's first form called her clear in 28 of 2,618
asks where the car was not to set off; that she walks through the band inside the 0.6 s is the reading, and with the test in
there is none.

**Where they sit: one set of tests, two callers.**
- **In the question**, for each crosswalk: N1 and N2's first half before the pieces are looked at, N0 as today, N2's second
  half at the first piece over the grown ground, where `d` is exact. N7 at the top of `_meets_her()`.
- **In the car, before it lays its way** (`CarStrategy.way_past()`, and `EventCarDriving._asks_its_way()` the same way): the
  same tests with what is known without a way. For N0, the box round the car's ground on its way: for a car on no turn the
  line `_ground_ahead()` has, grown by its half length along and by its half width and as far as it is or will be over
  across, where `_ground_ahead()` grows by `nose` all round (its half length, 44 px across the screen for a half width of 23).
  For N2, `d` as the distance from the car to the grown ground less the furthest corner of its ground. For N7, that band. A car
  on a turn takes today's box, and for N7 lays its way. **Where every crosswalk is none and it is not asked to set off, or is
  clear, no way is laid.**
- **A crosswalk is never dropped from the list handed to `of()`**: `of()` gathers `steps_out` over all of them for the crawl
  past somebody at the curb. The car only decides whether to ask at all.
- **An answer that needed no way counts as an ask, as today** (`is_worked_out()`), so the standing cars' turns under
  `MOST_ASKED` fall on the same ticks and everybody's place stays the same tick for tick.

**Counted.** No case in 7,279 early answers where today's answer held, slowed below `FASTEST` or kept a car standing. N7 calls
her clear in 62 to 77 in 100 of the asks about setting off. N1 never came up.

| Tests | Asks that need no way | Their share of the time of way and question |
|---|---|---|
| N0 with N7 | 14 to 15 in 100 | 3 to 4 in 100 |
| and N2's first half | 40 to 46 | 20 to 24 |
| and N2's second half | 57 to 58 | 34 to 37 |

**The saving, worked out.** The asks that go are the cheap ones. Alone, step B takes about a third of an ask, **0.35 ms here**.
After step A the question is 0.4 of what it was and the way is not, so **0.17 ms here, phone 0.25**. That is under what two
equal halves of a run differ by in the whole crowd tick (0.36), so it shows on the pass's own timer and nowhere else.

**Not built, each on purpose**
- **Another boundary** than `_asks_within`, or cars asked every second tick: `NOTICES_WITHIN` (2 ticks) is in every pace.
- **Early answers that do not count under `MOST_ASKED`.** The standing cars would be asked sooner: a change for the better
  that moves ticks, so the proof by equal places would be gone for it.
- **`_ground_ahead()` itself made tighter.** It also decides who keeps over and who is asked to set off.

**Beside sunny-ibis' plan.** Its 2.4 has `_tell_the_cars_of_her()` measure every car each tick and end a car's plan inside the
boundary: the loop, the boundary and the telling stay. Its section 6 reckons "at most about 0.6 of 0.9" for this row: A and B
together are 0.7 of 1.15 to 1.24.

## 4. Both askers

- **One class, one path.** `EventCarDriving._asks_its_way()` calls `WayPastHer.of()` and `ask_to_set_off()` with
  `StandsAtOnce`, the way `EventRouteWalk.its_way()` lays and `WhereSheIs`'s ground, velocity and crossings; `CarStrategy`
  calls them with `Brakes`, `its_way()` and `HerOnTheStreet`'s. Step A changes what is under those two calls; step B's tests
  ask the brakes they are handed. No second copy, no flag for whose car it is.
- **Why the brakes stay two classes.** With a hard brake of `INF` the base sums give `StandsAtOnce`'s `stands_in()` and
  `stands_after()`, but not `stands_within()` (`INF` less `INF`) nor `comes_down_to()`, which is another rule. Two of four
  would need a branch, so the override is the plainer form.
- **The events hear her a tick apart from the crowd**: they step first (sunny-ibis' plan, 2.2), with this tick's ground and the
  crosswalks the crowd's `CrosswalkWish.follow()` found on the tick before. So nothing derived about her is kept on
  `HerCrossing`, which both read. **What an event's car gains is small**: few drive at once. Not a step here.

## 5. What this teaches for the rest

By the tables of the two folders (desktop page, 34 cars) and by reading the code.

| Piece | A tick | Of the kind? |
|---|---|---|
| `PeopleOnTheRoad.ask()` with `CarOverALine.look()` (`src/crowd/`), and `GapInTheTraffic`, which asks the same sums | 0.5 ms, 11 cars at 46 us | **yes**: a car's way over a walker's line, read through a dozen getters of a kept object in `_is_in_the_way()` (`_over.room()`, `half_body()`, `half_strip()` and `is_on_it()` twice each) and `car.distance_to_junction()` three times; its cheapest test, whether anybody is on that road, comes after them |
| `CarStrategy._give_way()` | 1.2 ms with fine timers, 35 us a car | **a third**: ten wants, each a root behind getters (`_mover.speed()` five times, `_lane.junction_hold()` three); `_room_to_stop_in()` and `_distance_to_a_figure()` read the map and the separation grid |
| who goes at a junction (`Crowd._give_way_at_junctions()`) | 0.3 | no: decisions through chains of getters, few sums; who is where is step 4's |
| a walker's step, `CrowdAgent.end_the_frame()`, `SeparationPass` | 2 to 4 | no: the map is read and the engine's nodes written; plans are their lever |

**The rule for a builder.** A piece may be written this way when all of these hold:
1. **It is dear enough to show**: 0.3 ms a tick on the page in turns, or 20 us an ask at ten asks a tick.
2. **It is sums**: what goes in is numbers handed over. No map lookup, no engine node, no random draw and no state of another
   class inside its loop.
3. **Calls outnumber sums**: a place is reached through ten or more calls of other objects, or makes an object.
4. **The moves, in this order, stopping at the first that is enough**: the clause that needs least is asked first; what does
   not change within the ask or the tick is derived once and handed over; the owner of a sum answers a whole place in one
   call; a list read in a loop becomes columns.
5. **Never**: a sum copied into another class, a field read across objects, a second form for a mode, a layer crossed.
6. **It can be held**: the plain form goes to the fixtures and a suite compares the two over drawn cases, exactly; an early
   answer is compared with the full path. **And it stops** where the saving in turns is under a third of the piece.

## 6. Proof

- **The reference** (**writing-tests**, "Five kinds that look like restatement": the copy that is kept, since the module has
  no path without the optimization). `tests/fixtures/way_past_her_reference.gd` is the question as it reads on main, with the
  sums of `DrivenWay.Piece`, `VehicleTouch` and `HerGround` it reaches, and a header that says so, as
  `tests/fixtures/prediction_reference.gd` is. **The rule is in two places from then on**, and a mend of it is made in both.
- **`tests/test_way_past_her_unchanged.gd`, in CI.** Cases drawn from a seed: ways that are straight, laid over in pieces as
  `LaneBerth.lay()` lays them, round an arc and round a corner; her with and without her stroller, facing every way, standing,
  walking and running in eight directions; one to three crosswalks of each kind of right, wish and step; both brakes. It asks
  the fixture and the module and compares pace, room, the hold and setting off with `==`. It asserts a stated share of each
  kind of answer (a pace, a hold, room, no pace at all, may not set off, nothing), or it compares nothing.
- **For step B the same suite**, with one clause it states: for the crowd's brakes a pace of `FASTEST` or more and no pace are
  the same. For `StandsAtOnce` it stays `==`. It asserts the share answered early. One row in `tests/test_car_strategy.gd`: a
  car told a pace of `FASTEST` drives as one told none.
- **The suites of the contract, unchanged and green:** `test_way_past_her`, `test_vehicle_touch`, `test_tuning_fairness` and its
  three tables (`tests/way_table_rig.gd`), `test_crosswalk_step_out`, `test_crosswalk_step_out_past_a_junction`,
  `test_event_car_step_out`, `test_car_past_the_curb`, `test_event_car_past_the_curb`, `test_car_turns_round_beside_her`,
  `test_road_share`, `test_lane_berth`, `test_long_car_in_traffic`, `test_crowd_yields`, `test_police_car`.
- **`tests/probes/plush_lark_table.gd` on the branch and on main: the same line for line**, struck and touched, case by case,
  with `plush_lark_off_the_main_road.gd` and `leafy_magpie_who_meets_whom.gd`. That is more than **crowd-traffic** asks for (no
  cell with more strikes): both steps claim that no car moves otherwise, so one line that differs is a fault. **It is also the
  only proof with arcs and lights in it for step B**, whose count had neither.
- **Determinism.** No draw is touched and the asks fall on the same ticks. `tests/probes/lag_steps.gd` in `whole` mode on both
  walks and on days 5, 9, 13 and 14 prints the same digests of everybody's place, speed and heading as main. The two
  comparing suites of the crowd have no player and prove nothing here. No `Tuning` number moves, so `docs/COSTS.md` does not.
- **Time.** The pass's timer in turns inside one run on the page, as the evidence took it: the builder's scratch build asks
  the fixture on one turn and the module on the other. For move 3, `tests/probes/plush_lark_tick_cost.gd` on both.

## 7. The steps

| | Pull request | Saves here | Phone, reckoned | Risk |
|---|---|---|---|---|
| A | the question without its small objects: section 2's moves, the fixture and its suite | 0.5 ms a tick, worked out | 0.75 | none to the contract: the same to the bit, held in CI |
| B | a crosswalk that can hold nothing is not asked about, and a car with none lays no way: section 3 | 0.17 after A (0.35 alone) | 0.25 | N2's bound; held by the suite and the table |
| C, only if measured first | the people on the road the same way (section 5's first row), on the lighter path: its contract is leafy-magpie's | 0.2 to 0.3, reckoned from A's ratio | 0.3 to 0.4 | who waits for whom |

- **A before B**: B is checked against A's fixture, and A is nearly all of the saving. Each is one pull request and helps alone.
- **Beside sunny-ibis' steps 2 and 4: in parallel.** Step 2 is the walkers' (`lane_mover.gd`, `walker_strategy.gd`,
  `clear_ground.gd`); step 4 is the queues and junctions in `crowd.gd` and `traffic_index.gd`. A is the question's five files
  (data, model and world) with `road_share.gd`, `way_past()` in `car_strategy.gd` and the events' car; B is `way_past()` and `_asks_its_way()`.
  Neither touches `crowd.gd`. No two of the four share a proof, so none shares a pull request.
- **Together** the pass goes from 1.5 ms to about 0.8 here, and the phone's tick loses about 1 ms of 29, reckoned.
- **What stops a step:** an answer that differs in the suite, a line that differs in the table, or a digest: the builder finds
  the case and reports it, and neither is loosened. For A, a question over 75 us. A guard that refuses is reported.

## 8. For the player

**Nothing waits on the player.** Neither step changes what a car does, so there is nothing to choose. Two things are theirs
and are not asked now:

1. **The phone.** One frame record of day 1 once step A is merged, asked together with the one sunny-ibis' plan asks for. Pick:
   one ask on the board for both.
2. **Whether a car may notice her a tick later.** Asking the cars that drive every second tick would save about 0.2 ms more
   here. Every car would then count three ticks of notice where it counts two, so all of them would go past her at the curb
   a little slower. Pick: no, and not proposed.

## 9. Least certain

1. **Step A's 60 us.** Worked out from the cost of a call and a count of calls; no form between the classes and the flat
   script was ever timed.
2. **N2 where she is behind the car.** The bound through `_before_she_is_in_front()`'s halving is argued by reading; the
   count has no case against it, on two walks of day 1 with no turn and no light in them.
3. **Whether the fixture is worth the rule written twice.** It makes "to the bit" a check in CI; without it step A is proven
   once, by the table and the digests, and step B has nothing to be compared with.
4. **Move 3's worth**, since nothing measured has a car on a turn in it and the dearest ticks of the record plush-lark do;
   and every figure for the phone.
