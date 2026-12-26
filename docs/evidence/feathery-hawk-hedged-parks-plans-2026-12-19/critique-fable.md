# Critique by the Fable planner: hedged parks (feathery-hawk)

Read: `plan-opus.md` whole, its probes `opus/h1_ways_in.gd` and `opus/h2_two_routes_and_escape.gd`, and their four outputs. No new probe was run: the two sets of probes disagree on no fact (section 4, point 1). "8" and "10" are the block's side in tiles, as in Opus's plan. "Mine" is `design.md`.

## 1. What I take over from Opus

- **The route tree grown again with the hedge standing** (`HedgedTree` in h1). Mine only added a stretch to today's routes and named the re-grown route as unmeasured. Opus measured it, for gaps in the middle too: no park loses its route, and her walk on the day's streets is 3.3 tiles longer with gaps in the middle of two facing sides (84.1 against 80.8).
- **The numbers at 10** and **the escape** (all 48 ways out whole). Mine ran at 8 only and left the escape to a later step.
- **The game's own record of what a seal blocks** (`EventScheduler.blocked_by()`). Mine drew a disc of 110 px round each seal, which is cruder.
- **A hedge is never only drawn.** An open park is drawn with no hedge, the park of the arranged picture included. Mine did not say this, and without it a hedge means two things.
- **The hedge has a body as well as a place on the posts record.** She moves by physics (`move_and_slide()` in `src/player/stroller.gd`), so the record alone stops the planners and the men who chase her, not her. Mine left the body out. That is a hole in mine.
- **The fence needs no change.** `ParkClosure._entrance_runs()` asks `map.is_walkable(tile) and map.is_walkable(tile + out)`, and `is_walkable()` knows the posts, so on a hedged park the fence stands across the gaps by itself. Mine planned a change there; it shrinks to a test.
- **Why a hedge helps at all**: what closes a street beside a park works, because she cannot step round it over the grass (PLAYTEST-20 1). This is the best reason in either plan, it rests on the player's words, and it holds wherever the gaps are.
- **At most two a city**, the rule that nothing that can end her day reaches into both ways in, one line a day in the run log, and **no new thought** in the first build.
- **Not asking "do you want it" as a blocking question.** The picture goes up first and a no costs nothing in the game. Mine blocked eight steps on it.

## 2. What is wrong in Opus's plan, and the evidence

1. **Its first reason is not the hedge's doing.** "Two whole routes ... each to its own way in" on 323 of 351 park days. In h2 the parks with no hedge already have two routes ending at two different corners on 345 of 345. The hedge takes the second route away on 22 park days at 8 (one route: 6 without, 28 with) and on 9 at 10. The plan says the difference "means nothing" today; it should also say the hedge costs second routes.
2. **By its own measure the corners give almost no decision either.** "Steps lost by walking to the nearest corner first", two opposite corners, at 8: none lost on 281 of 295 park days, 0.9 tiles on average. At 10: none lost on 142 of 147. That is a cost on one day in twenty for a player who ignores the tint on the curb, not a choice between two things she sees. And at a closed corner left and right are the same length, so nothing there picks one.
3. **A closed corner is a dead end too often.** No way in within 40 tiles: 35 of 1,196 corners at 8, 29 of 616 at 10. Half the corners are closed, so at 10 that is 29 of 308, almost one closed corner in ten. Gaps in the middle of two facing sides: 17 of 1,196 at 8.
4. **Most of what it hedges is not a park.** 20 of its 28 candidates are woods. The player's word is parks (inbox #2388 in jolly-otter), section 5 describes a lawn and a gravel path, and no picture shows a hedge round a wood, dark on dark under the trees. "Woods get hedges as parks do" is listed as told, not asked; it widens what they said and belongs in the picture.
5. **The path from corner to corner goes against the same note.** "No plan holds those paths; only that picture does." The entry dappled-gecko (a bench along a path that runs north and south) does: it was filed from the same note for paths that run north and south, and says "The parks of the bigger city have a path in from each side". A diagonal path has no bench in either direction.
6. **Its question blocks more than step 5.** Corner or middle decides whether a route is led on along the park, which is its own `HedgedTree`'s `mid` mode with other bars, and whether seals keep off a gap. That is step 4, and it is step 2 as well as long as the interface is `end_cells_at(box)`, which cannot name an end in the middle of a side.
7. **Step 4 is several mechanisms in one pull request**: the layout and the ring, the body, three placement rules, the margins of the park's people and trees, and the log. The brief asks for one mechanism each.
8. **The hedge is 20 px deep on a ring 32 px deep.** The planners count the whole tile as taken and she can stand on the inner 12 px. Harmless, but on a phone a deeper band reads better as a wall (section 4, point 3), and at a full tile the body, the picture and the record are one shape.

