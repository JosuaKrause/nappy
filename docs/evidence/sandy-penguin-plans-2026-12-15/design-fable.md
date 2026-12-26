# The city at people's scale: the Fable planner's plan

Round 2 of the design of the queue entry golden-pelican (real-size vehicles on footprint-sized
streets). It answers `task-city-scale.md` and extends the signed `plan.md`, whose section numbers
and pull requests A to K are cited as they stand. Read against main at 94d9ef2d7. Every number is
from a probe in `round2/probes-fable/` (named beside it), from `plan.md`, or worked out here from
constants named beside it. Nothing is built.

Words, as in `plan.md`: a **street running across** runs east to west on the screen, a **street
running up** north to south; a **footprint** is the box on the ground a thing stands on; she needs
**28** px to pass. New here:

- a **front** is the wall of a building that faces the camera (its south wall, the only one drawn);
- a **storey** is one floor of a front, and a **bay** is the width of front that holds one window
  or one door;
- the **kit** is the set of modelled parts a front, a roof and the ground are put together from;
- a **unit** is one pixel of ground across the screen in a model. The vehicles' and the parents'
  camera looks down 40 degrees, so a unit of height is drawn as 0.766 px and a unit of ground
  running away from the camera as 0.643 px.

**Marked as mine** means: the planner's proposal, not the player's words, and open to their
overturn.

## 1. In short

- **The scale is per kind, because the player's own rules pin one kind already.**
  - **Fronts take 2**: a storey is 64 px (2 tiles), a bay 64 px (2 tiles), a door 32 px wide and
    54 px high. It is the least whole-tile factor at which she walks through a door.
  - **Streets take 1**: the sidewalk stays 64 and the road 64 across and 96 up, as signed. The
    footprint rule fixes them in pixels, and people and vehicles keep their sizes.
  - **Blocks take 1.5**: 12 tiles (384 px), the player's own number. The city stays 11 by 11
    blocks, so the map is 216 by 204 tiles.
  - **A tile stays 32 px.**
- **Walking**: a block takes 4.2 s where it takes 2.8; from one junction to the next 6.3 to 6.6 s
  where it takes 4.9. Measured on 12 generated cities, the nearest calm area is 18.1 s from home
  (16.7 today) and a route to a calm area 50.8 s in the median (44.5). Walking speed does not
  move.
- **The screen** holds one block and both its junctions walking across (1.05 periods of the
  lattice, 1.33 under the signed plan), and 0.62 of a period up the screen (0.80).
- **No reach, no crossing time, no horn and no noise number moves.** One number of the meters
  does: the rate a calm zone fills the meter at goes from 21 to 14 times the sidewalk's, since on
  a zone half as long again one walk across would fill it (3.5). What moves by its own formula is
  listed in 3.4; what one round of measurements at the flip settles is listed in 3.5.
- **The city is one kit of parts modelled in Blender**, rendered by the vehicles' camera and
  assembled by the game per building as today. A probe renders a piece of street that way
  (`probes-fable/p4_kit_corner.png`): the building fills exactly its lot, the paving repeats, and a
  water tower's shadow lies on its roof.
- **The order**: one picture first (a street corner at the new scale beside today's). Then the
  signed A to K, with G flipping the block with the streets, and six new pull requests (L to P and
  R) for a front's grid, the kit, the fronts, the ground, the roofs and shadows, and the furniture.
- **One fork for the player**: the sidewalk of three tiles they sketched against the footprint
  rule they set. It is judged on the first picture.

## 2. The scale

### 2.1 Measured today

`probes-fable/p1_sizes_today.py` reads the people's rendered pictures (the box of their opaque
pixels, standing) and the buildings' drawings (the openings in the SVGs).

| Thing | Today, px (wide by high) |
|---|---|
| The mother, standing, from the front | 14 by 45 |
| The father | 16 by 45 (47 from behind) |
| A passer-by of the crowd | 20 by 39 from the front, 13 by 38 from the side |
| The policeman on foot | 24 by 43 |
| The stroller | 22 by 34 from the front, 32 by 34 from the side |
| A storey (one wall tile) | 32 high |
| The entrance door: its pair of leaves | 16 by 19.2, each leaf 8 wide |
| The entrance door: the whole opening, fanlight included | 18 by 26 |
| A shop's door: its leaf / its opening | 12.4 by 23.8 / 20 by 30 |
| A window's opening (the tall kind) | 13.2 by 16.4 (16 by 23) |
| A shop front (two wall tiles) | 64 by 36, its display window 28 by 18.2 |
| The sidewalk | 64 |
| The water tank on a roof | 38 by 56 |
| A street tree | 40 by 46 |

A door's leaf reaches 43 percent of her height, and the whole opening of the entrance, fanlight
included, 58 percent. A street tree is as tall as she is.

### 2.2 What a real city's ratios make them

Taken over a person of 1.68 m, and through the camera the people are rendered with: her model is
45 / 0.766 = 58.7 units high, so a height true to her is drawn at (ratio × 45) px and a width at
(ratio × 58.7) px (`probes-fable/p3_numbers.out.txt`, section 1).

| Part | Today | True to her | At 1.5 | At 1.9 | At 2 |
|---|---|---|---|---|---|
| Door leaf, high (2.03 m) | 19.2 | 54.4 | 28.8 | 36.5 | 38.4 |
| Door opening with its fanlight | 26 | n/a | 39 | 49 | 52 |
| Door leaf, wide (0.90 m) | 8 | 31.5 | 12 | 15.2 | 16 |
| Storey (2.9 m) | 32 | 77.7 | 48 | 60.8 | 64 |
| Window, high (1.3 m) | 16.4 | 34.8 | 24.6 | 31.2 | 32.8 |
| Window, wide (0.9 m) | 13.2 | 31.5 | 19.8 | 25.1 | 26.4 |
| Shop front, wide (5 m) | 64 | 174.8 | 96 | 121.6 | 128 |
| Sidewalk (2.5 to 3.5 m) | 64 | 87 to 122 on a street up; 56 to 79 deep on a street across | | | |

