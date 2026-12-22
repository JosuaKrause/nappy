# Parks with hedges, park by park, and one long park in every city (feathery-hawk): the amended plan

**The sizes in this plan do not stand:** the player wants no calm zone of one block and a city as large as that takes (inbox #2473 in lilac-hedgehog), which the entry tiny-finch plans. It replaces section 5, step L, section 10's pick and which kind of hedge a park gets by its size. The hedge, its ways in, the route's rule, what stands inside and her thought at a closed side stand, and steps 1, 2 and 4 depend on no size.

The plan for the entry feathery-hawk (parks with a hedge that lets her in at few places) with the player's answer in it (inbox #2442 in plush-yak): a park has a hedge with two ways in, a hedge with four, or no hedge; where she enters through a hedge, the street beside the way in is on her route; and the two questions that came with the answer, whether parks should be larger and whether the city then needs more blocks.

**Who wrote it, and who has read it.** The Fable planner wrote this plan after the Opus planner had signed the plan it amends (the plan of two planners, merged by the Fable planner and signed by the Opus planner with five changes: `merged-plan.md` and `sign-opus.md` in the evidence folder). **The Opus planner has not read this one.** The review of the pull request that files it is its second pair of eyes.

The probes made for it and what they printed are in `amend/` of `docs/evidence/feathery-hawk-hedged-parks-plans-2026-12-19/`, the earlier ones in `fable/`, `opus/` and `merged/` there; every `amend/`, `fable/`, `opus/` and `merged/` below is a folder of it. The pictures of a hedged park exist (pull request #2438; `docs/evidence/feathery-hawk-the-hedges-picture-2026-12-19/`). Nothing else here is built.

Words made up for this text, none of them in the repository:

- **hedged park**: a park whose lot has a hedge round it that nobody walks through. An **open park** has none.
- **gap**, or **way in**: an opening in that hedge. Its **threshold** is the sidewalk straight in front of it.
- **side street**: the street beside a park that a route walks along from the corner it arrives at to a threshold.
- **small park**: a park of one block. **Large park**: a park of two blocks or of four (the code's calm zone, which takes the streets between its blocks). **Long park**: a large park of two blocks with the one street between them gone, the kind this plan adds to every city.
- **front corner** of a park with two ways in: the corner where its two sides with a gap meet. **Back corner**: the opposite one.
- **route**: the way a day guarantees her from her door to a calm area (a park, a wood, a quiet square or a courtyard, where the baby falls asleep). **Roadblock**: a solid thing the day stands in a street her routes do not use (the code's seal).

Every count of tiles is from blocks of 10 tiles on today's generator with square tiles of 32 px (section 9). The seconds are at a walk of 92 px a second, 3 tiles to the second; at her 124 each is three quarters of it.

## 1. What is built: three kinds of park

| Kind | Which parks | Ways in | What it does to where she walks |
|---|---|---|---|
| **open** | day 1's park (where the first led walk ends) and the park with the swing that the police tape shut on day 12 (inbox #666 in azure-puffin) | the whole edge, as today | nothing new: a street closed or blocked beside it does not hold her, since she steps round it over the grass (PLAYTEST-20 1) |
| **hedge, two ways in** | every other small park; day 2's park is one | the middle of two sides that meet at a corner | the whole twist: a closed side holds, the side she comes from decides how far she walks (6 tiles from three of its corners onto the lawn, 17 from the back corner), and something standing at one way in sends her 14 tiles round to the other |
| **hedge, four ways in** | every other large park | the middle of every side; on a long side that is where the street that ends against the park meets it | the park's length counts: something standing at one way in sends her 17 tiles round a park of two blocks and 34 round one of four; a route that comes down the street ending at a long side steps straight in |

- **How often**, with the long park of section 5 and the pick of the swing's park below, over 60 cities (`amend/a5_kinds_census.out.txt`, the option `p1`): a city has 1.4 open parks, 1.2 with two ways in and 1.2 with four. All three kinds stand in 53 cities of 60; 3 have no park with two ways in and 4 none with four. Day 2's park has a hedge with two ways in in 52 of 60, so most runs learn the hedge on day 2 with a line to follow.
- **Why two on a small park and four on a large one.** Two ways in on a large park cost too much before any roadblock stands: from its worst corner onto the lawn it is 26 tiles round a park of two blocks and 41 round one of four, on empty streets (`amend/a1_census.out.txt`). Four ways in on a small park cost nothing: the way round to the next is 8 tiles, under 3 seconds, and no corner is closed. So a hedge with four ways in round a small park changes no decision beside an open park; it would earn its place by the picture alone, and it is not built. The rule is one function that answers by park, so giving one small park four is a line (section 11).
- **One family of openings: the middle of a side.** Openings at two opposite corners (B in the pictures of #2438) are not built: the way round between them is 28 tiles on a middling day and up to 150, the park has one path from corner to corner with no bench along it, and a second shape would be a second thing to learn. What B has and A lacks is said in section 3, point 1.
- **The hedge.** One tile thick, on the outer ring of the lot, from day 1 to the end of the run, whatever the block becomes later. It stops her, everybody on foot, and the line a man notices her and lunges along. It stops neither sight nor noise. An open park is drawn with no hedge at all, so that a hedge always means the same thing.
- **The gaps.** In a north or south side a gap is one route cell, two tiles. In an east or west side it is three tiles, the middle cell and the tile south of it, since the hedge south of such an opening stands up before it and hides a quarter of it (#2438; it is the pick of row M4 in the plan of the entry sandy-penguin, the city drawn and modelled at people's scale). Which corner of a small park is the front corner is rolled from the city's seed and the block, by a hash that leaves the generator's own draws alone. Day 2's park is the one exception (section 3, point 4). The park's paths run from the gaps to the middle.
- **Where a route ends**: section 2.
- **The pick of the swing's park spares the kinds.** Today the park with the swing is drawn by the seed's hash from the parks the city's arc requisitions anyway (`CityGenerator._plan_the_swing_park()`). The draw stays, and among its candidates those come first whose turning open leaves the city a park with two ways in and one with four. With it all three kinds stand in 53 cities of 60, against 40 with today's draw; the swing's park is then day 1's park in 33 of 60, against 20. It is part of the hedges' setting (step 3), since it moves which park the police shut.
- **What stands inside** (the dangers of a park she has used this act, the park's own people, the trees) stands on the ground inside the hedge, never in a gap or on the cell behind it, and nothing that can end her day reaches into every way in a route comes to.
- **Her thought.** Beside a side of a hedged park the day's routes go to, where no gap is in view, the cloud shows the gateposts and the slim blue arrow along the sidewalk toward the nearer way in; the words say that she cannot get through the hedge and where the way in is (inbox #2393 in jolly-otter asks the arrow of every thought that names a way). It is up only when the sidewalk the arrow points along is open today, as far as the gap. Where the nearer way is shut and another is open, the arrow points to that one; where none is open there is no thought, and the hints about a shut street do their work. On a long side of a large park the gap is 13 tiles from the corner and out of view, so the thought serves there as at a small park's back corner.
- **In the game already:** no route goes through a park (`tools/decisions.sh rosy-swan`).

**Why it is a decision for her.** Beside a hedge a closed street holds. Something standing at one way in sends her to another, by another street, for a price she can weigh. And a large park she can cross only from gap to gap. No probe measures a choice she sees; that is judged in play.

## 2. The route's rule

**A route to a calm area ends on the sidewalk at one of its ways in: where it can step in at the junction it arrives at, no street beside the area is on it, and where it has to walk beside the area to the way in, that side street is a street of the route like any other, and the only street beside the area that is.**

That is the player's rule with the player's exception: a street beside a park is not on a route and a route stops where it touches the park (inbox #1950 in lilac-koala), but "the parks with an entrance need the side street be part of the route (only parks that can be entered from elsewhere don't need the street)" (inbox #2442 in plush-yak). **Read as:** "entered from elsewhere" is a park she can step into from the junction the route arrives at, an open park or a way in in that junction. The words do not say it; it is the entry's own "Read as".

| The area | Where its route ends | Streets beside it on the route |
|---|---|---|
| an open park, a wood, a quiet square | the first cell of its edge the route reaches, at a corner, as today | none |
| a courtyard | at its archway, in the street the archway opens on, as today | that street, as today |
| a hedged park, the route arriving at a corner of a side with a gap | the threshold, 4 tiles along the hedge on a small park's side or a large park's short side, 13 on a long side | the one it walks |
| a large hedged park, the route coming down the street that ends against a long side | the threshold, in that junction | none |

**What a test holds**, for every day's tree and every area with a branch (step 4):

1. the last cell of each of its routes is a threshold of the area (asked of `CalmEdge`, section 4);
2. a street beside the area is on the tree (`RouteTree.is_on_the_tree()`, the streets nothing may close or block) exactly when one of the area's own routes walks along it to its threshold, or when it is the street the power station's door stands on, or one its way falls back on, on the last night (below);
3. no route to another area holds a cell of the area's ground or of a street beside it (rosy-swan's count, zero);
4. for an area whose whole edge is a way in, no street beside it is on the tree: `tests/probes/route_ends_at_park.gd` prints the same before and after; the last night's way to the power station's door is the exception here as in 2.

**The way to the power station's door** may walk the street its door stands on though that street is beside a park (about one city in ten), and, where no other way is left but the main road, another street beside a park; the main road is its last try (`tools/decisions.sh rosy-swan`). The trunk, which joins her doorstep to the tree, falls back in the same order. Neither ever takes a park's ground. So 2 and 4 are asked of the tree less those two ways.

**What follows from the side street being a street of the route**, with no rule of its own:

- No closed street, no roadblock and no dead end of the generator stands on it, for two reasons. Closed streets and roadblocks are planned for a day against that day's tree and keep off the streets it is on. Dead ends are placed once, when the city is made and before any day's tree exists, and what keeps them off a side street is that `CityGenerator._dead_end_candidates()` skips a street that runs beside calm ground (`_runs_beside_calm()`), which every street beside a park is. A builder of step 4 looks for the first check in the day's planners and for the second in the generator, and adds neither. So "no roadblock on the stretch or on either threshold" is no rule to build, and the edge has no question for it (section 4).
- The tint on the curb marks it, from intersection to intersection as on every street of a route (`RouteSource.marks_the_kerb_at()`). The pictures of #2438 end the tint at the opening; the game does not (section 11).
- The whole street is kept open, so the far corner of that side has a way to the gap as well.

**What it changes of the spur.** A park with two ways in has a route to each. The tree's routes arrive at corners of the park, as today, and the walk along the hedge to a way in is appended to each (section 4); two corners of one side give that side's one way in, so the tree's two routes can end at the same way in, and on some days the tree has one route to the park alone. In both cases the tree grows a second route to the other way in, in the manner of its way to the power station's door (`RouteTree._grow_a_spur_to()`, searching through `_spur_path()`), with three differences:

1. **The search starts at the two corners of the second way in's side**, the corners a route to the park arrives at, and the walk along the hedge to the threshold is appended, as section 4 does for every route. It is appended also where a corner already lies on the tree and the search meets it at once: `_grow_a_spur_to()` adds nothing for a path of one cell, and the side street would stay off the route. It does not start at the way in's own sidewalk: `_spur_path()` may not step onto any street beside an open park, this park's own included, and the opening in the middle of a side is on such a street. The second review of this plan tried it on the code of `main`, 90 starts at the sidewalk in front of a way in of a small park (8 cities, blocks of 10, days 5 and 8): under that rule none found a way.
2. **This park's own side street is let in.** The second way walks along the side of the second way in, a street the sentence above puts on the route; no other park's street is let in, since two calm areas never lie on one street. **It has no fallback:** the way to the station's door takes other parks' streets and then the main road where it finds nothing (`_path_by_the_rules()`), and the second way to a park takes the first of those searches only.
3. **The second way counts as one of the area's routes.** The way to the power station's door is not in `Branch.routes` and the guarantees count only what is; the second way is added to the area's routes, so that it counts as one of the two routes to the area, its side street is on the tree, and the wall, the closed streets, the roadblocks and the day's other bodies keep off it by the rules they have.

Where no such way exists the day stands with one way in, nothing that can end her day may reach that one, and the probe prints how often. **What was measured and what was not:** the 17 of 167 park days that need a second way (`amend/a3_kinds.out.txt`) are the figure of the earlier probes' own `HedgedTree`, which starts its search at the openings and lets it walk the park's own side street; with it the tree's two routes come to two different ways in on 150 of 167 days. The search above starts at corners, where two routes on one side come to one way in, so its count of days that need the second way is likely higher than 17 and is not known. The step that builds it measures its own (step 4). A park with four ways in needs no spur: at least two of its ways in lead home with the lawn shut on all 128 of its park days in the probe, 104 of a park of two blocks and 24 of one of four.

**What it changes of the rule that no route goes through a park** (`tools/decisions.sh rosy-swan`). Nothing: no route goes through a park or along one that is another's, hedge or not, since the edge names all four sides of every park as its streets. With hedges laid and the routes led to the gaps, a route is left with no way but another park on 0 of 140 days (`amend/a3_kinds.out.txt`). The sentence in `docs/CITY.md` that a route to a park ends where it touches the park gets the exception above at step 4, with its citation.

## 3. The points settled before, as they stand

**1. On a small park the two sides always meet. Nothing is rolled between meeting and facing.**

Over 10 cities with the long park, 14 small hedged parks and 167 days of one (`amend/a3_kinds.out.txt`; `opus/h3_block10.out.txt` and `merged/h4_block10.out.txt` on the cities without it): one gap is held with everything within three tiles of it; she turns back 8 tiles short and walks to the nearest other by the day's streets.

| Gaps | the walk to the next gap, in tiles: middle value, 9 in 10 under, longest | corners of the lot with no way in within 40 tiles, the day's streets |
|---|---|---|
| **small park, two sides that meet** | **14, 25, 77** (14, 25, 30 in the earlier cities) | 22 of 668 |
| small park, facing sides, rolled | 25, 55, 125 | not counted |
| small park, the north and south sides | 25, 59, 125 | 4 of 668 |
| small park, four | 8, 19, 104 | 12 of 668 |
| **park of two blocks, four** | **17, 39, 121** | 16 of 416 |
| **park of four blocks, four** | **34, 58, 162** | 15 of 96 |

- **The reason.** The way round to the other gap is what the hedge is for. Between two sides that meet it is about 5 seconds and seldom over 9; between facing sides the day's roadblocks make it 20 seconds on one day in ten.
- **One rule she can learn:** a small park's two ways in are on the two sides of one corner; a large park has one in the middle of each side.
- **Every hedged park has a gap on its north or south side.** That side runs across the screen, so on a small park its gap is in view from both of its corners; and every such park has a path that runs north and south, where the bench of the entry dappled-gecko (a bench along a path that runs north and south) stands.
- **The price, said plainly.** A small park's back corner shows two closed sides and no gap: 17 tiles onto the lawn on empty streets, and on about one park day in eight the day's roadblocks leave no way in within 40 tiles of it. No route ends there and the tint never leads there; the thought is for that place, on the days a way round is open.
- **What B has there.** The game's view leads her by 46 px the way she faces (`Stroller.CAMERA_LOOK_AHEAD`), so with openings at two opposite corners 15 to 30 px of an opening are in sight at each closed corner, and with openings in the middle of two sides nothing is in sight at the back corner. A has one such corner and B none. The way round (28, 82, 150 tiles in B) weighs more, and the thought covers A's corner.

**2. No `is_hedged()`.** A way in is read off the ground: a run of the area's edge tiles she can step onto from outside. That is how the fence already finds where to stand (`ParkClosure._entrance_runs()` asks `map.is_walkable(tile) and map.is_walkable(tile + out)`). So an open park answers with one way in, its whole edge; a courtyard with its archway; a hedged park with two gaps or four; and the object cannot say which kind it is, because it never knew. The reason is the rule that a caller never reads an object's settings to work out an answer the object can give (**designing-classes**), and unlike answers behind one question are its sign of a sound interface. The price: no reader does arithmetic on ways in, so the edge hands out the finished answers (section 4). Which kind a park gets is asked once, of the generator's rule, when the hedge is laid.

**3. The fence at the gaps is a test and no step.** `ParkClosure` fences where she can stand on both sides of the edge, and `CityMap.is_walkable()` knows the posts record, so on a hedged park the fence is short runs across the gaps with no change. Step 3 holds that in a test. Step 2 moves the fence's reading of the edge behind the edge's ways in, with the same runs coming out, so that one fact is derived once.

**4. Day 2's line.** Day 2's park is a small park in 60 of 60 cities (`amend/a5_kinds_census.out.txt`) and has a hedge with two ways in wherever it is not the swing's. Its line ends on the park's north or south side, since the street the walk ends in runs across the screen (`merged/h5_block10.out.txt`, 70 cities).

| The side the line ends on | from the line's end onto the gap, tiles | how often, if the front corner is only rolled, of 70 |
|---|---|---|
| has a gap | 4 | 38 |
| has none, the other side at that corner has | 7, round the corner | 17 |
| neither: the back corner | 15 | 15 |

**The condition:** at day 2's park, one of the two sides with a gap is the side its line ends on; the seed rolls between the two front corners that allow it. The line then runs straight on along the hedge, 4 steps from where it ends today onto the gap, in view from the corner where the hedge begins, and that side street is on the route by the sentence of section 2. The side is read from the walk the generator has laid (`TutorialGround.Walk.park_street_key()` and its last junction), which does not depend on the hedge. So day 2 teaches the hedge by leading her through a gap.

**5. Gaps only on the north and south sides of a small park** cost what facing sides cost (the table of point 1), so point 1 stands.

**6. A chase, and the dangers inside a used hedged park: where each is first measured.**

- **A chase: step 3.** It is the first step in which the hedge is on the posts record, which is all a pursuer's search (`Navigator`, `ChaseWay`) and his line (`WorldMap.clear_line()`) read, and in which a probe can switch the hedges on in generated cities. Its probe runs every row that pursues on foot at a hedged park of each kind, with her inside and him at a gap, and with her inside and him on the sidewalk behind the hedge, and prints: whether he reaches her by a gap or is held at the hedge for good (no pursuer gives up on a walker, olive-hedgehog #598), whether she gets out by another gap at her walking pace, and whether the pursuit contract (`Tuning.validate_pursuit()`) holds there.
- **The dangers inside: step 5.** It is the first step in which the dawn places them on the ground inside the hedge. Its probe, over generated cities with the hedges switched on, prints for every used hedged park: how many dangers stand in it against an open park of the same lawn, whether it is still shut by them (PLAYTEST-140 8), whether a body stands in a gap or behind one, and whether anything that ends her day reaches every way in a route comes to.

## 4. One object owns the ways in

`CalmEdge` (`src/routes/calm_edge.gd`), one for each calm area, made once by the map and handed to whoever asks. Since it is made once, it reads only what never changes in a run: the area's rect and the city as built (`CityMap.is_walkable()`), never whether a tile is calm that day. Its four sides are every tile of the rect's edge, hedge or not. Each way in gives its gap tiles by side, so that the fence gets the same runs in the same order as today. What it answers today stays (`cells()`, `streets()`, `junctions()`, `touches()`: all four sides, hedge or not, so a hedged park's streets stay off every other route). It gains three questions; their names are settled when built (`RouteSource.ends()` already means something else).

| The question | An open park answers | A hedged park answers |
|---|---|---|
| its ways in, each with its gap tiles and its threshold | one: the whole edge | two, or four |
| where a route coming to a junction ends, and the cells walked to it (in place of `end_cells_at()`) | today's end cell, nothing walked | the threshold of the nearest way in on a side that junction is on, and the cells along the hedge to it; nothing walked where the junction's own box holds the threshold; no end at a junction none of whose sides has a gap |
| the ground the day may stand a thing on | the lot, as today | the ground inside the hedge, less each gap and the cell behind it |

| Reader | Asks afterwards |
|---|---|
| the route tree (`RouteTree`) and the tutorial route (`TutorialRoute`) with its drawn line | where a route ends: the search of a route to a corner is today's, with the walk along the hedge to the way in appended, and the second route of a park with two ways in is grown from the corners of the other way in's side (section 2); the street a route walks beside its park enters the tree's streets as any street it walks does |
| the planner of roadblocks (`SealPlanner`, through `RouteSource.end_tiles()`) and the rule that keeps her line open at a route's end (`RouteLineRule`) | the route's end, as today |
| the fence (`ParkClosure`), and day 12's tape through it (`ParkCordon`, whose park is never hedged) | the ways in |
| the dangers of a used park (`CalmAreas`, `DawnSpoilers`), the squirrels (`DawnAmbient`), the masts (`MastSites`), the park's people (`ParkPeople`), its trees (`City`) | the ground a thing may stand on |
| her thought's watcher | the ways in, for the nearer one |
| the planner of closed streets (`ClosurePlanner`), whoever chases her, the red arrow, the escape's planner (`FinalePlanner`), noise and sight (`WorldMap.wall_between()`) | nothing new: the first four read the posts record already, the last leaves it out on purpose |

**Where the hedge is kept.** `BlockLayout` stores the sides with a gap, as it stores a statue's footing; `CityMap.index_posts()` lays the ring on the posts record (`Mover.POSTS`) from it; the body she bumps into and the drawing are made from the same tiles. The tile under the hedge stays park ground. On a large park the layout is the lot's, of all its blocks.

## 5. Should parks be larger, and does the city then need more blocks

**The recommendation, in a line: every city gets one long park, in place of one of its small calm places, and the city stays 11 by 11 blocks.**

- **How many parks of which size:** one park of two blocks more in every city, so 3.7 parks a city where there are 3.2: 2.5 small ones, the long one, and in one city of five the four-block one it may have today.
- **How many blocks:** 11 by 11, as today.
- **What it costs at the start of a day:** nothing that the probes can see. A day's routes, wall, closed streets and roadblocks are planned in 734 ms with the long park in place and 817 with it on top, against 808 today, and the city with its day is built in 1.74 s against 1.72 with it on top (`amend/a2_days.out.txt`, `amend/more_parks.out.txt`, `amend/a4_built.out.txt`, on a busy machine, whose load moves these more than the park does). The city has as many streets (247) and fewer buildings.
- **What it costs in walking time:** her door to the nearest calm area stays 52 tiles (18 seconds) and to the nearest park 61. The long park is 64 tiles from her door at the middle (22 seconds). Its hedge adds 4 tiles, a second and a half, to her way onto its lawn on nine days in ten. Inside, it is 27 tiles end to end, 9 seconds, and the baby needs 9.9 s there against 7.0 s in a small park.

**What the player would see.** A park two blocks long with the street between them gone: 27 tiles by 10 where it runs across the screen (about 35 m by 13 m at the bigger city's 25 px a metre, a third wider than the screen), or 10 by 26 where it runs up. A hedge all round it, with four ways in unless it is the swing's park: one at each end, and one in the middle of each long side, where the street that used to run between the two blocks now ends against the park. One path from end to end and one across. To say yes needs no picture; if one is wanted it is one panel from the script of the pictures of #2438, the long park whole with her on the street that ends at its middle gate.

### 5.1 What a park is today, and what the bigger city does to it by itself

A small park is one block: 8 tiles today, 10 in the bigger city (320 px, 12.8 m). Inside a hedge a block of 10 keeps 8 by 8 tiles, which is a whole park of today. A city has one calm area of four blocks always and at most one more large one (`MAX_CALM_ZONES` 2, shapes two by two, two by one, one by two); each is a park, a wood or a quiet square by a roll, so a large **park** is rare: one of two blocks in 2 of 40 cities, one of four in 9 of 40. The baby falls asleep more slowly on a larger lot (`Tuning.sleepiness_calm_multiplier()`, which falls with the lot's width): 5.7 s on one block, 8.0 s on two, 11.3 s on four, and 7.0, 9.9 and 14.0 s at the bigger city's rates. That rule is kept: a long park pays about one walk down its length.

### 5.2 The options for the parks, on 11 by 11 blocks

40 cities each, of the seeds of the earlier probes (`amend/a1_census.out.txt`, `amend/more_parks.out.txt`); a city's days over 6 cities and 14 days (`amend/a2_days.out.txt`, and `amend/more_parks.out.txt` for the recommended column), and act 4's over 30 cities in the rows marked so, which are the second review's rerun of `a2_days.gd` with `A_SEEDS=30` (its output is not kept here; step L's probe prints it again). No option fails a city: every seed makes one, all pass the generator's guarantees, and a seed is tried again in at most 1 of 10.

| | leave it | **one long park in place of a small calm place** | one long park on top | the square always a park |
|---|---|---|---|---|
| calm areas a city (courtyards among them) | 8.7 | **8.7** | 9.1 | 8.8 |
| parks a city | 3.2 | **3.7** | 4.0 | 4.0 |
| cities with a park of two blocks | 2 of 40 | **40** | 40 | 2 |
| cities with a park of four blocks | 9 of 40 | **8** | 8 | 40 |
| park ground, tiles | 466 | **667** | 690 | 1030 |
| all calm ground, tiles | 1476 | **1655** | 1717 | 1481 |
| blocks of houses, of 121 | 87.7 | **86.8** | 86.5 | 87.7 |
| blocks of shops | 7.8 | **7.9** | 7.8 | 7.6 |
| blocks with a courtyard | 5.7 | **5.2** | 4.6 | 5.6 |
| blocks of wood, of quiet square | 2.6, 3.2 | **2.7, 2.9** | 3.0, 3.2 | 1.2, 1.5 |
| streets the calm areas and buildings take, of 248 | 16.1 | **16.7** | 17.0 | 16.2 |
| calm areas within 80 tiles of her door | 4.0 | **4.5** | 4.7 | 4.2 |
| her door to the nearest calm area, to the nearest park, tiles | 52, 62 | **52, 61** | 52, 61 | 52, 61 |
| her door to a large park, tiles | 62 | **64** | 68 | 64 |
| the escape's two chains, cells | 153, 135 | **142, 131** | 143, 133 | 152, 135 |
| unused calm areas she can reach a day (6 cities) | 6.2 | **6.6** | 6.8 | not run |
| the same in act 4, over 30 cities (90 days) | 4.3 | **4.5** | 5.0 | not run |
| her door to the nearest unused calm area, the day's streets, tiles | 65 | **65** | 66 | not run |
| days with fewer than two calm areas in reach, over the whole run of 30 cities (420 days) | 7 | **4** | 1 | not run |
| days the nearest unused calm area is a large park, of 84 (6 cities) | 1 | **15** | 11 | not run |

- **Leave it.** Then a hedge with four ways in stands in 12 to 17 cities of 60 and the three kinds are rarely all in one run.
- **One long park in place of a small calm place (recommended).** The city rolls 5 to 7 calm areas as today (`MIN_CALM_BLOCKS` 5, `Tuning.MAX_CALM_BLOCKS` 7) and the long park is one of them, so she has as many places to go as today and one of them is long. It takes one block of houses in 121, no shops, and one street in 248. A small park or quiet square makes room for it (small parks 3.0 to 2.5 a city, small quiet squares 0.8 to 0.5), and it takes half a courtyard a city: blocks with a courtyard go from 5.7 to 5.2 a city, and the four-block apartment complexes with a court from 39 to 34 in 40 cities (`amend/a1_census.out.txt`). On her days the nearest unused calm area is as far as today (65 tiles), and it is the long park on 15 days of 84.
- **One long park on top.** One calm area more a city, and a whole courtyard less than today (4.6 blocks with a courtyard against 5.7), half a courtyard fewer than with the pick (5.2). It is the option to take if the city grows (5.4).
- **The last act.** Over 30 cities (90 days of act 4), she can reach 4.5 unused calm areas a day with the long park in place and 5.0 with it on top, against 4.3 today. The pick is 0.2 above today with a standard error of 0.35 (more in 14 cities, fewer in 13), so **in place does not measurably make the last act easier or harder**; on top eases it a little, by 0.7 with a standard error of 0.33, as one more calm area should. Days of the whole run with fewer than two unused calm areas in reach: 7 of 420 today, 4 in place, 1 on top.
- **The square always a park.** The one four-block area of every city is then a park and never a wood or a quiet square, whose big one it is in three cities of four today. It makes the park whose way round costs most (34 tiles, 58 on one day in ten). Not recommended.
- **A park that takes the street between two blocks** is the park of two blocks: the generator's zone paints the street between its blocks over. The two options above are that.
- **A park that takes the ring of its sidewalk**, by arithmetic and no probe: 14 by 14 tiles (17.9 m), no block of houses lost. Beside a hedge there is then no sidewalk to walk along to a gap in the middle of a side, and beside an open park she walks on grass where every other street has a sidewalk. Not recommended.

**What a hedge costs her on foot**, from `amend/a3_kinds.out.txt`, on the day's streets with the day's roadblocks:

| | small park, two ways in | park of two blocks, four | park of four blocks, four |
|---|---|---|---|
| her door onto its lawn, longer than with no hedge, tiles: middle value, 9 in 10 under, longest | 4, 4, 15 | 4, 4, 47 | 2, 12, 12 |
| from a corner of its lot onto the lawn, empty streets | 6, and 17 from the back corner | 6 | 14 |
| one way in held: the walk to the next | 14, 25, 77 | 17, 39, 121 | 34, 58, 162 |
| park days the tree's two routes come to two different ways in (the probe's search starts at the openings, section 2) | 150 of 167 | 101 of 104 | 24 of 24 |
| ways in that lead home with the lawn shut, by park days | two on 164, one on 3 | four on 80, three on 22, two on 2 | four on 23, three on 1 |

The escape's two chains are as long with the hedges as without: 2828 cells in sum over 20 chains against 2844, all whole.

**What she feels.** One place in her city is big enough to walk along: 9 seconds end to end against 3 across a small park. With its hedge the long park is also a wall 27 tiles long with a door in the middle, so which end she comes to counts.

### 5.3 More long parks than one

Two and three long parks on top, on 11 by 11 blocks (`amend/more_parks.out.txt`, `amend/a5_kinds_census.out.txt`): every seed still makes a city and all pass.

| | one on top | two on top | three on top |
|---|---|---|---|
| parks a city, parks with four ways in | 4.0, 1.0 | 4.9, 1.8 | 6.0, 2.6 |
| all calm ground, tiles | 1717 | 1931 | 2148 |
| blocks of houses | 86.5 | 85.3 | 85.0 |
| blocks with a courtyard | 4.6 | 3.8 | 2.4 |
| calm areas within 80 tiles of her door | 4.7 | 5.1 | 5.7 |

More long parks do not take houses; they take the courtyards' places (5.7 blocks today, 2.4 with three) and put more calm near her door, which makes every day easier. So it is the courtyards and the difficulty that set the limit, not the room, and more blocks would not give the courtyards back. Their days are not run.

### 5.4 A city of more blocks

40 cities each with today's parks (`amend/a1_census.out.txt`), days over 6 cities (`amend/a2_days.out.txt`), the built city over 2 cities and 4 days (`amend/a4_built.out.txt`). The number of blocks is odd on both axes so that her home is the middle block (`Tuning.CITY_BLOCKS`), so one more column or row is no size the game allows: the generator makes 12 by 11 and 11 by 12 without a failure, with her home half a block off the middle and about half of what two more give. The sizes worth a look are two more columns, two more rows, and both.

| | 11 by 11 | 13 by 11 | 11 by 13 | 13 by 13 |
|---|---|---|---|---|
| the map, tiles | 194 by 182 | 228 by 182 | 194 by 214 | 228 by 214 |
| streets | 248 | 294 | 294 | 348 |
| tiles she can stand on | 24,500 | 28,500 | 28,600 | 33,400 |
| blocks of houses | 88 | 108 | 109 | 134 |
| calm areas a city, the calm rule unchanged | 8.7 | 9.8 | 9.7 | 9.9 |
| calm areas within 80 tiles of her door | 4.0 | 3.5 | 3.6 | 2.8 |
| her door to the nearest, the third nearest, the farthest calm area, tiles | 52, 67, 128 | 60, 69, 143 | 53, 68, 144 | 61, 78, 155 |
| her door to the main road, tiles: middle value, 9 in 10 under | 22, 40 | 23, 57 | 22, 40 | 23, 57 |
| her door to the waterfront's precinct, to the inland one | 93, 71 | 109, 79 | 109, 75 | 125, 88 |
| her door to the power station's door | 81 | 97 | 94 | 95 |
| the escape's chains to the bridge and to the tunnel, cells | 153, 135 | 153, 156 | 148, 154 | 165, 163 |
| unused calm areas she can reach a day | 6.2 | 7.7 | 7.3 | 7.7 |
| her door to the nearest and the second nearest unused calm area, the day's streets | 65, 71 | 68, 77 | 68, 81 | 69, 88 |
| streets closed a day | 1.9 | 1.9 | 1.9 | 1.9 |
| roadblock bodies a day | 264 | 318 | 316 | 385 |
| what the dawn places, and for every hundred streets | 137, 55 | 151, 52 | not run | 175, 50 |
| nodes under the built city, buildings among them | 592, 169 | 636, 187 | not run | 735, 225 |
| the city and its day built, the dawn placed, s | 1.7, 1.2 | 2.1, 1.6 | not run | 2.3, 1.8 |

- **Her walks.** With the calm rule as it is, more blocks are more houses between the same calm places: every far place moves out by about 16 tiles (6 seconds) for two more columns or rows, and the calm areas near her door thin out from 4.0 to 2.8.
- **The main road and the waterfront.** The main road is rolled three columns in from either edge at the nearest, so on 13 columns it can lie three blocks from her door where today it is never more than two (57 tiles against 40 in one city of ten). The calm areas across it stay as many (3.6 against 3.5, with the long park on top in both, `amend/a5_kinds_census.out.txt`) while her own side grows from 5.7 to 7.0, so the pull across the main road, which is what gives a run its arc, comes later. The waterfront moves 16 tiles farther from her door with two more rows, and as far with two more columns.
- **Events and roadblocks.** The roadblocks grow with the streets (about 106 bodies for every hundred in every size). The streets closed a day are a count for the whole city (`ClosurePlanner.CLOSURES_PER_ACT`), so they weigh less in a larger one. The dawn's events thin out a little, from 55 to 50 for every hundred streets. The comment on `Tuning.CITY_BLOCKS` says what that means: "a change here is a change to the whole density table. **Re-measure rather than convert.**"
- **The frame.** The crowd is a box round her and does not grow with the city, and the ground is laid in pieces near her alone (`SceneryGround`). What grows is what stands for the whole city: one node a building (169, 187, 225) and the day's roadblock bodies.
- **Time.** A city is made in 0.5 to 0.7 s and a day's routes, wall, closed streets and roadblocks are planned in 0.8 to 1.1 s in every size here. The machine was busy and the order of the runs moves these figures as much as the size does; within the one run of the built city, two more columns cost about a fifth more at the start of a day and two more each way about a third.
- **Saves.** A seed then makes another city, so the save's format is raised (`GameSave.FORMAT_VERSION`) and running saves are dropped. With the bigger city's switch (pull request G of the entry sandy-penguin), where they are dropped anyway, it costs nothing; at any other time it costs every run in progress.

**More blocks answer a question the long park does not raise.** One long park takes one block of houses of 88. If the city grows all the same, the size worth it is **13 by 11 with the long park on top**: the calm areas within 80 tiles of her door are then 3.8 against today's 4.0 and the nearest is as near (51 tiles against 52), on a map that is wide as the screen is wide. It costs every density number measured again, and the arc's later start across the main road.

### 5.5 Start values

- One more calm zone in every city: two blocks, two by one or one by two by a roll, always a park, placed after the city's square and counted among its 5 to 7 calm areas. A new number beside `MAX_CALM_ZONES`, which stays 2.
- No new rate: `Tuning.sleepiness_calm_multiplier()` as it is.
- The long park has a hedge with four ways in unless it is the swing's.
- `Tuning.CITY_BLOCKS` stays 11 by 11.

## 6. The steps

One mechanism a pull request, numbered from 2 (step 1, no route through a park, is in the game; the pictures of a small park with two ways in exist, see the start). Steps 2 to 5 are built on today's city (blocks of 8) and tested on a test city with one park of each kind and by probes that switch the hedges and the long park on; no generated city in the game has either before step 8.

| | Step | Files | Proof | Waits for |
|---|---|---|---|---|
| 2 | **The edge of a calm area says its ways in and where a route ends.** Nothing changes in play | `src/routes/calm_edge.gd`, `route_tree.gd`, `tutorial_route.gd`, `park_closure.gd`, `src/city/city_map.gd`, `docs/CITY.md` | `tests/probes/route_ends_at_park.gd`, `route_fingerprint.gd`, `placement_fingerprint.gd` and `cordon_placement_fingerprint.gd` print the same before and after; the edge of a park is the same on a day it is open and on a day it is requisitioned; a unit test hands the edge five hand-drawn maps: an open park, an archway, a ring with two gaps, a ring with four, a long ring with a gap where a street ends against it | nothing |
| 3 | **The hedge stands**: the rule that says which kind a park gets and which corner (one setting, off: an argument of `CityGenerator.generate()` whose default is the number in `Tuning`, so a probe hands in "on" and the game does not), the pick of the swing's park that spares the kinds under the same setting, the layout, the posts record, the body, a plain placeholder picture, and a line in the run log naming each hedged park, its kind and its sides. The hedge is laid when the swing's park is chosen and before the hard blockers, and the posts are recorded again, so that dead ends, big buildings and `_validate()` all judge the city with its hedges | `src/city/block_layout.gd`, `city_generator.gd`, `city_map.gd`, `city.gd`, `src/autoload/tuning.gd`, `src/telemetry/`, the route rig under `src/dev/`, `docs/CITY.md`, the city skill | tests: no step through it, no lunge and no noticing across it, sight and noise pass, a captured city keeps it (`CityMap.capture()`), the walkable tiles are the same at every stage of the block's arc (`tests/test_blocks.gd`), the fence of a hedged park is one run across each gap, a gap in an east or west side is three tiles; every generated city's fingerprint unchanged with the setting off; **the chase probe of point 6** | 2 |
| L | **The long park**: one more calm zone of two blocks, always a park, counted among the city's calm areas (its own setting, off, handed into `CityGenerator.generate()` as the hedges' is) | `src/city/city_generator.gd`, `src/autoload/tuning.gd`, **`src/city/recipe_city_builder.gd`** (`build()` refuses a recipe city with more than `Tuning.MAX_CALM_ZONES`, 2, multi-block open calm areas, "exceeds an ordinary calm-lot quota"), **`tests/test_generator.gd`** (lines 476 to 478 assert the same upper bound on a generated city), `docs/CITY.md`, the city and balance skills | the bound is two zones **and** the long park, counted apart in both files, since a city with the square, a second zone and the long park holds three multi-block open areas and would otherwise fail the test and refuse a captured city; **a city with no place for the long park is accepted without one**, as `_place_one_zone()` accepts a city with no place for its second zone today (it fitted in all 100 cities measured, which is not every seed), so "every city has one" is not a guarantee and no clause of `_validate()` asks for it; a kept probe prints section 5.2's column again with its days: how many cities have one, as many calm areas as with the setting off, no seed lost, the walks from her door, the calm areas in reach a day and in act 4 as a check, the escape's chains; every generated city's fingerprint unchanged with the setting off | nothing: it is built on the pick of section 10, open to the player's overturn |
| 4 | **A route to a hedged park ends at a way in** by the sentence of section 2, the side street is on the tree, and a park with two ways in has a route to each | `src/routes/route_tree.gd`, `calm_edge.gd`, `tutorial_route.gd`, `route_source.gd`, `docs/CITY.md` | the four holds of section 2 as tests; a kept probe with the hedges switched on, at 8 and at 10, prints: no day of a hedged park lost, two calm areas on every day, the ways in that lead home with the lawn shut on every park day, how often the second route is grown as a spur and how often none exists, how often a large park's route steps in where a street ends against it, day 2's line ending at a gap, the tables of sections 3 and 5 again, the walk from her door and the escape's two chains; no roadblock and no closed street on a side street, by the rules as they are | 3 |
| 5 | **What stands in a hedged park stands inside the hedge** and off the gaps | `src/events/model/calm_areas.gd`, `mast_sites.gd`, `dawn_phases/dawn_spoilers.gd`, `dawn_phases/dawn_ambient.gd`, `src/city/park_people.gd`, `city.gd` | the placement fingerprints unchanged for open parks; **the probe of point 6 for used hedged parks** | 3 |
| 6 | **The hedge and the paths drawn**, the long park's two paths, and the hedges taken off the open parks' picture; this plan opens the ways in and their hedges, and the gateposts are laid by step 19b of the plan of the entry spotted-moose | the park's family under `art/illustrated/` (step M4 of the entry sandy-penguin) | its pictures, in the pull request, at a phone's size | the bigger city's art |
| 7 | **Her thought at a side with no gap in view** | a watcher under `src/player/hints/`, `src/ui/texts.gd`, `docs/EVENTS.md` ("What each thought teaches") | the watcher's tests with a hand-made edge: up at a side with no gap in view, never where a gap is in view, never along a sidewalk a roadblock shuts, the arrow one true screen direction, at most once a day | 4; 6, and step 19b of the plan of the entry spotted-moose, which lays the gateposts the cloud holds; the entry feathery-sparrow (his thought gives a player who follows the line time to act), where the arrow as a thought's way is built |
| 8 | **Switched on**: the hedges' setting and the long park's | `src/autoload/tuning.gd`, `src/autoload/game_save.gd` (the format, since the seeds' cities change), `docs/CITY.md`, the saved scenes | every probe of steps 3 to 5 and of L run again on the bigger city's lattice, before it merges | 4 to 7, L, and the bigger city's switch (pull request G of sandy-penguin) |

**The order:** 2, 3, then L, 4 and 5 in any order, 6, 7, 8. L follows 3 for the file they share, `city_generator.gd`, and for nothing else: the table says it waits for nobody. A "no" of the player's to the long park (section 10) drops step L alone.

**What can start before the bigger city's switch:** steps 2, 3, L, 4 and 5, each behind a setting that is off or with nothing changed in play. Step 2 waits for nobody. Step 6 waits for the bigger city's art, step 7 for steps 4 and 6, step 8 for the switch.

**Why step 8 waits for the bigger city.** The hedge takes the outer ring of the lot. A block of 10 tiles keeps 8 by 8 inside, which is a whole park of today, so every number tuned on today's parks holds. A block of 8 keeps 6 by 6, and today's parks have no paths for a gap to lead to. And each switch that changes a seed's city drops the running saves, so the hedges and the long park are switched on together, with G or after it.

**Why the rule that no route goes through a park came first.** The route tree plans on ground with the posts left open (`Mover.ground()`), so it sees no hedge and must never plan across a lawn.

## 7. What is measured, and what is not

**Measured for this plan**, all at blocks of 10 (`H_BLOCK=10`), the hedge laid by hand on the posts record and the tree grown again to the gaps by the earlier probes' own `HedgedTree`; the city's size and the parks' options come from a scratch patch to three files (`amend/scratch.patch`), which is no part of any step (the act 4 rows over 30 cities are the review's rerun of `a2_days.gd`, whose output is not kept):

- `a1_city_census.gd`: what a city is made of, by size and by parks' option, and her walks on empty streets (40 cities an option).
- `a2_days.gd`: a city's days 1 to 14 planned: the tree, the wall, the closed streets, the roadblocks, and the calm areas in reach (6 cities an option, act 4 again over 30).
- `a3_kinds.gd`: the kinds on a city's days, in cities with the long park on top: the ways in that lead home, the way round, her door onto the lawn, the escape (10 cities).
- `a4_built_city.gd`: the city scene built and its dawn placed (2 cities, 4 days an option).
- `a5_kinds_census.gd`: which kinds a city has, by the pick of the swing's park, and the calm areas on each side of the main road (60 cities an option).

**Measured before** (blocks of 8 unless said): under today's rules a hedge with middle gaps loses the park on 170 of 607 park days, and with the side street kept clear on none (`fable/zz_hedged_route.out.txt`); with the route led to the gap the unused calm places in reach are 6.5 a day with and without hedges and the day stands 61,335 roadblock bodies against 62,300 (`opus/h1_block8.out.txt`); day 2's line (`merged/h5_block10.out.txt`).

**Not measured**, with the probe or step that settles it:

- **The hedges' walks in cities with the long park in place**: `a3_kinds.gd` with `A_CONFIGS=11x11:p1`; it ran in cities with the park on top. And the unused calm areas in reach a day over all 14 days of 30 cities (section 5.2 has act 4's over 30; its other rows are over 6). Step L's probe holds both.
- **The second way of a small park, grown from corners** (section 2): its count of days is step 4's.
- **The pick of the swing's park put before the arc's own preference** (every park with a playground, the sparing ones first): `a5_kinds_census.gd` prints it as "sparing before the arc"; that part of the probe was written after its run and has not run.
- **A city's days with two or three long parks**, and with a larger city and the long park in place: `a2_days.gd` with `p22`, `p222` and `13x11:p1`.
- **What the dawn places and the built city's nodes on 11 by 13**: `a4_built_city.gd` with `A_CONFIGS=11x13:`.
- **The calm areas on each side of the main road with more rows**: `a5_kinds_census.gd` with `A_CONFIGS=11x13:p2`.
- A chase into a hedged park: step 3. The dangers inside a used one: step 5.
- The built rule itself. The probes keep only the walked cells clear of roadblocks; the side street on the tree and the spur are step 4's, which can only add ground she reaches.
- How often a large park's route steps in where a street ends against it, and how often it walks half a long side: step 4.
- The pick of the swing's park as built, against the calm the generator promises at the end of a run (`MIN_CALM_BLOCKS_AT_END` 2): step 3. a5 counts kinds and reads no arc.
- The bigger city's own lattice: step 8. "10" in every probe is blocks of 10 on today's generator with square tiles of 32 px, sidewalks of two tiles, a road of three tiles on a street running up the screen and of two on one running across.
- Times on a quiet machine. Every figure in ms here was taken while other work ran.
- Whether she ever picks a hedged park over an open one, and how the way round feels: play.
- Whether a hedge reads as a wall on a phone: step 6.

## 8. Where the numbers come from

Each probe is a file under `tests/probes/` of a checkout with `amend/scratch.patch` applied and the earlier probes `h1_ways_in.gd` and `h3_the_other_gap.gd` (in `opus/`) beside it, run by `tools/test.sh probes/<name>.gd` with `H_BLOCK=10`, `A_SEEDS` and `A_CONFIGS`, a list of `COLSxROWS:PARKS` (`p1`: the long park in place of a small calm place; `p2`: on top; `p22`, `p222`: two and three on top; `p3`: the square always a park). Each output names its city, its option and its count of cities at the head of every block. `amend/table.py` turns an output into a table of one column an option.

## 9. Sizes follow the lattice

The player likes the version with rectangular tiles, 32 px wide and 24 deep, and the streets of the crossing they said "looks good" of: sidewalks of 80 and 72 px and roads of 128 and 96 (inbox #2427 in speckled-marmot, inbox #2434 in bouncy-llama); how many tiles each is belongs to the entry curly-marmot. So every size here is a count of the lattice's tiles and cells, asked of `StreetLattice` and `CityMap.route_cells()`, never a number of pixels:

- **The hedge is one tile thick.** On square tiles that is 32 px on every side. On tiles 32 by 24 it is 32 px on the east and west sides and 24 px on the north and south sides.
- **A gap in a north or south side is the tiles of the lot's edge that the middle route cell of that side's sidewalk touches**: two tiles, 64 px; she needs 28.
- **A gap in an east or west side is three tiles**, that cell and the tile south of it: 72 px on tiles 24 deep, 96 px on square ones. It is the pick of row M4 in the plan of the entry sandy-penguin, in place of two tiles and 48 px.
- **On a side of 10 tiles the middle is one cell** (tiles 4 and 5). On a side of 8 it falls between two cells, and the gap is the cell next to the middle on the front corner's side. On a large park's long side the gap is the cell in the box of the junction where the street ends against the park.
- **The lawn inside is the lot less two tiles each way**: 8 by 8 on a block of 10, 25 by 8 on a long park, 25 by 24 on a park of four blocks.
- **Numbers that assume square tiles of 32 px:** every walk counted in tiles, every time in seconds, every size in metres, "a screen shows 20 by 11 tiles", and so what is in view from a corner.

## 10. The one pick told to the player, and what a "no" does

**Nothing here waits for an answer.** The hedges are built by the player's answer as it stands (inbox #2442 in plush-yak). The one choice their words leave open is how parks grow, and it is told to them in the chat as the orchestrating session's pick, built unless they object (inbox #1831 in dotted-raven). It reaches step L alone.

**The pick: every city gets one long park, two blocks with the street between them gone, in place of one of its small calm places, and the city stays 11 by 11 blocks.**

- **Their words:** "should we increase the size of parks somehow?" and, after being told that more large parks cost fewer blocks of shops and houses, "if we get more larger parks maybe we need to increase the overall size of the city / number of blocks." (inbox #2442 in plush-yak). Both are questions; the measurement of section 5 answers them.
- **Today** a park is one block, and a larger one is rare: a park of two blocks in 2 cities of 40, one of four in 9.
- **The pick** gives every city a park 27 tiles long (about 35 m, a third wider than the screen); in nearly every city (56 of 60, `amend/a5_kinds_census.out.txt`) a park with a hedge and four ways in stands, and where the long park is the park with the swing, which the police shut on day 12, it is open. She has as many calm places as today. **What it costs, said plainly:** one block of houses of 88, no shops, and half a courtyard a city: blocks with a courtyard go from 5.7 to 5.2 a city, and the four-block apartment complexes with a court from 39 to 34 in 40 cities. The city needs no more blocks for it. A day starts as fast as today, and her walk to the nearest calm place is as long (65 tiles, 23 seconds, on a day's streets). A seed that has no room for the long park is accepted without one (step L); none of the 100 cities measured lacked room.
- **On top instead** of in place: one calm place more a city, for a whole courtyard less than today (4.6 blocks with a courtyard against 5.7), half a courtyard fewer than with the pick (5.2).
- **More long parks** (two or three) take the courtyards' places and not the houses', and put more calm near her door.
- **A larger city** (13 by 11 blocks) puts 16 tiles more, 6 seconds, between her door and every far place and thins the calm near her door unless the long park comes on top. A day starts about a fifth slower. Every number of the events' and the crowd's density is measured again, and the running saves are dropped unless it comes with the bigger city's switch.
- **A "no"** leaves the parks as they are and drops step L. A hedge with four ways in then stands in about one city of four, and the three kinds are rarely all in one run.
- **The last act:** the pick does not measurably change it (4.5 calm places in reach a day in act 4 against 4.3 today, over 30 cities; section 5.2). The order's check in act 4 stays as a check (section 6, step L).

**Judged by the player in play** (the entry's own test): that choosing the side to come from is a decision, that a hedge reads as something she cannot push through, and that the long park is worth its walk.

## 11. Told, not asked

The planner's picks, built and open to the player's overturn (inbox #1831 in dotted-raven):

- **Which park gets which kind**: by size, as section 1 has it. Day 1's park and the swing's park are the open ones; no small park has four ways in; no large park has two.
- **Openings in the middle of a side only**, none at a corner. The player's words name neither A nor B of the pictures (the middle of two sides, or two opposite corners): they allow four ways in, park by park, and put the side street of a way in on the route. The pick of A rests on that a way in in the middle of a side is what four ways in and a side street on the route describe, and on the benches along a path that A leaves room for; the reasons against B are in section 1.
- **The swing's park is picked so that the kinds are spared**, which moves which park the police shut on day 12 in some cities, and makes it the park of her first walk more often (section 1).
- **The tint on the curb runs the whole side street**, intersection to intersection, where the pictures end it at the opening: it is the rule every street of a route has, and it needs no code of its own.
- **No woods and no quiet squares get a hedge**; the player said parks.
- **The long park** of section 10, built unless the player objects.
- **The hedge stands from day 1** and stops noise and sight no more than a fence would (the reading of inbox #2389 in jolly-otter, that a world keeps working the way she learned it and a noise's shape is free); a man on the sidewalk does not notice her across a hedge though she is seen over it, since his line is the one a row of posts cuts.
- **An open park is drawn with no hedge.**
- **The thought and its words.**

## 12. Set aside

Gaps at two opposite corners (the Opus planner's; B of the pictures); facing sides and the roll between kinds on a small park; gaps always north and south; four ways in on a small park; two ways in on a large one; hedges round woods; a second object `WaysIn` beside `CalmEdge`, and `is_hedged()`; a step for the fence; a hedge 20 px deep; a gap of two tiles in an east or west side; no hint at all; a rule of its own that keeps roadblocks off a stretch and off the thresholds, and the edge's question for it (the side street is on the tree, section 2); the square always a park; a park that takes the ring of its sidewalk; one more column or row; a larger city for the long park's sake.

## 13. Not settled here

- **Whether the back corner's dead ends are worth the cheaper way round** on a small park. The plan takes them; play decides.
- **The longest ways round a large park** (121 and 162 tiles on the worst day of 104 and of 24). They come from the day's roadblocks standing between two gaps. Step 4's probe says how often; the remedy, if play shows them, is a route to a third way in, grown as the spur is.
- **A chase and the dangers inside** are named to steps 3 and 5 and measured by nobody yet. If step 3's probe shows a pursuer held at the hedge for good, or pursuers holding every gap, that is a fork for its builder to bring back, before step 4.
- **The thought's words.** The line must name no place she could not know (inbox #2152 in speckled-pelican), and no line of hers names a direction today (**cues**). "Around the corner" is true at a small park and not on a large park's long side; the words are written with the thought's case in `docs/EVENTS.md` at step 7.
- **The bigger city's lattice** (section 9): every count of tiles is from square tiles and is run again at step 8.
