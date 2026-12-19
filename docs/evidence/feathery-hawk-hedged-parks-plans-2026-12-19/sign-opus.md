# The Opus planner on merged-plan.md

**I sign the plan with the five changes below.** Each has its text ready to paste. Everything not named here I have read
against my critique and the code and sign as it stands.

## Signed as written, of what is new

- **Day 2's gap side follows its line** (section 2, point 4). The walk is laid before anything else in the city and knows
  its park street (`TutorialGround.Walk.park_street_key()`), so nothing goes round in a circle. h5 holds: 4 tiles at
  blocks of 10, in all 70 cities.
- **The thought waits for the hedge's art.** Its cloud shows the gateposts as the street draws them, and no city in the
  game has a hedge before step 8, which waits for both. Waiting costs nothing. Its arrow needs change 4.
- **The fence reads the ways in from step 2**, with change 1.
- **The rule built in step 3 and switched off**, with change 2.

## Change 1: the edge is made once, so it must not read what a block is that day

`CalmEdge.of()` finds the edge from tiles that are calm today (`Tile.is_calm()`). It is made anew for each day's tree
now. Made once and kept, it would be empty for a park first asked about on a day it is requisitioned, as in a saved
scene of a late day. The fence does not have this fault: it asks only where she can stand. And the fence needs its runs
by side and in order, since `ParkClosure.SIDES` says that order is load-bearing for the drawing.

**Section 3, after "made once by the map and handed to whoever asks.", add:**

> Since it is made once, it reads only what never changes in a run: the area's rect and the city as built
> (`CityMap.is_walkable()`), never whether a tile is calm that day. Its four sides are every tile of the rect's edge,
> hedge or not. Each way in gives its gap tiles by side, so that the fence gets the same runs in the same order as today.

**Section 4, step 2, Proof, add:** "the edge of a park is the same on a day it is open and on a day it is requisitioned;".

## Change 2: the setting has to be handed in, the hedge laid before the blockers, and the saves dropped

- A constant in `Tuning` cannot be switched on by a probe, and steps 3 to 5 rest on probes that do so.
- `CityGenerator._attempt()` records the posts before the swing's park is chosen, and the rule needs that choice. Dead
  ends and big buildings are then accepted against the city, so the hedge has to stand before them.
- A save builds its city again from the seed. `GameSave.FORMAT_VERSION` is raised "when the city a seed generates
  changes". If step 8 comes after the bigger city's switch, a run begun before it would find hedges round its parks.

**Section 4, step 3, "Step", replace "(switched off by one setting)" with:**

> (one setting, off: an argument of `CityGenerator.generate()` whose default is the number in `Tuning`, so a probe hands
> in "on" and the game does not). The hedge is laid when the swing's park is chosen and before the hard blockers, and the
> posts are recorded again, so that dead ends, big buildings and `_validate()` all judge the city with its hedges

**Section 4, step 3, Proof, replace "a save keeps it" with:** "a captured city keeps it (`CityMap.capture()`)".

**Section 4, step 8, Files, add:** "`src/autoload/game_save.gd` (the format, since the seeds' cities change)".

## Change 3: the second way in is kept by a way grown for it, not by refusing roadblocks

Refusing is sound in itself: it happens before the roadblock is accepted, as the city skill asks, and if every place on a
street is refused the street gets none (`SealPlanner.plan_day()` does that today), which only adds ground she can reach.
But it cannot hold this promise:

- A single roadblock rarely cuts the gap off. Many do together, so each of a day's many would need a flood of the
  city, where today no roadblock does.
- Roadblocks come last. If the region wall and the closures have cut the gap off already, there is nothing left to refuse.

The game has the right tool: the power station's door is joined to the day's routes by a spur (`RouteTree._grow_a_spur_to()`),
grown first, and every later step keeps off it by the rules it has already. It is needed rarely: both gaps had a route of
their own on 156 of 167 park days.

**Section 4, step 4, Proof, replace "(165 of 167 under the probes' own rule ... never removed afterwards)" with:**

