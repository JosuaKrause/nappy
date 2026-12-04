# merry-lark — The second day's tutorial ground: a second park two blocks from day 1's, in every city · 2026-12-04

Inbox #1954 in cozy-squirrel asks that day 2 is tutorialized too, and that a lesson shows the previous day's park
spoiled. Queue entry merry-lark, day 2 teaches that yesterday's park is spoiled, is filed in the same pull request as
this build; its design, record sandy-hawk, is the design Fable wrote for it, which splits the work into five pull requests (its
section 12). This record is the first's, "The second day's ground": the generator lays a second walk and a second
park in every city, and nothing in play is handed the second walk's route yet, so day 2 plays as an ordinary act-I
day. The other four parts are the entry's items. What the design set aside is record minty-badger. The agent
contract's scope line keeps a builder out of the records; the brief's task line asked for this one, which is what
was followed.

## What was built

- `TutorialGround` holds two walks (`TutorialGround.Walk`): day 1's four lesson streets to the first park, and day 2's,
  the same streets plus one leg along the long run past the first park's junction to the second park, whose street is
  straight on from the leg. Six more marked streets (22 in all), three more plain blocks (14), the second park. The
  seed's hash still picks the bend and nothing else.
- `CityGenerator` claims both parks, counts both among the city's calm areas, and its second opinion asks each walk
  what it asked of day 1's (unpaved boxes, a one-block park with a playground where calm ground may sit, a route
  read off the map, a second area that route reaches), its messages naming the walk.
- `TutorialRoute.on(map, walk)` reads either walk's route off the map. Day 2's leaves open its own park street and the
  first walk's (the spur to the remembered park) and treats the remembered park as closed when it looks for a second
  area. `leaves_open()` and `left_open_units()` replace the one-street questions; the seal planner and the dawn's
  tutorial ask them unchanged in behaviour.
- `GameSave.FORMAT_VERSION` is 3, since every generated city moves.

## The probes, main (29675fabf, then fecf5cfe2 for the two lines main had no probe for) against the branch

`tools/test.sh probes/tutorial_ground_cities.gd`, long sweep (seeds 1 to 400 and 166299):

| | main | branch |
|---|---|---|
| cities / with no valid city | 401 / 0 | 401 / 0 |
| attempts walked past the first | 4 (3 cut-off walkable tiles, 1 no power station) | 5 (all cut-off walkable tiles) |
| calm areas / open / courtyards / zones | 3573 / 2430 / 1143 / 982 | 3524 / 2432 / 1092 / 979 |
| cities with the square zone | 401 | 401 |
| hard-blocked streets / big buildings / parks | 4614 / 623 / 1056 | 4517 / 603 / 1334 |
| a city's calm areas, least and median | 6, 9 | 6, 9 |
| a city's courtyards, least and median | 1, 3 | 1, 3 |
| day 12's swing park is the first / second laid park | 156 / none laid | 117 / 107 |
| time, slowest city | 123.7 s, 711 ms | 130.8 s, 650 ms |

Short sweep (the 144 seeds of the city suites):

| | main | branch |
|---|---|---|
| attempts walked past the first | 1 | 1 |
| calm areas / open / courtyards / zones | 1296 / 877 / 419 / 342 | 1284 / 878 / 406 / 341 |
| hard-blocked streets / big buildings / parks | 1684 / 217 / 394 | 1633 / 207 / 487 |
| a city's calm areas / courtyards, least and median | not measured | 7, 9 / 1, 3 |
| day 12's swing park is the first / second laid park | not measured | 42 / 39 |
| time | 45.3 s | 49.6 s |

The recipe cities' tile hashes (seeds 1, 2, 3, 7, 12, 40, 1917501) are the same on both trees.

`probes/tutorial_ground_laid.gd`, 401 cities: the ground holds in 401 on both; day 1's route is found in 401 on main,
and on the branch both walks' routes are found and both reach another calm area in all 401. The shapes: east 207 and
west 194 on main, 205 and 196 on the branch; south 203 and north 198 on both. The inland precinct's first rolled span
is refused in 73 cities on main and 86 on the branch, spans refused in all 102 and 117, at most 5 and 6 in one city.

`probes/tutorial_ground_blocks.gd` prints the second park (`U`) two blocks along the row from the first on every
seed it draws.

## The gate

The design's gate passes a pick at no more than 20 attempts walked past in the long sweep, with no city left without a
valid one and the recipe hashes unchanged. The branch walks past 5, so pick 12 stands and its alternative was not
measured.

## The picks, each open to the player's overturn

