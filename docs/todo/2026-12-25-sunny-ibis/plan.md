# sunny-ibis, the crowd walks on a plan: the joint plan

For the builder. It stands alone: neither older plan is needed. Read against main at 310562e91. Drafted by the Fable
planner from both plans, both critiques and both rounds of answers; both sides signed it and nothing was left between
them. **Changed since, and signed by neither:** the order and the savings in section 6, its table and the two paragraphs
under it, the order named in section 8, point 2 and the phone's record in section 9, and points 1 and 4 of section 10, all by
the measurement of 2026-12-25 ([the evidence](../../evidence/sunny-ibis-phone-time-2026-12-25/README.md)). **Measured** means the investigator's `measured/REPORT-STEPS.md`, its
census, or the Opus prototype where named. **Worked out** means arithmetic on those.

**Step 1 is built** (the record sunny-ibis), and the plan says what it is, with what its builders changed and why: the
quiet ticks (2.2, 3, 5), the figures counted as standing (2.3), and the edge a plan runs to and the about-face's stride (1).
What a planned tick costs is in the record.

## 0. The shape

- **A plan is a promise about the full step: for the next ticks none of the questions this body asks every tick can
  get another answer, so the full step would do nothing but move it on.** It is the player's "you can compute it once.
  you only need to recompute it if something unexpected happens" (inbox #2819) in a form a suite can hold.
- **The full step stays the only place where anything is decided.** A plan is not a second way of walking.
- **Ending a plan is always safe**: the body takes main's whole step on that same tick. Every doubt ends the plan.
- **The crowd with plans is the crowd without them, tick for tick**: place, speed, every random draw, every slot. A
  goal with a method, not a property of the design: a suite in CI walks two crowds of one revision, plans on and off.
- **Everybody is still moved every tick, in the crowd's order** (`Crowd._step_the_agents()`), so whoever reads a
  planned body finds it where main has it and no reader changes.
- **A planned body asks; nobody tells it**, but where the crowd already measures the pair (a car and her, a car and the
  people on its road). No register of who is on a plan exists. **Out of her view first, walkers before cars.**

Measured: 98 % of agent ticks change nothing; 94 % of the walkers and 97 % of the cars are out of the drawn view.
The prototype (plans over many tiles) had 158 of 200 walkers a tick on a plan. **It did not walk main's crowd**
(10 px apart at tick 200); one cause is found (2.2, the rest tick) and is not shown to be the whole gap.

## 1. What a plan is

**A walker's plan**
- **It holds his pace along his lane (px a second, nought for one who stands at a curb) and the ticks left.** His line
  is the mover's own (`_lane_centre + _detour`).
- **Laid at the end of a full step, when all of these hold:** nobody sees him (he is outside `CrowdView.drawn_box()`
  as `CrowdAgent.end_the_frame()` found it); he walks (`_door_state` is `WALKING`, no hut held, refused or ahead); no
  sidestep or yield runs (`_detour_left`, `_yield_left`); he stands exactly on
  his line; he is not held at a body (`_held_by_a_body`); nothing is within the distance he acts on a blockage at
  (`_blocked_in > _acts_within`, since `step()` asks `divert()` whether he moves or not); the tile he stands in is the
  one he scanned (`_scan_at`); the field is no scene's stretch (`CrowdField.has_stretch()`). **The stride an about-face
  owes (`_turn_back_hold`) keeps nobody off a plan**: only another about-face asks for it, and it runs down on a plan as
  off it.
- **It reaches, in step 1, to the nearest of:** the edge of his tile; the edge of the corridor's band or block he is in
  (`_crossed_from`, `_crossed_to`, where `WalkerStrategy._consider_turning()` draws whether he turns); the tick his
  body could first touch a figure of his cell (2.3). Counted in whole ticks that end **a hair short of the edge**
  (`SeparationPass.A_HAIR`, more than the rounding of their sums), so the tick on which something happens is a full step.
  One tick fewer, for safety, costs each tile a full step that decides nothing: 9.6 a tick on day 1.
