# spotted-moose, where the things of streets and parks stand: the second plan (Opus)

Every number is a proposal of mine unless it says whose it is. Pixels are world pixels; her screen shows 640 by 360 of them. "New streets" are
those of curly-marmot (the streets' new widths) after its one switch, step G: a street running up has sidewalks 80 wide and a road of 128, one
running across sidewalks 72 and a road of 96, a block is 320 long. "Today" is sidewalks and roads of 64 and a block of 256. She needs 28 free to pass.

Readings: the census in `docs/evidence/spotted-moose-plans-2026-12-20/probes/results.txt` (its definitions read in `refused-ground.patch` and
`furniture_curb.gd`), the pictures' sizes in the two `renders/parts.json` of the furniture folders. I ran no game. What is marked *measure*
is settled in the step that builds it.

## The idea in six sentences

The things belong to the city: they are laid once from the run's seed, as the street trees are (`StreetTrees`), and stand there every day.
The day yields to them: an event is never offered ground where it would overlap one. A stretch of sidewalk therefore has the one or the other, the player's
own rule for trees ("events can only be placed where no trees are", 2026-09-12). Only the look changes by day: how full a bin is, a bicycle at the
stand or not, a lamp lit or dark. Stout things stop her at their foot; thin and tall ones do not, as trees, traffic lights and park trees do not now.
A walker and a moving event figure bend round every one of them by its own pixels, so nobody walks through a mailbox.

# 1. Each thing

## 1.1 In the streets

All stand with their near face 6 px behind the road's edge, as drawn. "Reach" is how far from the road the foot goes; "left" is what stays toward the house
on the narrowest new sidewalk (72) and on today's (64).

| Thing | Foot it stands on | Stops her | Reach up / across | Left: 72 / 64 | Hides | How many |
|---|---|---|---|---|---|---|
| Hydrant with its two posts | one long body, 50 by 10 | yes | 16 / 16 | 56 / 48 | nothing over 17 high | 45 a city |
| Mailbox | 15 by 9 | yes | 22 / 16 | 56 / 42 | 25 high: nobody's head | 20 |
| Relay mailbox | 15 by 9 | yes | 20 / 15 | 57 / 44 | the same | 10 |
| Newspaper boxes, three | 36 by 7, up 22 by 11 | yes | 17 / 13 | 59 / 47 | the same | 20, in shopping streets |
| Bicycle stand | 24 by 3 | yes, with the bicycle's foot always | 10 / 10 | 62 / 54 | nothing | 30, two in three with a bicycle |
| Litter bin | 15 by 9 | yes | 22 / 16 | 56 / 42 | 18 high | 45, at corners |
| Street lamp | 12 by 8, post 4 thick | no | 18 / 14 | free | a strip 4 wide; its arm is over the road | one to a street between two crossings, about 250 |
| Traffic light | 10 by 6 | no | 22 | free | a strip | 4 to a crossing of the main road, as today |
| Light for people on foot | 10 by 6 | no | 22 | free | a strip | 2 to each crossing's walk over the main road |
| Street tree | pit 32 by 27, trunk 15 by 9 | no | 33 | free | see 1.3 | as today, about 28: in the run's six tree rows |

- **The bicycle stand has one body, the size with the bicycle**, whether one stands there or not. Ground that opens and shuts by day is ground she cannot learn.
- **The hydrant and its two posts are one body.** Between post and hydrant are about 13 px; a body each would leave pockets nobody can enter but a chase can rub on.
- **Bodies are rounded** (a point or a segment with a radius, `GroundShape`), so she slides off as she does off the bollard.
- **No body on a lamp, a traffic light or a tree.** Trees: the player's words ("trees shouldn't have a hitbox at all", PLAYTEST-58). Lamps and lights: my
  reading of the same, a post 4 px thick. This is the one place where she passes "through" something in plain view. It is for the player's eye (6).
- **Together about 170 things with a body on about 500 sidewalk sides** (the census counts 506 sides of ordinary streets in a city): one side in three,
  so about one on her screen at a time and often none.

## 1.2 Along and across a street

One side of a street between two crossings is the unit ("side"). Its tiles run 0 to 9 on a new street, 0 to 7 today.

- **Tiles 0 and 9 hold nothing but traffic lights and lights for people on foot.** There stand the closures' barriers, the region wall and its doors, the
  people who wait to cross, and the turn of every walker.
- **At most one thing with a body to a side, in tile 1 or 2 from either end.** Which end is rolled. So the rest of the side is one long piece: a delivery van
  140 long still finds three places on that side (middle at 176, 208, 240 of 320) where a bare side gives eight.
- **The lamp stands in the middle tiles (3 to 6 new, 3 to 4 today)**, on one of the two sides in turn, its turn broken by a roll in four.
- **Trees keep their row rule**; a side with trees has nothing else but its lamp, and that only if it is 48 or more from a trunk.
- **The place in its tile is rolled to the pixel**, up to 12 either way for a thing, 40 for a lamp, and one lamp in eight is missing. That, the rolled end,
  the uneven sides and the rows of trees are what keeps the city from looking laid out by a ruler.
- **The main road has lamps, traffic lights and lights for people on foot, and nothing with a body.** Its crossing is already crowded (four lights,
  four lights for people, two lamps), its sidewalk has the most walkers, and the region's door stands two tiles in.
- **No thing with a body stands**: on her home's street; in a precinct, whose six lanes have their own rules; within one tile of an alley's mouth (the chalk
  is there, and the way in and out of an alley is a route); within one tile of a park's way in; within one tile of a door of hers, of the safe house's, the
  station's and any task's; beside a courtyard's archway; on a stretch against water or the map's edge that has one sidewalk.
- **Where each kind goes**: newspaper boxes only beside shops or cafés (the blocks whose purpose is retail); mailboxes six blocks apart or more; relay mailboxes
  eight; hydrants three; bins at a crossing, at most one to a crossing, more beside parks and shops; bicycle stands before shops, beside parks and at the civic blocks.

## 1.3 What a tree hides, and the marks

The larger trees of sandy-penguin hide 54 to 70 wide, 51 to 102 north of their foot. The distances are freckled-magpie's (the trees' rule) and I keep them:

- On the upper sidewalk of a street running across: the foot 38 or more to the side of every door, shop door, alley mouth and way in.
- On the lower sidewalk: only its pit is kept off a door's front.
- On a street running up the crown may not lie over an alley's mouth or a way in: the foot is 102 or more south of the opening's south edge, or 14 or
  more north of its north edge.
- **The larger trees stand on the lower sidewalk of a street running across only after the switch.** On today's road of 64 their crown reaches 22 to 28
  into the far sidewalk and hides its curb walkers; on a road of 96 it ends 7 short (my arithmetic from the pictures). Today's trees stay until then.
- **The doors are not known where the trees are laid.** A house's door is rolled in the drawn house (`Building._build_entrance()`), and `StreetTrees` knows her door
  only. So the larger trees wait for a small step that makes the doors a fact of the map (step 8).
- **A mark over an event is drawn over every crown.** The layer for it exists (`DrawLayer.WARNING`, "what must not be hidden while it warns"). The person under the mark may
  be behind leaves: that is what the player asked of trees ("make it harder to spot events like yeller, dog walker"). Nothing lethal is: see 2.3.

## 1.4 In the parks

| Thing | Stops her | Where | How many |
|---|---|---|---|
| Lamp | no | beside a path, 24 from its middle line | one each 160 of path, never two opposite |
| Bench, seen from front, back or side | no, as today | beside a path, facing it, its long side along it | 2 to a one-block park, 8 to the largest |
| Bin | yes | beside a bench or the way in, two tiles inside it | 1 and 3 |
| Flower bed, round or long | yes, as the fountain is at its footing | the round place in the middle, or in the corner between two paths | 0 to 2 |
| Playground pieces | no, as today's swing | one lawn, 1 tile apart, all four or the swing and one more | where today's playground is |
| Trees | no | lawn, `_min_tree_spacing` by the crown's width, none south of a path within 60 so that no crown covers it | 5 to a one-block park, 12 to 20 in a wood |
| Gateposts | no body of their own | on the hedge's last piece, which is shut anyway | 2 to a way in on the east and west sides |

- The order: monument, playground, gateposts, beds, benches, lamps, bins, trees, people. The people (`ParkPeople.placed()`) already keep off what stands there.
- **Nothing stands on a path, in a way in, or on the cell behind it** (feathery-hawk's rule for the day's own things, the third question it gives `CalmEdge`).
- **A bed and a bin leave 40 free to the hedge, to the path and to each other**, so no park has a pocket.
- Day 12's swing is the one piece that is also a task. It is laid first, where it is laid now, and nothing is within 64 of it.
- Ten trees do not fit a one-block park at the new width of a crown (116 by 116 for each); five do. Today's parks keep today's trees until the parks' own step.

# 2. One owner

## 2.1 Who

