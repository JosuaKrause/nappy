# Where each new thing of the streets and the parks stands (spotted-moose, a plan)

A plan, not a build. It answers the queue entry spotted-moose, a plan for where each new thing
stands (`docs/todo/2026-12-19-spotted-moose/`). The player's words it rests on: the additions are
liked and have to be placed with care, mailboxes and hydrants included (inbox #2445); which extras
stay (inbox #2451); the bins' four states (inbox #2454); trees hide events and stay rare
(PLAYTEST-58). Class and file names here are proposals. Sizes are read from the sheets'
`renders/parts.json` (`docs/evidence/sandy-penguin-the-streets-furniture-2026-12-19/`,
`docs/evidence/sandy-penguin-mailbox-and-hydrants-2026-12-19/`).

Words used here. A **fixture** is one fixed thing of this plan: a tree, a pole, a box, a bench.
A **block side** is one sidewalk of one block, 320 px long after the flip (the widening of the
streets, step G of curly-marmot, a street has a direction), 256 px today. The **strip** is the
band of a sidewalk beside the road where every street fixture stands. A **spot** is a short group
of fixtures with bodies at one place of the strip.

## 1. What is measured

On main at `0ae132ca2`, in a detached worktree, with the probe `furniture_curb.gd` and the patch
`refused-ground.patch`; both and the raw lines (`results.txt`) are in
`docs/evidence/spotted-moose-plans-2026-12-20/probes/`. Six cities, ordinary streets, the day
planned as `tests/probes/placement_probe_day.gd` plans it.

| Question | Reading |
|---|---|
| How much sidewalk does a city have? | 253 ordinary blocks, 506 block sides, 4048 curb tiles. |
| How many events does a day place? | About 94 a city. 62% stand on a sidewalk, 20% on a junction box. |
| How much curb does a day take? | 2.7 to 4.5% of the curb tiles. 8 to 13% of the block sides hold an event at the curb. |
| Where along the block? | Everywhere alike: 3.5%, 4.0%, 3.3%, 2.9% of the tiles, from the corner to the middle. The row along the houses reads the same. |
| What do today's trees take? | 27 curb tiles a city under a crown's reach, 0.7%. |
| What does refusing ground cost the day? | Summed over days 3, 7, 11 and 14 the baseline places 2241 events. One refused curb tile on every block side: 2240. Two: 2237. The two corner tiles: 2238. A patch of 3 by 2 tiles on every second side: 2235. On every side: 2215. |
| Which rows lose? | With the patch on every side: the leaf blower man 8 of 184, the homeless man who yells 7 of 206, the ice cream van 6 of 56. |

Three conclusions. The day's count does not depend on a few refused tiles, because the density is
a declared table and a location has many tiles. No place along a block is free of events, so no
place is free to give away. A fixture that gave way to the day would vanish often: a spot of
three tiles is wanted by an event on about one day in ten.

Not measured: the walkers' cost of stepping aside, and the frame's time. Both need the build
(section 5).

## 2. The rules every fixture keeps

1. **One strip.** A street fixture stands in the strip: from 6 px behind the road's edge to 22 px
   on a street running up and 16 px on a street running across. The curb stone is the first 8 px.
   Every number across a street is asked of `StreetSection` in pixels, never written as tiles.
2. **Body or none, as today's kin.** A pole, a trunk and a bin have no body, as today's tree and
   traffic light have none (PLAYTEST-58: trees have no hitbox). A box or a rack below her head
   has one, as today's bollard has. A body is the fixture's foot on the ground, nothing more.
3. **She keeps far more than 28 px.** Beside the widest fixture a sidewalk keeps 58 px of 80 and
   56 px of 72. Today's 64 px sidewalk keeps 42 px.
4. **One body to a cross-section.** A fixture's body and a body of the day never share a line
   across a sidewalk. So a fixture never adds to what the day blocks, and no route rule has to
   learn about fixtures.
5. **What hides is declared.** Each fixture has a `hides` box: what its picture covers above its
   foot. A tree's crown is one. Nothing the day shows on the ground stands in a `hides` box.
6. **Kept clear of what she uses.** No fixture's ground or `hides` box lies before a door, an
   alley's mouth, a way into a park, the cell in front of it or behind it, or her own doorstep.
   No body stands in the first or last tile of a block side, where a closure's barrier stands.
7. **Tested before accepted.** A candidate place that breaks a rule is not taken. Nothing is
   thinned or moved afterwards.
8. **Nothing looks like a mark.** No yellow or orange but in a lit lamp and a traffic light. No
   fixture blinks or moves, the traffic lights and the lights for people on foot excepted.

## 3. Each thing

A size is the ground a thing covers, along by across its street, in px. "Up" is a street running
up the screen, "across" one running across. Counts are for a city's ordinary streets.

### 3.1 The streets

| Thing | Body | Ground | Hides | Where along | How many |
|---|---|---|---|---|---|
| Street tree: linden, acacia, birch | none | trunk 15 by 9, pit 32 by 27 | crown 54 to 70 wide, 45 high, from 37 px over the foot | today's runs, on the curb lane's line; 38 px beside a door, mouth or way in on the upper sidewalk of a street across; on a street up 102 px south of one or 14 px north | as today, about 28 a city |
| Street lamp | none | 12 by 8 | a patch 35 by 12, 83 px up; nothing is refused for it | a corner of a junction, at the point between its two crosswalks | one a junction; one more at the middle of 1 block side in 4 that has no tree and no spot |
| Traffic light | none | 10 by 6 | nothing | as today: the approach arm's curb, half a tile outside the junction box, on the driver's right | as today |
| Light for people on foot | none | 10 by 6 | nothing | the far end of each crosswalk over the main road, facing the walker | two a crosswalk, main road only |
| Litter bin | none | 15 by 9 | nothing | at the end of a spot, else 12 px beside a lamp, else alone in the second or third tile | 1 block side in 3; 1 in 2 before shops |
| Hydrant with two posts | three small bodies | 50 by 10 | nothing | a spot; the posts 22 px to each side, 8 px nearer the road | 1 spot in 4, about 50 a city |
| Mailbox | body | 15 by 10 across, 10 by 16 up | a box 20 by 29 over its foot | a spot | 1 spot in 8, about 25 a city; one at least in every 4 by 4 blocks |
| Relay mailbox | body | as the mailbox | as the mailbox | a spot, never within two blocks of a mailbox | 1 spot in 16 |
| Newspaper boxes | body | 36 by 7 across, 23 by 11 up | a box 40 by 25 | a spot, before shops and civic fronts only | 1 spot in 4 there |
| Bicycle stand, empty | body | 24 by 3 across, 16 by 4 up | nothing | a spot: a row of 1 to 3, 8 px apart | the rest of the spots, about 3 in 8 |
| Bicycle stand with a bicycle | body | 44 by 8 across, 28 by 12 up | nothing | in the same rows | each stand of a row, 1 in 2 |

All of them stand in the strip (rule 1); the tree stands where it stands today.

**A spot** is where the fixtures with bodies stand. At most one a block side. 2 block sides in 5
have one, about 200 a city. It is 1 to 3 tiles long. It begins in the second tile from one end of
the block or later and ends by the fourth, the end rolled. So the rest of the block stays whole
for the day's long vehicles: 6 tiles of 10 after the flip. On today's blocks of 8 tiles a spot is
2 tiles at most and ends by the third, which leaves 5. 1 spot in 4 holds two kinds that fit, a
mailbox beside newspaper boxes for one. No spot stands on her home street's block, on the main
road, in a pedestrian street, in an alley or in a passage.

**What each crowds.** Two fixtures stand 8 px apart or more. A pole stands 16 px from a tree's
pit. A spot stands a tile from a tree's pit. Round one junction stand six poles at most: where
traffic lights and lights for people on foot make six, the lamp is left out. Two trees stand two
block lengths apart, as today, so no car hides between two crowns.

**What varies from block to block.** Which sides have a spot. Which end. Which tile it begins in.
A shift of up to 6 px along, so nothing lines up from block to block. The kind, the count in a
row, which stands hold a bicycle. Which corner a junction's lamp takes. One kind of tree to a
run, rolled, so a run reads as planted on purpose and the runs differ.

**What a street fixture hides.** Only a crown hides a person, a door or a car. Its rule is
freckled-magpie's, the trees of the street at real size, and the marks are drawn over crowns.
A mailbox on the upper sidewalk of a street across covers 20 by 29 px of sidewalk behind it:
a mark, a puddle or a small figure is not sited there (rule 5). A pole hides nothing.

### 3.2 The parks

A hedged park's lawn is 8 by 8 tiles inside its hedge (feathery-hawk, the hedges round the
parks). Paths 40 px wide run from each way in to the middle.

| Thing | Body | Ground | Where | How many |
|---|---|---|---|---|
| Gatepost | none of its own | 14 by 9 | in the hedge's last tile each side of a way in, so the way in keeps its width | two a way in |
| Park lamp | none | 12 by 8 | on the lawn, 6 px off a path's edge; one a tile inside each way in, the side rolled; one at the middle | 2 or 3 in a small park, 4 or 5 in a large one |
| Bench | body | 47 by 11 beside a path across, 30 by 18 beside a path up | on the lawn, its front on the path's edge, facing the path; a tile or more from a way in's cell and from the middle | 1 to 3 a park, one to an arm of the path |
| Park bin | none | 15 by 9 | 6 px beside a bench's end; one inside a way in | one to two benches |
| Flower bed, round or long | body | 58 by 37, 66 by 20 | on the lawn, 8 px off a path, 32 px or more from the hedge and from any other body | 0 to 2 a park |
| Swing, slide, sandbox, seesaw | none, as today's swing frame | 80 by 26, 65 by 10, 54 by 31, 14 by 8 | on the park's playground ground only, 24 px apart | each once at most; the swing always, since day 12's task ends at it |
| Park tree: oak, maple, birch | none | trunk | off paths, playground, monument and the cells of a way in; no crown over a bench or a way in | today's count is the cap; the spacing rule decides |
| Trees of the woods: beech, fir, bush | none | trunk | fir at the edges only, since its boughs reach the ground | as today |

A bench never narrows a path: it stands beside it (dappled-gecko, a bench along a path). The
people who sit in a park sit on these benches; today a bench is drawn only under a sitter. A
park's bodies keep 32 px between them, so she is never wedged. A park lamp and a bin stop nobody.
A park tree's crown hides her and the people of the park, as today; nothing of the day is sited
under one (rule 5).

## 4. One owner

**`CityFixtures`** (model layer, `src/city/city_fixtures.gd`) places every fixture. It is a pure
function of the `CityMap`, as today's `StreetTrees` is, built once for a city and handed to who
needs it. Each `Fixture` it holds says: kind, place in px, ground, `hides` box, body or none.
The sizes live in one data table, `FixtureKinds`, taken from the pictures' own numbers.

**The roll.** Each kind draws from its own generator, seeded from the city's seed, the kind and
the block side or junction, as `StreetTrees` seeds each side of a run. No draw of the city
generator moves. Adding a kind later moves no other kind.

**The order.** Earlier things are ground the later ones keep off.

1. What stands today: the street trees by `StreetTrees`' own rolls, the traffic lights by
   `TrafficLight.place_of()`, the bollards, the statue and the fountain.
2. The poles: lights for people on foot, then lamps.
3. The spots, then the bins.
4. The parks: gateposts, benches, beds, lamps, bins, playground, trees.

**Before the day.** All of it is placed before any closure, seal, parked vehicle or event of any
day. It is fixed for the run. The day reads it and never changes it.

**How an event that needs the curb gets it: the event's site excludes the fixture.** The owner
answers one question for everything the day places, in place of `StreetTrees.footprint_tiles()`
(the tiles under a crown's reach), which `RowGround`, `SealPlanner` and the recipe runtime read
today:

- a body of the day is offered no tile from whose middle its body shares a cross-section with a
  fixture's body (rule 4);
- a mark, a person or a danger is offered no tile whose middle lies in a `hides` box or on a
  fixture's ground (rule 5).

Why this way and not the other. Section 1: refusing a spot's ground on every second block side
moves 6 of 2241 placements, while a spot that gave way would vanish on about one day in ten, some
twenty spots a city each day. A street she learns stays the same street. And the dependence runs
one way: the day reads the city.

**A row that wants a fixture asks for it.** The mail truck stands at a mailbox (plaid-stork, the
mail truck). It asks the owner for the mailboxes, as the fallen tree asks for a pit today
(`StreetTrees.pit_nearest()`), and its own fixture does not refuse it.

**What changes by the day.** Two looks, no place. A bin's state: each bin holds a fixed roll, and
the dawn picks empty, half full, full or overflowing from the roll and
`Tuning.degradation_for(day)`, which is 0 before day 5 and 1.0 on day 14; a look only, with no
body and no noise (spotted-stork, the bins fill up). And the tree of a pit a fallen tree takes is
hidden, as today.

**Saves and recipes.** A save holds nothing of this: the city's seed gives it all back. A scene
recipe holds its own list of fixtures, as it holds its trees today, and has none unless it names
them, so no existing recipe's picture changes.

**Who else reads the owner.** The city's drawing (one picture a fixture, through the scenery that
is kept near the camera). The physics (one static body for each body). The crowd's lane record
(5.2). The people of the parks (the benches).

## 5. What stays true

### 5.1 The guarantees of docs/CITY.md

| Guarantee | Why it holds |
|---|---|
| Every walkable tile is reachable from home | A fixture is no tile. Its body leaves 56 px or more beside it; a park's bodies keep 32 px between them. Checked by a flood with her width on a sample of cities. |
| Five calm areas; two reachable through the day's closures | No fixture stands in a way in, the cell before it or the cell behind it (rule 6). |
| The narrow targets of days 9, 12 and 14 | No fixture stands in an alley, a passage or a pedestrian street. The swing stays where day 12 ends. |
| The street outside home is never closed | No spot on her block. No ground and no crown within 48 px of her door. |
| One sidewalk of a route's street stays walkable | A fixture closes no sidewalk, and rule 4 keeps it out of every cross-section the day blocks. |
| Nothing placed during the walk closes a route | What arrives during the walk is sited through the same answer of the owner. |
| The lattice is fixed; no walkable tile moves | The owner writes nothing to the map. |

### 5.2 The crowd

**A fixture with a body shuts the curb lane on its tiles, and the walker steps aside.** After the
flip the walkers of the curb lane walk 12 px (street up) and 10 px (street across) from the road,
right through the strip. Where a body stands, the lane is shut to them on those tiles. They step
into the lane along the houses and back, by the stepping round a body they do today
(`WalkerStrategy._step_around_a_body()`, over four tiles). It is the same record as step C of
curly-marmot, a lane whose line has under 28 px free is shut to walkers: a fixture's ground
counts as not free.

**Her cost.** Beside a spot both lanes' walkers share the lane along the houses. She keeps the
band between the fixture and that lane: 37 px on both kinds of street. With 200 spots a city
about 16% of the curb lane's length is walked in the other lane. How many more times she is
bumped is not measured; step 3 measures it beside main.

**Poles, trunks and bins move nobody.** Walkers pass them as they pass today's trees and traffic
lights, which stand on the same line. Cars are never concerned: nothing stands on a road.

### 5.3 The number of events (balance)

No density number changes. Section 1 is the reading on today's streets. After the flip the
vehicles are real size, 88 to 140 px long, and a spot refuses more of a long vehicle's places,
which is why a spot keeps to one end of its block. Step 3 reads `tests/probes/placement_rows.gd`
(what each day places, row by row) and `placement_cells.gd` on 18 cities and 14 days beside main.
If a row drifts beyond what the seeds differ by, the answer is fewer spots, never a density.

### 5.4 A frame's cost

A fixture is one picture, kept only near the camera, as the trees are. A screen is 640 by 360.
After the flip it holds at most two junctions and four to six block sides.

| Screen | Fixtures on it |
|---|---|
| An ordinary street | 2 or 3 lamps, up to 2 bins, up to 6 things of spots, up to 3 trees: 14 at most |
| A crossing of the main road | 4 traffic lights, up to 4 lights for people on foot, bins, trees: 20 at most |
| A park | up to 10 trees, 3 benches, 5 lamps, 2 bins, 2 beds, 4 playground pieces, 8 gateposts: about 34 |

Bodies on a screen: a dozen at most. Nothing but a signal redraws when she stands still
(`tests/probes/brisk_koala_idle_redraws.gd`). The frame's time is read beside main on a walk
through a park and over a main-road crossing, as **verify** says a measurement is read.

## 6. Today's streets or the new ones

**The mechanism stands on today's streets and survives the flip**, because every number across a
street is asked of `StreetSection` and every number along is in px from the block's corner. The
first step that does both is step 1 below: the owner with what stands today, which changes
nothing she sees.

**What can be shown before the flip:** lamps, bins, the lights for people on foot and the spots.
On today's 64 px sidewalk a spot leaves 42 px. The pictures are drawn for the new streets, so
they stand in the new look on old ground; whether that is worth seeing is the player's call.

**What waits for the new streets:** the three trees at real size (their rule is measured on the
new sidewalks), and all of the parks (the hedges, ways in and paths come with step 8 of
feathery-hawk, with or after the flip).

## 7. The steps

Each is one mechanism and one pull request. Pictures and clips go into the pull request.

| # | Mechanism | Files | She sees | Waits for | Checks |
|---|---|---|---|---|---|
| 1 | The owner, holding what stands today; the day asks it in place of the tree tiles | new `city_fixtures.gd`, `fixture.gd`, `fixture_kinds.gd`; `street_trees.gd`, `row_ground.gd`, `seal_planner.gd`, `scene_recipe_runtime.gd`, `city.gd` | nothing new | nothing | `tests/probes/placement_fingerprint.gd` equal to main; every tree where it stands on main; a suite of the owner |
| 2 | Fixtures with no body: lamps and bins, the bins' state by the day | the owner, `prop.gd`, `city.gd`, the pictures (step R1 of sandy-penguin) | lamps at junctions; bins that fill from day 5 | the pictures as game art; spotted-stork for the four states | a census suite: every rule of section 2 on a sample of cities; `placement_rows.gd` equal to main; idle redraws |
| 3 | Spots: fixtures with bodies, the day's sites keep clear, walkers step aside | the owner, `row_ground.gd`, the crowd's lane record, `walker_strategy.gd` | hydrants, mailboxes, newspaper boxes, bicycles; walkers going round them | steps C and S of curly-marmot (the shut lane; a vehicle's body tested from a tile's middle) | `placement_rows.gd` and `placement_cells.gd` beside main; bumps a minute beside main (`tests/crowd_rig.gd`); the flood of 5.1; frame time |
| 4 | Lights for people on foot, showing the crossing's phase | the owner, `traffic_light.gd`, its drawer | a red or green figure at the main road's crosswalks | the pictures | the phase shown equals the signal's; six poles at most a junction |
| 5 | Street trees of three kinds at real size | `tree_pictures.gd`, `street_trees.gd`, the owner | lindens, acacias, birches | the flip; freckled-magpie's answer on the size; marks drawn over crowns | no crown before a door, mouth or way in, on a sample of cities; `placement_rows.gd` beside main |
| 6 | The parks: gateposts, benches with their sitters, lamps, bins, beds, playground, trees | the owner, `city.gd` (`_dress_block()` moves into the owner), `park_people.gd` | furnished parks | feathery-hawk step 8; dappled-gecko joins here | the flood of 5.1 in every park; calm areas as on main; day 12's swing reachable; frame time in a park |
| 7 | A row asks for a fixture: the mail truck at a mailbox | the owner, the row's siting | the mail truck beside a mailbox | step 3; plaid-stork owns it | every mail truck stands at a mailbox |

**What the player judges by eye, and how it is shown.** Stills from `tools/shot.sh` in each
step's pull request: an ordinary crossing; a main-road crossing with every pole; a stretch of
curb with a spot and a parked van on the same block; a park path with bench, lamp, bin and bed;
one bin on days 3, 8 and 14. One clip: walkers going round a hydrant while she passes. Step 1
shows nothing, by design.

## 8. Weighed and set aside

- **The fixture gives way to the day** (not shown where a body of the day stands): about twenty
  spots would vanish a city each day, and the street she learned would change.
- **Bodies for poles, trunks and bins:** against the player's word on trees, and each body costs
  the walkers a lane.
- **No body for a hydrant or a mailbox:** she and the walkers would walk through a waist-high box.
- **Walkers bend round a fixture inside their lane:** looks natural, but leaves her 17 px between
  the two lanes when both pass.
- **Fixtures along the houses:** they hide doors and shop windows and stand in the other lane.
- **Spots at the middle of a block:** they cut the run a long vehicle needs.
- **A lamp on every block side:** twice the pictures and a crowded curb; rare first.
- **Drawing from the city generator's own stream:** every later draw of the city would move.
- **Places kept in the save:** the seed gives them back.
- **Places on the tile grid:** reads as laid out by a ruler.
- **Bicycles that come and go by the day:** a later touch; fixed first.
- **Thinning after placing:** never; a place is tested before it is taken.
- **A keep-clear list in each event's row:** one answer of the owner instead.
- **Fire alarm, telephone, parking meter, street sign:** out by the player's word (inbox #2451).

**Picks made here, for the orchestrator to confirm and open to the player:**

- which things have a body (rule 2), the bin and the playground pieces without one;
- one lamp a junction, and one at the middle of 1 block side in 4;
- a spot on 2 block sides in 5, at one end of its block, none on the main road or her block;
- the shares of the kinds in a spot;
- one kind of tree to a run;
- walkers change lane round a body;
- steps 1 to 4 before the flip, 5 and 6 after it.

## 9. Not settled

- **The walkers' cost** of the shut lane, in bumps a minute: needs step 3's build.
- **Each row's drift after the flip**, with real-size vehicles: section 1 is today's streets,
  where a site is refused by its own tile and not yet by its body's length.
- **How many park trees fit** at real size: an oak's crown is 87 px wide on a lawn 256 px across
  with paths through it. Today's counts are caps only; the number needs the pictures on a lawn.
- **The middle of a park**: how wide the round clearing is, and so whether a round bed fits
  there with 40 px round it.
- **How many junctions have signals**, and so how often the cap of six poles leaves a lamp out.
- **Whether the mailboxes are enough** for the mail truck's days: plaid-stork decides its need;
  one in every 4 by 4 blocks is this plan's floor.
- **The frame's time**: counted in pictures here, not timed.
