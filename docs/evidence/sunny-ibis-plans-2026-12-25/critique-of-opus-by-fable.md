# What is wrong with the Opus plan, by the Fable planner

Read against main at 3a72a0cf1, `plan-opus.md` whole, `probes-opus/` (`shaped.gd`, `drawn.gd`, `census.py` and what they
printed) and my own count (`probe/`). Worst first. The bound of 2.1 itself I read through and found sound, with the three
provisos of points 1, 3 and 4.

## 1. `_is_too_far_off()` may not go, and the plan's own proof would not let it

Section 3.3 says `_is_too_far_off()` goes in step 2, "where the new test takes its place". The probe kept it: `PtShaped._ask()`
still has `gap > 0.0 and brakes.stands_in(gap / RUN_SPEED) >= FASTEST: continue` after the new test. So every equal answer of
the census and of the 40,000 drawn cases was got with it in.

- **The new test is no superset of it.** `_is_too_far_off()` measures from the car's middle less a circle (`touch.reach()`) and
  asks for `FASTEST`. The new one measures from a box, takes a px more off (`TOUCHES_WITHIN`), and asks for `own + SPARE` or for
  road. For a car whose own speed is near 185 a stretch can pass the old test and fail the new one.
- **Then the stretch is worked out, and can answer a pace just under `FASTEST`**: she touches it no sooner than `(gap - 1) /
  RUN_SPEED`, so `stands_in()` there is down to 185 less 1.4 (`CAR_BRAKE / RUN_SPEED`). Today that stretch says nothing. With
  under 3 px of road before it, a car at 184 or 185 px/s is told a pace under its own. Narrow, and not covered.
- **And with `own` at `INF` the path is no longer today's**: a far stretch then answers a pace of `FASTEST` or more where
  today's answers none. The step-1 fixture compares to the bit, so proof 1 fails on the day `_is_too_far_off()` is deleted, or
  is loosened. Keep the function; the new test stands before it.

## 2. The figures are of a form the plan does not propose