**`StreetThings`** (`src/city/street_things.gd`, the model layer): a pure function of the `CityMap`, made once when the city stands, held by the map and handed to whoever asks, so the
answer is derived once. `StreetTrees` becomes the part of it that plants trees; its public questions stay where they are and are asked through the owner. **`ParkThings`**
(`src/city/park_things.gd`) is the same for one calm area. A plain value, `CityThing` (data layer): what it is, its foot's place and shape, the way it faces, its reach from the road.

It answers, and nobody works out again:
`standing_on(side)`, `near(rect)` for drawing; `stands_clear(place, half_along, half_across)` for whoever puts a body down; `bend(side, along)` for whoever walks.

## 2.2 The order and the roll

Once for the run, from the city's seed, before any day. Each kind has its own stream, named and hashed (`hash("street_things:mailbox:%d")`), so adding a kind moves no other:
traffic lights and lights for people (from the crossings, no roll), trees, lamps, then hydrants, bins, newspaper boxes, bicycle stands, mailboxes, relay mailboxes.
Each takes its candidate sides in a shuffled order and takes a side only if every rule of 1.2 holds there. **Tested before accepted; what does not fit is not laid, and nothing is
moved afterwards.** If a kind ends short of its number it is short.

## 2.3 An event that needs the curb: the event's site excludes the thing

Why this way round and not the thing yielding to the day:

- The geometry stays what she learned. Things that yield would be gone on the days a van stands there, and gone before her eyes when a unit draws its event late.
- It costs no events. Census, six cities, days 3, 7, 11, 14: 580, 634, 487, 540 events placed as it is; with one curb tile of every side refused 580, 633, 487, 540; with three
  tiles of the whole sidewalk refused on **every** side 572, 624, 483, 536, at worst 1.6 in a hundred fewer. This plan refuses about that on one side in three.

**How it is refused: by the row's own length, not by a tile.** Today a tree refuses the tiles of its pit (`RowGround` reads `StreetTrees.footprint_tiles()`), and that is enough for a
tree, which has no body. For a mailbox it is not: a van is 140 long, so one whose middle is two tiles away stands on it. So:

- A row that **stands** is refused every tile from which its ground, or its picture's ground, comes within 8 of a thing's foot, **on that whole sidewalk, curb and wall lane alike**: a
  man at the wall beside a mailbox at the curb would leave 20 and not 28, and the routes, which count in tiles, would not see it. So "28 stays free" holds by one thing
  at a time across a sidewalk, for every row, and no sum has to be done for pairs.
- `RowGround` keeps one answer for rows that ask the same question; the row's half length in whole tiles joins the question. Rows have three such lengths, so three scans where there was one (25 to 80 ms each, at dawn).
- A row that **walks** (a dog walker, a patrol) is not refused: its beat passes the thing and the figure bends round it (3.2). Its first place and the ends of its beat are refused, so nobody stands still in a mailbox.
- A row that **drives up onto the sidewalk** (the van that parks before her) is refused where it stops.

**Those that choose ground without `RowGround`**, each by name, since a rule in `RowGround` does not reach them:

| Who | What it does |
|---|---|
| Day's hard and soft seals (`SealPlanner`) | steps its row of bodies along the street off a thing, as it does now off a tree (`_crosses_a_tree`) |
| Closures' barriers, region walls and doors | stand in tiles 0 and 9, where nothing stands |
| Dawn's masts, scars, spoilers, ambient figures, park people | ask `stands_clear` |
| Movers sent down her line (`EventDirector`) | start in a lane, bend like the rest |
| The raid's two vans before her house, day 7's van, the chalk, the gatehouses | on her street or in an alley's mouth: no thing there (1.2) |
| The scripted days' own places, the neighbor's walk, the officer who closes the swing park | ask `stands_clear`; the officer's way to the park goes by the way in, where nothing stands |

**Nothing that can end the day stands within a tree's crown**: rows that end the day are refused the ground a crown covers. Today's trees do not have this rule; it is cheap because trees are few.

## 2.4 What changes by day, what is saved

Bins: empty, half, full, overflowing, by `Tuning.degradation_for(day)` and one fixed roll to a bin (spotted-stork). Bicycles: a roll by stand and day, before her first frame. Lamps: lit at dusk,
dark in the blackout. **Nothing is saved**: the save holds the seed and the day, and a day restarts at its dawn. The save's format number stays, since no block, tile or street changes; a run resumed
on the new build finds things on its streets that were not there. Recipes (a scene written down for a picture or a test) lay **nothing they do not list**, so the 26 recorded ones do not move; a street in
a recipe gets a list `things`, beside its list of trees.

