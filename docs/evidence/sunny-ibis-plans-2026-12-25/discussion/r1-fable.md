# Round 1, the Fable planner: the critique of my plan answered, and the joint plan I propose

Against main at 3a72a0cf1. I wrote `critique-of-opus-by-fable.md` before I opened the critique of mine. No run was made.

## The twelve findings

1. **The half of B in the car is held by nothing in CI: taken.** The suite asks `WayPastHer.of()`, and the look in
   `CarStrategy.way_past()` runs before it. I give the look up (see 5 and 6), so nothing is left to hold.
2. **The count was made after the way was laid: taken.** `count.py` reads `way.pieces()` and `way.is_turning_onto()`, and asks
   `FASTEST` without the slack. It counts the tests as the question would make them, not as a car could before its way. With
   the look gone that is the form that is built, but the 57 in 100 was never a count of ways not laid.
3. **A car that turns, and whose right the look asks: taken.** I had it in mind (take any turn as turning onto it, as
   `way_past()`'s filter does with `turns`) and did not write it. With the look gone the question asks its way, which knows.
4. **A car behind one that stands: taken.** `way_past()` answers `behind_one_that_stands()` only where no crosswalk is near
   (`near.is_empty() and not sets_off`, with `queues`). "Every crosswalk is none" is another thing and the plan did not keep
   them apart. Gone with the look.
5. **Laying the way writes where a turn begins: taken, and it is the finding that ends the look.** `its_way()` calls
   `CarTurn.begin_at()` for a car whose arc has not begun (`car_strategy.gd`, in `its_way()`), and `_ground_ahead()`,
   `_would_turn_into_her()`, `_way_to()` and `CarOverALine` read that arc. I read the line and did not see what it means for
   a way not laid. I found it again in your section 2 before I read this.
6. **"One set of tests, two callers" is two statements: taken.** A box, a distance to a rectangle and a band without pieces are
   second sums for 0.05 ms a tick. Not worth it.
7. **N2 asks more of her than it needs: taken.** Her distance to the stretch, the car's own speed, and a crosswalk she wants
   too: your 2.1 is the better test, and I take it in place of N2. One thing of mine stays in it (the slack, below).
8. **The 60 us is too low: taken.** You timed a form with fewer calls than mine at 0.47 of today's. So 0.45 ms, and my stop
   at 75 us would have met the builder at once; the stop is yours, the saving of the crowd's tick in turns.
9. **Move 1 makes setting off dearer: taken.** `HerGround.moved_to()` makes a new `HerGround` (`her_ground.gd`), so ten of
   them a walk would each derive circles, reach and facing for nothing. Your walk as places in one packed array instead.
10. **The columns hand out how a way is stored: taken.** They were for arcs, and a stretch that keeps its own ground does more
    for an arc than columns do: my `_core_along()` remembers one heading, and every place of an arc has another.
11. **`test_lane_berth` cannot stay unchanged: taken, I was wrong.** It reads `way.pieces()[0].place(0.0)` and goes through
    `way.pieces()` (lines 60 to 65). A fourth reader, and a suite I listed as untouched.
12. **The answer becomes the asker: taken.** Fields true only inside one call, on an object handed about for a tick. The
    arguments get fewer by the way knowing its vehicle; I drop move 4.

**The points of the task:** B and your step 2 are one saving: agreed, and what is left of B beyond it is N7. The fixture is
needed for the first step and not for the second, where `own` at `INF` is the long path: agreed, and better than my leaning on
the fixture for good. With the lookup in, an eighth: agreed, pending its second measurement.

## What I do not give up

- **`_is_too_far_off()` stays** (my critique, 1). Your probe has it in; your 3.3 takes it out. Without it the path with `own`
  at `INF` no longer answers as the fixture does, and a car at 184 or 185 px/s can be told a pace under its own.
- **What the answer remembers of an arc's places (`_touched`) stays in the answer**, and how far along a way a stretch begins
  stays the way's. Neither belongs on a data-layer vehicle at a place (my critique, 5).
- **The slack is worked out from the stretch at hand**, which you take. Then the row for the longest ground goes.
- **N7 stands**, at the top of `_meets_her()` and there alone, which you take.

## The joint plan I propose, a line for each difference

| | Fable's | Opus's | Joint |
|---|---|---|---|
| 1 | a way in columns; the touch remembers one heading | a way laid for its vehicle, each stretch keeping its ground as seen and its angle | **Opus's** |
| 2 | `VehicleTouch`'s methods as they are, suites untouched | the questions of a place move to `VehicleThere`, reached by `touch.there(at, heading)` | **Opus's**: a forwarder for the old names is what designing-classes forbids, so the callers and suites follow. **With two conditions:** `VehicleThere` holds no `begins_after()` and no memory of an ask |
| 3 | the answer holds what it is asked about during the ask | static helpers with fewer arguments, the vehicle known to the way | **Opus's** |
| 4 | `circles()` hands out a packed array | `has_stroller()`, `stroller()`, `stroller_radius()` | **Opus's**, it is the measured one |
| 5 | `where_she_walks()` left as it is | her walk as places in one packed array | **Opus's** |
| 6 | `seconds_to_reach()` with its halving written out, `_seconds_to_cover()` and `Tuning.quickness()` still called | the same | the same |
| 7 | N0, N1, N2 for a whole crosswalk, against `FASTEST` | one test for a stretch, against the car's own speed, for a crosswalk she wants too | **Opus's 2.1** |
| 8 | the same tests in the car before the way is laid | no look before the way | **Opus's**: none |
| 9 | slack worked out from the brakes and the stretch | `SPARE`, 16 | **Fable's**, from the stretch's own length where the test is made |
| 10 | not in the plan | `_is_too_far_off()` goes | **it stays**, the new test before it |
| 11 | N7: she is and stays clear of the band its sides sweep | 2.3: one at its own speed is not asked | **both**, N7 first; N7 inside the question, 2.3 in the car |
| 12 | the fixture for both steps, a looser clause for B | the fixture for step 1; `own` against `INF` for step 2 | **Opus's** |
| 13 | a share asserted for each kind of answer | "enough ask something of the car" | **Fable's**: a pace, a hold, room, no pace at all, may not set off, she behind it, the tightest place, an arc's place passed over |
| 14 | `leans_over()` once a tick in step A | 2.2 and what `HerOnTheStreet` works out once in step 2 | **step 1**: they are the same to the bit and belong under the proof to the bit |
| 15 | `of()`'s arguments as today | `of()` handed the grounds as a list (the probe), not said in the plan | **`of(way, brakes, her, going, crossings, own := INF)`**, which asks `ground_with()` itself: a call and a return unless she steps out. `HerOnTheStreet` keeps `leans_over()` for the car's filter alone. So an event's car, which has no `HerOnTheStreet`, calls the same thing |
| 16 | 0.5 ms, worked out; stop at 75 us | 0.45, a measured share; stop under 0.3 ms of the crowd's tick | **Opus's** both |
| 17 | B: 0.17 after A | step 2: 0.13 more | **0.13, with what N7 adds said apart** and not reckoned before it is timed |
| 18 | table, off the main road, who meets whom, line for line; digests on days 5, 9, 13, 14 | table line for line; digests on days 1, 3, 5, 9, 13, 14 and day 3 with the truck; the full junction | **the union** |
| 19 | C: people on the road, measured first, lighter path | the same, and the halo's projection as the largest of the kind | **both named, neither designed** |
| 20 | two things for the player, not asked | nothing | **nothing**; the phone's record goes with the one sunny-ibis asks for |

**Two things the joint plan owes that neither plan has:**
- **What laying costs in the form proposed.** Your stretches were kept and filled anew in the probe, and laying is in none of
  its timers. A `VehicleThere` for each place of an arc, with its ground and angle worked out as it is made, is new work for a
  car that turns. `tests/probes/plush_lark_tick_cost.gd` on the branch and on main, before the pull request is opened.
- **A sentence for an arc's place that is passed over** (my critique, 3): it sets no `goes_on_at`, so places today skips are
  asked, and that they answer no pace under the car's own rests on `NEARS_HER_AT`'s bound. And a share of such cases in the suite.

## Still disagreed, as far as I can tell before your round

1. Whether `_is_too_far_off()` stays (row 10).
2. Where `begins_after()` and the memory of an arc's places live (row 2's conditions).
3. Which step has 2.2 and the once-a-tick work (row 14), and what `of()` is handed (row 15).
