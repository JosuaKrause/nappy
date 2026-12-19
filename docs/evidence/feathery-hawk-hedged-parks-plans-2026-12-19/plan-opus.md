# Hedged parks with two ways in (feathery-hawk): the Opus planner's design

**In short.** Up to two parks of a city have a low hedge all round that she cannot walk through, open at two opposite
corners. The day already plans two routes to most parks; with the hedge they end at two different ways in, so which
route she takes decides which side of the park she is let in at, and out of. The hedge is a fixed thing of the city,
there on every day of the run. The steps that change nothing in play can be built now; the hedges are switched on with
the bigger city.

Words used below:

- **a way in**: a gap in a hedge, the ground she steps through, and the two sidewalks outside it.
- **the box**: the square where two streets cross.
- **the end cell**: the piece of sidewalk beside a box where a planned route to a park stops today.
- **a seal**: what the day stands across a street that is on no route (a crash, a fallen tree, barriers).
- **the posts record**: the map's list of tiles a permanent solid stands on. It holds the bollards of the pedestrian
  streets and the footing of a fountain or statue today (`CityMap.post_tiles()`).

Numbers are from two probes, h1 and h2, kept with their outputs in `opus/` beside this file. "8" is today's city (blocks
of 8 tiles), 24 cities and days 1 to 14; "10" is blocks of 10 with the road three tiles wide on streets up the screen,
16 cities, on today's generator.

## 1. Which parks, and why it is a decision

