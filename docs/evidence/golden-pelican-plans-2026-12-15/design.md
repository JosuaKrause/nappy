# Real-size vehicles on Q's streets: the plan (Fable planner)

Read against main at 26f9d0cb7. Numbers are measured by the two probes in `probes-fable/`
(`bodies_today.gd`, run headless on a scratch export of main; `numbers.py`) or read from the code,
and each says which. Nothing here is built.

## 1. In short

- **The city gets a width per direction, in whole tiles.** A street running up the screen is 7 tiles
  (sidewalk 2, road 3, sidewalk 2), a street running across stays 6. The map is 172 by 160 tiles
  (5504 by 5120 px), the blocks stay 8 by 8, a junction is 7 by 6.
- **One object owns the lattice's arithmetic** (`StreetLattice`, new), and `Tuning.STREET_WIDTH` is
  deleted, so every one of today's readers (343 hits in 70 files under `src/`, 968 in 150 files
  under `tests/`) fails to parse until it names its direction. That is why this way is picked over
  the alternative that keeps the tile grid and stretches two columns (section 3.1).
- **The route search keeps its cells**: a cell is still one band wide, so the road's cell on a street
  running up is 3 tiles wide and 2 high. A period is 7 cells on both axes before and after, so the
  city in cells is the same graph as today.
- **A lane is the lattice's, not a tile offset.** On a street running up a car's lane is 48 wide and
  its middle is 24 from the curb, inside a tile and not on a tile's middle.
- **A vehicle's ground is measured from its model and depends on its heading**: the camera shows
  ground running away from it at 0.643, so the crowd's car stands on 88.5 by 30.1 heading across
  the screen and on 46.7 by 56.9 heading up. One object (`VehicleFootprint`, new) answers that, and
  the strike box, the horn's box, the gap in a queue, the stop line and a parked vehicle's solid
  body all read it.
- **A parked vehicle's body is its footprint, a rectangle, placed by one rule**: at the curb where
  that leaves less than 28 to the house, otherwise in the middle of the sidewalk. A suite stands
  every sidewalk-blocking object on both kinds of street and fails a gap of 28 or more.
- **Ten pull requests**, five of which change nothing the player sees and make the sixth, the flip
  to 7 tiles, a change of four numbers. Saved runs are dropped at the flip.

## 2. What the player decided, and how it is read here

All in inbox #2336 and #2343 (`uv run python tools/inbox.py show 2336`).

| The player | Built as |
|---|---|
| Real size beside people, 1.9 times | Every vehicle's model is rendered at 1.9; no picture is enlarged |
| Only footprints count; a roof may be drawn over the curb, the sidewalk or the other lane | A vehicle's solid body, its strike box and its place in a lane are its footprint (the box round its tires on the ground, as the camera shows it); the picture's height is drawn over what lies behind |
| The road is two cars' footprints and the yellow line, no margin | Road 64 across (2 x 30.1 + 4 = 64.1), road 96 up (2 x 46.7 + 4 = 97.5) |
| The sidewalk is a van's footprint plus a margin too small to walk past | Sidewalk 64 everywhere |
| Placement logic and blocked paths stay the same; noise is settled after the sizes | No rule of placement changes but the one the player added (below); section 9 lists what noise touches |
| "if it's blocking it should actually block" | Section 6: every object that blocks a sidewalk in the rules leaves less than 28 on both sides by its footprint, held by a suite |
| "the van should be placed in the middle" ... "unless curbside van is large enough to block the full sidewalk" | One rule: at the curb where that shuts the sidewalk, else centered. This replaces plan Q's 8 px from the curb |
| "the car crash single pedestrian lane on each side is fine" | The crash shuts the road and keeps one lane a walker wide on each sidewalk (section 7) |
| The camera moves smartly, no zoom | Not this plan (section 11) |
| Nothing with vehicles is judged before the sizes are right in the game | The order in section 10 puts the sizes before every vehicle scene |

## 3. The city

### 3.1 Three ways to get Q, and the pick

**A. A width per direction, in tiles (picked).** `STREET_WIDTH` 6 becomes two numbers: a street
running up the screen is 7 tiles, a street running across 6. Tiles stay 32 px square everywhere.

**B. Today's tile grid, with two columns 48 px wide.** Every street stays 6 tiles and the map 160
by 160 tiles; the two road columns of each street running up are 48 px wide and not 32. In pixels
it is the same city as A (a period of 480 px across). Nothing in tiles moves: the same seed gives
the same city, the route search's two-tile cells still divide everything, a lane is still a tile and
its middle a tile's middle.

**C. Today's world, stretched when drawn.** The simulation stays on today's streets and the picture
is stretched across the road columns. She would cross a street running up one and a half times as
fast as she walks, and a turning car's body would change size with where it is. Not considered
further.

Two more are out by the player's words: a sidewalk of 48 on streets running up (road 96 inside
today's 192) breaks "sidewalk 64 everywhere", and blocks one tile narrower (to keep the map at 160)
make a block 7 wide, which the buildings' two-tile pieces do not divide.

**Why A over B.** B is the smaller change in tiles and the larger in pixels, and its failures are
silent:

- In B a tile is no longer a square of 32. `Tuning.TILE_SIZE` is read 337 times in 91 files under
  `src/` (627 in 182 test files); each read is either a distance (still right) or a position (now
  wrong east of the first street, by 32 px for every street passed), and nothing but a person
  reading each one tells them apart. `WorldMap.tile_of()` (a static, so it knows no map) and the line walk
  (`WorldMap._line_is_clear()`, which steps a uniform grid) would need the map's own columns.
- In A the old names are deleted, so every reader fails at the parse until it says which direction
  it means. That is this repository's own rule for a change with a silent failure
  (**designing-classes**, "a read left behind names nothing and fails").
- A's costs are real and bounded, and each has a mechanism below: a street 7 tiles wide where the
  route search counts in pairs (3.3), lanes that are not tile strips (4.1), and a seed that gives
  another city, so saved runs and the tests' pinned tiles move (3.6, 8).
- B's one real advantage, the same city for the same seed, is kept in part: the blocks, the
  streets' kinds, the carves and the lots are drawn per block and do not depend on the street's
  width, so a seed's city in blocks is expected to stay the same city; `tests/probes/no_one_tile_buildings.gd`
  prints a fingerprint per seed of the lots, which says whether it does.

### 3.2 The lattice is one object

