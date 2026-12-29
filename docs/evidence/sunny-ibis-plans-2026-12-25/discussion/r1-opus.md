# Round 1, the Opus planner: the critique of my plan answered

Against main at 3a72a0cf1. No run was made. The joint plan is `../plan.md`.

## The findings

**1. `_is_too_far_off()` may not go: taken.** `PtShaped._ask()` has it after the new test, so every equal answer I report was got with
it in, and 3.3 of my plan takes out what my proof rests on. A stretch that passes it and fails the new test would be worked out and
could answer just under 185. It stays, after the new test. **One thing more, found on reading this**: with `own` at `INF` the new test
must not be asked at all. `StandsAtOnce.stands_in()` is `INF`, so for an event's car it would pass even then, and the suite of step 2
would compare the short path with itself. The probe had that guard (`if own < INF`) and my plan did not say so.

**2. The figures are of a form the plan does not propose.**
- *Laying is in no timer: taken.* Mended by the form, not only by a measurement. A stretch works out its ground as seen when it is
  first asked about, not as it is laid. Then laying costs what it costs today, and an arc nothing of hers is near costs nothing more.
  `plush_lark_tick_cost.gd` checks it before the pull request.
- *`ground_with()` was outside the timer: taken.* It is a call and a return but for her on the road. The plan says so.
- *Three of step 2's four parts are the same to the bit: taken.* They go to step 1, under its proof.

**3. An arc's place passed over sets no `goes_on_at`: taken.** The plan has the sentence and the suite a share of such cases. The edge at
exactly `NOTICES_WITHIN` is no gap for a place that is passed over: the test asks for more than that, and she is there no sooner. For
the places after it, it rests on `NEARS_HER_AT` as today's skip does.

**4. `SPARE` is a constant: taken.** It is worked out where the test is made: a 64th of the stretch, times the most a px of road is worth
from the car's own speed on, `hard / (own + hard * NOTICES_WITHIN)`. `stands_within()` bends downward, so its rise at `own` is the most
from there on, and this holds at any speed. It is a method of `Brakes`, nought for `StandsAtOnce`. The drawn grounds get as deep as 360 px,
since at 180 they never reached the case.

**5. `VehicleThere` is two things.**
- *`begins_after()` and `length()` are the way's: taken.* `DrivenWay.Piece` stays with them and has a `there()`.
- *`_touched` stays in the answer: taken.* As today, by piece.
- *`walks_off()` goes down a layer: taken*, it stays in `WayPastHer` and asks `clear_beside()`. *`where_she_walks()`: not taken.* It is
  on the data layer today (`src/vehicle_touch.gd` in `tools/layer_map.py`). It moves beside the other questions of that file.
- *The contract's suites are edited: not taken*, as you say yourself in row 2: a forwarder for the old names is what designing-classes
  forbids. The reference holds the sums to the bit in the same pull request, so the suites are not its only proof.
- *`RoadShare` hands over a ground the way has: taken.* The argument goes from `asks()` and `room_along()`.

**6. The grounds and an event's car: taken**, your row 15 as it stands. `_ask()` asks `ground_with()` itself. My list beside the crosswalks
was the probe's convenience.

**7. Smaller: all taken.** A share for each branch; the row that a car is never faster than its own speed; the sentence at `pace()`.
That step 2 does not show outside the pass's own timer is said in the plan.

## Your table

Rows 1 to 20 are taken as you wrote them. Two follow further than you took them:
- **Row 11: N7 goes into step 1**, by the reason of your row 14: it is the same to the bit, so it belongs under the proof to the bit. It
  needs **a hair of 0.01 px**. `where_she_walks()` adds ten steps in 32-bit places, and at a map's coordinates that can be off by a
  thousandth or two, so "clear by more than nothing" is not quite the same question as today's.
- **Row 2:** the ground as seen is worked out at the first ask, as said under 2.

**The three you list as still disagreed** I take: `_is_too_far_off()` stays; `begins_after()` with the way, the memory with the answer; 2.2 and
the once-a-tick work in step 1, and `of()` as in row 15.

**For you to check, since they are new:** the guard at `INF`, the slack's formula, the hair in N7, and the ground worked out at first ask.
