# Where each new thing of the streets and the parks stands (spotted-moose): the one plan

A plan, not a build. It answers the entry spotted-moose (`docs/todo/2026-12-19-spotted-moose/`). The player's words it rests on: the new things are liked and have to be placed with care, mailboxes and hydrants among them (inbox #2445); which extras stay (inbox #2451); the bins fill as the city falls apart (inbox #2454); trees have no hitbox and stay rare because they hide events (PLAYTEST-58); "I want to see everything we planned in game" (inbox #2451). Code is read on origin/main at the revision the evidence README names (`docs/evidence/spotted-moose-plans-2026-12-20/README.md`). A name marked *new* is this plan's proposal. A number called a start value is not a reading of main: the step that can read it writes the reading down, and the gate is set from that.

**Words.**
- A **fixture** is one fixed thing of this plan: a tree, a pole, a box, a bench.
- A **side** is one sidewalk of one street between two crossings: 8 tiles and 256 px long today, 10 tiles and 320 px after the flip. Its tiles are counted from either end, the tile at the crossing being the first.
- **The flip** is step G of curly-marmot's plan (`docs/todo/2026-12-19-curly-marmot/plan.md`), where a street running up gets sidewalks of 80 px and a road of 128, one running across 72 and 96. Today all are 64.
- A **foot** is the ground a fixture stands on. Its **reach** is how far the foot goes from the road's edge.
- A **spot** is the one place of a side where fixtures with a body stand.
- **She** needs 28 px to pass. A **cross-section** is a line straight across one sidewalk.

**What is measured**, on main, six cities, ordinary streets (`docs/evidence/spotted-moose-plans-2026-12-20/probes/results.txt`, on the first revision that README names; the walk, on the second, in `docs/evidence/spotted-moose-plans-2026-12-20/probes/`: the readings `opus-bend-run.txt`, the probe `opus-bend-probe.gd`, the patch `opus-bend.patch`):

| Question | Reading |
|---|---|
| How much sidewalk has a city? | 253 ordinary streets between two crossings, 506 sides, 4048 curb tiles |
| How many events does a day place? | 580, 634, 487 and 540 on days 3, 7, 11 and 14 in six cities, 2241 in all, about 94 a city a day; 1392 on a sidewalk, 456 on a junction box |
| How much curb does a day take? | 661 to 1084 of 24288 curb tiles, 2.7 to 4.5%; 232 to 409 of 3036 sides, 8 to 13% |
| Where along a side? | everywhere alike: 3.5, 4.0, 3.3 and 2.9% of the tiles from the crossing to the middle |
| What does refused ground cost the day? | one curb tile refused on every side: 2240 of 2241. The curb tile at both ends of every side: 2238. Three tiles of both lanes on every second side: 2235. On every side: 2215, which is 1.2% fewer |
| What do today's trees take? | 27 curb tiles a city under a tree's reach |
| What does a body at the curb cost her walk? | one body in the third tile of every block on her side, 12 streets running up, day 1's crowd, 626 s a line. Contacts on main at 32, 36, 40 and 42 px from the road: 1, 1, 4, 4. With the walkers one lane over: 3, 4, 14, 15. With the walkers bent 24 px round it: 13, 8, 3, 3; bent 30 px: 16, 13, 11, 9. Each is one count of one run |

Not measured: the walk on streets running across and past a body two tiles long, any of it on the new streets, the day's count with vans of real length, the frame's time. Each is a check of the step that can measure it.

## 1. Each thing

### 1.1 The rules every fixture keeps

1. **One strip at the curb.** A street fixture stands with its near face 6 px behind the road's edge. The bin's foot has its middle 14 px behind it, so that its trash lies on the sidewalk. Every place across a street is asked of `StreetSection` in px; every place along is px from the side's end. Nothing is written as a count of tiles of 32.
2. **A body where it looks like one.** What is wider than a post and stands at her height has a body: she must never be drawn in front of or behind a thing while her feet are inside it. A post, a lamp, a light and a trunk have none, as today's tree and traffic light have none. A body is the foot as drawn, rounded so that she slides off it, and nothing more.
3. **She keeps 42 px and more.** The deepest reach is 22 px. That leaves 42 of today's 64, 58 of 80, and 53 of 72 beside a bin.
4. **One body to a cross-section.** No body of the day shares a cross-section with a fixture's body. A body of the day that leaves the curb lane open keeps two clear tiles along from it. So a fixture never adds to what the day shuts, and no route rule learns about fixtures.
5. **Nothing stands on a foot.** The ground of anything the day stands or parks keeps 8 px from every foot, with a body or without.
6. **What hides is declared.** A fixture's `hides` box is the ground its picture covers behind it. Nothing that stands still is put there.
   **Rules 5 and 6 begin for a kind with the step that lays it.** Until then today's trees are refused as on main, by the tiles under their reach, and today's traffic lights not at all, so no step changes the day before it shows something.
7. **Kept clear of what she uses.** No foot and no `hides` box within one tile of an alley's mouth, a way into a park, the sidewalk before it and the cell behind it, or a courtyard's archway. The first two tiles of a side hold only traffic lights and lights for people on foot: a closure's barrier and a region wall stand there. Her own street holds no fixture on either sidewalk.
8. **Tested before accepted.** A place that breaks a rule is not taken. Nothing is moved or thinned afterwards. A kind that ends short of its number is short.
9. **Fixed for the run.** Only a look changes by the day.
10. **Nothing looks like a mark.** No yellow or orange but in a lit lamp and a traffic light. Nothing blinks or moves but the two kinds of light.

### 1.2 The streets

Feet are from the pictures' `renders/parts.json` (the box named `under`); a foot is given as it lies on a street running across, along by across. Reach is px from the road's edge on a street running up and on one running across.