- **Pick 12: the second park's street is straight on from the leg**, the mirror of day 1, which keeps the newly
  claimed blocks off the map's outermost ring. The alternative turns it the long run's way at the leg's far junction:
  one marked street and one plain block fewer, a far junction beside the spur's dead end, and on the southern shapes
  a plain block in the outermost ring.
- **Pick 14: the second park counts toward the city's calm areas**, as day 1's does, so a city rolls one calm block
  fewer elsewhere. The alternative leaves it uncounted and gives every city one calm area more. The least and median
  calm areas a city holds are unchanged (6 and 9); a city holds 0.12 fewer calm areas and 0.13 fewer courtyards on
  average over the long sweep. Day 12's swing park is a laid park in 224 of 401 cities, where on main the one laid
  park was in 156.

Where the design left the builder a choice:

- `TutorialGround.walks()` answers both walks, day 1's first, and `first_walk()` day 1's; there is no
  `second_walk()`, since only tests read it.
- `TutorialRoute.on(map, null)` is null, and so is day 2's route on a map where the remembered park is no calm area.
- Each walk marks its lesson streets and its park street, then every arm of its boxes past the first and of its far
  box, in that order, with no street marked twice.
- `test_route_rig`'s door case reads its two lanes on the side of the hut that is still the door's own street: on seed
  4242 the hut now stands a tile short of a junction box, where the tile beyond the lanes is the cross street's
  sidewalk and no frontage of the door's.

## The fixtures that moved, nothing loosened

- `test_seals`' end-cell cases (a pedestrian street beside an end cell whose seal at its middle would cover the end cell
  and reach the walk), over the 200 cities and days 1 to 3 of `tests/probes/seal_end_cells.gd`: the case holds on 37
  city-days of 600 on main, the old pins (27918, day 3) and (162337, day 3) among them, and on 25 on the branch. The
  pins are now (178151, day 1) and (312570, day 2), the first two that hold it.
- `test_route_rig`'s golden walks are recorded again from the rig: day 6 on run seed 46 and day 10 on run seed 2 as
  before; day 12 moves from run seed 4242 to run seed 1. On 4242, and on every run seed of 1 to 13 but 1, day 12's walk
  now reaches its goal inside the window and stands still or paces there, which differs between machines.
- `tests/fixtures/observed_run_log.txt` is recorded again from `test_observers`' own printout. Every line that moved is
  the city's: its calm areas, its closure, its event counts and the neighbor's walk to the station door.
- The save's format, 2 to 3.
- The seed-pinned cases CI found failing, each swept on main (16949f95a) and on the branch over the same candidates, and
  moved to the first candidate that holds it on the branch (case: holds on main → on the branch; old pin → new pin):
  - `test_posters`' second city, the walls' density floors on days 4 and 14, over cities 90214 to 90243: 24 of 30 →
    18 of 30; 90214 → 90215.
  - `test_repeatable_day`'s walk, something sent in within its 200 ticks of day 8, over run seeds 777 and 1 to 30:
    22 of 31 → 15 of 31; run seed 777 → 4.
  - `test_resistance_placement_kinds`' mast task city, the silenced mast still silent the next day, over cities 4244 to
    4273: 26 of 30 → 25 of 30; 4244 → 4245.
  - `test_resistance_reach_narrow`'s city whose nearest live mast to day 11's mark is past the ground drawn round it,
    over cities 1 to 30: 19 of 30 → 19 of 30; 7 → 2.
  - `test_route_bag`'s city, day 11's mast put on her route and out of the world while she is far from it, over cities
    4244 to 4273: 24 of 30 → 20 of 30; 4244 → 4245.
  - `test_burnt_door`'s city, day 8's doors with some touched from a side tile and some on a held street, over cities
    1 to 30: 14 of 30 → 9 of 30; 7 → 6.
  - `test_city_buildings`' cul-de-sac walls north of the power station, over cities 1 to 800: a wall over the yard on 22
    → 33, over the hall on 23 → 30; [26, 24] → [32, 52], the first of each. Its second pinned roof of seed 61400 moves
    from (20, 6), which now carries one piece, to (48, 6), recorded from the city laid round it with four pieces, as
    many as (20, 6) carried on main.
  - `test_events_scheduler`'s choice city, a scar that would cut the clean calm area off, over cities 1 to 40: 14 of 40
    → 11 of 40; 8 → 4.
  - `test_resistance_crossing`, day 9's inspected crossing, over cities 4242 to 4271: 21 of 30 → 20 of 30; the rig's
    `SEED` 4242 → its own `CROSSING_CITY_SEED` 4243.
  - `test_event_manager_units`' units along a kept way, the far row's unit worked out only with the way kept, over
    cities 4242 to 4271: 20 of 30 → 21 of 30; the rig's 4242 → its own `FAR_ROW_CITY_SEED` 4243 for that case alone.
  - `test_route_rules`' city, two vans closing a walked sidewalk among its cases, over cities 4246 to 4275: 17 of 30 →
    17 of 30; 4246 → 4249.
  - `test_route_tree`'s R2 fallback on day 14, over cities 5267 to 5466: it falls back on 22 → 15, the case holding on
    each; 5267 → 5269.
  - `test_scenery_residency`'s second city, the roof phase on fan rotors, over 3265820891 and cities 4244 to 4263: 17 of
    22 → 17 of 22; 3265820891 → 4244.
  - `test_spent_park`'s used courtyard of seed 61028 on day 14, over every calm courtyard of cities 61028 to 61057: every
    one holds on both; block (6, 2), no longer a calm courtyard, → (6, 8), the city's 16-tile courtyard. The catalogue
    case on the same courtyard (`_test_a_row_her_walk_sites_is_not_offered_as_a_park_spoiler`) moves with it, and now holds the
    courtyard to be a counted, unfenced calm area first: on (6, 2) its check asked an empty lot and passed.
