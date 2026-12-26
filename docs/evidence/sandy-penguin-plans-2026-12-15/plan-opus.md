# The city at people's scale, modelled in Blender: the Opus plan (round 2)

The Opus planner's answer to `task-city-scale.md`, extending the signed `plan.md` (the entry
golden-pelican, real-size vehicles on footprint-sized streets). Read against main at 94d9ef2d7.
Every number is from a probe in `round2/probes-opus/` (listed in section 10), from a constant of main
named beside it, or worked out from those. Nothing is built. The Fable planner's design was not read.

**Whose is what.** The player's words are cited where a decision rests on them. Every decision marked
**(mine)** is the Opus planner's proposal and open to the player's correction; a decision with no
mark restates the signed plan or the code.

Words, as in `plan.md`: a **street running across** runs east to west on the screen, a **street
running up** north to south. **K** is the scale of the city: how many of the game's pixels one metre
is.

## 1. In short

- **One number for the city: K = 25 px per metre** (mine), measured from the people and the
  vehicles at 1.9, who keep their sizes. Everything that is the city is modelled in metres and
  rendered at K through the vehicles' camera (orthographic, 40 degrees down): a metre is 19.2 px
  of height, 25 px east to west and 16.1 px north to south on the screen.
- **Today's city is at about half of K, and not evenly**: a storey is 1.67 m, a door 1.36 m, a
  window 0.8 m, a shop 2.56 m wide, a street tree 2.4 m, a water tank 2.5 m; the sidewalk, the
  road, the crossings and the yellow line are already real. So the factor differs by kind (a storey
  2, a door 1.6, a tree 2.1, a water tower 3.6, the street 1) and follows from K, not from a choice.
- **A tile stays 32 px and the streets keep plan Q's widths** (sidewalk 2, road 2 across and 3 up):
  the vehicles' footprints set them and the vehicles keep their size. In metres the street is the
  same both ways: a road of 3.98 m across and 3.84 m up.
- **A storey is two rows (64 px, 3.34 m) and a bay two columns (64 px, 2.56 m)** (mine); a shop is
  two bays (5.12 m), a door 42 px tall.
- **A block is 12 tiles, not 8** (mine, a fork for the player in section 8): the smallest even block
  on which every building keeps the storeys it has today, her home's four floors over its doorstep
  included, and the player's own ratio of 2 tiles to 3. The map stays 11 by 11 blocks: 216 by 204
  tiles.
- **What it does to play**: walking speed stays 92; a block and a street take 6.6 s east and 6.3 s
  north (4.9 today); a route to the nearest park is still about three blocks and takes 19.1 s
  (15.7); a screen shows two thirds of a block where it shows one and a sixth today. The decisions
  and the events on a route stay the same in number and come 30 percent further apart. The camera
  has to look further ahead (section 4.5).
- **The art is a kit of parts**, modelled once and rendered offline, put together at run time per
  generated building, since every city is generated from its seed in a browser that cannot run
  Blender (mine).
- **The order**: the first step is a picture, one corner at K beside today's, before anything is
  built; then the signed plan's A to F; the kit's pictures for the player's yes; the lattice flip
  (streets up 7 and blocks 12 at once, saves dropped once); the buildings from the kit; then the
  vehicles at real size (H to K), so the first real-size vehicle in the game stands beside a
  real-size door.

## 2. The player's words, and how each is built