# 3. What must stay true

## 3.1 The city's guarantees

- **A thing never shuts a tile.** At least 42 of 64, 56 of 72 and 58 of 80 stay free beside each, and nothing else with a body is beside it. So the route tree, the count of separate routes, the reach of two calm
  areas, the closures and the doorstep read the same tiles as before. No pass over the routes is needed, and none is repaired.
- A test walks every city of the suite's seeds and asserts it in pixels: along every sidewalk with a thing and a day's bodies, a line 28 wide goes through.
- The carriageway, the crossings and the waiting ground before them hold nothing.
- The fallen tree still needs its pit; a side with trees has no body.

## 3.2 The walkers

**The curb walkers' line is 8 from the road today (12 and 10 on the new streets), so every one of these things stands in it.** Today they walk through trees and traffic lights there.
The game's own way round a body is a whole lane over, four tiles ahead, read off a map of tiles that only records a body covering a tile's middle. A mailbox does not cover one; and a whole lane is 48 px, into the wall lane, through her.

So the bend is stated over the lane: `bend(side, along)` is the least distance from the road at that point, which is the thing's reach plus 8 beside it and ramps to nothing over 32 before and after. A walker's line is the larger of its own and the bend.

- They pass at 22 to 30 from the road, so they swing 14 to 22 off their line, on a ramp: no step, no stop, no turning back.
- **The cost on today's streets is hers.** Her careless line is the middle of the sidewalk, 32 from the road; a contact is at 14. A walker who bends to 28 touches her where one at 8 did not. A contact costs about 11 points.
  Her free line is then about 42 from the road, which exists (there are 22 more to the wall, and the wall walkers stand at 56, 14 from it). It is tight, and only beside a thing. On the new
  streets the same walker passes 10 to 12 from her middle on a sidewalk across, and she has a free line 45 to 50 from the road with the wall walkers at 62.
- **Two walkers who meet there** go through each other as they do now everywhere: the crowd does not part from itself.
- **`make_way_for()`, which clears a walker out of her way, must not clear one into a mailbox**: its step sideways is held to the bend too, and one that cannot go out goes in. `_bump()`'s push goes through the same hold.
- *Measure*, with the crowd rig, the contacts of a 40 second walk down the middle of a sidewalk with a thing on every side and with none, on the busiest ordinary street: no more than one contact more. If it is more, the
  first answer is fewer things on the busy streets, not a thinner crowd.
- **Event figures who walk** use the same bend on their own line (`EventPlan`'s paths run down tile middles, 16 and 48 from the road; the one at 16 bends to 28).

## 3.3 A chase

A chaser finds its way over tiles and walks straight at her; a body she slides round and he does not would be a door only for her. So the same last hold, a push out of the foot's shape, acts on whoever moves under its own steer: her (the engine's body),
walkers, and figures who chase or walk. She loses a little speed sliding and so does he. Her best line, past the house side, has no thing in it.
**She cannot hide behind one**: no thing is wider than 50 and there is a way round both sides, the road and the house.
*Measure*: a chase down a side with a thing, her on the curb side, with and without it: the gap at the end within 10 px.

## 3.4 The crossings, the doors, the day

- The nearest thing to a crossing is a tile from the block's end, so a car's view of who waits and her view of the car are what they are. Lights for people on foot stand at the outer corner of the walk, beside the traffic light's post and not before it.
- Number of events a day: main's within 2 in a hundred, over 18 cities and days 1 to 14, by the same count as the census.
- **A frame**: her screen holds about two thirds of a block and its streets. That is at most 2 lamps, 1 thing with a body, 1 bin, up to 5 trees, and at the main road 8 posts: under 20 sprites and as many shadows more, from one page.
  They are asleep outside her view (`ScenerySprite`). The bend is a lookup in a list of at most three to a side, for walkers on that side only. *Measure* on the long walk: no more than 0.2 ms.

# 4. On today's streets, now

**Yes, nearly all of it.** Today's 64 leaves 42 beside the deepest thing. The player wants to see it in the game soon.

The first step that changes nothing in play: **the owner, and the things with no body and no event rule: street lamps, the modelled traffic lights, the lights for people on foot.** They are drawn over ground where
she, the crowd and the day behave as before. They are not quite nothing: a lamp hides a strip 4 wide, and a walker's line passes through its base. The second half is the bend, which comes in step 2 for trees and lamps too.

