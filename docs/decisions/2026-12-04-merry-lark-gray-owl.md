# merry-lark — Day 2 walks its route: the picks the design left open · 2026-12-04

Part 2 of the entry's design (record sandy-hawk, section 12, "Day 2 walks its route"; sections 5 and 9 are its spec) is
built: day 2's spec names the second walk, `City` hands the day's route to the tree, the seals, the
dawn and the director, and day 1's lessons are data (`TutorialLessons`) instead of a count back from
the route's last street. **Every pick below was left open by the design or by the player's words, is
built as the design's pick, and is open to the player's overturn.** None has been put to the player. What
the player decided in their own words is under its own heading and is not a pick.

## Picks the design names, built as written

- **The route passes the spoiled park and goes on from its junction** (design pick 1): day 2's route
  is day 1's four lesson streets and the leg, so the line crosses the first park's junction. The
  alternative (the tint turns one street before the park) is kept in the set-aside ideas, minty-badger.
- **Day 2's route is the same wherever she settled, unless she settled in the second park** (pick 5):
  the city's dawn hands the day null when the route's park is among the parks settled this act, so
  that day 2 is then ordinary and she faces south. The route is worked out once, by the city's dawn
  (`City.start_day()`), held on the day's streets (`DayStreets.tutorial_route()`) and read from them by
  the director, which turns her along it as she is put down; `Main` derives nothing.
- **She faces along her street toward the route on day 2, and the way-to-park bubble does not spend its
  show at the start** (pick 9): `TutorialRoute.is_walked_again()` is true for a route that remembers
  the walk walked before it.
- **Cars come from the first frame on day 2** (pick 10): `DaySpec.starts_car_free()` is true on day 1
  alone.

## What the player decided, built as they said

