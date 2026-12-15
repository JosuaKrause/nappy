# Critique of design.md (the Fable plan), by the Opus side

Read against main at 0978a1d89, one commit past the 26f9d0cb7 both plans were read on, the skills **city**,
**crowd-traffic**, **events**, **balance**, **designing-classes** and **board**, and the player's words in
amber-lemur (#2336 statements 1 to 44, #2343) and the entry golden-pelican on queue-file-sizes-and-clips. A number
marked *computed* is worked out here from the constants named beside it; the one probe is in section 5.

Sections: 1, where design.md is wrong (and, where plan-opus.md is wrong on the same point, that too); 2, what it
leaves out; 3, where it decides a noise number the player left for later; 4, where design.md is right and
plan-opus.md wrong, conceded; 5, the probe; 6, what the merged plan should take from each.

## 1. Where design.md is wrong

### 1.1 The amber is sized from the wrong car (3.4)

design.md puts the car's middle on the box's edge when the amber starts ("the car's middle is out... its tail at
real size needs 268") and gets 2.1 s. That is not the car the code lets through. A car keeps going on amber when its
**nose is within its braking distance of the box's near edge**: `LaneMover.box_held()` (lane_mover.gd:1302-1314,
`distance <= CAR_JUNCTION_SIGHT and distance < CarStrategy.braking_distance(_speed)`), with `distance_to_junction()`
measured from the nose (lane_mover.gd:995-997, give_way.gd:41-42) to the near edge of the box, and the box is the
whole corridor, sidewalks included (`GiveWay.box_near_edge()`, give_way.gd:35-37, `STREET_WIDTH` tiles). At the
slowest cruise (`CAR_SPEED.x` 130) braking takes `130² / (2 × CAR_BRAKE 320)` = 26.4 px.

So the car the amber must clear has 26.4 to the box, the box, and its whole length to go (*computed*):

| case | distance | at 130 px/s |
|---|---|---|
| today, any box: 26.4 + 192 + 52 | 270.4 | 2.08 s, over today's 2.0 already |
| Q, a side street's car across the main road (box 224, car 88.5 long heading across) | 338.9 | **2.61 s** |
| Q, the same car counted out once its tail passes the main road's far curb (160 into the box) | 274.9 | 2.11 s |
| Q, a main road car across a side street's box (192, car 56.9 long heading up) | 275.3 | 2.12 s |

design.md's 2.1 s leaves the tail 66 px inside the main road's box; plan-opus.md's 2.5 s (section 3.4, which
measured from `CAR_STOP_LINE_SETBACK` instead) leaves it 14 px inside. Both are wrong, and the Opus figure is wrong
for the same reason. What the merged plan needs is (a) the fairness suite stating the relation from
`CarStrategy.braking_distance(CAR_SPEED.x)`, the box's own size per direction and the footprint's length, not from a
copy of the arithmetic, and (b) one decision on where "out" is, the box's far edge (`tuning.gd:243-246` says
"out the far side... against a 192px junction", the box) or the far curb. By the box it is about 2.65 s, and the main
road's green falls from 8.07 s to 17.07 − 5 − 2 × 2.65 = 6.77 s, a sixth of it, which is a traffic capacity change
**balance** asks to have measured (the stopped share on the main road) in the pull request that moves it.

### 1.2 The horn is short at real size on both kinds of street, because it is measured from the car's middle (3.5)

`Crowd._horn()` sounds when she is ahead of the car's **centre** by up to `speed × CAR_HORN_TIME`
(crowd.gd:1472-1476); `CarStrike.hits()` strikes when she is ahead of the centre by `CAR_STRIKE_HALF_LENGTH`
(car_strike.gd:17-18), the nose. So the warning she actually gets is `CAR_HORN_TIME − half_length / speed`, and
`tests/test_tuning_fairness.gd:30-34` checks only `CAR_HORN_TIME >= required_horn_time()`. Today that costs
26 / 130 = 0.20 s at the slowest cruise, and 1.6 − 0.20 = 1.40 s happens to clear the required 1.39. At real size
(*computed*):

| | horn | half-length on its heading | warning left at 130 | required |
|---|---|---|---|---|
| street running across, design.md and plan-opus.md | 1.6 | 44.3 | **1.26 s** | 1.39 |
| street running up, design.md | 2.4 | 28.5 | 2.18 s | 2.09 |
| street running up, plan-opus.md | 2.2 | 28.5 | **1.98 s** | 2.09 |

