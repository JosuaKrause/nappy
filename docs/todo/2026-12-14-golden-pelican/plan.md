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
doors as tall as a person, against only a finer grid. So this plan's widths in px and its pull
requests G to K wait on the entry sandy-penguin, the city drawn and modelled at people's scale,
whose design redoes them at the city's new scale. What does not depend on the scale stands, A to
F: the street layout as one object (the lattice), streets of odd width, the route search's cells
as the lattice's bands, lanes and turns of any width, what spans a street placed by band, and the
horn timed from the car's nose.

**Changed after the signature, by the fixer of the pull request's review**, so signed by neither
planner and criticized by neither, each open to the player's overturn: the shift of a parked
vehicle out of a junction box and its readers (4.2), which replaced the signed rule that offered
such a vehicle no tile near a box; the hard seal's wreck row (5.2); the repair van's work site
wholly on the sidewalk (5.2, the player's later word); the turn's least radius taken from the
lattice (3.4); and the note on the city's new scale above. The review also had the rounding of
the road (section 2) and the costs of the backing truck's question (section 11) stated, which
change no decision, and the corner put to the player as a second question (4.2, section 11). The plan as both planners signed it is
`docs/evidence/golden-pelican-plans-2026-12-15/joint-plan.md`.

Words: a **street running across** runs east to west on the screen, a **street running up** north
to south. A **footprint** is the box on the ground a thing stands on (for a vehicle, round its
tires). She needs **28** px to pass (twice `Tuning.PLAYER_BODY_RADIUS`, 14).

## 1. In short

- **Streets running up the screen are 7 tiles** (sidewalk 2, road 3, sidewalk 2); streets running
  across stay 6. Tiles stay 32 px. The map is 172 by 160 tiles, a junction box 7 by 6.
- **One object owns the lattice's arithmetic** (`StreetLattice`), handed to the map and to every
  caller with no map. `Tuning.STREET_WIDTH` is deleted, so every reader says which direction it means
  or fails to parse. A lattice of 7 and 6 exists as a test fixture from the first pull request.
- **A vehicle's ground comes from its model**, in one generated table, and is worked out in the
  unshortened ground: the camera shows ground running away from it at 0.643 of its length, so the
  crowd's car stands on 88.5 by 30.1 heading across and on 46.7 by 56.9 heading up.
- **A parked vehicle's solid body is its footprint**, at the curb where that leaves under 28 to the
  house, otherwise in the middle of the sidewalk. One suite stands every sidewalk-blocking object on
  both kinds of street and fails a gap of 28.
- **The fairness numbers that move**: the horn is timed from the car's nose, 1.6 s on a road of 64
  and 2.2 s on a road of 96. The amber stays 2.0 s. No noise number moves.
- **Eleven pull requests**, A to K. A to E change nothing she sees but D's turns, each drawn as the
  screen's image of a circle on the ground; F moves when a horn starts; G is the wider streets; H to
  K bring the vehicles to real size. Saved runs are dropped once, at G.

## 2. What the player decided, and how it is built

All in inbox #2336 and #2343 (filed in the playtest amber-lemur).

| The player | Built as |
|---|---|
| Real size beside people, 1.9 times | Every vehicle's model rendered at 1.9 |
| Only footprints count; a roof may be drawn over what lies behind | Solid body, strike box and place in a lane are the footprint |
| The road is two cars' footprints and the yellow line, no margin | Two footprints and the line come to 64.2 across (2 × 30.1 + 4) and 97.4 up (2 × 46.7 + 4), rounded to whole tiles, 64 and 96: two cars on their lane lines each overlap the 4 px yellow line slightly (by 1.05 px across and 1.35 up), so about 1.9 and 1.3 px of it shows between them. The player said no margin is needed: "we don't need to add the margins" (inbox #2348 in woolly-elk) |
| The sidewalk a van blocks whole | Sidewalk 64 everywhere |
| "if it's blocking it should actually block" | Section 5: under 28 left on both sides, by footprint, held by a suite |
| "the van should be placed in the middle ... unless curbside van is large enough" | At the curb where that shuts the sidewalk, else centered; plan Q's 8 px is gone |
| "the car crash single pedestrian lane on each side is fine" | The crash keeps one lane a walker wide on each sidewalk |
| Placement and blocked paths stay; noise after the sizes | No placement rule changes: every row is offered and chooses the tiles it does today, and where a body stands on its tile changes across its sidewalk by the row above. A parked vehicle beside a junction, which no answer keeps on every tile it has today, is put to the player (parked-van-at-a-corner, 4.2). No noise number moves; section 7 lists what the noise pass will touch |
| Nothing with vehicles is judged before the sizes are right | The order puts the sizes before every vehicle scene |

## 3. Decisions: the city and the traffic

### 3.1 The lattice

- **`StreetLattice`** (data layer, numbers and arithmetic, names no map) is built from four numbers
  in `Tuning`: `BLOCK_SIZE` 8, `SIDEWALK_WIDTH` 2, `ROAD_TILES_ACROSS` 2, `ROAD_TILES_UP` 2 (3 after
  pull request G). It hands out a **section** per direction: the street's width, its two sidewalk
  bands, its road band, each lane's line and width, the curbs, the yellow line.
- It answers the period per axis (15 tiles across the map, 14 down it), the map's size, a block's
  rect, a junction box's rect, and for a coordinate which street it is in and where across it.
- `CityMap` is built with one and answers `lattice()`. Statics with no map (`CarTurn`, `CrowdLanes`,
  `JunctionBoxes`, `GiveWay`) are handed it. The composition root makes the game's from `Tuning`.
- `Tuning.STREET_WIDTH`, `Tuning.carriageway_width()` and the direction-less statics on `CityMap`
  (`period()`, `corridor_offset()`, `junction_index()`, `is_road_offset()` and the rest) are deleted
  in the same pull request that moves their readers, in `src/` and `tests/` together. No old name is
  kept for the tests. `tools/check_lattice_readers.py`, run by `tools/lint.sh`, fails a read of the
  four numbers outside the lattice's file.
- **Readers with no street** take one of three rules:
  - asked of a known street, it takes that street's width (`RoadClosure.width()`, `SealPlanner`,
    `Corridor`, `GiveWay`, `Crowd._can_clear_the_box()`, the signal heads, `CityEdge`, the rest of
    `docs/evidence/golden-pelican-plans-2026-12-15/design.md` 3.2, first row);
  - a fairness promise takes the street that binds: the wider for a lead or a look-ahead
    (`EventDef.ahead_of_player_lead()`, `LaneMover.LOOKAHEAD`, `EventDirector.CROSSING_REACH_TILES`,
    `PendingWarning`'s two reaches), the narrower for a bound a reach stays under
    (`EventDef.WAY_ACROSS_REACH_BOUND`);
  - a number about how something feels keeps today's value and is listed for the noise pass
    (`SeenThings.ON_HER_STREET_PX`, `RouteLine.OFF_THE_LINE_PX`, `Tuning.EVENT_DRAW_AHEAD`).

### 3.2 An odd street: the route search and the generator

- **A route cell is one band of the lattice**: across a street running up the cells are 2, 3 and 2
  tiles wide, then four of 2 across the block. A box stays three by three cells and no cell
  straddles sidewalk and road, which `RouteTree` rests on. Both sides' probes agree: with two-tile
  cells on streets of 7, `tests/test_route_tree.gd` fails (`docs/evidence/golden-pelican-plans-2026-12-15/probes-fable/route_tree_at_7.out.txt` holds the count). `RouteCells` (model layer)
  answers `cell_of(tile)` and `rect_of(cell)`; `ReachabilityGrid.CELL` is deleted.
- **An alley starts on an even tile of the map**, not an even offset from its lot (601 failures in
  the Opus probe), and **a monument's footing stands within half a tile of its square's middle**
  (16), since a square of two blocks and a street running up is 23 tiles wide.

### 3.3 Junctions, signals, the amber

- A box is 224 by 192 px. Crosswalks over a street running up are 3 tiles long. The main road runs
  up the screen, so its road is 96 and crossing it takes 1.04 s (0.70 s today).
- The lights' cycle is built along the main road (a block and a street running across, 448 px) and
  does not move. The side street's green (5.0 s) covers the 96 with the doubled margin (2.09 s).
- **The amber stays 2.0 s.** What keeps cars apart in a box is the box rule
  (`Crowd._give_way_at_junctions()` holds a car while the crossing arm is in the box, under a light
  too). What the amber owes her is stated in `tests/test_tuning_fairness.gd`, from
  `CarStrategy.braking_distance()`, the box's size along the main road and the footprint's
  half-length: the lethal front half of a main road car that commits as the amber begins is out of
  the box before the side street's green. It is 1.90 s at Q and 1.88 s today.

### 3.4 Lanes and turns

- **A lane is a record the lattice hands out**: its line (px from the street's edge), its width, its
  band, road or sidewalk, and for a sidewalk lane whether it is the inner one. On a street running
  up the car lanes are 48 wide with lines 24 and 72 from the west curb. The sidewalk lanes spread by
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
  and on one running up 16 until pull request G and 24 from G, so the tightest arc tangent to both
  lanes is a circle of 16 until G and of 24 from G, and what is left over is driven straight.
  **`CAR_TURN_RADIUS_MIN` is the lattice's answer, not a constant**: the nearer of the two lane
  lines to its curb in the unshortened ground, 16 until G and 24 from G, so D changes no number and
  G moves it with the street. `tests/test_turns.gd` checks its relations at the lattice's answer on
  both lattices: turn speed squared over the radius under `CAR_BRAKE` 320 (60² / 16 = 225 until G,
  60² / 24 = 150 from G), and the radius over the car's half width (16 over today's 14; 24 over the
  real-size car's 23.35 from H, which comes after G). The screen velocity is the image of the real
  one, so position and heading stay continuous into the lane the car joins.

### 3.5 The crowd's cars

| | Today | Real size, heading across | heading up |
|---|---|---|---|
| Stands on (long by wide, as seen) | 52 by 28 | 88.5 by 30.1 | 56.9 by 46.7 |
| Spare in its lane, each side | 2 | 1 | 0.6 |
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
- **The car count is not changed.** A lane holds fewer real-size cars: 4.7 for a block and its
  street on a street running across (6.8 today), 6.3 on one running up (6.8 today). The pull request measures the mean speed, the stopped share,
  the gaps to cross in and the nearest pair in a lane, on main and on the branch.

### 3.6 The horn

- **Timed from the nose**: her distance ahead less the footprint's half-length on the car's heading,
  as the event cars already do (`EventCarDriving`). Timed from the middle, as `Crowd._horn()` does
  today, 1.6 s leaves 1.26 s at real size against the 1.39 s a road of 64 asks.
- **1.6 s on a road of 64, 2.2 s on a road of 96** (the least fair one is 2.09 s).
  `Tuning.required_horn_time()` takes the road's width.
- **Whose road**: the time is asked for the road she stands on, the wider of the two in a junction
  box. It is the contract's wording, it is read once from her tile, and it covers both a car
  turning into a wide road and one driving straight across it.
- The watch (`Crowd.CAR_HORN_SIGHT`, 296) becomes 452: the fastest car's travel over the longer horn
  plus the longest half-length. The fairness suite checks the warning she gets, not the constant.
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
| Repair van (`repair_van`) | drawing; model #2316 | 89.3 by 50.2 | 89.3 by 32.3 | 50.2 by 57.4 |
| Fire truck (`fire_truck`) | drawing; model as evidence | 111.3 by 53.2 | 111.3 by 34.2 | 53.2 by 71.6 |
| Unmarked van (`abduction`) | drawing; model as evidence | 87.4 by 49.4 | 87.4 by 31.8 | 49.4 by 56.2 |
| Army truck (`military_convoy`) | drawing; model #2326 | 106.4 by 49.4 | 106.4 by 31.8 | 49.4 by 68.4 |
| Riot van (`night_raid`) | drawing; model on its branch | measured at its install | | |
| Moving van (`moving_van`) | drawing; model #2327 | measured at its install | | |
| Truck backing in (`reversing_lorry`) | drawing; model #2328 | 110.6 by 49.4 | 110.6 by 31.8 | 49.4 by 71.1 |
| Crashed cars, wrecks | drawings; models #2319, #2342 | a car's | | |

- **The measure of a footprint** is the tire box and whatever rests on the ground (a moving van's
  ramp), not what hangs over it (mirrors, running boards, open doors): the measure the delivery
  truck's 50.2 is on. The backing truck is 58.2 long and 26 wide over its box at today's scale (30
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
- **The field's point is the vehicle's own middle where it stands.** A van that moves from the curb
  to the middle of a sidewalk on a street running across carries its field 16 px with it, and 9 px
  on one running up (its middle 25.1 from the curb, 16 today). That move is the whole of its noise
  change. The one exception is the truck backing in, whose footprint reaches into the building's
  front: its field stays where it is today, on the sidewalk 48 from the curb.
- **`EventDef.validate()`** asks, for a footprint body under a lethal core, her nearest approach
  (the body's smallest half-extent plus her 14) and not the half diagonal. Every other row keeps
  `solid_reach()`. The one such row is the truck backing in (core 46): 24.7 + 14 = 38.7 on a street
  running across and 15.9 + 14 = 29.9 on one running up, both under 46, so touching it still ends
  the day. The riot van has no lethal core.
- **The dawn's readers** (`OneSidewalkOpenRule`, `RouteGroundRule`, `MainRoadOpenRule`,
  `RuledRoadblockGround`, `SealPlanner`, `EventScheduler.blocked_by()`, the café branch's
  `SharedGroundRule`) ask the plan how far its body is from a point. The plan answers from the
  rectangle where it stands for a footprint body and from today's disc for every other shape, so
  nothing that keeps its size is read differently.
- **The role** (`EventScheduler.role_for()`, decided before any tile) is worked out from the row for
  both directions by the function that places the body, and `validate()` refuses a row whose two
  answers differ.
- **A parked vehicle beside a junction: a question for the player, parked-van-at-a-corner (section
  11), and step I builds no answer to it until they give one.** At real size a parked vehicle
  centered on the sidewalk tile beside a junction box reaches into the box (the delivery truck 27 px
  on a street running across and 12 px on one running up, the repair van 28.6 and 12.7). The
  signed answer, offering it no tile that near, changes where things are placed, against "the
  overall placement logic will still stay the same" (inbox #2336 in amber-lemur). The fixer's
  pick, below, keeps every row's offer and today's tile, and moves its body along its sidewalk
  away from the box by exactly what it would reach in, so its end meets the box's edge, on the
  sidewalk of the block it was placed beside (256 long; the longest parked vehicle is 89.3). It
  still changes a few choices (the evidence below), so it is the player's to take.
  - **Two named answers on the plan, so no reader picks one by accident.** The shift needs only
    the lattice, so it is added where a plan's own reading of its body is made
    (`BodyStance.stands_without_a_map()`, which `EventPlan.body_at()` and `BodyStance.of()` both
    start from): `body_at()` answers **where the body and its field stand, shifted**, and one new
    answer, `EventPlan.placed_body_at()`, answers the same point without the shift. Every reader of
    `body_at()` keeps reading it, so every rule that keeps her ground reads where the body and its
    field actually are; the one exception reads the new answer by name.
  - **Each reader of `body_at()`, and which it reads:**
    - **the shifted body**, because each keeps ground she walks, reads or is let out onto, and a
      reading of a place the body has left would pass a body or field she meets:
      `DoorClearanceRule` and `DawnAmbient` (the gap round a region door, measured to the field);
      `RouteSidewalkRule`, `RouteGroundRule`, `RouteLineGround` and `OneSidewalkOpenRule` (the
      day's routes and the sidewalk left open); `MainRoadOpenRule`; `EventScheduler.blocked_by()`;
      `SealPlanner` (a soft seal's vans, their tile in the street's mouth and the field along it);
      `EventPlan`'s own `distance_from()`, `gap_to()`, `reaches()`, `spoils()`, `denies()`,
      `bounds()` and loudness readings; `StreetInvalidation.room_around()`'s absolute lines
      (`EVENT_SPACING_ANY`, nothing drawn inside anything else, and a field kept clear) and
      `EventDirector`'s fields kept clear, both through `gap_to()`;
    - **the shifted body, which for them is no change**: `RuledRoadblockGround` and
      `ResistanceDirector._section_to_swap()` read roadblocks, which no shift moves;
    - **not a reader**: `CityMap.kerb_beside()` and `BodyStance` name `body_at()` in their comments
      only, as part of how it is worked out;
    - **the placed point** (`placed_body_at()`), one line alone: `room_around()`'s same-row
      preference under `EVENT_SPACING_SAME` (256), where the scheduler takes the roomiest spot so
      that two of one row do not read as one sprite twice. It is a preference about where the day
      put a row, not a reading of ground she walks, and it is the one line the shift would move.
  - **The evidence** (`docs/evidence/golden-pelican-plans-2026-12-15/probes-review/corner_shift.out.txt`),
    over six seeds and fourteen days of today's choices: 93 of 4,796 parked vehicles stand on a
    tile beside a box; read at the shifted point, no absolute line moves, while 11 gaps between two
    delivery vans under 256 would; and 8 of the 93, moved, stand where a rule that keeps her ground
    would have to refuse them: 6 footprints meet another body (a moving van's, a market stall's,
    scaffolding, roadworks) and 2 fields come within a checkpoint door's gap. So the shift keeps
    today's tile for the other 85, and the dawn places those 8 again elsewhere.
  - **The check, in I**: `tests/probes/placement_fingerprint.gd`, `placement_cells.gd` and
    `placement_rows.gd` run on I with the shift and without it print the same row on the same tile
    with the same role, clock and path for every placement, and differ only in the shifted bodies'
    points, each by its shift; and on the same seeds no shifted footprint overlaps another placed
    body, and no shifted field comes within a region door's gap (`Tuning.CHECKPOINT_EVENT_GAP`)
    or a field kept clear, where the unshifted one did not, so each such placement is refused at
    dawn rather than stood; I reports how many choices changed beside the player's answer.
- "Solid at the width it is drawn" in **events** and in `docs/EVENTS.md` is rewritten for a vehicle
  (solid on its footprint) in the pull request that changes the bodies.

## 5. What blocks a sidewalk

### 5.1 The rule

1. **A vehicle parked at the curb** stands with its footprint on the curb line if that leaves under
   28 to the house, otherwise in the middle of the sidewalk.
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
| Delivery van and truck | disc 44 at the curb: -6 / 26 | centered: 15.9 / 15.9 | at the curb: 0 / 13.8 |
| Ice cream truck | disc 48: -8 / 24 | centered: 16.1 / 16.1 | at the curb: 0 / 14.6 |
| Repair van with its hole | disc 48: -8 / 24 | van at the curb, its work site beside it toward the house: 0 / 11.7 | van at the curb, its work site behind it: 0 / 13.8 |
| Riot van | disc 88: -12 / -12 | by its measure (5.3) | at the curb |
| Moving van | band 48: -8 / 24 | by its measure (5.3) | at the curb |
| Truck backing in (on the pick of section 11) | disc 56 at the house: 20 / -12 | nose at the curb, 7 px in the building's front: 0 / 0 | nose at the curb, 47 px in the building's front: 0 / 0 |
| A soft seal's pair of vans | two delivery vans | as the delivery van | as the delivery van |
| Skip | disc 44 at the curb: -6 / 26 | unchanged | unchanged |
| Scaffolding, roadworks, checkpoint hut and post, impact crater | 64 across: 0 / 0 | unchanged | unchanged |
| Market stall | 56: 4 / 4 | unchanged | unchanged |
| Café tables | 48: 8 / 8 | unchanged | unchanged |
| A hard seal's wreck on a sidewalk (`burnt_out_car`, which lies across its street) | 48: 8 / 8 | a car's footprint, placed by band (section 6): centered, lying across, 56.9 deep: 3.6 / 3.6 | a car's footprint, centered by band; lying across it would be 88.5 on a sidewalk of 64, so it lies along its street here, 46.7 deep: 8.7 / 8.7 |
| The burning building's front | 60: 2 / 2 | unchanged | unchanged |
| A man with a leaf blower, each solid person | 22: 21 / 21 | unchanged | unchanged |
| Steam vent, crater in a lane | 32: 16 / 16 | unchanged | unchanged |
| A closure's barrier, a hard seal, a closing roadblock | the whole street | 192 | 224 |
| The crash | two discs of 28 on the road | section 6 | |
| Leaves a lane on purpose: food cart | disc 28 at the curb: 2 / 34 | unchanged | unchanged |
| Leaves a lane on purpose: poster crew | 22 at the wall: 37 / 5 | unchanged | unchanged |

**The repair van's work site stands wholly on the sidewalk.** Of the plan Q pictures, where the
open manhole, its cones and its barrier stand partly over the curb and the road, the player said:
"why is the manhole one partially on the kerb/street? just place it further in" (inbox #2348 in woolly-elk). In
I the site is moved in toward the house on both kinds of street, beside the van on a street running
across and behind it on one running up, with no part of it on the curb or the road; the van stands
at the curb and shuts the sidewalk by itself, so the 28 rule holds as the table gives it. #2316's
render of the site is made to that stance.

### 5.3 The two vehicles the rule decides at their install

The riot van's and the moving van's footprints are measured when their models are installed. A
footprint up to 36 deep as seen on a street running across (56 wide on the ground) leaves 28 or
more at the curb and is centered there; a wider one stands at the curb on both kinds of street. A
delivery truck's width (50.2) is centered. The rule is the same either way; the suite prints which.

### 5.4 The suite

`tests/test_sidewalk_is_shut.gd`, on a `CityMap` built from the 7-and-6 fixture, a street of each
direction with real sidewalk tiles:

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

- **A body that spans its street takes its length from the street**: the roadblock 128 or 160, what
  closes a street 192 or 224, the checkpoint's boom 64 or 96 (its body, not only its picture).
- **What stands across a street is placed by band**: one body on each sidewalk's middle and one on
  the road's middle, asked of the section. On 224 an even spread lays four bodies and puts a
  checkpoint hut on the road (`docs/evidence/golden-pelican-plans-2026-12-15/probes-fable/across_224.out.txt`). The wall's guards are dropped for
  the body that is the road's, not when the count is three.
- **The crash** is solid where its two cars are, and its field stands in the gaps. Its two bodies
  become two cars' footprints from #2342's renders, one per direction of street. A check holds: no
  strip of 28 across the road, and on each sidewalk one lane, at least 28 and under 56.
- **Pictures**: spreads drawn in segments need nothing. Scenes one picture wide (`fallen_tree`,
  `burst_water_main`, `collapsed_frontage`) and the closures' pictures under `art/closures/` are
  fitted to 224 at the flip and redrawn when next touched. New: a road tile with the yellow line
  down its middle, three-tile crossings, the bridge and the tunnel at a road of 96. A precinct's
  bollards are counted from the band (seven on 96).

## 7. Saves, tests, balance, noise

- **Saves**: `GameSave.FORMAT_VERSION` goes from 3 to 4 once, at G; a saved run is dropped.
- **The 26 scene recipes** are tiles and pixels of seeded cities. At G a script under `tools/`
  converts every authored tile and pixel from one lattice to the other (a block or a street and an
  offset in it; a road position lane line to lane line), then `tools/scene-draft.sh` redrafts the
  drafted fields.
- **Tests that pin today's widths** move to the lattice in A. At G a test that names a tile of a
  seeded city is re-pinned from the city. None asserts what a setting is.
- **Numbers that move**, each with `docs/COSTS.md` regenerated in its commit: the horn by road
  width and its watch (F), a car's body numbers (H), the vehicles' bodies (I, J, K).
- **What a day places** is measured on main and on the branch at G and at I
  (`tests/probes/placement_cells.gd`, `placement_rows.gd`). No cell of the declared table is changed.
- **Noise: nothing moves.** For the player's pass afterwards:
  - on a street running up the far lane's line is 104 from the middle of her sidewalk (80 today), at
    the edge of a car's field (`CAR_OUTER_RADIUS` 104), so the main road is quieter on its sidewalks;
  - a car's inner radius (38) lies inside its own body heading across (44.3 to its nose);
  - fewer cars fit a lane; the horn is 0.6 s longer on the wide roads and starts from the nose;
  - a parked van's field moves with it across its sidewalk, 16 px on a street running across and 9
    on one running up, and along it out of a junction box, up to 29 px, on the pick of
    parked-van-at-a-corner (4.2);
  - the café's field stops short of the far half of a wide road; a wide street has one more road
    tile of the road's decay; the third row of 3.1's rules.
- **The noise floor is measured before the flip.** Once the lanes are the lattice's (D), the floor
  checks of `tests/crowd_rig.gd` and the traffic's measurements run on the 7-and-6 fixture. If a
  relation fails there, or the stopped share rises at H, the measurement goes to the player and
  that pull request waits. The plan picks no number.

## 8. The order of pull requests

A to E are each tested on the 7-and-6 fixture as well as on the game's lattice.

| | Mechanism | She sees after it | Stays at today's size | Meets |
|---|---|---|---|---|
| A | **The lattice is one object.** `StreetLattice` and its sections; every reader in `src/` and `tests/`; the three rules; the check | nothing | everything | every branch that touches `src/`, mechanically. Parked-along, café tables and parents go in before it; men out of vehicles is rebased after |
| B | **The generator on an odd lattice.** The alley's tile, the footing's place | nothing | everything | none |
| C | **The route search's cells are the lattice's bands.** `RouteCells`; the grid's flood check and the route tree's suite on both lattices | nothing | everything | none |
| D | **Lanes and turns of any width.** Lane records, the cars' record of standing bodies (held by the three bodies of `docs/evidence/golden-pelican-plans-2026-12-15/probes-opus/lane_rules_d1.py` stood on the fixture), inner and outer sidewalk lanes, the turn in the unshortened ground with its least radius the lattice's (16 until G) | the turns at junctions only: each is the screen's image of a circle on the ground, an arc a little flatter up the screen than today's, from the same lane to the same lane | everything | parked-along (`CrowdLanes.way_beside()` names a lane by `ROAD_OFFSETS`) |
| E | **What spans a street is placed by band and takes its street's width.** The door, the wall, roadblocks, seals, a closure's barrier, the boom | nothing | everything | none |
| F | **The horn is timed from the nose, by road width.** The horn, its watch, the event cars; the fairness relations (horn, watch, side green, the amber's front half) | a horn that starts 26 px of the car's travel earlier | everything | #2267's police car (merged) takes the same horn |
| G | **Streets running up are seven tiles.** `ROAD_TILES_UP` 3; the line tile, crossings, bridge and tunnel, pictures at 224, recipes converted, save 4, `docs/CITY.md` and the skills' numbers; placements and the junction boxes measured | roads one and a half times as wide on every street running up, the main road among them; a larger map; a 2.2 s horn there | every vehicle: for this one pull request small cars drive on wide roads | everything with a scene recipe or a pinned tile |
| H | **The crowd's cars at real size.** The footprint table; strike, caret, gap, stop line, box room, pop-in margin from it; the traffic measured | real-size cars and taxis on both kinds of street | every event vehicle | taxis (in first) |
| I | **A parked vehicle is its footprint.** The rectangle, the curb-or-middle rule, the field kept, the dawn reading it, the role, the shift out of a junction box with its fingerprint check, the repair van's work site on the sidewalk, `validate()`'s nearest approach, the suite, the sentence in **events**; each parked vehicle at 1.9 | vans a person fits into, and no sidewalk that looks open and is shut | the vehicles that drive; the crash | parked-along (builds on its heading); café tables (`SharedGroundRule`); #2316, #2318, #2327, #2328 and the riot van's branch, each installed at 1.9 here or after |
| J | **The event vehicles that drive, at real size.** Police car from its installed model, fire truck, unmarked van, army truck: footprint, strike and horn | them at real size beside the traffic | the crash | men out of vehicles #2341, rebased and judged after it |
| K | **The crash and the wrecks at real size**, on both street widths | the whole game at one size | nothing | crash #2342, judged after it |

After K: the noise pass (the player's), the camera (the entry leafy-moose, the camera moves
smartly), and velvet-magpie's comparison for what is not a vehicle.

**The running branches, each once:**

| Branch | Where it meets the plan |
|---|---|
| feature-parked-along-the-street (gentle-plover) | in before A; D changes how `way_beside()` names a lane; I replaces "the body stays its own shape" with the footprint |
| feature-taxis-in-the-traffic | in before H, which renders its model at 1.9 |
| feature-gentle-squirrel-cafe-ground | in before A; in I its `SharedGroundRule` asks the plan like the other readers |
| #2311 parents (feature-golden-magpie-parents) | in before A; her 28 is unchanged |
| #2341 men out of vehicles | rebased after A; its doors read the van's footprint; judged after J |
| #2342 crash (art-crash-with-people-arguing) | rendered for 192 and 224; installed by K |
| #2316 repair van, #2318 ice cream truck, #2327 moving vans, #2328 backing truck, the riot van's branch | models and records, no code; each installed at 1.9 with or after I. #2316 needs its render with the hole behind |
| art-real-size-moving-vehicles, art-real-size-standing-scenes | the clips of every object at its new size, the player's later word; evidence only |
| #2338, #2339 (the size studies) | merged as records; this plan's numbers are theirs |
| #2267 police car | merged; J renders it at 1.9 through `ModelledVehicle` |

## 9. The checks that hold every guarantee

### City

| Guarantee (**city**) | What could break it | What holds it |
|---|---|---|
| The lattice is fixed; no purpose change moves a walkable tile | nothing: blocks do not move | `tests/test_blocks.gd` on the new map |
| Two calm areas reachable, checked before each closure | a seal or a closure short of a wider street | `tests/routes_closures_rig.gd`'s three suites; E's check that a seal across 224 leaves no strip of 28 |
| Closures only through `ClosurePlanner` | none added | `tools/check_closure_writers.py` |
| Route searches take `blocked_segments()`; counting routes is a max flow | none: the junction graph is the same | `tests/test_routes_lattice.gd` |
| The cells are the tile graph contracted | the 3-tile cell | `tests/test_reachability_grid.gd` and `tests/test_route_tree.gd` on both lattices (C) |
| A day's narrow target stays reachable | bodies that grew; the door on 224 | `tests/test_resistance_reach_narrow.gd`, `tests/test_regions.gd`, `tests/test_checkpoints.gd` |
| One main road, two precincts, every reader agreeing | a precinct running up has seven lanes | the lattice hands out the lanes to `GroundTiles`, `CrowdLanes`, `City.decay_multiplier()`, `TrafficSignals.has_lights()` |
| No building one tile high; everything reachable from home | alleys and footings on an odd street | `tests/test_generator.gd` over its seeds on the fixture (B) and the new map (G); `tests/probes/no_one_tile_buildings.gd`'s fingerprints the same before and after A |

### Crowd and traffic

| Guarantee (**crowd-traffic**) | What could break it | What holds it |
|---|---|---|
| The horn is long enough to walk the road | a road of 96; a longer car | F: `tests/test_tuning_fairness.gd`, the warning from the nose, for both roads |
| The crowd watches far enough to sound it | 2.2 s of the fastest car and a half-length | the same suite, 452 |
| On the main road the side street's green is the contract | the main road is 96 | 5.0 s against 2.09 s; the amber's front-half relation |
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

Nothing. A street running across is today's 192; a street running up is 224 of the screen's 640.
One fact handed over: I measures how far the tallest parked vehicle's roof reaches up the screen
from the far sidewalk of a street running across.

## 11. For the player

Two questions go to the player. The first is the reading the entry gentle-plover already told them, still
unanswered, of whether their rule that parked vehicles stand along their street (inbox #2332 in
pebbly-otter) covers the truck that backs into a building. Option 1 carries today's stance over to
real size (nose at the curb, the rest inside the building's front, as today's picture already
stands it), and the entry gentle-plover, now built, left the truck as it is, open to the player's
overturn, so building option 1
meanwhile reinterprets nothing; the question goes up because at real size that stance costs more
than it does today, as its Context says. The horn on the wide roads and the drawings at 1.9 go on
the pick and are told below. The second, parked-van-at-a-corner, has no answer that keeps every
placement (4.2), so its pick is not built until they answer.

### backing-truck-across

- **Question:** how does the truck that backs into a building stand at real size? (built on my pick)
- **Context:**
  - **The truck** stands across the sidewalk with its back to a house wall and ends the day of
    anybody who touches it.
  - **Your rule** that parked vehicles stand along their street (inbox #2332 in pebbly-otter) was
    read as not covering it, and it stays as it is until you say (the entry gentle-plover, built); that
    reading is still unanswered.
  - **Your word on this truck**: "the backing out lorry does not connect to the building making it
    hard to visually read", finding 15 of the playtest (PLAYTEST-07), which is why it stands with
    its back in the wall.
  - **At real size** it is 110 px long. Across a sidewalk on a street running across the screen it
    shows 71 px, 7 more than the sidewalk. On a street running up it shows all 110, 47 more.
  - **Option 1, nose at the curb, the rest inside the building's front, on every street.** Today's
    stance at real size: it stands where it does today, shuts its sidewalk and touches no lane.
    - On a street running up 47 px of it are inside a wall that has no gate drawn (today about 12
      are), which bears on how it reads against the building (PLAYTEST-07, finding 15).
    - Touching it ends the day earlier: she is stopped 16 px before she touches it on a street
      running up and 7 px before on one running across, against 4 px today, since its deadly core
      keeps its place and size while the truck's side moves.
  - **Option 2, across the sidewalk, only on streets running across the screen.** 7 px are inside
    the building's front, as today, so the picture stays as it is. It stands on half the streets it
    does today, which changes where a thing is placed.
  - **Option 3, tail at the wall, nose in the road.** On a street running up it stands over the
    near lane, and that lane has no cars from one junction to the next.
  - **Option 4, along the street like every other parked vehicle.** No lane and no wall is touched;
    it is no longer a truck backing in, and no longer meets the building at all (PLAYTEST-07, finding 15).
  - **What it costs to change later:** where one row may stand, and one render.
  - **My pick:** option 1, both planners'. It is today's stance carried over, which gentle-plover
    left as it is until you say, and it keeps your words that placement and what is blocked stay the same
    (inbox #2336 in amber-lemur); what it changes is the picture and how early touching it ends
    the day, which you judge in play.
  - **You:** 
  - **Me:** 

### parked-van-at-a-corner

- **Question:** where does a parked vehicle stand when its tile is the one beside a junction? (blocks the corner in step I)
- **Context:**
  - **What happens at real size:** a parked vehicle centered on the sidewalk tile next to a junction reaches into the junction's corner: the delivery truck by 27 px on a street running across the screen, and by 12 px on one running up.
  - **What you asked:** "the overall placement logic will still stay the same and blocked paths will still be blocked the same way" (inbox #2336 in amber-lemur). The measurement: `docs/evidence/golden-pelican-plans-2026-12-15/probes-review/corner_shift.out.txt`.
  - **What the measurement found:** 93 of 4,796 parked vehicles on today's days (six seeds, fourteen days) stand on such a tile. Moved out of the corner along their sidewalk, 8 of them would stand where a rule that keeps her ground would have refused them: 6 would overlap another body (a moving van, a market stall, scaffolding, roadworks), and 2 would bring their field into the clear gap round a checkpoint door. The scheduler would then pick another tile for those few, a small change of where things are placed.
  - **Option 1, moved along the sidewalk out of the corner.** It keeps today's tile everywhere but in those few cases, which the dawn refuses and places again elsewhere.
  - **Option 2, never offered the tile beside a junction.** This is the rule both planners signed, and it takes the end tiles of every sidewalk from parked vehicles.
  - **Option 3, left where it is.** It keeps every choice, and the vehicle's nose stands in the junction's corner where she waits to cross.
  - **What it costs to change later:** one rule in step I, and that step waits on the entry sandy-penguin (the city drawn and modelled at people's scale), whose design will measure these numbers again.
  - **My pick:** option 1, with the few refused placements placed again. It changes the fewest choices of the three, and it keeps the corner she waits on clear. Since it still changes where a few things stand, it is not built until you answer.
  - **You:** 
  - **Me:** 

**Told, not asked:**

- saved runs are dropped when the streets change (G);
- for one pull request small cars drive on the wide roads (G);
- every horn starts from the car's nose (F), and is 2.2 s on the wide roads because the contract
  asks it (G);
- a vehicle whose model is not installed yet is shown as its drawing at 1.9, with a thicker line,
  until the model replaces it;
- a hard seal's wreck on a street running up lies along its street, since across it it is longer
  than the sidewalk (K, 5.2);
- a van that stands in the middle of its sidewalk makes its noise from there (I);
- the truck backing in ends the day 7 px before she touches its side on a street running across and
  16 px before on one running up, where today it is 4, since its deadly core keeps its place and
  its size while the truck's side changes (I);
- the main road is quieter on its sidewalks until the noise pass.

## 12. Still disagreed

Nothing. The six points open after round 1 were settled in round 2 (`docs/evidence/golden-pelican-plans-2026-12-15/discussion/r2-opus.md`):

- which lane a standing body shuts: the lane whose line it covers or whose band its middle stands
  in (3.4);
- whose road the horn's time is for: the road she stands on (3.6);
- the truck backing in: one pick, option 1, and the choice is the player's (section 11);
- a parked vehicle's field: it keeps its point shape and radii and sits at the vehicle's middle
  (4.2);
- the widths of the three vehicles with no study measure: by the tire box, the backing truck 49.4,
  the other two at their installs (4.1);
- the questions for the player: one (the second, the corner, came after the signature).

## 13. Not measured

- The riot van's and the moving van's footprints (at their installs); the backing truck's width is
  its README's figure for its box, not a measure of its tires.
- What a day places with the larger reaches (G and I).
- The traffic's stopped share at real size, and the noise floor on streets of 7 (after D, and H).
- Whether a seed's lots are the same after the flip (`tests/probes/no_one_tile_buildings.gd`).
- The route cells as bands: the design is unprobed; C runs its checks before anything rests on it.
- **The largest risk** is D: the crowd's code names a lane by a tile offset throughout `LaneMover`
  and `CarStrategy`. It is briefed with `references/lanes-and-junctions.md` and
  `references/turns.md` read whole, and reviewed against the count of overlapping cars the record
  round-plover measures.
