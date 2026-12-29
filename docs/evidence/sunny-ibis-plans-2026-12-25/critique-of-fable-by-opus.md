# What is wrong with the Fable plan, by the Opus planner

Read against main at 3a72a0cf1, `probe/count.py` and its counts, and my own `probes-opus/`. No new run was made. Worst first.

## Step B

**1. The half of B that is in the car is held by nothing in CI.** Section 3 puts the tests in two places: in the question, and
"in the car, before it lays its way". Section 6 holds B by "the same suite", and that suite asks `WayPastHer.of()` of the module and
of the fixture. The look in `CarStrategy.way_past()` and `EventCarDriving._asks_its_way()` comes before `of()` and never runs in it.
What is left for it is the table and the digests, run by hand, once.
- **For the events' cars not even those.** `plush_lark_table.gd` places `CrowdAgent`s alone (`_place_the_cars()`). An event's look
  would need a box round a route with corners, which the plan does not describe, for a gain section 4 itself calls small and
  "not a step here", while section 3 and the files of section 7 build it.

**2. The count proves less than it says, for the same reason.** "No case in 7,279 early answers" is of tests that `count.py` makes
**after** the way is laid: its box for N0 is taken from `way.pieces()`, N1 and N2 ask `way.is_turning_onto()`, and N7 goes through
the pieces with where each lies. Only the `d` of N2's second half is as the car would know it. The forms the plan wants built in the
car were not counted. `count.py` also asks `stands_in(sooner) >= FASTEST`, without the `slack` the plan adds, so the plan's own form
would spare somewhat fewer than its table says.

**3. A car that turns: whose right does the look ask?** `HerCrossing.seconds_until_hers()` is nought for a car that turns onto the
crosswalk's street and may be `INF` for one that does not. With the way laid, `DrivenWay` knows which. Before it, the plan says "the
same tests with what is known without a way" and does not say what stands in for that. Asked as for a car driving along, N1 drops the
main road's crosswalk for a car that turns onto it, and N2 counts her there seconds too late. That is the corner of the record
plush-lark (63 strikes in 1,200 drawn cases). Today's filter in `way_past()` takes any turn as turning onto it. The look has to do
the same, and the plan has to say so.

**4. A car behind one that stands could get another answer.** Today `way_past()` returns `behind_one_that_stands()`, which holds
before the junction, only where no crosswalk is near its shortened way. With a crosswalk near that means nothing, it asks `of()` and
gets no hold. A builder who treats "every crosswalk is none" as "none is near" gives such a car a hold it does not have today. About
one ask in five is of a car in that place (my census, 1,294 of 6,689). The plan does not name the case.

**5. Laying the way is not free of effect, and B leaves it out.** For a car whose turn has not begun, `its_way()` calls
`CarTurn.begin_at()`, which sets the arc again for how far over the car will be. On a half turn in the street that changes the circle
and so the arc's length. `_follow_the_turn()` sets it once more as the arc begins, so the driving is the same. But on the run-up the
arc is read by `_ground_ahead()`, `_would_turn_into_her()`, `_way_to()` (the horn) and `CarOverALine` (who waits for whom). With the way
not laid they read an older one. It needs a berth that changes, so it is rare. Main has the same gap where nothing is near; B widens it.

**6. "One set of tests, two callers" is two statements.** The question knows N0, `d` and the band by its pieces. The car knows them by a
box, a distance to a rectangle and a band of its own. They are different sums that have to agree, which is what designing-classes calls
a fact derived in two places. What it buys is the way not laid for 57 in 100 of the asks: 16 µs each, about 0.05 ms a tick.

**7. N2 asks more of her than it needs and less than it could.** It is about crosswalks alone: how soon she is on the ground, never how
far she is from the band the car drives. It compares with `FASTEST` where the car's own speed, 130 to 185, is known. So it spares
nothing where she stands at the curb of a crosswalk and a car already near it passes in the far lane.

## Step A

