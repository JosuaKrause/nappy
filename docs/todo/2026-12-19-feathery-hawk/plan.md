# Parks with hedges and two ways in (feathery-hawk): the merged plan

Merged from `design.md` (the Fable planner) and `plan-opus.md` (the Opus planner) after `critique-fable.md` and `critique-opus.md`, against main at 20e8d7ee2. The Fable planner merged it and the Opus planner signed it with five changes (`sign-opus.md`), which are put in below. The files named here, `fable/`, `opus/` and `merged/` with the probes and what they printed, the two plans, the two critiques, the merged plan as it stood before the five changes and the Opus planner's signature, are in `docs/evidence/feathery-hawk-hedged-parks-plans-2026-12-19/`; `merged/` holds the two runs made for this plan (h4 and h5). Nothing here is built.

Words made up for this text, none of them in the repository:

- **hedged park**: a park whose lot has a hedge round it that nobody walks through.
- **gap**, or **way in**: an opening in that hedge. Its **threshold** is the sidewalk straight in front of it.
- **front corner**: the corner of a hedged park where its two sides with a gap meet. **Back corner**: the opposite one, where two closed sides meet.
- **stretch**: the piece of sidewalk beside the hedge from a corner to a threshold.
- **route**: the way a day guarantees her from her door to a calm area (a park, a wood, a quiet square or a courtyard, where the baby falls asleep). **Roadblock**: a solid thing the day stands in a street her routes do not use (the code's seal).

## 1. What is built

- **Which parks.** Every park of one block, except day 1's (the park the first led walk ends at) and the park with the swing that the police tape shut on day 12 (inbox #666 in azure-puffin). Day 2's park has one. No wood, no park of several blocks, no quiet square, no courtyard, and no upper limit. Over 200 cities that is 260 hedged parks: none in 26 cities, one in 107, two in 50, three or more in 17; day 2's park is one of them in 150 (`fable/zz_hedged_kinds.out.txt`).
- **The hedge.** One tile thick, on the outer ring of the lot, from day 1 to the end of the run, whatever the block becomes later. It stops her, everybody on foot, and the line a man notices her and lunges along. It stops neither sight nor noise. A park without a hedge that blocks is drawn with no hedge at all, so that a hedge always means the same thing.
- **The ways in.** Two gaps, each one route cell wide (two tiles today), in the middle of two sides that meet at a corner. Which of the four corners is the front corner is rolled from the city's seed and the block, by a hash that leaves the generator's own draws alone, as the swing's park is picked. Day 2's park is the one exception (section 2, point 4). The park's paths run only from the gaps to the middle.
- **Where a route ends.** A route to a hedged park comes to a corner of a side with a gap and goes on along the stretch to the threshold. The tint on the curb goes with it. No roadblock stands on the stretch or on either threshold.
- **What stands inside** (the dangers of a park she has used this act, the park's own people, the trees) stands on the ground inside the hedge, never in a gap or on the cell behind it, and nothing that can end her day reaches into both gaps of one park.
- **Her thought.** Beside a closed side of a hedged park the day's routes go to, the cloud shows the gateposts and the slim blue arrow along the sidewalk toward the nearer way in; the words say that she cannot get through the hedge and that the way in is around the corner (inbox #2393 in jolly-otter asks the arrow of every thought that names a way). It is up only when the sidewalk the arrow points along is open today, round its corner and as far as the gap. Where the nearer way is shut and the other is open, the arrow points to the other; where both are shut there is no thought, and the hints about a shut street do their work.
- **First, and by itself:** the entry rosy-swan (no route goes through a park).

**Why it is a decision for her.** A street closed or blocked beside an open park does nothing, since she steps round it over the grass (PLAYTEST-20 1); beside a hedge it holds. And something standing at one way in sends her to the other, by another street, for a price she can weigh (point 1). Neither planner measured a choice she sees; that is judged in play.

## 2. The six open points

**1. The two sides always meet. Nothing is rolled between meeting and facing.**

Measured on blocks of 10 over 10 cities, 13 hedged parks and 167 days of a hedged park (`opus/h3_block10.out.txt`, `merged/h4_block10.out.txt`; h4 prints h3's figures for meeting sides again, to the digit). One gap is held with everything within three tiles of it; she turns back 8 tiles short and walks to the other by the day's streets.

| Gaps in the middle of | the walk to the other gap, in tiles: middle value, 9 in 10 under, longest | corners of the block with no way in within 40 tiles |
|---|---|---|
| **two sides that meet** | **14, 25, 30** | 20 of 668; 19 of them among the 167 back corners |
| facing sides, rolled | 25, 55, 125 | not counted |
| the north and south sides | 25, 59, 125 | 4 of 668 |
| the east and west sides | 19, 47, 131 | 3 of 668 |

- **The reason.** The way round to the other gap is what the hedge is for. Between two sides that meet it is about 5 seconds and never over 11; between facing sides the day's roadblocks can make it 40 seconds. Rolling would hand half the parks the costly kind and give her two shapes to learn.
- **One rule she can learn:** the two ways in are on the two sides of one corner. From either closed side the nearer way in is then round exactly one corner, so on a day with nothing in the way the thought's arrow has one true answer.
- **Every hedged park has one gap on its north or south side**, since two sides that meet are one of each kind. That side runs across the screen, so its gap is in view from both of its corners; and every such park has a path that runs north and south, where the bench of the entry dappled-gecko (a bench along a path that runs north and south) stands.
- **The price, said plainly.** The back corner shows two closed sides and no gap, and on 19 of 167 park days the day's roadblocks leave no way in within 40 tiles of it (17 tiles on empty streets). No route ends there and the tint never leads there; the thought is for that place, on the days a way round is open. All hedged parks are one kind, turned four ways.

**2. No `is_hedged()`.** A way in is read off the ground: a run of the area's edge tiles she can step onto from outside. That is how the fence already finds where to stand (`ParkClosure._entrance_runs()` asks `map.is_walkable(tile) and map.is_walkable(tile + out)`). So an open park answers with one way in, its whole edge; a courtyard with its archway; a hedged park with two gaps; and the object cannot say which kind it is, because it never knew. The reason is the rule that a caller never reads an object's settings to work out an answer the object can give (**designing-classes**), and three unlike answers behind one question are its sign of a sound interface. The price: no reader does arithmetic on ways in. "Less each gap and the cell behind it" applied by a reader would strip two rings off every open park, so the edge hands out the finished answers (section 3).

**3. The fence at the gaps is a test and no step.** `ParkClosure` fences where she can stand on both sides of the edge, and `CityMap.is_walkable()` knows the posts record, so on a hedged park the fence is two short runs across the gaps with no change. Step 3 holds that in a test. Step 2 moves the fence's reading of the edge behind `ways_in()`, with the same runs coming out, so that one fact is derived once.

**4. Day 2's line: measured, and one condition follows.** Over 100 cities each (`merged/h5_block10.out.txt`, `merged/h5_block8.out.txt`), day 2's park is hedged by the rule in 70 at blocks of 10 and 71 at blocks of 8, and in every one the line ends on the park's north or south side, since the street the walk ends in runs across the screen.

| The side the line ends on | from the line's end onto the gap, tiles at 10 (at 8) | how often, if the front corner is only rolled, of 70 at 10 |
|---|---|---|
| has a gap | 4 (3) | 38 |
| has none, the other side at that corner has | 7 (6), round the corner | 17 |
| neither: the back corner | 15 (12) | 15 |

**The condition:** at day 2's park, one of the two sides with a gap is the side its line ends on; the seed rolls between the two front corners that allow it. The line then runs straight on along the hedge, 4 steps from where it ends today onto the gap, and that gap is in view from the corner where the hedge begins. The side is read from the walk the generator has laid (`TutorialGround.Walk.park_street_key()` and its last junction), which does not depend on the hedge.

**5. Middle gaps on the north and south sides at blocks of 10: run** (`merged/h4_north_south.gd`, the table of point 1). They cost what facing sides cost: 25 tiles at the middle and 125 at most, and 4 of 334 held gaps leave no way to the other. What they have is no back corner (4 of 668 corners without a way in, against 20). The way round weighs more, and the thought covers the back corner, so point 1 stands.

**6. A chase, and the dangers inside a used hedged park: where each is first measured.**

- **A chase: step 3.** It is the first step in which the hedge is on the posts record, which is all a pursuer's search (`Navigator`, `ChaseWay`) and his line (`WorldMap.clear_line()`) read, and in which a probe can switch the hedges on in generated cities. Its probe runs every row that pursues on foot at a hedged park, with her inside and him at a gap, and with her inside and him on the sidewalk behind the hedge, and prints: whether he reaches her by a gap or is held at the hedge for good (no pursuer gives up on a walker, olive-hedgehog #598), whether she gets out by the other gap at her walking pace, and whether the pursuit contract (`Tuning.validate_pursuit()`) holds there.
- **The dangers inside: step 5.** It is the first step in which the dawn places them on the ground inside the hedge. Its probe, over generated cities with the hedges switched on, prints for every used hedged park: how many dangers stand in it against an open park of the same lawn, whether it is still shut by them (PLAYTEST-140 8), whether a body stands in a gap or behind one, and whether anything that ends her day reaches both gaps.

## 3. One object owns the ways in

`CalmEdge` (`src/routes/calm_edge.gd`), one for each calm area, made once by the map and handed to whoever asks. Since it is made once, it reads only what never changes in a run: the area's rect and the city as built (`CityMap.is_walkable()`), never whether a tile is calm that day. Its four sides are every tile of the rect's edge, hedge or not. Each way in gives its gap tiles by side, so that the fence gets the same runs in the same order as today. What it answers today stays (`cells()`, `streets()`, `junctions()`, `touches()`: all four sides, hedge or not, so a hedged park's four streets stay off every other route). It gains four questions; their names are settled when built (`RouteSource.ends()` already means something else).

| The question | An open park answers | A hedged park answers |
|---|---|---|
| its ways in, each with its gap tiles and its threshold | one: the whole edge | two |
| where a route coming to a junction ends, and the cells walked to it (in place of `end_cells_at()`) | today's end cell, nothing walked | the threshold on that side and the stretch; nothing at the back corner |
| the ground the day may stand a thing on | the lot, as today | the ground inside the hedge, less each gap and the cell behind it |
| the sidewalk no roadblock may take | nothing beyond the route's end, as today | both thresholds |

| Reader | Asks afterwards |
|---|---|
| the route tree (`RouteTree`) and the tutorial route (`TutorialRoute`) with its drawn line | where a route ends; the search itself does not change |
| the planner of roadblocks (`SealPlanner`, through `RouteSource.end_tiles()`) and the rule that keeps her line open at a route's end (`RouteLineRule`) | the route's end with its stretch, and the sidewalk no roadblock may take |
| the fence (`ParkClosure`), and day 12's tape through it (`ParkCordon`, whose park is never hedged) | the ways in |
| the dangers of a used park (`CalmAreas`, `DawnSpoilers`), the squirrels (`DawnAmbient`), the masts (`MastSites`), the park's people (`ParkPeople`), its trees (`City`) | the ground a thing may stand on |
| her thought's watcher | the ways in, for the nearer one |
| the planner of closed streets (`ClosurePlanner`), whoever chases her, the red arrow, the escape's planner (`FinalePlanner`), noise and sight (`WorldMap.wall_between()`) | nothing new: the first four read the posts record already, the last leaves it out on purpose |

**Where the hedge is kept.** `BlockLayout` stores the two sides, as it stores a statue's footing; `CityMap.index_posts()` lays the ring on the posts record (`Mover.POSTS`) from it; the body she bumps into and the drawing are made from the same tiles. The tile under the hedge stays park ground.

## 4. The steps

One mechanism a pull request. Steps 2 to 5 are built on today's city (blocks of 8) and tested on a test city with one hedged park and by probes that switch the hedges on; no generated city in the game has a hedge before step 8.

| | Step | Files | Proof | Waits for |
|---|---|---|---|---|
| 0 | **The picture** (section 7), no game code | an evidence folder, a copy of `park()` from `docs/evidence/sandy-penguin-the-corner-at-peoples-scale-2026-12-14/corner.py` | the sheet, in its pull request | nothing |
| 1 | **No route goes through a park** (rosy-swan) | `src/routes/route_tree.gd`, `closure_planner.gd`, `docs/CITY.md`, tests | its entry's count is zero. The last-resort search it removes ran 0 times in 24 cities at blocks of 8 and 16 at 10 (h1, h2), so no city needs the generator changed | nothing |
| 2 | **The edge of a calm area says its ways in and where a route ends.** Nothing changes in play | `src/routes/calm_edge.gd`, `route_tree.gd`, `tutorial_route.gd`, `park_closure.gd`, `src/city/city_map.gd`, `docs/CITY.md` | `tests/probes/route_ends_at_park.gd`, `route_fingerprint.gd`, `placement_fingerprint.gd` and `cordon_placement_fingerprint.gd` print the same before and after; the edge of a park is the same on a day it is open and on a day it is requisitioned; a unit test hands the edge three hand-drawn maps: an open park, an archway, a ring with two gaps | the player's answer |
| 3 | **The hedge stands**: the rule that says which parks and which corner (one setting, off: an argument of `CityGenerator.generate()` whose default is the number in `Tuning`, so a probe hands in "on" and the game does not). The hedge is laid when the swing's park is chosen and before the hard blockers, and the posts are recorded again, so that dead ends, big buildings and `_validate()` all judge the city with its hedges, the layout, the posts record, the body, a plain placeholder picture, and a line in the run log naming each hedged park and its two sides | `src/city/block_layout.gd`, `city_generator.gd`, `city_map.gd`, `city.gd`, `src/autoload/tuning.gd`, `src/telemetry/`, the route rig under `src/dev/`, `docs/CITY.md`, the city skill | tests: no step through it, no lunge and no noticing across it, sight and noise pass, a captured city keeps it (`CityMap.capture()`), the walkable tiles are the same at every stage of the block's arc (`tests/test_blocks.gd`), the fence of a hedged park is two runs across its gaps; every generated city's fingerprint unchanged with the setting off; **the chase probe of point 6** | 1, 2 |
| 4 | **A route to a hedged park ends at a way in**, the tint goes with it, and roadblocks keep off the stretch and both thresholds | `src/routes/route_tree.gd`, `calm_edge.gd`, `tutorial_route.gd`, `route_source.gd`, `seal_planner.gd`, `src/events/model/street_rules/route_line_rule.gd` | a kept probe with the hedges switched on, at 8 and at 10, prints: no day of a hedged park lost, two calm areas on every day, both ways in leading home with the lawn shut on every park day (165 of 167 under the probes' own rule, which keeps only the walked stretch clear). On a day when no route of its own comes to one of the two gaps, the tree grows a spur to it, as it does to the power station's door, with the other gap's stretch and threshold taken out of the search. The region wall, the closures, the roadblocks and the day's other bodies then keep off it by the rules they have. Where no such way exists the day stands with one kept way in, nothing that can end her day may reach that one, and the probe prints how often, day 2's line ending at a gap, the table of point 1 again, the walk from her door and the escape's two chains | 3 |
| 5 | **What stands in a hedged park stands inside the hedge** and off the gaps | `src/events/model/calm_areas.gd`, `mast_sites.gd`, `dawn_phases/dawn_spoilers.gd`, `dawn_phases/dawn_ambient.gd`, `src/city/park_people.gd`, `city.gd` | the placement fingerprints unchanged for open parks; **the probe of point 6 for used hedged parks** | 3 |
| 6 | **The hedge, the gateposts and the paths drawn**, and the hedges taken off the open parks' picture | the park's family under `art/illustrated/`, with the bigger city's street furniture (step R1 of the entry sandy-penguin, the city drawn and modelled at people's scale) | its pictures, in the pull request, at a phone's size | the bigger city's art |
| 7 | **Her thought at a closed side** | a watcher under `src/player/hints/`, `src/ui/texts.gd`, `docs/EVENTS.md` ("What each thought teaches") | the watcher's tests with a hand-made edge: up at a closed side, never where a gap is in view, the arrow one true screen direction, never along a sidewalk a roadblock shuts, at most once a day | 4; 6, since the cloud holds the gateposts as the street draws them; the entry feathery-sparrow (his thought gives a player who follows the line time to act), where the arrow as a thought's way is built |
| 8 | **Switched on**: the one setting | `src/autoload/tuning.gd`, `docs/CITY.md`, the saved scenes, `src/autoload/game_save.gd` (the format, since the seeds' cities change) | every probe of steps 3 to 5 run again on the bigger city's lattice, before it merges | 4 to 7, and the bigger city's switch (pull request G of sandy-penguin) |

**Why step 8 waits for the bigger city.** The hedge takes the outer ring of the lot. A block of 10 tiles keeps 8 by 8 inside, which is a whole park of today, so every number tuned on today's parks holds. A block of 8 keeps 6 by 6, and today's parks have no paths for a gap to lead to.

**Why rosy-swan is first.** The route tree plans on ground with the posts left open (`Mover.ground()`), so it sees no hedge and must never plan across a lawn. It is also its own entry and waits for nobody's answer.

## 5. What is measured, and what is not

**Measured** (blocks of 8 unless said; the hedge laid by hand on the posts record, the tree grown again to the gaps by the probes' own `HedgedTree`). The Fable probes, h3, h4 and h5 take their parks by the rule of section 1; h1 and h2 by the Opus plan's first rule, the parks and woods of one block that no led walk uses.

- **Under today's rules a hedge with middle gaps does not work**: with routes ending at a corner and roadblocks in the park's own streets, her door loses the park on 170 of 607 park days; with the stretch kept clear, on none (`fable/zz_hedged_route.out.txt`).
- **With the route led to the gap**, gaps in two sides that meet (`opus/h1_block8.out.txt`): no hedged park loses its route (0 of 299); the unused calm places in reach are 6.5 a day with and without; no day falls under two because of a hedge; her walk from her door onto the lawn is 86.4 tiles against 80.8; the day stands 61,335 roadblock bodies against 62,300.
- **At blocks of 10**, two sides that meet (h3, h4): two routes, each to its own gap, on 156 of 167 park days; from a corner of a side with a gap it is 6 tiles onto the lawn, from the back corner 17; point 1's table; point 4's table.
- **Which parks**: section 1.

**Not measured**, with the step that measures it:

- A chase into a hedged park: step 3. The dangers inside a used one: step 5 (point 6).
- The built rule itself. The probes keep only the walked stretch clear; both thresholds kept clear and the second way in never cut off are step 4's.
- Her walk from her door and the escape's two chains with middle gaps at blocks of 10: step 4. (h1 and h2 ran only corner gaps there; with those, all 48 chains at 8 and 32 at 10 stay whole.)
- The bigger city's own lattice: step 8. "10" in every probe is blocks of 10 on today's generator with square tiles of 32 px, sidewalks of two tiles and a road of three tiles on a street running up the screen.
- Whether she ever picks a hedged park over an open one, and how the way round feels: play. With corner gaps a hedged park is the nearest unused calm place on 28 of 168 days at 10 (h1).
- Whether a hedge reads as a wall on a phone: the picture, then step 6.

## 6. Sizes follow the lattice

The player's newer words allow a tile that is 32 px wide and 24 deep, with sidewalks of 80 and 72 px and roads of 128 and 96 (inbox #2425 and #2427 in speckled-marmot; the depth of the sidewalk on a street running across is still open, and how many tiles each is belongs to the entry curly-marmot). So every size here is a count of the lattice's tiles and cells, asked of `StreetLattice` and `CityMap.route_cells()`, never a number of pixels:

- **The hedge is one tile thick.** On square tiles that is 32 px on every side. On tiles 32 by 24 it is 32 px on the east and west sides and 24 px on the north and south sides.
- **A gap is the tiles of the lot's edge that the middle route cell of that side's sidewalk touches.** Today a cell is two tiles and the gap 64 px; she needs 28. On tiles 32 by 24 a gap of two tiles is 64 px in a north or south side and 48 px in an east or west side. Where a cell along a block's side is no longer two tiles, the gap is still a whole cell and never under two tiles.
- **On a side of 10 tiles the middle is one cell** (tiles 4 and 5). On a side of 8 it falls between two cells, and the gap is the cell next to the middle on the front corner's side.
- **The lawn inside is the block less two tiles each way.**
- **Numbers that assume square tiles of 32 px:** every walk counted in tiles (a step up the screen counts as a step across), every time in seconds (tiles times 32 px at her walking pace, `Tuning.WALK_SPEED`, 92 px a second), "a screen shows 20 by 11 tiles", and so what is in view from a corner. On tiles 24 deep a screen shows 15 rows, and the gap of an east or west side, 5 tiles up from its corner, comes into view from that corner.

## 7. What stays the player's

**One question, with one picture.** It blocks steps 2 to 8 and neither rosy-swan nor the picture. It is asked, and not built on a pick, because the pick makes an exception to a rule of theirs (inbox #1950 in lilac-koala). Searched in the playtests and the records: hedge, gate, entrance, way in, fence, park, calm, cut through.

### hedged-parks

- **Question:** which of the three, A, B or C below, should the parks be? (blocks everything about the hedges; the rule that no route goes through a park is built anyway)
- **Context:**
  - **Your words:** "are the hedges blocking? That might give a twist to some parks because you can only enter in a few places." (inbox #2388 in jolly-otter). Today there is no hedge in the game, and she walks into a park from any side.
  - **What it gives:** when something stands at one way in, she walks round to the other. She also has to find a way in. The calm places she can reach in a day stay as many as they are (counted over generated cities).
  - **A, the middle of two sides that meet.** The paths come in from the sides, as in the picture of the four blocks, and one runs north and south for the bench you asked for. The way round is about 5 seconds, 11 at most. Cost: your rule "a street adjacent to a park is not on a route" (inbox #1950 in lilac-koala) gets an exception. You made it because including that street made "a weird day 1 tutorial where the camera moves away at first and then alongside the park". Day 1's park is not hedged, but day 2's line runs 4 tiles beside the hedge to the way in, which is the walk you would judge. That this is fine beside a hedge is my reading.
  - **B, two opposite corners.** Your rule stands as it is. Cost: one path from corner to corner and no bench along a north-south path; the way round is about 10 seconds, and at worst 50.
  - **C, no hedge that blocks.** Parks stay open all round, as today, and are drawn without a hedge.
  - **Changing it later:** from A or B to C is one setting. Between A and B the parks' ways in and paths are made again.
- **My pick:** A.
- **You:**
- **Me:**

**Exactly what the picture shows.** One sheet of five panels: A and B side by side, twice, and one panel under both, rendered from a copy of the script of the picture of the four blocks (`corner.py`, whose `park()` models the park of 10 tiles with its lawns, low hedges, a path in from each side and the round bed), on the ground and the tile the street pictures use when it is made. Every panel is at the game's own size.

| | A: the middle of two sides that meet | B: two opposite corners |
|---|---|---|
| **1, 2: the whole block** with its four sidewalks | a hedge one tile thick, darker than the lawn, with a lit top and a shadow; a gap of two tiles in the middle of the north and of the east side; a stone gatepost at each end of the hedge at a gap; a gravel path from each gap to the round bed | the same hedge, open at the north-west and south-east corners (the corner tile and the next along each side), with the same gateposts; one gravel path from corner to corner through the bed |
| **3, 4: where her route arrives**, one screen, with her, the pram and the tint on the curb | at the north-west corner; the tint runs on along the hedge to the north gap, 4 tiles ahead and in view | at the crossing of the north-west corner; the tint ends there, the open corner in front of her |
| **5: the worst place in either**, one screen | she stands at a closed corner: hedge both ways, no gap in view. In A one corner of the four is like this, in B two are | (the same panel) |

It does not show the thought (it is not built), a chase, or anything standing in the park. It costs a change to the copy of `park()` (a solid band where the row of bushes is, the gaps, the gateposts, the paths), five renders and the sheet, in one pull request with the sheet in its description and no game code.

**Told, not asked** (the planners' picks, built and open to the player's overturn, inbox #1831 in dotted-raven): every park of one block but day 1's and the swing's, day 2's included, and so 26 cities of 200 with none; no woods; the two sides always meet; the hedge stands from day 1 and stops noise and sight no more than a fence would (the reading of inbox #2389 in jolly-otter, that a world keeps working the way she learned it and a noise's shape is free); a man on the sidewalk does not notice her across a hedge though she is seen over it, since his line is the one a row of posts cuts; an open park is drawn with no hedge; the thought and its words.

**Judged by the player in play** (the entry's own test): that choosing the side to come from is a decision, and that a hedge reads as something she cannot push through.

## 8. Set aside, and added

**Set aside**, with the plan it came from: gaps at corners (Opus; now option B); facing sides and the roll between kinds (Fable; point 1); gaps always north and south (Fable's critique; point 5); woods, and at most two a city (Opus; the player said parks, and day 2's park reaches more cities than woods do); a second object `WaysIn` beside `CalmEdge` (Opus) and `is_hedged()` (Fable; point 2); a step for the fence (Fable; point 3); a hedge 20 px deep (Opus; the planners took the whole tile for blocked and she could stand on the rest); no hint at all (Opus); three questions to the player (Fable). The ideas both plans weighed and dropped earlier are in their own sections 8.

**Added by the merger, in neither plan**, for the other planner to check: the gap sides of day 2's park follow its line (point 4); the fence reads the edge's ways in from step 2 (point 3); the rule that says which parks is built in step 3 behind a setting that is off, so that the probes of steps 3 to 5 run on generated cities; a spur to the gap no route comes to (step 4; the Opus planner's, in place of a refused roadblock); the thought waits for the hedge's picture (step 7).

## 9. Not settled here

- **Whether the back corner's dead ends are worth the cheaper way round** (19 of 167 park days at blocks of 10). The plan takes them; play decides.
- **A chase and the dangers inside** are named to steps 3 and 5 and measured by nobody yet. If step 3's probe shows a pursuer held at the hedge for good, or two pursuers holding both gaps, that is a fork for its builder to bring back, before step 4.
- **The thought's words.** The line must name no place she could not know (inbox #2152 in speckled-pelican), and no line of hers names a direction today (**cues**). "Around the corner" is true at every closed side under point 1; whether it stands is written with the thought's case in `docs/EVENTS.md` at step 7.
- **The bigger city's lattice** (section 6): every count of tiles is from square tiles and is run again at step 8.