**Which:** a park or a wood (the game's `PARK` and `FOREST`) that fills one block and is not

- the park of day 1's or day 2's taught walk. Both walks teach "go to the park", and the entry proposes day 1's stay
  open;
- the park of day 12's swing. The police close it round its edge with her in it (inbox #666 in azure-puffin), which is
  a scene of its own;
- a park of two or four blocks, a quiet square or a courtyard. A courtyard already is a place with one entrance, and
  gets its second from its own entry (minty-bunny).

**How many:** all that qualify, at most two. At 8 that is 26 parks in 24 cities: none in 5 cities, one in 12, two in 7.
Most of the candidates are woods (20 of 28). Parks proper alone would give one city in three a hedge.

**From which day:** the first. A hedge that appeared on a later day would move ground she has learned, and the city's
rule is that no change of a block's use moves a tile she can walk on. In practice she meets one from day 3, when the
taught walks are over.

**What it does to the route.** Three things, the first being the reason to build it:

1. **Two whole routes instead of one place.** The day grows up to two routes to each park. With ways in at opposite
   corners, both exist on 323 of 351 park days (92%; 186 of 200 at 10) and on every one of those days they end at
   the two different ways in. Today that difference means nothing, since the lawn is open all round. With the hedge the
   choice at her door is also the choice of the corner she arrives at.
2. **At a closed corner she chooses left or right.** Both ways in are then one block away, along different streets, and
   that is always so, which she can learn: a closed corner means both next ones are open. What stands on the two streets
   decides. (On 35 of the 598 closed corners measured at 8, the day had shut both streets and she has to turn back.)
3. **What closes a street beside a park works.** Today she steps round it over the grass, which the player named as the
   fault (PLAYTEST-20 1). Beside a hedge it stops her.

On the way home the same holds the other way round: she leaves at the corner that suits the way back, or at the one
nobody is standing at.

**What it does not do, said plainly.** It costs few steps: 3.8 tiles more from her door at 8 and 2.4 at 10
(section 6), about a second of walking. And nobody has to go to a hedged park: 6 to 7 unused calm places are in reach on an average day.
It is a twist on some days and not a new pressure on every day, which is what the player's words ask ("might give a
twist to some parks", inbox #2388 in jolly-otter).

**Variants that do nothing to the route, dropped:** a way in in the middle of all four sides, and one in the middle of
two opposite sides. Every corner of the block is then the same 5 tiles from a way in, so the side she comes from does
not matter: the difference between the best and the worst corner is 0 on all 299 park days measured.

## 2. The ways in

**Two, at opposite corners of the park.** Which pair is drawn from the city's seed and the block, without touching the
generator's own draws, so no other thing in the city moves.

**How wide:** the corner tile and the next tile along both sides, so 64 px along each sidewalk. Between the two ends of
the hedge it is 62 px at the narrowest; the pram needs 28.

**Why the corner and not the middle of a side**, against the brief's hint and the arranged picture:

- A route to a park stops at the box and never runs along the park, which the player asked for (inbox #1950 in
  lilac-koala). A way in at a corner is where the route stops. A way in mid-side would need the route led on along the
  park's street, against those words.
- The streets beside a park are sealed near their middle, which is just where a way in mid-side would be.
- It opens on two streets, so one closed street never shuts it.
- She sees it from the box, where she chooses.

The cost is that the arranged picture shows paths from the middle of each side. No plan holds those paths; only that
picture does. A hedged park has its path from corner to corner instead. This is the one fork for the player (section 9).

**Two is the least.** With one, a single danger shuts the park with her in it, and the player asked for two entrances to
courtyards too (PLAYTEST-24 1).

**What holds with the hedge standing:**

| Guarantee | How it holds | Measured at 8 |
|---|---|---|
| two calm places in reach | the hedge shuts none off | unused places in reach: mean 6.5 with and without; under two on 3 of 266 days in both, so not the hedge's doing |
| a route ends at a way in | a route to a hedged park may start only at the cells outside a way in | no park lost its route, 0 of 299 |
| nothing shuts the park | each way in opens on two streets; a check at dawn (below) | both ways in lead home by themselves on 298 of 299 park days, one on 1, none on 0 |
| she can get out | the three rules below | |

**Three rules for what the day stands there**, each a check when a thing is placed, never a repair afterwards:

1. Nothing with a body stands on a way in, on the two tiles inside it, or on the sidewalk tiles outside it.
2. Nothing that can end her day reaches into both ways in of one park. They lie about 11 tiles apart at 8 and 14 at 10,
   so this refuses almost nothing.
3. A barrier, a seal or a wall is refused where it would leave a hedged park without a way in that leads home by itself.

A man chasing her comes in by one way in; the other is free. She can be caught there as anywhere, but by him and not by
the hedge.

## 3. The hedge as a thing

**A permanent solid on the posts record**, beside the bollards and the fountain's footing. 20 px deep from the park's
edge, all round except at the ways in, about 1 m high. The body is exactly the foot of the picture. The record counts a
tile as taken when a solid covers its middle (16 px in), so the park's outermost ring of tiles is taken and every
planner sees the hedge where she bumps into it.

| | |
|---|---|
| her, and anyone on foot | stopped |
| cars | stopped |
| somebody chasing her | stopped; he goes round where his row can, otherwise he is held at the hedge |
| his noticing her, and his lunge | stopped: both need ground he could run straight across (`clear_line()`), as with a fountain today |
| her view | not stopped: it is low |
| noise | not stopped: `wall_between()` leaves the posts out |

So a hedged park is harder to get into and shelters her from the men on the sidewalk, but not from noise. That is its
good side, and it comes with the record; nothing has to be added for it.

**The fence of a shut park is another mechanism and stays one.** The fence belongs to one act and shuts the ground; the
hedge belongs to the city and shuts nothing. They share only the ways in: on a hedged park the fence stands across the
two gaps, which its code does by itself, since it stands where walkable ground lies on both sides of the edge.

**A hedge is never only drawn.** The arranged picture has low hedges round the park in front of her home. If some hedges
block, a hedge that does not is a lie about the rules. So an open park is drawn without one.

**What the hedge takes:** the outer ring of the lawn. At 8 that leaves 6 by 6 tiles of 8 by 8; at 10 it leaves 8 by 8,
as much as a whole park today. This is the main reason to wait for the bigger city. How fast the baby falls asleep is
set by the number of blocks and does not change.

## 4. One object for the ways in, and who asks it

`WaysIn` (in `src/routes/`), one for each calm area, made by the map when its tiles are known and handed to whoever
asks:

```
openings() -> Array[Opening]        # each: its tiles inside, its tiles outside, its two streets
is_way_in(tile) -> bool             # an edge tile she can step onto from outside
end_cells_at(box) -> Array[Vector2i]   # where a route stops at that box; empty at a closed corner
```

An open park is one opening all round; a courtyard is its archway; a hedged park is two gaps. A reader never asks which
kind it has. `CalmEdge` keeps its other question, which streets run along the park, because those stay off every other
route whether there is a hedge or not.

| Reader today | What it asks afterwards |
|---|---|
| `RouteTree`: where a route to the area starts; `CalmEdge.end_cells_at()` | `WaysIn` |
| `RouteTree`: which streets and boxes are the park's | `CalmEdge`, unchanged; a closed corner's box stays barred |
| `TutorialRoute`: its park's end cell | `WaysIn`; its parks are never hedged, so the answer is today's |
| `ClosurePlanner`: the streets an area is entered from, never closed | the streets of the openings; with opposite corners that is all four, as today |
| `SealPlanner`: keep seals off the end cell | the tree's end cells, unchanged |
| `ParkClosure.fence()`, and `ParkCordon` through it | unchanged (section 3); the cordon never meets a hedge |
| `NarrowTargetPool` (task places), `MastSites`, the rule that keeps noise off unused calm | unchanged: they ask about the ground |
| `DawnSpoilers` (dangers in a used park) | stands nothing by rules 1 and 2; its grid is over tiles she can stand on |
| `ParkPeople`, the squirrels, the park's trees in `City` | their margin from the edge grows by the hedge's 20 px |
| `FinalePlanner` (the escape's two ways out of the city) | unchanged: it searches ground that already knows the posts |
| anyone chasing her, the red arrow's search, the walking test rig | unchanged: they see the posts |
| the developer's route line (`route_lines.gd`), its last step onto the lawn | `WaysIn` |
| the run log and its map | one line a day for each hedged park: its block and its two corners |

**Where it is kept:** `BlockLayout` holds the hedge's open corners, as it holds the fountain's footing, and saves them
with the rest of the city; `CityMap.index_posts()` puts the ring on the record.

## 5. How she knows

- **The hedge** is a dark green band at the edge, with a lit top and its own shadow, unbroken along a side. She meets
  its long side, so it reads as a wall of leaves and not as bushes.
- **A way in** is a break at the corner with the light gravel of the path running out to the sidewalk, and a stone post
  at each end of the hedge. The path runs from one way in to the other, so seeing one tells her where the other is.
- **From where:** a screen shows 20 by 11 tiles. From a box beside the park she sees that corner whole, 5 to 10 tiles
  before she reaches it. The next corner is 10 tiles on: at the edge of the screen along a street running across, out of
  view along one running up. So a closed corner has to say where to go by the rule that both next ones are open, and an
  open one by its path, which leads to the other.
- **The tint on the curb**, the only cue that leads to a calm place, ends at the box of the corner she arrives at. With
  a hedge that is always an open corner.
- **The red arrow** points to tasks and never to parks; where its way passes a hedge it goes round.
- **Her thoughts:** none added. A picture that has to be explained has failed; the pictures of steps 1 and 5 are judged on that.

## 6. The numbers

Two ways in at opposite corners, against no hedge:

| | 8, no hedge | 8, hedged | 10, no hedge | 10, hedged |
|---|---|---|---|---|
| unused calm places in reach, mean a day | 6.5 | 6.5 | 6.1 | 6.1 |
| days with fewer than two | 3 of 266 | 3 of 266 | 3 of 168 | 3 of 168 |
| from her door to such a park on the day's streets, tiles: mean (middle value, longest) | 80.8 (77, 119) | 84.6 (82, 135) | 88.3 (83, 144) | 90.7 (85, 165) |
| from a corner of the block into the park, streets empty | 2 | 2 at an open corner, 8 at a closed one | 2 | 2 and 10 |
| corners with no way in within 40 tiles on the day's streets | 0 | 35 of 1196 | 0 | 29 of 616 |
| such parks with no route | 0 | 0 of 299 | 0 | 0 of 154 |
| park days with two routes, each to its own way in | (345 of 351 with two routes) | 323 of 351 | (195 of 200) | 186 of 200 |
| park days on which both ways in lead home by themselves | | 298 of 299 | | 154 of 154 |
| days such a park is the nearest unused calm place | not counted | not counted | 31 of 168 | 28 of 168 |

The days counted are those of cities that have such a park: 19 of 24 at 8, 12 of 16 at 10. The days with fewer than two
places come from the probe's own assumption on which parks she has used, and are the same without a hedge.

**The kinds compared at 8**, tiles from her door on the day's streets, and what it costs to walk to the park's nearest
corner without looking:

| Ways in | from her door | best to worst corner | park days on which that costs steps | no way in within 40 tiles of that corner |
|---|---|---|---|---|
| no hedge | 80.8 | 0 | 1 of 299 | 0 |
| the middle of all four sides | 84.2 | 0 | 0 | 4 |
| the middle of two opposite sides | 84.1 | 0 | 0 | 3 |
| the middle of two sides that meet | 86.4 | 9 | 6 | 10 |
| **two opposite corners** | 84.6 | 6 | 14 | 4 |
| two corners of one side | 84.6 | 6 | 37 | 7 |

Two corners of one side punish a careless arrival more often. They are not picked, because at a closed corner only one
of them is near: that is a longer walk and no choice.

**The escape:** all 48 ways out are still whole, 0.4 cells longer on average. They stop in a hedged park 14 times and
walk out by the way they came in 12 times.

**What the probes do not measure:** how often a player would choose a hedged park over an open one, and how it feels.
h1 assumes she settles in the nearest unused place. The hedge in the probes is laid on the record by hand, and the
dangers inside used parks were not placed, so rules 1 and 2 are not yet counted.

## 7. The steps

| | Mechanism | Files | Waits on | In play |
|---|---|---|---|---|
| **1** | **the picture** (section 9): no game code | an evidence folder, from the arranged picture's scripts | nothing | nothing |
| **2** | **`WaysIn`**: the readers of section 4 ask it; every city and day comes out the same, checked by fingerprint | new `src/routes/ways_in.gd`; `calm_edge.gd`, `route_tree.gd`, `closure_planner.gd`, `tutorial_route.gd`, `src/city/city_map.gd`, `src/dev/route_lines.gd`; tests | nothing | nothing |
| **3** | **rosy-swan's rule**: the search that may cross a park as a last resort goes | `route_tree.gd`, `closure_planner.gd`'s comment, `docs/CITY.md`, tests | 2, as both write `route_tree.gd` | nothing: the last resort was used 0 times in 24 cities at 8 and 0 times in 16 at 10 |
| **4** | **the hedge on the map**, with the number of hedged parks at 0: the layout, the ring on the record, the body, rules 1 to 3, the margins, the log. Tested on a made city with one hedge | `src/city/block_layout.gd`, `city_generator.gd`, `city_map.gd`, `city.gd`, `park_people.gd`, `dawn_spoilers.gd`, `dawn_ambient.gd`, `tuning.gd`, `src/telemetry/`; tests | 2, 3 | nothing |
| **5** | **its picture**: hedge, end posts, corner-to-corner path, as a family of the bigger city's kit | `art/illustrated/`, its generated table | 1, and that kit's furniture family (M4 of sandy-penguin's plan) | nothing |
| **6** | **switched on**: the number goes to 2 | `tuning.gd`, `docs/CITY.md`, the saved scenes; h1 and h2 run again | 4, 5, and the bigger city's switch (G) | hedged parks |

Steps 2, 3 and 4 can be built and tested on today's city. Step 3 stands before the hedge so that no route is ever planned
in by one gap and out by the other. Step 6 waits for the bigger city, because at 8 the hedge takes too much lawn.

Two things of rosy-swan's entry stay its own: its count of the taught walk and the escape, and what the generator owes a
city that has no other way. h2 found no city, at 8 or at 10, with a planned route over a park it was not going to.

## 8. Weighed and set aside

- **A way in mid-side, with the route led to it**: the player's words on routes beside a park, and the seals there
  (section 2).
- **Two corners of one side**: a detour without a choice (section 6).
- **One way in**: a trap.
- **A hedge she can push through slowly**: a third kind of ground to learn, and a chaser would need a rule too.
- **A tall hedge that stops sight and noise**: it would make the quietest place in the city and hide what waits inside.
- **A hedge only drawn, not solid**: it tells her something untrue.
- **Hedge and fence as one mechanism**: one is for an act, the other for the run; joined, each reader would have to ask
  which it is.
- **Hedges from a later act on**: tiles would move during a run.
- **Hedges round parks of several blocks**: a walk round one is two to four blocks, and these are the places the
  generator promises as somewhere to walk across.
- **The middle of the block's streets as another candidate for the seals, so that mid-side could work**: it moves every
  city's seals for a variant that does nothing to the route.
- **A hint bubble for the first hedge**: the picture has to say it.

## 9. For the player

**Do they want it at all?** Their words are an idea said with interest, and turning it off again is one number. So by
the rule for now (build on the pick and play it, inbox #1831 in dotted-raven) it is not asked as a question of its own;
the picture shows it first, and a no there costs nothing in the game.

**The picture.** Three views at the game's size of one hedged park of 10 tiles, with her in them: from the box at an open
corner; from the box at a closed corner; and the same park with the gaps mid-side, for the question below. It is made
from the scripts of the arranged picture (#2366): its `park()` already models low hedges and gravel paths, so the work is
moving the gaps and the path, adding the end posts, rendering one part and putting the views together. No game code, one
small pull request.

One question, to go up with the picture:

### Where are the gaps in a park's hedge: at two corners, or in the middle of the sides?

- **Question:** Some parks get a hedge that she cannot walk through, with two gaps. Should the gaps be at two opposite
  corners, as built, or in the middle of the sides, as in the picture of the four blocks?
- **Context:**
  - You asked whether the hedges block, since "you can only enter in a few places" (inbox #2388 in jolly-otter). Which
    places is not said. I searched your notes for hedge, fence, gate, way in, entrance, park and calm.
  - You asked that a route stops when it touches a park and that a street beside a park is on no route (inbox #1950 in
    lilac-koala). A gap at a corner is where the route stops already.
  - **Corners cost** the paths of that picture: a hedged park's path runs from corner to corner.
  - **Middles cost** the decision: every corner of the block is then equally far from a gap, so it does not matter which
    side she comes from. The route would also have to run along the park for half a block.
- **My pick:** two opposite corners. If you leave this, they are built so.
- **You:**
- **Me:**

It blocks step 5 (the hedge's picture) and nothing before it.

**Told, not asked** (the planner's picks): woods get hedges as parks do; at most two a city, and some cities have none;
the parks of days 1 and 2 and the swing's park have none; a park without a blocking hedge is drawn with no hedge at all,
the one in front of her home included; a man on the sidewalk does not start after her across a hedge.

## 10. What is least sure

1. **Whether it is felt.** About a second more of walking is little. The twist rests on what stands on the two last
   streets and on the two routes being really different, and only playing shows that.
2. **Whether she ever goes there.** With six or seven places in reach, a player can always take an open park. At 10 a
   hedged park is the nearest unused one on 28 of 168 days, about one day in six, in the cities that have one.
3. **The closed corner.** The next gaps are out of view or at the screen's edge, so she has to know the rule; a first
   hedge may read as a park that is shut.
4. **The cities at 10** are made by today's generator, which the bigger city's steps still change. Step 6 measures again.