**`StreetLattice`** (new, data layer, `src/city/street_lattice.gd`; it is numbers and arithmetic and
names no map). It is built from four numbers and is the only reader of them:

| In `Tuning` | Today | After the flip |
|---|---|---|
| `BLOCK_SIZE` (tiles, both ways) | 8 | 8 |
| `SIDEWALK_WIDTH` (tiles, every street) | 2 | 2 |
| `ROAD_TILES_ACROSS` (new; the road of a street running across the screen) | 2 | 2 |
| `ROAD_TILES_UP` (new; the road of a street running up the screen) | 2 | 3 |

`Tuning.STREET_WIDTH` and `Tuning.carriageway_width()` are deleted. What the lattice answers, each
taking `vertical: bool` in the sense the crowd's code already uses (a street running up the screen
is vertical; its width lies along x):

- a street's width, its road's width and a sidewalk's width, in tiles and in px;
- the period along an axis (15 tiles across the map, 14 down it), the map's size, a block's rect, a
  junction box's rect (7 by 6), the tiles of a street between two boxes;
- for a coordinate: which street it is in and its offset across that street, whether that offset is
  road, and which sidewalk tile is the inner one (beside the road) and which the outer;
- the lanes of a street (4.1): each lane's middle in px from the street's edge, its width, the tiles
  it stands on, whether it is road or sidewalk.

**Who holds it.** `CityMap` is built with one and answers `lattice()`; the generator, `StreetLayout`,
`StreetNetwork`, the planners and the crowd ask the map's. A caller with no map (a static of
`CarTurn`, `CrowdLanes`, `JunctionBoxes`) is handed the lattice. The game's own is made once, by
the composition root, from `Tuning`. A test hands in another: the 7-and-6 lattice exists as a
fixture from the first pull request, so every later mechanism is tested on Q's streets before the
game has them.

**The statics on `CityMap`** (`period()`, `corridor_offset()`, `junction_index()`, `junction_at()`,
`is_road_offset()`, `block_rect()`, `blocks_tile_rect()`, `map_tiles()`, `junction_box_rect()`) take
no direction today and are deleted with `STREET_WIDTH`. `tools/check_lattice_readers.py` (new, run by
`tools/lint.sh`) fails a read of the four numbers outside `street_lattice.gd`; its list of readers
still allowed is `tools/lattice_reads.txt`, which only shrinks and is empty after the second pull
request.

**Numbers that are a street's width in disguise.** Read from the code; each is restated when its
file moves to the lattice, by one of three rules.

| Rule | Readers |
|---|---|
| **It is asked of a known street: it takes that street's width.** | `RoadClosure.width()` (a closure's barrier), `SealPlanner` (the tiles across a street, the sides of a soft pair), `Corridor`, `FarSidewalk`, `WayBack`, `GiveWay`, `BodyStance`, `CarTurn`, `JunctionBoxes`, `Crowd` (the box, 192 today), `City` (signal heads at the curb, the spine's exits), `CityEdge` (the bridge and the tunnel, 7 columns and a road of 96), `MastSites`, `StreetTrees`, `GroundTiles`, `TelemetryMap`, `RecipeCityBuilder`, `FinalePlanner`, `Happenings`, `DayController` (half the road, for the opening), `OpeningShot` and `DawnTutorial` (a box's middle) |
| **It keeps a fairness promise: it takes the wider street.** | `EventDef.ahead_of_player_lead()` and its half crossing (a thing sent across her way is sited a crossing ahead), `EventDef.WAY_ACROSS_REACH_BOUND`, `LaneMover.LOOKAHEAD` and `LOOKAHEAD_TILES` (a car decides while the last junction is in front of it: 8 tiles, 256 px), `EventDirector.CROSSING_REACH_TILES`, `PendingWarning.FURTHER_TILES` and `LATERAL_TILES`, `CheckpointController`'s two reaches |
| **It is how something feels, not a promise: it keeps today's number, and section 9 lists it for the noise pass.** | `SeenThings.ON_HER_STREET_PX` (176), `RouteLine.OFF_THE_LINE_PX` (192), `ResistanceDirector.NEAR_THE_MARK`, `RuledRoadblockGround.TASK_ROW_CLOSE_BY`, `Tuning.EVENT_DRAW_AHEAD` (448), `StreetTrees.STREET_TREE_PIT_SPACING`, `WayOn.LEG_TILES`, `CarFreeStart` (a block) |

### 3.3 The route search's cells

`ReachabilityGrid` contracts the tile graph into cells two tiles square, "because two divides
`BLOCK_SIZE` (8), `STREET_WIDTH` (6) and their period (14) exactly, so every cell is wholly street or
wholly block" (its header). A street of 7 breaks that: its far sidewalk starts at offset 5.

**A cell becomes one band of the lattice, not two tiles.** Across a street running up, the cells are
2, 3 and 2 tiles wide (sidewalk, road, sidewalk), then four of 2 across the block: 7 cells in a
period of 15 tiles, where today there are 7 in 14. Down the map every cell stays 2 high. So:

- every cell is still wholly sidewalk, wholly road or wholly block;
- the city in cells is the same graph as today, and everything `RouteTree` states in cells (a
  sidewalk is one cell wide, a box is three by three, a route ends one cell from a park's junction)
  reads the same;
- only the cell that is the road of a street running up holds 6 tiles and not 4.

**`RouteCells`** (new, model layer, beside `ReachabilityGrid`) is made once from the lattice and
answers `cell_of(tile)` and `rect_of(cell)`. `ReachabilityGrid.CELL` is deleted; its readers (28 files: `RouteTree`, `CalmEdge`,
`FinalePlanner`, `SealPlanner` and three more under `src/`, the rest tests and probes) ask
`RouteCells`. Inside the grid, a cell's nodes are the connected pieces of its own walkable tiles,
found by a small flood over 4 or 6 tiles and not by the table of sixteen masks; a cell's edges are
the tile pairs along each side (two or three). `any_tile_of(node)` answers a tile that is in the
node, not the cell's corner.

**The check is the one the grid already has**: `tests/test_reachability_grid.gd` holds that
`flood()` with nothing blocked agrees with `CityMap.walk_field` tile for tile over its seeds. It
runs on the 6-and-6 lattice and on the 7-and-6 fixture.

### 3.4 Junctions, crosswalks, signals, the amber

Read from the code and worked out in `probes-fable/numbers.py`.

- **A junction box** is 7 tiles wide and 6 high (224 by 192 px); its road is 96 by 64. The
  crosswalks over a street running up are 3 tiles long, over a street running across 2.
  `StreetLayout._street_tile()` already decides each tile from its two offsets, so it lays them once
  the offsets come from the lattice.
- **The main road runs up the screen** (the tunnel is north, the bridge south), so it is one of the
  wide streets: its road is 96, and her crossing of it is 1.04 s where it is 0.70 s today.
- **The lights' cycle does not move.** It is built from the travel time between two junctions along
  the main road (`Tuning.signal_travel_seconds()`), and that distance is a block and a street
  running across: 448 px, as today.
- **The side street's green** (`SIGNAL_SIDE_GREEN_SECONDS`, 5.0 s) is the contract for crossing the
  main road, and has to cover its road with the doubled margin: 96 x 2 / 92 = 2.09 s. It holds.
- **The amber** (2.0 s) lets a car that could not stop leave the box. The slowest car covers 260 px
  in it. Across the main road the box is 224 wide: the car's middle is out (36 spare, today 68), its
  tail at real size (half of 88.5 behind its middle) needs 268. So the amber becomes 2.1 s, and a
  check states the relationship it was sized by, which no check states today: the slowest car that
  enters as the amber begins is out of the widest box, tail and all, before it ends.
- **The signal heads** stand beside the road they stop, from the road's own half width.

### 3.5 The horn

A crowd car is lethal and is not an event; the painted road and the horn stand in for its telegraph,
and the horn has to be long enough to walk the road's whole width with the doubled margin
(**crowd-traffic**, "The traffic fairness contract"). `Tuning.required_horn_time()` answers one
number from one road width today.

- **It takes the road's width**: 1.39 s for a road of 64, 2.09 s for one of 96. `CAR_HORN_TIME` (1.6 s)
  holds the first and fails the second.
- **The horn is as long as the road the car is on asks**: 1.6 s on a street running across, 2.4 s on
  one running up (the same 15 % over the shortest that 1.6 is over 1.39). A car turning takes the
  longer.
- **The crowd's watch for the horn** (`Crowd.CAR_HORN_SIGHT`, 296 px, the fastest car's 185 px/s
  times the horn) becomes 444 px. It is inside the field the crowd lives in (800 px).
- `tests/test_tuning_fairness.gd` keeps its three checks, each asked for both road widths; the
  fairness of the dark main road on the last night (no light, so the horn alone) is the second
  width's check.
- This is a change in what she hears on streets running up: fork `horn-on-the-wide-road`.

### 3.6 The generator, saves, and what a seed gives

- `CityGenerator` lays the same 11 by 11 blocks. Its own arithmetic on the lattice (the home's
  clearance, a precinct's reach, a zone's rect, the stub seals) asks the lattice; a calm zone of two
  blocks side by side is 23 tiles wide and 22 high.
- **A seed gives another city in tiles**, so `GameSave.FORMAT_VERSION` goes from 3 to 4 at the flip
  and a saved run is dropped, which the task allows. The facts a save keeps beside its snapshot are
  tiles of the city it was played on.
- The edge of the world: the bridge and the tunnel carry the main road, 7 columns with a road of 96;
  their pictures are made to today's road and are remade (section 7.3).

## 4. The traffic

### 4.1 Lanes

Today a lane is a tile-wide strip named by its offset: `CrowdLanes.SIDEWALK_OFFSETS` `[0, 1, 4, 5]`,
`ROAD_OFFSETS` `[2, 3]`, a car on its tile's middle, and the crowd's record of standing bodies
(`CityMap.obstructed_tiles`) answering for a lane by the tile whose middle a body covers.

On a street running up the screen, after the flip:

| Lane | Middle, px from the street's west edge | Tiles it stands on (offsets) |
|---|---|---|
| Walkers, west sidewalk | 8 and 56 (a tile's middle pushed 8 apart, as today) | 0, 1 |
| Cars heading down the screen | 88 (24 from the curb) | 2 and 3 |
| Cars heading up the screen | 136 | 3 and 4 |
| Walkers, east sidewalk | 168 and 216 | 5, 6 |

- **A lane is a record the lattice hands out** (its number across the street, its middle, its width,
  its tiles, road or sidewalk, and for a sidewalk lane whether it is the inner one). The crowd keeps
  naming a lane by a small integer; nothing adds an offset to a tile any more.
- **The middle tile of the wide road belongs to both car lanes.** A car's look ahead
  (`LaneMover._look_ahead()`, which walks tiles from the lane's middle) and its give-way at a
  crosswalk ask every tile its lane stands on, so a body or a walker on the middle tile stops both
  directions, as a body on one of today's two tiles stops one.
- **The sidewalk lanes' spread** reads "inner or outer" from the lane and not from the offset being
  odd (`CrowdLanes.walker_lane_centre()`), and a precinct running up has seven lanes.
- **Which side drives which way** (`road_direction()`, `road_lane()`) is asked by lane number as
  today.

### 4.2 Turns

`CarTurn` joins two lanes by one arc whose radius "is the lattice's rather than yours": a lane's
middle is 16 from its curb, so the near arm is 16 and the far arm 48, and the arc ends exactly on
the box's edge. With lanes of 32 one way and 48 the other no circle does that: a circle wide enough
to reach the far lane's middle of a street running up (72) runs 24 px past the box and over the
crosswalk.

**A turn is a quarter circle on the ground, which the camera shows as a quarter of an ellipse.** Its
half-axis along x is the distance from the wide street's curb to the lane's middle (24 or 72), its
half-axis along y the same on the street running across (16 or 48). It starts and ends on the box's
edges and on the lanes' middles in all four arms, and with equal lanes it is today's circle. The
heading stays the tangent of the path (`LaneMover.heading()`), so the strike box, the horn and the
picture follow it.

- It also keeps the body off the corner: on the ground the car is 46.7 wide in a lane of 48 turning
  round the corner at 24, so its inner side clears the corner by 0.6. A circle of 16 would put a
  real-size car's inner side 7 px over the corner where she waits.
- `CAR_TURN_RADIUS_MIN` (16) and the relationship `tests/test_turns.gd` states (the turn's speed
  squared over the radius stays under the car's braking) are stated over the smaller half-axis.
- An about-face in a box is the same shape between two lanes of one street.

### 4.3 A car's own numbers come from its footprint, by heading

`VehicleFootprint` (new, data layer): a vehicle's length and width on the ground at real size, and
from them its half-length and half-width along any heading (the two numbers are the model's;
across the screen the width shows at 0.643, up the screen the length does; between, the ellipse
through the two). Measured on the crowd's car (`probes-fable/numbers.py`):

| | Today, any heading | Real size, heading across | Real size, heading up |
|---|---|---|---|
| Stands on (long by wide, as seen) | 52 by 28 (`CAR_STRIKE_HALF_LENGTH` 26, `_HALF_WIDTH` 14) | 88.5 by 30.1 | 56.9 by 46.7 |
| Spare in its lane, each side | 2 | 1 (lane 32) | 0.6 (lane 48) |
| The least gap in a queue (`CAR_GAP_MIN` 66: a length and a nose of 14) | 66 | 103 | 71 |
| From its middle to the stop line (`CAR_STOP_LINE_SETBACK` 34: half a length and 8) | 34 | 52 | 36 |
| Cars one lane of a block (256 px) holds | 3.9 | 2.5 | 3.6 |

- **The strike box, the horn's box and the caret stay one box**: from the car's middle forward by
  its half-length, its half-width to either side, for its heading (`CarStrike`, `Crowd._horn()`,
  `CrowdExcitement.will_be_lethal()`). The rear half stays safe.
- **A crowd car strikes only a body on the road** (her tile is road or crosswalk). Today nothing
  says so and the geometry keeps it true, with 2 px to spare; at real size the spare is under a
  pixel, so the rule is written into the strike, as the event cars' contract already has it. A car
  can then never end the day of somebody standing on a sidewalk, whatever its size.
- The gap, the setback, the room a car needs beyond a box before it enters (`Crowd._can_clear_the_box`),
  the bridge's run and the turn room all read the footprint and not a constant.
- **Fewer cars fit a street running across** (2.5 a block where 3.9 do). `CROWD_CARS_PER_ACT` (34, 26,
  8, 16 in the field round her) is kept, and the pull request measures what **balance** asks: the
  mean speed and the stopped share on the main road and an ordinary street, the gaps to cross in,
  and that no two cars share a lane closer than a length. If the stopped share rises, the count
  comes down until it is today's, and the player is told (section 9).

## 5. The vehicles

### 5.1 Every vehicle, what it is today, and what it stands on at real size

Only the crowd's car is a model in the game on main (`art/illustrated/svg-transfer/crowd/`); every
event vehicle is a drawing under `art/events/`. Lengths and widths on the ground are the models'
(`measures.json` of pull request #2339, and each model's README), times 1.9.

| Vehicle (row) | In the game on main | Its model | Stands on, heading across | heading up |
|---|---|---|---|---|
| Crowd car | model | in the game | 88.5 by 30.1 | 46.7 by 56.9 |
| Taxi | none | branch feature-taxis-in-the-traffic | as the car | as the car |
| Police car (`police_patrol`) | drawing | #2267 | 82.8 by 30.1 | 46.7 by 53.3 |
| Delivery van and truck (`delivery_van`) | drawing | on main as evidence, not installed | 85.9 by 32.3 | 50.2 by 55.2 |
| Ice cream truck (`ice_cream_van`) | drawing | #2318 | 85.1 by 31.8 | 49.4 by 54.7 |
| Repair van (`repair_van`) | drawing | #2316 | 89.3 by 32.3; 52.3 deep with its hole beside | 50.2 by 57.4, the hole behind it |
| Moving vans (`moving_van`) | drawing | #2327 | its model's, not measured here | |
| Truck backing into a yard (`reversing_lorry`) | drawing | #2328 | its model's, not measured here | |
| Fire truck (`fire_truck`) | drawing | on main as evidence | 111.3 by 34.2 | 53.2 by 71.6 |
| Unmarked van (`abduction`) | drawing | on main as evidence | 87.4 by 31.8 | 49.4 by 56.2 |
| Riot van (`night_raid`) | drawing | on main as evidence, the player's yes | about 99 by 32 | about 49 by 64 |
| Army truck (`military_convoy`) | drawing | on main as evidence, the player's yes | 106.4 by 31.8 | 49.4 by 68.4 |
| Crashed cars (`car_accident`), wrecks (`burnt_out_car`) | drawings | on main as evidence; #2342 adds the people | a car's | a car's |
| The roadblock (`roadblock`, `closing_roadblock`) | drawings of barriers, no vehicle | none | | |

**Wider than its lane, while driving**: the fire truck by 2.2 on a street running across and 5.2 on
one running up, the unmarked van and the army truck by 1.4 on one running up. Each reaches that
far over the yellow line and the curb, which the reading recorded with the player's rule allows
("the wider fire truck may reach over the line or the curb a little", inbox #2336). Each strikes
only on the road, by its contract (`VehicleSpec`).

### 5.2 Where the measures come from (the entry velvet-magpie)

velvet-magpie's rule is that what a thing blocks is taken from its model: cut above her height,
laid on the floor, replaced by a few simple shapes. For a vehicle this plan fixes the simple shape:
**the rectangle round its tires on the ground**, which the size study measured to within half a
pixel of the body's own outline.

- Each model's script already reports its measures; `sized.py` of #2339 writes `measures.json`. The
  install of a model writes its two numbers (length and width on the ground at the size it is
  rendered) into one generated table the game reads (`VehicleFootprint.of(look)`), so no row writes
  a vehicle's radius by hand and a model that changes changes its body.
- A vehicle still drawn has its two numbers written beside its drawing (today's ground, times 1.9)
  until its model is installed.
- This plan builds first. velvet-magpie's comparison of outline against today's shape then runs for
  what is left: the people, the mother and her stroller, and every thing that is not a vehicle.
  Its finding that the outline would open the sidewalk beside the delivery van on day 1 is answered
  here: at real size and by the rule of section 6 the van shuts it.

### 5.3 A vehicle still drawn

The drawings are vectors, so a drawing is baked at 1.9 times its size until its model lands; its
line is 1.9 times as thick as a model's meanwhile. Fork `vehicles-still-drawn`.

## 6. What blocks a sidewalk, and the rule that it really does

### 6.1 The rule, in one place

`BodyStance` already derives once how a body stands on its street (its middle, its spine, its
pieces), for the planners and the live body alike. It gains the answer to where across the sidewalk
a body stands, from the body's own extent across that sidewalk on that street:

1. **A vehicle parked at the curb** (`Pavement.AT_THE_KERB` on a vehicle's row, and the riot van):
   its footprint's road side on the curb line if what is left to the house is under 28
   (`RouteSidewalkRule.HER_LANE_CLEARANCE`, twice her body's radius of 14); otherwise its footprint in
   the middle of the sidewalk.
2. **Every other body the rules call sidewalk-blocking** stands where it stands today (the middle,
   for a row with no side; its own side, for a pinned one), and is refused on load if that leaves
   28 or more on either side on either kind of street (`EventDef.validate()`, as it refuses a lethal
   radius its body covers).
3. **A row that leaves a lane on purpose** (the food cart at the curb, the poster crew at the wall)
   says so, and the same check holds the other way: its lane is at least 28.

The body of a parked vehicle is `GroundShape.rect()` of its footprint for the way it heads, which
the entry gentle-plover's branch already decides (`PlanBuilder.park_along()`: along its street,
with the traffic of the lane beside it). The rectangle is a shape the game has (a building's lot),
with its tiles, its collision body and its field already answered.

`EventScheduler.role_for()` decides today whether a row is a wall by a formula of its own
(`_closes_the_band_by_its_own_placement()`: the row's reach and a side's offset on a band of 64).
It asks the stance's answer, so the role, the placement and the live body are one derivation.

### 6.2 Every object, today and after

"Today" is measured by `probes-fable/bodies_today.gd` (the row's body stood by `BodyStance` on a
street running across and on one running up, the gap toward the curb and toward the house on a
sidewalk of 64; a negative gap is a body reaching over the curb or into the house). Today no body
depends on the street's direction. "After" is `probes-fable/numbers.py`.

| Object (row) | Today: body, curb / house | After, on a street across | After, on a street up |
|---|---|---|---|
| Delivery van and truck (`delivery_van`) | disc of 44 at the curb: -6 / 26; its picture is 26 wide and shows 34 | centered: 15.9 / 15.9 | at the curb: 0 / 13.8 |
| Ice cream truck (`ice_cream_van`) | disc of 48: -8 / 24 | centered: 16.1 / 16.1 | at the curb: 0 / 14.6 |
| Repair van with its hole (`repair_van`) | disc of 48: -8 / 24 | hole beside it, at the curb: 0 / 11.7 | hole behind it, at the curb: 0 / 13.8 |
| Moving van (`moving_van`) | band 48 thick: -8 / 24 | by its model's width; a delivery truck's gives 15.9 / 15.9 | 0 / 13.8 |
| Riot van (`night_raid`) | disc of 88 in the middle: -12 / -12 | centered: 16.1 / 16.1 | at the curb: 0 / 14.6 |
| Truck backing into a yard (`reversing_lorry`) | disc of 56 at the house: 20 / -12 | across the sidewalk, tail at the yard: 9 or less / 0 | nose at the curb, tail in the yard: 0 / 0 |
| A soft seal's pair of vans | two delivery vans, one a sidewalk | as the delivery van, both sidewalks | as the delivery van |
| Skip (`skip`) | disc of 44 at the curb: -6 / 26 | unchanged | unchanged |
| Scaffolding, roadworks, checkpoint hut and post, crater of an impact | 64 across: 0 / 0 | unchanged | unchanged |
| Market stall (`market_stall`) | 56: 4 / 4 | unchanged | unchanged |
| Café tables (`cafe_tables`), a wreck on a sidewalk (`burnt_out_car`) | 48: 8 / 8 | unchanged; the wreck by a car's footprint | |
| The burning building's front (`burning_building`) | 60: 2 / 2 | unchanged | unchanged |
| A man with a leaf blower (`leaf_blower`), and each person who stands as a solid body | 22 in the middle: 21 / 21 | unchanged | unchanged |
| Steam vent, crater in a lane | 32: 16 / 16 | unchanged | unchanged |
| A closure's barrier, a hard seal, a roadblock that closes its street | the whole street | the whole street, 192 | the whole street, 224 |
| The crash (`car_accident`) | two discs of 28 on the road; both sidewalks open | section 7.2 | |
| **Leaves a lane on purpose:** food cart (`food_cart`) | disc of 28 at the curb: 2 / 34 | unchanged | unchanged |
| **Leaves a lane on purpose:** poster crew (`poster_crew`) | 22 at the wall: 37 / 5 | unchanged | unchanged |

- Every vehicle's "today" has a body wider than its picture: the rule passes by the body and fails
  by the eye, which is what the player saw. After, body and footprint are the same rectangle.
- The skip and the three bodies at the curb today reach 6 to 8 px over the curb onto the road; a
  footprint at the curb line reaches 0.
- The truck backing into a yard stands across the sidewalk on purpose (the entry gentle-plover
  leaves it so until the player says). Whether its tail may be drawn inside the yard on a street
  running up is its model's question (#2328), and this plan needs only that its footprint covers the
  sidewalk from curb to house, which it does both ways.

### 6.3 How a test holds it

`tests/test_sidewalk_is_shut.gd` (new), a suite about `BodyStance`, on a street fixture with real
sidewalk tiles in both directions:

- **which objects**: every row the scheduler makes a wall by where it stands, every row a seal or a
  region's door stands on a sidewalk (`SealPlanner`'s pairs, the checkpoint's hut and post), and the
  city's own barriers. The list is asked of the rules, not written in the test, so a new blocking
  row is in it the day it is added;
- **what it checks, by the bodies and not by a formula**: the pieces the stance stands, their boxes
  across the sidewalk, and the widest free strip between curb and house, under 28 on both kinds of
  street;
- **by walking**: she is walked at the body along every line across the sidewalk (the navigator's
  own step, `WorldMap.step_is_clear()` and her body's radius) and does not come out the other side;
- **the other way round**: the food cart and the poster crew leave 28 or more, and the crash leaves
  each sidewalk a lane.

`tests/test_events_catalogue.gd`'s check of one row by hand (`_test_a_kerbed_body_still_pins_the_frontage`,
the delivery van's 26) is replaced by it.

## 7. What sits in or across a street

### 7.1 A body that spans its street takes its length from the street

Today the spans are constants of one street width: `ROADBLOCK_REACH` (64: its sidewalk and the
road), `CLOSING_ROADBLOCK_REACH` and the hard seals' band (96: the whole 192), the checkpoint's boom
(a half span of 20 and a rounding of 12 over a road of 64), `RoadClosure.width()` (192).

- A row says what it spans (the road; the road and its own sidewalk; the whole street) and
  `BodyStance` gives the body its length from the street it stands on: 128 or 160 for the
  roadblock, 192 or 224 for what closes a street, 64 or 96 for the boom.
- The planners that clear a street by a row's reach (`SealPlanner`'s positions across a street, the
  count of wrecks in a hard seal, the room round a placed plan) ask the standing body, so a seal has
  no gap on the wider street. This is built before the flip and tested on the 7-and-6 fixture: a
  seal across a street of 224 leaves her no strip of 28.
- **The roadworks** (`construction`, `works_fence`), **the barricade**, **the protest** and **the
  firefight** are bands laid along or across their street by `BodyStance` already; the ones that
  close a street take the street's width, the ones that stand on a sidewalk or a square are
  unchanged.
- **The checkpoint**: the huts and the post stand on the sidewalks (unchanged, 64); the boom's arm
  is as long as the road it shuts.

### 7.2 The crash

It is solid only where its two cars are, and its field is what stands in the gaps
(`EventCatalogue.CAR_ACCIDENT_INTENSITY`, the one seal that emits). The player keeps it: the road
shut, one lane a walker wide on each sidewalk.

- Its two bodies become two cars' footprints where the picture stands them (the modelled crash of
  #2342, rendered at real size), in place of two discs of 28 read off today's drawings.
- **The rule a check holds**: no strip of 28 across the road; on each sidewalk the lane beside the
  house (32 px) is free and the one beside the curb is not, so it is one lane and not two.
- The picture is made twice, as today's is (one per direction of street), each to its own street:
  192 and 224.

### 7.3 Pictures made to one street width

| Picture | Today | After |
|---|---|---|
| Spreads drawn in repeated segments (roadblock, closing roadblock, works fence, barricade, a closure's barrier) | fitted across the body's reach | fitted across the longer reach; nothing to draw |
| Scenes one picture wide (`fallen_tree`, `burst_water_main`, `collapsed_frontage`, the crash) | a picture of 200 fitted to 192, one per direction | the picture for a street running up is fitted to 224 (12 % larger) at the flip, and redrawn to 224 when the row is next touched; the crash is rendered for both by #2342 |
| Road tiles | lane, lane | a third tile for a street running up: the yellow line down its middle |
| Crosswalks, the main road's dotted lines | repeat per tile | three tiles long over the wide road; which tile is the outer one is asked of the lattice |
| The bridge and the tunnel of the main road | a road of 64 | remade to 96 |
| Bollards across a precinct's mouth | five on a band of 64, 14 apart | counted from the band: seven on 96, every gap under her 28 (`tests/test_bollards.gd` walks it) |

## 8. The guarantees, and what checks each

### 8.1 City

| Guarantee (**city**) | What could break it | What holds it |
|---|---|---|
| The lattice is fixed for the run; no purpose change moves a walkable tile | nothing: purposes change inside blocks, and blocks do not move | `tests/test_blocks.gd`, unchanged, on the new map |
| Every day stays winnable: two calm areas reachable, checked before each closure | a seal or a closure that no longer spans a wider street; a body that grew | `tests/routes_closures_rig.gd` (the three suites that run it) on the new map; 7.1's check that a seal leaves no strip; `ClosurePlanner` is not touched |
| Closures only through `ClosurePlanner` | none added | `tools/check_closure_writers.py` |
| Every route search takes `CityMap.blocked_segments()` | none: the streets, their segments and the junction graph are the same 12 by 12 | the suites above |
| Counting routes is a max flow over the junction graph | none: the graph is the same | `tests/test_routes_lattice.gd` |
| The cells are the tile graph contracted | the wide cell | `tests/test_reachability_grid.gd` on both lattices (3.3) |
| A day's narrow target stays reachable (day 9, day 12, the last night) | bodies that grew, on her line | `tests/test_resistance_reach_narrow.gd`; the route rules (`RouteSidewalkRule`, `OneSidewalkOpenRule`, `RouteGroundRule`) ask `BodyStance.of_plan()`, the same stance |
| The street outside the home is never closed; a closure is silent | nothing | unchanged |
| One main road, two precincts, and every reader agrees | a precinct running up has seven lanes | the lattice hands out the lanes; `GroundTiles`, `CrowdLanes`, `City.decay_multiplier()`, `TrafficSignals.has_lights()` ask it |
| No building is one tile high | nothing: blocks are 8 by 8 | `tests/test_generator.gd`; the fingerprint of `tests/probes/no_one_tile_buildings.gd` says whether a seed's lots moved |
| The generator's own list (`CityGenerator.validation_problems()`: everything reachable from home, five calm areas, the home 30 walking tiles from a park, both tutorial routes) | the map is wider | `tests/test_generator.gd` over its 200 seeds on the new map |

### 8.2 Crowd and traffic

| Guarantee (**crowd-traffic**) | What could break it | What holds it |
|---|---|---|
| The horn is long enough to walk the road | a road of 96 needs 2.09 s | 3.5: the horn by road width, `tests/test_tuning_fairness.gd` for both |
| The crowd watches far enough to sound it | 2.4 s of the fastest car is 444 px | the same suite |
| On the main road the side street's green is the contract | the main road is 96 | 5.0 s against 2.09 s, the same suite |
| A car is lethal only in front of it, while it drives; horn, caret and strike are one box | the box grows and changes with heading | 4.3: one footprint read by all three; `tests/test_car_front.gd`, and the new rule that it strikes only on the road |
| Anything else lethal has its own contract | the event cars' boxes grow | `VehicleSpec`'s contract is unchanged; its suites ask the footprint |
| Separation is positional | a queue's gap by heading | `Crowd.space_out_the_traffic()` reads the footprint; `tests/crowd_rig.gd` (the headway is longer than the braking time) |
| Nothing enters a box it cannot leave | a longer car needs more room beyond a wider box | `Crowd._can_clear_the_box()` reads the footprint and the box's own size; `tests/test_crowd_streets.gd`, and the count of overlapping pairs the record round-plover measures, taken again |
| A turn lands on a lane and keeps to the road | lanes of two widths | 4.2; `tests/test_turns.gd` on both lattices |
| Between the crowd and an event figure only the crowd moves; a slot is given back on every way out; a rig calls `Crowd.step()` | nothing | unchanged |
| A lane has a capacity | 2.5 cars a block on a street across | 4.3's measurements, before and after |

### 8.3 Events

- **The telegraph contract** (`EventDef.validate()` on load, every row at every heat) does not
  change; no field moves.
- **A lethal radius its own body covers never fires**: a parked vehicle's reach is its rectangle's
  half diagonal (the riot van's about 52 where its disc is 44). `validate()` names any row this
  breaks when the catalogue loads; a radius that has to move regenerates `docs/COSTS.md` in the same
  commit.
- **Solid at the width it is drawn** becomes, for a vehicle, solid on the ground it stands on. The
  sentence in **events** and in `docs/EVENTS.md` ("Solid things are solid") is rewritten in the pull
  request that changes the bodies, citing inbox #2336.
- **Nothing else happens inside a lethal field; the room round a placed plan**: both read a row's
  reach, which grows for vehicles. What a day places is measured on main and on the branch
  (`tests/probes/placement_cells.gd`, `placement_rows.gd`), as **balance** asks; no cell of the
  declared table is changed to correct it.
- **A parked vehicle keeps off a junction's corner**: at real size it is 86 to 89 long on a street
  running across, so it is offered no sidewalk tile nearer a box than half its length (`RowGround`),
  where today its middle can be 16 from one.

## 9. Tests, balance numbers, noise

**Tests that pin today's widths.** 968 reads of the lattice's statics in 150 test files, most of
them a position worked out as blocks times a period. They move to the lattice in the second pull
request with no change in what they check. At the flip, a test that names a tile of a seeded city by
number is re-pinned from the city, and a test that asserts a width as a number (a box of 192) asks
the lattice; none asserts what a setting is (**balance**).

**Balance numbers that rest on a street's width** and move: the horn's time by road (3.5), the
horn's watch, the amber (3.4), and each number of a car's body (4.3). `tools/cost-table.sh`
regenerates `docs/COSTS.md` in each commit that moves one.

**What the noise pass touches**, listed and not changed here (the player settles it after the
sizes):

- A car's field is priced from its middle (`CAR_INNER_RADIUS` 38, `CAR_OUTER_RADIUS` 104). On a
  street running up the near lane's middle is 56 from the middle of her sidewalk (48 today) and the
  far lane's 104 (80 today), so the far lane is at the field's edge: **the main road is quieter on
  its sidewalks**, and it is the street the crowd's noise floor is balanced on.
- Fewer cars fit a street running across (4.3).
- The horn sounds 0.8 s earlier on streets running up (3.5).
- An event's field reaches less of the far sidewalk of a street running up (160 between the two
  sidewalks' middles, 128 today).
- The numbers in the third row of 3.2's table.

**If a relationship test fails at the flip** (the one most likely: the floor checks of
`tests/crowd_rig.gd`, which price the main road's noise floor against the walking decay and against
a quiet street's), the relationship is right and the number is what moved: the
car's outer radius takes the 24 px the far lane moved, the measurement before and after goes in the
pull request, and the player is told. Nothing else of the noise is tuned.

## 10. The order of pull requests

Each is one mechanism. The first five change nothing she sees; each is tested on the 7-and-6 fixture
as well as on the game's lattice.

1. **The lattice is one object.** `StreetLattice`, held by `CityMap`; every reader under `src/` asks
   it; the check and its shrinking list. *The player sees*: nothing. *Meets*: every branch that
   touches `src/` (mechanically); it goes in when the small ones below are in.
2. **The tests ask the lattice, and the old names are gone.** `Tuning.STREET_WIDTH`,
   `carriageway_width()` and the statics on `CityMap` are deleted; the list is empty. *Sees*:
   nothing. Nothing else merges between 1 and 2.
3. **The route search's cells are the lattice's bands.** `RouteCells`; `ReachabilityGrid.CELL` gone.
   *Sees*: nothing.
4. **A lane is the lattice's, and a turn joins two lanes of any width.** Lanes as records, the middle
   tile, the turn as the ground's quarter circle. *Sees*: nothing. *Meets*: parked-along
   (`CrowdLanes.way_beside()` reads `ROAD_OFFSETS`).
5. **A body that spans its street takes its length from the street.** The roadblocks, the seals, the
   boom, a closure's barrier; the planners ask the standing body. *Sees*: nothing.
6. **Streets running up the screen are seven tiles.** `ROAD_TILES_UP` 3; the map 172 by 160; the
   third road tile, the bridge and the tunnel; the horn by road width, the amber 2.1 s; the save's
   version 4; `docs/CITY.md`, the three skills' numbers, `docs/COSTS.md`. *Sees*: a road one and a
   half times as wide on every street running up, the main road among them, and a larger map.
   *Stays at today's size*: every vehicle, so for one pull request small cars drive on a wide road.
7. **A crowd car's body is its model's footprint, at real size.** `VehicleFootprint`; the car and the
   taxi rendered at 1.9; strike, horn, gap, stop line, box room from it; a car strikes only on the
   road; the traffic measured. *Sees*: real-size cars and taxis on both kinds of street. *Stays*:
   every event vehicle. *Meets*: taxis (the same pictures and `car_look.gd`), which goes in first.
8. **What blocks a sidewalk really blocks: parked vehicles at real size.** The footprint rectangle as
   a parked vehicle's body, the curb-or-centered rule in `BodyStance`, `role_for()` asking it, the
   new suite; the delivery van, the ice cream truck, the repair van (its hole behind it on a street
   running up), the moving van, the riot van, the backing truck. *Sees*: vans a person fits into,
   and no sidewalk that looks open and is shut. *Meets*: parked-along (in first; this builds on its
   heading), café tables (its rule shares the stance), #2316, #2318, #2327, #2328 (each model
   installed at 1.9 here or after, by its own branch).
9. **The event vehicles that drive, at real size.** Police car, fire truck, unmarked van, army
   truck: footprint, strike box and horn from the model. *Sees*: them at real size. *Meets*: #2267
   (in first), #2341 (the men's doors are placed from the van's measures; it is judged after this).
10. **The crash and the wrecks at real size, on both street widths.** The crash's two bodies and its
    two pictures, the wrecks of a hard seal. *Sees*: the crash as #2342 shows it, in the game.
    *Meets*: #2342, which is judged after this.

After these: the noise pass (the player's), the camera (its own design), and velvet-magpie's
comparison for what is not a vehicle.

**The running branches, each once:**

| Branch | What it touches | Where it meets this plan |
|---|---|---|
| feature-parked-along-the-street (gentle-plover; not yet committed) | `BodySpec.Lie.PARKED_ALONG`, `PlanBuilder.park_along()`, `CrowdLanes.way_beside()`, the vehicle look, `SealPlanner` | in before 1; 4 changes how `way_beside()` names a lane; 8 replaces its "the body stays its own shape" with the footprint by heading |
| feature-taxis-in-the-traffic | `car_look.gd`, `agent_look.gd`, `crowd_agent.gd`, the palette | in before 7, which renders its model at 1.9 |
| feature-gentle-squirrel-cafe-ground | `street_invalidation.gd`, `dawn_wall_bodies.gd`, a new street rule | in before 1 (one read of `SIDEWALK_WIDTH`); 8 lists the café's tables (8 / 8, unchanged) |
| #2267 police car | the event views, one file of `src/world/`, the catalogue | in before 1; 9 renders it at 1.9 |
| #2311 parents | `src/player/`, the hints, the UI | in before 1; her body's 28 is unchanged, and the modelled mother is the measure of "a person fits" |
| #2341 men out of vehicles | the events' behaviours and views | rebased after 2; judged after 9 |
| #2342 crash | pictures and a record so far | rendered for 192 and 224; installed by 10 |
| #2316 repair van, #2318 ice cream truck, #2327 moving vans, #2328 backing truck | models and records, no code | each installed at 1.9 with or after 8; #2316 needs its hole-behind render (`hole_behind.py` of #2338) |
| #2338, #2339 (the size studies) | evidence and the records sandy-rabbit and striped-wombat | merged as records; this plan's numbers are theirs |

## 11. What this plan needs from the camera's design

Nothing. A street running across is today's 192, both sidewalks in view as today (the player's
test); a street running up is 224 of the screen's 640. The camera's design may assume those two
widths and the footprints of section 5.

## 12. For the player

### horn-on-the-wide-road

- **Question:** on the streets running up the screen, should a car's horn start earlier than on the others? (built on my pick)
- **Context:**
  - **The horn** is the warning a car gives somebody standing in its lane before it would hit them. It has to be long enough to walk off the road, with the game's doubled margin.
  - **Today** it is 1.6 seconds on every street; the shortest fair one for a road of 64 is 1.39.
  - **The road of a street running up** is 96 wide, the main road included, so the shortest fair horn there is 2.09 seconds and 1.6 is no longer fair.
  - **Option 1:** 2.4 seconds on streets running up, 1.6 on streets running across. Horns are heard 0.8 seconds earlier on the wide roads only.
  - **Option 2:** 2.4 seconds everywhere. One number to learn; more horns on the streets running across than today.
  - **What it costs to change later:** one number each way.
  - **My pick:** option 1, since a horn is noise and the streets running across are exactly today's.
  - **You:** 
  - **Me:** 

### vehicles-still-drawn

- **Question:** until a vehicle's model is in the game, should its drawing be shown at real size, or stay small? (built on my pick)
- **Context:**
  - **Only the crowd's car is a model in the game today.** Every other vehicle is a drawing; a model waits for each (police car #2267, ice cream truck #2318, repair van #2316, moving vans #2327, backing truck #2328, and the delivery van, fire truck, unmarked van, riot van and army truck as models not yet installed).
  - **Option 1:** each drawing is shown 1.9 times as large from the pull request that gives its vehicle the real-size body. Its outline is then 1.9 times as thick as a model's until its model replaces it.
  - **Option 2:** a vehicle stays at today's size until its model is installed. Small vans stand beside real-size cars meanwhile, and a van's sidewalk is shut by a body larger than its picture, as today.
  - **Option 3:** a vehicle gets its real-size body only together with its model. The sizes are right in the game later, one vehicle at a time.
  - **My pick:** option 1: every size is right in the game after pull requests 7 to 10, and each model then lands as a change of picture only.
  - **You:** 
  - **Me:** 

### backing-truck-across

- **Question:** does the truck that backs into a yard keep standing across the sidewalk, its tail in the yard? (built on my pick)
- **Context:**
  - **The truck** stands across the sidewalk with its back to a building, and shuts it.
  - **Your rule** that parked vehicles stand along the street (inbox #2332) was read as not covering it, since an older playtest asked that it connect to the building; that reading is still unanswered.
  - **At real size** it is longer than the sidewalk is wide on a street running up (86 or more against 64), so its tail is drawn inside the yard's opening and its nose stands at the curb.
  - **Option 1:** it stays across, on both kinds of street.
  - **Option 2:** it stands along the street like every other, and shuts the sidewalk by the rule of the curb and the middle.
  - **My pick:** option 1; it is the one vehicle whose picture says why the sidewalk is shut.
  - **You:** 
  - **Me:** 

Told, not asked: saved runs are dropped when the streets change (pull request 6); for the length of
one pull request small cars drive on the wide roads; the main road becomes quieter on its sidewalks
until the noise pass.

## 13. Probes, and what is not measured

- `probes-fable/bodies_today.gd` and its output `bodies_today.out.txt`: every row with a body, its
  shape, its role and its gaps on a sidewalk of 64 today. Run on a scratch export of main
  (`git archive main | tar -x`, the probe copied under `tests/probes_fable/`,
  `tools/test.sh probes_fable/bodies_today.gd`), since the runner finds a probe only under `tests/`.
- `probes-fable/numbers.py` and `numbers.out.txt`: the footprints by heading, the curb-or-centered
  rule for each vehicle, the road, the horn, the amber, a car's numbers, the map.
- **Not measured**: the moving vans', the backing truck's and the riot van's exact ground (their
  models' scripts report it; the riot van's here is read off its README's picture sizes); what a day
  places with the larger reaches; the traffic's stopped share at real size; whether a seed's lots
  are the same after the flip. Each is named above with the probe that takes it.
- **The largest risk** is pull request 4: the crowd's code names a lane by a tile offset throughout
  `LaneMover` (1,696 lines) and `CarStrategy` (1,300), and the middle tile shared by two lanes has no
  precedent there. It is the one to brief with `references/lanes-and-junctions.md` and
  `references/turns.md` read whole, and to review against the count of overlapping cars the record
  round-plover measures.