| Thing | Body | Foot | Reach up / across | Hides | How many a city | Where |
|---|---|---|---|---|---|---|
| Street tree (today's; from step 18 linden, acacia, birch) | none | pit 32 by 27, trunk 15 by 9 | on the curb lane's line | its crown (1.4) | about 27, as today | today's six runs; two periods apart |
| Street lamp | none | 12 by 8 | 18 / 14 | nothing is refused for it | about 125 at corners, 70 on sides, 22 on the main road | below |
| Traffic light (today's picture, 42 px high; from step 3 the modelled one, 72 px high) | none | 10 by 6 | as today | nothing | 4 to each of the main road's 12 crossings, as today | `TrafficLight.place_of()` |
| Light for people on foot (54 px high, so it comes after the taller traffic light) | none | 10 by 6 | 16 / 12 | nothing | 4 to each crossing of the main road | at both ends of each of the two walks over the main road, beside the walk, facing the walker |
| Hydrant with two posts | one long body | 50 by 10 | 21 / 16 | nothing | 50 | a spot of two tiles, alone |
| Mailbox | body | 15 by 10 | 22 / 16 | 20 px behind it | 25, one at least in each field of 4 by 4 blocks | a spot |
| Relay mailbox | body | 15 by 9 | 20 / 15 | 20 px behind it | 12 | a spot, never within two blocks of a mailbox |
| Newspaper boxes, three | body | 36 by 7 | 17 / 13 | 20 px behind them | 20 | a spot, before a block of shops or a civic block only |
| Bicycle stand, empty | body, as drawn | 24 by 3 | 10 / 9 | nothing | 43 spots of stands | a spot |
| Bicycle stand with a bicycle | body, as drawn | 44 by 8 | 18 / 14 | nothing | in every second spot of stands that has no bin, fixed for the run | the same spots |
| Litter bin | body | 15 by 10 | 22 / 19 | nothing | 50 alone, and about 50 beside another kind, as the rolls give | a spot |

| Thing | May not stand near | How far apart | On which streets |
|---|---|---|---|
| Street tree | rule 7; her door by a tile, as today; from step 18 the distances of 1.4 | two periods along a run | ordinary streets before housing or shops, in the six runs |
| Street lamp | a tree's pit by 16 px; any foot by 8 px; a crossing of the main road | one to a crossing; at most one to a side | every street but her own, a pedestrian street, an alley and a passage |
| Traffic light, light for people on foot | each other by 8 px | as the crossing gives | the main road's crossings |
| Everything with a body | rule 7; the first two tiles of a side; a tree's side; another body's spot | one spot to a side | ordinary streets with two sidewalks, never her own |
| Relay mailbox | a mailbox by two blocks | | as above |
| Newspaper boxes | | | as above, before shops and civic blocks |

- **A spot.** Two sides in five have one, about 200 a city. It takes the third and fourth tile from one end of its side and holds at most 64 px of feet, laid from the third tile's start. The end is rolled, and so is a shift of up to 6 px that is never more than what the feet leave of the 64, so no foot leaves the fourth tile. The rest of the side is one piece for the day: 4 tiles of today's 8, 6 of 10 after the flip. The delivery van of real size, 140 px long, comes after the flip (golden-pelican) and finds one to three tile middles there: three beside a lone mailbox, one beside a full spot.
- **Why the third tile and not the second.** The first two tiles are the mouth's (rule 7). And a walker rounding the corner counts the open tiles of the lane ahead from its own tile and makes no turn into a lane with under three (`WalkerStrategy._sidewalk_after_a_turn()`, `BODY_TURN_CLEARANCE_TILES` 3). A body in the third tile leaves it three, so it still turns in, into the lane along the houses. A body in the second tile would turn it away.
- **What a spot holds.** A hydrant with its posts stands alone. A bin may stand 8 px beside a mailbox, a relay mailbox, the newspaper boxes or a stand, on every second such spot; **the bin is rolled first**. A spot of stands with a bin holds one empty stand (24 + 8 + 15 = 47 px). Without a bin it holds two empty stands (56 px) or one with a bicycle (44 px), half and half. A stand with a bicycle and a bin would be 67 px and does not occur.
- **No spot stands** on her street, the main road, a pedestrian street, an alley, a passage, a street with one sidewalk, a side with trees, a side a lesson of days 1 and 2 stands on, or where rule 7 forbids. A lesson is stood on the tiles of its slot and is not placed when none takes it (`DawnTutorial`), so a spot there could take a lesson away for the run. The route is a pure function of the map (`TutorialRoute.on()`), and the map holds the ground both walks stand on (`CityMap.tutorial_ground()`). Where the lesson's side is not known when the owner is built, neither side of a lesson street (`TutorialGround.Walk.lesson_street_keys()`) holds a spot.
- **Lamps.** One at one corner of every ordinary crossing, the corner rolled, 6 px behind both road edges, between the ends of the two walks. One more on one side in four that has no tree and no spot, in the fourth tile from a rolled end, shifted up to 6 px. On the main road one on each sidewalk of each block, in the fourth tile, and none at its crossings, where eight poles stand already. A lamp keeps 16 px from a tree's pit.
- **What varies from side to side**: whether a side has a spot, which end, the shift, the kind, whether a bin stands beside it, how many stands and which hold a bicycle, which corner a crossing's lamp takes, which sides have a lamp. One kind of tree to a run (step 18). Nothing stands on the tile grid's middles but the trees.
- **The numbers are start values.** The player judges how many on pictures (section 5).

### 1.3 The parks

A hedged park's lawn is 8 by 8 tiles inside its hedge, with paths 40 px wide from each way in to the middle (feathery-hawk). Park fixtures are laid from the block's starting purpose and are fixed for the run, as a quiet square's footing is; the step that builds them says what is drawn after a park is requisitioned.

| Thing | Body | Foot | Where | How many |
|---|---|---|---|---|
| Gatepost | none of its own | 14 by 9 | on the hedge's last piece each side of a way in, which is shut anyway | two a way in |
| Park lamp | none | 12 by 8 | on the lawn, 6 px off a path's edge; one a tile inside each way in, one at the middle | 2 or 3 in a small park, 4 or 5 in a large one |
| Bench | body | 47 by 11 beside a path across, 30 by 18 beside a path up | on the lawn, its front on the path's edge, facing the path; a tile from a way in's cell and from the middle | 1 to 3 a park, one to an arm of the path |
| Park bin | body | 15 by 10 | 8 px beside a bench's end | one to two benches |
| Flower bed, round or long | body | 58 by 37, 66 by 20 | on the lawn, 8 px off a path | 0 to 2 a park |
| Slide | body | 65 by 10 | the playground's ground | once at most |
| Seesaw | body along its beam | about 70 by 6 | the playground's ground | once at most |
| Swing | none, as today's frame | 80 by 26 | where today's stands: day 12's task ends under it | always |
| Sandbox | none | 54 by 31 | the playground's ground | once at most |
| Park tree: oak, maple, birch; woods: beech, fir, bush | none | trunk | off paths, playground, monument and a way in's cells; no crown over a bench, a path south of it or a way in; the fir at the edges | what the spacing lets in; today's count is the cap |

- **A park's bodies keep 40 px** from each other, from the hedge and from the swing, so no park has a pocket. A bench never narrows a path.
- **The order in a park**: monument, swing, the playground's other pieces, gateposts, benches, beds, lamps, bins, trees. The park's people come after all of it and sit on these benches.
- **Nothing stands on a path, in a way in or on the cell behind it.**

### 1.4 What a tree hides

Today's trees stay until the flip. The three larger trees keep the rule of freckled-magpie: on the upper sidewalk of a street running across, the foot 38 px or more beside a door, an alley's mouth or a way in; on the lower one only the pit kept off a door's front; on a street running up 102 px or more south of an opening's south edge or 14 px north of its north edge. They wait for two things. On a road of 64 px a crown from the lower sidewalk reaches into the far sidewalk; on a road of 96 it ends short. And a house's door is not on the map: `Building._build_entrance()` rolls its bay in the drawn house. A crown's `hides` box is the ground on which somebody standing still is nine tenths hidden (42 to 71 px north of the foot on a street running up). A row that stands still is put nowhere in it; a row that walks is let through, hidden for a step at most. Marks over an event are drawn over every crown.

## 2. One owner

### 2.1 The classes and their layer

- **`CityFixtures`** (*new*; model layer, `src/city/city_fixtures.gd`, listed in `tools/layer_map.py`). A pure function of the `CityMap` and of the kinds it is told to lay. Built once when the city stands (where `index_posts()` is called for a finished map) and held by the map. `WorldMap.fixtures()` hands it out, so that the navigator and a figure, which hold a `WorldMap`, can ask; a map that is no city answers an empty one. Nobody works its answers out again.
- **Its three placers**, each a pure function handed the lists laid before it: `StreetTrees` (as it is, its `planted()` now derived once by the owner), `StreetFixturePlan` (*new*, `src/city/street_fixture_plan.gd`: the poles and the spots) and `ParkFixturePlan` (*new*, one calm area). The day asks the owner and never a placer.
- **`Fixture`** (*new*; data layer, `src/city/fixture.gd`): kind, place in px, foot, body shape or none (`GroundShape`), `hides` box, the way it faces. **`FixtureKinds`** (*new*; data layer, `src/city/fixture_kinds.gd`): one row a kind, the lamp one row for the corners and one for the sides, with its sizes from the pictures' own numbers, its share, and **whether the game lays it**. That mark is off for every kind at first; each step that shows a kind sets it, and a probe hands in every kind.
- **`FixtureSprite`** (*new*; world layer, `src/city/fixture_sprite.gd`): draws one fixture from its `Fixture`, kept only near the camera as a `ScenerySprite` is, and carries its physics body where it has one.
- **What the owner answers:**

| Question | Asked by |
|---|---|
| the fixtures in a rect | the city's drawing |
| the tiles the day is refused by the tile: those under a tree's reach, a pole's own tile, and every tile a body's foot touches (equal to `StreetTrees.footprint_tiles()` while only trees stand) | `RowGround`, `SealPlanner`, the recipe runtime |
| whether pieces of ground may stand: nearer than 8 px to no foot and, for a body, in no body's cross-section and two clear tiles from it | the rule of 2.3, the masts, the named askers |
| whether a point lies in a `hides` box | the rule of 2.3 |
| the tiles of the walkers' record: every curb tile a body's foot touches by 4 px or more along the side | the map, once (3.2) |
| how far a figure of a radius steps aside at a place on a side; a free step carried round a body | `EventRouteWalk`; `Navigator.step_round()` (3.3) |
| the fixtures of a kind, the nearest first | the fallen tree (a pit, as today), the mail truck (a mailbox) |

### 2.2 The order of placing, and every seed

All of it is placed once, before any closure, seal, parked vehicle or event of any day. No draw of the city generator moves. Earlier things are ground the later ones keep off.

| Order | What | Seed |
|---|---|---|
| 1 | what stands for the run already: street trees, traffic lights (their places asked of `TrafficSignals`, the model, where `TrafficLight.place_of()` moves in step 5), posts and footings, the alleys' mouths, the ways in | the trees' own, unchanged: `street_tree_runs:<city>` and `street_tree:<city>:<direction>:<line>:<first>:<lane>` |
| 2 | lights for people on foot | none: from the main road's crossings |
| 3 | a crossing's lamp | `fixture_lamp:<city>:<crossing>` |
| 4 | the main road's lamps | `fixture_side_lamp:<city>:<street>:<lane>` |
| 5 | **spot sites, with no kind**: has one, which end; a site is tested for both of its tiles | `fixture_spot:<city>:<street>:<lane>` |
| 6 | mailboxes: field by field in reading order, the site of the field with the lowest value takes it | the value `hash("fixture_mailbox:<city>:<street>:<lane>")`, no stream |
| 7 | relay mailboxes: sites in rising value, each tested against the mailboxes laid | the value `hash("fixture_relay:<city>:<street>:<lane>")` |
| 8 | every other site draws its kind; then every site its bin, its stands and their bicycle, and its shift | the site's own stream of order 5, drawn in this fixed order |
| 9 | the other sides' lamps | `fixture_side_lamp`, as order 4 |
| 10 | a bin's fixed roll for its state | `fixture_bin:<city>:<street>:<lane>` |
| 11 | each park | `park_<kind>:<city>:<block>`, one stream a kind |

`<city>` is `CityMap.city_seed()`, `<street>` a segment's key, `<lane>` the curb lane's offset. Because sites come before kinds, a kind that is not laid yet leaves its sites empty and laying it later moves nothing. A change on one side moves that side, and at most the one mailbox of its field.

### 2.3 How each thing of the day asks

**The day's site keeps off the fixture; the fixture never gives way.** Refusing three tiles of both lanes on every side costs 26 of 2241 placements, and this plan refuses that on two sides in five. A spot that gave way would be gone on one day in ten. The dependence runs one way: the day reads the city.

| Who | How it asks |
|---|---|
| A row the dawn draws, and a row sited on her walk | `RowGround` refuses the owner's tiles, as it refuses a tree's today. **`FixtureGroundRule`** (*new*, a `StreetRule` in `StreetInvalidation`, which judges every candidate plan and every later placement) asks the owner with the ground the row stands on: the pieces of `BodyStance.of_plan(map, plan)`, which lie the way the row lies on its street, and the point it stands at for a row with no body. What stands still is solid at its drawn width (`BodySpec`), so this is the picture's ground too. The rule holds 8 px from every foot, no cross-section of a body, and nothing that stands still in a `hides` box. It reads no other plan. `EventPlan.bounds()` is not that ground: it is the one point a row stands at, or the ends of its route; and the box a picture covers is the simulation's (`EventFootprints`), which a rule of the model may not ask |
| A row that walks a route | judged so at its start and at both ends. Its route is not cut: the walkers' record is not in its mover. It steps aside at a body (3.3) |
| A chaser | no tile and no line of sight is shut to him; his step is carried round a body (3.3) |
| The day's seals | `SealPlanner` steps its row of bodies to the nearest tile along from which they keep 8 px from every foot, by the search that steps off a tree today (`_crosses_a_tree()`) |
| Closures' barriers, region walls and doors | stand in the first two tiles of a side, which hold no fixture with a body |
| The masts | `MastSites.is_eligible()` asks: the one function behind the six sites sampled once a run, the mast added later and the director's siting. A site is fixed for the run, so no mast is refused at a dawn for a fixture |
| The raid's two vans, day 7's van, the neighbor's walk | her street holds no fixture |
| Ambient figures (`dawn_ambient.gd`), and what `ResistanceDirector` and `EventDirector` put down themselves (`spawn_extra()`, a walker or a run sent toward her) | each asks the owner by name before it stands. A run that crosses a sidewalk is sited so that its line clears every body. A scar stands where its event stood, which the rule judged then |
| The fallen tree | asks for a pit, as today; a side with trees has no spot |
| The mail truck | asks for the mailboxes; its own mailbox does not refuse it (plaid-stork) |
| Spoilers, park people, the officers of day 12 | ask in the parks' steps; the officers' way goes by a way in, where nothing stands |

### 2.4 What changes by the day, saves and recipes

- **Three looks, no place.** A bin's state: empty before day 5, then half full and full as `Tuning.degradation_for(day)` rises, overflowing with trash on the ground only in its last third, by the bin's fixed roll; the body never changes and the trash is under everybody's feet. A lamp: lit at dusk, dark in the blackout. The tree of a pit a fallen tree takes is hidden, as today.
- **A save holds nothing of this.** The seed gives it back, and no tile changes, so the format stays.
- **A scene recipe lays only what it lists**, beside its list of trees, so no recorded picture changes.

## 3. What stays true

### 3.1 The guarantees of docs/CITY.md

| Guarantee | Why it holds |
|---|---|
| Every walkable tile is reachable from home | a fixture shuts no tile and writes nothing to the map; 42 px and more stay beside every body, and rule 4 keeps the day's bodies out of that width |
| Two calm areas reachable through the day's closures | no fixture near a way in, its threshold or the cell behind it |
| The narrow targets of days 9, 12 and the last night | no fixture in an alley, a passage or a pedestrian street; the swing stays where it is |
| The street outside home is never closed | her street holds nothing |
| One sidewalk of a route's street stays walkable | rule 4; no fixture on a street with one sidewalk |
| Nothing placed during the walk closes a route | what is sited on the walk is judged by the same rule |
| The lattice is fixed | the owner writes no tile |

The check is in px, on the suite's seeds with a day planned: past every body, with the day's bodies of that side standing, a strip 28 px wide runs through; and she is walked past each kind on both of its sides and slides off it.

### 3.2 The crowd

**A walker of the curb lane changes lane at a body and steps back after it.** The curb lane's walkers go 8 px from the road today, 12 and 10 after the flip, through the strip. Poles and trunks they pass as today. For bodies the map's blocked record gets a layer of its own (*new*, `Mover.FIXTURES`, laid once by the map as the posts are, `BlockedLayer.lay_posts()`). Only the crowd's walkers name it (`WalkerStrategy`, `ClearGround`, and the mover a walker pushed by her moves as, in `Crowd`). They then do what they do at a café's tables (`_step_around_a_body()`, which today is skipped on a map with no bodies of the day and is not skipped where a fixture's tile lies), and `LaneMover._keep_out_of_a_body()` keeps one who steps aside for her out of the tile.

- **Which tiles.** Every curb tile a body's foot touches by 4 px or more along the side. `GroundShape.tiles_under()` is not enough: it takes the tile under the body's middle, and any other only where the body covers that tile's middle. A hydrant's foot, 50 px over two tiles and ending 16 px from the road, misses the second, and walkers would step back into the far post.
- **Not a bend inside the lane.** The run: 13 to 16 contacts on her careless line against 3.
- **Not the day's own record of bodies.** That one is cleared each dawn and is read by every figure on foot.
- **Her price is on the line near the houses**, where the walkers of both lanes pass: 14 and 15 contacts in 626 s against 4, at two and a half times this plan's number of bodies (every side against two in five).

### 3.3 A chase and a walk

**No fixture takes a chase's way or a walk's.** A record of tiles would: a route is cut at the first tile its row cannot pass (`PlanBuilder._along_street_path()`), a chaser steps straight at her and stops at a tile he may not enter (`EventPursuit`; `Navigator.step()` tries the larger and then the smaller part of the step along an axis, and straight along a street the smaller is nothing), and he notices her only along a line of passable tiles (`clear_line()`). So figures read the feet themselves, in px:

- **A figure on a route steps aside at a body**, in the one place every route is walked, `EventRouteWalk._keep_to()`. Routes have several makers (`PlanBuilder`; `EventDirector` for a walker or a run sent toward her; `WayOn.next_leg()` for a further leg; the station's queue), so the route is not the place. The point the route has reached is moved toward the houses by what the owner answers for that place and the figure's radius, rising over 24 px along before the foot and falling after it. The figure goes to that point and has reached its route when it is there. The route itself is not changed, so its length, its beat and every rule that reads it stay. Only a leg that runs along a side is moved. The owner's answer reads only the place, so it cannot drift.
- **A figure that steers freely has its step carried round a body.** `Navigator.step()` stays as it is: a route's walk ends when a step comes back other than asked (`EventRouteWalk._keep_to()`), and the officers' way asks whether a whole leg comes back whole (`ParkCordon._walks_whole()`). A new `Navigator.step_round()` takes that step and then carries it round a body: the step ends on the body's rounded rim, never on its road face from the sidewalk, and a step dead on goes toward the houses. It is never longer than the step asked for. Only those who steer freely call it: `EventPursuit`, `EventGrab`, `EventDeparture`, `RoadblockFarGuard`, and `Navigator.reaches()`, which says whether such a chase arrives. He is never stopped by a body, never walks through one and is never sent into the road by one. She slides round the same body by the engine.
- **She cannot hide behind one**: none is wider than 50 px, both sides are open, and no line of sight is shut.

### 3.4 The number of events, and a frame

- **No density number changes.** If a row drifts past the gate of step 7a, the answer is fewer spots.
- **A frame.** A fixture is one picture kept only near the camera (`ScenerySprite`), as a traffic light is. An ordinary street's screen holds at most 2 lamps, 2 spots of up to 3 pictures and 3 trees, 11; a crossing of the main road 8 poles, 2 lamps and what is beside it, under 20; a park about 34. A dozen bodies at most. Nothing but a light redraws while she stands still.

## 4. Today's streets or the new ones

**Nearly all of it stands on today's streets, and all of it survives the flip**, since every place is px from the road's edge and px from the side's end. On today's 64 px a body leaves 42 px and more. The lane change is measured on today's streets and waits for no step of curly-marmot.

- **Before the flip**: every step up to 15, which is lamps, lights and every body of the streets.
- **After it**: the larger trees (1.4) and the parks, whose hedges, ways in and paths come with step 8 of feathery-hawk.
- **The pictures do not wait for the flip.** The plan of sandy-penguin puts the kit's families (M1 to M4) and the step that installs trees, lamps, signals and the park's things (R1) in the line that runs after the flip. The street's fixtures are rendered already, in three evidence folders, so steps P1 and P2 here install them as a family of their own. The trees' pictures are installed by M4's family, for steps 18 and 19e, which lay them; R1 keeps the quay's lantern and rail.
- **Beside curly-marmot's steps**: step 1 follows W1 (pull request #2457, which writes `world_map.gd` and `city_map.gd`); step 7b is not built beside E2 and S (`seal_planner.gd`); step 8 goes in before W2 and C (`walker_strategy.gd`).

## 5. The steps

One mechanism and one pull request each. A round is built side by side: no two steps of a round write the same file. A step that shows nothing is merged as soon as it is green.

| Round | Built side by side | She sees |
|---|---|---|
| 1 | P1, 1 | nothing |
| 2 | 2, 3, P2 | **lamps at the crossings**; the taller traffic lights |
| 3 | 4, 5 | the lamps lit at dusk |
| 4 | 6, 7a, 7b, 7c, 8, 9, 10 | **the lights for people on foot** |
| 5 | 11 | **hydrants and mailboxes** |
| 6 | 12, then 13, then 15; 14 beside 15 | newspaper boxes, bicycle stands, bins, the other lamps |
| after the flip | 16 and 17, then 18; 19a to 19e in order; 20 any time after 11 | larger trees, the parks, the mail truck |

No release is cut between steps 2 and 4, or lamps stand dark at dusk.

| # | Mechanism | Files | Waits for |
|---|---|---|---|
| P1 | **The pictures of the lamp and the lights are game art** | new `art/illustrated/street-fixtures/`; `assets/atlases/membership.json`, `docs/GRAPHICS.md` | nothing |
| 1 | **The owner holds what stands today**: the trees derived once, handed out by the map, asked by the day in place of `StreetTrees.footprint_tiles()` | new `city_fixtures.gd`, `fixture.gd`; `world_map.gd`, `city_map.gd`, `street_trees.gd`, `row_ground.gd`, `seal_planner.gd`, `scene_recipe_runtime.gd`, `city.gd`, `tools/layer_map.py` | W1 |
| 2 | **A lamp stands at a corner of every ordinary crossing**: sited, drawn, its tile refused to the day, the masts asking | new `street_fixture_plan.gd`, `fixture_kinds.gd`, `fixture_sprite.gd`; `city_fixtures.gd`, `city.gd`, `mast_sites.gd` | 1, P1 |
| 3 | **The main road's traffic lights at real size**, a picture only | `traffic_light.gd`, `traffic_light_drawer.gd` | P1 |
| P2 | **The pictures of the curb's things are game art** | as P1 | P1 |
| 4 | **A lamp is lit at dusk and dark in the blackout** | `fixture_sprite.gd`, `city.gd`, `blackout.gd` | 2 |
| 5 | **The owner sites every street fixture and answers every question of 2.1**; nothing more is laid | `street_fixture_plan.gd`, `fixture_kinds.gd`, `city_fixtures.gd`, `traffic_signals.gd`, `traffic_light.gd` | 2, 3 |
| 6 | **The lights for people on foot show the walk's phase**; rule 5 begins for the main road's lights | `traffic_light.gd`, `traffic_light_drawer.gd`, `fixture_kinds.gd` | 5 |
| 7a | **The rule keeps the day's ground off a fixture** | new `street_rules/fixture_ground_rule.gd`; `street_invalidation.gd` | 5 |
| 7b | **A seal steps off a fixture** | `seal_planner.gd` | 5 |
| 7c | **The named askers ask** | `dawn_ambient.gd`, `resistance_director.gd`, `event_director.gd` | 5 |
| 8 | **A walker changes lane at a fixture's tile** | `mover.gd`, `blocked_layer.gd`, `city_map.gd`, `walker_strategy.gd`, `clear_ground.gd`, `crowd.gd` | 5 |
| 9 | **A figure on a route steps aside at a body** | `event_route_walk.gd`, `event_behaviours.gd` | 5 |
| 10 | **A free step is carried round a body** | `src/world/navigator.gd`, `event_pursuit.gd`, `event_grab.gd`, `event_departure.gd`, `roadblock_far_guard.gd` | 5 |
| 11 | **The first bodies**: hydrant with posts, mailbox, relay mailbox | `fixture_kinds.gd`, `fixture_sprite.gd` | 7a, 7b, 7c, 8, 9, 10, P2 |
| 12 | Newspaper boxes and bicycle stands | `fixture_kinds.gd` | 11 |
| 13 | **The bin stands**, nearly empty | `fixture_kinds.gd` | 12 |
| 14 | **The bin's state follows the day** | `fixture_sprite.gd`, `city.gd` | 13; spotted-stork's item joins here |
| 15 | **Lamps on the sides and on the main road** | `fixture_kinds.gd` | 7a, 13 |
| G | the flip | curly-marmot's | |
| 16 | **Doors are a fact of the map** | new `front_doors.gd`; `building.gd` | G and the step that makes a bay two tiles (N of sandy-penguin) |
| 17 | **Marks are drawn over crowns** | the event's mark | nothing |
| 18 | **Street trees of three kinds at real size**, one kind a run; rules 5 and 6 begin for trees | `tree_pictures.gd`, `street_trees.gd`, `fixture_kinds.gd` | G, 16, 17 |
| 19a | **The owner takes over a park's dressing**, nothing changed | new `park_fixture_plan.gd`; `city_fixtures.gd`, `city.gd` (`_dress_block()` moves into the owner) | feathery-hawk's step 8 |
| 19b | Park lamps, gateposts and bins | `park_fixture_plan.gd`, `fixture_kinds.gd` | 19a, their pictures |
| 19c | Benches, and the park's people on them | the same, `park_people.gd` | 19b; dappled-gecko, a bench from the side, joins |
| 19d | Flower beds and the playground | the same | 19c |
| 19e | Park trees | the same | 19d |
| 20 | **The mail truck stands at a mailbox** | plaid-stork's | 11 |

**Why the corner lamps need neither step 5 nor step 7a.** A corner's lamp stands in the crossing's box and covers one tile, which the owner adds to the tiles `RowGround` refuses. A vehicle at a curb and a seal stand in a side, whose first tile's middle is over 60 px from the lamp. The masts are the one other asker, a line in `is_eligible()`. The test that nothing the day stands touches a foot comes with step 2; if a seed breaks it, the lamps wait for 7a. Nothing is done twice: the tiles stay `RowGround`'s half of the rule and 7a adds the px. The lamps on the sides stand where vans stand and wait for 7a.

**Step P1, for a brief.**
- *What:* a family of PNGs rendered from models, direct and with no SVG, as **illustrated-png** has it under "Rendered from a model": `art/illustrated/street-fixtures/`, each PNG committed alone with no `.import`.
- *Inputs:* `docs/evidence/sandy-penguin-the-streets-furniture-2026-12-19/renders/`, its `parts.json` (for each picture `foot`, the ground point in the picture, `covers`, the foot's box, and `high`) and the scripts beside it (`lights.py`, `make.py`, `sizes.py`). The worktree is made with `--include` for that folder.
- *Pictures, 31:* `street_lamp_<south, east, north, west>` and each with `_lit`; `signal_<south, east, west>_<dark, red, amber, green>` and `signal_north_dark`; `walk_<south, east, west>_<dark, stop, walk>` and `walk_north_dark`.
- *What `assets/atlases/membership.json` gets:* one line a picture in `members` of the group `street_kit`, the group of streets, signals and closures that `traffic_light.gd` draws from; and `src/city/fixture_sprite.gd` in that group's `consumers`, if a consumer may be named before its file exists, otherwise step 2 adds that one line and P2 is merged before or after step 2, not beside it.
- *What is made before that file is free:* everything but its lines. The PNGs in their folder (a picture with no line is baked nowhere, so the game is unchanged), the line in `docs/GRAPHICS.md` that links the evidence folder's README, and the sheet for the pull request: every picture in the game's own pixels, the new traffic light beside today's. The lines and the bake are a second commit when the file is free.
- *Checks:* each PNG equal to its render, byte for byte; `tools/bake-atlases.sh` bakes with no error and `AtlasTable.has_region()` answers true for each name; the game boots with no resource error; the pull request lists each picture's foot and ground point from `parts.json`, which step 2 writes into `FixtureKinds`.
- *The player's yes* to these pictures in the game is inbox #2445 and inbox #2451, read by the orchestrator.
- *P2 is the same* with 32 pictures from `docs/evidence/sandy-penguin-mailbox-and-hydrants-2026-12-19/renders/` (`hydrant_<way>`, `post`, `mailbox_<way>`, `relay_box_<way>`, `news_boxes_<way>`, `bike_stand_across`, `bike_stand_up`, `bicycle_<way>`) and `docs/evidence/spotted-stork-the-bin-filling-2026-12-20/renders/` (`bin_empty`, `bin_half`, `bin_full`, `bin_over_<a, b, c>`, `bin_trash_<a, b, c>`).

**Step 1, for a brief.**
- *What:* `CityFixtures` and `Fixture` as 2.1 has them, holding today's street trees and nothing else. No rule, no number and no picture changes.
- *Files:* new `src/city/city_fixtures.gd` (model) and `src/city/fixture.gd` (data), both listed in `tools/layer_map.py`. `city_map.gd` builds the owner once for a finished map, where `index_posts()` runs, and for a recipe's map from its listed trees (`recipe_tree_tiles()`). `world_map.gd` gets `fixtures()`, which answers an empty owner on a map that is no city. `street_trees.gd` stays the placer: its `planted()` is called once, by the owner, and what its other static functions answer (`footprint_tiles()`, `pit_nearest()`, `pits_nearest_first()`, `segment_keys_with_trees()`) is asked of the owner. The three readers of `footprint_tiles()` change over (`row_ground.gd`, `seal_planner.gd`, `scene_recipe_runtime.gd`), and so does `City._spawn_street_trees()`.
- *Inputs:* sections 2.1 and 2.2 of this plan; `street_trees.gd` whole; the skills **city**, **designing-classes**, **godot**, **verify** and **writing-tests**.
- *Checks:* `tests/probes/placement_fingerprint.gd` equal to main, read on the builder's own main first. A suite of the owner alone: on the suite's seeds its trees are `StreetTrees.planted()`'s and its tiles `footprint_tiles()`'s; asked twice it answers the same objects and has called the placer once; an interior's map answers an empty owner; a recipe's map holds the trees it lists. `tools/check_layers.py` passes. `tests/probes/m115_tree_rarity.gd` reads as on main.
- *It does not touch* `membership.json` or any picture.

**Checks and gates.** A figure from main is read again on the builder's own main with the same probe and seeds before it is compared.

| Step | Holds |
|---|---|
| 2 | `tests/probes/placement_rows.gd` on six cities, days 3, 7, 11, 14, beside main's 2241, read once and written down: the curb tile at both ends of every side reads 2238, the box's own corner was never read. Start value: 2230 or more. Nothing the day stands touches a lamp's foot, as a test on the suite's seeds. Six masts on every seed. On days 1 and 2 every lesson main places stands. The idle redraws (`tests/probes/brisk_koala_idle_redraws.gd`) |
| 3 | every head where main has it, the lamps' colors by the phase as on main; no rule and no ground changes |
| 4 | lit below a share of the day's light that the step names, dark in the blackout and with `--blackout`; nothing redraws while she stands still |
| 5 | the game's fingerprint equal to step 2's, since nothing more is laid. A census suite with every kind handed in: every rule of 1.1 on the suite's seeds, the same seed the same list, a kind left out moves no other, a mailbox in every field that has a site, no spot on a lesson's side |
| 6 | a figure green while the walk over the main road is open to walkers and red otherwise, dark in the blackout; the day's count beside main with rule 5 on for the eight poles |
| 7a | with every kind handed in, `placement_rows.gd` on the same six cities and four days. Start values: 2215 or more of 2241 (the reading for a wider refusal, three tiles of both lanes on every side), each day within 2% of main's 580, 634, 487 and 540; each row printed beside main. No ground of the day within 8 px of a foot and no body in a body's cross-section, as a test. **On days 1 and 2 every lesson main places stands**, on the suite's seeds and on 18 cities. The game's own fingerprint equal to main's but for the lamps |
| 7b, 7c | a seal, an ambient figure, and a walker or a run the director sends, each sited beside every kind, stand clear of it; six masts on every seed with every kind handed in |
| 8 | a suite with tiles laid by hand: a walker steps over and back, none ends a tick in the tile, a walker pushed by her is not pushed into it, a side whose other lane is shut too turns its walkers round, a walker rounding the corner toward a body in the third tile turns in |
| 9 | a patrol made by `PlanBuilder`, a dog walker sent by the director and one that takes a further leg each pass each kind, reach the end of their route and are never in a foot |
| 10 | a chaser run straight at each kind from the road, from the houses and along the curb passes it and never stands in it or, coming along the sidewalk, on the road. A chase down a side with a spot ends with the gap of the chase with none, to 10 px (a start value). `Navigator.step()` answers every step as on main |
| 11 | the walk of the run, kept as a probe (the run's own, without its two bend modes and handing its listener back), over two days' crowds: on her two careless lines, 32 and 36 px from the road, together at most 14 contacts in 626 s a line (the run: 7; the bends: 21 and 29), and on all four lines together at most 48 (the run: 36). Both are start values, about two steps of chance above the reading. Streets running across and a body two tiles long are read for the first time, written down, and judged on the player's clip. The strip of 28 px (3.1). The crowd's floor and contacts (`tests/crowd_rig.gd`) beside main. The frame's time on the long walk, read as **verify** says a measurement is read, with the build's own spread beside it |
| 12, 13, 15 | the rules as a test in the game's own cities; `placement_rows.gd` inside 7a's gate; the idle redraws; the pictures of a screen counted against 3.4 |
| 14 | days 1 to 4 every bin empty; day 14 some overflow; the foot the same on every day |
| G | every suite of this plan on the new lattice as it is; the walk of step 11 read again; the day's count beside main with vans of real length |
| 18 | no crown over a door, a mouth or a way in on the suite's seeds; nothing that stands still in a `hides` box; `placement_rows.gd` beside main with rules 5 and 6 on for trees |
| 19a | every prop of every park where main has it, on every day of a park's arc |
| 19b to 19e | the strip of 28 px in every park; calm areas as on main; day 12's swing reached; the walkable tiles the same at every stage of a park's arc (`tests/test_blocks.gd`); the frame's time in a park, read as step 11's |

**What the player judges, and how it is shown.** Pictures and clips go into each step's pull request, stills from `tools/shot.sh` with her in them, by day and at dusk.

- **The pictures themselves**: P1's and P2's sheets, in the game's own pixels.
- **Whether a lamp, a light and a tree she walks through look wrong**: step 2's stills and a clip.
- **How many**: four blocks from above with the numbers of 1.2, with half and with twice, before step 11 is merged.
- **Whether the walkers' step to the other lane looks natural**, on a street running up and one running across, and whether a hydrant she slides off in a chase feels fair: step 11's clip.
- **Whether the bins tell the decline**: one bin on days 3, 8 and 14.
- **A crossing of the main road with its eight poles**; a stretch of curb with a spot and a parked van; a park's path with bench, lamp, bin and bed.

## 6. Weighed and set aside

- **The fixture gives way to the day**: about twenty spots would vanish a city each day, some in her view.
- **A bend inside the lane for walkers**: four times the contacts on her careless line.
- **A tile record read by every figure**: by arithmetic it cuts two curb-lane walks in three (a dog walker's 30 tiles pass two sides, and two sides in five have a spot), it stops a chaser at a mailbox, and it hides her behind one.
- **Bodies for poles and trunks**: against the player's word on trees, and each costs the walkers a lane.
- **No body for a bin, a bench or a slide**: she is drawn in a thing as wide as the stroller.
- **Three bodies for a hydrant and its posts**: pockets of 13 px.
- **A body larger than what is drawn** (an empty bicycle stand as wide as a bicycle): she is stopped by air.
- **Bicycles that come and go by the day**: ground that opens and shuts.
- **A row's length in `RowGround`'s question**: whole tiles refuse a third more than the box, three scans a dawn, and the rule exists twice.
- **The carrying round inside `Navigator.step()`**: it ends every walked route at the first body and refuses the officers their way.
- **A route bent where it is made**: routes have four makers and one walker.
- **The pictures left to the kit's own line** (M4 and R1 of sandy-penguin): that line runs after the flip, so nothing would be seen before it.
- **Masts asked at dawn**: a mast gone for the run.
- **A lamp in the middle of a side, and one on every side**: no place left for a long van.
- **A cap on a crossing's poles**: the main road's crossing has eight.
- **Kinds laid one after another from shuffled lists**: a kind added later moves what stood.
- **Fixtures along the houses**: they hide doors and windows and stand in the other lane.
- **Draws from the city generator's stream; places in the save; places on tile middles; thinning after placing; a keep-clear list in each row.**
- **Fire alarm, telephone, parking meter, street sign**: out by the player's word (inbox #2451).

**Picks, the orchestrator's to confirm and open to the player**: every number of 1.2 and 1.3; which things have a body; no fixture on her street; no spot on a lesson's side; a spot in the third and fourth tile; one kind of tree to a run; every step up to 15 before the flip; that the player's words on the pictures (inbox #2445, inbox #2451) are the yes that lets them into the game.

## For the player

Nothing waits for an answer. How many, and how each thing looks to walk past, is judged on the pictures of section 5 and in the game.

**Told:**
- hydrants, mailboxes, newspaper boxes, bicycle stands, bins, benches, flower beds, the slide and the seesaw stop her; lamps, lights, trees, the swing and the sandbox do not;
- the walkers of the crowd step to the other lane at such a thing and back;
- her own street and the main road have no boxes and no bins, and her street no lamp but at its crossings;
- the sidewalks the lessons of days 1 and 2 stand on have no boxes and no bins either;
- the first thing seen is a lamp at the crossings, then the lights for people on foot at the main road, then hydrants and mailboxes;
- the three larger street trees and the parks' things come after the streets change.
