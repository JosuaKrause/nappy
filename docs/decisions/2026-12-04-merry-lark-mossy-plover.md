# merry-lark — Day 2's lessons: the picks the design left open · 2026-12-04

Part 4 of the entry's design (record sandy-hawk, section 12, "Day 2's lessons", with section 7, "The lessons on the
route") is built: day 2's layout is data (`TutorialLessons.layout_for(SECOND)`) with the pinch, the
crossing in traffic and the loud crash at a named mouth. **Every pick below was left open by the
design or by the player's words, is built as the design's pick, and is open to the player's
overturn.** None has been put to the player.

## What the design fixes, built as written

- **The pinch**: `food_cart` on the street after the bend (street 1), the line's sidewalk, offered from
  the middle of the street. It stands on the sidewalk the tree walks, which `RouteSidewalkRule` keeps
  free of bodies that take it; the lessons probe counts whether it stands (30 of 30 cities, seeds 1 to
  30).
- **The crossing in traffic**: `repair_van` on street 2, the far sidewalk, from the box she arrives
  by, the line changing side at that street's first box as it does for day 1's delivery van. The probe
  counts it standing on 29 of 30 cities; on seed 27 `RouteLineRule` refuses all eight tiles of its
  slot, so that city teaches no crossing in traffic. This is reported as a finding, not a rule bent.
- **The crash**: a seal, not a row of the table. The route names the mouth straight on at the bend
  (`TutorialRoute.named_mouths()`), and `SealPlanner` stands `car_accident_seal` on the first tile in
  from the junction box whose centre is past the crash's field along the street (the fourth, 112px in).
  It stands on 29 of 30 cities; on seed 30 a street tree stands across that tile, so the mouth takes a
  rolled soft pair and the run log says so (design: "Checked at placement; refused, the mouth takes a
  soft pair"). It is never swapped for a narrower picture and never moved past the tree.
- **Streets 0, 3 and 4 carry no row**, and the crash closes its mouth by its field and its two cars,
  not by bodies on both sidewalks (design section 11, pick 13).

## Picks the design left to the build

- **Two new lesson numbers**, `A_PINCH_ON_HER_SIDEWALK` (7) and `CROSSING_IN_TRAFFIC` (8) in
  `TutorialLessons.Lesson`, beside day 1's.
- **The named mouth is data of the layout**: `TutorialLessons.NamedMouth` (the junction and the seal
  picture), read by `TutorialRoute.named_mouths()`, which finds the arm of that junction straight on
  from the street before it. The alternative, a constant in `SealPlanner`, puts a day's layout in the
  layer that plans seals.
- **The crash's tile is derived, not hard-coded**: the first tile in from the box whose centre is past
  the row's own `heard_within()` along the street, so a change of the crash's field moves the tile
  with it. Today it is the fourth tile, 112px in, as the design computes by hand.
- **The refusals are three checks and a fallback**: a street tree across that tile, a body (with her
  own beside it) reaching a cell the walk carries, a box tile whose centre lies in the field; each leaves
  the mouth a rolled soft pair. The mouth's soft pair is rolled first and always, whether or not the crash then
  stands, so the seal stream is main's wherever the crash stands and day 2's other seals are main's.
- **The run log says a named picture was refused** (one `plan` line, written by `DayPlanner` from
  `SealPlanner.named_mouth_notes()`) and says only that the picture was refused its tile (not what the mouth got instead, which may be a pair or nothing), and says nothing where the picture stands, so the observed run log
  baseline gains no line for the crash. The design asks the log to say so and names no wording.
- **Both crossing lessons force a change of side across their street; only the first shapes the line's
  cost terms.** `CROSSING_IN_TRAFFIC` is the same infinite-cost rule as `CROSSING_WITH_NO_CARS` in
  `TutorialRoute._cost_of()`, so the line arrives toward the sidewalk the crew's van shuts.
- **`SealPlanner._covers_the_walk()` and the named mouth share one test**, `_reaches_a_tile()`, so
  "does a body reach a tile the walk carries" is asked in one place.
- **Seed 30 is the pinned tree-refusal city** in `tests/test_seals.gd`: the first seed of the probe's
  sweep where a street tree stands across the crash's tile.
- **`tests/fixtures/observed_run_log.txt` is re-recorded**: day 2's tutorial lines carry its two
  rows, and its event mix counts moved.

## Measured

- **Density, day 2 handed its route** (`tests/probes/merry_lark_four_measures.gd`, 18 cities, main against the
  branch; `PlacementProbeDay` takes `with_route` so the tree, the seals and the dawn are handed the route and the
  first park is settled, as the game plans the day): placed a city 98.5 to 98.8; on the route 21.4 to 23.3; inside
  the stream radius at most 20.6 to 20.8, mean 9.4 on both; on screen at most 6.1 to 5.7, mean 0.98 to 0.99. Days
  1, 4, 9 and 14 do not move. The two rows and the crash put about two more plans on the route and none further
  out, which is the design's expectation ("the rest of the city should not move").
- **The stream**: the soft pair's roll is drawn before the named picture is tried, so day 2's other seals are main's
  (the observed run log's day-2 `plan events` line keeps main's counts for `burst_water_main`, `cafe_tables`,
  `construction`, `scaffolding`, `skip` and `works_fence`); what moves in it is the crash (`car_accident` 16 to
  17), the two rows (`food_cart` 4 to 5, `repair_van` 2 to 3), the bend mouth's own moving-van pair, which the crash
  stands in place of (two bodies, never thinned: `moving_van` 45 to 43), and a neighbouring unit drawing round the
  new rows (`ice_cream_van` 4 to 3).
- **Lessons standing**: `food_cart` 30 of 30 cities, `repair_van` 29 of 30 (seed 27 refused by `RouteLineRule`),
  the crash 29 of 30 (seed 30: a street tree across its tile).