**8. The 60 µs is very likely too low, and it stands beside the plan's own stop at 75.** It is worked out from 60 calls. I built and
timed a form with fewer calls than this one: the ground of the vehicle, its half and its angle kept with each stretch, and no
`HerGround` made on her walk. It takes 0.47 of today's question on both walks (12,055 asks, the same answers to the bit), which is 75 µs
on the page. The plan's form still hands `at` and `heading` to every question of `VehicleTouch`, works out `heading.angle()` in each and
compares the heading in `_core_along()`. So expect 0.45 ms at the best where it says 0.5, and a builder who meets the stop line at once.

**9. Move 1 makes setting off dearer.** The plan says the objects an ask makes were "her circles and an arc's pieces". There is a third:
`VehicleTouch.where_she_walks()` makes a `HerGround` for each of 10 steps while she walks, through `moved_to()`, and more where she
is pushed off the car. With circles, reach, distance and facing worked out in `_init()`, each of them now costs all of that, and most is
never read. Setting off is asked in 28 to 31 in 100 of the asks. N7 hides most of it, but only once B is in, and A is to stand alone.

**10. The columns hand out how a way is stored.** `WayPastHer`, `RoadShare` in two places and `EventCarDriving` in two would each index
four arrays of `DrivenWay`. designing-classes' own test, whether the inside can be swapped without breaking the interface, fails.
It buys little: a packed array is read in 20 ns and an own field in 4 (`pieces-of-a-script.txt`), and the flat script, which has the
columns, laid the way in what the classes take (83 and 85 µs a tick).

**11. `test_lane_berth` cannot stay unchanged.** Section 6 lists it so. It reads `way.pieces()[0].place(0.0)` and goes through
`way.pieces()`, and section 2 takes `pieces()` away. It is also a fourth reader that section 2 does not count.

**12. The answer becomes the asker.** `of()` puts the way, the touch, the brakes and her ground into the answer's fields and "takes them
out last". An object handed about for a tick then has fields that are true only inside one call, and a return added later that forgets
to clear them keeps the way alive. Fewer arguments follow from the way knowing its vehicle, without that.

## The points of the task

- **My step 2 and B are the same saving, not two.** Both end the asks that come to nothing. Mine is 0.13 ms after step 1, measured as a
  share. B's 0.17 is worked out, and about 0.05 of it is the way not laid. Only that part could be added, and it costs findings 1 to 6.
- **Turns and lights.** Neither set of walks has one near her. My 40,000 drawn cases have 19,923 with an arc, the events' brakes in
  15,811, and crosswalks that are hers never or only after up to 0.8 s. They hold the question. They have made-up arcs and not a real
  `CarTurn`, and they would not have held a look inside the car either.
- **The fixture.** For step A there is no other path to compare, so it is needed, and `writing-tests` allows it. For B it is not: told
  `INF` as the car's own speed the question has its long path, and the two are compared with no copy. B's form cannot be turned off, so
  it leans on the fixture for good.
- **With the kept lookup.** By the evidence's own turns the question falls from 160 to 142 µs, so what a step saves falls by about an
  eighth, not "a tenth". I leave the figure open until it is measured again.

## What I would take over

1. **N7**, the band her walk stays clear of, at the top of `_meets_her()` and there alone. It clears 62 to 77 in 100 of the asks about
   setting off, to the bit. My rule for a car at its own speed spares 23. Both can stand, N7 first.
2. **`slack` worked out** from the brakes and the length of the stretch, in place of my fixed 16 px/s.
3. **The suite asserts a share of each kind of answer**, or it compares nothing.
4. **`plush_lark_off_the_main_road.gd` and `leafy_magpie_who_meets_whom.gd`** beside the table, line for line.
5. **The time of an ask by its parts**: keeping over and picking the crosswalks are 15 in 100, which I left unopened.
6. **"Nothing derived about her is kept on `HerCrossing`"**, since the events read it a tick later: it belongs in `HerOnTheStreet`.
7. **People on the road as the next piece, on its own path**, and "calls outnumber sums" in the builder's rule.