| The player | Built as |
|---|---|
| "although we could change the relative size of tiles. sidewalk and road become three tiles and everything scales so that the relative size stays the same" (inbox #2348) | The ratio 2 to 3 is taken for the block (8 to 12). The sidewalk and the road keep their tiles, because the footprint rules below set them (3.4) (mine) |
| "right now for example the door is also too small -- so maybe it is worth fixing at that level" (inbox #2348) | A door 2.2 m, 42 px tall with its frame, where it is 26 today |
| "option 1 -- the shops were also always too small. let's redraw everything there to fit -- and by redraw I mean model in blender. that way we can do the shops properly and get the correct water tower shadows etc etc" (inbox #2348) | The city modelled at K in Blender as a kit (section 5); shops 5.12 m wide; water towers 9 m with the shadow of their model (5.5) |
| "we don't need to add the margins" (inbox #2348) | No margin at the yellow line; the road stays two footprints and the line |
| "why is the manhole one partially on the kerb/street? just place it further in." (inbox #2348) | Not a scale question: the repair van's site in the signed plan's I, its hole behind on a street up |
| Vehicles at real size, 1.9; people keep their size; only footprints count (inbox #2336 and #2343 in amber-lemur) | K is taken from the people and the vehicles at 1.9, so neither moves |
| The road is two cars' footprints and the yellow line; a van blocks the whole sidewalk (inbox #2336 in amber-lemur) | Plan Q's street, unchanged in tiles (3.4) |
| Placement and blocked paths stay; noise later (inbox #2336 in amber-lemur) | No placement rule of the signed plan moves; what a bigger block does to placement is measured at the flip (4.4) |
| The camera is not zoomed out, it moves (inbox #2336 in amber-lemur; the entry leafy-moose) | The screen stays 640 by 360 of the world; what the camera has to show is in 4.5 |
| Nothing with vehicles is judged before it is seen at the right sizes (inbox #2336 and #2343 in amber-lemur) | The order puts the buildings at K before the vehicles at 1.9 (section 7) |

## 3. The scale

### 3.1 K, measured

The models are built in the game's pixels (`ortho_scale` is the canvas; one Blender unit is one
pixel). Their sizes against a real person and a real car (`today_city_px.out.md`):

| Model | In model px | Real | px per metre |
|---|---|---|---|
| Crowd walker (`walker.py`, head centre 36.3, radius 5.3 to 5.7) | 42 tall | 1.75 m | 24.0 |
| Mother (`figure.py`, head centre 40.8) | 46 tall | 1.68 m | 27.4 |
| Crowd car at 1.9, roof (`car.py`, 18.2) | 34.6 | 1.45 m | 23.9 |
| Crowd car at 1.9, width with wheels | 46.7 | 1.8 m | 25.9 |
| Crowd car at 1.9, length | 85.5 | 4.5 m | 19.0, a short car, left out |

**K = 25** (mine): the mean of the four, 25.3, rounded. The vehicles' 1.9 was itself worked out from
a seated person (`how-big-the-vehicles-are` README), so people and vehicles are already on one scale
and K is that scale, not a new one.

Through the vehicles' camera, pitch 40, Blender's own projection gives (`scale_projection.out.json`):
**19.15 px of screen per metre of height, 25.0 east to west, 16.07 north to south.** A tile is 1.28 m
east to west and 1.99 m north to south.

### 3.2 Today's city at K

| Part | Today on screen | Today in metres | A real one | Factor |
|---|---|---|---|---|
| A storey (one wall row, one window) | 32 | 1.67 | 3.0 to 3.4 | 2.0 |
| Entrance door, opening | 18 by 26 | 0.72 by 1.36 | 1.0 by 2.1 | 1.4 wide, 1.6 tall |
| Shop door | 12.4 by 29 | 0.50 by 1.51 | 0.9 by 2.1 | 1.8, 1.4 |
| Window glass | 11.6 by 15.4 | 0.46 by 0.80 | 1.0 by 1.5 | 2.2, 1.9 |
| Shop front (two columns) | 64 wide | 2.56 | 5 to 7 | 2 to 2.7 |
| Street tree | 46 tall | 2.4 | 5 young, 12 grown | 2.1 to 5 |
| Water tank on its legs | 48 tall, 32 wide | 2.5, 1.3 | 9 on its stand, 4 across | 3.6, 3.1 |
| Signal pole and head | 42 | 2.2 | 3.5 | 1.6 |
| Bollard | 12 | 0.63 | 0.9 | 1.4 |
| Quay lantern | 76 | 4.0 | 4.5 | 1.1 |
| Curb top | 2 | 0.08 | 0.15 | 1.9 |
| Paving slab | 16 by 16 | 0.64 by 1.0 | 0.6 by 0.6 | 1 east-west, 0.67 north-south |
| Crosswalk stripe | 7 | 0.44 | 0.5 | 1.1 |
| Yellow line | 4 | 0.16 | 0.1 to 0.15 | 1 |
| Sidewalk | 64 | 2.56 up, 3.98 across | 2.5 to 5 | 1 |
| Road | 64 across, 96 up | 3.98, 3.84 | two cars and a line | 1 |
| A block | 256 by 256 | 10.2 by 15.9 | 60 to 250 | (a game's block) |

The people on screen: a walker 34 px, the policeman 40, the mother 42, the father 43. The parents
are rendered 25 degrees down where everything else is 40, so on screen she stands a fifth taller than
a walker: at the city's camera her 1.68 m would be 32 px, and drawn as she is she reads as 2.2 m.

### 3.3 The decisions

- **One number, K = 25, and every part modelled in its real metres** (mine). A factor per kind is
  then not a decision but a consequence of each thing's real size, which is what "relative size
  stays the same" asks for between the city and the people. Reason: today's parts were never on one
  scale (the street is real, the storeys half, the trees a fifth), so no single factor applied to
  today's drawings would make them agree.
- **A tile stays 32 px** (mine). Plan Q's street is whole tiles at 32 and its widths come from the
  vehicles, which keep their size; a tile of another size moves every one of the 337 reads of
  `Tuning.TILE_SIZE` in 91 files under `src/` and buys no width the footprints ask for.
  Cost: the paving and the crossings have to be modelled so that a 1.28 m by 1.99 m tile holds whole
  ones (5.4).
- **A storey is two rows, 64 px (3.34 m floor to floor), and a facade bay two columns, 64 px
  (2.56 m)** (mine). The facade stays on the tile grid, so `BuildingFacade`'s windows, entrance and
  shops stay addressed by column and row, each now a pair; the top storey carries the cornice, so a
  wall is exactly two rows a storey and a roof is whole rows.
- **New sizes on screen**: a door 2.2 m with its frame, 42 px tall and 28 wide (one bay holds a door
  and its surround); a window 1.0 by 1.5 m, 25 by 29; a shop two bays, 128 by 64; a curb top 0.15 m,
  4 px on a street up and 2.4 across, with its face 2.9 px; a paving slab 0.64 by 0.664 m, 16 by
  10.7 (two by three to a tile); a crosswalk stripe 0.5 m; a young street tree 5 m, 96 px; a lamp
  4.5 m, 86 px; a signal pole 3.5 m, 67 px; a bollard 0.9 m, 17 px; a hydrant 0.75 m, 14 px; a water
  tower 9 m on its stand, 172 px tall and 100 wide.
- **A block is 12 tiles square** (mine; section 8 puts it to the player). Reasons:
  - At two rows a storey a building piece shows its storeys and a roof only if its lot is deep
    enough. On a lot as deep as a block (60 percent of today's lots, `city_walks.out.txt`):

    | Block | Storeys that fit with a roof of at least 2 rows (4 m) | Her home (lot 2 rows short for the doorstep) |
    |---|---|---|
    | 8 | 3 | 6 rows: 2 storeys and a roof; her four floors do not fit |
    | 10 | 4 | 8 rows: four floors and no roof; fits only with a doorstep 1 row deep |
    | **12** | **5** | **10 rows: four floors and a roof of 2 rows** |
    | 16 | 7 | 14 rows |

  - Today's storeys are residential and commercial 2 to 3, industrial 1 to 2, civic 3 to 4, the big
    building at its cap of 4, her home 4 (`City._HEIGHT_TILES`, `HOME_BUILDING_WALL_ROWS`). Her home
    has four floors because the escape climbs the lobby and three hallways and she lives on the
    third (PLAYTEST-131; PLAYTEST-134 2). **12 is the smallest even block that keeps all of them**,
    her doorstep as it is (`HOME_SIZE_TILES` 2 by 2), and the big building one storey taller than
    the rest, as a landmark.
  - It is the player's own ratio: "sidewalk and road become three tiles and everything scales so
    that the relative size stays the same" (inbox #2348), 2 to 3, applied to the block.
  - An even block keeps the route search's cells whole: six cells of two across a block (the signed
    plan's 3.2).
- **The height rule** (mine): a building's height is rolled in storeys from today's table; a lot
  keeps at least two rows of roof where it is four rows deep or more; a lot of three rows is one
  storey and one row of roof. That replaces `City.MAX_HEIGHT_FRACTION` (0.55 of the lot), which at
  12 rows would cap every building at three storeys and the big building with them. The fewest rows
  a building piece has becomes three (`CityGenerator.MIN_BUILDING_ROWS`, 2 today): a storey of wall
  and a row of roof, the same rule as today's "a row of wall and a row of roof" (inbox #1957 in
  minty-gecko) at the new storey.

### 3.4 Plan Q's footprint rule at K

Nothing moves, because the vehicles are already at K:

| | Street running across | Street running up |
|---|---|---|
| Two cars and the line, as seen | 2 × 30.1 + 4 = 64.2 → road 2 tiles, 64 | 2 × 46.7 + 4 = 97.4 → road 3 tiles, 96 |
| The road in metres | 3.98 | 3.84 |
| Sidewalk | 2 tiles, 64 seen, 3.98 m | 2 tiles, 64, 2.56 m |
| The delivery truck (32.3 seen across, 50.2 up) | centred, 15.9 each side | at the curb, 13.8 to the house |
| Street, junction box | 6 tiles, 192 | 7 tiles, 224 |

**The player's three tiles are read as superseded for the street** (mine; told, not asked, in
section 8). A sidewalk of three tiles on a street across is 96 seen: a delivery truck centred on it
leaves 31.9 on each side, which she passes, against "if it's blocking it should actually block"
(inbox #2336 in amber-lemur), and a road of three tiles across has 32 px of slack beside two cars,
against "the road is two cars' footprints and the yellow line" (inbox #2336 in amber-lemur). The
player picked option 1 over a finer grid, and option 1 keeps the vehicles and so their footprints.
On a street up the two rules would allow a sidewalk of three (a centred van leaves 22.9), which would
make both sidewalks 3.9 m in metres; it is not taken, because it widens a street up to 9 tiles (288
of the screen's 640) and the van at the curb no longer shuts it, which was the size the player asked
to aim for (inbox #2336 in amber-lemur). One visible consequence: in metres a sidewalk across is 3.98
m and one up 2.56 m, so the modelled paving shows six slabs across one and four across the other.

## 4. What it does to play

### 4.1 The measurements

From `play_numbers.out.txt` (the constants of main: `WALK_SPEED` 92, `CAR_SPEED` 130 and 185, the
view's half extent 320 by 180, `Stroller.CAMERA_LOOK_AHEAD` 46, 32 up) and `city_walks*.out.txt` (40
generated cities each, walking distance over the walkable tiles from the home to each calm area; the
probe ran the generator of main with `BLOCK_SIZE` set, on streets of 6 both ways).

| | Today | Plan Q | Blocks of 10 | **Blocks of 12** | Blocks of 16 |
|---|---|---|---|---|---|
| A block and a street, px, east / north | 448 / 448 | 480 / 448 | 544 / 512 | **608 / 576** | 736 / 704 |
| Walking it, s, east / north | 4.9 / 4.9 | 5.2 / 4.9 | 5.9 / 5.6 | **6.6 / 6.3** | 8.0 / 7.7 |
| Junctions passed a minute | 12.3 | 11.9 | 10.5 | **9.3** | 7.7 |
| A screen, in blocks (640 × 360 over a block and its street) | 1.15 | 1.07 | 0.83 | **0.66** | 0.44 |
| Next block seen from a junction box's middle, east | all | all | 79% | **66%** | 50% |
| Next junction box first in view walking north, px into the block | 44 (17%) | 44 | 108 | **172 (45%)** | 300 |
| Going round a block instead of along it, extra s | 9.7 | 10.1 | 11.5 | **12.9** | 15.7 |
| Home to the nearest calm area, median, tiles / s | 45 / 15.7 | 45 / 15.7 | | **55 / 19.1** | 65 / 22.6 |
| Home to the second calm area, median, tiles / s | 54 / 18.8 | | | **68 / 23.7** | 82 / 28.5 |
| The nearest calm area, in blocks walked | 3.2 | 3.2 | | **3.1** | 3.0 |
| A median event field (outer radius 120) across, share of a block and street | 54% | 52% | 45% | **41%** | 33% |
| Signal cycle / main road green / longest wait for the side green, s | 17.1 / 8.1 / 12.1 | the same | 19.5 / 10.5 / 14.5 | **21.9 / 12.9 / 16.9** | 26.8 / 17.8 / 21.8 |
| Map, tiles | 160 × 160 | 172 × 160 | 194 × 182 | **216 × 204** | 260 × 248 |
| A calm zone of 2 × 2 blocks, px across | 704 | 736 | 864 | **992** | 1248 |

The event fields' outer radii are from `docs/COSTS.md` (64 rows): a quarter at 110 or less, half at
120 or less, three quarters at 200 or less, the widest 520 (`event_outer_radii.txt`).

### 4.2 What stays, and why

- **Walking speed stays 92 px/s** (mine). She keeps her size, so her stride reads against her body
  and not against the city; every fairness contract is stated over `WALK_SPEED` (a pursuer between
  112 and 148, a telegraph's escape, the horn's 2.2 s across 96); raising it to keep 4.9 s a block
  would take 119 px/s and close the pursuers' band.
- **The screen stays 640 by 360 of the world** (inbox #2336 in amber-lemur). Both sidewalks of a
  street across stay in view (192 of 360), the player's test for the camera (the entry leafy-moose).
- **Every reach of an event and a warning keeps its pixels**: the fields, `Tuning.OUT_OF_SIGHT`
  (420, from the screen's corner), `Tuning.EVENT_STREAM_RADIUS` (900), the badges, the director's
  leads. They are stated over the screen and her walk, and neither changes. A field covers less of a
  longer block (41 percent of a block and street against 54), so a block with one event in it has
  more clear sidewalk before and after it.
- **The crossings and the horn**: the roads keep their widths, so crossing takes 0.70 s across and
  1.04 s up, the horn 1.6 s and 2.2 s (the signed plan's F), the side green 5.0 s against 2.09 s,
  the amber 2.0 s.
- **What a route meets**: a street draws its events by thirds (`StreetLocations.SECTION_ENDS`), not
  by length, and the crowd is a population of the field round her, not of the city (**balance**). So
  a route of three blocks has the same events and the same people as today, 30 percent further apart.
- **The map stays 11 by 11 blocks** (mine). The home's centrality, the spine, the two precincts of
  three blocks, the calm zones and the density table are all stated over blocks (`Tuning.CITY_BLOCKS`
  says to re-measure rather than convert); keeping the count keeps the city's shape. It is 1.72 times
  the area in pixels.
- **The route keeps its blocks** (mine). `CityGenerator.MIN_HOME_TO_PARK_TILES` stays 30: measured,
  the nearest park is still about three blocks from home at 12 (3.1 against 3.2), so the decisions on
  a day's route stay the same in number, and the walk to it is 3.4 s longer. A day walked well stays
  near a minute (out 19 s, the calm, back 19 s) inside the 210 s and 180 s clocks, whose grace is
  untouched.

### 4.3 What moves

- **A block takes a third longer to walk east and 29 percent longer north, and a screen shows two
  thirds of one.** That is the cost
  of people-sized buildings at a fixed speed and a fixed view, and no number here gives it back
  without moving one of the two (mine: neither is moved).
- **The sleepiness meter gains a little on the way**: it fills by the second while she walks
  (`SLEEPINESS_GAIN_WALKING`), and the walk to the park is 3.4 s longer, about 1.4 points. Measured
  at the flip with the day's walk (4.4); no rate is changed ahead of the measurement.
- **The signal cycle is derived from the block** (`Tuning.signal_cycle_seconds()`: twice
  `SIGNAL_PROGRESSION_BLOCKS`, 3, times a car's travel along a block and a street of the main road),
  so it grows from 17.1 s to 21.9 s and the longest wait at a red main road from 12.1 s to 16.9 s.
  The constant's own comment says three is what puts the cycle near a quarter of a minute, which no
  longer holds. **The pick: keep 3** (mine): the wave stays a three-junction wave and the main road
  keeps its larger green; two blocks would give 14.6 s and a main green of 5.6 s, 38 percent of the
  cycle against 47, on the road with five times the traffic. The flip measures both (the stopped share
  on the main road, the mean wait at its crossings) and takes 2 if 3's wait reads as a wait the player
  will not spend; the fairness relation (the side green against the road of 96) holds for either.
- **Numbers stated as a share of the lattice follow it; numbers about how far she sees keep their
  pixels** (mine, the signed plan's three rules of 3.1 extended to the block). Following it:
  `WayOn.LEG_TILES`, `ResistanceDirector.NEAR_THE_MARK`, `RuledRoadblockGround.TASK_ROW_CLOSE_BY`,
  `StreetTrees.STREET_TREE_PIT_SPACING`, `CarFreeStart`'s block, `RoadClosure`'s rect, `ParkPeople`'s
  block area, `MastSites`' block middle, and the signal cycle above. Keeping their pixels:
  `Tuning.EVENT_DRAW_AHEAD` (today `(BLOCK_SIZE + STREET_WIDTH) × TILE`, 448; it is how far ahead a
  unit is drawn, a matter of sight), `SeenThings.ON_HER_STREET_PX`, `RouteLine.OFF_THE_LINE_PX`.
  Every one is named in the flip's pull request with its old and new value.

### 4.4 Measured at the flip, not before

Per **balance**, nothing is derived that can be measured: at the flip, on main and on the branch,
`tests/probes/placement_cells.gd` and `placement_rows.gd` (what a day places, by cell and by row),
the four measures of a day (placed, live in the stream radius, on screen at once, met on a route),
the walk of a day (`tests/probes/m184_route_timing.gd`, days 6 to 14 against their clocks), the
crowd's speed and stopped share on the main road under both cycles, and the generator's suites over
their seeds. If a route rule or a calm-area count fails on blocks of 12, the flip waits and the
measurement goes to the player.

### 4.5 What the plan needs from the camera (the entry leafy-moose)

- **Walking along a street across**, she sees the next junction box from the middle of the one she
  is in, as today, with a lead of **176 px** ahead of her (today 46): the box's near edge is 496 px
  from the middle at blocks of 12. That leaves 144 px of the view behind her (274 today).
- **Walking up or down**, no lead gives today's look-ahead: the view is 180 px half high. A lead of
  **120 px** shows the next box 84 px into a block of 384 (22 percent; 17 percent today) and leaves
  60 px behind her (148 today). The camera's design decides where between; these are the two ends.
- **At her front door in the morning** the view has to hold her building's front up to her floor:
  four storeys are 256 px over a 2-row doorstep, and her floor's window, the third, stands 192 to
  256 px above the sidewalk, where a view centred on her shows 180 px. The neighbor's boarded window
  on her floor (PLAYTEST-134, statement 4 overturned the same day back to her floor) is out of view
  without it.
- Everything else of the signed plan's section 10 stands.

### 4.6 The guarantees

| Guarantee | What could break it at blocks of 12 | What holds it |
|---|---|---|
| The lattice is fixed; no purpose change moves a walkable tile (**city**) | nothing: the modulo changes, not the rule | `tests/test_blocks.gd` on the new map |
| Two calm areas reachable, checked before each closure; a day's narrow target reachable (**city**) | longer streets between junctions, the same graph | `tests/routes_closures_rig.gd`'s suites, `tests/test_resistance_reach_narrow.gd`, on the 12 fixture from B |
| Counting routes is a max flow on the junction graph (**city**) | none: 11 by 11 blocks, the same graph | `tests/test_routes_lattice.gd` |
| No building one tile high, now a storey and a roof (**city**) | the generator's cuts at 3 rows | `tests/test_generator.gd` over its seeds on the 12 fixture (B); `tests/probes/no_one_tile_buildings.gd` |
| The horn walks the road; the side green is the contract; the amber's front half (**crowd-traffic**) | nothing: the roads keep their widths; the cycle grows | `tests/test_tuning_fairness.gd`, unchanged relations |
| A lane has a capacity; separation is positional (**crowd-traffic**) | longer lanes hold more cars at the same count | the traffic measured at the flip (4.4) |
| The telegraph contract; nothing pops in; the lethal field's room (**events**) | nothing: the screen and her speed keep their pixels | `EventDef.validate()`; `tests/test_no_pop_in.gd`; placements measured (4.4) |
| A density is measured, not derived; a number that moves regenerates `docs/COSTS.md` (**balance**) | the lattice-stated numbers of 4.3 | the flip's measurements; `tools/cost-table.sh` in the commit that moves a number |

## 5. The art pipeline

### 5.1 A kit of parts, not one model per building

**One Blender kit of parts, rendered offline at K, put together at run time per building** (mine).
Reasons:

- Every city is generated from its seed (`CityGenerator`), and the web build cannot run Blender:
  the lots are 1 to 22 tiles wide and 2 to 22 deep today (`city_walks.out.txt`), so no finite set of
  whole-building models covers them.
- A building's state changes by day along its arc (lived in, boarded, burnt, the lights at dusk, the
  blackout), and today's facade already composes those from parts (`Building`, `BuildingFacade`).
- One model per unique building is still the right form where there is one of it: the power
  station, her home's front with its doorstep, the civic portico. Those are whole models in the same
  kit file.

### 5.2 The camera, the scale, the light, the line

- **One Blender scene file of parts**, built by a script with no window
  (`blender --background --factory-startup --python <kit.py>`), every part in metres and the scene
  scaled by **K = 25** (one constant in the script, the city's scale), so one unit is one pixel of
  the game as in every model so far.
- **The vehicles' camera**: orthographic, 40 degrees down (`car.py`'s `PITCH`), looking north.
- **The vehicles' shading and line**: the light from above and from the viewer's side, the four
  tones of `car.py`'s ramp, the 0.8 px outline and 0.55 px folds, the game's palette, and each
  district's tint multiplied in by the game as today. The parents' own light (from the south-west,
  `figure.py`) is not the city's; it stays theirs.
- **A second light that only casts shadows**, the long shadows' sun (coral-hedgehog: half the height
  to the west and half to the south). A facade faces the viewer and is lit as today; what it casts
  falls south-west.
- **Each part is rendered three times**: colour; shadow (what it casts, pressed flat, white with its
  coverage as alpha, as `shadows.py` does for the crowd); and height (each pixel's height above the
  part's floor in screen pixels, the plaid-puffin height picture). The height picture is kept in the
  evidence and installed only when a way of drawing reads it (5.8).
- **Determinism**: the same script run twice writes the same PNGs, and no file names a folder of the
  machine (**illustrated-png**).

### 5.3 The parts

| Group | Parts (each in the district styles, each state a picture or an overlay) | Size on screen |
|---|---|---|
| Ground floor bays | plain wall, window, entrance door, shop front (two bays: grocer, café, pharmacy, sign shop; plain, awning, shuttered), loading door, burnt, boarded | 64 × 64, a shop 128 × 64 |
| Upper bays | window dark, lit, shuttered dark and lit, boarded, burnt, tall window, plain | 64 × 64 |
| Top of the wall | cornice strip; the corner returns at either end | 64 × 16, 8 × 64 |
| Overlays on a wall | fire escape a storey high, poster, graffiti | per storey |
| Roof | roof surface, its four parapet edges and corners | 32 × 32 tiles |
| On the roof | water tower, condenser, exhaust fan, large unit, duct run, skylight, vent stack | the water tower 100 × 172 |
| Unique | power station (and its stacks, lit clerestory), her home's front and doorstep (open, sealed), civic portico | whole models |
| Ground | sidewalk, curb on each edge, road, the yellow line, crossings both ways, main road and its crossings, alley, plaza, courtyard, quiet square, precinct, grass, sand, the quay and the bulkhead, cracks and damage layers | 32 × 32 tiles |
| Furniture | street tree and its pit, lamp, signal pole and head (four facings), bollard, hydrant, bench (two facings), the quay's lantern and rail, the swing frame, statue, fountain, the tunnel mouth, the bridge deck | at K |

Not in the kit (mine): what an event stands (a market stall, café tables, scaffolding, a skip, the
closures' barriers, the checkpoints). Their ground is set by the sidewalk and the "solid at half the
silhouette" rule (the signed plan's 5.2 table), which this plan does not move; each is modelled at K
when it is next drawn, under velvet-magpie and the clips. Not in it either: the escape's interior,
which is its own scene and a later entry of the same kind.

### 5.4 Ground tiles that repeat

- A tile is 1.28 m east to west by 1.99 m north to south. **Every pattern in a tile is a whole
  number of repeats of it** (mine): two by three slabs of 0.64 by 0.664 m; on a crossing over a road
  running across, two stripes of 0.5 m to a tile north to south; over a road running up, one stripe
  and one gap of 0.64 m to a tile east to west; the yellow line on a tile's edge (two-lane roads) or
  down its middle (the three-tile road).
- **A tile is rendered from the middle of a three-by-three patch** of its own ground, cropped to its
  32 by 32: the lines, the light and the curb's face run across its edges as they would in the next
  tile, so a seam never shows a line that the next tile does not continue.
- The variants, the damage and the grass stay layers composed at run time as today (the
  **illustrated-png** reference on ground tiles); each layer is rendered from the same patch.
- Ground tiles stay opaque and stay 32 px, so the ground page keeps its size.

### 5.5 Shadows

- **A building's shadow is worked out at run time from its lot and its height**, the lot swept along
  the sun (mine): 12.5 px west and 8.04 px south on the screen for each metre of height. A building
  of three storeys (10 m) shades 125 px of the street to its west and 80 px to its south, where
  today's shadow is one tile. `BuildingShadows` keeps its rule of a union of footprints and changes
  only how far the union is swept.
- **What stands on a roof casts the shadow pressed from its model**, placed by striped-raven's rule:
  on its roof, and past the roof's edge moved down by the wall's drawn height or onto a lower roof. A
  water tower's top, 9 m over its roof, falls 112 px west and 72 px south.
- **What stands on a roof stands where its picture's top stays inside its own lot** (mine), so
  nothing on a roof covers the street behind the building: a tower of 172 px stands within 20 px of
  the front of a roof 6 rows deep, within 84 px of the front of one 8 rows deep. It stands beside
  today's rule that nothing stands in a roof's outermost column.
- **Street trees are young trees, 5 m (96 px), and are planted where the crown covers no road**
  (mine): along the north sidewalk of a street across (the crown falls on the building's front,
  between its doors) and along streets up (it falls on the sidewalk ahead). A tree on the south
  sidewalk of a street across would hide the near lane and half the far one under its crown (the
  crown is 48 to 96 px above its foot, the road 48 to 112). The rarity of trees
  (`StreetTrees`, the player's word that trees read like obstacles) is unchanged.

### 5.6 One view

The city's camera never turns and the buildings stand square to it, so **every part has one view**
(mine). A thing that faces a street has one picture per facing it is stood in: a signal head four, a
bench two. Nothing is mirrored unless the mirrored picture is the true one, by **illustrated-png**'s
check. The eight views stay for what moves (people, vehicles).

### 5.7 What the generator hands the drawing

Nothing is rendered at run time. The generator and the city hand `Building` the facts it already
holds, counted in bays and storeys instead of columns and rows (mine):

- the lot, its storeys and its rows of roof; the district and its style and tint; its condition;
- the entrance's bay, the shops' bays, a loading door's bay, the windows lit at dusk, the bays a
  neighbor's roof covers, the fire escapes' bays, the posters' places;
- the roof's cells and what stands on each;
- its height in metres, for its shadow.

`BuildingFacade` answers in pixels as today (`foot()`, `head()`, `entrance()`, `shops()`,
`windows()`), so its readers (`BuildingFire`, the poster walls, the doors figures go in at, the home's
neighbor's window, `CityFronts`) need no change of meaning. A data-layer table generated by the kit's
script, `CityKit` (mine; the vehicles' `VehicleFootprint` is the pattern), names each part's picture,
its anchor and its size, so no drawing code writes a part's size by hand. **Whatever reads a picture's
size to place something** (`Building` reads a region's height to set an offset today) **gets that
number as a constant of its own first**, so the canvas decides nothing (**illustrated-png**).

### 5.8 The atlas budget, and plaid-puffin

- Today's pages hold 16.2 MB as RGBA; the buildings' page is 390 × 608 (0.24 megapixels, 0.9 MB),
  the ground's 206 × 240 (`atlas_pages.out.txt`).
- The kit's parts are twice as large each way and half as many on a facade (a bay is two of today's
  columns): the buildings' page about doubles, to about 0.5 megapixels; the water towers, trees,
  lamps and signals add about 0.4; the ground does not change. About 1 megapixel more, 4 MB as RGBA
  and about half a megabyte of download (an estimate from the parts' sizes, measured at each
  install).
- **The budget** (mine): the kit's pages stay under 2 megapixels in all, 8 MB as RGBA, checked from
  the bake's manifest in every pull request that installs a part.
- **plaid-puffin**: the player chose the car in two halves over a shader (inbox #2305 in
  round-penguin); buildings are sorted at the south edge of their lot, which is right because a lot
  is the building's whole picture and nobody stands inside it. The rule of 5.5, nothing on a roof
  reaches out of its lot, keeps that true at K without a shader. The height pictures are kept in the
  evidence so that the shader, if it is ever tried, has them; they are installed only then, at about
  a quarter more texture. Taller fronts hide more of the stroller behind a corner (the trial's
  `buildings.png`), which is plaid-puffin's reading and unchanged.

### 5.9 How the pictures reach the game

- **A direct PNG family of its own**, `art/illustrated/city/` (mine), since the parts do not fit
  today's SVG canvases: as each part is installed, the SVG it replaces is deleted with its membership
  lines (**illustrated-png**, "Rendered from a model"). The player's "model in blender" (inbox #2348)
  is the use that a conversion waits for.
- **One gathering pull request shows every part beside today's at the game's size**, enlarged in
  hard pixels, and the player decides one by one; a part reaches the game after its yes
  (**illustrated-png**; inbox #2209 in woolly-raven).
- The script, the `.blend`, the settings and the commands are kept in the family's evidence folder
  with its README, linked from `docs/GRAPHICS.md`.

## 6. What the signed plan keeps and what changes

| Signed plan | At K, blocks of 12 |
|---|---|
| 1, the lattice: streets up 7, across 6; tile 32; map 172 × 160 | streets the same; blocks 12; map 216 × 204 |
| 3.1 `StreetLattice` of four numbers | the same four; `BLOCK_SIZE` 12 at the flip; a fixture of blocks 12 beside the 7-and-6 one from A |
| 3.2 route cells as bands; alleys on even tiles; the footing | six cells of two across a block; the rest unchanged |
| 3.3 the cycle "does not move" | it moves with the block: 21.9 s (4.3) |
| 3.4 to 3.6 lanes, turns, cars, horn | unchanged |
| 4, 5, 6 vehicles, bodies, what blocks a sidewalk, what spans a street | unchanged: the footprints and the sidewalk are the same |
| 7 saves dropped once at G; recipes converted at G | dropped once at the flip (G′), which converts blocks as well |
| 8 the order | G becomes G′; the kit's pull requests come between G′ and H (section 7) |
| 10 the camera: nothing needed | the camera's needs of 4.5 |
| 11 the backing truck | the same question; the kit draws a loading door where it backs in on a street across, so "a wall that has no gate drawn" is no longer true there; on a street up the building's side is edge-on and shows no gate either way |

## 7. The order of pull requests

The first step comes before anything else, and the player judges the scale on it.

| | Mechanism | She sees after it | Stays at today's size | Meets |
|---|---|---|---|---|
| **S** | **One street corner at K, beside today's** (evidence, no code). In Blender: one junction box of a street across and one up, the four corners of its blocks (a three-storey front with her door, a shop, windows, a cornice, a roof with a water tower and its shadow, a two-storey front), the sidewalks, curbs, a crossing each way, the yellow line, a young tree, a signal and a lamp; the mother pushing the stroller at a door, a walker, a crowd car and a delivery truck at 1.9 in their lanes. In the game's pixels, enlarged in hard pixels, today's same corner beside it. Then the whole screen, 640 by 360, round that junction at blocks of 10, 12 and 16, so the block is chosen on a picture | nothing in the game | everything | the clips branches (art-real-size-moving-vehicles, art-real-size-standing-scenes) use the same vehicles; the size studies (#2338, #2339) |
| A | The lattice is one object (as signed), with a fixture of blocks 12 | nothing | everything | as signed |
| B | The generator on an odd lattice and on blocks of 12: heights in storeys (`ROWS_PER_STOREY`, 1 until M2), the height rule of 3.3, the fewest rows 3, the courtyard 6, her home's lot 10, alleys, the footing, the lessons' route of day 1; tested on both fixtures | nothing | everything | the city skill's "No building is one tile high" text moves from rows to a storey and a row (the change flagged to the player with the pull request) |
| C, D, E, F | As signed (cells as bands, six to a block of 12; lanes; spans; the horn) | F: the horn from the nose | everything | as signed |
| K0 | **The city kit's pictures** (evidence and scripts): every part of 5.3 at K beside today's, the ground tiles laid out repeating, the shadows, the height pictures, the budget | nothing in the game | everything | plaid-puffin (the height pictures); velvet-magpie (what blocks is taken from a model: the kit is no event's body) |
| M1 | **The ground from the kit**: every ground tile and layer, the three-tile crossings and the line tile the flip needs | real paving, curbs and crossings on today's streets | buildings, furniture, vehicles | can come before A; G′ takes its three-tile pictures from it |
| G′ | **The flip: streets up 7 and blocks 12 at once.** `ROAD_TILES_UP` 3, `BLOCK_SIZE` 12, the generator's lots for storeys of two rows, save format 4, the 26 recipes converted (a tile kept at its offset from the nearer edge of its block or street; a road position lane to lane), the numbers of 4.3, `docs/CITY.md`; the measurements of 4.4 | wider streets up, blocks half as long again, a larger map, the cycle at 21.9 s; buildings still drawn a storey a row, so with deeper roofs | the drawing of buildings and furniture; every vehicle | the camera (leafy-moose) is in by now (4.5); everything with a recipe or a pinned tile |
| M2 | **Buildings from the kit**: `ROWS_PER_STOREY` 2, bays of two columns, the facades, doors, shops, windows, cornices, roofs, fire escapes, posters, her home's front, the power station, the civic portico, the burnt and boarded states, the dusk lights and the blackout, the burning building's fire refitted to the new front; building shadows by height (5.5). No tile moves | buildings at people's scale: a door a head taller than a walker, real shops, real shadows | furniture and roof things; vehicles | the backing truck's loading door (6); #2341 men out of vehicles (doors they go in at are where `BuildingFacade` says) |
| M3 | **Furniture from the kit**: trees by the crown rule, lamps, signals, bollards, hydrants, benches, the quay, the park's swing, the statue and fountain, the tunnel and the bridge | a street at K | roof things; vehicles | the traffic lights' heads (`TrafficLightDrawer`) read the new pictures |
| M4 | **What stands on roofs, from the kit**: water towers and the rest at K with the shadows of their models, placed by the rule of 5.5 | the water towers and their shadows | vehicles | striped-raven's rule, with the model's shadow |
| H, I, J, K | As signed: the crowd's cars, the parked vehicles, the event vehicles, the crash at 1.9 | real-size vehicles beside real-size doors | nothing at the end | #2316, #2318, #2327, #2328, the riot van, #2341, #2342, as signed |

After them: the noise pass (the player's), the clips of every object at its new size taken again on
the new city (the branches art-real-size-moving-vehicles and art-real-size-standing-scenes, evidence
only), what an event stands modelled at K as each is next drawn, the escape's interior at K.

**Why the buildings before the vehicles** (mine): the door was the player's complaint when they saw
vehicles at real size beside it (inbox #2348, said of the pictures of plan Q), and "nothing with
vehicles is judged before it is seen at the right sizes" (inbox #2336 and #2343 in amber-lemur). With
M2 first, the first real-size vehicle the game shows stands at a real door. The other order (H to K
first) is possible, since the two touch different files, and only shows the mismatch the other way
round for longer.

**Why G′ is one flip** (mine): saves are dropped and recipes converted once, and the lots that M2
draws are already the lots of G′, so M2 moves no tile and drops no save.

**The running work, each once:**

| Work | Where it meets this plan |
|---|---|
| The signed plan's A to K | A gains a fixture of blocks 12; B gains the storeys; G becomes G′; the rest unchanged |
| leafy-moose, the camera | its design takes 4.5's needs and is in by G′ |
| plaid-puffin | the kit keeps height pictures (5.8); taller fronts, the same rule |
| The clips of every object at its new size | taken again after M2 to M4, so the vehicles are seen beside the city at K |
| #2316 repair van, #2318 ice cream truck, #2327 moving vans, #2328 backing truck | models at 1.9 already at K; installed with I as signed; the backing truck's loading door is M2's |
| #2341 men out of vehicles, #2342 crash | as signed (after J, at K) |
| #2311 parents (merged) | they keep their pictures; their camera of 25 degrees is told (section 8) |

## 8. For the player

One question meets the board's test: the player asked for blocks drawn bigger and did not say by how
much, and the amount is felt in every minute of play. Everything else is built on the pick and told.

### how-big-a-block

- **Question:** how big is a block, now that the buildings are drawn at people's size? (built on my
  pick)
- **Context:**
  - **People and vehicles keep their sizes**, and the city is modelled around them: a storey 64 px,
    a door 42, a shop 128 wide. The streets keep their widths, which the vehicles' footprints set.
  - **A block today is 8 tiles.** At people's size her building's four floors and its doorstep do
    not fit in it, so 8 is not an option.
  - **Walking speed and the screen stay as they are**, so a bigger block is longer to walk and
    shows less of itself on screen. A route to the park stays about three blocks.
  - **Option 1, 10 tiles.** A block and a street take 5.9 s to walk (4.9 today), and a screen shows
    0.83 of a block (1.15 today). Her front door stands one row back from the sidewalk instead of
    two, and buildings are at most four storeys.
  - **Option 2, 12 tiles, your "three tiles for two".** 6.6 s, 0.66 of a block; the walk to the
    nearest park 19 s (16 today). Every building keeps the floors it has today, her door as it is.
  - **Option 3, 16 tiles, the city's own scale.** 8.0 s, 0.44 of a block; the walk to the park
    23 s. The deepest roofs; the screen seldom shows two junctions of a street at once.
  - **What it costs to change later:** one number, a dropped save and the recipes converted again.
  - **My pick:** option 2. It keeps every building and her home as you know them at the smallest
    block that does, and it is your own ratio.
  - **You:** 
  - **Me:** 

**Told, not asked:**

- the streets keep their widths: three-tile sidewalks would let her pass a van in their middle on a
  street across the screen, and a three-tile road there would leave room beside two cars;
- her walking speed is unchanged, so a block takes longer to walk; the camera looks further ahead to
  make up for it;
- the parents are drawn from a lower camera than everything else and stand 42 px tall, as tall as a
  door; the walkers are 34;
- shadows are cast by the real heights: a three-storey building shades 80 px of the street in front
  of it and 125 px to its west;
- a water tower stands where it covers nothing of the street behind its building; street trees are
  young trees, planted where their crowns cover no road;
- the traffic lights' cycle grows from 17 s to 22 s, unless the measurement at the flip says to
  shorten it;
- from the flip until the buildings from the kit arrive, the bigger blocks carry today's buildings,
  with deeper roofs;
- saved runs are dropped once, at the flip;
- what an event stands (a stall, a skip, scaffolding, barriers) keeps its ground and is modelled at
  people's size when it is next drawn; so is the inside of her building on the last night.

## 9. Not measured, and the risks

- **The block of 12 is measured with streets of 6**, since the generator of main cannot lay streets
  of 7 before the signed plan's A and B; the routes there will be a little longer.
- **The generator at blocks of 12 ran over 40 seeds but was not checked**: none of its suites ran on
  it, and the lots under 3 rows (8 percent of lots are 2 rows deep in the probe at blocks of 12) are B's to
  recut.
- **The atlas budget is an estimate** from the parts' sizes.
- **Nothing was rendered of the kit**: the projection probe measures sizes through Blender's camera,
  not pictures. The first step is the picture.
- **What a day places, the stopped share under each cycle and the meter's gain on the longer walk**
  are the flip's measurements (4.4).
- **The largest risk** is the look of a block that is a third longer at a fixed view: the route
  decision comes 30 percent less often. The camera's lead (4.5) gives back the look-ahead across the
  screen and most of it up the screen; nothing gives back the time. If play shows the gap, the lever
  is the block (option 1 of section 8), not her speed.

## 10. The probes

In `round2/probes-opus/`, each with its output beside it. The scratch export of main was deleted
when done.

| Probe | What it measured | Output |
|---|---|---|
| `sprite_bounds.py` | the people's and the police car's opaque size in the game's PNGs | `sprite_bounds.out.txt` |
| (reading of SVGs and model scripts) | today's city in pixels and in metres | `today_city_px.out.md` |
| `scale_projection.py` (Blender, headless) | the city's parts at K through the vehicles' camera; shadows; lots in rows | `scale_projection.out.json` |
| `city_walks.gd` (Godot, headless, `tools/test.sh probes/…` in the scratch) | over 40 seeds: home to the nearest and second calm area, lot depths and widths; run at blocks of 8, 12 and 16 | `city_walks.out.txt`, `city_walks_b12.out.txt`, `city_walks_b16.out.txt` (and `.raw.txt`) |
| `play_numbers.py` | walking, screen, look-ahead, detour, signal cycle, map, field share, camera lead, from main's constants and the walks | `play_numbers.out.txt` |
| (the cost table) | every event's outer radius | `event_outer_radii.txt` |
| (the baked pages) | today's atlas sizes | `atlas_pages.out.txt` |