> (165 of 167 under the probes' own rule, which keeps only the walked stretch clear). On a day when no route of its own
> comes to one of the two gaps, the tree grows a spur to it, as it does to the power station's door, with the other gap's
> stretch and threshold taken out of the search. The region wall, the closures, the roadblocks and the day's other bodies
> then keep off it by the rules they have. Where no such way exists the day stands with one kept way in, nothing that can
> end her day may reach that one, and the probe prints how often

**Section 8, replace "a roadblock that would cut the second way in off from her door is refused when placed (step 4)"
with:** "a spur to the gap no route comes to (step 4; the Opus planner's, in place of a refused roadblock)".

## Change 4: the arrow must be true that day

On 19 of 167 park days the day's roadblocks leave no way in within 40 tiles of the back corner. There the thought would
send her along a sidewalk that is shut. A thought that teaches something false is not raised (inbox #2066 in
velvet-kestrel).

**Section 1, "Her thought", add at the end:**

> It is up only when the sidewalk the arrow points along is open today, round its corner and as far as the gap. Where the
> nearer way is shut and the other is open, the arrow points to the other; where both are shut there is no thought, and
> the hints about a shut street do their work.

**Section 4, step 7, Proof, add:** "never along a sidewalk a roadblock shuts;".

**Section 2, point 1, last bullet, replace "the thought is for that place" with:** "the thought is for that place, on the
days a way round is open".

**Section 2, point 1, "One rule she can learn", replace "so the thought's arrow always has one true answer" with:** "so on a
day with nothing in the way the thought's arrow has one true answer".

## Change 5: five panels, not eight, and a shorter question

The player chooses between two parks, and whether such a hedge is wanted at all. That takes the two parks whole, the two
places her route arrives, and one closed corner:

- **The two closed corners are the same view:** hedge both ways and no gap. One panel serves both.
- **C needs no panel.** It is the park with no hedge and changes nothing in play, so a line of words says it.

Fewer than five does not do. Without the arrivals the cost to the player's own rule is not seen; without the closed corner
the worst of the idea is hidden.

**Section 7, replace the table and "One sheet of eight panels, three columns by three rows" with:**

> One sheet of five panels: A and B side by side, twice, and one panel under both.
>
> | | A: the middle of two sides that meet | B: two opposite corners |
> |---|---|---|
> | **1, 2: the whole block** with its four sidewalks | a hedge one tile thick, darker than the lawn, with a lit top and a shadow; a gap of two tiles in the middle of the north and of the east side; a stone gatepost at each end of the hedge at a gap; a gravel path from each gap to the round bed | the same hedge, open at the north-west and south-east corners (the corner tile and the next along each side), with the same gateposts; one gravel path from corner to corner through the bed |
> | **3, 4: where her route arrives**, one screen, with her, the pram and the tint on the curb | at the north-west corner; the tint runs on along the hedge to the north gap, 4 tiles ahead and in view | at the crossing of the north-west corner; the tint ends there, the open corner in front of her |
> | **5: the worst place in either**, one screen | she stands at a closed corner: hedge both ways, no gap in view. In A one corner of the four is like this, in B two are | (the same panel) |

In the sentence on its cost, "eight renders" becomes "five renders".

**Section 7, the question, replace it whole with:**

> ### hedged-parks
>
> - **Question:** should some parks have a hedge she cannot walk through, with only two ways in? If so, A or B in the
>   picture? (blocks everything about the hedges; the rule that no route goes through a park is built anyway)
> - **Context:**
>   - **Your words:** "are the hedges blocking? That might give a twist to some parks because you can only enter in a few
>     places." (inbox #2388 in jolly-otter). Today there is no hedge in the game, and she walks into a park from any side.
>   - **What it gives:** when something stands at one way in, she walks round to the other. She also has to find a way in.
>     The calm places she can reach in a day stay as many as they are (counted over generated cities).
>   - **A, the middle of two sides that meet.** The paths come in from the sides, as in the picture of the four blocks, and
>     one runs north and south for the bench you asked for. The way round is about 5 seconds, 11 at most. Cost: your rule
>     "a street adjacent to a park is not on a route" (inbox #1950 in lilac-koala) gets an exception. The route goes on
>     for 4 tiles along the hedge to the way in. That this is fine beside a hedge is my reading.
>   - **B, two opposite corners.** Your rule stands as it is. Cost: one path from corner to corner and no bench along a
>     north-south path; the way round is about 10 seconds, and at worst 50.
>   - **C, no hedge that blocks.** Parks stay open all round, as today, and are drawn without a hedge.
>   - **Changing it later:** from A or B to C is one setting. Between A and B the parks' ways in and paths are made again.
> - **My pick:** A.
> - **You:**
> - **Me:**

The bushes she walks through leave the question: the plan itself says that a hedge is never only drawn.

## Nothing open between us

I take the sides that always meet, the parks, the object, the order of the steps and the places where the chase and the
dangers are first measured. The merger's readings of my probes are right; I checked each against its output.
