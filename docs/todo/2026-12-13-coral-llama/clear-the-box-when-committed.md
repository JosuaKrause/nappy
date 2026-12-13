# A car already in a junction box when she waits at the far zebra drives out of the box, never stands in it

**What happens.** Driving through a junction box, a patrol car (`police_patrol`, and every event car that
`EventDef.drives()`) has its nose inside the box when she comes within `GiveWay.CAR_ZEBRA_WAIT_RADIUS` (56px
along) of the zebra on the box's far side, standing or waiting on one of its two sidewalk-deep tiles.
`_room_to_its_line()` then has `to_the_box < 0`, so neither box clause runs: the red-light clause and the
far-zebra-past-the-box clause both ask `within_sight_of_the_box`, which needs `to_the_box >= 0.0`. The zebra
clause runs instead, and its branch `if to_the_box >= 0.0 and GiveWay.lies_past_the_box(...)` is skipped
for the same reason, so the `elif to_the_paint - nose >= 0.0` branch gives the line `GiveWay.stop_line(to_the_paint)`,
`Tuning.CAR_STOP_LINE_SETBACK` (34px) short of the far paint. That line is inside the box, since the box is the
crossing street's whole corridor, zebras included (`Tuning.STREET_WIDTH` 6 tiles, 192px). The car drives on to
that line and stands. The comment on that branch says "A car whose nose is already in the box has committed,
and stands short of the paint"; that is the defect, written as the rule.

**Measured, with one headless probe** (not committed): the existing case
`_test_a_far_zebra_holds_it_out_of_the_box` in `tests/test_police_car.gd`, with the car's route started so that its
nose is 40px inside the box instead of 220px short of it, on the same generated street, at an ordinary junction
and at the main road's side street, driving east and west, her on either tile of the far zebra at 0, 64 and 96px
out. All 24 cases leave the car standing in the box: nose 114px past the box's near edge with her 64 or 96px
out (78px short of the far edge), and the car stopped where it was, 40px in, with her 0px out in its lane
(a car made standing waits for her to leave its lane before it drives; its first drive step would reach the
same line). The nose is never clear of the box.

**What the contract says.** The **crowd-traffic** skill: "Nothing enters a box it cannot leave", and the
**events** skill's `references/event-cars.md`: an event car gives way short of a zebra she waits at "and never
inside a junction box"; for a zebra beyond the box it holds at the box's entry line, "since the crossing traffic
cannot see its body". The crowd's own cars have the commit rule (`Crowd._give_way_at_junctions()`: a car that
cannot stop is counted as already in the box, and one that has reached the paint clears it rather than stopping
on it). The event car's equivalent is missing for the car that is in the box when she arrives.

**Whether a car is ever born mid-box in play.** Not established, and the defect does not need it: every
patrol drives through a box at every junction its route crosses, and the situation is a car in one when she
comes to that box's far zebra, which is the ordinary run of play and needs no birth. For the birth itself:
the director's convoy is sited just out of sight along her lane or down the crossing street at the next box
(`EventDirector._in_the_lane_beside_her()`, `PendingWarning.in_its_lane()`), a place chosen by view, not by
box, so a birth whose nose lands in a box is possible and unchecked. Read `PendingWarning.in_its_lane()` and the
route walk's start before building; if a birth in a box can be ruled out there, say so in the record, since the
fix below holds either way.

**What changes.** A car whose nose is in the box (`to_the_box < 0`) when the far zebra's waiting is decided
drives on until its whole body is out of the box, the far edge being the box's own (`GiveWay.box_near_edge()`
gives the near one; the far one is a corridor, `Tuning.STREET_WIDTH` tiles, further along), and only then is the
next line asked as for any car. Nothing stands the car on the paint inside the box. The line it gives way at
is `INF` for it in the box while the zebra lies past the box (`GiveWay.lies_past_the_box()`), and the zebra
clause's `elif` is kept for a zebra inside the box's own reach that the car has not yet reached with its nose
(none exists on the street lattice, since the paint is the box's end, so the `elif` may be dead afterwards; if
it is, it goes). `GiveWay` is the one place both drivers read, so the crowd car's own use of `distance_to_box()`
and `zebra_edge_ahead()` is checked and left unchanged. The comment on the branch is rewritten to say what
the car now does, and the docstring of `_room_to_its_line()` and `event-cars.md` ("Decide that before the nose
reaches the box") each gain the one sentence: a car already in the box clears it.

**A fork the builder states, not guesses.** Driving out means the car crosses the far zebra while she waits at
its kerb. The strike stays ahead of the nose, on the carriageway and after the horn's warning (**crowd-traffic**,
"The traffic fairness contract"), and the crowd's committed cars do the same. The fix is the only one that keeps
"nothing enters a box it cannot leave", since a nose already in the box cannot back out; the question for the
builder is whether the patrol's warning still covers her stepping out as it clears, which
`tests/test_tuning_fairness.gd`'s traffic check answers. If it does not, that is reported as a fork and not decided.

**The test.** One suite case of behaviour, in `tests/test_police_car.gd` beside
`_test_a_far_zebra_holds_it_out_of_the_box`, on a mocked junction made as **writing-tests** says (the real
`StreetMap.full()` lane read off in two steps, then the committed test holds only the mock): an east-west lane
one box wide with a crossing tile pair at each end of it, a patrol car whose route starts with its nose 40px
into the box heading east, and her at the far zebra's second tile 96px out on the sidewalk, her position fixed.
Drive the car for six seconds in 0.1s steps through the file's own `_drive()` helper. The case asserts, at the
end, that the car's body is clear of the box: its tail (the centre minus `ground_shape().reach()` along the
axis) is past the box's far edge, and that at no step after the first did the car stand inside the box (a
standing check each step through `_stands()`, which must be false while any part of its body is in the box).
Repeat driving west. It fails on today's code, where the car stops with its nose 114px into the box. The
existing case, which starts the car short of the box and holds it at the entry line, stays as it is and
passes either way.

**Built cold.** Read **crowd-traffic** (and its `references/lanes-and-junctions.md`), **events** (and
`references/event-cars.md`), **writing-tests** and **verify** first. Files: `src/events/simulation/behaviours/event_car_driving.gd`
(`_room_to_its_line()`, the branch that carries the wrong comment), `src/world/give_way.gd` (`distance_to_box()`,
`lies_past_the_box()`, `box_near_edge()`; the answers are shared with the crowd's cars), `tests/test_police_car.gd`
(the case beside `_test_a_far_zebra_holds_it_out_of_the_box`, with its `_car()`, `_her()`, `_drive()` and `_stands()`
helpers), `.claude/skills/events/references/event-cars.md`. `./tools/test.sh police_car give_way crowd_yields`
for the suites above; CI is the full run.