- **One who stands** (pace nought) has a plan of 90 ticks, the prototype's number, of no weight: then he steps whole.
  His 90 are cut by the ticks to touch as well. **Nought ticks is no plan**: somebody who already touches a standing
  figure is pushed by main on his next step.

**A car's plan (step 3)**
- **A car's speed is not planned: what decides it is.** Measured: the speed differs from the tick before in 46 % of
  car ticks, what decides it in 1.2 %. `CarStrategy._give_way()` takes the lowest of about ten wants: some **fed by
  the crowd's passes** every tick (its lane's speed, the gap ahead, the junction's hold, the gate's hold), the others
  **asked by the car itself** (a blockage, people on its road, her, its turn, its pocket, its berth).
- **A car's planned tick is `_give_way()` itself with the asked wants skipped**, never a second sum beside it: every
  count it keeps from tick to tick runs (`_has_stood`, `_stood_at`, `_has_only_begun`, `_speeding_up`), which
  `has_its_turn()`, `way_past()` and `sounds_its_horn_at()` read later.
- **No plan for a car** that turns or has just turned in (`_turned_in`), is in a pocket, keeps a berth, has something
  within its look-ahead, has people on its road, or is within her boundary (2.4). **It goes on within sight of a box
  and through a queue**: the hold and the gap are fed wants.
- **A car's plan is laid only at the end of a step in which it was outside the boundary already**: `_stopped_for_her`
  and `_stood_for_her` belong to the skipped half, and are right only because that last full step was told "nobody".

**Who holds it, and what a reader is promised**
- Each `LaneMover` has one `LanePlan`, made once. The kind's strategy lays it; the mover goes on by it and ends it.
- **Everything read of a planned body is true on every tick, as today** (place, `speed()`, `velocity()`, `heading()`,
  its `MoveProposal`), for the queues, `GapInTheTraffic`, `PeopleOnTheRoad`, the baby's meter and the halo.
- **The step on a plan is the full step's own proposal** (`LaneMover._propose_the_step()`, called, not rewritten),
  the same sum in the same precision: a stored step added to the place rounds differently and drifts. A quiet tick (2.2)
  adds the two numbers of the step as whole floats (`LanePlan.go_quietly()`), which is that same sum.

## 2. What ends a plan

**One function: `LaneMover.end_the_plan()`**, safe at any time, twice, or with no plan. It writes nothing another body
reads, so the order of endings on a tick cannot matter.
**2.1 Counted when the plan is laid.** The edge of his tile (step 1) or the end of the ground known clear (step 2);
the edge of the crossing's band; the ticks to touch a standing figure; for a car the last tile its look-ahead clears.

**2.2 Asked beside the plan, on every planned tick that is not quiet**

**A plan also says for how many of its ticks nobody has to be asked at all** (`LanePlan.be_quiet_for()`), by the curb's
own word (`WaitAtTheCurb.is_quiet_for()`): as many as its count would only count one down on, or all of them where his
lane leads over no road here. None for one who stands or has a place at a curb. **On a quiet tick the crowd moves him in
one call** (`LaneMover.goes_on_quietly()`), which asks the changed figures' cell, the field's edge and the drawn box, and
nothing else; the curb's count and the picture are told of the ticks gone the next time anything is asked, or the plan
ends (`_catch_up()`). **Why**, against the first form of this plan, which asked the curb on every tick: asked so, a
planned tick cost 11.6 µs and the whole step saved 0.4 ms. No count is longer for it. The curb's own row below is for
the ticks between, and a car that comes to stand on his line ends the plan itself (`WalkOver.stand_before_a_car()`).