design.md's "1.6 holds the first" is false at real size. The clean fix is to measure the horn from the nose (her
distance ahead less the footprint's half-length along the heading), so the horn is exactly `CAR_HORN_TIME` of travel
before the strike, as **crowd-traffic** words the contract; then 1.6 across and 2.2 up both hold, and the horn's
watch becomes the fastest car's travel **plus** the half-length: 185 × 1.6 + 44.3 = 340 across,
185 × 2.2 + 28.5 = 436 up (not 296 and 444/408). The alternative, a longer horn everywhere, is a noise change the
player left for later (amber-lemur #2336 statement 5).

A side note on the same lines: the horn's width is twice the strike's (`> CAR_STRIKE_HALF_WIDTH * 2.0`,
crowd.gd:1478), so "the strike box, the horn's box and the caret stay one box" (4.3) is not what the code does today;
the merged plan should say which footprint width each reads.

### 1.3 The turn's lateral relation is checked at the wrong radius (4.2)

design.md turns a car on a quarter ellipse with half-axes 24 and 16 on the screen and says `CAR_TURN_RADIUS_MIN` and
the relation `tests/test_turns.gd` states (`CAR_TURN_SPEED² / radius` under `CarStrategy.CAR_BRAKE` 320,
tuning.gd:667-668, 225 today) "are stated over the smaller half-axis". An ellipse's tightest bend is not its smaller
half-axis but `b² / a` = 16² / 24 = **10.7 px**, at the end where the car heads up the screen; there
60² / 10.7 = **338 > 320** (*computed*). Driven at a constant 60 px/s on the screen, the near-arm turn breaks the
relation the suite states, and the suite as design.md words it would not see it. Stated in the real ground, which is
what plan-opus.md does (section 4), the same path is a near circle of 24 to 24.9 and the relation is 150. The shape
of the two plans is the same (plan-opus's real circle of 24.9 is an ellipse of 24.9 by 16 on the screen); the frame
the check is made in is what differs, and the real ground is the one in which "corner no harder than it can brake"
and "no pivot" mean anything for a body that is itself foreshortened.

### 1.4 The dawn still reads every body as a disc, and design.md makes the disc a van's half diagonal (6.1, 8.3)

design.md makes a parked vehicle's live body `GroundShape.rect()` and moves the role to `BodyStance`, but leaves the
dawn's readers on `EventPlan.blocking_radius()`, which is a disc (`maxf(obstructs_within(), catch_shuts_within())`,
event_plan.gd:366-367), and section 8.3 says a parked vehicle's reach becomes "its rectangle's half diagonal". The
readers: `OneSidewalkOpenRule` (one_sidewalk_open_rule.gd:97, 134, 151), `RouteGroundRule` (route_ground_rule.gd:60),
`MainRoadOpenRule` (main_road_open_rule.gd:30), `RuledRoadblockGround` (ruled_roadblock_ground.gd:118, 127, 145),
`SealPlanner` (seal_planner.gd:837, 913, 1026) and `EventScheduler.blocked_by()` (event_scheduler.gd:549).

For the delivery van centred on a sidewalk across, the half diagonal of 85.9 × 32.3 is 45.9, where its half-depth
across the street is 16.2. `OneSidewalkOpenRule._streets_reached_by()` adds her 14: 59.9 from the van's middle, 28 px
past the curb into the road, and into the crossing street's segment when the van is within 60 of a box. So the
segments the dawn asks about, and what `SealPlanner` and the roadblock's ground refuse, change with the van's size:
"blocked paths will still be blocked the same way" (amber-lemur #2336 statement 5) is not kept, and design.md's
suite (6.3) checks `BodyStance` and a walk, never the dawn's reading, so the drift is not caught. plan-opus.md
section 6 has these readers ask the body's pieces (`BodyStance.pieces()`, `GroundShape.distance_to_spine()`) and
its suite checks that the dawn's "shut" agrees with the footprint's; the merged plan keeps that.

### 1.5 The role has no street to ask (6.1)

"`EventScheduler.role_for()` ... asks the stance's answer". It cannot: the role is decided from the row alone,
"read here off the def alone because a role is decided before any tile exists to ask the map about"
(event_scheduler.gd:512-517), while the stance needs a street and its direction, and at Q a vehicle's footprint
across the sidewalk differs by direction (32.3 across, 50.2 up for the delivery van). The merged plan needs the role
worked out for both directions from the footprint, and a load-time check that the two agree (they do for every
vehicle at Q: each shuts both ways), failing a row where they would not.

### 1.6 The backing truck's length is a guess, and its tail is not in a yard (6.2, 12)

design.md says "86 or more" and asks the player whether its "tail is drawn inside the yard's opening". The truck's
model on #2328 measures it: "on the ground, long, wide and high": 58.2, 29.8, 34.7 at today's scale
(`docs/evidence/brisk-toad-blender-backing-truck-2026-12-14/numbers.json` on art-brisk-toad-backing-truck), so
**110.6 long** at 1.9, plan-opus.md's figure. The row stands `AGAINST_THE_BUILDING` on any sidewalk tile
(event_catalogue.gd:1810-1813); there is no yard tile. On a street running up, nose at the curb puts 46.6 px of truck
inside a building's wall, and tail at the wall puts 46.6 px into the road, over the near lane's middle (24): those are
the two real options, and design.md's question to the player describes neither.

### 1.7 The 26 scene recipes are missing

`scene-recipes/` holds 26 recipes written in tiles and pixels of seeded cities (`task-09-crossing.json`: the mark at
tile [108, 49], posters at px [3792, 1360]). Changing the city a seed builds breaks them: the Opus probe on 7-tile
streets stopped `test_city_map.gd` with a script error on an authored scene, and `tests/test_scene_recipe*.gd` read
them. design.md names `RecipeCityBuilder` in a table and nothing else; its flip (pull request 6) has to redraft all
26 with `tools/scene-draft.sh`, or it is red.

### 1.8 A crowd car already strikes only on the road (4.3)

"A crowd car strikes only a body on the road... Today nothing says so... so the rule is written into the strike".
It is written: `var on_the_road := Tile.is_road(_map.tile_type_at_world(here))` (crowd.gd:1317) and
`if not on_the_road: continue` before both the strike and the horn (crowd.gd:1351). Nothing to build; the sentence
should go, or a pull request will be briefed to add what is there.

### 1.9 Smaller points

- **The shared middle tile** (4.1): "a body ... on the middle tile stops both directions". `GroundShape.tiles_under()`
  takes a tile when a body covers its middle, and its reason is that "a car sits on its lane centre, which is a tile
  centre" (ground_shape.gd:120-127). On a road of 96 the line is the middle tile's middle (48 from the curb), so any
  standing body that reaches the line, in one lane, shuts both: a body as wide as the fire truck (53.2) or the army
  truck and unmarked van (49.4) centred in its 48 lane reaches 50.6 and 48.7 from the curb. That is more shut than
  today, where a body in one lane shuts one. plan-opus.md has the opposite fault (a lane named by tile 2 with its
  middle at 24 sees nothing on tile 3). The merged plan should read a lane's clearance as the body's distance to the
  lane's middle line (`distance_to_spine()`), the way `CarStrategy.FIGURE_WIDEST` already reads figures, not by tile
  middles.
- **"The flip, a change of four numbers"** (1): pull request 6 also carries the third road tile, the three-tile
  crossings, the bridge and tunnel remade to 96, the closure pictures at 224, the horn, the amber, the save, the docs
  and (1.7) the recipes.
- **"Nothing else merges between 1 and 2"** (10) holds the repository while about eleven branches run, so that the old
  names can live on in an allowlist in between; **designing-classes** counts "a forwarder kept for an old name so
  callers or tests need not change" as legacy holding a clean design back. One pull request for `src/` and `tests/`
  together (plan-opus.md's first) is larger and needs no freeze.
- **The footprint along a diagonal heading** "the ellipse through the two" (4.3) is an approximation: a real box seen
  through the view is a parallelogram, not a box on the screen. plan-opus.md's mapping (her offset's y over 0.643, the
  box in the real ground) is exact at every heading of a turn for the same cost.
- **market_stall** is listed at 56 across, 4 / 4 (6.2). The row is a segment of 4 with a rounding of 24 laid along
  the street (`SPREAD`, probes-fable/bodies_today.out.txt), so across the sidewalk it covers 48: 8 / 8. It shuts
  either way.
- **The police car is a model in the game on main** since #2267 merged (0978a1d89). design.md's "Only the crowd's car
  is a model in the game on main" and pull request 9's "#2267 (in first)" are out of date, as is plan-opus.md's
  table; the merged plan starts the event vehicles from the police car's `ModelledVehicle`.

## 2. What design.md leaves out

- **Pop-in.** A car is recycled when it is `Tuning.OUT_OF_SIGHT` (420) from the crowd's centre point, "the round
  number outside the viewport's own far corner" (lane_mover.gd:745-752). The viewport is 640 by 360 at zoom 2, its
  corner 367 from the middle, so the margin is 53 px. The fire truck's half-length across is 55.7, over it; a
  real-size car drawn with its height reaches about as far. `tests/test_no_pop_in.gd` has to be run, and the margin
  measured, in the pull request that enlarges each vehicle; design.md does not mention it.
- **The lethal backing truck.** `reversing_lorry` ends the day at its core: field inner radius 46, body 28, "28 + her
  own 14 is inside the 46 that ends the day" (event_catalogue.gd:1815-1821), and `EventDef.validate()` refuses a
  row whose `solid_reach()` plus her radius reaches the inner radius (event_def.gd:1495-1503). At real size (110.6 by 49.4 on the ground), by
  design.md's own reach, a rectangle's half diagonal, it is 43 across (71.1 by 49.4 as seen) and 58 up (110.6 by
  31.8), each plus her 14 over 46: the row is refused on load, or, if 46 is moved to pass, its field changes, a noise
  and danger number. plan-opus.md misses this too. The fix that moves no number:
  `validate()` asks the body's nearest approach, its smallest half-extent on the ground plus her 14, which is where
  she can get closest; for the truck that is 24.7 + 14 = 38.7 across and 15.9 + 14 = 29.9 up, both under 46.
- **"Show all objects we did so far in their new size with animation"** (amber-lemur #2336 statement 44), and clips on
  the pull request, not the Dropbox (#2343). Neither plan has a step for it. The merged order should say which pull
  request carries the clips of every vehicle at real size, in motion, embedded in its description.

## 3. Where design.md decides a noise number the player left for later

The player: placement and blocking stay, "only thing will be the noise impact but we can figure that out once we
decide on the right sizes" (amber-lemur #2336 statement 5). design.md decides two noise numbers ahead of that:

- 4.3: "If the stopped share rises, the count comes down until it is today's" (`CROWD_CARS_PER_ACT`), and
- 9: if `tests/crowd_rig.gd`'s floor checks fail at the flip, "the car's outer radius takes the 24 px the far lane
  moved" (`CAR_OUTER_RADIUS` 104).

Fewer cars and a wider car field are the noise decision itself. design.md is right that the floor checks are the
relation most likely to fail at the flip, and plan-opus.md does not name them at all; but the merged plan should stop
there and put the measurement before the player, the pull request waiting, rather than pick the number.

## 4. Where design.md is right and plan-opus.md wrong (conceded)

- **The lattice handed in, not static** (3.2). plan-opus.md keeps `CityMap`'s statics over `Tuning` constants, and
  then promises "a generator test on a lattice of 7" in its first pull request, which a constant cannot give.
  design.md's `StreetLattice`, handed to `CityMap` and to the map-less statics by the composition root, with a 7-and-6
  fixture from the first pull request, is what **designing-classes** asks ("a component is handed what it depends on,
  never fetching it from ... a static") and lets every later mechanism be tested on Q's streets before the flip.
- **The sidewalk lanes' spread by inner and outer, not by parity** (4.1). `CrowdLanes.walker_lane_centre()` pushes an
  odd offset +8 and an even one −8 (crowd_lanes.gd:98-102). On a street of 7 the far sidewalk is offsets 5 and 6, so
  parity pushes the inner lane outward and the outer inward, pulling the two together; plan-opus.md lists [0, 1, 5, 6]
  and misses it.
- **The far lane moves 24, not 8** (9). On a street running up the far lane's middle goes from 48 to 72 from its
  curb. plan-opus.md section 8 says "a car is 8 px further from the sidewalk", true of the near lane only.
- **A turning car takes the longer horn** (3.5). plan-opus.md's "a time per direction of the street the car drives
  along" leaves a car on a street running across, turning into one running up, sounding 1.6 at her on the wide road's
  crossing.
- **The checkpoint's boom as long as the road** (7.1). plan-opus.md lengthens the arm in the picture and keeps the body
  at 64; **events** has a still thing "solid at half its silhouette", which design.md keeps.
- **A parked vehicle keeps off a junction's corner** (8.3). plan-opus.md does not see that an 86-long van centred on a
  tile beside a box reaches 27 px into the corner. It is a placement change, so the player is told.
- **The repair van across the screen** (6.2): with its hole beside it, 52.3 deep, at the curb leaving 11.7, as the
  study's places-at-q shows; plan-opus.md centres the van and puts the site "beside it along the street" there, which
  the study keeps for streets running up.
- **The save's format goes up once** (3.6). `GameSave.FORMAT_VERSION` moves "only when the shape ... changes, or when
  the city a seed generates changes" (src/autoload/game_save.gd:81-87); plan-opus.md's second bump for a dawn that places
  differently is not that.
- **Every sidewalk body listed** (6.2), from a probe of every row: the poster crew, the leaf blower, the burning
  building's front, the steam vent and crater, the checkpoint post and a soft seal's pair, which plan-opus.md's table
  leaves out though the task asks for every one.
- **The footprint table generated at a model's install** (5.2), which golden-pelican asks ("measured from its model
  and not written by hand"); plan-opus.md writes the table by hand with the script named beside each line.
- **The route search's cells as bands** (3.3): the probe in section 5 shows `RouteTree` breaks on two-tile cells
  over odd streets (636 failures), which plan-opus.md's own probe did not run.
- **The forks in the board's form** (12): question, context, pick, You, Me, each "(built on my pick)". plan-opus.md's
  one question is prose.

## 5. The probe

A copy of main at 0978a1d89 under /tmp (git archive, outside the repository) with `STREET_WIDTH` 7 on both axes, the
same change plan-opus.md's probe made, running the route suites that probe did not:
`tools/test.sh test_route_tree test_calm_edge test_route_lines test_resistance_reach_narrow`.

Output: `probes-opus/route-tree-odd-width.out.txt` (the suite lines and every failure). 117,518 checks, **638
failures**: `test_calm_edge` and `test_route_lines` pass; `test_route_tree` fails 636 times, 521 of them "(block)'s
route stands on the main road only where it crosses at a junction", 69 "a street a route runs through is on the
tree", 27 "calm area ... is reachable, so it is on the tree", and the cell-stepping checks ("the next cell of her
route is ahead"); `test_resistance_reach_narrow` fails once, day 14 of seed 355218, the last night's target reachable
from none of its 2 tiles.

Read: plan-opus.md's claim that the two-tile cells survive odd streets ("the header's sentence is a convenience the
grid does not rest on", its section 3.2) holds for `ReachabilityGrid` alone, which its probe ran; `RouteTree` rests
on it. Its rule that "a junction box is kept whole, all nine cells of it" assumes "the box is exactly three by three
`ReachabilityGrid` cells and a cell is never half in it" (route_tree.gd:888-894), and with a box starting on an odd
tile a cell straddles the box and the block, so routes are read as walking along the main road and calm areas fall
off the tree. design.md's cells as the lattice's bands (2, 3 and 2 tiles across a street running up) keep every box
three by three cells and every cell wholly box, sidewalk, road or block, which is the property these checks rest on.
**design.md is right here, and plan-opus.md's section 3.2 is wrong.** (The probe's lattice is 7 by 7, not Q's 7 by 6,
and carries none of plan-opus.md's alley fix; on Q's lattice only every other street running up starts on an odd
tile, so fewer cells straddle, but the same rule breaks at each.)

## 6. What the merged plan should take

- From design.md: the lattice as an injected object with a 7-and-6 fixture; the cells as bands (section 5); lanes as
  records with inner and outer sidewalk lanes; the longer horn for a turning car; the boom at the road's length; the
  junction corner for a parked van; the repair van's hole beside it across; one save bump; the full list of sidewalk
  bodies; the generated footprint table; the board's form.
- From plan-opus.md: the dawn's readers on the body's pieces, and a suite that checks the dawn's reading agrees with
  the footprint; the turn and the strike box in the real ground; the 26 recipes in the flip; the backing truck's
  measured 110.6 and its two real stances; the pop-in margin; the noise left to the player with the measurements.
- New to both: the horn measured from the nose (1.2); the amber from the commit rule and a decision on the far edge
  (1.1); a lane read by the body's distance to its line, not by tile middles (1.9); `validate()`'s nearest approach
  for the lethal backing truck (2); the clips of every vehicle at real size on a pull request (2); #2267 merged.
