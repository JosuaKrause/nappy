# Some parks have hedges and two ways in (feathery-hawk): the Fable planner's design

Written against main at 20e8d7ee2, on today's city (blocks of 8 tiles, a tile is 32 px). The probes and what they printed are in `fable/` beside this file. Nothing here is built.

Four names in this text are made up for it and are not in the repository:

- **hedged park**: a park whose lawn has a hedge round it that nobody walks through.
- **way in**: a gap in that hedge.
- **threshold**: the sidewalk tiles straight in front of a way in.
- **free ground**: the park's ground inside the hedge.

## The design in short

A hedged park is a park of one block with a hedge one tile thick on the outer ring of its lot and two ways in, each two tiles wide, in the middle of two different sides. The hedge is part of the city as built, like the footing of a statue: it stops every body and every lunge, and it stops neither sight nor noise. A route (the way a day guarantees her from her door to a calm area, which is a park, a forest, a quiet square or a courtyard, the places where the baby falls asleep) ends on the threshold of a way in when it goes to a hedged park. So it walks up to half a block along the hedge, and the day keeps that stretch free of roadblocks (the game's seals: the solid things a day stands in the streets her routes do not use). Every one-block park carries a hedge except day 1's park and the park with the swing of day 12. The mechanism can be built and tested on today's city; it is switched on in generated cities with the bigger city, where the ground inside the hedge is exactly as large as a park is today.

## 1. Which parks

**The rule.** Every park of one block carries a hedge, except two:

- **day 1's park**, the park the first walk leads her to. The first walk teaches one thing, and the player's note on where a route ends was written about that walk (inbox #1950 in lilac-koala).
- **the park with the swing**, which the police tape shut on day 12 while she is inside (inbox #666 in azure-puffin). The tape goes round the park's whole edge and the day is timed on it. A hedge there is a later change of its own (section 8).

The entry also proposes that the park in front of her home has no hedge. No generated city has such a park: the nearest calm ground is at least 30 tiles' walk from her door (`CityGenerator.MIN_HOME_TO_PARK_TILES`), and the small park before the home is in the arranged picture only. Day 1's park is the nearest thing to it.

Day 2's park, the new park the second led walk ends at, carries one. Parks that span several blocks, forests, quiet squares and courtyards carry none. A courtyard already has walls and an archway, and the player asked for two entrances there (PLAYTEST-24 1), which the entry minty-bunny (a courtyard has two entrances) builds.

**How many.** Measured over 200 generated cities (`fable/zz_hedged_kinds.out.txt`): 260 hedged parks, 1.3 a city. 26 cities have none, 107 have one, 50 have two, 17 have three or more. Day 2's park is one of them in 150 cities; in the other 50 it is the park with the swing. Without day 2's park only 86 cities of 200 would have any, which is too few for a thing she is meant to learn.

**From which day.** The hedge stands from day 1 and never changes in a run. A city that changes how its parks work in the middle of a run breaks what she has learned (inbox #2389 in jolly-otter). She walks to her first hedged park on day 2, led by the drawn line, in three cities of four. In the rest she meets one from day 3, when the day's routes go to every open calm area.

**What it does to the route she chooses.** Today every corner of a park is its door, and its four streets are alike. A hedged park has two doors and two closed sides.

- **Which door.** A noise or a patrol on the street of one way in can no longer be dodged by stepping onto the grass a few tiles early. She passes it, waits, or walks round the block to the other way in, which is on another street. That is the game's own kind of choice: an obstacle, and a way round it by other streets.
- **Which way home.** Inside, something between her and the way she came in means the other way out, which lets out on another street. Her way home then starts somewhere else.
- **Cover.** Nobody on foot reaches her through the hedge, and nobody lunges across it. A dog on the street has to come round by a way in. She can plan with that, and it works against her too, since she cannot leave anywhere either.

**What it does not do.** It does not make her walk much longer: three tiles on the shortest walk from her door (section 6). It does not change which calm areas a day reaches. A hedge with a way in on all four sides changes only those three tiles and no choice, so that variant is dropped.

## 2. The ways in

- **How many: two.** One way in fails the rule that no single thing shuts the park: one body, one roadblock or one closed street would do it. Three leave one closed side and four leave none, which is too little to plan round.
- **Where: the middle of a side**, where the park's path meets the sidewalk. The two are on two different sides, so on two different streets. Whether the two sides face each other or share a corner is rolled for each park from the city's seed, by a hash that leaves the generator's own draws alone, the way the park with the swing is picked. Both kinds keep every guarantee (section 6). Two facing sides give a straight walk through; two sides at a corner give the park a front and a back.
- **How wide: two tiles**, 64 px. That is the gap of the arranged picture (its path is 40 px wide with 12 px of clearance each side), and it is one cell of the grid the routes are planned on (a cell is a band two tiles wide). On a side of 10 tiles the middle is exactly one cell. On a side of 8 it falls between two cells, so a test city of today's size puts the gap on the cell next to the middle.
- **The path goes only where a way in is.** A path that runs up to a hedge reads as a way in. The entry dappled-gecko (a bench along a path that runs north and south) therefore meets parks that have only a path east and west.

**The guarantees, with the hedge standing.**

- **Two calm areas reachable every day.** The check that accepts a closed street floods the city as built, and the hedge is part of the city as built, so the check sees it with no change. Measured: no day of 560 falls under two.
- **Each route ends at a way in.** Section 4, the route tree. The street of that way in is walked by the route, so no street closure and no roadblock stands on it.
- **Nothing shuts a way in from outside.** A roadblock keeps clear of both thresholds of an open hedged park, whether a route ends there that day or not. The planner of roadblocks already keeps clear of the tiles where a route ends: it moves the roadblock along its street, then takes a narrower one, then none.
- **Nothing stood inside shuts her in.** What the dawn stands in a park (the dangers of a used park, which is a park she has settled the baby in this act; the park's own people; the trees) stands on the free ground and never on a way in or on the tile behind it.
- **No single thing shuts the park.** The two ways in are on two streets. A single body can stand in one only.

## 3. The hedge as a thing

**It blocks exactly what it is drawn on.** It is drawn to fill its tiles, one tile thick, on the outer ring of the park's lot.

| | Stopped by the hedge? | Why |
|---|---|---|
| Her | yes | |
| Somebody who chases her | yes, he comes round by a way in | the line he notices her and lunges along is cut by the hedge, as it is by a row of posts |
| The park's own people | yes, they stand inside | |
| The crowd | it never walks a park | |
| Pigeons | no | they fly |
| Sight | no | the hedge is low; what waits inside is seen from the sidewalk, and she is seen over it |
| Noise | no | a noise's shape is free to suit the game (inbox #2389 in jolly-otter), and a park that is quiet behind its hedge would be a second change to how parks work |

**Where it lives.** The map keeps a record of what is built on walkable ground and stops a body: the posts across a pedestrian street and the footing of a statue or fountain (`CityMap.index_posts()`, the layer `Mover.POSTS`). Its comment says what the record means: "every reader that asks where she or a pursuer can stand or step, and every flood that guarantees the city stays walkable ... sees these as blocked", while the sight line "deliberately ignores the posts". That is the hedge's behavior word for word, so the hedge's tiles go into that record. The block's layout (`BlockLayout`) stores which sides are open, as it stores a statue's footing, and the record is laid from it once. The tile under a hedge stays park ground.

**The fence and the hedge are two mechanisms that fit together.** The hedge is the city as built and stands for the whole run. The fence (`ParkClosure`) is one day's closure of one used park, from act III on. On a hedged park the fence closes the ways in and nothing else: two short runs of fence where today it runs round the lot.

## 4. Every reader of a park's edge

**One object owns the ways in: `CalmEdge`** (`src/routes/calm_edge.gd`), which today is "every cell outside [a calm area] that touches it". It is worked out once for each calm area when the city is made, held by the map and handed to whoever asks. It gains four questions:

- `is_hedged()`: whether a hedge stands.
- `ways_in()`: the ways in, each with its gap tiles, its threshold and the side it is on. Empty for an open park.
- `ends()`: where a route may end. Each end is the cell the route stops on and the cells it walks to get there from the corner. For an open park these are today's end cells with nothing walked. This replaces `end_cells_at()`.
- `free_ground()`: the ground inside the hedge; for an open park, the whole lot.

What it answers today (`cells()`, `streets()`, `junctions()`, `touches()`) stays as it is: all four sides, hedge or not. A hedged park still has four streets beside it.

| Reader | Asks today | Asks afterwards |
|---|---|---|
| The route tree (`RouteTree`), which grows a route from each open calm area to her door | the end cells at a corner, where a route stops | `ends()`. A route to a hedged park starts only at a corner of a side with a way in, and the cells from that corner to the threshold are added to it. The search itself does not change. |
| The tutorial route (`TutorialRoute`) and its drawn line | the end cell at the last junction | the same `ends()`; the line's ground takes in the stretch along the hedge |
| The planner of roadblocks (`SealPlanner`, through `RouteSource.end_tiles()`) | the tiles where routes end | those, and both thresholds of every open hedged park |
| The rule that keeps her line open at a route's end (`RouteLineRule`) | the end cell | the threshold |
| The planner of closed streets (`ClosurePlanner`) | a flood of the city as built | nothing new |
| The fence (`ParkClosure`) | every edge tile with walkable ground outside | `ways_in()` on a hedged park |
| The dangers of a used park (`CalmAreas`, `DawnSpoilers`), squirrels and such (`DawnAmbient`), loudspeaker masts (`MastSites`) | the lot's rectangle | `free_ground()`, less each way in and the tile behind it |
| The park's own people (`ParkPeople`) and trees (`City`) | the lot's rectangle, set in 24 and 16 px | `free_ground()`, set in the same |
| The drawing of the city (`City`) | nothing | the layout's hedge tiles, the same list the map blocks |
| Her new thought at a hedge (section 5) | nothing | `ways_in()`, for the nearest |
| Whoever chases her (`Navigator`, `ChaseWay`), the red arrow's ground, the escape's planner (`FinalePlanner`) | where a body can step | nothing new; the posts record already answers them. The escape's planner counts a calm area's tiles by their kind of ground, the hedge's among them, and takes its places to stand from the grid, which leaves them out; step 9 runs its probe. |
| Noise and being seen (`WorldMap.wall_between()`) | whether a building is between | nothing new |
| Day 12's tape (`ParkCordon`) | the lot's edge row | nothing; its park is never hedged, and it says so |

The route tree is the one reader that plans on the ground with the posts left open (`Mover.ground()`). That is safe here only because it never plans across a park's ground: its own park is barred, and the entry rosy-swan (no route goes through a park) takes the last way across another park out. That is why rosy-swan comes first (section 7).

## 5. How she knows

- **The hedge** is a band one tile thick, darker than the lawn, with a lit top and a shadow on its near side. It is lower than her shoulder, so the lawn and what stands on it stay visible. The hedge of the arranged picture is a row of small bushes 13 px deep; a hedge that blocks has to fill its tile, or she would be stopped by ground that looks free.
- **A way in** is the path running out through the band to the sidewalk, light on dark, with a stone gatepost on each side that stands higher than the hedge. The posts are what she sees first when she looks along a hedge from its corner.
- **From across the street.** The screen shows a little more than one block and street across and about two thirds of that up and down. From the far sidewalk she sees the side facing her whole, with its way in or without one. From a corner she sees the whole of a side that runs across the screen and a little over half of one that runs up it, so there the way in comes into view a few steps on. She does not see the far sides. Those she learns, and they stay where they are for the run.
- **The drawn line** of day 2 runs along the hedge and ends on the threshold, pointing into the gap.
- **The tint on the curb** of the streets her routes use, on every later day, includes the street of the way in.
- **Her thought.** One new thought, with the arrow, since it names a way to go (inbox #2393 in jolly-otter): when she stands beside a hedge on a side with no way in, on a park the day's routes go to, the cloud shows the gateposts and the arrow points along the sidewalk to the nearer way in. The words: "I can't get through the hedge. The way in is around the corner." At most once a day, and never on a side where the way in is in view, so that she is not showered with it (inbox #2040 in dappled-hawk).
- **No danger sign.** A hedge is scenery and gets no cue of the danger vocabulary.

## 6. The numbers

Three probes on generated cities of today's size. Each lays the hedge itself, as blocked tiles handed to the map's own floods.

**How much longer her way gets** (`fable/zz_hedged_parks.out.txt`, 40 cities; the 17 parks there that no tutorial walk uses):

- The shortest walk from her door onto the lawn grows by 3 tiles with two facing ways in, every time. With two at a corner it grows by 3.5 on average and 12 at most. That is 4 percent of the walk on average.
- The walk to every other calm area grows by nothing (339 areas).
- From the cell where a route ends today to the nearer way in is 3.9 tiles on average, 5 at the median, 11 at most (`fable/zz_hedged_route.out.txt`, 1,165 routes to the 47 parks the rule hedges). A route to one of the 17 parks is 128 tiles long at the median. At her walking pace (`Tuning.WALK_SPEED`, 92 px a second) 5 tiles take under two seconds.

**What happens to the calm areas a day reaches** (`fable/zz_hedged_route.out.txt`, 40 cities, 14 days, the 47 parks the rule hedges, 607 days of a hedged park):

- **Under today's rules a hedge does not work.** Routes end at a park's corner and roadblocks stand in the park's own streets, between the corner and the middle. With two ways in, her door no longer reaches the park on 179 of the 607 days; with four ways in on 60; with one on 314.
- **With the stretch from the corner to the way in kept clear, none is lost**: 0 of 607, for every variant. The calm areas reached a day are then the same as without hedges on each of the 14 days (8.9 on days 1 to 7, down to 4.9 on days 13 and 14).
- **What that costs in roadblocks**: 639 of the 129,339 planned stand on such a stretch, half a percent. They stand there on 472 of the 607 days, so on most days one roadblock beside each hedged park moves or goes.
- **No day of 560 reaches fewer than two calm areas**, with or without the stretch kept clear.

**What the probes do not measure.** They keep today's routes and add the stretch; the built rule grows the route to a corner of a side with a way in, which can be another corner, and that is measured when it is built (step 4). They say nothing of what stands inside a park or of a chase. They ran on blocks of 8; the bigger city has the same lattice of blocks with longer sides.

## 7. The steps

One mechanism a pull request. Steps 1 to 7 can be built on today's city; steps 3 to 7 are tested on a test city with one hedged park, and no generated city has a hedge until step 9.

| | Step | Files | Waits for |
|---|---|---|---|
| 0 | **The picture for the player** (section 9, the first fork) | `docs/evidence/`, a copy of the arranged picture's script | nothing |
| 1 | **No route goes through a park** (the entry rosy-swan). First, because after it a hedge can only change where a route ends, never break a route on its way elsewhere. | `src/routes/route_tree.gd`, `src/routes/closure_planner.gd`, perhaps `src/city/city_generator.gd` | nothing; it is its own entry and does not wait for the forks |
| 2 | **The edge of a calm area says where a route ends**: `CalmEdge.ends()`, one `CalmEdge` for each calm area held by the map and handed in. No behavior changes; the probe `tests/probes/route_ends_at_park.gd` prints the same before and after. | `src/routes/calm_edge.gd`, `route_tree.gd`, `tutorial_route.gd`, `src/city/city_map.gd`, `docs/CITY.md` | the first fork |
| 3 | **The hedge stands**: the layout stores it, the posts record blocks it, `CalmEdge` answers `is_hedged()`, `ways_in()` and `free_ground()`, the city draws it plainly, a test city has one. Tests: no step through it, no lunge across it, sight and noise pass, a save keeps it. | `src/city/block_layout.gd`, `city_map.gd`, `city.gd`, `src/routes/calm_edge.gd`, the route rig under `src/dev/`, `docs/CITY.md`, the city skill | step 2 |
| 4 | **A route to a hedged park ends at a way in**, and roadblocks keep clear of both thresholds. The second probe of section 6 becomes a kept probe that must print no lost day. | `src/routes/route_tree.gd`, `calm_edge.gd`, `tutorial_route.gd`, `route_source.gd`, `seal_planner.gd`, `src/events/model/street_rules/route_line_rule.gd` | step 3 and the second fork |
| 5 | **What stands in a hedged park stands inside the hedge** and off the ways in. | `src/events/model/calm_areas.gd`, `dawn_phases/dawn_ambient.gd`, `mast_sites.gd`, `src/city/park_people.gd`, `city.gd` | step 3 |
| 6 | **The fence of a shut park closes the ways in.** | `src/routes/park_closure.gd`, its drawing in `src/city/city.gd` | step 3 |
| 7 | **Her thought at a hedge.** | a new watcher under `src/player/hints/`, `src/ui/texts.gd` | step 4, and the entry feathery-sparrow (his thought gives a player who follows the line time to act), where the arrow in her thoughts is built |
| 8 | **The hedge, the gateposts and the paths drawn** at the bigger city's scale. | the park's art, with the bigger city's street furniture (step R1 of the entry sandy-penguin, the city drawn and modelled at people's scale) | the bigger city's art |
| 9 | **The generator hedges the parks**: the rule of section 1, the sides rolled from the seed, a check that both ways in of every hedged park are reached from her door. Measured again on the bigger city before it merges. | `src/city/city_generator.gd`, `docs/CITY.md`, `tests/probes/` | steps 4 to 8, the bigger city's switch (pull request G of sandy-penguin), and the third fork |

**Why step 9 waits for the bigger city.** A hedge takes the outer ring of the lot. In a block of 10 tiles that leaves 8 by 8, which is a park of today, so every number tuned on today's parks holds: how many dangers shut a used park, where its people stand, how long she needs there. In a block of 8 it leaves 6 by 6, 44 percent less, and each of those numbers would be tuned once for a city that is about to be replaced. Today's parks also have no paths, so a gap would have nothing leading to it.

## 8. What was weighed and set aside

- **Four ways in, one a side.** It changes three tiles of walking and no choice.
- **One way in.** One thing shuts the park, and under today's roadblocks it is cut off on 314 of 607 days.
- **Three ways in.** One closed side is too little to plan round, and it is no simpler to build than two.
- **Ways in at the corners.** A route would end where it ends today, which keeps the player's note on where a route ends to the letter. But the paths of the park she liked come in at the middle of the sides, and a corner is seen from two streets, so the hedge would hide less and ask less. It is an option of the second fork.
- **The hedge as a new kind of ground tile.** The sight line treats every tile nobody can walk as a wall, so a hedge tile would shield noise and sight unless it got an exception; the repaint of a park's ground at each dawn (`CityMap.repaint()`) would have to step round it; every table over the tile kinds would grow. The posts record already means exactly what a hedge means.
- **The hedge as a physics body only.** The floods that guarantee a day work on tiles and would not see it.
- **A hedge that blocks noise or sight.** Section 3.
- **A hedge she can push through slowly.** Then it is costly ground, not a wall, and "only enter in a few places" (inbox #2388 in jolly-otter) no longer holds.
- **A gate that opens and closes.** A second state to learn, and the fence already is the closed state.
- **Hedging day 1's park.** Section 1.
- **Hedging the park with the swing.** The police would tape two gaps where today they tape a whole edge, which changes how long she has on day 12. It fits the story of that day and is worth its own entry once hedges are in.
- **Hedging parks of several blocks, forests and quiet squares.** The player's words are about parks, a zone's edge is three times as long and crosses the streets it swallowed, and a forest or a square has no hedge in any picture.
- **Moving the swing off day 2's park** so that every city has a hedged park. It would change day 12 in a quarter of all cities to serve the 26 of 200 that have no hedge.
- **Switching it on in today's city.** Section 7.

## 9. For the player

Searched in the playtests and the records: hedge, gate, entrance, fence, cut through, way in, park. Their words settle these, and they are not asked:

- No route goes through a park (inbox #2390 in jolly-otter); the entry rosy-swan builds it.
- A used park is shut by what is placed in it, and a fence stands once a run (PLAYTEST-140 8).
- Fun first, then a world that keeps working the way she learned it, realism last (inbox #2389 in jolly-otter). Read as: the hedge stands from day 1, and it need not block noise. My reading.
- A thought that names a way to go shows the arrow (inbox #2393 in jolly-otter).
- A walled calm place has two entrances (PLAYTEST-24 1, said of courtyards). Read as leaning toward two ways in. My reading; their words are about courtyards.

Three forks are left.

### hedged-parks-picture

- **Question:** do you want parks with a hedge that blocks and two ways in, as these pictures show? (blocks steps 2 to 9 of the hedged parks; the rule that no route goes through a park does not wait)
- **Context:**
  - **Your words:** "are the hedges blocking? That might give a twist to some parks because you can only enter in a few places." (inbox #2388 in jolly-otter). You said it as an idea, so the pictures come before any building.
  - **Today** the game has no hedge. The low hedge you saw was drawn into the arranged picture only, and she walks into a park from any side.
  - **The pictures to make**, from the arranged picture of the four blocks, at the game's size:
    1. A park with a hedge a full tile thick and two ways in with gateposts, seen from across the street on a side that has a way in.
    2. The same park seen from a corner, with one side that has a way in and one that has none.
    3. The park as it is today, with no hedge, beside it.
  - **What they cost:** a change to the script that models the arranged park (a thicker hedge, two gaps, paths only to the gaps, gateposts) and three renders. One short task, one pull request with the pictures in it, no game code.
  - **What the twist is:** a park gets two doors and two closed sides. A noise at one door sends her round the block to the other, and nobody on foot reaches her through the hedge. Her walk gets 3 tiles longer; no day loses a calm area (measured over 40 cities and 14 days).
  - **Yes** (my pick). Costs: nine steps, of which the last two wait for the bigger city.
  - **No.** Costs: nothing; the hedge stays a drawing that does not block, and the picture of the bigger city's park should then draw it lower or leave it out, so that it does not look like a wall.
  - **My pick:** yes, after the pictures. It is the one change that makes how she enters a park part of her route.
  - **You:** 
  - **Me:** 

### hedged-park-route-end

- **Question:** does the route to a hedged park go on along the hedge to the way in? (blocks step 4, a route ends at a way in, and everything after it)
- **Context:**
  - **Your words:** "route calculations should stop when they touch a park. a street adjacent to a park is not on a route. right now including the street makes a weird day 1 tutorial where the camera moves away at first and then alongside the park." (inbox #1950 in lilac-koala).
  - **What collides:** a route ends at a park's corner today, as you asked. The ways in of a hedged park are in the middle of its sides, where the park's paths come out, so from the corner she walks up to half a block along the park's street to get in.
  - **Measured** over 40 cities and 14 days: if the route stops at the corner, roadblocks in the park's own streets cut the park off on 179 of 607 days.
  - **Option 1, the route goes on to the way in** (my pick). It runs along the hedge for up to 5 tiles, and no roadblock stands on that stretch. Costs: your rule gets an exception, half a street beside a hedged park; day 2's drawn line runs along the hedge of the new park in three cities of four. Day 1's park has no hedge, so the walk your note was about does not change.
  - **Option 2, the ways in are at two corners.** The route ends where it ends today and your rule stands as written. Costs: the park's paths come in from the corners, not from the middle of the sides as in the picture you liked; a corner is seen from two streets, so less is hidden and the twist is smaller.
  - **Option 3, the route stops at the corner and she finds the way in.** Costs: the roadblocks still have to keep off the stretch or the park is cut off, so this is option 1 without the line and the tint that show her the way.
  - **Changing it later** between 1 and 2 means redrawing the park's paths and moving every hedge's gaps; between 1 and 3 it is small.
  - **My pick:** option 1. Your note's reason was a walk beside a park she could step into at once. Beside a hedge there is nowhere to step in, so the walk along it is the way in. That is my reading and goes past your words, which is why it is asked.
  - **You:** 
  - **Me:** 

### hedged-parks-day-two

- **Question:** does the new park of day 2, the one the drawn line leads her to, carry a hedge? (built on my pick)
- **Context:**
  - **Your words:** "some parks" (inbox #2388 in jolly-otter). Nothing in your words says which.
  - **Counted** over 200 cities. A city has few parks of one block, and the two led walks use two of them.
  - **Yes** (my pick). She meets her first hedge on a led walk, with the line ending at the way in. 174 cities of 200 have a hedged park, 150 of them on day 2. Costs: day 2 teaches one more thing, and its line gets up to half a block longer.
  - **No, only parks no led walk uses.** 86 cities of 200 have a hedged park; in the other 114 she never sees one. She meets her first hedge on her own, from day 3. Costs: most runs never show the twist.
  - **Changing it later** is one rule in the generator; the cities' hedges move and nothing else does.
  - **My pick:** yes.
  - **You:** 
  - **Me:** 

## What I am least sure of

- **Whether the twist is worth nine steps.** Its measured cost is small and its value is in two things no probe here measures: a danger at a way in, and a chase round a hedge. The pictures can show the first and not the second.
- **A chase into a park with two doors.** One pursuer cannot hold both. Two can, and so can a pack. I have not read every row that chases to see which of them can follow her onto a lawn, and the events skill's contracts on what a pursuer owes her are not checked against a place with two exits.
- **Day 2 with a hedge.** The line then runs beside a park for half a block, which is what the player called weird on day 1, though there it was beside a park with no hedge.
- **The route grown to another corner.** The probes add the stretch to today's routes. The built rule may bring a route in at a different junction, and how much longer that makes it is not measured.
- **26 cities of 200 have no hedged park.** I let that stand.