| What | How | Then |
|---|---|---|
| A rest tick | `WaitAtTheCurb.rests()` after the curb's `advance()` | the frame ends (`end_the_frame()`) and **nothing else is asked**, as main's `step()` returns there: no field's edge, no figure, no move |
| The curb | `WaitAtTheCurb.advance()` with the two arguments `WalkerStrategy.begin_frame()` hands it, once a tick, by its own count | the plan ends if his pace (`paced(_speed)`) or his line is another. A line written inside `advance()` (`Lane.detour_to_within()`) has ended the plan already (2.4), so the planned tick asks after `advance()` whether there still is a plan, and does not only compare the pace |
| His pace | the proposal's own `paced()` call, compared with the plan's | another: the plan ends (a car standing on his line, `WalkOver.stand_before_a_car()`, shows here) |
| A figure | 2.3 | the plan ends if it moved his step or he makes way |
| Seen | `CrowdAgent.end_the_frame()`'s test of the drawn box, as today | the plan ends; he was moved on this tick already |
| The field's edge | `CrowdField.is_well_inside()`, one look at a rect; outside it `_has_left_the_field()` and `_recycle()` | a recycle ends the plan |
| From step 2: a changed body or day's record | `WorldMap.obstruction_version()` and `day_record_version()` against the numbers the plan holds, **compared first in the planned tick, before the curb and the move** (events step before the crowd, and on main a walker who crosses his tile's edge on the tick of the change looks at the new body) | the plan is **cut to the edge of the tile he is in** and holds the new numbers; where the cut leaves no whole tick he steps whole on this one; nobody else looks on that tick |
| A car, step 3: an event figure | `_distance_to_a_figure()` and `blocked_by_a_figure()` as they are (`SeparationPass.edge_ahead()` answers INF at once outside the rectangle round the moved figures) | an answer other than none ends the plan |

**The rest tick is the fault found in the prototype, measured in main's dump:** the box leaves the line x = 2486 on
tick 133; three walkers who rest at a curb there are recycled on 135. Asked on a rest tick they go on 133, elsewhere.