- **The stretches of the probe are kept and filled anew** (`PtShaped.Way._kept`, `Stretch.lies()`); 3.5 drops that, and section 9
  says so. The proposed form makes a `VehicleThere` for every stretch of every ask, with its ground as seen and its angle
  worked out as it is made. An arc is one or two dozen of them, most never asked. **Laying is in none of the timers** ("the
  laying of the way is in none of them"), so what the arcs' 473 to 171 us costs at the laying is not known, and for a car that
  turns it is where the new work goes.
- **Step 1's share is a little too low.** The crosswalk's ground with her on it (`HerCrossing.ground_with()`) is inside the
  timer for "today" and outside it for both new forms, and in step 1 it is still worked out in the question. It is a call and
  a return unless she steps out, so the shift is small; but 0.47 is then the share of a step 1 with a part of step 2 in it.
- **Three of step 2's four parts are not about its own speed.** 2.2 (the least time worked out only when needed) and what
  `HerOnTheStreet` works out once a tick are the same to the bit. They are step 1's kind and are held by step 1's proof; in
  step 2 they sit under the looser comparison and make the bound look worth more than it is.

## 3. An arc's place that is passed over no longer says which places come next

`_ask()` sets `goes_on_at` from each place of an arc it works out, and skips the places before it. A place the new test passes
over sets nothing (`continue` comes first, in `shaped.gd` too), so places today never looks at are looked at. That they answer
no pace under the car's own rests on the same bound today's skip rests on (`NEARS_HER_AT`), and "Why that is the same answer"
does not name it. The drawn arcs agree; they are circles of my own kind, not a `CarTurn`. One sentence of proof is owed, and
for the events' brakes the edge where she is exactly `NOTICES_WITHIN` away.

## 4. `SPARE` is a constant where the stretch at hand gives the number

- **The probe ran with 10, the plan says 16, and neither was tried at the edge.** By the plan's own argument 10 is too little
  for a car at 130 over a stretch of 360 px (12 needed), and 40,000 cases did not show it: the drawn grounds are 180 px deep at
  the most, so no drawn stretch is long enough. The drawn cases hold nothing about `SPARE`.
- **It also rests on the car's own speed staying high.** A px of road is worth more the slower the car: with 16 the argument
  holds down to about 83 px/s. Every crowd car draws 130 to 185 today (`CarStrategy.choose_lane()`), so it holds, by a fact
  nothing in the question can see.
- **The stretch's own 64th is known where the test is made** (`over.y - over.x`, or `level - over.x`). Work the spare out from
  it and from the brakes, and the row for "the longest ground `CrosswalkWish` can lay" is not needed.

## 5. `VehicleThere` is two things, and the question's own memory would live in the way

- **A stretch of a way and a vehicle at a pose are not one class.** `begins_after()`, `length()` and `over()` are the way's;
  `side_touched()`, `gap()` and `seconds_until_touched()` are the touch's. The plan needs "nought px long for a single place" so
  that `EventCarDriving.gap_to_her()` and the suites can ask a stretch that is no stretch.
- **`_touched` is on the stretch in the probe** (`Stretch.place_touched()`), and `drawn.gd` has to set it back by hand between
  two asks of one way. It is what the answer remembers of her for one ask. On a way's piece it outlives the ask, and
  `RoadShare.asks()` keeps a way. The plan does not say where it lives; it has to stay in the answer.
- **`walks_off()` and `where_she_walks()` go down to the data layer** with it. They are the question's, about her walk past a
  car that stands.
- **The contract's suites are edited in the pull request that moves its sums**: four suites, `tests/step_out_rig.gd` and a
  probe get `touch.there(at, heading).x(her)`. "Green unedited, but for the moved calls" is a weaker proof than green
  unedited. `VehicleTouch` can keep its methods and still have a stretch's ground worked out once.
- `DrivenWay.new(vehicle)` leaves `RoadShare.asks(it, way, ground)` and `room_along(way, ground, sees)` handing over a ground
  the way already has. What no caller would miss goes; the plan does not say.

## 6. One rule for both askers has a hole at the grounds

`PtShaped.of()` takes the crosswalks' grounds as a list beside the crosswalks. Section 3.2 gives `of()` no such argument, and
step 2 puts the grounds on `HerOnTheStreet`, which an event's car is never handed: it asks with `WhereSheIs`'s ground,
velocity and crossings, and with this tick's ground against the crosswalks of the tick before. Who works the grounds out for
an event's car, and what `tests/test_way_past_her.gd` then calls, is not said.

## 7. Smaller

- **The suite's one count is too coarse.** "Enough of the answers ask something of the car" can be met with no case in which
  she is behind the car and holds it down, none that reaches `_tightest()`, none with no pace at all. Each branch needs its
  own share, or the suite compares what the walks already compare.
- **"A car is never faster than its own speed"** carries 2.1's reading of the pace with room and all of 2.3. It is true on the
  walks (0 of 12,055). It wants its row in `tests/test_car_strategy.gd` next to the two the plan lists.
- **`own` makes the answer depend on who asks.** A standing car keeps its answer for some ticks; its own speed does not change
  meanwhile, which is why it holds. Say so where `pace()` is documented, since "no pace" then means "none under what you told".
- **Step 2 is 0.13 ms and the lookup takes an eighth of it.** Neither my step B nor this one will show outside the pass's
  own timer. They are nearly the same saving: the same stretches, ended early by the same sums.

## What I would take over into the joint plan

1. **The bound asked per stretch inside the question**, with her distance to the stretch and not to the crosswalk, and for a
   crosswalk she wants too. It is tighter than my per-crosswalk test and needs no look before the way.
2. **`own` as an argument, with `INF` as today's path**: it gives the two paths the suite compares, with no second copy.
3. **No look before the way is laid.** The plan is right that `its_way()` writes where a turn begins (`CarTurn.begin_at()`); my
   step B would have skipped that for a car on a turn.
4. **A stretch's ground worked out once as the way is laid for its vehicle**, in place of my memory of one heading, which an
   arc defeats.
5. **2.3**, the car at its own speed not asked whether it sets off, beside my test that she is clear of its band: they spare
   different asks.
6. **The trap of the reach counted twice** (2.1), the count of who reads the answer (section 1), and the shares measured for a
   form between the classes and the flat script, which mine only worked out.
7. **The halo's projection** as a piece of the kind, which I did not look at.