The vehicles are not true to her by this measure either, and the player has taken them as real
size: the crowd's car at 1.9 stands on 88.5 by 46.7 units, which is 2.5 by 1.3 m against a real
car's 4.5 by 1.8. Real size in this game means that a person fits what they use: the seat and the
door of a car (the size study, the record striped-wombat), and here the door of a house. A shop
front of 128 px is 0.73 of true and a storey of 64 px 0.82, where the car is 0.74 of true in its
width and 0.56 in its length: the fronts are no further from her than the vehicles are.

### 2.3 Decision: fronts take 2

- **A storey is 64 px, two tiles. A bay is 64 px, two tiles.** A door is 32 px wide (one tile)
  and 54 px high under a lintel; a window's opening is 26 by 33; a shop front is two bays, 128
  wide, with a door of 32 by 54 and a display window. Every part is modelled anew at these
  measures; none is today's drawing enlarged, since at 2 today's door leaf would be 38 px under a
  fanlight and still end at her chin.
- **The player:** "right now for example the door is also too small -- so maybe it is worth
  fixing at that level"; "the shops were also always too small. let's redraw everything there to
  fit"; and the option they chose reads "doors as tall as a person" (inbox #2348).
- **Reason.** A door she fits needs 54 px and a lintel, so a storey of 60 or more. In whole tiles
  that is two. At 1.5 a storey is 48 px and the entrance's whole opening 39, under her head (45)
  and the father's (47). At 1.9, the vehicles' factor, the opening clears them (49) but a storey
  is 60.8 px, which is no whole number of tiles; a front whose rows are not tiles no longer lines
  up with its lot, its collision, its posters and its fire escapes (`Building`: "Both bands are
  whole tiles"). That the fronts come out at 2 where the vehicles came out at 1.9 is the same
  finding twice: both were drawn for the same small city.
- **Cost.**
  - A storey of 64 is 0.82 of true (77.7). Three tiles (96) would be 1.24 of true and would need
    blocks deeper than 12 to keep a roof showing.
  - A front holds one window every 64 px where it holds one every 32.
  - Every picture of a front takes four times the area (4.1).
  - A wall of two storeys is 128 px and of three 192, beside a street of 192 or 224.
- **What follows for the rules that count rows** (each is mine):
  - a building's height is rolled in storeys with today's ranges read as storeys (homes and shops
    2 to 3, industry 1 to 2, civic 3 to 4, a big building 5 to 6, `City._HEIGHT_TILES`), and capped
    as today at 0.55 of its lot's depth, rounded down to whole storeys;
  - **no building is under three rows deep**: a storey of wall and a row of roof. This is the
    player's rule that no building is one tile high (inbox #1957 in minty-gecko), "one row of wall
    and one row of roof at the minimum", restated for a wall two rows high.
    `CityGenerator.MIN_BUILDING_ROWS` goes from 2 to 3. On a block of 12 the generator stands 155
    of 1,876 lots two rows deep (`probes-fable/p2_block12_blocks11.out.txt`); those are joined to
    a neighbor or recut as today's one-row pieces are;
  - her own building keeps its four floors (the lobby and three hallways; she lives on the third,
    PLAYTEST-134): eight rows of wall. Its lot is ten rows deep on a block of 12, so two rows of
    roof show. On a block of 8 it would not fit, which is one reason the block grows (2.5).

### 2.4 Decision: streets take 1, as signed

- **The sidewalk is 2 tiles (64 px) on every street; the road is 2 tiles on a street running
  across and 3 on one running up.** `plan.md` sections 3 to 6 stand as written: the lanes, the
  horn, the junction box of 7 by 6, the table of every blocking object (5.2).
- **The player:** the road is two cars' footprints and the yellow line; a blocking object leaves
  no gap of 28; a van stands in the middle of the sidewalk unless at the curb it already shuts it;
  "we don't need to add the margins" (inbox #2336 in amber-lemur, inbox #2348). The task's reading:
  the street widths still follow the footprints.
- **Reason.** The rule is written in pixels of footprints, and nothing it reads moves: she is 28
  wide, a van stands on 32.3 px of depth on a street across and on 50.2 of width on one running up.
  A van shuts a sidewalk only if the sidewalk is under its own size and 56 more:

  | Sidewalk | Delivery van on a street across | on a street up |
  |---|---|---|
  | 64 (signed) | centered, 15.9 / 15.9: shut | at the curb, 0 / 13.8: shut |
  | 80 | centered, 23.9 / 23.9: shut | centered, 14.9 / 14.9: shut |
  | 88 | centered, 27.9 / 27.9: shut by 0.1; the ice cream truck leaves 28.1 | shut |
  | 96 (three tiles) | centered, 31.9 / 31.9: **open** | centered, 22.9 / 22.9: shut |
  | 128 (twice today's) | 47.9 / 47.9: open | 38.9 / 38.9: open |

  (`p3_numbers.out.txt`, section 2.) The streets were sized by real-size vehicles, and the vehicles
  by people, so the streets are at people's scale already: 64 px is a sidewalk of 1.8 m on a street
  running up and, through the camera, of 2.8 m on one running across.
- **The player's sketch, "sidewalk and road become three tiles and everything scales so that the
  relative size stays the same"** (inbox #2348), is therefore not built as street widths: on a
  street running across a van would leave 31.9 px on each side and she would walk past it, and the
  road would carry 31.8 px of the margin they said is not needed. Its number, 1.5, is built where
  nothing pins it, in the block (2.5). This is the fork of section 6.
- **A tile of another size was weighed and dropped.** Scaling the whole lattice by the tile (48 or
  64 px) scales the streets with it: sidewalks of 96 or 128, open beside every van. A smaller
  tile is no better: she is 28 wide, a tile leaves her 2 px on each side, and `Tuning` says of a
  sidewalk with that clearance that it "made walking a street feel like threading a needle".
- **Cost.** Fronts twice as high stand beside streets that did not widen: a street running across
  is 192 px between a wall of 128 to 192 and the roofs of the block below it. The street reads
  narrower than a real one would beside such houses. It is what the first picture is for.

### 2.5 Decision: a block is 12 tiles; the city stays 11 by 11 blocks (mine)

- **`BLOCK_SIZE` goes from 8 to 12** (256 to 384 px). The lattice's period is 19 tiles (608 px)
  along a street running across and 18 (576 px) along one running up. The map is 216 by 204 tiles
  (6,912 by 6,528 px) where the signed plan has 172 by 160.
- **The player** chose the city drawn bigger around the people, blocks named among what grows, and
  sketched one and a half (inbox #2348).
- **Reason, in the order it binds.**
  1. **Play.** At 12 the screen (640 px) still holds a block and the junction at each end of it
     (608), and a junction comes every 6.3 to 6.6 s. At 16, twice today's, a block and its street
     are 736 px, wider than the screen, and a junction comes every 7.7 to 8.0 s (section 3).
  2. **The fronts.** Six bays to a block's front: three shops, or a door and five windows. Twelve
     rows of depth hold three storeys and six rows of roof, and her building's four floors.
  3. **The vehicles.** A street's three placement sections (`StreetLocations.SECTION_ENDS`) are
     96, 64 and 96 px on a block of 8: the middle one is shorter than every real-size vehicle
     (85.9 for a van, 111.3 for the fire truck). On a block of 12 they are 128 each, and a parked
     van is 22 percent of the block's length where it would be 34.
  4. **The arithmetic.** 12 divides into bays of 2, sections of 4 and route cells of 2.
- **Cost.** Section 3: the walk between junctions is 1.3 times as long, a screen shows less city,
  the lights' cycle and the event density per minute of walking move. The 26 scene recipes author
  walks in seconds and places in pixels, so each is converted and timed again at the flip.
- **Dropped: a block of 8 with fronts at 2.** Walking would not change at all, but a block's front
  would hold four bays, two storeys would leave no room for her building's four floors, and the
  sections would stay shorter than the vehicles.
- **The city stays 11 by 11 blocks.** `Tuning` says of it "Eleven is room rather than a rule" and
  that everything downstream is stated over it ("Re-measure rather than convert"). Measured, a
  block of 12 on 11 by 11 lengthens the median route by 14 percent, on 9 by 9 by 6 percent (3.2).
  Nine by nine is the fallback if a walked day no longer fits its clock (3.5).

### 2.6 The ground's detail and the furniture (mine)

Each is modelled at its measure to her where a tile's pattern allows it; none is enlarged.

| Detail | Today | Modelled as | Why |
|---|---|---|---|
| Paving slab | 16 by 16 px | 16 by 16 px as drawn (16 by 25 units) | 0.46 m wide is a real slab; its period divides a tile |
| Curb | a line 2 px wide | a stone 5 units wide and 4 high: its face shows 3 px on the side toward the camera | a real curb; it has a height the light can catch |
| Yellow line | 2 px, dashed | 4 px | `plan.md` 2: two footprints and 4 |
| Crosswalk stripe | 7 px, 9 between | 16 px, 16 between | true is about 17; 16 repeats on a tile |
| Street tree | 40 by 46 | about 80 by 92, its crown above her head | a small street tree is twice her height; lower, the crown hides who stands behind the trunk |
| Water tank on a roof | 38 by 56 | about 42 by 80 | 84 units from foot to tip in the probe: twice her height on its legs, as a real one is |
| Bollard, signal head, lantern, rail, swing | drawn for today's fronts | twice today's, checked against her on the gathering pull request | she uses or stands at them |
| Statue, fountain | 60 by 98, 60 by 76 | kept until the picture shows them wrong | they are landmarks, larger than her already |

## 3. What it does to play

The one-line version of `CLAUDE.md`: the only verb is where she walks. The decision is made at a
junction, from what she sees down each street, about what each street costs.

### 3.1 The numbers that move

Under "signed" is `plan.md` (block 8, streets of 6 across and 7 up); "this design" is block 12 on
the same streets; "twice" is block 16, for comparison (`p3_numbers.out.txt`, section 3).

| | Today | Signed | This design | Twice |
|---|---|---|---|---|
| A block, walked at 92 px/s | 2.78 s | 2.78 s | 4.17 s | 5.57 s |
| Junction to junction along a street across | 4.87 s | 5.22 s | 6.61 s | 8.00 s |
| Junction to junction along a street up | 4.87 s | 4.87 s | 6.26 s | 7.65 s |
| Junctions passed in a minute of walking | 12.3 | 11.5 to 12.3 | 9.1 to 9.6 | 7.5 to 7.8 |
| The screen, in periods of the lattice (wide by high) | 1.43 by 0.80 | 1.33 by 0.80 | 1.05 by 0.62 | 0.87 by 0.51 |
| The next junction box comes into view, walking across | at once | at once | 18 px into the block (0.2 s) | 146 px (1.6 s) |
| The same, walking up or down the screen | 46 px (0.5 s) | 46 px | 174 px (1.9 s), 45% of the block | 302 px (3.3 s) |
| A street's three placement sections | 96, 64, 96 px | the same | 128, 128, 128 | 160, 192, 160 |
| Real-size cars a lane holds between two junctions | 6.8 (today's cars) | 4.7 across, 6.3 up | 5.9 across, 8.1 up | |
| The lights' cycle; her longest wait at the main road | 17.1 s; 10.1 s | the same | 21.9 s; 14.9 s | 26.8 s; 19.8 s |

The screen is 640 by 360 px of the world, 20 by 11.25 tiles, at every scale: the player wants no
zooming out (the entry leafy-moose). "Comes into view" counts the camera's lead of 46 px, 0.643 of
it up and down the screen (`Stroller.CAMERA_LOOK_AHEAD`).

### 3.2 A day's walk, measured

`probes-fable/p2_city_walk.gd` runs the generator and each day's route tree (`RouteTree.for_day`)
in a scratch copy of main with `BLOCK_SIZE` and `CITY_BLOCKS` changed, over 12 cities and days 1,
3, 6, 9 and 12, and adds up every route from a calm area to her doorstep. Main has no street of 7
tiles, so every row is on streets of 6; a street running up one tile wider adds 32 px to each
block walked across the screen. All 12 cities were made at every size.

| Block, blocks | Map, px | Nearest calm area from home (median of 12 cities) | Every route: median | mean |
|---|---|---|---|---|
| 8, 11 by 11 (today) | 5,120 | 16.7 s | 44.5 s | 63.2 s |
| **12, 11 by 11** | 6,528 | 18.1 s | 50.8 s | 71.6 s |
| 12, 9 by 9 | 5,376 | 17.4 s | 47.3 s | 60.1 s |
| 16, 11 by 11 | 7,936 | 25.0 s | 59.1 s | 79.8 s |
| 16, 9 by 9 | 6,528 | 23.7 s | 49.4 s | 65.7 s |

The walk grows by less than the block does (14 percent in the median for a block half as long
again), because the home is placed a fixed walk from calm ground
(`CityGenerator.MIN_HOME_TO_PARK_TILES`, 30 tiles, 10.4 s) and not a fixed number of blocks. A day
is 210 s (`Tuning.DAY_LENGTH_SECONDS`), 180 under the curfew.

### 3.3 What does not move

- **Every reach.** No field, no warning, no lead and no watch changes: the 63 rows of
  `docs/COSTS.md` keep their radii (`p3_numbers.out.txt`, section 4), and so do the numbers sized
  by the screen (`EVENT_STREAM_RADIUS` 900, `OUT_OF_SIGHT` 420, `AHEAD_LEAD_DISTANCE` 184, the
  horn's watch of 452 from `plan.md` 3.6).
- **What a street costs to walk down.** A street is as wide as the plan signed, so a field reaches
  across it exactly as far: of the 63 rows, 25 reach the middle of the far sidewalk on both kinds
  of street, 4 more only on a street running across, 34 on neither. Which sidewalk a thing shuts,
  which street it makes dear and what stands in its way are the same questions with the same
  answers. This is the reason the streets are left alone.
- **The crossings.** A road of 64 takes 0.70 s to walk and a road of 96 1.04 s; the horn is 1.6 s
  and 2.2 s; the side street's green is 5.0 s and the amber 2.0 s (`plan.md` 3.3, 3.6).
- **The meters on the street.** Sleepiness and excitement are rates per second, and no rate on a
  street moves. The calm zone's does (3.5, proposal 4).

### 3.4 What moves by its own formula

Each is written in blocks and streets and follows the block with no edit:

- `Tuning.EVENT_DRAW_AHEAD`, how far beyond the stream radius a unit of the day's locations draws:
  one period, 448 to 576 px;
- `Tuning.signal_travel_seconds()`, a car's travel from one junction to the next along the main
  road: 2.84 to 3.66 s, and the cycle with it (3.1);
- `RuledRoadblockGround.TASK_ROW_CLOSE_BY`, how near a task a ruled roadblock may stand: 2.5 blocks
  and 2 streets, 1,024 to 1,344 px;
- `WayOn.LEG_TILES`, a leg of the way on after a task: one period;
- `CarFreeStart`'s margin of one block round the tutorial's route;
- a calm zone of two by two blocks: 22 tiles square (704 px) to 31 by 30 tiles (992 by 960 px).

The pixel figures are on streets of six tiles; along a street running across, a period is one tile
more once G has widened the streets running up.

### 3.5 Proposals that keep the route decision as interesting as today (each mine)

1. **The block is 12 and not 16** (2.5): the junction ahead is on the screen while she walks across
   it, and she passes 9 junctions a minute, not 7.5.
2. **Walking speed stays 92 px/s.** Every fairness relation is written over it (the horn, the
   telegraph, the band a pursuer's speed must lie in), and her stride is modelled for it. A faster
   walk would move all of them to win back 1.4 s a block.
3. **The city stays 11 by 11 blocks, and the home stays 30 tiles of walking from calm ground.** The
   junction graph she chooses on is the same one, with the same main road, precincts and calm
   zones. If the walked days of `tests/probes/m184_route_timing.gd` (the rig that walks mark, task,
   calm and home in the real game) no longer fit their clock on the branch of the flip, the city
   goes to 9 by 9 before any clock number is touched. Nine is, in `Tuning`'s words, "the smallest
   lattice on which the home can be central", and it has less of "a middle you can get lost in":
   that is the fallback's cost, and why it is not the pick.
4. **A calm zone fills the meter at 14 times the sidewalk's rate, where it is 21**
   (`Tuning.SLEEPINESS_CALM_ZONE_MULTIPLIER`, times 8 over 12). The rule it holds, from the test
   that keeps it (`tests/test_generator.gd`): crossing a zone corner to corner "must not be the
   whole of it — if a traverse filled the meter, arriving would be the whole game". Run on a block
   of 12 with the rate left alone, that check fails (`probes-fable/p5_suites_block12.out.txt`):
   the walk across is 14.8 s and the meter is full in 11.3 s. At 14 the meter fills in 17.0 s,
   1.15 walks across (1.05 today); a single calm block fills in 8.5 s, 1.44 walks across as
   today. **Cost:** 5.7 s more of a day spent in the calm area, and `Tuning` warns of this number
   that "a calm stretch that reads as a wait is the failure this number exists to prevent". The
   walked days of proposal 3 are run with it, and `docs/COSTS.md` is regenerated with it
   (**balance**). The other way, the rate left at 21 and the rule given up, costs no time and makes
   every calm zone a walk in and out.
5. **A street keeps three placement sections, and what a day places is measured, not derived.**
   A street holds six sidewalk locations whatever its length, so a day places as many things as
   today on streets 1.27 to 1.29 times as long: fewer met per minute of walking. And a block gives
   1.39 s more of quiet sidewalk between two things, up to 8.3 points of the walking decay
   (`Tuning.EXCITEMENT_DECAY_WALKING`, 6.0 a second). Both make a walk calmer. The player keeps the
   noise for after the sizes (inbox #2336 in amber-lemur), so no cell of the declared table is
   changed here: `tests/probes/placement_cells.gd` and `placement_rows.gd` are run on main and on
   the branch at the flip, with the four measures of **balance** (placed a day, live in the stream
   radius, on screen at once, met on a route), and the figures go to the noise pass.
6. **The lights' wave is measured at 2 blocks and at 3** (`Tuning.SIGNAL_PROGRESSION_BLOCKS`). At 3
   the cycle is 21.9 s and her longest wait at the main road 14.9 s, where `Tuning` says of a
   longer cycle that "a red is a wait a player will not spend". At 2 the cycle is 14.6 s and the
   wait 7.6 s, and the main road is green for 38 percent of the cycle (5.6 s), where it is green
   for 47 percent today (8.1 of 17.1 s) and would be for 59 percent at 3. The one with the stopped
   share of cars nearer today's is taken; if they tie, 2.
7. **The crowd's numbers are measured at the flip.** The crowd is a population of the field round
   her and not of the city (**balance**), and the field holds fewer streets when the blocks are
   larger, so the same people and cars stand on less street. The crowd's measures of **balance**
   (a safe gap to cross, the wait at the curb, contacts on a walk, two cars closer than a length)
   and the mean speed and stopped share are taken on main and on the branch.
8. **Three facts for the camera's design** (the entry leafy-moose), which decides them:
   - walking up or down the screen the next junction box comes into view 174 px into a block of
     384 (46 px today). A lead of about 110 px along such a street, where it is 30 today, shows it
     by a quarter of the block;
   - walking along a street across, both sidewalks show in full as today, the test the player
     named (inbox #2336 in amber-lemur): from the middle of either sidewalk the far one ends 160 px
     away and the view reaches 180. From the sidewalk under the fronts the view holds 148 px of
     them, two storeys and a bit. From the other sidewalk it holds 20 px of the fronts across the
     street, the foot of a door, where today 20 px are most of a storey; moved to the street's
     middle, as the player proposed ("like moving it towards the middle"), it holds 84 px, the
     shops' floor and a third of the floor above;
   - on her doorstep her building's front is 256 px high. The view shows 180 px above her, so the
     window on her floor, the third (PLAYTEST-131, PLAYTEST-136), is out of the first frame unless
     the view stands about 96 px above her until her first step. The lead is already nothing until
     she steps (`Stroller._lead()`).

### 3.6 The guarantees

| Guarantee | What could break it | What holds it |
|---|---|---|
| The lattice is fixed; no purpose change moves a walkable tile (**city**) | nothing: only the block's number moves | `tests/test_blocks.gd` on the new map |
| Two calm areas reachable; closures checked before they are accepted | nothing: the junction graph is the same | `tests/routes_closures_rig.gd`'s three suites |
| A day's narrow target stays reachable | her building's deeper lot, the home's notch | `tests/test_resistance_reach_narrow.gd`, `tests/test_home_block.gd` |
| No building is one tile high | a storey two rows high | `MIN_BUILDING_ROWS` 3 in `tests/test_generator.gd` over its seeds |
| The cells are the tile graph contracted | six cells across a block where there are four | `tests/test_reachability_grid.gd`, `tests/test_route_tree.gd` on both lattices (`plan.md` C) |
| The horn, the side green, the amber (**crowd-traffic**) | nothing: no road's width moves | `tests/test_tuning_fairness.gd`, as signed |
| A lane has a capacity; the junctions too | fewer streets in the field | proposal 7's measures |
| The telegraph contract, the room round a lethal field (**events**) | nothing: no field moves | `EventDef.validate()` on load |
| Never derive a density (**balance**) | six locations on a longer street | proposal 5's measures |
| A calm zone is a route and not a lap: one walk across is not a whole meter | a zone half as long again | proposal 4's rate, held by the three checks of `tests/test_generator.gd` that fail without it |
| Nothing appears in her view | nothing: the view is the same | `tests/test_no_pop_in.gd` |

`probes-fable/p5_suites_block12.out.txt` runs eight of the city's suites in the scratch copy with
the block at 12 and nothing else changed (the generator, the blocks, the route tree, the cells, the
lattice of routes, the home block, the fairness relations, the regions). Of 1,459,455 checks four
fail: the three of the calm zone's traverse (proposal 4), and one on her building's lot, whose
roof is six rows deep under today's four wall rows and takes roof furniture; under eight wall rows
it is two rows deep again and takes none, as today.

## 4. The art pipeline

**The player:** "let's redraw everything there to fit -- and by redraw I mean model in blender.
that way we can do the shops properly and get the correct water tower shadows etc etc"
(inbox #2348). **illustrated-png** makes a conversion wait for the player's use; this is it, for
the city.

### 4.1 One kit of parts, assembled by the game (mine)

- **Decision.** The city is one kit: wall bays, windows, doors, shop fronts, a pier one tile wide
  for a front of odd width, floor bands, parapets, roof tiles, roof furniture, ground bases and
  details, street furniture. `Building` puts a front and a roof together from it per lot, as it
  does from 32 px tiles today. The three buildings that are one of a kind are models of their own:
  her building's door and steps, the power station, the civic portico.
- **Reason.** A city is generated from its seed while the game runs, and a lot is anything from 1
  to 30 tiles wide (`p2_block12_blocks11.out.txt`): no set of whole-building models covers them.
  A kit also keeps what a front already varies by: the block's purpose, its condition (lived in,
  boarded, burnt), the wall's color, the lit windows, the day's posters.
- **Cost.** No building has a silhouette of its own but the three. A part's edge has to meet every
  neighbor it can get, which the gathering pull request shows as assembled fronts and not as parts.
- **The wall is tinted as today.** A wall part is rendered near white in the steps of its shading
  and multiplied by the building's color; frames, glass, doors and shops are a second part drawn
  over it, untinted. It is the cut the crowd's car has between body and trim, and both parts are
  cut from one whole picture (**illustrated-png**, "Rendered from a model").
- **What the generator hands the renders: nothing.** No picture is rendered for a seed. The game
  is handed, per lot, what it is handed today (the lot, its storeys, the block's purpose and
  condition, the color, the seeds for windows, fronts and roof furniture) and asks one generated
  table which part fits which cell. The table is written by the script that installs the kit, as
  the vehicles' footprints are (`plan.md` 4.1): each part's size in bays and storeys, its foot,
  its height and its shadow's outline. No part's size is typed by hand.
- **One object owns a front's arithmetic** (the name `FrontGrid` is mine): how many tiles a bay
  and a storey are, a front's bays and its odd pier, a cell's rectangle. `Building`, the posters'
  blank cells, the fire escapes, the neighbor's window and the entrance's column ask it, so no
  reader writes a tile for a storey. It is in the data layer, numbers and arithmetic, as
  `StreetLattice` is (**designing-classes**: a fact derived in one object).

### 4.2 How a building is modelled so that it fills its lot

- **Decision.** A model's south wall stands on its lot's south edge, and its footprint is shorter
  than the lot by what its wall and parapet take of the picture: (lot depth in px, less 64 a
  storey, less the parapet's 4) / 0.643 units. Rendered by the vehicles' camera it covers exactly
  its lot: the wall the southern 64 px a storey, the roof the rest.
- **Reason.** It is today's rule ("Buildings fill exactly their lot", `docs/CITY.md`, "Rendering"),
  which keeps a building's mass off the street behind it, as a true model and not as a trick: a
  model as deep as its lot would stand 128 px over the sidewalk and the near lane to its north.
  The collision stays the lot.
- **Probed** (`p4_kit_corner.py`, a front of two storeys on a lot six rows deep): the model is
  built on 193 rows of the picture for a lot of 192, the one over being the plinth and the door's
  step on the sidewalk's edge; a storey of 83.55 units is 64.0 px.
- **Cost.** A roof is shallower than its lot by its wall, as today. What stands proud of a wall
  (a step, a sill, an awning) is drawn up to 10 px over the sidewalk in front, where today
  nothing leaves the wall; the building is sorted at its lot's south edge, so whoever stands
  there is drawn over it.
- **A thing on a roof keeps its own drawn height from the roof's north edge** (mine), so a water
  tower never covers the sidewalk behind its building. In the probe the tower stands on a roof
  64 px deep and its top is 31 px over the lot's north edge, which is what the rule forbids: a
  tower of 80 px needs a roof at least three rows deep, so the shallowest roofs carry only low
  things (a vent, a skylight).

### 4.3 Ground tiles

- **Decision.** The ground keeps its tiles, its source ids and its composer (`GroundLayers`: a
  base and transparent details per tile). The bases (paving, asphalt, alley, grass) and the details
  (curb, yellow line, crosswalk, the main road's edge, damage) are rendered from one modelled patch
  each and take the place of the layers' pictures.
- **How a tile repeats.** A pattern is modelled with a period that is a whole number of pixels on
  both axes of the picture and divides 32: a slab 16 units wide and 16 / 0.643 = 24.9 deep, in a
  bond, repeats every 16 px east and every 32 px north. The patch is three tiles square and the
  middle tile is cut out. The script fails where the tile cut one tile east or one tile north
  differs from it.
- **Probed**: the largest difference between a tile and the next is 1.2 of 255 east and 1.4 north,
  which is the noise of four samples a pixel and no seam.
- **A detail with a height is rendered per side**: the curb's face shows on the side toward the
  camera, so north and south curbs are two pictures; east and west are one picture mirrored, which
  is the true one since the shading light has no part from the left or right.
- **Cost.** Four curb pictures where one is rotated today; damage layers are rendered again over
  the new bases.

### 4.4 Light and shadows

- **The shading light is the vehicles'**: from above and from the viewer's side
  (`car.py`'s `LIGHT`, 0, -0.45, 0.89), flat steps of one color and no lamp, the line in the
  outline's color. A front then stands in the same light as the van before it.
- **A cast shadow follows the long shadows' rule**: half the height to the west and half to the
  south (the people's and the cars', `docs/evidence/coral-hedgehog-long-shadows-2026-12-14/`;
  `BuildingShadows` already takes its light from the north-east).
- **Decision (mine): the script writes each part's shadow as an outline into the kit's table, and
  the game lays it flat.** A water tower's shadow is its model pressed flat along the light, its
  legs, tank and cap. The game already cuts such a shadow at the roof's edge, moves the rest down
  the wall onto the street and never darkens ground twice (`RoofShadows`, `ShadeArea`).
  `RoofSilhouettes`, which traces a picture's outline and guesses its depth, is deleted with its
  last reader.
- **Reason.** A shadow has to fall over roofs of any size and past their edges, which a rendered
  picture of a shadow cannot do; an outline from the model is exact where the trace is a guess.
- **A building's own shadow goes by its height** (mine): 41.8 px west and 26.9 px south for each
  storey, where it is one tile whatever the height. A front of two storeys shades 84 px to its
  west and 54 of the 64 px of sidewalk before it (probed: the shade ends 83.5 px west and 53.7
  south of a wall 128 px high).
- **Cost.** Most sidewalks south and west of a building lie in shade at 0.22 alpha. If the first
  picture shows events harder to read there, the fallback is a building's shadow held to one
  storey's length, with the roof furniture's shadows true.

### 4.5 One view; the atlas

- **One view.** Nothing in the city turns, so every part is rendered once. A part is mirrored only
  where the mirrored picture is the true one (inbox #2222 in sandy-ibis): the east and west curbs
  and roof edges.
- **The pages**, measured on main's bake and scaled by area (`p3_numbers.out.txt`, section 6):

  | Page | Today | At this scale |
  |---|---|---|
  | `buildings` | 390 by 608, 0.95 MB in memory | about 3.8 MB (four times) |
  | `decoration` | 190 by 220, 0.17 MB | about 0.7 MB (four times) |
  | `ground` | 206 by 240, 0.20 MB | about 0.4 MB (four curbs, damage again) |
  | `street_kit` | 534 by 392, 0.84 MB | about 2.1 MB (the furniture doubles, the barriers do not) |

  All twelve pages are 17.0 MB today; the city adds about 4.8 MB. No phone is measured.
- **Each family is a direct PNG one** under `art/illustrated/`, its scripts in its evidence folder,
  and the drawing it replaces is deleted with its membership lines (**illustrated-png**). The
  families are shown assembled on one gathering pull request beside today's, where the player
  decides one by one (inbox #2209 in woolly-raven).

### 4.6 Depth per pixel (the entry plaid-puffin)

- The player's proposal is a height for every pixel, the higher sum drawn in front
  (inbox #2254 in freckled-pelican). **It holds in the modelled view as it does in today's**: of
  two points drawn on one pixel the higher is the one further south, which is the nearer.
- **A wall and a roof need no picture of heights**: a wall's pixel is its rows above the foot
  line, a roof's is its wall. The script writes a picture of heights only for parts with depth of
  their own (a water tower, an awning, a tree), beside the part, kept as evidence until the entry's
  shader is tried.
- **The flaw the entry's first item accepts gets smaller.** Sorted at its own feet, a pigeon whose
  spot on the ground is behind a building one row high goes behind the whole building, "the high
  ones too", where by height most of the flock is in front. At this scale the lowest wall is
  64 px, so only a bird flying higher than a storey is still wrongly behind, and every person
  (45 px at most) is rightly behind at every building.
- This design changes no sorting: a building stays one picture sorted at its lot's south edge.

## 5. The order

One mechanism each. A to K are `plan.md`'s; what changes in them is said here and nothing else
does.

| | Mechanism | She sees after it | Meets |
|---|---|---|---|
| **0** | **One street corner at the new scale, modelled, beside today's.** Evidence only: a script, the first parts of the kit, one sheet at the game's pixels. Three panels of one corner (a street across meeting one running up, a shop, a door, a water tower, a van, a car in each lane, the parents): today's; this design; this design with a sidewalk of three tiles | a picture | nothing. Decides: fronts at 2, the fork of section 6, shadows by height. Nothing else starts on the kit before it |
| A | The lattice is one object, as signed. The block's number is one of its four, so its readers move here | nothing | as signed |
| B to F | As signed. The fixture they are tested on is 7 and 6 with a block of 12 | as signed | as signed |
| **G** | **The lattice flips once**: streets running up are seven tiles, a block is twelve, no building is under three rows. Everything that changes what a seed lays out is in this one pull request. Recipes converted and timed again, save 4, the calm zone's rate; the walked days, the placements, the crowd and the lights' wave measured (3.5) | wide roads up the screen, longer blocks, a larger map; for this pull request today's fronts on larger lots and small cars on wide roads | as signed, and the camera's three facts (3.5) |
| H to K | The vehicles at real size, as signed | as signed | as signed |
| **L** | **A front's grid is one object** (`FrontGrid`), a bay and a storey one tile each | nothing | none; any time after A |
| **M** | **The kit is rendered**: the scripts, the models, the generated table, the families assembled on the gathering pull request | the gathering pull request | #2327 (a door the movers fit), #2328 (5.1) |
| **N** | **Fronts at people's scale**: a bay and a storey are two tiles; walls, windows, doors, shops, fire escapes, her building, the burnt and boarded fronts from the kit; heights in storeys | doors she fits through and shops as wide as shops | after G and M. #2341 (a man walks in at a door he fits) |
| **O** | **The ground modelled**: bases and details through the composer | paving, curbs, lines and crossings in the vehicles' light | after G, whose line tile and three-tile crossings it replaces |
| **P** | **Roofs, what stands on them, and shadows from the models**: the table's outlines, a building's shadow by its height | water towers with their own shadows | after N. The entry plaid-puffin (4.6) |
| **R** | **Street furniture and the one-of-a-kind buildings**: trees, bollards, signal heads, the quay, the park's things, the power station, the portico | the rest of the city in one style | after N |

(No pull request is lettered Q, which names the plan Q of the task.)

- **Why 0 comes first.** The task asks for it, and three choices here are judged by eye and not by
  a number: fronts at 2 beside streets that did not widen, the sidewalk, and long shadows on the
  sidewalks. None of A to F depends on any of them.
- **Why the block flips with the streets.** Each lattice change costs the recipes, every pinned
  tile, the saves and a round of measurements. Flipped together they are paid once; the cost is a
  larger G in which wide roads and long blocks are judged in one play.
- **Why the fronts wait for G.** Her building's eight rows of wall need a lot ten rows deep.
- **What stays small between G and N**: the fronts (32 px storeys on blocks of 12), as the
  vehicles stay small between G and H.

**Running work:**

| Work | Where it meets this |
|---|---|
| The signed A to K | A carries the block's number; the fixture gains it; G flips it. Nothing else of `plan.md` changes |
| The camera (leafy-moose) | waits on golden-pelican as filed; takes the three facts of 3.5 |
| plaid-puffin | 4.6; neither of its items waits for this |
| The clips of every object at its new size (`art-real-size-moving-vehicles`, `art-real-size-standing-scenes`) | evidence. A clip made before N shows today's fronts behind real-size vehicles and is judged for the vehicles alone |
| #2316 repair van, #2318 ice cream truck | as `plan.md`: installed at 1.9 with or after I. The ice cream truck's window is at her height, where the shops' now are too |
| #2327 moving vans | its movers carry to a door; from N that door is 32 by 54 |
| #2328 backing truck | `plan.md`'s fork stands (5.1) |
| #2341 men out of vehicles | judged after J as signed; a man who goes in at a door fits it from N |
| #2342 crash | unchanged |

### 5.1 The backing truck's wall

`plan.md` section 11 asks how the truck that backs into a building stands at real size, and its
pick (nose at the curb, the rest inside the building's front) has one flaw: 47 px of the truck are
inside a wall with no gate drawn. A kit can hold a gate one bay wide and one storey high. Whether
the truck's wall shows one, which needs the event to tell the front where it stands, as the
posters and the neighbor's window do, is that entry's question and not decided here.

## 6. For the player

One question meets the board's test: a pick that would reinterpret something they asked for.

### sidewalk-three-tiles

- **Question:** does the sidewalk stay 64 px, the width a van shuts, or become three tiles as you
  sketched? (built on my pick)
- **Context:**
  - **Your sketch**: "sidewalk and road become three tiles and everything scales so that the
    relative size stays the same" (inbox #2348).
  - **Your rule**: a real-size van at the curb blocks the whole sidewalk, "that's kind of the size
    of sidewalk we need to aim for"; "if it's blocking it should actually block"
    (inbox #2336 in amber-lemur).
  - **They pull apart** because people and vehicles keep their sizes. A delivery van stands on
    32 px of depth on a street running across the screen. On a sidewalk of 96 it leaves 32 px on
    each side, and she needs 28: she walks past it.
  - **Option 1, the sidewalk stays 64 and the road stays as signed** (64 across, 96 up). Every van
    shuts its sidewalk. The fronts grow to twice their size and the blocks to one and a half, so
    the streets look narrower between higher houses.
  - **Option 2, sidewalk and road are three tiles.** The city keeps its proportions. A van no
    longer shuts a sidewalk on a street running across the screen, so those vans stop being walls,
    which changes what is blocked. The road on such a street carries 32 px of margin beside the
    cars. A street is 288 px of the screen's 360 high.
  - **Option 3, the sidewalk is two and a half tiles (80 px).** A van still shuts it (24 px each
    side). The curb no longer lies on a tile's edge, which costs a half-tile rule in the walking
    grid, the lanes and the route search.
  - **When it is judged:** on the first picture, which shows options 1 and 2 side by side, before
    anything is built.
  - **What it costs to change later:** the lattice's numbers and every measurement of the flip
    again, before G merges; after G also the recipes and the saves.
- **My pick:** option 1. It keeps the rule you stated twice, and your one and a half goes into
  the blocks.
- **You:** 
- **Me:** 

**Told, not asked** (each built on the pick and judged in play or on the first picture):

- fronts are twice today's and built in whole tiles: a storey of 64 px, a door 32 by 54;
- a block is 12 tiles; the city stays 11 by 11 blocks; walking speed stays;
- a calm zone fills the meter in 17 s where it fills it in 11, so that one walk across the larger
  zone is still not the whole meter;
- walking from one junction to the next takes about a third longer, and a screen shows one block
  where it shows one and a third;
- no building is under three rows deep;
- shadows fall by a building's height, so most sidewalks south and west of a house are in shade;
- the block changes in the same pull request as the streets, and saved runs are dropped there
  once;
- between that pull request and the fronts', today's small fronts stand on the larger blocks;
- `plan.md`'s question about the backing truck stands as it is.

## 7. Not measured

- **A walked day at the new size.** The routes of 3.2 are lengths of the route tree, not the rig's
  walk through the real game with its crossings and waits; proposal 3 runs the rig at the flip.
- **Streets of seven tiles.** Probe 2 runs on main's streets of 6.
- **What a day places, the crowd's gaps and the stopped share** on blocks of 12 (proposals 5 to 7).
- **The calm zone's rate of 14** is worked out from the test's relation, not run.
- **A phone.** The pages' memory is scaled from today's by area, not baked.
- **The kit beyond one piece of street.** Probe 4 is boxes with real depth in the car's style: it
  shows the camera, the lot, the tile and the shadow, and says nothing yet about how the style
  reads at the game's size beside the drawn events. The line round parts is not drawn in it.
- **Trees and furniture at their new sizes** beside the events they must not hide.
- **The largest risk** is the look of fronts at 2 beside streets at 1, which no number settles.
  It is why the first step is a picture and why nothing of the kit is built before it.