**2.3 Figures** (the event figures, event cars and cordon officers the crowd gives way to).
- **A figure that stands does nothing to him unless his body can touch it** (`WalkerStrategy.make_way_for()` returns at
  once for a velocity of nothing; `SeparationPass.touches_one_of()` tests his step's end against both radii). At laying
  he reads his cell's list (`walker_keepers_near()`) once and the plan ends before he could touch the nearest
  (`steps_before_a_touch()`), counted along his way.
- **Every figure of the cell is counted as standing where it is, one under way too.** One that stops on the next tick has
  not changed by the tick after, so nobody is told of it, and he would walk into it on a plan laid while it still walked.
- **Only a figure under way, or one that changed, within the notice reach (`SeparationPass.NOTICE_REACH`, 130 px)
  needs asking.** When he is due, `give_way_on_the_step()` is asked on his proposed step, as in the full step; if it
  leaves the step alone and he makes no way (`_detour_left`, `_yield_left` still nought) he goes on, and the ticks to
  touch are counted anew.
- **How he knows that he is due: he looks up the cell he stands in, each tick.** `SeparationPass.gather()` files the
  keepers that changed since the last gathering (new, another pose, radius or `is_walked_round()`; of a long vehicle each
  of its bodies, so one that only turns has changed) in a second grid of
  its own cells, by the rule the first grid is filed by (`_file_in_the_grid()`: every cell the keeper's notice square
  touches). The lookup is empty for nearly everybody; a hit within 130 px is his due tick. Main's own cells and main's
  own 130 px: no speed is written a second time, there is no appointment and no flag.
- **"Changed" is read from the pose, not from `Keeper.step`.** `Keeper.look()` sets the step of a figure that was
  placed (over `PLACEMENT_STEP`, 32 px) to nought, so a grid filled by the step misses the task guard set down beside
  somebody. It is noted in `look()`, before the pose is overwritten.
- **Nobody is filed anywhere**: no register of planned walkers. **Measured:** 7.3 of
  the walkers nobody sees have a hit on a tick of day 1.

**2.4 Told, by a writer on the mover or by a pass that already measures the pair**

| What happens | Where the plan ends |
|---|---|
| His place is written outside his step: her bump (`Crowd._bump()`), a placement (`_recycle()`, `_enter_at_a_stretch_end()`, `seat_on()`, `place_anew()`, `re_enter()`, `be_given_up()`, `Lane.be_placed_along()`, `be_placed_at()`, `be_placed_on_its_lane_at()`) | `_set_along()`, `_set_cross()`, `place_its_move()`, `_take_the_placement()`, `_recycle()` |
| His line, lane, axis, direction or turn is written, **when the value written is another**: `Lane.detour_to_within()`, `end_the_detour()`, `keep_off_its_line()`, `step_over_to()`, `turn_into()`, `enter_a_lane()`, `start_in_a_lane()`, `turn_round_where_it_stands()`, `take_the_turn()`, `drop_the_turn()` | each of them; `_face()`, `_settle_in_the_lane()`, `_forget_the_detour()` |
| The look-ahead is forgotten: `Lane.look_ahead_afresh()` (`WaitAtTheCurb._let_go_of_the_line()` calls it inside `advance()` when he is over the road, and neither pace nor line need change) | `look_ahead_afresh()` |
| A sidestep or a yield begins | `WalkerStrategy.step_aside()` where it sets `_detour_left` or `_yield_left` (`make_way_for()` calls the strategy's own and passes by the mover's) |
| A hut comes in front of him | `Lane.see_a_door_ahead()` on the first sight |
| The field becomes a stretch | `Crowd.use_stretch()`, over its own list. A day's two ends need nothing: its end frees every walker and its start makes new ones (`Crowd.clear()`, `start_day()`). Cars parked for the shot: a car has no plan in step 1, so parking one ends none; step 3 looks at it |
| A car, step 3: she comes within its boundary | `Crowd._tell_the_cars_of_her()`, which measures every car each tick and runs before the car steps, so no margin is needed |
| A car, step 3: people are on its road | `CarStrategy.be_told_of_the_people()` handed room or a wait |

**The boundary to her is one function: the largest of `Crowd._asks_within` (`CAR_JUNCTION_SIGHT` and the longest
block), `Tuning.car_horn_watch()` and `CAR_ZEBRA_SIGHT`.** A test puts a car at each and finds it on no plan.

**`nudge_back()` ends a car's plan**, since it writes through `_set_along()` and that keeps one rule for the setter:
safe, at the cost of a whole step on a tick a car is pushed back. How often is counted in step 3, and only if it is
often is it taken out. **`end_the_plan()` takes no reason**: only a test would read it, and the suite names agent
and tick.
**No ender, on purpose:** a startle (it changes no step); `WaitAtTheCurb.make_room()`, `look_at_once()`, `think_again()` and `let_go()`
(each sets the curb's own count to nought and the next `advance()` answers); every fed want (`follow_at_a_gap()`,
`clear_what_is_ahead()`, the junction's and the gate's two, `clear_the_door_ahead()`, `be_told_of_her()` with nobody).

## 3. What stays as today

- **The same order and the same draws.** Planned and unplanned bodies go in one loop over `_agents`; curb places,
  boxes, huts and the index are touched in the crowd's order. Each body draws from its own `_rng` and only in full
  steps (a corner, a diversion); a plan ends a tick before each. **The one exception is the recycle at the field's
  edge**: the box moves with her, so no plan can end a tick before it, and it is asked in the planned tick at main's
  place in the tick (2.2). Nothing is spread over ticks; if that is ever needed it goes by tick number and list
  order, never by time.
- **The fairness contracts near her.** No car within the boundary is on a plan. The strike, the horn, `WayPastHer`,
  `HerCrossing`, `CrosswalkWish` and the berth are touched in no step. `Crowd._meet_the_player()` meets the walkers
  within 150 px of her every tick as today, and what it does to one ends his plan.
- **Nobody walks through anybody.** In step 1 no planned step leaves its tile, so `_keep_out_of_a_body()` has nothing
  to hold. From step 2 a plan covers only tiles `ClearGround` answers clear, where a walker may stand (read: its
  walker mask is `_walker_lane_is_open()`'s, and `_segment_is_shut()` is false wherever `CityMap.is_held_at()` is
  false). The queue's positional resolve runs every tick for every car.
- **The curb's counts are main's**: `LOOKS_EVERY`, `KEEPS_ON_FOR`, `floori(far / A_TICK)`, `rests()` and its third
  tick. None is lengthened: `A_TICK` (5 px) is the hurrying walker's bound, and a count at his own pace is out too
  late once he hurries (`step_aside()`'s hurry branch does not call `look_at_once()`). The quiet ticks (2.2) are such a
  count gone by without a call for each of them, and whatever has him hurry ends the plan. Only one of a car and a walker
  waits for the other, as today (leafy-magpie): both read true places.
- **Junctions.** `Crowd._give_way_at_junctions()` asks every tick; no plan counts on a light, so the blackout needs no
  ender. No `Tuning` number moves, so `docs/COSTS.md` must not move.
- **A rig.** An agent with no `CrowdView` counts as seen (`CrowdAgent.end_the_frame()`) and lays no plan. So no
  existing suite lays one or proves anything about plans; the comparing suite hands a view in.
- **Not identical:** only the moment of the stride somebody walks into the picture with, which the quick wins
  already leave. Everything else is identical, on place and speed and never on "close", or the step is not merged.

## 4. Into view and out

`drawn_box()` is the screen and 64 px more each way, asked every tick. On the tick he is inside it the plan ends and
`end_the_frame()` takes its full path (direction from his velocity, the picture drawn, the stride begun) before any of
him is on the screen; his place was true all along. Going out, the first unseen tick is a full step and the plan is
laid at its end. A cut of the view moves the box any distance; the next tick asks everybody. Cars keep their
picture's progress until step 3; a turning car has no plan, so its arc is never entered half-way.

## 5. The classes

All in the simulation layer (`src/crowd/`) but `SeparationPass`, which is world. No break of the layer map.
`WaitAtTheCurb` decides as before; it also says for how many ticks it need not be asked, and is told of them
(`is_quiet_for()`, `let_ticks_pass()`). Fields are not API (methods only); a mode is a configuration of one code.

| Piece | What it is |
|---|---|
| `LanePlan` (new, `src/crowd/lane_plan.gd`, `RefCounted`) | the one holder of "for how long nothing has to be decided": the step and the ticks left, and of those the quiet ones and how many went by untold. A value: it knows no map and no mover, so its suite needs neither |
| `LaneStrategy.lay_a_plan(plan)` | the kind fills the plan or leaves it ended; the base lays none. Only the kind knows what it waits for |
| `LaneStrategy`, the kind's half of a planned tick | the walker's curb asked alone and whether he rests; from step 3 the car's `_give_way()` with the asked wants skipped. One method, answering goes on, rests or ended |
| `LaneMover.step()` | in named parts (the kind's start, propose, give way, keep out, commit, after, look ahead, the tail) that the planned tick and the full step share; a plan that ends in mid-tick hands over at the right part. No second copy of any part |
| `LaneMover.goes_on_quietly()` | a quiet tick, in one call from `Crowd._step_the_agents()`, which asks the field's inside and the drawn box once for everybody. Written out in one function, since most of the crowd takes it on every tick |
| `LaneMover.end_the_plan()` | the one function that ends it, telling the curb and the picture of the quiet ticks first |
| `SeparationPass` | answers the ticks until a body at a place can touch a standing keeper, and the changed keepers of a cell (2.3) |
| `Crowd.use_plans(now)` | whether the crowd lays plans: a configuration of the shared code, like `use_clear_ground()`, for the comparing suite and the probe |
| Step 4: `LaneQueues`, `CarsAtJunctions` | derived once and handed round (section 6) |

## 6. The steps, each one pull request

**In the order they are built**, by what each saves for the work. The figures are from the desktop's web page with cars in, and
the phone's are reckoned from them and its two frame records ([the evidence](../../evidence/sunny-ibis-phone-time-2026-12-25/README.md)). Steps
keep their numbers.

| Order | Pull request | Saves here | Phone, reckoned |
|---|---|---|---|
| built | step 0, the quick wins; step 1, unseen walkers go on inside their tile | step 1: 1.5 ms of 12.3 a tick, **measured** | about 2 ms |
| built | two of the small ones outside the crowd: only plans near her are asked to stream (the record sunny-ibis-curly-swan), events that cannot come in reach are not projected (sunny-ibis-crisp-ibis) | 0.44 to 0.57 ms a tick and 0.41 a picture, **measured** | about 0.9 and 0.8 |
| built | the third of them: the turn-back hint keeps each body's size, and asks its box first since it leaves few to ask the rest of (the record sunny-ibis-spotted-bunny) | 0.18 to 0.21 ms a tick, **measured** | 0.25 to 0.45 |
| 2 | step 2, a plan runs as far as the ground is known clear, a changed body cuts it; and the curb's look on a plan | about 1 ms of 2.5, worked out | about 1.3 |
| 3 | telling the cars of her: most cars whose way past her is worked out get nothing for it | at most about 0.6 of 0.9, worked out | about 0.8 |
| 4 | step 4, the lanes' queues and who is at which junction are kept | at most 0.5, about 0.35 likely | about 0.5 |
| last, or not | step 3, cars out of her boundary drive on the fed wants | **at most 0.3, measured** | under 0.5 |

**What goes through the debate first** (**orchestrating**, "Which path"): the curb's part of the second, which this plan does
not design, and the third, since it touches the fairness contract. `tests/probes/plush_lark_table.gd` has to come out the same.
**Not built:** walkers in view (3 % for the only risk somebody can see); plans on a stretch or in a hut's queue.
**A part of the curb's look that is thought out:** in reach of
a road his lane does not lead over, `WaitAtTheCurb.advance()` works the whole question out every tick and returns. It
returns first while the box ahead, street, lane and axis are the ones it last asked for (`_asked_at`) and that was no
road: a place, which hurrying cannot outrun, and never a longer count.

**Step 2. The longer run.** The plan may pass the edges of tiles for which today's look changes nothing.
- `ClearGround.clear_run()` is asked on the line of the tile he stands in, less the look-ahead's own reach, **and** on
  his own lane's line, less the 4 tiles `WalkerStrategy._step_around_a_body()` measures it over (it measures his lane,
  never the tile he stands on). One tile at a time while he goes round a body (`_body_detour_held`), and before the
  first tile whose lanes are not the two sidewalks (a precinct: `_leave_the_precinct_by_a_sidewalk()` acts there).
- **The planned tick carries the scan along**: when his step leaves `_tile_ground` it holds the new tile and sets
  `_scan_at` to it, with what a scan of clear ground does besides (it forgets `_way_shut_known`). One look at a rect a
  tick, a write on about 6 % of them. So `end_the_plan()` has nothing to restore from whatever writer calls it, and a
  bump that carries him over an edge is still looked at by the next full step as on main.
- **A changed body cuts every plan to the edge of the tile he is in** (2.2, compared first in the tick): whoever
  walks on meets the change with the next tile's look, as main. One held at a body has no plan, so the second look of #2799 works as it does.
- **Checks:** the comparing suite with its body put down and taken away; `tests/probes/pebbly_ferret_bodies_change.gd`
  for the tick of a change; rows for a walker round a body on each lane, a stall beyond a far curb, a precinct's end.

**Step 3. Cars.** Sections 1, 2.2 and 2.4. `CarStrategy.lay_a_plan()`; `_give_way()` configured; the boundary's one
function. A car's plan passes tiles too, so the scan is carried along as in step 2, with `on_the_road_clear()` as
what a scan of clear ground does besides. How often `nudge_back()` ends a plan is counted. **The comparing suite has
no player, so it cannot show the boundary to her: that is held by its own test and the probes.** **Checks:** the comparing suite with cars and day 14 (the blackout); the test at each of her three
distances; `tests/test_tuning_fairness.gd`, `tests/way_table_rig.gd`, `tests/test_way_past_her.gd`, the step-out
suites; `tests/probes/plush_lark_table.gd` and `leafy_magpie_who_meets_whom.gd` on the branch and on main, the same.

**Step 4. The traffic's own pass.** Two holders of derived state replace sorting every tick and three gatherings of
who is at which junction: `LaneQueues` (each lane's cars in order, changed where a lane is changed, measured 0.11
times a tick) feeds `Crowd._resolve_the_queues()` and `TrafficIndex`; `CarsAtJunctions` feeds the junctions' pass,
`GapInTheTraffic` and `PeopleOnTheRoad.ask()`. A car far from every box is left out of those passes until its count
reaches the sight line. **Checks:** the comparing suite; the kept order is the sorted one on every tick;
`test_junction_boxes`, `test_traffic_index`; `tests/probes/pebbly_gecko_cars_in_a_box.gd`.

## 7. Step 1, for the builder

**Before it:** the quick wins are on main (step 1 needs "a walker nobody sees keeps no picture" and the probe
`tests/probes/lag_steps.gd`). Skills: crowd-traffic, designing-classes, godot, verify, writing-tests.

**Files and functions**
- `src/crowd/lane_plan.gd` (new): `LanePlan`. `tests/test_lane_plan.gd` (new).
- `src/crowd/lane_mover.gd`: `step()` in named parts; the planned tick; `end_the_plan()`; the call in every writer
  of 2.4 that a walker can reach; whether nobody sees it, asked of the agent (false for a mover with no view).
- `src/crowd/lane_strategy.gd`, `src/crowd/walker_strategy.gd`: `lay_a_plan()`; the walker's half of the planned
  tick; `step_aside()` ending the plan where it sets a clock. `src/crowd/car_strategy.gd`: untouched.
- `src/world/separation_pass.gd`: the ticks to touch; the grid of changed keepers (2.3).
  `src/crowd/crowd.gd`: `use_plans()`; plans ended when the field becomes a stretch (a day's start and end need nothing, 2.4).
  `src/crowd/crowd_agent.gd`: what `end_the_frame()` found, answered to the mover.
- `tests/test_crowd_plans_unchanged.gd` (new); rows in `tests/test_lane_mover.gd` and the pass's suite.

**The planned tick, in the full step's order.** (1) The curb's `advance()`; a rest tick ends the frame here.
(2) `_propose_the_step()`; pace compared. (3) Figures, when due. (4) `_move.commit()`. (5) The field's edge.
(6) `end_the_frame()`; seen ends the plan. **Left out, and why it may be:** `_keep_out_of_a_body()` (no step leaves the
tile), `after_the_step()` (no band's edge is crossed; the picture is told of the step, since a walker nobody sees keeps
the way of his last one), `_look_ahead()` (the same tile), `divert()`
(nothing within `_acts_within`), the stretch's test (no stretch).

**The comparing suite comes first.** `tests/test_crowd_plans_unchanged.gd`, in the form of
`tests/test_crowd_step_unchanged.gd` (real cities by `RunCity.build()`, seeds 4242 and 24757, days 1 and 9, digests of
every agent's place to a sixteenth of a px at marks, a body stood on the street and taken off part-way). It differs in
three things: plans on against off (`Crowd.use_plans()`); **a view handed in** whose drawn box leaves most of the
crowd unseen and moves as she would; 600 ticks, for whole tiles and curbs. It checks that a stated share of walker
ticks was on a plan, or it compares nothing, and on red it names the first agent and tick that differ.

**In that form alone it cannot see the faults it is there for**: `test_crowd_step_unchanged` calls `Crowd.step()`
and nothing else, so its box stands still (`FakeCrowdFocus.new(at)` is one place), no figure ever moves (the event
manager is not stepped) and there is no player (`Crowd.step()` leaves out `_meet_the_player()`). So this suite adds:
- **A crowd box that moves.** The focus walks her way (`FakeCrowdFocus.move_to()`) together with the view, far enough
  that the box leaves walkers who rest at a curb: the rest-tick recycle, the one cause found, needs it.
- **Figures that move.** A few scripted moves are put on the map's list (`WorldMap.list_move()`): one walks through
  the crowd, stands, begins again; one is placed on other ground; one is new.
- **It asserts that each case happened**: a walker recycled while he waited at a curb, a figure that put somebody off.
- **Her bump stays with the rows and the long walks**, where a player walks among them.
- **Its time.** The body and the figures go in one run, not in runs of their own (9600 crowd ticks against 2880 in
  the suite it copies would be 50 to 90 s, worked out; this halves it). The builder says what it takes in CI.

**Order of work**
1. `Crowd.use_plans()` as a switch that does nothing yet, and the suite: its digests agree, its share check is red.
2. `step()` cut into its named parts with no change of behavior: every crowd suite stays green. `LanePlan`, its suite.
3. The planned tick and `WalkerStrategy.lay_a_plan()` for a walker with no figure in his cell at all, the curb asked
   alone, the rest tick. **"No figure in his cell" is asked on every planned tick, not only at laying**: a figure can
   come into his cell, or he can cross the cell's edge inside his tile (a cell is 259.3 px), and where the list is not
   empty the plan ends. The suite's digests must agree before anything is added. The share is low here (70 % of the
   walkers have a figure in their cell on day 1), so the share check gets its number only after 5.
4. `end_the_plan()` in each writer: its row in `test_lane_mover.gd` first (a laid plan ended by it), red, then the call.
5. Standing figures by the ticks to touch, then figures under way. The share rises; the digests agree.
6. The long walks by the probe (plans on, off, and main; days 1, 5, 9, 13, 14; two seeds; her walk with bumps and
   with standing at curbs). Then time: `lag_steps` in turns within one run, three runs, the load beside.

**What stops it**
- **Digests that differ.** The builder finds the first agent and tick, names the ender and closes it. One that is
  not closed is reported with its case; the suite is never loosened and the step is not merged.
- **A saving in turns under 1 ms of the tick**, or a planned tick above 6 µs: reported before the pull request is
  opened, since steps 2 to 4 rest on that number. A guard that refuses a write is reported, not gone round.

**Its saving, worked out:** 187 unseen walkers cost about 3.9 ms after the quick wins (21 µs each). Then about 148
planned ticks at 4 to 6 µs, about 39 full steps a tick (0.8) and the figures' asks (0.2): 1.8 to 2.3 ms of about 8.

## 8. Beside the table of places

`LanePlaces` (the other half of #2819) changes how `_roll_a_place()`, `_recycle()`, `_enter_at_a_stretch_end()` and
`seat_on()` **find** a place; a plan only needs each to end it. The table changes a day's draws and so the recorded
log; a plan step changes neither. The order of the steps is section 6's; the table for the other four places comes after
step 2. **Never the table in one pull request with a plan step**, whose proof is that nothing moved.

## 9. For the player

Nothing waits on the player before building: every step leaves what they see and what a day costs as it is.
1. **The phone.** One frame record of day 1 after step 1: whether the shares hold there decides what follows. Pick:
   ask once, on the board, when step 1 is merged.
2. **Whether the phone may have a lighter street.** All of section 6 brings it to 13 or 14 pictures a second at full speed, reckoned,
   and not to 30. Half the cars would save 3 to 3.7 ms a tick there, reckoned as the rest here, 50 people fewer about 2, people out of view stepping
   every second tick up to 2.8, the halo on every second picture about 2.4 a picture. Each changes the crowd or what is
   seen, so it is theirs. Pick: ask once the first of section 6 is merged and the phone's next record is in.

**The phone's record of 2026-12-25** (build da9c843c2, from before the walkers' plans; day 1): 200 people cost 9.6 ms a
tick at the median (10.7 in the mean), with the 34 cars the crowd costs 16.9 ms (18.8 in the mean), the game shows 12 pictures a second and runs at 81 in 100 of its speed. About half of what the cars cost
is the crowd's pass over them and not their own steps. Step 3 comes last because it can save 0.3 ms at the most, measured.

## 10. Least certain

1. **How much of the curb's look and of coming to a next tile can be saved.** What they cost is measured; the 1 ms is not.
2. **Whether the rest tick is the whole of the prototype's gap.** By hand its three walkers do not add up to 10 px.
3. **Step 3:** whether `edge_ahead()` finding nothing means `room_ahead()` finds nothing. **Step 2:** whether a
   precinct can begin inside a block, and what else a scan of clear ground does. **Step 4:** its saving.
4. **What the phone gains.** Every figure for it is reckoned; days with huts and gates were never timed.

**Signed: Fable, Opus. 2026-12-25**, but for what the opening names as changed since.