- **Day 2 opens on no shot, day 1 alone does** (`DaySpec.opens_on_a_shot()`): the player's own
  instruction is that there are no opening shots after day 1 (inbox #1954 in cozy-squirrel), and
  design section 11 records the day-2 shot as closed by the player. `tests/test_save_wiring.gd` holds
  that a resumed day 2, handed its route, plays none.

## Picks the design left to the build

- **The lessons are data per walk, with absolute indexes.** `TutorialLessons.layout_for(walk)` holds
  day 1's streets {stall 0, dog walker 1, crossing with no cars 2, yeller 3} and its three slots, and
  an empty layout for day 2. The alternative, counting back from the route's last street, puts day
  1's lessons one street on in day 2's five-street route.
- **`DawnTutorial` reads the route's slots**, and the lesson row ids moved to `TutorialLessons`.
- **The line's far-side preference is a cost, not a rule**: `TutorialRoute.NEAR_SIDE_COST` (10000)
  is added to a lesson street's cost when the line's sidewalk is not the far one from the remembered
  park, so the line arrives at the park junction on the sidewalk away from the first park whenever a
  way exists. The alternative is a hard constraint on the side. Each street's side is an independent
  bit in the line's choice and day 2's layout has no lesson to pin one, so a far side always exists
  today and the cost never decides a city's failing; the cost keeps a city with a pinned side from
  failing if a lesson is ever laid there. `tests/test_tutorial_route.gd` holds that day 2's line
  walks the far side on the four shapes the ground takes.
- **The streets a route leaves open are the route's own question.** `left_open` is gone from
  `SealPlanner`, `ClosurePlanner`, `DawnContext`, `StreetInvalidation`, `OneSidewalkOpenRule`, the
  siting maker and `DayStreets`; `TutorialRoute.leaves_open()` and `left_open_units()` cover its own
  park street and, on day 2, day 1's (the spur), each drawn empty at dawn. The day's tree carries
  the lesson streets, so no rule keeps one sidewalk of them open by a list of their own.
- **`DawnTutorial` stands a table of its own**: `TutorialLessons.From` has two starting places, the
  middle of a sidewalk and the junction box she arrives by; a third (the far box) is not built, since no
  layout names one.
- **The kerb tint follows the day's tree on every day**, so day 2's remembered streets and the leg are
  tinted and the spur and the second park's street are not (`test_routes_kerb_tint`).
- **Nothing is rigged on day 2's route yet**: the director holds its bag on the route and on the
  ground touching the park before she has stood in it, and runs it on the clock from the park on.
  Lessons (design section 7) are a later part.

## Measurements at the head that fixes round 1 of the review

**Probe 2**, `tests/probes/grassy_beaver_day_two.gd`, over cities 1 to 30 (day 2 with its own route
handed, the first park spent):

```
DAY_TWO seeds 1-30 | cities with a route 30, none 0 | first park off the tree 30
DAY_TWO lesson streets off the tree 0 | seals or closures on the route or the open streets 0
DAY_TWO rows on the route and the open streets {  } | lesson streets shut 0 | slots 0
```

So the route is on day 2's tree on every city, the first park is off it on every city, and no seal, closure
or row stands on the route or on either street it leaves open, no lesson street is shut and no slot is laid
(day 2's table is empty).

**Probe 6**, the two probes that hand each day its own route (`walks.route_for(spec.tutorial_walk())`)
and print what the route rules show on day 2: `tests/probes/route_ends_at_park.gd` (the route tree's ends
at a park, over the sweep of cities it takes), whose lines for day 1 and day 2 and its totals are

```
R2 FALLBACK seed 5163 day 14: 1 probes grown again without R2, branches {  }
R2 FALLBACK seed 5228 day 14: 1 probes grown again without R2, branches {  }
R2 FALLBACK seed 4042 day 14: 1 probes grown again without R2, branches {  }
R2 FALLBACK seed 4242 day 14: 1 probes grown again without R2, branches {  }
ROUTES day  1 | cells per route median  68, longest 428 | seals on open parks' streets 1277, covering a cell of the walk  18
ROUTES day  2 | cells per route median  57, longest 345 | seals on open parks' streets 1220, covering a cell of the walk  16
ROUTES 4550 routes | own edge cells per route { 1: 4550 } | own ground cells 0 | own street cells beyond the first 0 | own junction boxes per route { 1: 3742, 0: 808 }
STREETS beside an open park on the tree: 5 (a route of the park's own runs through 0, a route of another area's through 0) | routes crossing another open park's ground 0 (0 cells)
R2 routes standing on another open park's streets 0 (0 cells) | routes crossing another open park's ground 0 | probes grown again without R2 4
OFFER 2725 reachable areas, 0 with no branch | second route offered 1825 of 2725 the lattice allows
ESCAPE 26 cities | chain streets 657, lying along a stop of a chain 39
```

and `tests/probes/seal_end_cells.gd` (the seals and the end cells, 40 of its 200 cities):

```
SEALS day  1 | bodies covering the walk  31 (on a street beside an end cell   1) | covering an end cell   0 (on a precinct   0) | end cells touched   0 | streets off the walk holding an end cell  716, carrying no seal   40
SEALS day  2 | bodies covering the walk  41 (on a street beside an end cell   3) | covering an end cell   0 (on a precinct   0) | end cells touched   0 | streets off the walk holding an end cell  696, carrying no seal   41
PICTURES covering an end cell: {  }
TOTAL 40 cities, 7211 routes, 127598 seal bodies | covering the walk 90 | covering an end cell 0
```

Read per day: day 2's row reads like day 1's. No seal body covers a tile of an end cell (`covering an end cell 0`
on every day, none on a precinct), and the streets that hold an end cell and carry no seal are 40 on day 1
and 41 on day 2 over the 40 cities. Day 2 leaves two streets open (the second park's street and day 1's park
street, the spur), so 80 might be expected, but the spur adds nothing to the count: the probe counts a street
only where it holds a tile of an end cell of the day's tree. The probe spends no park, so on its day 2 the
first park is an open park with a route of its own ending beside it; by design pick 5 the spur is ground
reserved for the walk, so that route ends at another junction and the spur holds no end cell. Run again with each such street printed (a temporary line in the
probe, taken out again), the 40 are the second park's street, once in each city and each one the route leaves
open, and the 41st is one street of one city, seed 304663: `(9, 4, 1)` (its street key), which the route does not leave open. It is an 8-tile precinct street with an end cell at both of its
junctions. On a precinct the day offers only the burst water main and the works fence, and neither has a spot
clear of those end cells, so the planner leaves the street unsealed: the one exception the city skill allows,
since taking a barrier away only adds reachable ground. Any day with that layout does the same; it has
nothing to do with day 2's route. A route has one edge cell and no ground cell (`own edge cells per
route { 1: 4550 }`). The seal probe was run on 40 of its 200 cities (`CITIES` set to 40 for the run): the
whole sweep takes more than twenty-five minutes.

## Fixtures re-picked

Day 2's tree, seals and placements move on every seed once day 2 walks its route; the pinned cases of
the suites that hold day 2 are listed in the pull request.
