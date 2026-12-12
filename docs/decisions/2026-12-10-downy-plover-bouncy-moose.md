# downy-plover — The crowd and traffic gaps: twelve breakages held, two that are no gap · 2026-12-12

The test audit's overlap step for `src/crowd/`, the lights and `GroundShape` applied 44 mutations to the code and found 14 that the whole suite let through (1,678,221 checks, 0 failures each). Twelve are now held by a test in the suite of the module the code is in, each shown to fail with its mutation applied and pass without it; two are argued not to be gaps. No `src/` change.

**Built.**
- `tests/test_traffic_signals.gd`: amber is a clearance period. Over two cycles of a spine junction the two arms are never green together, the crossing arm is red through an arm's amber, and an arm turns green only an amber after the other left green (the audit's side street green during the main arm's amber).
- `tests/test_crowd_on_streets.gd` (new, on a hand-drawn map of nothing but streets, `tests/fixtures/street_map.gd`; no map seed is searched for or pinned, the crowd's own random numbers are seeded with 1): a day's start puts the lights back to the top of their cycle; at an unsignalled box the nearest car goes first and the farther one waits at the line; a car sounds its horn and strikes only for somebody on the carriageway, and her standing four pixels into the sidewalk, inside the horn's width, is met with neither (the control stands her in the lane and hears the horn); a car whose leader is moving off just past the box's far side is not held at the line by a gap a few pixels short, since the crowd credits the leader's speed; a car at top speed is foreseen to strike her anywhere it reaches within the impact horizon, not only in its last quarter; and two cars turning from opposite arms into one exit lane never turn at once, the one that steps first finding the other's landing booked (below).
- `tests/test_lane_mover.gd`: a recycled car tells the day's traffic index which box it holds, so the next placement in the same frame sees it.
- `tests/test_traffic_index.gd` (new; `TrafficIndex` had no suite): room on both sides of a car, a claim holding its place until the next rebuild and only in its own lane, `give_back` dropping the nearest claim only, `rearmost`, and the box tally (the crossing axis, a turning car holding both, a hold taken since the rebuild, the tally copied).
- `tests/test_car_strategy.gd` (new): the zebra's commit rule (a car too close to stop clears the paint she waits at; one with room stops short of it) and `FIGURE_WIDEST` (a vehicle in the next lane does not stop a car; the same one in its own lane does).
- `tests/test_walker_door_hold.gd` (new): a hut takes one walker at a time in order, and an emptied hut with somebody inside takes the next walker.
- Cost rows in `tests/suite_costs.txt` for the four new suites and `test_traffic_signals`, which had none.

**Fail without, pass with** (each mutation of the audit applied to `src/`, the seven suites above run together, `git checkout -- src` after; 81 checks and 0 failures without a mutation):
- side green in the main arm's amber: 2 failures, `test_traffic_signals`.
- caret horizon cut to a quarter: 1 failure, `test_crowd_on_streets`.
- the clock not reset at dawn: 1 failure, `test_crowd_on_streets`.
- farthest car wins the box: 2 failures, `test_crowd_on_streets`.
- car strikes and horns off the carriageway: 1 failure, `test_crowd_on_streets` (the horn; the strike box ends short of the kerb already).
- followers not told the leader's speed: 1 failure, `test_crowd_on_streets`.
- a turning car's landing not booked at the index's rebuild (`Crowd._book_the_turns`): 1 failure, `test_crowd_on_streets` (78 frames of both cars turning).
- a recycle records no box: 1 failure, `test_lane_mover` (every box-holding recycle of 142 unrecorded).
- a claim records nothing: 6 failures, `test_traffic_index`.
- the commit rule dropped: 1 failure, `test_car_strategy`.
- a figure counted a car's length across the lane: 1 failure, `test_car_strategy`.
- an emptied hut keeps its occupant: 2 failures, `test_walker_door_hold`.

**The booking of a turning car's landing is a gap, and the case that shows it.** `Crowd._book_the_turns()` claims every turning car's landing in the index the crowd has just rebuilt. The turning car re-claims it in its own step, so the rebuild-time claim reaches only the cars that step before it in that frame, and one of them can be planning a turn into the same exit lane: a car heading north and one heading south, each walled in beyond the box in its own lane, the west arm closed, both turn east, into the one eastbound lane 32px apart, within a car gap of each other. The southbound car commits first and is on its arc; the northbound car, first in the crowd's order, plans its turn while that arc runs. With the booking it finds the landing taken and waits until the other has landed (the first turns at frame 54, the second at 170, never both at once); with the booking skipped it commits at frame 91 and the two turn into the lane together for 78 frames. The test holds that case.

**Two survivors are argued, and have no test.**
- **A side green cut from 5 s to 3 s** is equivalent to the contract: the contract is that the green outlasts the carriageway's crossing with the doubled margin (1.39 s), which the relationship tests (`test_tuning_fairness`, `test_crowd_streets`) hold and which 3 s keeps; the constant itself is a setting, and **writing-tests** says a test never asserts one. The 1 s probe of the audit is caught.
- **The landing slot of a finished turn not given back** (`TrafficIndex.give_back`, called by `CarStrategy._land_the_turn()`): shown only in what was run, not in a case that tells it apart. The same two-car case, with the call skipped, passes, as the whole suite did in the audit (0 failures in 1,678,221 checks). By reading: the landing is the point where the arc ends and the car's own claim follows the same frame (`claim_the_road_here()`), so the leftover entry stands where the real one does, and every question the index answers (`room_at`, `rearmost`) is an any or a minimum over its entries, which a second entry at one point does not change; the next rebuild drops both. Nothing is proposed for deletion.

**The two judgement removals** of the audit's report (the duplicated line of `_test_a_signal_gives_her_time_to_cross` and the horn relations stated in both `crowd_rig.gd` and `test_tuning_fairness.gd`) are not made: they are the player's to decide.

**Choices the audit left open** (the builder's, open to overturn): the crowd cases stand real cars in a real `Crowd` on a `StreetMap.full()` map, which is a mocked city (hand-drawn; no map seed is searched for or pinned) but not a mocked crowd, since each case asks what the crowd's tick does with a car's own lane (the suite's header says so). The crowd's own random numbers are seeded with 1 in the crowd suites, as a day's start needs a generator; the cases do not depend on which. A suite is timed by the per-suite line of a run of several suites together, not by a run of it alone, which includes the engine's start.
