# Real-size vehicles on Q's streets: the plan

The plan of the queue entry golden-pelican, real-size vehicles on footprint-sized streets (its first
item, the design). **Signed by both planners, the Fable side and the Opus side**: each wrote a plan
(`docs/evidence/golden-pelican-plans-2026-12-15/design.md`, `docs/evidence/golden-pelican-plans-2026-12-15/plan-opus.md`), criticized the other's, and answered over two rounds (`docs/evidence/golden-pelican-plans-2026-12-15/discussion/`);
nothing is left disagreed (section 12). Read against main at 674aeeb1d. Numbers are from the size
study (#2338, #2339), the models' own files on their branches, the probes in `docs/evidence/golden-pelican-plans-2026-12-15/probes-fable/` and
`docs/evidence/golden-pelican-plans-2026-12-15/probes-opus/`, or worked out here from constants named beside them. Nothing is built.

**The city's scale is redesigned, and part of this plan with it.** The player has since
decided that the whole city is drawn bigger around real-size people and vehicles, modelled in
Blender: "option 1 -- the shops were also always too small. let's redraw everything there to fit
-- and by redraw I mean model in blender. that way we can do the shops properly and get the correct
water tower shadows etc etc" (inbox #2348 in woolly-elk), where option 1 was the city drawn bigger,
doors as tall as a person, against only a finer grid. The signed plan of that work is
`docs/todo/2026-12-14-sandy-penguin/plan.md` (the entry sandy-penguin, the city drawn and modelled
at people's scale); its section 11 names every line of this plan it replaces, and its section 5 the
order in which G to K are built with it. What does not depend on the scale stands, B to F: the
street layout as one object (the lattice), streets of odd width, the route search's cells as the
lattice's bands, lanes and turns of any width, what spans a street placed by band, and the horn
timed from the car's nose.

**Changed after the signature, by the fixer of the pull request's review**, so signed by neither
planner and criticized by neither, each open to the player's overturn: the hard seal's wreck row (5.2); the repair van's work site wholly
on the sidewalk (5.2, the player's later word); the turn's least radius taken from the lattice
(3.4); the note on the city's new scale above; and that the truck backing into a building stands
only on streets running up the screen (4.2, 5.2 and 11), found by a later review; and that an
alley starts on the boundary of a route cell and not on an even tile of the map (3.2), since the signed rule was for cells counted from the map's corner and 3.2 does
away with those. The plan as both
planners signed it is
`docs/evidence/golden-pelican-plans-2026-12-15/joint-plan.md`.

Words: a **street running across** runs east to west on the screen, a **street running up** north
to south. A **footprint** is the box on the ground a thing stands on (for a vehicle, round its
tires). She needs **28** px to pass (twice `Tuning.PLAYER_BODY_RADIUS`, 14).

## 1. In short

- **Streets running up are 7 tiles** (sidewalk 2, road 3, sidewalk 2), 80, 128 and 80 px; streets running across are 6, 72, 96 and 72 px. A block's tile is 32 px; a street's tiles share out their band's px. The map is 194 by 182 tiles, a junction box 7 by 6 tiles, 288 by 240 px.
- **One object owns the lattice's arithmetic** (`StreetLattice`), handed to the map and to every
  caller with no map. A reader says which direction it means.
  A lattice of 7 and 6 is a test fixture (`tests/lattices.gd`).
- **A vehicle's ground comes from its model**, in one generated table, and is worked out in the
  unshortened ground: the camera shows ground running away from it at 0.643 of its length, so the
  crowd's car stands on 88.5 by 30.1 heading across and on 46.7 by 56.9 heading up.
- **A parked vehicle's solid body is its footprint.** It stands in the middle of its sidewalk on both kinds of street from I; until I, on a street running across, 27 px are free behind it and the rest in front (section 2). One suite stands every sidewalk-blocking object on
  both kinds of street and fails a gap of 28.
- **The fairness numbers that move**: the horn is timed from the car's nose, 2.2 s on a road of 96 and 2.9 s on a road of 128 (the least fair are 2.09 and 2.78 s). The amber is 2.4 s. The watch is 581 px. No noise number moves.
- **The pull requests are B to K.** B to E change nothing she sees but D's turns, each drawn as the
  screen's image of a circle on the ground; F moves when a horn starts; G is the wider streets; H to
  K bring the vehicles to real size. Saved runs are dropped once, at G.

## 2. What the player decided, and how it is built

All in inbox #2336 and #2343 (filed in the playtest amber-lemur).

| The player | Built as |
|---|---|
| Real size beside people, 1.9 times | Every vehicle's model rendered at 1.9 |
| Only footprints count; a roof may be drawn over what lies behind | Solid body, strike box and place in a lane are the footprint |
| The road is two cars' footprints and the yellow line, no margin | 96 across and 128 up, the player's choice by eye (inbox #2425 in speckled-marmot): a car has 9.0 and 8.6 px free on each side of its half. The player said no margin is needed: "we don't need to add the margins" (inbox #2348 in woolly-elk) |
| The sidewalk a van blocks whole | Sidewalk 80 on a street running up, 72 on one running across. A parked vehicle stands in the middle of its sidewalk on both kinds of street from I (the row below) |
| "if it's blocking it should actually block" | Section 5: under 28 left on both sides, by footprint, held by a suite |
| "the van should be placed in the middle ... unless curbside van is large enough" | In the middle of the sidewalk on both kinds of street. The player's latest word, "center" (inbox #2497 in plush-beaver), answers a question about a street running across and replaces the placement further south built there (27 px behind it and the rest in front, the entry curly-marmot's plan, section 5, from "placed further south to not give the impression you could squeeze by", inbox #2428 in bouncy-llama): at real size the van fills the whole sidewalk, which is what that word asked for. That the later word replaces the earlier is the filer's reading of the two together. Built with I; until I the stance of curly-marmot's plan stands |
| "it needs to read as fully blocked" (inbox #2497 in plush-beaver) | I draws each parked vehicle so that its picture, not only its footprint, leaves no strip of ground beside or below it that looks like a way past, judged against "the mock up graphics we produced for the trucks on the sidewalk for the new city layout", which the player says read as fully blocked. Which files those are is the filer's reading: #2422's real-size vans (`j-wider-van.png`, `long-van.png`, whose right half has it) and the street pictures of #2231, for how blocked it reads and not for where the van stands on a street running across |
| "the car crash single pedestrian lane on each side is fine" | The crash keeps one lane a walker wide on each sidewalk |
| Placement and blocked paths stay; noise after the sizes | No placement rule changes: every row is offered and chooses the tiles it does today, and where a body stands on its tile changes across its sidewalk by the row above. A parked vehicle is offered no tile from whose middle it leaves under 28 px of the crossing street's sidewalk (4.2). No noise number moves; section 7 lists what the noise pass will touch |
| Nothing with vehicles is judged before the sizes are right | The order puts the sizes before every vehicle scene |

## 3. Decisions: the city and the traffic

### 3.1 The lattice

The lattice is one object in the game; the record golden-pelican-busy-rabbit says how it was built.

- **`StreetLattice`** (`src/city/street_lattice.gd`, data layer, numbers and arithmetic, names no map) is made from four counts in `Tuning` (`BLOCK_SIZE` 8, `SIDEWALK_WIDTH` 2, `ROAD_TILES_ACROSS` 2, `ROAD_TILES_UP` 2, and 3 and a block of 10 after pull request G) and four widths in px (the sidewalk and the road of each direction), and it makes the `TileGrid`. It hands out a **section** per direction (`StreetSection`): the street's width, its two sidewalk
  bands, its road band, the lanes, the curbs.
- It answers the period per axis (15 tiles across the map, 14 down it, after G), the map's size, a block's
  rect, a junction box's rect, and for a coordinate which street it is in and where across it.
- `CityMap` is built with one and answers `lattice()`. What has no map is handed it. The composition root makes the
  game's from `Tuning`; a test takes one from `tests/lattices.gd`, the game's or one with two widths.
- `tools/check_lattice_readers.py`, run by `tools/lint.sh`, fails a read of the four numbers outside the lattice's file.
- **Readers with no street** take one of three rules:
  - asked of a known street, it takes that street's width;
  - a fairness promise takes the street that binds: the wider for a lead or a look-ahead
    (`EventDef.ahead_of_player_lead()`, `LaneMover.lookahead()`, `PendingWarning`'s two reaches), the narrower for a
    bound a reach stays under (`EventDef.is_heard_at_the_far_column()`); a distance said in blocks and streets follows
    the lattice too (where a task is put from its mark, `MarkReach`; a leg of a walk-on; the trees' pits);
  - a number about how something feels is asked of the lattice and is listed for the noise pass
    (`SeenThings.ON_HER_STREET_PX` and `RouteLine.OFF_THE_LINE_PX` ask the lattice: from her sidewalk's middle to her street's far edge, 204 px on a street running across and 248 on one running up, and the widest street, 288 px).

### 3.2 An odd street: the route search and the generator

- **A route cell is one band of the lattice**: across a street running up the cells are 2, 3 and 2
  tiles wide, then four of 2 across the block. A box is three by three cells and no cell
  straddles sidewalk and road, which `RouteTree` rests on. `RouteCells` (model layer), one per map and handed out by
  `CityMap.route_cells()`, answers `cell_of(tile)` and `rect_of(cell)`.
- **An alley starts on the boundary of a route cell**, so that it is one cell wide, which is its
  reason (`CityGenerator._alley_rect()`). With cells counted in twos from the map's corner that was
  an even tile of the map (601 failures in the Opus probe); with cells that are the lattice's bands
  it is an even offset from its block's edge, which every alley of 40 seeds has on both lattices. And **a monument's footing stands within half a tile of its square's middle**
  (16), since a square of two blocks and a street running up is 23 tiles wide.

### 3.3 Junctions, signals, the amber

- A box is 288 by 240 px. Crosswalks over a street running up are 3 tiles long. The main road runs
  up the screen, so its road is 128 and crossing it takes 1.39 s.
- The lights' cycle is built along 560 px of the main road and is 21.3 s. The side street's green (5.0 s) covers the 128 with the doubled margin (2.78 s).
- **The amber is 2.4 s.** What keeps cars apart in a box is the box rule
  (`Crowd._give_way_at_junctions()` holds a car while the crossing arm is in the box, under a light
  too). What the amber owes her is stated in `tests/test_tuning_fairness.gd`, from
  `CarStrategy.braking_distance()`, the box's size along the main road and the footprint's
  half-length: the lethal front half of a main road car that commits as the amber begins is out of
  the box before the side street's green. The relation gives 2.27 s at 240 px. **A side street's car
  crosses the 288 px and by the same sum asks 2.6 s, so 2.8.** It gives way to her at its own
  crosswalk past the box; G judges the car too close to stop when she steps out
  (`tools/decisions.sh bouncy-tapir`).

### 3.4 Lanes and turns

- **A lane is a record the lattice hands out**: its line (px from the street's edge), its width, its
  band, road or sidewalk, and for a sidewalk lane whether it is the inner one. On a street running up the car lanes are 64 wide with lines 32 and 96 from the west curb; on one running across 48 wide with lines 24 and 72. The sidewalk lanes spread by
  inner and outer, not by an offset being odd. `StreetTrees` asks for the two inner sidewalk tiles.
- **Which lane a standing body shuts**: a body shuts a lane when it covers the lane's line, or when
  its own middle stands in the lane's band. That is today's rule with "tile" read as "lane": on a
  street running across the points are the same, and on both a body may overlap the next lane's
  cars by up to half a car's width without shutting it. The record a placed body writes for the
  cars is taken at those points, so a car's question stays a lookup on its own lane's tile. A
  middle tile shared by both lanes was weighed and dropped: it shuts both directions for a fire
  truck, an army truck or an unmarked van stopped in its lane, where today each shuts one
  (`docs/evidence/golden-pelican-plans-2026-12-15/probes-opus/lane_rules_d1.out.txt`).
- **A turn is built, advanced and checked in the unshortened ground**, where it is a circle and the
  screen shows its image. There a lane's line is 24.9 from its curb on a street running across,
  and on one running up 16 until pull request G and 32 from G, so the tightest arc tangent to both lanes is a circle of 16 until G and of 32 from G, and what is left over is driven straight.
  **`CAR_TURN_RADIUS_MIN` is the lattice's answer, not a constant**: the nearer of the two lane lines to its curb in the unshortened ground, 16 until G and 32 from G, so D changes no number and
  G moves it with the street. `tests/test_turns.gd` checks its relations at the lattice's answer on
  both lattices: turn speed squared over the radius under `CAR_BRAKE` 320 (60² / 16 = 225 until G, 60² / 32 = 112.5 from G), and the radius over the car's half width (16 over today's 14; 32 over the real-size car's 23.35 from H, which comes after G). The screen velocity is the image of the real
  one, so position and heading stay continuous into the lane the car joins.

### 3.5 The crowd's cars

| | Today | Real size, heading across | heading up |
|---|---|---|---|
| Stands on (long by wide, as seen) | 52 by 28 | 88.5 by 30.1 | 56.9 by 46.7 |
| Spare in its lane, each side | 2 | 9.0 | 8.6 |
| Least gap in a queue (a length and a nose of 14) | 66 | 102.5 | 70.9 |
| Middle to the stop line (half a length and 8) | 34 | 52.3 | 36.5 |

- The strike box and the caret read the front half of the footprint, exact at every heading through
  the same mapping; the rear half stays safe. The horn's box is twice the strike's half-width to
  either side, as today.
- The gap, the stop line, the room beyond a box (`Crowd._can_clear_the_box()`) and `FIGURE_WIDEST`
  (how much of an event car counts across a lane) read the footprint.
- A crowd car already strikes only a body on the road (`Crowd._meet_the_player()`); nothing is added.
- **Nothing pops in**: a vehicle is out of sight at `Tuning.OUT_OF_SIGHT` (420, 10 px past the far
  corner with the camera's look-ahead) plus its drawn half-length on its heading. That holds for
  the crowd's cars, the event vehicles and where a warned thing is created.
- **The car count is not changed.** A lane holds fewer real-size cars: 5.9 for a block and its street on a street running across and 7.9 on one running up, of cars of 3.5 m, the length the player kept (inbox #2442 in plush-yak). The pull request measures the mean speed, the stopped share,
  the gaps to cross in and the nearest pair in a lane, on main and on the branch.

### 3.6 The horn

- **Timed from the nose**: her distance ahead less the footprint's half-length on the car's heading,
  in the crowd's cars and the event cars alike. Timed from the middle, 1.6 s would leave 1.26 s at
  real size against the 1.39 s a road of 64 asks.
- **2.2 s on a road of 96, 2.9 s on a road of 128** (the least fair are 2.09 and 2.78 s).
  `Tuning.car_horn_time()` gives it from the road's width.
- **Whose road**: the time is asked for the road she stands on, the wider of the two in a junction
  box. It is the contract's wording, it is read once from her tile, and it covers both a car
  turning into a wide road and one driving straight across it.
- The watch is worked out from the map's widest road, 563 px on the player's streets and 581 with step H's longer cars: the fastest
  car's travel over the longer horn plus the longest half-length. The fairness suite checks the warning she gets, not the constant.
- The police car, the fire truck and the unmarked van take the same times (`VehicleSpec`).

## 4. Decisions: the vehicles

### 4.1 Every vehicle

Long by wide in the unshortened ground at 1.9; "as seen" is x by y on the screen.

| Vehicle (row) | In the game on main | Long by wide | As seen, heading across | heading up |
|---|---|---|---|---|
| Crowd car, taxi | model (taxi on its branch) | 88.5 by 46.7 | 88.5 by 30.1 | 46.7 by 56.9 |
| Police car (`police_patrol`) | model (`ModelledVehicle`, #2267) | 82.8 by 46.7 | 82.8 by 30.1 | 46.7 by 53.2 |
| Delivery van and truck (`delivery_van`) | drawing; model as evidence | 85.9 by 50.2 | 85.9 by 32.3 | 50.2 by 55.2 |
| Ice cream truck (`ice_cream_van`) | drawing; model #2318 | 85.1 by 49.4 | 85.1 by 31.8 | 49.4 by 54.7 |
| Repair van (`repair_van`) | drawing; model #2316 | 70.9 by 42.0 the van alone (89.3 by 50.2 with the cones and barrier of its work site) | 70.9 by 27.0 (89.3 by 32.3) | 42.0 by 45.6 (50.2 by 57.4) |
| Fire truck (`fire_truck`) | drawing; model as evidence | 111.3 by 53.2 | 111.3 by 34.2 | 53.2 by 71.6 |
| Unmarked van (`abduction`) | drawing; model as evidence | 87.4 by 49.4 | 87.4 by 31.8 | 49.4 by 56.2 |
| Army truck (`military_convoy`) | drawing; model #2326 | 106.4 by 49.4 | 106.4 by 31.8 | 49.4 by 68.4 |
| Riot van (`night_raid`) | drawing; model on its branch | measured at its install | | |
| Moving van (`moving_van`) | drawing; model #2327 | measured at its install | | |
| Truck backing in (`reversing_lorry`) | drawing; model #2546 | 176 by 56 | 176 by 36 | 56 by 113.1 |
| Crashed cars, wrecks | drawings; models #2319, #2342 | a car's | | |

- **The measure of a footprint** is the tire box and whatever rests on the ground (a moving van's
  ramp), not what hangs over it (mirrors, running boards, open doors): the measure the delivery
  truck's 50.2 is on. The backing truck's 56 is its box, under which its tires stand (61.6
  over its mirrors). The riot van's and the moving van's files give only sizes with mirrors, boards
  and open doors (50 by 31, 54.5 by 33.9), so their footprints are measured at their installs.
- **One generated table**: the install of a model writes its length and width into the table the
  game reads (`VehicleFootprint.of(look)`), so no row writes a vehicle's size by hand. A vehicle
  still drawn has its two numbers beside its drawing until its model is installed, and its drawing
  is shown at 1.9 from the pull request that gives it its real-size body.
- **Wider than its lane while driving**: the fire truck by 2.2 across and 5.2 up, the unmarked van
  and the army truck by 1.4 up. Each reaches over the line and the curb by that much, which the
  reading recorded with the player's rule allows. Each strikes only on the road.
- The entry velvet-magpie's comparison of outline against shape goes on for what is not a vehicle.

### 4.2 A parked vehicle's body and its field

- **The solid body is `GroundShape.rect()` of the footprint** on the heading the entry gentle-plover
  gives a parked vehicle (along its street).
- **The field keeps its shape (a point) and its radii.** A field is priced from a rectangle's edge
  (`GroundShape.distance_to_spine()` is zero inside one), so a body that simply became a rectangle
  would carry its field further by its own half extents. Only what is solid changes; the crash
  already has the two apart (`BodySpec.declared_pieces()`).
- **The field's point is the vehicle's own middle where it stands.** A van that moves across its sidewalk to where its stance puts it (the entry curly-marmot's plan, section 5) carries its field with it. That move is the whole of its noise change. The one exception is the truck backing in, whose footprint reaches into the building's
  front: its field stays where it is today, on the sidewalk 48 from the curb.
- **`EventDef.validate()`** asks, for a footprint body under a lethal core, her nearest approach
  (the body's smallest half-extent plus her 14) and not the half diagonal. Every other row keeps
  `solid_reach()`. The one such row is the truck backing in (core 46): 18 + 14 = 32 on a street
  running up, the only kind it stands on, under 46, so touching it still ends the day. The riot van
  has no lethal core.
- **The dawn's readers** (`OneSidewalkOpenRule`, `RouteGroundRule`, `MainRoadOpenRule`,
  `RuledRoadblockGround`, `SealPlanner`, `EventScheduler.blocked_by()`, the café branch's
  `SharedGroundRule`) ask the plan how far its body is from a point. The plan answers from the
  rectangle where it stands for a footprint body and from today's disc for every other shape, so
  nothing that keeps its size is read differently.
- **The role** (`EventScheduler.role_for()`, decided before any tile) is worked out from the row for
  both directions by the function that places the body, and `validate()` refuses a row whose two
  answers differ.
- **A junction's corner stays open by formula.** A parked vehicle is offered no tile from whose middle it leaves under 28 px of the crossing street's sidewalk (the entry curly-marmot's plan, section 5, has the formula). On the tile beside a junction that is a vehicle over 136 px long on a street running across and over 187 on one running up: of today's table the delivery van of 140 px alone, on a street running across. The repair van with its work site, 196 px together, is offered no tile beside a junction at either end of a block, on both kinds of street (#2316). Every other row is offered and chooses the tiles it does today, which holds the player's word that placement and blocked paths stay the same (inbox #2336 in amber-lemur); these tiles are the one change, the plan's pick, open to the player's overturn.
  - **The two other answers, measured** (`docs/evidence/golden-pelican-plans-2026-12-15/probes-review/corner_shift.out.txt`, over six seeds and fourteen days of today's choices, main at ed56fc68d): 93 of 4,796 parked vehicles stand on a tile beside a box. Moving the body along its sidewalk out of the box, on today's tile, would stand 8 of the 93 where a rule that keeps her ground refuses them (6 footprints meet another body: moving vans, scaffolding, roadworks, market stalls; 2 fields come within a checkpoint door's gap), so the dawn would place those 8 elsewhere after the body was accepted; the city's rule is to check before accepting.
- "Solid at the width it is drawn" in **events** and in `docs/EVENTS.md` is rewritten for a vehicle
  (solid on its footprint) in the pull request that changes the bodies.

## 5. What blocks a sidewalk

### 5.1 The rule

1. **A parked vehicle** stands in the middle of its sidewalk on both kinds of street from I (section 2, inbox #2497 in plush-beaver); until I, on a street running across, 27 px are free behind it, up the screen, and the rest in front (the entry curly-marmot's plan, section 5, has the table and the exceptions).
2. **Every other body the rules call sidewalk-blocking** stands where it does today and is refused
   on load if it leaves 28 or more on either side on either kind of street.
3. **A row that leaves a lane on purpose** says so, and its lane is at least 28.

Where a body stands across a sidewalk and what it leaves is one function of the row, the lattice
and the street's direction. `BodyStance`, the role and `validate()` all call it.

### 5.2 Every object: gap toward the curb / toward the house

"Today" is `docs/evidence/golden-pelican-plans-2026-12-15/probes-fable/bodies_today.out.txt` (each row stood through `BodyStance`); a negative gap
reaches over the curb or into the house.

| Object (row) | Today | After, street across | After, street up |
|---|---|---|---|
| Delivery van and truck | disc 44 at the curb: -6 / 26 | the stance of the entry curly-marmot's plan, section 5 | the stance of that section |
| Ice cream truck | disc 48: -8 / 24 | that stance | that stance |
| Repair van with its hole | disc 48: -8 / 24 | that stance; its work site stands behind the van along the sidewalk, as wide as the van, so nothing is left beside it | that stance, the same site; in front of the van's nose where it faces down the screen |
| Riot van | disc 88: -12 / -12 | by its measure (5.3) | by its measure (5.3) |
| Moving van | band 48: -8 / 24 | by its measure (5.3) | by its measure (5.3) |
| Truck backing in (on the pick of section 11) | disc 56 at the house: 20 / -12 | it stands on no such street | its back in the wall, at most 27 px free at its nose and 3 px of its body in the wall; from I, at real size, its nose is at the curb |
| A soft seal's pair of vans | two delivery vans | as the delivery van | as the delivery van |
| Skip | disc 44 at the curb: -6 / 26 | the vehicles' stance | the vehicles' stance |
| Scaffolding, roadworks, checkpoint hut and post, impact crater | 64 across: 0 / 0 | unchanged | unchanged |
| Market stall | 56: 4 / 4 | unchanged | unchanged |
| Café tables | 48: 8 / 8 | unchanged | unchanged |
| A hard seal's wreck on a sidewalk (`burnt_out_car`, which lies across its street) | 48: 8 / 8 | a car's footprint, placed by band (section 6), centered; the wrecks stand edge to edge across the street, 5 on 240 px and 6 on 288 and leave nothing free (4 today) | the same; where lying across would be longer than the sidewalk it lies along its street |
 | 60: 2 / 2 | unchanged | unchanged |
| A man with a leaf blower, each solid person | 22: 21 / 21 | unchanged | unchanged |
| Steam vent, crater in a lane | 32: 16 / 16 | unchanged | unchanged |
| A closure's barrier, a hard seal, a closing roadblock | the whole street | 240 | 288 |
| The crash | two discs of 28 on the road | section 6 | |
| Leaves a lane on purpose: food cart | disc 28 at the curb: 2 / 34 | unchanged | unchanged |
| Leaves a lane on purpose: poster crew | 22 at the wall: 37 / 5 | unchanged | unchanged |

**The repair van's work site stands wholly on the sidewalk.** Of the plan Q pictures, where the
open manhole, its cones and its barrier stand partly over the curb and the road, the player said:
"why is the manhole one partially on the kerb/street? just place it further in" (inbox #2348 in woolly-elk). In I the site is moved in toward the house on both kinds of street, behind the van along the sidewalk and as wide as the van, so that nothing is left beside it and no part of it lies on the curb or the road. A van that faces down the screen has it in front of its nose instead, since it would hide the whole site behind it (the assistant's pick, open to the player's overturn). Van and site are 196 px long either way, their common middle on the middle of the tile, so the pair is offered no tile beside a junction at either end of a block, on both kinds of street: from there it leaves 25 px of the crossing street's sidewalk on a street running up and none on one running across, and from the next tile 57 and 30. The van shuts the sidewalk with its stance, so the 28 rule holds as the table gives it. #2316's
render of the site is made to that stance.

### 5.3 The two vehicles the rule decides at their install

The riot van's and the moving van's footprints are measured when their models are installed. Each then takes the stance of the entry curly-marmot's plan, section 5; `EventDef.validate()` refuses a row whose body leaves 28 or more beside it, and the suite prints which rows stand where.

### 5.4 The suite

`tests/test_sidewalk_is_shut.gd`, on a `CityMap` built from the fixture of the player's widths (`Lattices.the_players_streets()`), a street of each direction with real sidewalk tiles:

- **which objects**: every row the scheduler makes a wall by where it stands, every body a seal or a
  door stands on a sidewalk, the city's own barriers. Asked of the rules, not listed in the test;
- **by the bodies**: the widest free strip between curb and house is under 28;
- **by walking**: she is walked at the body along every line across the sidewalk and does not come
  out the other side;
- **the dawn agrees**: the dawn's reading of the band is "shut" exactly when the footprint leaves
  under 28 on both sides;
- **the other way round**: the food cart and the poster crew leave 28 or more, and the crash leaves
  each sidewalk one lane.

## 6. What sits in or across a street

- **A body that spans its street takes its length from the street**: the roadblock 168 or 208, what closes a street 240 or 288, the boom 96 or 128 (its body, not only its picture). A region wall's body on the road spans its road.
- **What stands across a street is placed by band**: one body on each sidewalk's middle and one on
  the road's middle, asked of the section. On 224 an even spread lays four bodies and puts a
  checkpoint hut on the road (`docs/evidence/golden-pelican-plans-2026-12-15/probes-fable/across_224.out.txt`). The wall's guards are dropped for
  the body that is the road's, not when the count is three.
- **The crash** is solid where its two cars are, and its field stands in the gaps. Its two bodies
  become two cars' footprints from #2342's renders, one per direction of street. A check holds: no
  strip of 28 across the road, and on each sidewalk one lane, at least 28 and under 56.
- **Pictures**: spreads drawn in segments need nothing. Scenes one picture wide (`fallen_tree`,
  `burst_water_main`, `collapsed_frontage`) and the closures' pictures under `art/closures/` are
  fitted to 240 and 288 at the flip and redrawn when next touched. New: a road tile with the yellow line
  down its middle, three-tile crossings, the bridge and the tunnel at a road of 96. A precinct's
  bollards are counted from the band (seven on 96).

## 7. Saves, tests, balance, noise

- **Saves**: `GameSave.FORMAT_VERSION` goes from 3 to 4 once, at G; a saved run is dropped, with no migration,
  as the player confirms ("so old saves break once -- that is fine -- no need to keep outdated playthroughs around",
  inbox #2496 in mossy-lark), and "we don't have a release planned anyway for now -- I'm testing via rc" (inbox
  #2496 in mossy-lark). They ask "have the save files / objects versioned so you can just drop outdated ones"
  (inbox #2496 in mossy-lark), which the game already does: a save of another version is dropped for a fresh title
  screen, never converted (`src/autoload/game_save.gd`).
- **The 26 scene recipes** are tiles and pixels of seeded cities. At G a script under `tools/`
  converts every authored tile and pixel from one lattice to the other (a block or a street and an
  offset in it; a road position lane line to lane line), then `tools/scene-draft.sh` redrafts the
  drafted fields.
- **Tests that pin today's widths** ask the lattice. At G a test that names a tile of a
  seeded city is re-pinned from the city. None asserts what a setting is.
- **Numbers that move**, each with `docs/COSTS.md` regenerated in its commit: the horn by road
  width and its watch (F), a car's body numbers (H), the vehicles' bodies (I, J, K).
- **What a day places** is measured on main and on the branch at G and at I
  (`tests/probes/placement_cells.gd`, `placement_rows.gd`). No cell of the declared table is changed.
- **Noise: nothing moves.** For the player's pass afterwards:
    - the far lane's line is 136 px from the middle of her sidewalk on a street running up and 108 on one running across (80 today), both outside a car's field of 104 (`CAR_OUTER_RADIUS`), so the main road is quieter on its sidewalks;
  - a car's inner radius (38) lies inside its own body heading across (44.3 to its nose);
  - fewer cars fit a lane; the horn is 0.6 s longer on the wide roads and starts from the nose;
    - a parked van's field moves with it across its sidewalk (4.2);
  - the café's field stops short of the far half of a wide road; a wide street has one more road
    tile of the road's decay; the third of the rules for readers with no street (3.1).
- **The noise floor is measured before the flip.** Once the lanes are the lattice's (D), the floor
  checks of `tests/crowd_rig.gd` and the traffic's measurements run on the 7-and-6 fixture. If a
  relation fails there, or the stopped share rises at H, the measurement goes to the player and
  that pull request waits. The plan picks no number.

## 8. The order of pull requests

D and E are each tested on the 7-and-6 fixture as well as on the game's lattice. What failed on a wider street while the lattice was built is section 14, with the step that takes each.
**Before the streets get two widths, every pick of a street's direction under `src/` is tried the wrong way round**, in a pull
request of its own that changes tests only: a script swaps the direction at one pick at a time, and a pick
no test notices gets a check or goes to the step that rebuilds it (the rethink on #2377). The letters are the signed plan's, whose
A was the lattice as one object (section 3.1) and whose B and C the generator and the route search's cells (section 3.2).

| | Mechanism | She sees after it | Stays at today's size | Meets |
|---|---|---|---|---|
| D | **Lanes and turns of any width.** Lane records, the cars' record of standing bodies (held by the three bodies of `docs/evidence/golden-pelican-plans-2026-12-15/probes-opus/lane_rules_d1.py` stood on the fixture), inner and outer sidewalk lanes, the turn in the unshortened ground with its least radius the lattice's (16 until G) | the turns at junctions only: each is the screen's image of a circle on the ground, an arc a little flatter up the screen than today's, from the same lane to the same lane | everything | parked-along (`CrowdLanes.way_beside()` names a lane by its place in `StreetSection.road_lanes()`) |
| E | **What spans a street is placed by band and takes its street's width.** The door, the wall, roadblocks, seals, a closure's barrier, the boom | nothing | everything | none |
| G | **The streets and blocks take their sizes**, once: `ROAD_TILES_UP` 3, the block 10, the four widths 80, 128, 72 and 96 (the horn, its watch and the amber follow from them by themselves), the calm multiplier 16 and the beats of 10. Pictures one street wide fitted to 240 and 288; recipes converted; save 4; the docs' numbers; placements and the junction boxes measured. Fits the crash's two cars to the road of 128 px too (`_car_accident_parts()`, read off a picture of a 192 px street). Waits for nothing: C and U of the entry curly-marmot's plan are built and its picture A is shown. **What stays for it from the running of the days on the player's widths** (`tools/decisions.sh grassy-penguin`): the boom's drawn arm of 91 px on a road of 96 (`test_checkpoints`), `police_car`'s curb step against the car's strike of 14 px (`test_police_car`) and day 7's stretch recipe (`test_crowd_field`) | the player's streets, longer blocks, a larger map; a 2.9 s horn on the roads running up; today's ground pictures and small vehicles on them | every vehicle: for this one pull request small cars drive on wide roads | everything with a scene recipe or a pinned tile |
| H | **The crowd's cars at real size.** The footprint table; strike, caret, gap, stop line, box room, pop-in margin from it; the traffic measured | real-size cars and taxis on both kinds of street | every event vehicle | taxis (in first) |
| I | **A parked vehicle is its footprint.** Its place rule is in the game (`tools/decisions.sh merry-sparrow`). I brings the footprints, the field kept, the dawn reading them, the role, the repair van's work site on the sidewalk, `validate()`'s nearest approach, the suite, the sentence in **events**, each parked vehicle at real size | vans a person fits into, each parked vehicle in the middle of its sidewalk on both kinds of street, and no sidewalk that looks open and is shut: each parked vehicle's picture reads as fully blocking, judged against the mock-ups, which the filer reads as #2422's and #2231's (section 2); every check and sentence that states the 27 px place moves to the middle with it, sandy-penguin's plan's "where it stands" included | the vehicles that drive; the crash | parked-along (builds on its heading); café tables (`SharedGroundRule`); #2316, #2318, #2327, #2328 and the riot van, each installed here or after: #2316 and #2318 as they are, since they are made at the scale of the people, and the others as they are remade at that scale |
| J | **The event vehicles that drive, at real size.** Police car from its installed model, fire truck, unmarked van, army truck: footprint, strike and horn | them at real size beside the traffic | the crash | men out of vehicles #2341, rebased and judged after it |
| K | **The crash and the wrecks at real size**, on both street widths | the whole game at one size | nothing | crash #2342, judged after it |

After K: the noise pass (the player's), the camera (the entry leafy-moose, the camera moves
smartly), and velvet-magpie's comparison for what is not a vehicle.

**The running branches, each once:**

| Branch | Where it meets the plan |
|---|---|
| What gentle-plover parks along the street | D changes how `way_beside()` names a lane; I replaces "the body stays its own shape" with the footprint |
| feature-taxis-in-the-traffic | in before H, which renders its model at 1.9 |
| The ground under a café's tables (gentle-squirrel) | in I its `SharedGroundRule` asks the plan like the other readers |
| #2341 men out of vehicles | parked until J; merged with main after the lattice and T3 (the noise); its doors read the van's footprint; judged after J |
| #2342 crash (art-crash-with-people-arguing) | rendered for 240 and 288; installed by K |
| #2316 repair van, #2318 ice cream truck, #2327 moving vans, #2546 backing truck, the riot van's branch | models and records, no code; each installed with or after I: #2316, #2318 and #2546 as they are, since they are made at the scale of the people (138 by 53.4 px on the ground with a work site of 58 at its end, 145 by 53.6 and 176 by 56), and the others as they are remade at that scale. #2316 has its render with the hole behind, and in front of the nose heading down the screen |
| art-real-size-moving-vehicles, art-real-size-standing-scenes | the clips of every object at its new size, the player's later word; evidence only |
| #2338, #2339 (the size studies) | merged as records; this plan's numbers are theirs |
| #2267 police car | merged; J renders it at 1.9 through `ModelledVehicle` |

## 9. The checks that hold every guarantee

### City

| Guarantee (**city**) | What could break it | What holds it |
|---|---|---|
| The lattice is fixed; no purpose change moves a walkable tile | nothing: blocks do not move | `tests/test_blocks.gd` on the new map |
| Two calm areas reachable, checked before each closure | a seal or a closure short of a wider street | `tests/routes_closures_rig.gd`'s three suites; E's check that a seal across 240 or 288 leaves no strip of 28 |
| Closures only through `ClosurePlanner` | none added | `tools/check_closure_writers.py` |
| Route searches take `blocked_segments()`; counting routes is a max flow | none: the junction graph is the same | `tests/test_routes_lattice.gd` |
| The cells are the tile graph contracted | the 3-tile cell | `tests/test_reachability_grid.gd` and `tests/test_route_tree.gd` on both lattices (C) |
| A day's narrow target stays reachable | bodies that grew; the door on 240 and 288 | `tests/test_resistance_reach_narrow.gd`, `tests/test_regions.gd`, `tests/test_checkpoints.gd` |
| One main road, two precincts, every reader agreeing | a precinct running up has seven lanes | the lattice hands out the lanes to `GroundTiles`, `CrowdLanes`, `City.decay_multiplier()`, `TrafficSignals.has_lights()` |
| No building one tile high; everything reachable from home | alleys and footings on an odd street | `tests/test_generator.gd` over its seeds on the fixture (B) and the new map (G); `tests/probes/no_one_tile_buildings.gd`'s fingerprints the same before and after A |

### Crowd and traffic

| Guarantee (**crowd-traffic**) | What could break it | What holds it |
|---|---|---|
| The horn is long enough to walk the road | a road of 128; a longer car | F: `tests/test_tuning_fairness.gd`, the warning from the nose, for both roads |
| The crowd watches far enough to sound it | 2.9 s of the fastest car and a half-length | the same suite, 581 |
| On the main road the side street's green is the contract | the main road is 128 | 5.0 s against 2.78 s; the amber's front-half relation |
| Lethal only in front, while it drives | the box changes with heading | `tests/test_car_front.gd` on the mapped box |
| Separation is positional; nothing enters a box it cannot leave | a longer car, a wider box | the gap and the box room read the footprint and the box's size; `tests/test_crowd_streets.gd`; the overlapping pairs the record round-plover measures, taken again at G and H |
| A turn lands on a lane and keeps to the road | lanes of two widths | `tests/test_turns.gd` in the unshortened ground, on both lattices |
| Nothing appears in her view | longer vehicles | `tests/test_no_pop_in.gd` in H, I, J and K |
| A lane has a capacity | fewer cars fit | H's measurements, on main and the branch |

### Events

| Guarantee (**events**) | What holds it |
|---|---|
| The telegraph contract | `EventDef.validate()` on load; no field moves |
| A lethal radius its own body covers never fires | `validate()`, by nearest approach for a footprint body |
| Solid at what it stands on | `tests/test_events_solid.gd`; `tests/test_sidewalk_is_shut.gd` |
| Nothing else inside a lethal field; the room round a placed plan | both read a row's reach, which grows for vehicles: placements measured at I |
| What blocks stays what blocks | the dawn-agrees check of 5.4; non-vehicle shapes keep their disc |

## 10. What this plan needs from the camera's design

A street running across is 240 of the screen's 360 px up it, and a street running up is 288 of its 640 across. From the middle of her sidewalk the outer 24 px of the far sidewalk of a street running across are off the screen. One fact handed over: I measures how far the tallest parked vehicle's roof reaches up the screen from the far sidewalk of a street running across.

## 11. For the player

One question went to the player and is answered: the truck that backs into a building stands
across, so their rule that parked vehicles stand along their street (inbox #2332 in pebbly-otter) does
not cover it (inbox #2395 in jolly-otter). It was the reading the entry gentle-plover told them and built.
Option 1 carries today's stance over to real size (nose at the curb, the rest inside the
building's front, as today's picture already stands it); it was asked because at real size that
stance costs more than it does today, as its Context says. The horn on the wide roads and the drawings at 1.9 go on
the pick and are told below, and so does a parked vehicle beside a junction, which keeps today's
placement (4.2).

### backing-truck-across

- **Question:** how does the truck that backs into a building stand at real size? (built on my pick)
- **Context:**
  - **The truck** stands across the sidewalk with its back to a house wall and ends the day of
    anybody who touches it.
  - **Your rule** that parked vehicles stand along their street (inbox #2332 in pebbly-otter) was
    read as not covering it (the entry gentle-plover, built).
  - **Your word on this truck**: "the backing out lorry does not connect to the building making it
    hard to visually read", finding 15 of the playtest (PLAYTEST-07), which is why it stands with
    its back in the wall.
  - **Where it stands:** only on streets running up the screen, today as at real size, since it asks
    for a house wall to its east or west.
    - The question was asked for a truck of 110 px, and its numbers below are that truck's. The one modelled since (pull request #2546) is 176 by 56 px: with its nose at the curb 96 px of it are behind the wall's line, and she is stopped 14 px before she touches it, where option 1 says 16.
    - **At real size** it is 110 px long, 47 more than a sidewalk of 64 and 30 more than one of 80. On the player's sidewalks it keeps its back in the wall with at most 27 px free at its nose, and from I its nose is at the curb (the entry curly-marmot's plan, section 5).
  - **Option 1, nose at the curb, the rest inside the building's front.** Today's
    stance at real size: it stands where it does today, shuts its sidewalk and touches no lane.
    - 47 px of it are inside a wall that has no gate drawn (today about 12
      are), which bears on how it reads against the building (PLAYTEST-07, finding 15).
    - Touching it ends the day earlier: she is stopped 16 px before she touches it, against
      4 px today, since its deadly core
      keeps its place and size while the truck's side moves.
  - **Option 2, across the sidewalk, only on streets running across the screen.** There it shows 71 px
    and 7 of them are inside the building's front. It keeps none of the places it has today, since none
    is on such a street, so it would need new ones, which changes where a thing is placed.
  - **Option 3, tail at the wall, nose in the road.** It stands over the
    near lane, and that lane has no cars from one junction to the next.
  - **Option 4, along the street like every other parked vehicle.** No lane and no wall is touched;
    it is no longer a truck backing in, and no longer meets the building at all (PLAYTEST-07, finding 15).
  - **What it costs to change later:** where one row may stand, and one render.
  - **My pick:** option 1, both planners'. It is today's stance carried over, which gentle-plover
    left as it is until you say, and it keeps your words that placement and what is blocked stay the same
    (inbox #2336 in amber-lemur); what it changes is the picture and how early touching it ends
    the day, which you judge in play.
  - **You:** "obviously the truck that goes into the building is perpendicular to the street"
    (inbox #2395 in jolly-otter).
  - **Me:** it stands across the sidewalk, so option 4 is out; option 1, the pick, is built.

**Told, not asked:**

- saved runs are dropped when the streets change (G);
- for one pull request small cars drive on the wide roads (G);
- every horn starts from the car's nose (F), and is 2.2 s on a road of 96 and 2.9 s on one of 128 because the contract asks it (G);
- a vehicle whose model is not installed yet is shown as its drawing at 1.9, with a thicker line,
  until the model replaces it;
- the long delivery van is never parked on the first tile after a junction on a street running across, so that every corner stays open (S, 4.2);
- a hard seal's wreck on a street running up lies along its street, since across it it is longer
  than the sidewalk (K, 5.2);
- a van that stands in the middle of its sidewalk makes its noise from there (S);
- the truck backing in ends the day 14 px before she touches its side, where today it is 4, since
  its deadly core keeps its place and
  its size while the truck's side changes (I);
- the main road is quieter on its sidewalks until the noise pass.

## 12. Still disagreed

Nothing. The six points open after round 1 were settled in round 2 (`docs/evidence/golden-pelican-plans-2026-12-15/discussion/r2-opus.md`):

- which lane a standing body shuts: the lane whose line it covers or whose band its middle stands
  in (3.4);
- whose road the horn's time is for: the road she stands on (3.6);
- the truck backing in: option 1, across the sidewalk as the player says (section 11);
- a parked vehicle's field: it keeps its point shape and radii and sits at the vehicle's middle
  (4.2);
- the widths of the three vehicles with no study measure: by the tire box, the backing truck 49.4,
  the other two at their installs (4.1);
- the questions for the player: one, answered.

## 13. Not measured

- The riot van's and the moving van's footprints (at their installs); the backing truck's width is
  its README's figure for its box, not a measure of its tires.
- What a day places with the larger reaches (G and I).
- The traffic's stopped share at real size, and the noise floor on streets of 7 (after D, and H).
- Whether a seed's lots are the same after the flip (`tests/probes/no_one_tile_buildings.gd`).
- Whether a route's tree leans toward the wider edges on a road of three: the growth draws its next step among the pairs of
  touching tiles, so a step over an edge of three tiles is drawn 3 to 2 against one of two. The road between two junctions is out of the growth's
  graph, so that is left up and down the middle of a junction's box and on paved precincts, and by arithmetic it moves the
  chance of leaving a box by a given arm by half a point in a hundred. G counts it before the streets change.
- **The largest risk** is D: the crowd's code names a lane by a tile offset throughout `LaneMover`
  and `CarStrategy`. It is briefed with `references/lanes-and-junctions.md` and
  `references/turns.md` read whole, and reviewed against the count of overlapping cars the record
  round-plover measures.

## 14. What a run on the wider street showed

Measured while the lattice was built (the pull request #2377). The rows of `test_tutorial_route`, `test_seals`, `test_events_scheduler` and `test_events_placement` are from a run on the route search's cells as bands (#2386), where `test_route_tree` passes. The streets running up were set to a road of three tiles (`Tuning.ROAD_TILES_UP` 3, not committed) and 170 suites were run on it, one at a time, 75 minutes in all: every suite that makes or lays a city, in the order of what #2377 touched, until the time was up. 120 passed. Those that fail are below, each with what its failing lines say and the step of the plan that takes it. None of them is one street's number taken for the other's, as far as the lines traced say.

| Suite | Why it fails on three tiles | Step |
|---|---|---|
| `test_tutorial_route` | a tile written for a street of six: on seven it is the road and not the park-side sidewalk | G |
| `test_seals` | the one-tree street's tree is at a written tile | G |
| `test_way_on` | box edges written for a street of six | G |
| `test_crowd_bodies` | the crash's two cars cover two of the road's three tiles | G |
| `test_regions` | the bodies across a street come out at four on 224 px, where the wall and the door count three, so the road's and the sidewalks' are mixed up | E |
| `test_checkpoints` | the boom's arm is 90 px and the road 96; six cases lay a door by hand at the tiles and the hut offsets of a street of six | G |
| `test_events_catalogue` | one roadblock reach, from the widest street, also on the street of six: it leaves 48 of the far sidewalk's 64 px, and its picture is wider than its tile clears | E |
| `test_street_lattice`, `test_ruled_roadblock_ground` | hold the game's own numbers of today, written out (a street of 6, a period of 14, a map of 160 tiles, a roadblock's 64 px) | G |
| `test_main`, `test_crowd_field`, `test_walk_field`, `test_crowd_coverage`, `test_city_map`, `test_recipe_city_builder`, `test_recipe_city_context`, `test_recipe_city_drawing`, `test_resistance_recipe_task`, `test_scene_recipe_draft`, `test_scene_recipe_install`, `test_scene_recipe_runtime` | a checked-in scene recipe names tiles of a city 160 tiles wide, and is refused | G |
| `test_calm_areas`, `test_event_director`, `test_far_sidewalk`, `test_her_place`, `test_hint_watchers`, `test_one_sidewalk_open_rule`, `test_pursuer_on_foot`, `test_route_line_ground`, `test_route_rules`, `test_ruled_location_ground`, `test_seen_things`, `test_street_invalidation`, `test_way_back` | a tile, column or distance written for a street of six: she, a body or a lane stands in a junction box, or short of the far sidewalk | G |
| `test_resistance_reach_narrow` | its two alleys are picked to lie far from every mast, and on the wider map a mast falls 389 px from one | G |
| `test_city_buildings` | the seeds whose roofs and walls it names make other cities | G |
| `test_event_manager_units` | no unit of three rows far from her door on the one day it draws: the seed makes another city | G |
| `test_events_scheduler` | the park she used yesterday is spoiled on 7 of 13 days, where the suite asks for 9; why is not traced | not traced |
| `test_events_placement` | a junction at the end of a street whose route leaves before it: the suite asks every junction the tree names, the game keeps only those a route cell stands in (day 14, the junctions (4, 9) and (1, 6)) | G |
| `test_route_rig` | the walk of a pinned seed is another walk (G); that "calm" answers the nearest tile, 66 steps against 48, not traced | G |
| `test_day13_guard` | a roadblock's reach is 16 px longer, so the ring its guard may stand in past the view the case sets is 93 px deep and not 109; why no place in it passes is not traced | not traced |
| `test_crowd_closures_c` | 2 cars come in by the axis it watches, it wants more than 5 | not traced |
| `test_sent_rows_keep_to_the_road` | no patrol is seen leaving for over 6 s at its sampled places | not traced |
| `test_remembered_park` | one of its 12 cities: walking the route past the spoiled park costs 25 points where it should cost none | not traced |
| `test_resistance_sent_places` | one seed's day 11: the mast the task moved to has no way from home over drawn ground | not traced |

**Numbers of the game that are wrong on the wider street**, found by that run and left to their steps:

- `RegionPlanner.door_positions()` and the wall: bodies 64 px apart across the street, counted as three (E).
- The boom's arm, one picture of 90 px, on a road of 96 (G), and the roadblock's one reach for both streets (E).
- The 96 px bodies of the seals, half a street of six (E), and the crash's, whose two cars stand where they are drawn (G).

**Not run on the wider street**: 101 more suites that make or lay a city, when the time was up, among them the finales, the full runs, `test_balance`, `test_meters`, `test_interior`, `test_closure_planner`, `test_street_network`, `test_route_building`, `test_routes_closures_a` to `_c` and `test_resistance_arrow`. The 138 that name no city, lattice or street were left out on purpose.

### The picks of a street's direction that no check holds

`tools/swap-street-picks.py` swaps every pick of a street's direction under `src/` (`up()` and `across()`, `streets()` and
`cross_streets()`) one at a time in a scratch copy of the tree and runs the suites that stand on a lattice of two widths; a pick no
suite notices is a pick that is right on the game's lattice by accident. `--list` prints the picks, `--suites` the suites and how the
list is made, and a run is resumable and takes `--files`. A pick is held by a check on a lattice of two widths in the suite of the
module that picks (`Lattices.seven_up_six_across()`, or the reverse), seen to fail swapped; the ones below are not, by file and what is
picked. `src/events/simulation/behaviours/event_car_driving.gd`, `src/events/simulation/way_on.gd`, `src/city/through_roads.gd`,
`src/city/traffic_light.gd` and `src/world/give_way.gd` are held by their own suites and are listed for E, the step that
rebuilds them.

| File | What is picked | Left to |
|---|---|---|
| `src/city/city_generator.gd` | the clearance in periods, the street and its crossing street of a carved block | the generator on an odd lattice |
| `src/city/city.gd` | the spine's middle and the bulkhead's lanterns, the exits' dressing, whether a column is the spine's carriageway | a generated city on two widths |
| `src/events/model/mast_sites.gd` | the main road's column and the rows of its sites | none of its candidates reaches a public seam on a drawn map |
| `src/city/recipe_city_builder.gd` | the street a moved tree crosses to the opposite curb | a generated city on two widths |
| `src/resistance/happenings.gd` | the period that lets the neighbor choose his side | the real manager's plan builder and a power station |
| `src/resistance/resistance_director.gd` | the whole city's length in the search for a section, the width of a door's street | not yet checked |
| `src/telemetry/telemetry_observer.gd` | the spine's offset in the trace's "signalled crossing" | not yet checked |
| `src/dev/`, `src/telemetry/telemetry_map.gd` | a dev tool's and a map drawer's own arithmetic | no check is written for a tool |
| `src/player/hints/way_back.gd` (three loops) | a period as the bound of a walk to the next junction box | equivalent: a box lies within a block and a street, and each loop ends at it, so either period is the longer |

The script is run again with `uv run python tools/swap-street-picks.py --scratch <an empty folder on the Linux disk> --out <a folder> --files <files>`: a fresh folder, since a row made before the tree changed is only made again by a fresh folder or `--redo`.
