# Round 2, the Opus planner: the answer to the joint plan

**Not signed yet.** All five departures are agreed. Four points are left for the Fable planner's last answer (section 2); they stand in `plan.md` under "still disagreed" with both positions. None of them touches the shape, the numbers or the order of the steps. Everything else I found is corrected in `plan.md` and listed in section 3.

**What was checked.** The code at d49bd2c72; `origin/main` has changed nothing under `src`, `tests` or `tools` since. Two Godot probes, in `opus-r2/`, each with its output: `masts_and_edges.gd` and `masts_stand_and_axes.gd`. Both ran with the city generator of pull request #2404, which is the one that can lay streets of 7 tiles; it was put back afterwards. The rest is reading and arithmetic.

**Words.** A *reach* is the distance a noise is heard to, in the px the field counts. The *share* is what a px inside a block counts for: 1.0 until T3 (the pull request that changes noise), then 0.8. A *verdict* decides something about a place; a *filter* only leaves out what cannot matter.

## 1. The five departures

| | Agreed? | Evidence |
|---|---|---|
| A verdict takes the distance as an argument (N3) | yes | I count 387 calls of `EventPlan.new(` too (34 in `src`, 353 in 75 files of `tests`). Every caller in `src` has a map, or is made by an object that has one (below). An argument with no default cannot be forgotten. What it does not stop is point 4 of section 2 |
| The table's walk over a period is its own step (N6) | yes | T3 is judged by that table |
| Told, not asked | yes | The orchestrator has ruled it, and the question they answered named these rows as kept |
| The peaks | yes | On blocks of 10 fewer masts stand in a junction box: 87 of 144, against 99 of 144 in the same 24 cities on blocks of 8. So the loudspeaker lands nearer today's price than the plan's 4% under, and a weight counted on blocks of 8 would have been wrong |
| `FieldDistance` | yes | A caller gets a distance |

**Does each caller have a map in hand?** All but three:

- `DayEvents` (which calm areas are spoiled) has none. `DawnContext` makes it and has one, so it hands the distance over then.
- `WalkEvents.is_clear_at()` (the park cordon's question) has none. `ParkCordon` asks it and has one. It keeps one reach a plan today, and has to keep two numbers: the body's in plain px and the field's.
- `EventRouteWalk` (the dog walker's walk) has none. `EventBehaviours.compose()` makes it and is handed the map.

**Would one pass plain px unnoticed?** Yes, in two ways. A map that forgets to answer: closed, by one method in the base class that asks `lattice()`. A reader that compares a reach itself: open, point 4 below.

## 2. What I would not sign

### 1. Three discs would become the field's own shape in N2

- **The case.** The plan sends the mark over her head to `field_reaches()`, and the dog walker's stop and the patrol car's leaving to "the one field arithmetic in `GroundShape`". Today all three measure from the middle of the thing. `field_reaches()` measures from the nearest point of a long body, or an ellipse ahead of a moving one.
- **What breaks, at a share of 1.0:**
  - the dog walker stops looking when she is 112 px ahead of him; today it is 105 (105 / (1 − 32/500));
  - the firefight's mark shows at 380 px along its body; today 374;
  - the patrol car counts as gone from 161 px behind it; today 206.
- N2 says it changes nothing in play, and its check, the cost table, sees none of these.
- **The words:** "a disc stays a disc: `between(it, her).length()` against the number it has today; a check for each of the three."

### 2. `furthest()` is not a bound

- **The case.** Each axis is stretched on its own, so a long reach gets furthest on a diagonal. The firefight's 380 reaches 444 px along a street and 470 px diagonally; the night raid's 330 reaches 394 and 412. Up to a reach of 256 the two are the same.
- **What breaks.** `PlanBoxes` compares straight distances. With 444 it leaves out a plan that stands 460 px off on the diagonal, inside the firefight's field, and the day places it there. Its own promise ("exact, not an estimate") is then false. At a share of 1.0 nothing shows it.
- **The words:** "`furthest(reach)`, the most px along a street, for the contracts; `bound(reach)`, `reach / share`, for the filters."

### 3. Two "filters" decide something

- **`reach_touches()`.** `RouteSidewalkRule` and `PacingOpeningRule` ask whether the candidate touches a sidewalk, then whether everything there together closes it. A candidate let in by a wider box is refused where others already close that sidewalk, though it denies none of it.
- **The far sidewalk's stretch** (`SeenThings._crossing_answers()`). The same stretch must have every tile open. A wider one withholds the thought "cross" because of ground where the thing is not heard.
- Neither moves before T3. Both would in T3, and would read as noise.
- **The words:** "both ask `box_round()` at the thing's place; `reach_box()` alone, which picks the sidewalks to ask, keeps the bound."

### 4. The next reader is not stopped

- **The case.** Somebody writes `at.distance_to(x) < plan.field_reach()`, as eleven files under `src` do today. Until T3 that is right, so every suite and probe passes. After T3 it is wrong by a quarter along the street, in silence.
- **designing-classes** asks that a caller never read a setting to work out an answer the event can give itself.
- **The words:** "N4 takes `field_reach()`, `line_reach()` and `heard_within()` off `EventPlan`; its verdicts and one bound in px answer every caller in `src`, and suites ask the row."

## 3. Corrected in `plan.md`

**Readers the table missed**
- **The ground round where she steps out** (`EventScheduler.clearance_around_her()`), where no row that ends the day is offered a place. This is the one with a price. At T3 the firefight could stand 390 px from her door while its mark reaches 438 px, so the mark would flash on her first frame, which the player refused (PLAYTEST-94 9). It is in N4 now, with its files (`event_scheduler.gd`, `location_fit.gd`, `resistance_director.gd`) and a check in T3.
- The caret's own early skip (`EventExcitement._projection_reach()`), N2.
- A box of tiles `RouteGroundRule` works out by itself, N3.
- The spoilers' spacing in a park, and where the developer's rig stands her, N4.
- When a thing warned of first can reach her (`_time_to_reach_from()`), N5.
- The 32 px test on a tutorial street's mouth: unchanged, since it lies across the street.

**Rules a builder would have had to guess**
- A gap and a reach are added and compared as one number. At a door that keeps a mast at most 12 px further off than the gap alone.
- A rect test keeps `Rect2.has_point()`'s edges. A box that merely meets the rect answers otherwise at 931 of a city's places for the ice cream truck and 272 for the café tables, so N4 would have changed days.
- The distance is made from the lattice's numbers, never from the lattice: the two would hold each other and leak.
- One method in `WorldMap` answers it, with no override. `city_map.gd` leaves N2's list.
- The lattice's fifth number has no default (six calls make one).
- The explosion is told by `comes_all_at_once()`, not by its id.
- Suites at 0.8 draft their rows on the fixture's lattice.

**Files and waits**
- N2: `event_behaviours.gd` in; `event_flock.gd` and `field_spec.gd` out, since neither measures a distance.
- N4: `dawn_context.gd`, `plan_builder.gd`, `dev_rig.gd` and `docs/EVENTS.md` in; it also meets #2385 in `test_plan_builder.gd` and #2402 in `test_park_cordon_ground.gd`.
- T3: the police car's branch is merged, so it waits for #2341 alone among the open ones.
- The other waits hold against the open pull requests as listed today. #2406 (routes worked out faster) touches none of these files.

**Section 9**: the orchestrator's ruling in place of the clash.

## 4. The five doubts of the draft

| Doubt | Answer |
|---|---|
| N3 and N4 change no day | N3: yes as written, since at 1.0 each test is the same comparison of the same numbers. N4: yes with the edge rule above, no without it. Still reasoned; the placement probes are the gate |
| The masts on blocks of 10 | All six find a place in 12 of 12 cities, with 284 places or more to choose from (streets of 7 and 6) |
| A long noisy body off an axis | None: 145 at 15 dawns. Seven rows have one, and the two vehicles count as points once they drive |
| The readers' table | Seven readers missing, above |
| Told or asked | Told, ruled |

## 5. What I am least sure of

1. That the table is now complete. I searched every name that answers a reach and read each caller in `src`; a distance written out as a number would not show.
2. Point 4: how many suites change when the three methods leave `EventPlan`. Not counted.
3. No figure of section 4 of the plan was worked out again by me; I read the Fable side's outputs.
