# Real-size vehicles on Q's streets: the Opus plan

Design only. Read from main at 26f9d0cb7, the size study (pull request #2338, branch art-sizes-at-example-places,
fc6dd6063) and the vehicle sizes (pull request #2339, branch art-how-big-the-vehicles-are, d9c883c7b,
`pictures/numbers.json`). Probes are in `probes-opus/` beside this file: `sidewalk_gaps.py` with its output
`sidewalk_gaps.out.md`, and `odd-street-width.md` with its patch (a copy of main outside the repository, run with
streets of 7 tiles).

Words used here: a **street running across** runs east to west on the screen (its width is measured in y); a
**street running up** runs north to south (its width is measured in x). **Footprint** is the player's word: the box on
the ground a thing stands on, between its tires for a vehicle. She needs **28** px to pass (twice
`Tuning.PLAYER_BODY_RADIUS`, 14).

## 1. What the player decided, and how this plan reads it

- Vehicles at real size beside people, 1.9 times today, only footprints counting for blocking, road and sidewalk; a
  roof may be drawn over what lies behind (inbox #2336).
- Plan Q: sidewalks 64 everywhere; the road two car footprints and the yellow line with no margin: 64 on a street
  running across (a car stands on 30.1 of depth there, the view shortening it), 96 on one running up (a car is 46.7
  wide). "I like the plan. let's see it" (inbox #2336) is read as the choice of Q over N, so N is not asked again.
- Where things are placed and which paths are blocked stay as they are; only the noise is left for later
  (inbox #2336). So this plan moves no noise number; section 8 lists what a noise decision will touch.
- "If it's blocking it should actually block" (inbox #2336, last comment): every body the rules read as shutting a
  sidewalk leaves under 28 between itself and the curb and between itself and the house, by its footprint, on either
  kind of street. This plan adds the converse, so that the rules and the street cannot disagree: a body the rules
  read as leaving the sidewalk open leaves her 28 on one side.
- A vehicle that blocks a sidewalk stands at the curb where its footprint there leaves under 28 toward the house, and
  centred on the sidewalk where at the curb it would leave a passable gap (the task's second and third additions).
  The 8 px from the curb of plan Q is replaced.
- The crash keeps its one walker-wide lane on each side (the second addition).
- The camera may move, never zoom out; that is its own design. Section 12 says what this plan needs of it: nothing.
- Nothing with vehicles is judged before the sizes are right in the game (inbox #2336); the crash is shown again at
  real size before it merges (inbox #2343).

## 2. The geometry at Q, in numbers

**The view.** The pictures are rendered by a camera looking down at 40 degrees, so ground running away from it is
seen at sin 40° = **0.643** of its length (the study's measure; `src/city/roof_silhouettes.gd` already says the
building models' camera looks down 40 degrees). The game's ground coordinates are screen coordinates, so a vehicle's
footprint, a real box `long × wide` from its model, covers on the game's ground:

| heading | along x | along y |
|---|---|---|
| along a street running across | long | wide × 0.643 |
| along a street running up | wide | long × 0.643 |

That is the whole of Q's asymmetry: the same two cars and the line need 64.2 in y and 97.4 in x. This plan keeps
positions, speeds and her own body in screen pixels exactly as today, and applies the 0.643 only to the **shapes of
vehicles** (footprint, strike box, turning arc). A car driving up the screen covers 1.55 times the real ground per
pixel that one driving across does; that is so today and is not this plan's to change.

**Footprints at 1.9** (from `numbers.json` of #2339; the repair van alone, riot van, army truck, moving vans, unmarked
van and backing truck are measured by the same `footprint.py` at the build, and where this plan needs a number for them
it says it is an estimate):

| vehicle | long × wide (real) | heading across: x by y | heading up: x by y |
|---|---|---|---|
| crowd car, taxi | 88.5 × 46.7 | 88.5 × 30.1 | 46.7 × 56.9 |
| police car | 82.8 × 46.7 | 82.8 × 30.1 | 46.7 × 53.2 |
| delivery van and delivery truck | 85.9 × 50.2 | 85.9 × 32.3 | 50.2 × 55.2 |
| ice cream van | 85.1 × 49.4 | 85.1 × 31.8 | 49.4 × 54.7 |
| fire truck | 111.3 × 53.2 | 111.3 × 34.2 | 53.2 × 71.6 |
| backing truck (today's model 58 × 26, × 1.9) | 110 × 49.4 | stands across the sidewalk, section 6 | |

The footprint is the box under the body without the mirrors (the study: the tires alone reach within half a pixel as
far as the body). With the mirrors the delivery truck is 54 wide; that changes no verdict in section 6 (it shuts
either way), so the mirrors stay out, matching "only consider bounding boxes / foot prints".

**The streets**, today and at Q:

| | street running across | street running up |
|---|---|---|
| street, tiles (px) | 6 (192), as today | **7 (224)**, today 6 |
| sidewalk | 2 tiles, 64 | 2 tiles, 64 |
| road | 2 tiles, 64 | **3 tiles, 96**; the yellow line down the middle of the middle tile |
| lane width; lane middle from the curb | 32; 16 (a tile centre) | **48; 24** (8 px off the tile centre, toward the line) |
| the step of the lattice (block 8 + street) | 14 tiles, down the map | **15 tiles, across the map** |
| a junction box | | 7 × 6 tiles, 224 × 192 |
| the map | 160 tiles high | **172 tiles wide** (5504 × 5120 px, 7.5% more tiles) |
| crossing the road at `WALK_SPEED` 92 | 0.70 s | **1.04 s** |
| walking a block and its street | 4.9 s (going up) | 5.2 s (going across) |

The main road is a street running up (`GroundTiles._crossing_variant()` says only the vertical corridor answers
`MAIN` today), so at Q the main road's carriageway is 96 too.

## 3. The city

### 3.1 One width becomes two

The lattice is one modulo today: `CityMap.period()` (block plus street, 14), `CityMap.corridor_offset(coordinate)`,
`map_tiles()`, `block_rect()`, the junction rects, `kerb_beside()`, `street_middle_beside()`, and the constants
`Tuning.STREET_WIDTH` (6) and `SIDEWALK_WIDTH` (2) read directly. **61 files under `src/` read them, at 323 places**,
and 120 files under `tests/` and `tools/`
(`rg -c "corridor_offset\(|CityMap.period\(\)|STREET_WIDTH|SIDEWALK_WIDTH|ROAD_OFFSETS|SIDEWALK_OFFSETS|lane_centre\("`).
Every one of those calls already knows which axis it means (it passes `tile.x` or `tile.y`), so the change is the
same at each: it says which.

- **`Tuning`** holds two street widths, the street running across's (6) and the street running up's (6 in the first
  pull request, 7 in the second), and the one sidewalk width (2). `STREET_WIDTH` as a bare constant goes, so a reader
  left behind fails to parse rather than reading the wrong axis.
- **A `StreetSection` per direction** (data layer, a pure value made once from those constants): its width in tiles,
  its two sidewalk bands, its road band, the middle of each lane in px from the corridor's start, the yellow line, the
  two curbs. `CityMap` (model) answers `section(vertical)` and keeps the lattice's static functions with an axis:
  `period(vertical)`, `corridor_offset(coordinate, vertical)`, `map_tiles()` from both. Everything that does arithmetic
  on `STREET_WIDTH - SIDEWALK_WIDTH` today asks the section instead, so the arithmetic lives once
  (**designing-classes**, "a fact derived from stored data lives in one object").
- **`CrowdLanes`** reads its lanes from the section. Today a lane is a tile offset whose middle is the tile's centre
  (`ROAD_OFFSETS` [2, 3], `SIDEWALK_OFFSETS` [0, 1, 4, 5], `lane_centre()`). On a street running up at Q the two
  lanes are the tiles at offsets 2 and 4, their middles 24 px from their curbs, and offset 3 holds the line. A lane
  keeps its tile (what `GroundShape.tiles_under()` records and the crowd asks of a body) and takes its middle from the
  section; the walkers' lanes are [0, 1, 5, 6] there and a precinct's [0 .. 6].
- **Everything that spans a street takes its width from the street it stands across**: `ROADBLOCK_REACH` (half of one
  sidewalk and the road: 64 across, 80 up), `CLOSING_ROADBLOCK_REACH` (half the street: 96 and 112), the one-piece
  seals written as `GroundShape.band(96.0)` (`fallen_tree`, `burst_water_main`, `works_fence`, `collapsed_frontage`,
  `car_accident`), `RoadClosure`'s width (`road_closure.gd`, "reads this rather than `Tuning.STREET_WIDTH`"), and the
  checkpoint boom's picture. A row's shape is fixed data today; a row that spans the street takes its reach from its
  stance (`BodyStance` already knows whether it lies across a street running up), so a band of 96 does not become
  two copies on a street of 224 (`SealPlanner.positions_across()` would lay `ceil(224 / 192)` = 2 of it).
  `positions_across()` itself already reads the segment's own width, so the barricade (62, two copies), the region
  wall's discs and the door's three bodies (two huts and the gate) respread by themselves: on a street of 224 the
  door's three bodies of 32 leave gaps of 16, under her 28, and the door still shuts.
- **The traffic's fairness numbers are asked per direction**: `Tuning.carriageway_width()` and
  `required_horn_time()` take the direction (section 4).
- Others that read the step: `Tuning.EVENT_DRAW_AHEAD` (the larger step, 480), `signal_travel_seconds()` (along the
  main road's own axis: unchanged at 14), `StreetTrees.STREET_TREE_PIT_SPACING` (along the street's axis),
  `CityMap.OUTSIDE_DEPTH_TILES`, the far-sidewalk hint (`FarSidewalk.LANE`, one tile), `WayBack`, the opening shot,
  the developer's route lines and the run log's map.

### 3.2 A street of seven tiles is odd, and what that breaks

`ReachabilityGrid` counts in cells of two tiles, and its header says two was chosen because it divides 8, 6 and 14 so
that "every cell is wholly street or wholly block". With a step of 15 across, every other corridor starts on an odd
tile and cells straddle a curb. **The probe** (`probes-opus/odd-street-width.md`: main with streets of 7 tiles on both
axes, eight city and route suites run):

- `test_reachability_grid` passes over its seeds: `flood()` still agrees with `CityMap.walk_field` tile for tile. A
  cell holds one node per 4-connected part of its walkable tiles, so a cell half street and half building is still
  contracted exactly. The header's sentence is a convenience the grid does not rest on, and is corrected.
- `test_routes_closures_a`, `test_routes_lattice` (no one street cuts off all the calm), `test_blocks` (no purpose
  change moves a walkable tile) and `test_street_network` pass.
- `test_generator`: 617 failures of two kinds only. **601 alleys** no longer start on an even tile:
  `CityGenerator._alley_rect()` rolls an even offset *from its lot*, which made an alley one cell wide only because
  every lot started on an even tile. The fix rolls an offset that lands the alley on an even tile of the map. **16
  monument footings** (2 × 2) can no longer stand at the exact centre of a square 23 tiles wide (8 + 7 + 8); the fix
  stands one half a tile off, and the test asks for the centre within half a tile.
- `test_city_map` stops on a scene recipe: an authored recipe's tiles are a seeded city's (section 3.3). At width 6
  the same suite passes (157 checks).

Both fixes go in the first pull request, where they change nothing (every lot still starts on an even tile at 6 and
6), and a generator test on a lattice of 7 holds them.

### 3.3 The map, saves and the authored scenes

- **The map is 172 by 160 tiles**, the same 11 by 11 blocks of 8. A run's seed builds another city, so
  `GameSave.FORMAT_VERSION` goes from 3 to 4 and a saved run is dropped (the task allows it). It goes up again in the
  third pull request, which changes what the dawn places for a seed.
- **The 26 scene recipes** under `scene-recipes/` are tiles and pixels of seeded cities (`task-09-crossing.json` names
  tile 108, 49 and cars at x 3664). Each is drafted again on the new lattice with `tools/scene-draft.sh` in the same
  pull request, or the scene suites fail on them.
- The densities are per location (`PlacementDensity`) and the crowd is per field (**balance**), so nothing is
  converted; what a day places is measured again (section 8).

### 3.4 Junction boxes, crosswalks, signals and the amber

- **A junction box** is the two sections crossed: 7 × 6 tiles where a street running up meets one running across.
- **The ground's pictures**: sidewalk, road and zebra tiles repeat and fill any whole number of tiles. New: a road tile
  with the yellow line down its middle (and the main road's double line), and the main road's dotted crossing over
  three road tiles (`GroundTiles._road_variant()` and `_crossing_variant()` read the section's line tile rather than
  `first` and `second`).
- **The precinct's posts** (`CityMap.BOLLARD_SPACING` 14, every gap narrower than her) are laid over the road band, so a
  road of 96 gets more posts by itself.
- **Signals.** The cycle is built along the main road (`signal_travel_seconds()`), which runs up, so it stays 17.1 s.
  The side street's green (5 s) has to let her cross the main road's carriageway with the doubled margin:
  96 × 2 / 92 = 2.09 s. Kept.
- **The amber is a clearance** (**crowd-traffic**): a car too close to stop has to be out the far side before the
  other arm goes. Nothing checks it today; at Q it binds. From the stop point (`CAR_STOP_LINE_SETBACK`, the car's
  centre before the paint) through the box to the car's tail, at the slowest cruise (`CAR_SPEED.x`, 130): today
  34 + 192 + 26 = 252 px, 1.94 s, under the 2.0 s amber; at Q with today's cars across a box 224 long,
  34 + 224 + 26 = 284 px, 2.18 s; with real-size cars (section 4: setback 52.3, half-length 44.3), 320.6 px, 2.47 s.
  **`SIGNAL_AMBER_SECONDS` goes to 2.5**, which leaves the main road's green at 17.07 − 5 − 2 × 2.5 = 7.07 s (8.07
  today), and `tests/test_tuning_fairness.gd` gains the relation per direction.

### 3.5 Every guarantee of **city**, and how each is checked

All of them are properties of a generated map searched as it is, so none is restated; they run on the new lattice.
Each pull request that moves geometry runs the full suite, and the second and third run the sweeps on main and on
the branch.

| guarantee | held by |
|---|---|
| the lattice fixed; no purpose change moves a walkable tile | `tests/test_blocks.gd` |
| every walkable tile reachable; the calm areas, the home, the station, day 12's park | `CityGenerator.validation_problems()`, `tests/test_generator.gd` over 200 seeds |
| no building one tile high | `tests/test_generator.gd`, `tests/probes/no_one_tile_buildings.gd` (whose fingerprints also show the first pull request moved no tile) |
| two calm areas reachable through every closure, checked before accepting | `tests/routes_closures_rig.gd` (`test_routes_closures_a`, `_b`, `_c`) |
| no one street cuts off all the calm (route redundancy, a max flow) | `tests/test_routes_lattice.gd` |
| every route search takes `blocked_segments()`; closures only through `ClosurePlanner` | `tools/check_closure_writers.py`; no new writer is added |
| the narrow targets of days 9, 12 and the last night | `tests/test_resistance_reach_narrow.gd`, `tests/test_resistance_sent_places.gd` |
| the street outside the home never closed | as today; the home's notch is a fact of its block |
| one main road, two precincts, every reader agreeing | `CityMap.street_kind`, `GroundTiles`, `CrowdLanes`, `City.decay_multiplier`, `TrafficSignals.has_lights()`, all reading one section |

## 4. The traffic (**crowd-traffic**)

**The car's body is its footprint, seen through the view.** The strike box, the horn and the caret share one box today
(`CAR_STRIKE_HALF_LENGTH` 26 forward, `CAR_STRIKE_HALF_WIDTH` 14 either side, the same whichever way it drives). At real
size it is the front half of the footprint, worked out in the real ground: her offset from the car's centre has its y
divided by 0.643, the heading likewise, and the box is 44.3 forward and 23.4 either side. On a street running across
that is 44.3 forward and 15.0 either side on the screen; on one running up, 28.5 forward and 23.4 either side.
`CarStrike.hits()` stays a pure function of centre, heading, speed and where she stands, with the mapping added, and
**the rear half stays safe**. During a turn the same mapping is exact for any heading.

**The horn has to let her walk the carriageway she stands on with the doubled margin.** Across, 64 × 2 / 92 = 1.39 s,
and today's `CAR_HORN_TIME` 1.6 holds. Up, 96 × 2 / 92 = 2.09 s. **The horn becomes a time per direction of the street
the car drives along: 1.6 across, 2.2 up.** One horn of 2.2 everywhere was weighed and not picked: it would make the
horn on every street running across sound 0.6 s earlier, a noise change the player left for later.
`Crowd.CAR_HORN_SIGHT` (296) has to be at least the fastest car's warning distance, 185 × 2.2 = 407, and goes to 408.
The patrol car, the fire engine and the unmarked van warn `CAR_HORN_TIME` of their own travel and take the same value
per direction (`VehicleSpec`, `EventCarDriving`). `tests/test_tuning_fairness.gd` checks each direction.

**What follows the car's size** (all in the fourth pull request):

- `CAR_GAP_MIN` (66, "a car's own length plus a nose") becomes the footprint's length along the lane plus the same
  14 px nose: 102.5 across, 70.9 up. `CAR_HEADWAY_TIME` 0.85 s is 110 px at 130, above 102.5, and the relation in
  `tests/crowd_rig.gd` (the headway longer than the braking time) is unchanged.
- `CAR_STOP_LINE_SETBACK` (34, half-length 26 + 8) becomes the half-length along the lane + 8: 52.3 across, 36.5 up.
  `CAR_ZEBRA_SIGHT` and `CAR_JUNCTION_SIGHT` (200) still exceed the braking from 185 (53.5) plus the setback.
- `CarStrategy.FIGURE_WIDEST` (how much of a figure counts across a lane) and `TURN_ROOM_MARGIN`
  (`TILE_SIZE − 2 × CAR_STRIKE_HALF_WIDTH`, 4 px today) are taken from the footprint: in a lane of 32 across a car of
  30.1 has 1.9 to spare, in a lane of 48 up a car of 46.7 has 1.3. The study's "two cars' ground touching the line" is
  exactly this.
- **Turns.** `CarTurn` builds one arc tangent to both lanes, its radius set by where the lane it joins lies; that stays
  a quarter turn whatever the two roads' widths. The arc is built in the real ground: a circle there, an ellipse on
  the screen (its y radius 0.643 of its x radius). In the real ground a lane middle is 24.9 from its curb across
  (16 / 0.643) and 24 up, and the two lanes of a road are 49.8 and 48 apart, so the near arms and the about-faces
  have radii of 24 to 24.9 and the far arms 72 to 74.6. **`CarTurn.CAR_TURN_RADIUS_MIN` becomes 24, in the real
  ground**, over the real car's half width of 23.35, so every turn the lattice asks fits and none is a pivot. Kept on
  the screen as today, the about-face on a road of 64 would be a 16 px semicircle, under the car's half width of 23.35
  when it faces up, and **every car on a street running across would be refused its about-face**. `CAR_TURN_SPEED` 60
  is measured along the arc in the real ground, and the relation in `tests/test_turns.gd` (the lateral acceleration
  under `CAR_BRAKE`) is checked at 24.
- **"Nothing enters a junction box it cannot leave"**: the room past the box is measured with the new `CAR_GAP_MIN` per
  direction.
- **Capacity.** A lane of a street running across holds 448 / 102.5 = 4.4 cars a block (6.8 today); up, 480 / 70.9 =
  6.8. The crowd's car count (`CROWD_CARS_PER_ACT`, `ARTERIAL_BUSYNESS`) is not changed; the fourth pull request
  measures, as **balance** asks, the safe gaps, the mean wait at the curb, the mean speed and the stopped fraction on
  the main road and on an ordinary street of each direction, on main and on the branch. A jam on the streets running
  across is a finding for the player's noise decision, not a number this plan moves.
- **Separation stays positional** (`Crowd.space_out_the_traffic()`), and **nothing appears in her view**: a car is
  recycled out of sight, so the crowd field's edge has to clear `Tuning.OUT_OF_SIGHT` (420) by the drawn half-length of
  the longest vehicle; `tests/test_no_pop_in.gd` is run.

**The lethal carriageway's fairness**: the painted carriageway is wider on the streets running up and is still painted
curb to curb; the horn covers its width per direction; the main road's side green covers its 96; the dark spine on the
last night falls back to the horn, which is 2.2 there. Every relation lives in `tests/test_tuning_fairness.gd` and
fails the suite.

## 5. The vehicles, every one

| vehicle | in the game today | its body today | at real size | goes to real size in |
|---|---|---|---|---|
| crowd car | a drawing in five views (`art/crowd/car_*`, side 52 × 30); a model exists (tiny-badger) | strike box 52 × 28 | footprint, section 4 | the fourth |
| taxi | being added, rendered from the crowd car's model (feature-taxis-in-the-traffic) | the crowd car's | the crowd car's | the fourth |
| police car (`police_patrol`) | a drawing; the model drives on #2267 | capsule 9 + 12, moving | 82.8 × 46.7 | the sixth |
| fire engine (`fire_truck`) | a drawing (`art/events/fire_engine*`); model on a branch | capsule 16 + 13 | 111.3 × 53.2: 34.2 deep in a lane of 32 across, 2.6 over each side of its lane of 48 up | the sixth |
| unmarked van (`abduction`) | a drawing; model approved (tiny-moose) | capsule 10 + 13 | measured at the build | the sixth |
| army truck (`military_convoy`) | a drawing; model approved (tiny-hawk, #2326) | disc 26, moving | measured at the build | the sixth |
| delivery van and truck (`delivery_van`) | a drawing; both models approved | disc 22 at the curb | 85.9 × 50.2 | the fifth |
| ice cream van | a drawing; model #2318 | disc 24 at the curb | 85.1 × 49.4 | the fifth |
| repair van, three kinds | a drawing; model #2316 | disc 24 at the curb | about 50 wide without its site; the site behind it on a street running up | the fifth |
| riot van (`night_raid`) | a drawing; model approved (crisp-lynx) | disc 44 on the band's middle | measured at the build | the fifth |
| the moving vans (`moving_van`) | a drawing; model #2327 | capsule 4 + 24 at the curb | measured at the build | the fifth |
| backing truck (`reversing_lorry`) | a drawing; model #2328 | disc 28 against the building | 110 × 49.4 | the fifth, after the question for the player |
| burnt-out cars (`burnt_out_car`) | a drawing; model approved (sandy-wombat) | capsule, across the street | the crowd car's | the seventh |
| the crash (`car_accident`, and the closure `CRASH`) | drawings (`art/closures/crashed_car*`, `car_accident*`); model on #2342 | two discs of 14 | the crowd car's, laid again | the seventh |
| roadblock, both | barriers drawn in segments | a band across the street | the barriers stay; any vehicle in its picture scales | the seventh |

**Where a picture is still a drawing when its turn comes, the drawing is drawn at 1.9, and the model replaces it when
its own entry puts it in** (brisk-toad, rosy-kestrel, quiet-bunny, sunny-trout). A model that goes in after the size is
rendered at 1.9 from the start. The wheels, the long shadows and the door a man gets out at follow the size, read from
the model's footprint and its door.

**What blocks is the footprint, which is the entry velvet-magpie's own box.** velvet-magpie cuts a model just above her
height and lays what is left on the floor, and found "a plain box as long and as wide stands for each outline to within
13%" for the vans, the police car and the crowd car. The player has since said of vehicles "again only consider
bounding boxes / foot prints" (inbox #2336). So the vehicles' bodies are boxes from the models, built here first, and
velvet-magpie's comparison goes on for what is not a vehicle (the pedestrian, the mother, the things).

**Each vehicle's footprint is written once**, in one table on the data layer (`VehicleFootprints`): long and wide in
the real ground, with the model and the script that measured it named beside each line, and the box on the game's
ground worked out from the heading (section 2). The rows, the crowd's cars, the shadows and the men's doors ask it, and
nothing writes a second copy.

## 6. Bodies on the sidewalk: the player's rule, every body, today and after

**The rule** (inbox #2336, the three additions): a body that shuts a sidewalk leaves under 28 toward the curb and under
28 toward the house; a vehicle stands flush at the curb where that leaves under 28 toward the house, and centred
otherwise. The 8 px from the curb is gone.

**Why the dawn and the street could disagree, and how this plan closes it.** The dawn reads a sidewalk as shut by
tiles: a tile is taken when its centre (16 or 48 from the curb) is within the body's reach plus her 14
(`RouteSidewalkRule.closes_a_walked_sidewalk_band()`, which `OneSidewalkOpenRule` and the placement suites ask). On the
street she passes wherever 28 is left. For a body covering `a` to `b` from the curb, the two part only for `b` in
[34, 36] or `a` in [28, 30] (`sidewalk_gaps.py`). Nothing stands there today. But the dawn reads every body as a disc
of its whole reach (`EventPlan.blocking_radius()`): a capsule as the disc round it, and a real-size van's footprint,
85.9 × 32.3, as a disc of 46 that would take the near lane of the road beside it. **So the dawn's readers ask the
body's pieces where they stand** (`BodyStance.pieces()`, `StandingPiece`, `GroundShape.distance_to_spine()`, already
exact for a disc, a capsule and a box), not `blocking_radius()`; the disc stays only for a catch
(`catch_shuts_within()`), which is a disc. The readers: `OneSidewalkOpenRule`, `RouteSidewalkRule`'s list of bodies,
`EventScheduler.block_a_disc()` and its callers (`RuledRoadblockGround`, `RouteGroundRule`, `MainRoadOpenRule`,
`DayReach`), `SealPlanner` (its three reads of `blocking_radius()`), and the café branch's new `SharedGroundRule`.

**Every body that stands on a sidewalk** (`probes-opus/sidewalk_gaps.out.md`; px from the curb, the sidewalk 0 to 64).

Today, both kinds of street alike:

| body | covers | left at the curb | left at the house | the dawn reads | she finds |
|---|---|---|---|---|---|
| `delivery_van` (disc 22 at the curb) | −6 to 38 | 0 | 26 | shut | shut |
| `repair_van`, `ice_cream_van` (disc 24 at the curb) | −8 to 40 | 0 | 24 | shut | shut |
| `skip` (disc 22 at the curb) | −6 to 38 | 0 | 26 | shut | shut |
| `moving_van` (capsule, 24 across, at the curb) | −8 to 40 | 0 | 24 | shut | shut |
| `food_cart` (disc 14 at the curb) | 2 to 30 | 2 | 34 | open | open |
| `reversing_lorry` (disc 28 against the house) | 20 to 76 | 20 | 0 | shut | shut |
| `cafe_tables`, `market_stall` (24 across, on the middle) | 8 to 56 | 8 | 8 | shut | shut |
| `construction`, `scaffolding` (32 across, on the middle) | 0 to 64 | 0 | 0 | shut | shut |
| `night_raid` (disc 44, on the middle) | −12 to 76 | 0 | 0 | shut | shut |
| `checkpoint_hut` (disc 32, on the middle) | 0 to 64 | 0 | 0 | shut | shut |

After, the vehicles by their footprint (the rest are not vehicles and keep their size and their place):

| vehicle | street running across: stands, covers, left each side | street running up: stands, covers, left at the house |
|---|---|---|
| delivery van and truck | centred, 15.9 to 48.1, 15.9 and 15.9 | at the curb, 0 to 50.2, 13.8 |
| ice cream van | centred, 16.1 to 47.9, 16.1 and 16.1 | at the curb, 0 to 49.4, 14.6 |
| repair van, the van alone (about 50 wide) | centred, about 16 each side, its site beside it along the street | at the curb, about 14; its site behind it along the street (the study: van and site side by side are 81, over the 64) |
| riot van, `night_raid` (measured at the build; about the delivery truck) | centred, about 16 each side | at the curb, about 14 |
| each moving van (measured at the build) | centred, about 16 each side | at the curb, about 14 |
| a parked car or police car, were one to stand there | centred, 17.0 each side | at the curb, 17.3 |

Every vehicle at Q is centred on a street running across (its depth there is 30 to 34, which at the curb would leave
30 to 34 toward the house) and stands at the curb on a street running up (46.7 to 53.2 wide). The skip stays at the
curb (26), the food cart stays a body she walks past (34), and the café, the stall, the works, the scaffolding and the
huts stay where they are.

**The backing truck at real size** stands across the sidewalk with its rear at the wall: on a street running across,
110 × 0.643 = 70.9 from the wall, so 6.9 over the road and short of the near lane's middle (16): no lane is shut. On a
street running up, 110 from the wall, so 46.2 over the road and over the near lane's middle (24): the crowd's cars of
that lane stop and turn round at it, as they do at any body in their lane. Whether it stands so, or along the street
like the others, is the player's (the question at the end).

**The crash keeps its lanes.** `car_accident` is solid only where its two cars are and leaves a walker-wide lane at each
side, where `CAR_ACCIDENT_INTENSITY` stands so that she does not walk past (**city**, "A closure is silent"). At real
size its two cars are laid again from the new picture so that each side's lane is still one walker wide, at least 28
and under 56, on both kinds of street, with the field over it.

**How a test holds it** (new, in the third pull request; **writing-tests**): `tests/test_sidewalk_bodies.gd` stands
every catalogue row that stands on a sidewalk with a solid body, and the seals' bodies, on the street fixtures that
already exist (`tests/east_west_street.gd`, `tests/north_south_street.gd`), at every place its row may stand it, through
`BodyStance`, and checks:

- the dawn's reading of the band (`closes_a_walked_sidewalk_band()` asked with the body's pieces) is "shut" exactly when
  its footprint leaves under 28 toward the curb and under 28 toward the house, and its edges lie outside the two
  windows where the readings part ([34, 36] and [28, 30]);
- a vehicle that parks stands where the rule puts it, and shuts the sidewalk;
- the crash leaves a lane at each side of at least 28 and under 56, its field over each.

The rows are data and the fixtures are the suite's own streets, so it mocks nothing.

## 7. Events that sit in or across a street

- **Roadblock and closing roadblock**: their reach from the section (section 3.1); the barrier picture is drawn in
  repeating segments (`events/roadblock_segment`, `_vertical`, `_end`) and fills any width. `OneSidewalkOpenRule` keeps
  reading the open roadblock's band as taking its own sidewalk and the road and leaving the far sidewalk whole (inbox
  #747 in woolly-penguin; inbox #1465 in spry-plover).
- **Closures** (`RoadClosure`, by tiles and exact): roadworks, fallen tree, crash, cordon, rubble, park, crane. Their
  tiles follow the street. The pictures drawn to one street's width (`art/closures/roadworks.svg`,
  `roadworks_vertical.svg`, `fallen_tree*`, `crashed_car*`, `rubble*`, `crane*`) get a version for the street of 224.
- **Seals that span a street** (`fallen_tree`, `burst_water_main`, `works_fence`, `collapsed_frontage`, `car_accident`):
  one piece of half the street (96 across, 112 up), and pictures for 224. A band of 96 on a street of 224 would leave
  16 at each house, under 28, so the street would still be shut, but drawn 32 short of it; "solid at the width it is
  drawn" (**events**) asks for the picture.
- **The checkpoint** (the door): two huts of 32 on the sidewalks and the gate's boom across the road; on a street of 224
  `positions_across()` spaces them with gaps of 16, shut. The boom is drawn 79 long post to post for a road of 64; on a
  road of 96 its arm is lengthened in the picture and its body (`CHECKPOINT_BOOM_HALF_SPAN` 20 + 12) is kept, the gaps
  being under 28 either way.
- **Crowds in the road**: `protest` (a band of 55, 110 long) still covers a crossing of 96; `firefight` (a band of 30,
  60 long) leaves 18 at each side of a crossing of 96, under 28, so shut as today but drawn narrower than the crossing.
  Neither changes size; the second is noted for its picture.
- **What drives in the road**: the police car, the fire engine, the unmarked van and the army truck keep the crowd car's
  contract (**events**, `references/event-cars.md`): the strike box from their footprint as in section 4, the horn per
  direction, giving way where the crowd's cars do. The unmarked van's man gets out no nearer her than his least gap,
  measured from the van's real side (`PursuitSpec.least_gap_beside_her()`).

## 8. Balance numbers that rest on the street's width, and the noise

**Moved by this plan** (each in a commit that regenerates `docs/COSTS.md` and reads its diff, **balance**):
`CAR_HORN_TIME` per direction (1.6 and 2.2), `Crowd.CAR_HORN_SIGHT` 408, `SIGNAL_AMBER_SECONDS` 2.5, and the car's body
numbers of section 4. **Measured, not converted** (**balance**, "Never derive a density"): what a day places
(`tests/probes/placement_cells.gd`, `placement_rows.gd`: placed per day, live inside the stream radius, on screen at
once, met on a route) on main and on the branches of the second and third pull requests, since one more road tile on
every street running up, and a dawn that reads bodies by their shape, both change what the rules refuse; and the
crowd's traffic, in the fourth.

**Touched and not moved: the noise, which the player settles after the sizes** (inbox #2336). Listed so that decision
starts from it:

- The cars' fields are measured from a car's centre (`CAR_INNER_RADIUS` 38, `CAR_OUTER_RADIUS` 104); a real-size car is
  44.3 from centre to nose across, so the inner radius lies inside its own body there.
- On a street running up the lane middles move from 16 to 24 from the curb, so a car is 8 px further from the sidewalk;
  on the main road that is the spine's whole stream of traffic.
- The horn on a street running up sounds 2.2 s ahead instead of 1.6 (fairness requires it), so a horn is heard sooner
  there; its loudness (`CAR_HORN_INTENSITY` 18, its radii 45 and 132) is unchanged.
- The café's field reaches 64 so that "across" begins at the centre line (`_cafe_tables()`); on a street running up the
  line is 80 from the sidewalk's middle, so the café bills nobody in the far half of the road there.
- The ground's decay multipliers (`City.decay_multiplier()`) are per tile, and a street running up has one more road
  tile.
- The crowd's car count against a lane that holds 4.4 real-size cars a block across.

## 9. Tests that pin today's widths

- **120 files under `tests/` and `tools/`** read the lattice's constants; the first pull request rewrites each to the
  axis it means, mechanically.
- Literal widths: 192 in 4 test files, 160 among 35; each is read for whether it states a relation (kept, restated per
  direction) or asserts a setting (**balance**: a test never asserts what a setting is), which goes.
- Relations restated per direction: `tests/test_tuning_fairness.gd` (the horn, the horn's watch, the side green, and the
  amber, new), `tests/test_turns.gd` (the arc's radius against the car's half width, in the real ground),
  `tests/crowd_rig.gd` (headway against braking), `tests/test_events_catalogue.gd`
  (`_test_a_spread_body_fits_the_ground_it_stands_on`, `SIDEWALK_SPREAD_MAX` unchanged at 32).
- New: `tests/test_sidewalk_bodies.gd` (section 6); a generator sweep on a lattice of 7 for the alleys and the footings
  (section 3.2); a `StreetSection` suite (each lane's middle is the middle of its half of the road, the line is the
  road's middle, the sidewalks are 64).

## 10. The order of pull requests

Each is one mechanism, merges green and holds every guarantee above. A release waits for the player's go-ahead as
always, and this plan proposes none before the seventh.

1. **The lattice asks its width per direction** (city, crowd-traffic). `StreetSection`, the axis on every reader,
   everything that spans a street taking its street's width, the horn and the carriageway per direction, the alley and
   footing fixes, the amber's relation in the fairness suite (2.0 still holds, 1.94 s). Both widths 6. *She sees:*
   nothing. *Evidence:* the suite green, and `tests/probes/no_one_tile_buildings.gd`'s fingerprints the same on main
   and the branch over its seeds: the same city for every seed. The biggest diff of the seven, and the only one nobody
   needs to look at in the game.
2. **Streets running up are seven tiles** (city, crowd-traffic). The width 7, the road tile with the line in its middle
   and the main road's, crossings over three tiles, lanes 24 from the curb, junctions 7 × 6, the map 172 × 160, the save
   format 4, the 26 scene recipes drafted again, the closures' and seals' pictures for 224, the horn 2.2 up and its
   watch 408, the amber 2.5. *She sees:* the streets running up and the main road a tile wider, with today's cars and
   vans in wider lanes; everything else as today. *Stays today's size:* every vehicle. *Measured:* placements on main
   and the branch; `docs/COSTS.md`.
3. **A body is its footprint, and the dawn reads the footprint** (events, city). `VehicleFootprints` at today's size
   (× 1.0), the vehicles' bodies as boxes on their heading, the rule of where a parked vehicle stands (at today's size a
   delivery van is 26.4 wide and 17 deep across, so it is centred both ways, leaving 23.5 across and 18.8 up), the
   dawn's readers asking the pieces, the save format 5, `tests/test_sidewalk_bodies.gd`. *She sees:* the parked vans in
   the middle of the sidewalk instead of at the curb, shutting it as before. *Stays today's size:* every picture and
   every body. *Measured:* placements on main and the branch.
4. **The crowd's cars and the taxis at real size** (crowd-traffic). The view's 0.643 for vehicle shapes, the pictures at
   1.9 (wheels, long shadows), the strike, horn and caret box from the footprint, `CAR_GAP_MIN`, the setback,
   `FIGURE_WIDEST`, the turns in the real ground with a least radius of 24, the junction's room, the margin against
   pop-in. *She sees:* real-size traffic, two cars filling a road to the line, among the events' vehicles still at
   today's size. *Measured:* the traffic, as **balance** asks.
5. **The vehicles parked at the curb at real size** (events). The delivery vans, the ice cream van, the repair vans with
   their site behind them on a street running up, the riot van, the moving vans, and the backing truck as the player
   chooses; their footprints at 1.9 and where each stands. *She sees:* each parked vehicle at real size, at the curb on
   a street running up and centred on one running across, shutting its sidewalk. This is where the player's rule is
   seen.
6. **The vehicles that drive at real size** (events). The police car, the fire engine, the unmarked van, the army truck:
   footprints, strike boxes, the horn per direction, the men's doors moved out with the van's side. *She sees:* the
   events' vehicles beside the traffic at one size.
7. **The scenes that shut a street at real size** (events, city). The crash with its lanes kept, the burnt-out cars, any
   vehicle in a roadblock's picture. *She sees:* the whole game at one size; from here a vehicle is judged.

## 11. The running branches it meets

| branch | meets | how |
|---|---|---|
| parked-along, feature-parked-along-the-street (gentle-plover; uncommitted in its worktree) | the first and the third | merges before the first. The first then converts its new `CrowdLanes.way_beside()` (which reads `ROAD_OFFSETS`), and the third builds the footprint box on the heading it gives a parked vehicle; its "the body stays its own shape" is what the third changes. |
| taxis, feature-taxis-in-the-traffic (busy-koala; uncommitted) | the fourth | merges before it; the fourth renders the taxi at 1.9 with the crowd car. |
| café tables, feature-gentle-squirrel-cafe-ground (uncommitted) | the third | merges before it; its new `SharedGroundRule` reads `blocking_radius()` plus her radius and is converted with the dawn's other readers. |
| police car #2267 (feature-brisk-toad-police-car) | the sixth | merges whenever it is ready, at today's size; the sixth renders it at 1.9 through its `ModelledVehicle`. |
| parents #2311 (feature-golden-magpie-parents) | none | her body (`PLAYER_BODY_RADIUS` 14, the 28 this plan rests on) is unchanged on it; the pictures of the fifth to the seventh use the modelled parents if it has merged. |
| men out of vehicles #2341 | the third and the sixth | not judged before the sizes (inbox #2336): it stays open and is rebased after the sixth, its doors read from the van's footprint, its clips cut again at real size. |
| crash #2342 | the seventh | the arguing has the player's yes as an animation (inbox #2343); it goes in with or after the seventh, its drivers beside real-size cars, its clips again at real size, on the pull request. |
| repair van #2316, ice cream truck #2318 | the fifth | models, rendered at 1.9 when they go in; the repair van's site behind it on a street running up (`places-at-q.png`). |
| moving vans #2327 | the fifth | "another look later once we settle the size" (inbox #2336): rendered at 1.9 and shown again after the fifth. |
| backing truck #2328 | the fifth | the question for the player decides how it stands. |

## 12. What this plan needs from the camera design

Nothing. A street running across stays 192 from house to house, and the study's `whole-screen-q.png` shows both its
sidewalks whole with today's camera on her; a street running up is 224 of the screen's 640. One fact for that design: a
tall vehicle on the far sidewalk of a street running across draws its roof toward the top of the screen while she walks
the near sidewalk, and at real size the tallest (the ice cream van, 46.5 high at today's size) may reach past it; the
fifth pull request measures it from the pictures and hands the number to the camera's design.

## For the player

**How does the backing truck stand at real size?**

The truck that backs into a yard stands across the sidewalk today, its rear against the house wall, because it is
backing in and has to meet the building (PLAYTEST-07). You said parked vehicles stand along their street, and whether
that includes this truck is still open (the entry gentle-plover). At real size it is 110 px long. On a street running
across the screen the view shortens it to 71, so it shuts the sidewalk and reaches 7 px into the road, short of the
lane, and the cars drive past as today. On a street running up it reaches 46 px into the road, over the middle of the
near lane, so the cars of that lane stop at it and turn round, as they do at anything standing in their lane.

- **Across the sidewalk, backing in, on both kinds of street** (my pick). It stays the truck that backs into a
  building. On a street running up it also closes one lane to the traffic along that stretch, which looks right for a
  truck backing in, and changes where that street's cars go.
- **Along the street, like every other parked vehicle.** It shuts the sidewalk the same way and never reaches the lane,
  but it is no longer a truck backing into a building, and its picture changes to a truck parked at the curb.
