# downy-plover — The crowd and traffic gaps: eleven breakages held, three that are no gap · 2026-12-12

The test audit's overlap step for `src/crowd/`, the lights and `GroundShape` applied 44 mutations to the code and found 14 that the whole suite let through (1,678,221 checks, 0 failures each). Eleven are now held by a test in the suite of the module the code is in, each shown to fail with its mutation applied and pass without it; three are not gaps. No `src/` change.

**Built.**
- `tests/test_traffic_signals.gd`: amber is a clearance period. Over two cycles of a spine junction the two arms are never green together, the crossing arm is red through an arm's amber, and an arm turns green only an amber after the other left green (the audit's side street green during the main arm's amber).
- `tests/test_car_front.gd`: the caret precedes the strike by the whole impact horizon, not its last quarter (a car at top speed is foreseen to strike her at nine tenths of the horizon's travel).
- `tests/test_crowd_on_streets.gd` (new, on a hand-drawn map of nothing but streets, `tests/fixtures/street_map.gd`, no seed): a day's start puts the lights back to the top of their cycle; at an unsignalled box the nearest car goes first and the farther one waits at the line; a car sounds its horn and strikes only for somebody on the carriageway, and her standing four pixels into the sidewalk, inside the horn's width, is met with neither (the control stands her in the lane and hears the horn); a car whose leader is moving off just past the box's far side is not held at the line by a gap a few pixels short, since the crowd credits the leader's speed.
- `tests/test_lane_mover.gd`: a recycled car tells the day's traffic index which box it holds, so the next placement in the same frame sees it.
- `tests/test_traffic_index.gd` (new; `TrafficIndex` had no suite): room on both sides of a car, a claim holding its place until the next rebuild and only in its own lane, `give_back` dropping the nearest claim only, `rearmost`, and the box tally (the crossing axis, a turning car holding both, a hold taken since the rebuild, the tally copied).
- `tests/test_car_strategy.gd` (new): the zebra's commit rule (a car too close to stop clears the paint she waits at; one with room stops short of it) and `FIGURE_WIDEST` (a vehicle in the next lane does not stop a car; the same one in its own lane does).
- `tests/test_walker_door_hold.gd` (new): a hut takes one walker at a time in order, and an emptied hut with somebody inside takes the next walker.
- Cost rows in `tests/suite_costs.txt` for the four new suites and `test_traffic_signals`, which had none.

**Fail without, pass with** (each mutation of the audit applied to `src/`, the seven suites above run together, `git checkout -- src` after; 81 checks and 0 failures without a mutation):
- side green in the main arm's amber: 2 failures, `test_traffic_signals`.
- caret horizon cut to a quarter: 1 failure, `test_car_front`.
- the clock not reset at dawn: 1 failure, `test_crowd_on_streets`.
- farthest car wins the box: 2 failures, `test_crowd_on_streets`.
- car strikes and horns off the carriageway: 1 failure, `test_crowd_on_streets` (the horn; the strike box ends short of the kerb already).
- followers not told the leader's speed: 1 failure, `test_crowd_on_streets`.
- a recycle records no box: 1 failure, `test_lane_mover` (every box-holding recycle of 142 unrecorded).
- a claim records nothing: 6 failures, `test_traffic_index`.
- the commit rule dropped: 1 failure, `test_car_strategy`.
- a figure counted a car's length across the lane: 1 failure, `test_car_strategy`.
- an emptied hut keeps its occupant: 2 failures, `test_walker_door_hold`.

**Three survivors are no gap, and have no test.**
- **A side green cut from 5 s to 3 s** is equivalent to the contract: the contract is that the green outlasts the carriageway's crossing with the doubled margin (1.39 s), which the relationship tests (`test_tuning_fairness`, `test_crowd_streets`) hold and which 3 s keeps; the constant itself is a setting, and **writing-tests** says a test never asserts one. The 1 s probe of the audit is caught.
- **A turning car's landing not booked at the rebuild** (`Crowd._book_the_turns`): the booking is made again by the turning car's own step in the same frame (`CarStrategy._claim_the_turn()`), so the rebuild-time one only reaches a car that steps before it, in the same frame. What a car asks of the index is room in a lane at a point within a car gap of it, for a turn into that lane or a recycle into it. The first needs the same exit lane at the same point, which the same box gives to the turning car alone (a turning car holds the whole box), the second an entry band hundreds of pixels off at the field's edge, and a morning's placement runs when nobody is turning. No case a car can meet tells the two apart; the code is a candidate for deletion, which is a change to `src/` and the player's (not made here).
- **The landing slot of a finished turn not given back** (`TrafficIndex.give_back`): the real car claims its own position the same frame (`claim_the_road_here()` right after), so the phantom booking stands on the same piece of road as the real claim, every `room_at` answers the same, and the next rebuild drops both. The call is hygiene within one frame.

**The two judgement removals** of the audit's report (the duplicated line of `_test_a_signal_gives_her_time_to_cross` and the horn relations stated in both `crowd_rig.gd` and `test_tuning_fairness.gd`) are not made: they are the player's to decide.

**Choices the audit left open** (the builder's, open to overturn): the crowd cases stand real cars in a real `Crowd` on a `StreetMap.full()` map, which is a mocked city (hand-drawn, no seed) but not a mocked crowd, since each case asks what the crowd's tick does with a car's own lane (the suite's header says so); the caret case sits in `test_car_front`, which already holds a car's caret and strike on a seed-pinned generated map, rather than in a new suite with a second map, so it converts nothing and keeps that suite's pin as it was. A suite is timed by the per-suite line of a run of several suites together, not by a run of it alone, which includes the engine's start.