- **What the poster floors show:** the first day's route floor in `test_posters` (every route passes at least two
  distinct posters) is the merry-elk build's own guard, and on main it already held on only 24 of the 30 candidate
  cities above. `tests/probes/merry_elk_poster_density.gd` over its eight cities, main → branch, day 4: posters in
  view per route step 1.98 → 2.03, route steps with no poster in view 39.7% → 36.1%, distinct posters a route passes
  20.8 → 20.7, routes passing fewer than three 1.6% → 1.6%; only the single fewest route moves, 2 → 1. Days 5 and 6
  improve (the fewest 2 → 4 and 2 → 3, routes passing fewer than three 1.7% → 0% and 0.8% → 0%). The later days'
  means a route move both ways with the length of the cities' routes (day 9 53.4 → 57.8, day 10 69.6 → 50.5) while
  the share of steps with no poster in view stays within a few points. No floor moves, and `test_posters`' comment
  says the probe's fewest on day 4 is under its route floor.

## The density

No rule and no number moves, so the expectation was the same distributions on different cities. Measured on main
(fecf5cfe2, the same generator as 29675fabf) and on the branch, over the 18 cities and the streams of
`tests/probes/placement_rows.gd`: that probe's placed plans and those on the route (its view 0), summed over the
cities, and `tests/probes/merry_lark_four_measures.gd`'s four measures on the same dawns, averaged a city (main → branch):

| day | placed (rows probe) | on the route (rows probe) | placed a city | on the route a city | inside the stream radius, most / mean | on screen, most / mean |
|---|---|---|---|---|---|---|
| 1 | 1760 → 1790 | 456 → 480 | 97.8 → 99.4 | 25.3 → 26.7 | 17.8 / 9.2 → 17.4 / 9.2 | 4.7 / 1.02 → 4.4 / 1.03 |
| 2 | 1617 → 1686 | 437 → 480 | 89.8 → 93.7 | 24.3 → 26.7 | 17.1 / 8.4 → 16.8 / 8.7 | 4.6 / 0.9 → 4.4 / 0.97 |
| 4 | 1802 → 1895 | 572 → 597 | 100.1 → 105.3 | 31.8 → 33.2 | 17.9 / 9 → 18.8 / 9.9 | 4.6 / 1.04 → 5.1 / 1.14 |
| 9 | 1440 → 1450 | 341 → 316 | 80 → 80.6 | 18.9 → 17.6 | 14.2 / 6.4 → 14.4 / 6.5 | 3.9 / 0.7 → 3.9 / 0.69 |
| 14 | 1676 → 1682 | 253 → 241 | 93.1 → 93.4 | 14.1 → 13.4 | 14.6 / 7.1 → 14.4 / 6.8 | 3.8 / 0.69 → 3.5 / 0.62 |

`tests/probes/placement_cells.gd` reads the same way: the units' room and draws by view move by a few percent either
way, and the moments she is owed are the same on every day (468, 468, 486, 522 and 576).

**A finding, not explained here:** days 9 and 14 move by under 1%, but days 1, 2 and 4 place 2%, 4% and 5% more on the
branch, and on day 2 the rows on the route go from 24.3 to 26.7 a city. The most on screen at once moves by half an
event or less on every day. The cities differ (fewer hard-blocked streets, big buildings and courtyards, two laid
parks), and which of them moves the early days' counts was not measured.

The scene recipes are made from exact pins and lay no tutorial ground: `tools/scene-recipes.sh` passes every recipe on the
branch, and `tools/cost-table.sh --check` finds `docs/COSTS.md` up to date.
