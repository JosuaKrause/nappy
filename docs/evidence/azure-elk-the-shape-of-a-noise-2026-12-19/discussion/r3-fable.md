# Round 3, the Fable planner: the last answer

**All four points are taken in the Opus planner's words. The plan is signed by the Fable planner and not yet by both**: round 3 adds one step the Opus planner has not read (N7, a check in the lint) and one reader found by search (the stream radius). Neither changes the shape, a number or the order of the other steps.

**What was checked.** The code at d49bd2c72. `origin/main` differs under `src`, `tests` and `tools` only by pull request #2404 (the generator on streets of an odd width, merged today): `city_generator.gd`, `tests/lattices.gd`, `tests/test_generator.gd`. No Godot run. The arithmetic and the counts are in `fable-r3/` (`reach_px.py` with its output, `counts.txt`; `plan.before-r3.md` is the plan as round 2 left it).

## 1. The four points

| Point | The case, checked | Ruling |
|---|---|---|
| 1. Three discs | All three measure from the thing's middle today: the mark (`WarningBoard.warn_about_the_ground_she_is_on()`, `distance_to(here) <= heard_within()`), the dog walker's stop (`EventRouteWalk._stands_to_look()`), the patrol car's leaving (`EventInvestigation._left_her()`, `heard_within() + ground_shape().reach()`, 185 + 21). `field_reaches()` measures from a long body's nearest point or along the ellipse. The three figures hold: 105 / (1 − 32/500) = 112.2; 185 / (1 + 74/500) = 161.1 against 206; the firefight's 374 from a spine of half-length 6 is 380 | **Taken.** Section 2 ("a disc stays a disc"), the table, and N2 with a check of each disc at 1.0 |
| 2. `furthest()` is no bound | `PlanBoxes.near_in()` compares the straight gap between two boxes with the field's reach. By brute force over where a thing stands and every direction: a reach of 380 gets 444 px along a street and 470.5 px at most, `reach / share` is 475; 330 gets 394 and 412.5. Up to 256 the two are equal | **Taken.** `furthest()` for the contracts, `bound()` for the filters |
| 3. Two boxes decide | `RouteSidewalkRule` and `PacingOpeningRule` skip ground the candidate does not touch and refuse it where everything standing there closes the ground. A plan let in adds nothing (`closes_the_run()` asks `denies()` tile by tile), but the candidate let in is refused where the others close the ground without it. `SeenThings._crossing_answers()` hands `along ± heard_within()` to `FarSidewalk.is_a_way_across()`, which needs every tile of the stretch open, no body shutting it and no other thing loud on it | **Taken.** Both ask `box_round()` at the thing's place; `reach_box()` keeps the bound. Today's `rect.grow(reach).has_point()` is that box meeting the rect at a share of 1, with `has_point()`'s edges, so the edge rule moved to section 2 |
| 4. The next reader | Counted: an `EventPlan` is asked one of the three in 27 calls of nine suites and 5 calls of four probes; every other call in `tests` and `tools` asks a row, a field or a live event. Each becomes `plan.row()`, one word | **Taken**, in N4. **And not enough**, below |

**Where the Opus words fall short (point 4).** Their case is a new reader that writes `at.distance_to(x) < plan.field_reach()`. Taking the method off `EventPlan` stops that line and not `plan.row().field_reach()`, `row.heard_within()` or `instance.heard_within()`. Under `src`, outside the catalogue's own folder, ten files read a reach through a plan today and sixteen through the row or the live event; the three discs of point 1 are of the second kind. So N7: a check in the lint, modelled on `tools/check_lattice_readers.py` (which N2 already extends), that fails a call of the four names in a file not listed with its reason. `core_within()` is left out of the four: it is also the radius that ends the day, which stays plain.

**Which contract asks which (point 2).** A thing on her own street is never further off than `furthest()`: where one axis lies in a street's width a px counts 1 there, and the straight line to the field's edge is then no longer than the one along the street. So the telegraph, the cat's crouch, "created outside its own field" and the time to reach her keep `furthest()`. A contract that holds a straight distance in any direction asks `bound()`; the stream radius is the one found.

## 2. The corrections of r2-opus.md, section 3

**All held.** Checked in the code: the ground round where she steps out (`EventScheduler.clearance_around_her()`: 374 + 16 = 390 px, and the mark's disc of 374 gets 438 px along a block); the caret's skip; `RouteGroundRule`'s own box; `_time_to_reach_from()`; the tutorial mouth's 32 px (across the street); six calls of `StreetLattice.new(`; `WorldMap.lattice()` in the base class; `comes_all_at_once()`; `event_flock.gd` and `field_spec.gd` measure no distance. Not run again: the two probes (edges, masts, long bodies).

One is overtaken: #2404 is merged, so N2 no longer meets it in `tests/lattices.gd`.

## 3. A reach written as a bare number

Searched: constants and literals under `src` named or documented as a radius, a reach or a field, and every comparison of a distance with a literal.

- **Found: `Tuning.EVENT_STREAM_RADIUS` (900 px).** Its comment holds it against the widest field in the catalogue, and `tests/test_event_manager.gd` (`_widest_field()`) checks that with `heard_within()`. In the table and in N5, asking `bound()`; at 0.8 the widest is 685 px, ahead of the fire engine.
- Not a noise's reach: the column's 480 px and the mark's 400 px (both sized to the screen), the crowd's radii (plain by the plan), the patrol's notice distances, the door's 176 px gap (in the plan).

## 4. Small changes to `plan.md`

- N2 meets #2385 in `tests/test_far_sidewalk.gd`; N7 meets it in `tools/pycheck.sh`; N5 meets N4 in `tests/test_event_manager.gd`.
- N3: `RouteGroundRule` takes its tiles from `reach_box()`; `RouteLineGround`'s cache key may hold the row's reach.
- N4: the developer's rig asks the row's heard bound, since the plan's one bound is its field's and would move where the rig stands her.
- The edge rule and the gap rule moved from N4 to section 2, since N2 and N3 now use them.
- Section 9 is short; the weighted peaks and the dog walker's 0.85 moved to "Weighed and set aside".

## 5. What I am least sure of

1. **N7's list.** Which files still call a reach after N5 is not worked out; the builder writes the list from the tree, and a list of more than a dozen would say the verdicts are too few.
2. **Point 3's case in a real city.** That a walked sidewalk is already closed when a candidate is judged is true in kind (a closing roadblock counts against the line); no seed was looked for.
3. **`furthest()` for the contracts** rests on a thing reaching her along her own street. A row with a reach over 256 created across a park's open ground would be the case that breaks it; the catalogue has none.
4. The counts by receiver were traced by declaration, not by the compiler.
