# lilac-raven — No route goes through an alley · 2026-12-22

**The player's words** (inbox #2668 in fluffy-panda): "so going from yellow markings I just had a route that led my into a dead end which later I found out was trying to send me through an alley -- not sure if we should include alleys in regular routes though. I'm a bit undecided on that mostly if you exit an alley there is no obvious next direction to go"; and, told two ways (no alleys on regular routes, or alleys kept and marked), "yeah, let's take the alleys out of the route planning".

**Built.** `CityMap.is_in_a_through_alley()` is the one question: walkable alley ground of an alley from one street to another, not a courtyard's archway. `RouteTree` refuses that ground to every search of a day's tree (branches, trunk, spur, and the nodes that count as arriving at a calm area), and `FinalePlanner` forbids those cells to both chains of the escape. So the yellow runs along streets alone and goes on at every corner. Alleys stay in the city as shortcuts and for the chalk marks, and every check of what can be reached counts them.

**What it replaces.** A branch of the day's tree took an alley where the ground allowed it (the finer route grid, M69), and a street the route left halfway through an alley was marked to its end, since a street is marked whole (PLAYTEST-97). The same was decided for parks (rosy-swan).

**What goes with it.**
- A crossing alley (its two ends in different districts) is a wall on every day the region wall stands. There is no alley door, so the guard who stood alone at an alley's mouth (`checkpoint_post`), its thought and what only it reached are deleted. The player's "one guard in alleys on each end" (PLAYTEST-135) is about the wall's bodies at a walled alley's mouths, which stay. The player did speak about the guard at an alley's door: asked how he charges, they set his behavior, "maybe 0.5s wait before charging after crossing?" (minty-lemur statement 31), and they confirmed that he never holds the neighbor, as he holds no walker: "yeah, same as normal walkers" (fluffy-sparrow). Those words are about a guard the routes' alleys called for; deleting him is listed with the picks below.
- The robber and the mouse were refused an alley of the routes; no route has one, so they may stand in every alley.
- On day 2 a pedestrian street that holds a route's end cell at both ends takes no seal, and the street is rightly open: a seal there would shut the way onto the park.
- The morning neighbor's walk to the station is priced, a carriageway tile as 27 tiles of any other ground (`StationWay.ROAD_COST`). At 24, on run seed 2, day 4, he walks three carriageway tiles although a way without one reaches the door, 76 tiles longer, since the routes change what stands on his way; at 27 the way around is the cheaper one. Over six cities (run seeds 1 to 6) and days 1 to 7, and day 10's walks home: none of the 42 morning walks steps on the carriageway where a way without it reaches the door (8 step on it where none does, 9 without the change), and none of the six walks home steps on it.
- Three recorded scenes named a street a route runs along once the routes moved, and were refused at load. `trailer-choice` stands one block south and `trailer-trucks` three blocks north, each showing what it showed, the trucks' scene with its signal clock set (`signal_time`) so that they drive on green; `task-13-roadblock` has its roadblock on the street above hers, reached up the side street, with its stretch drafted again from the scene's own saved city (`tools/scene-draft.sh` builds its city from the seed, which gives a city of other block sizes than the saved one, with the change or without it).

**Picks, open to the player's overturn.**
- The guard who stood alone at an alley's door is deleted with the door, although the player had set how he behaves (minty-lemur statement 31; fluffy-sparrow): with no route through an alley nothing calls for a door there. The other choice is the alley doors back, for alleys she takes by her own choice. The player has been asked.
- The escape's two chains and the last night's way follow the rule too (the queue entry's proposal): the same yellow and the same complaint.
- The generator's witness (`RouteTree.for_the_run()`) may still go through an alley. It draws nothing she sees, and keeping it out would move every city's hard blockers.

**Rejected.**
- Alleys kept on routes and marked through: the player chose to take them out.
- Dropping the walker hold's corridor test with the alley's guard. A door's hut stands half a tile past the junction box, within the hold's lane tolerance of the crossing street's nearest sidewalk lane, so without the test a walker passing on that street is held at the hut (`test_crowd_closures_a.gd` fails).

**A fire on a pedestrian street.** A day-3 fire is sited on the routes, and a routed sidewalk may be a pedestrian street's (2.6% of the sidewalk tiles under day 3's routes, over 40 cities, run seeds 1 to 40, here as on `main`); the fire engine then comes up its paving, as before the change. The routes of the fire suite's seed move its fire onto one, so the suite's case of where the engine is created, on the carriageway and just out of sight, stands on drawn streets.

**What is recorded anew, against the tree without the change.** In `tests/fixtures/observed_run_log.txt` the morning neighbor's walk to the station is 123 tiles for 121 on day 1 and 136 for 126 on day 2, the day's closed streets and event counts differ with the routes (day 1 lists four alley mice for two, day 2 five for six), and the escape opens 31 streets for 30. The route rig's three walks (day 6 of run seed 46, day 10 of seed 2, day 12 of seed 17) take other ways, since the day's placements follow the routes.

**Not here.** A route that ends in a courtyard partway along a street is another case, settled on trial by breezy-dolphin (the yellow ends at a courtyard's archway).

## Measured

Over 20 cities and 14 days (`tests/probes/lilac_raven_figures.gd`, run on this tree and on the same tree without the change, commit `cca8ed4fa80f0408443b921a2246e1a639e515c9`; cities 4400 and every 31st after it for six, 5150 and every 13th for eight, 71717 and every 91st for six). Before, a route ran through an alley on 215 of the 280 city-days.

| | before | now |
|---|---|---|
| routes a day | 9.98 | 9.96 |
| calm areas with a route a day | 5.92 | 5.92 |
| calm areas with two routes a day | 4.06 | 4.04 |
| length of a route, px, days 1 to 8 | 7407 | 7857 |
| length of a route, px, days 9 to 14 | 7370 | 7046 |
| shortest walk from her door to a calm area on the day's open ground, px | 3216 | 3223 |
| city-days with fewer than two calm areas routed | 0 | 0 |
| city-days with no calm area of two routes | 4 | 3 |
| calm areas that cannot be walked to | 0 | 0 |
| closures a day | 2.86 | 2.86 |
| walled alleys a day, days 9 to 14 | 1.81 | 2.00 |
| alley doors, all days together | 23 | 0 |
| seals a day | 260.1 | 259.9 |
| planning the day (tree, region, closures, seals), mean ms | 876 | 952 |

The planning times are from one machine under a load that differed between the two runs, and say only that the change costs no time worth naming.

**Robbers and mice.** Over 18 cities and 14 days (`tests/probes/placement_rows.gd`, this tree against commit `567520371aca3c322070148c399f27ac865ffef7` without the change, where the table above comes out city-day for city-day as it does against the later one): the alley robber stands 1.37 times a day where it stood 1.29 (days 9 to 14: 2.20 for 2.06), the mouse 4.19 for 3.74 (days 9 to 14: 4.41 for 4.28). Both stay within the day's counts.

Maps of three days before and now, and the three moved scenes before and now: `docs/evidence/lilac-raven-routes-keep-out-of-alleys-2026-12-23/`.