It survives the switch because every place is said as "side, tile from the end, pixels from the road's edge" and read through the map's own lattice, never as a number of tiles of 32. At the switch every thing moves with its street and no file of this plan is written again.
**One thing to watch**: the six curly-marmot steps before the switch touch `street_trees.gd`, `prop.gd` and the walker's lane. Steps 1, 2 and 3 here go in before its step C (the crowd's strips) or after it, not beside it.

What waits for the switch: the larger trees on lower sidewalks. What waits for the parks' own steps (feathery-hawk): everything beside a path, since today's parks have none; only lamps and bins in today's parks would have to be laid again.

# 5. The steps

| # | Step | Files | She sees | Waits for | Checks |
|---|---|---|---|---|---|
| 1 | The owner, with lamps, traffic lights and lights for people, no bodies | new `street_things.gd`, `city_thing.gd`, `street_thing_drawer.gd`; `city.gd`, `traffic_light.gd`, the furniture page | lamps on the streets, better lights, lights for people at the main road that follow the signals | R1's pictures being baked | new `test_street_things.gd`: same seed same things, every rule of 1.2 on the suite's seeds; the day's four counts equal main's exactly |
| 2 | The bend: walkers and walking figures go round trees, lamps and light posts | `walker_strategy.gd`, `crowd_lanes.gd`, the figures' walk | nobody walks through a trunk any more | 1 | crowd rig: contacts as 3.2; no body within a foot over 60 s |
| 3 | Events keep off by their own length | `row_ground.gd`, `seal_planner.gd`, the askers in 2.3 | nothing | 1 | `test_row_ground.gd` with a fake list of things; counts within 2 in a hundred |
| 4 | Hydrants with posts, mailboxes, relay mailboxes: the first bodies | owner, drawer | them, and she stops at them | 2, 3 | the 28 px line; the chase; `docs/COSTS.md` made again if a number moves |
| 5 | Newspaper boxes, bicycle stands, the bicycle by day | the same | them | 4 | the same |
| 6 | Bins with their states | the same, `Tuning` (spotted-stork's curve) | bins that fill as the city falls apart | 4 | day 1 all empty, day 14 some overflow, the foot never changes |
| 7 | *the switch G* | curly-marmot's | | | this plan's suites run on the new lattice as they are |
| 8 | Doors as a fact of the map, then the larger trees | new `front_doors.gd`, `building.gd`, the tree part | the three new trees | 7 | no crown over a door, a mouth, a way in |
| 9 | Marks drawn over crowns | the event's mark | a mark is never behind leaves | none; may go first | a picture with a tree in front |
| 10 | Park things | new `park_things.gd`, `city.gd`, `park_people.gd` | parks with paths, benches, lamps, beds | feathery-hawk's hedges and paths | no pocket; the way in free; the dawn's counts in parks |

One mechanism to a step. Each player-facing step brings two pictures of a real screen, one by day and one at night, with her in them, and steps 2 and 4 a short clip of walkers passing.

**What the player judges by eye**: how many there are (a picture of four blocks seen from above, with the numbers of 1.1 and with twice and half); whether a lamp without a body feels wrong; whether walkers' swing looks natural; whether a mailbox she
bumps into on a chase feels fair; whether the lights for people can be read.

# 6. Weighed and set aside

- *Things yield to each day's events*: the street changes overnight and a late unit would take a mailbox away in view.
- *Refuse by tile as for trees*: a van of 140 stands on the mailbox two tiles on.
- *A strip for furniture no walker uses*: a free line for her on every street, and the crowd is the game's main price.
- *Nothing has a body*: she walks through a steel box; the player asked to be careful, and the fountain is solid at its foot.
- *Everything has a body, lamps and trees too*: the player said no to trees.
- *A whole lane over for walkers*: 48 px into the wall lane, through her.
- *Several things with a body on a side*: long vans find no place, and pairs across a sidewalk need sums.
- *A bend only for bodies*: walkers through lamps in plain view, for the sake of one line of code.
- *All things placed by the drawn city (`City._dress_block()`)*: the day's planners cannot ask it.
- *Seeds in the save*: nothing to hold.

**The orchestrator's picks, open to the player**: the numbers of 1.1; no body on lamps and lights; none of it with a body on her own street and the main road; benches without a body as today; the bicycle stand solid without a bicycle; walkers bending into the middle of the sidewalk on today's narrow streets rather than waiting for the new ones.

**Not settled here**: whether the contacts of step 2 stay within one on today's 64 (only the rig says); whether a picture's number of lamps is right; how the two new lights for people stand where the four lights and two lamps of the main road's corner already are, which is for a picture.