## 3. What is wrong in mine, in its light

1. **My choice was claimed, not measured.** Three tiles more is a cost. I wrote that "which door" is a route choice and measured nothing that shows it. Opus's question, whether it matters where she arrives, is the right one, and for gaps in the middle of two facing sides the answer is no: every corner is 5 tiles from a gap.
2. **Rolling two sides that share a corner was a mistake.** h1 at 8: 68 of 1,196 corners with no way in within 40 tiles, four times the 17 of two facing sides; only two corners of one side are as bad, at 69. It goes.
3. **Rolling the sides at all was a mistake for what she sees.** With gaps on the sides that run up the screen, the gap is out of view from the corner. I noted it and did not act on it.
4. **Day 2's park.** With gaps in the middle, its drawn line would run along a park for half a block, on a taught walk, which is what the player's note on day 1 was about (inbox #1950 in lilac-koala). I asked it as a question built on my pick; it should not be in the first build with middle gaps.
5. **The fence step, the missing body, the thought, the blocking question**: section 1.
6. **Nine steps.** Too many once the fence and the thought are gone.

What stands in mine: the hedge's place on the posts record (Opus chose the same, for the same reason); that a hedge with middle gaps does not work unless the route is led on (179 of 607 park days cut off otherwise), which Opus's plan gives as a reason in words and my probe measures; `ends()` as an interface that holds for either place of the gaps; the split into one mechanism a step.

## 4. The five points

**1. Middle of two sides, or two opposite corners.**

- **The two measures do not disagree.** Opus's own lines give the three tiles: from her door on empty streets 78.9 with no hedge, 81.9 with middle gaps on two facing sides, 82.0 with opposite corners. "Changes nothing about the route" is the spread between the best and the worst corner: 0 for the middle, 6 for the corners (8 at 10). Both are true.
- **Whose measure asks the right question:** Opus's, for where she arrives. But its answer for the corners is also close to nothing (section 2, item 2). Neither plan measured a choice she can see, because the choice in both comes from the same things: two doors on different streets, what stands at them, and a street closing that now holds.
- **What she can see is set by the screen, 20 by 11 tiles.** A corner gap is in view from its own junction and from no other: the next corner is at the screen's edge or beyond. A gap in the middle of a side that runs across the screen is 5 or 6 tiles from either corner of that side, so it is in view from there. Put the two gaps on the north and south sides of every hedged park, and from each of the park's four junctions she sees one way in. The rule she learns is "the way in is on the top or the bottom side", and the path between them runs north and south, where the player asked for benches.
- **What the corners have that the middle has not:** the player's rule on where a route ends holds to the letter; seals need no new rule (both ways in lead home on 298 of 299 park days, against 276 of 299 for the middle); less to build.
- **My position now:** middle gaps, always on the north and south sides, no roll. It gives up the spread, which is worth little by Opus's own count, and takes the arranged picture, the benches and a way in that is in view. It costs an exception to inbox #1950 in lilac-koala on ordinary days, four or five tiles along a hedge.
- **This is the one thing only the player can choose.** Each pick stands on words of theirs: the picture they liked and the benches on one side, where a route stops on the other. Section 5 says which picture lets them.

**2. Which places.**

- **Take over:** at most two a city; never day 1's park, never the swing's park.
- **Day 2's park:** out of the first build if the gaps are in the middle (section 3, item 4). If the player picks corners it can come in at no cost, since its open corner can be the one the taught walk already ends at.
- **Woods:** only if the picture shows that a hedge reads round a wood. Counted over 200 cities (`fable/zz_hedged_kinds.out.txt`): parks alone, 86 cities have a hedge; parks and woods, 162; parks with day 2's park, 174. So parks alone leave more than half of all runs without the twist, and something has to be added. Which of the two is for the player, on the same picture.

**3. Whether a closed side or corner reads as "go round" on a phone.**

- Neither plan has a picture, and both say the picture decides. What can be said before it:
- **A closed corner shows hedge in both directions and no gap in view.** The game already has a park that is shut all round, the fenced one. Opus names this as its third doubt, and I agree it is the corner plan's weakest point.
- **A closed side with gaps on the north and south** shows an unbroken hedge up and down the screen, and either corner she walks to shows a gap 5 tiles on.
- **Size.** On a phone held sideways, with 20 tiles across the screen, a tile is about 6 mm. A hedge 20 px deep is under 4 mm; a full tile is a band she cannot miss. A gap at a junction sits among the curb, the crosswalk and the signal; a gap in the middle of a side sits in a clean band. That is my reading and no measurement.

**4. rosy-swan's rule (no route goes through a park).**

- **The fact, from h2:** the last-resort search that may cross a park ran 0 times in 24 cities at 8 and 16 at 10, and no route cell lies on a park the route is not going to. The rule already holds in these cities; its step changes nothing in play there.
- **Agreed:** it lands before any hedge is on the map, because the route tree plans with the posts left open and is kept off a park only by its own bars.
- **Not agreed:** Opus puts it behind the `WaysIn` change because both write `route_tree.gd`. It is its own entry and is wanted whether or not hedges are; it should not wait behind a change that is waste if the player says no. rosy-swan first.

**5. What is built before the bigger city.**

- **Agreed:** the picture; rosy-swan's rule; the object that owns the ways in, with every city and day unchanged; the hedge on the map with no generated city carrying one, tested on a made city. Switching it on and its art wait for the bigger city, because at 8 the hedge leaves 6 by 6 tiles of lawn.
- **Order I propose:** the picture and rosy-swan now. Then the object that owns the ways in, with `ends()` (a cell to stop on and the cells walked to it) in place of `end_cells_at(box)`, so that it does not wait for the player's answer. Then, after the answer, one step each: the hedge on the map (layout, ring, body); where a route to it ends; what the day may stand at a way in; the margins of what stands inside. Then art, then the switch.

## 5. What stays open between us

1. **Corners or the middle** (point 1). For the player. **The picture:** one sheet at the game's size from the arranged picture's scripts, the same park of 10 tiles four times with her and the tint on the curb in each: middle gaps seen from a junction, where one gap is in view; middle gaps seen from across the street on a closed side; corner gaps seen from an open corner; corner gaps seen from a closed corner. A fifth view shows a wood with the hedge, for point 2. Opus's plan already has three of these; the two it lacks are the closed side and the wood.
2. **Woods, day 2's park, or fewer cities** (point 2). Follows from the same sheet.
3. **How deep the hedge is**: 20 px or a full tile.
4. **Whether seals keep off a way in that no route uses.** Opus refuses a seal that leaves a park without a way in that leads home; mine keeps seals off both. With corners neither is needed often (298 of 299). With the middle it matters on 23 of 299 park days.
5. **One run nobody made:** middle gaps on the north and south sides at 10 (`H_BLOCK=10 H_KINDS=open,mid2opp` with the sides fixed). It is not a disagreement on a fact, so I did not run it. It should run before the two of us sign a plan with middle gaps.
