# merry-lark — Day 2 walks its route: the picks the design left open · 2026-12-04

Part 2 of the entry's design (section 12, "Day 2 walks its route"; sections 5 and 9 are its spec) is
built: day 2's spec names the second walk, `City` hands the day's route to the tree, the seals, the
dawn and the director, and day 1's lessons are data (`TutorialLessons`) instead of a count back from
the route's last street. **Every pick below was left open by the design or by the player's words, is
built as the design's pick, and is open to the player's overturn.** None has been put to the player.

## Picks the design names, built as written

- **The route passes the spoiled park and goes on from its junction** (design pick 1): day 2's route
  is day 1's four lesson streets and the leg, so the line crosses the first park's junction. The
  alternative (the tint turns one street before the park) is kept in the set-aside ideas, minty-badger.
- **Day 2's route is the same wherever she settled, unless she settled in the second park** (pick 5):
  `City.tutorial_route_for()` hands null when the route's park is among the parks settled this act,
  and `Main` asks it, so that day 2 is then ordinary, faces south.
- **She faces along her street toward the route on day 2, and the way-to-park bubble does not spend its
  show at the start** (pick 9): `TutorialRoute.is_walked_again()` is true for a route that remembers
  the walk walked before it.
- **Cars come from the first frame on day 2** (pick 10): `DaySpec.starts_car_free()` is true on day 1
  alone.
- **Day 2 opens on no shot, day 1 alone does** (`DaySpec.opens_on_a_shot()`): the player's words are
  "no opening shots after day 1" (inbox #1954 in cozy-squirrel), and design section 11 closed the
  day-2 shot.

## Picks the design left to the build

- **The lessons are data per walk, with absolute indexes.** `TutorialLessons.layout_for(walk)` holds
  day 1's streets {stall 0, dog walker 1, crossing with no cars 2, yeller 3} and its three slots, and
  an empty layout for day 2. The alternative, counting back from the route's last street, puts day
  1's lessons one street on in day 2's five-street route.
- **`DawnTutorial` reads the route's slots**, and the lesson row ids moved to `TutorialLessons`.
- **The line's far-side preference is a cost, not a rule**: `TutorialRoute.NEAR_SIDE_COST` (10000)
  is added to a lesson street's cost when the line's sidewalk is not the far one from the remembered
  park, so the line arrives at the park junction on the sidewalk away from the first park whenever a
  way exists. The alternative is a hard constraint, which fails a city whose layout has no such way.
- **The streets a route leaves open are the route's own question.** `left_open` is gone from
  `SealPlanner`, `ClosurePlanner`, `DawnContext`, `StreetInvalidation`, `OneSidewalkOpenRule`, the
  siting maker and `DayStreets`; `TutorialRoute.leaves_open()` and `left_open_units()` cover its own
  park street and, on day 2, day 1's (the spur). The day's tree carries the lesson streets, so no
  rule keeps one sidewalk of them open by a list of their own.
- **The kerb tint follows the day's tree on every day**, so day 2's remembered streets and the leg are
  tinted and the spur and the second park's street are not (`test_routes_kerb_tint`).
- **Nothing is rigged on day 2's route yet**: the director holds its bag on the route and on the
  ground touching the park before she has stood in it, and runs it on the clock from the park on.
  Lessons (design section 7) are a later part.

## Fixtures re-picked

Day 2's tree, seals and placements move on every seed once day 2 walks its route; the pinned cases of
the suites that hold day 2 are listed in the pull request.
