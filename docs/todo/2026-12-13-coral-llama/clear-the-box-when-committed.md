# A car already in a junction box when she waits at the far zebra, off its lane, drives out of the box instead of standing in it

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

**What she sees.** With her waiting at the far kerb, a patrol car caught mid-box stands on the crossing street's
carriageway for as long as she waits, and the crossing traffic, which cannot see a patrol car's body, drives
through it. Today it cannot hurt her (a standing car strikes nobody), so it is a glitch on the screen and a
broken contract, not a hazard.

**Measured, with one headless probe** (not committed): the existing case
`_test_a_far_zebra_holds_it_out_of_the_box` in `tests/test_police_car.gd`, with the car's route started so that its
nose is 40px inside the box instead of 220px short of it, on the same generated street, at an ordinary junction
and at the main road's side street, driving east and west, her on either tile of the far zebra at 0, 64 and 96px
out. All 24 cases leave the car in the box, in two ways. In the 12 with her 64 or 96px out, beside the lane on the
sidewalk, the car drives on to the wrong line and stands with its nose 114px past the box's near edge (78px short of
the far edge); **this is what the fix clears**. In the 12 with her 0px out, standing in its lane at the far
zebra, it never moves and stands 41px in: a car made standing waits while she is on the carriageway ahead of it
within its warning, and its body would meet her. **The fix does not change that and must not**: no car drives out
through somebody standing in its lane, and a car that has stood must not pull away into her (the **events**
skill's second trap). The contract wants nothing more there than what it already says: the car holds, in the box,
until she leaves its lane, and strikes only after the horn's warning or when she steps into a moving car's path.
The entry's guarantee is therefore stated for her off the car's lane.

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

**What changes.** For a car whose nose is in the box (`to_the_box < 0`) with the zebra she waits at past the box
(`GiveWay.lies_past_the_box()`), `_room_to_its_line()` gives no line (`INF`), so the car drives on until its whole
body is out of the box, the box's far edge being the near edge (`GiveWay.box_near_edge()`) plus the corridor
(`Tuning.STREET_WIDTH` tiles); the next line is asked afresh as for any car once it is out. **The `elif` stays**:
the box's own near zebra (its first two tiles) is inside the box, `lies_past_the_box()` is false for it, and for
a car still short of the box it is the `elif` that stops it at that paint when she waits there
(`_test_it_gives_way_at_a_zebra_she_waits_at` holds that). Only the line a committed car takes at the far zebra
goes. A car held by her standing in its lane stays held (the body check and the standing rule are not touched).
`GiveWay` is the one place both drivers read, so the crowd car's own use of `distance_to_box()` and
`zebra_edge_ahead()` is left unchanged. The comment on the branch is rewritten to say what the car now does, and the
docstring of `_room_to_its_line()` and `event-cars.md` ("Decide that before the nose reaches the box") each gain the
one sentence: a car already in the box, with her off its lane, clears it.

**A fork, built on the filer's pick and open to the player's overturn.** Two answers for a car in the box with her
waiting off its lane at the far kerb:

- **(a) It drives out, across the far zebra, while she waits at its kerb** (the filer's pick). It keeps "nothing enters
  a box it cannot leave" and clears the crossing traffic's way. Cost: the car passes over paint she is waiting at, and
  if she steps onto the carriageway as it clears she steps into a moving car's path, which the contract already
  accepts as the one strike without a horn (the **events** skill, second trap); the crowd's own committed cars do
  the same.
- **(b) It stands where it is, in the box** (today). Cost: the visible glitch above, crossing traffic driving through
  a standing body, and a rule ("never inside a junction box") broken on the screen every time it happens.

`tests/test_tuning_fairness.gd`'s traffic check does not decide between them: it compares the horn's time and
sight against constants, and says nothing about a car already moving when she steps out. What decides is the
player's reading of the case played or captured once: her at the far kerb as a patrol clears the box, whether
that reads as fair. The builder reports it as a review item for that (**playtest-feedback**), and builds (a). The case played or captured for the player includes her standing on the zebra paint beside the car's lane, at one offset between 0 and 64px out (the cases measured are 0, 64 and 96px), besides her at the far kerb.

**The test.** Two suite cases of behaviour in `tests/test_police_car.gd`, beside
`_test_a_far_zebra_holds_it_out_of_the_box`, on a **mocked junction named `OneBoxStreet`** (a new
`tests/one_box_street.gd`, `extends WorldMap` like `tests/east_west_street.gd`, which is the in-tree example of a
`WorldMap` fake). It is made in two steps (**writing-tests**): read off `StreetMap.full()` which `WorldMap` questions
the car asks on that lane (a probe that logs each call by name: `has_street_lattice()`, `is_crossing()`,
`street_kind_at()`, `is_carriageway()`, `world_to_tile()` and the like) and the answers for one east-west lane
across one box, then commit only the mock answering exactly those: lattice true, the four zebra tiles (the two
at each end of the box, `CityMap`'s static corridor arithmetic locating them) crossing, the street an ordinary one, the
lane row carriageway. No generated map and no seed.

On it, a patrol car's route starts with its nose 40px into the box heading east, and she is placed with `_her()` on
the far zebra's second tile **96px out on the sidewalk**. The car is reached only through the file's own helpers and
the game's methods: `_drive()` each 0.1s step for six seconds, then read `car.global_position` and
`car.ground_shape().reach()`. **`_stands()` is not used**, because it drives a step itself; the case compares
positions across its own `_drive()` calls. It asserts the tail (centre minus reach, along the axis) ends past the
box's far edge, and that the car never moved back. Repeat heading west. It fails today with the nose 114px in.

The second case is **her 0px out, in the car's lane**: the same drive, and the car's position is unchanged at the
end (it holds in the box), and the car's own strike answer (the method `test_police_car.gd` already asks for a
strike, found with `rg "strikes\(" tests/test_police_car.gd`) never says she is struck while the horn's warning
has not run. It passes today and after, and is there so that no later change makes the car drive into her to clear the
box. The existing case, which starts the car short of the box, stays as it is and passes either way.

**Built cold.** Read **crowd-traffic** (and its `references/lanes-and-junctions.md`), **events** (and
`references/event-cars.md`), **writing-tests** and **verify** first. Files: `src/events/simulation/behaviours/event_car_driving.gd`
(`_room_to_its_line()`, the branch that carries the wrong comment), `src/world/give_way.gd` (`distance_to_box()`,
`lies_past_the_box()`, `box_near_edge()`; the answers are shared with the crowd's cars), `tests/test_police_car.gd`
(the cases beside `_test_a_far_zebra_holds_it_out_of_the_box`, with its `_car()`, `_her()` and `_drive()` helpers),
`tests/one_box_street.gd` (new), `tests/east_west_street.gd` (the example), `.claude/skills/events/references/event-cars.md`. `./tools/test.sh police_car give_way crowd_yields`
for the suites above; CI is the full run.
