# The city at people's scale: the plan

The plan of the queue entry sandy-penguin, "The city drawn and modelled at people's scale" (its
first item, the design). **Signed by both planners, the Fable side and the Opus side**: each wrote
a plan, criticized the other's, and answered in rounds
(`docs/evidence/sandy-penguin-plans-2026-12-15/discussion/`); nothing is left disagreed
(section 12). It builds on the signed plan of the entry
golden-pelican, "Real-size vehicles on footprint-sized streets"
(`docs/todo/2026-12-14-golden-pelican/plan.md`, called **the signed plan** here), whose pull
requests keep their letters B to K, and section 11 names every line of that plan this one replaces
or corrects.

**The widths of the streets in this plan are those of the plan of the entry curly-marmot** (`docs/todo/2026-12-19-curly-marmot/plan.md`): sidewalks of 80 px on a street running up and 72 on one running across, roads of 128 and 96, a block's tile 32 px and a street's tiles sharing out their band.

Read against main at 3b96351b8. Every number is measured by a probe named beside it, or is a
setting of main named with its value. A name invented in this design is said to be. The probes are
in `docs/evidence/sandy-penguin-plans-2026-12-15/`, where every path of this plan that
begins with `probes-` or `discussion/` is found (section 8): `probes-joint/`, `probes-fable/`
(`p1` to `p10`), `probes-opus/` (the `c_` ones), `probes-opus-r2/`, `probes-fable-r3/`,
`probes-opus-r4/` and `probes-amendment/` (`t0` to `t7`). Nothing is built.

The block's length, the sidewalk's width and where a parked vehicle stands are the player's
decision of 2026-12-15 (inbox #2369 in spotted-lark); the numbers for a block of 10 are measured by
the probes `t0` to `t7` in `probes-amendment/`, read against main at 7276d3441, and at 24f266317 for
the picture of four blocks. Every Godot run is on main's streets of six tiles, as every other probe
of this plan is.

Words used throughout:

- a **floor** is one level of a building: 64 px of wall, two rows of tiles;
- a **bay** is one window's width of a front: 64 px, two columns of tiles;
- a **period** is a block and the street after it;
- a **street running across** runs east to west on the screen, a **street running up** north to
  south;
- **K** is the scale, 25 px a metre across the screen;
- **the flip** is the pull request G, where the streets and the blocks change size in the game;
- **the bar** is the baby's excitement bar of 100 points, and its **fall** is what walking takes
  off it each second.

## 1. In short

- **One scale, K = 25 px a metre.** Every part of the city is modelled in Blender at its real
  size at K and assembled by the game from a kit: a floor of 64 px, a bay of 64 px, a shop of two
  bays. Two parts are sized by more than K. A door's opening is 54 px high and 32 wide, set by the
  drawn parents and a tall street door at K, with its leaf's head at 48 px, clear of a parent's
  head (3.6). The water tower is drawn at about half its true size, at the player's word (3.5).
- **Blocks of 10 tiles, 11 by 11 of them, on the signed streets** (seven tiles on a street running up, six across, sidewalks of 80 px on a street running up and 72 on one running across), by the player's decision
  (inbox #2369 in spotted-lark). People and vehicles keep their sizes and speeds. The map is 194 by
  182 tiles.
- **A building piece is at least four rows deep**: one floor and two rows of roof. The houses
  north and south of a court inside a block are three: one floor and one row of roof. The
  generator cuts on even rows, four or more from a lot's north and south edges, and a court inside
  a block keeps today's square of four tiles, in the middle of its rows and at a rolled column (3.3).
- **The building's shadow stays the player's one tile.** The models give the shadows the player
  named, the water tower's and the other roof things', as outlines (3.2).
- **The water tower is 4.1 m to its top where a real one is 9**, one section of its tank shorter
  than the first sheet's at the player's word: a picture of 113 px on a roof of six rows (3.5).
- **A parked vehicle stands with the middle of its footprint on the middle of its sidewalk** on a street running up, and on one running across 27 px are free behind it and the rest in front; it shuts the sidewalk from there (3.4). From golden-pelican's step I, which brings the vehicles to real size, a parked vehicle stands in the middle of its sidewalk on both kinds of street: the player's later "center" (inbox #2497 in plush-beaver) replaces the place further south on a street running across, the filer's reading (golden-pelican's plan, section 2).
- **Every time and length the city's size sets moves with it** (section 4): the day's clock by
  what the walked days measure, the sleep meter's rate with it, the calm rate by the zone, the
  routes and the bar's fall by the period, the beats by the block, the crowd by the street it
  stands on. **A noise is round and a quarter larger, like the city, by one rule for every row but what chases her and the last day's explosion, which keep their reach** (4.4; the rule is the plan of azure-elk).
- **The order**: one sheet of four pictures; the signed B to F with the generator's cuts and the
  front's grid; one flip; then the vehicles at real size at once, the day's proportions with them,
  and the kit beside them (section 5).
- **Both questions to the player are answered** (section 7): the sidewalk's width, and how far a
  noise carries.
- **The camera's entry is handed one rule**: on the lower sidewalk of a street running across, her
  sidewalk stays above the thumbs on the controls; the controls' lower place is what lets a camera
  keep it (3.9).

## 2. What both sides hold

| | |
|---|---|
| Scale | K = 25 px a metre across the screen, 19.15 up a wall and 16.07 into the screen, through the vehicles' camera |
| A front | a floor 64 px (two rows), a bay 64 px (two columns), a shop two bays. `FrontGrid` (this design's name) is the one object that owns a front's arithmetic, and a table (`CityKit`, this design's name) names each part's picture, ground point, width in bays and openings, and answers what the parts themselves settle about laying them. The table is written by hand; the kit's scripts write the models' own numbers beside the pictures, and a suite holds the table to them. The outline of a roof thing's shadow comes with M3 |
| The door | an opening 54 by 32 px, set by the parents and the policeman on foot, who stand 43 to 44 and 39 to 41 px over their ground point (`c_heights_over_ground.py`, `p8_people_and_doors.out.txt`) |
| The lattice | a block's tile 32 px; the signed counts of tiles, with sidewalks of 80 px on a street running up and 72 on one running across (the entry curly-marmot); block 10; 11 by 11 blocks; walking speed 124 px/s |
| Heights | rolled in floors from today's table (`City._HEIGHT_TILES`: homes, shops and courts two or three, industry one or two, civic three, the big building five or six; one to three floors for all but the big one is the player's, inbox #2568 in frosty-elk, the entry silky-koala), with two rows of roof left (one on the pieces of three rows beside a court, 3.3); the cap `City.MAX_HEIGHT_FRACTION` (0.55 of a lot's depth) goes |
| The kit | parts modelled once, assembled by the game, one view, the vehicles' camera and shading; direct PNG families, shown on the one gathering pull request |
| Shadows' direction | as far west as south on the map, laid by `ShadeArea` and `RoofShadows` |
| The calm rate | measured at the flip, not worked out |
| The first step | one sheet, before anything is built |

## 3. The decisions

### 3.1 The vehicles at real size against the new fronts

**Decided: the vehicles go straight after the flip, and the kit runs beside them. Neither waits
for the other.**

1. **The flip widens every street running up to 96 px of road, and the signed plan lets small
   cars drive on it for one pull request only** (its section 8, row G: "for this one pull request
   small cars drive on wide roads"; H follows). The kit is four pull requests of art, each waiting
   on the player's eye. Behind it, the main road would carry toy cars for all of them.
2. **The player has seen real-size vehicles at today's doors and has not seen new fronts with
   today's vehicles.** The pictures of the street plan (a police car at a door, the repair van, the
   ice cream truck) are what their note answers: "right now for example the door is also too small"
   (inbox #2348 in woolly-elk). That in-between is known and named; the other is new.
3. **Their words put the sizes first**: "let's focus on the size first", and "judging the
   abduction or full argument (not only the animations) or anything right now needs the sizes to
   be fixed / correct" (inbox #2336 in amber-lemur). The scenes that wait on a vehicle's size (the
   crash, the men out of vehicles, the abduction) wait on H to K, not on a front.
4. **The two lines touch different files** (the crowd and the events against the city's
   drawing), and the kit's first pull request is art under review, so the vehicles are built
   while it is looked at. Until 2026-12-18 the player limits parallel work
   (inbox #2353 in woolly-elk): one line runs at a time until then, the vehicles' first.

**A scene that is judged at a building's door is judged after both lines** (the police car at a
door, the movers carrying into a house), and the pull request of each vehicle says what is seen in
between. The crash is judged after K alone.

### 3.2 The building's shadow

**The player's words answer it, so it is not a question. A building casts one tile; a thing on a
roof casts its model's outline.**

- **The building's shadow is theirs, asked for and confirmed**: "can we do a one tile diagonal
  shadow from all buildings? [...] this should make alleys more obvious since they will have part
  of those shadows, too" (PLAYTEST-66; the record M122 holds the confirmation, light from the
  north-east, shade falling south and west).
- **They have weighed shadows by height and kept the short one**: "For shadows use a consistent
  angle. [...] They don't need to match 100% (otherwise building shadows would need to be much
  longer anyway) but should be same general direction" (inbox #2205 in sandy-gecko).
- **"Correct water tower shadows" names what stands on a roof**: "model in blender. that way we
  can do the shops properly and get the correct water tower shadows etc etc"
  (inbox #2348 in woolly-elk). Their rule for those is on record too: a shadow on a roof is drawn,
  and what goes over the roof's side drops by the building's height (inbox #2215 in woolly-lemur).
  The record striped-raven keeps the two apart: a roof thing's outline falls 0.65 px west and
  0.65 south for each px of its height (`RoofSilhouettes.FALL`), and "a building's own shadow is
  one tile at any height".

What the models add is the correct outline: the kit's script projects each roof part's mesh along
the light onto its roof and writes the polygon into the kit's table, for the size the part is
drawn at (the tower's far end falls 51 px west and 51 south at 4.1 m, `t2_numbers_at_10.py` section 7).

**Measured, why by height is not built on a guess** (`j2_city_at_12.gd`, 40 cities at a block of
12): one tile shades 16.4% of the sidewalk, 0.1% of the road and 45.9% of the alleys' ground
(today, at a block of 8: 14.7%, 0.1% and 43.8%, so at a block of 12 the one tile reads as it reads now). By height, at one tile a floor, it shades 31 to 33% of the sidewalk, 2 to 24% of the
road, and 74 to 78% of the alleys' ground. The one tile was asked for so that an alley, two tiles
wide, "will have part of those shadows"; by height an alley is mostly dark, and a front of three
floors puts a tile of the road in shade. At the people's and cars' own rule, half the height, it is
longer still: a front of two floors shades its whole sidewalk (`j1_numbers.py` section 8).
At a block of 10 the one tile shades
15.7% of the sidewalk, 0.1% of the road and 45.0% of the alleys' ground
(`t5_court_4x4_rows3.out.txt`), between today's and the block of 12's. Shade by height is not
measured again at 10: the fronts are as high and the streets as wide as at 12.

The first sheet shows the one tile. Shadows by height are shown beside it on the sheet of the
roofs' kit (M3), the player's to take on sight.

### 3.3 The rows a building needs

**Decided: four rows, with the generator's cuts made for it, and three beside a court inside a
block. Three is a size the city makes nowhere else.**

- **Why four**: a floor is two rows and a roof is at least two, and the player's rule is that
  every building has a wall and a roof, courts included (inbox #1957 in minty-gecko). At three
  rows a piece has one row of roof, the one exception to the height rule of section 2.
  Beside a court inside a block of 10 a piece has three rows and
  one row of roof, since four, a court of four and four are 12. That is within the player's rule,
  which asks for one wall and one roof (inbox #1957 in minty-gecko); that a roof has two rows is
  this plan's own rule, and the game draws roofs of one row today, on its 891 lots of two rows.
- **Why the generator and not the constant alone**: with `Tuning.MIN_BUILDING_ROWS` (2
  today) at 3 and nothing else changed, a block of 12 makes no city at all
  (`c_block12_rows3_calm14`: 54 seed searches fail, 50 of them on lots of 6 by 2). Main's
  generator at a block of 12 leaves 512 of 6,312 lots two rows deep
  (`j2_block12_rows2.out.txt`): the two pieces beside her doorstep, the wall across a dead end,
  and bands of 12 by 2 beside an alley or a court.
- **The cuts** (`t5_court_shapes.patch`: the plan's `j2_rows_rule.patch`, the court's own rows,
  and the join and the validation asked for the lot's own least; a probe and not the build):
  - an alley across a block is cut on an even row, four or more from the lot's north and south
    edges;
  - **a court inside one block keeps its size, 4 by 4 tiles, and leaves the same rows of building
    north and south of it**: half of what the block's depth is over `COURTYARD_SIZE_TILES`, at most
    `Tuning.MIN_BUILDING_ROWS`. That is two on today's block, three on a block of 10 and four on one of
    12. So the flip still changes one number, and at today's the court is where it is now. On a
    block of 10 its two cuts fall on the block's third and seventh rows, the only cuts on an odd
    row; a piece of three rows is one whole floor and one row of roof, so no floor is cut through.
    The apartment complex's court keeps four rows, on even rows;
  - **the least rows are the lot's own**, asked by every reader in the generator: the cut, the
    join of shallow pieces (`_without_shallow_pieces()`) and
    `validation_problems()`. With the join left at four, an archway to the west or east leaves
    pieces of one and two rows that cannot be joined, and 14 of 40 seeds make a city; asked for
    the lot's own, 40 of 40;
  - the wall across a dead end is four rows deep on a street running up and stays two columns on a
    street running across (it is then six rows deep);
  - the two pieces beside her doorstep are not buildings (below).
- **Why the houses beside the court give, and not the court.** With the cuts as signed 5 of 40
  seeds make a city themselves at a block of 10 (`t0_block10_plan_rule_as_signed.out.txt`: a
  building lot one or two rows deep is named 122 times), and every city found is one in which no
  block rolled a court: the rule would be kept by the courts going, with nothing saying so. A
  court two rows deep keeps the rule and loses the court (`t5_court_4x2_rows4.out.txt`,
  `t5_court_6x2_rows4.out.txt`, `t6_court_and_thumbs.out.txt` section 1):
  - at 8 tiles (4 by 2) and at 12 (6 by 2) it is under the 16 the escape's planner counts as a
    place to rest (`FinalePlanner._SMALLEST_CALM_AREA`, whose comment says "A courtyard is 16
    tiles and is the smallest thing in a generated city that counts; anything under that is a
    corner of one, not a place"). None of a city's courts count, and 2 and 3 of 80 ways out of the
    city pass fewer than the three parks they owe;
  - she crosses the smaller in 1.2 s against 7.0 s to fill the sleep meter, six turns on a strip
    36 px deep for her middle, which is the circling the player traced in a courtyard
    (PLAYTEST-03, 20 s of it);
  - it is as deep as an alley is wide, with five of its eight tiles in the one-tile shade.

  A court open to a street is no courtyard to the player: "if so it needs to be surrounded by
  building on the block" (PLAYTEST-07, row 8). Three rows cost a roof of one row on about four
  pieces a city, all beside courts.
- **The court at 4 by 4 between houses of three rows** (`t5_court_4x4_rows3.out.txt`,
  `t6_court_and_thumbs.out.txt` section 1): 16 tiles, 7 of them in the shade as today; the
  escape's planner counts 67 of 67; no way out of the city passes fewer than its three parks; 4.6
  walks from corner to corner fill the sleep meter, where it is 3.7 today and 5.2 at a block of 12.
- **The rule is written over one number, the least rows of a piece** (`Tuning.MIN_BUILDING_ROWS`, asked through the city's sizes, `CitySizes.house_rows()`): a cut
  falls on a multiple of half of it, at least that many rows from a lot's north and south edges,
  and beside a court inside a block the least is what the block leaves, never more than that
  number. At 2 that is today's rule, so every seed's city on today's lattice is what it was before the
  rule was written over a number. The flip changes the one number.
- **Measured with them at a block of 10**, with the start values of 4.2
  (`t5_court_4x4_rows3.out.txt`, 40 seeds): all 40 seeds make a city themselves (38 on main as it
  is); 6,226 lots, 163 of them three rows deep, every one beside a court inside a block, and none
  shallower; 1,567 are four rows deep, 58 five, 468 six and 3,850 ten. 35 of the 40 cities have a
  court inside a block, 67 in all, each 4 by 4. There are 39 apartment courts of 12 by 12 and 320
  plazas of 4 by 4.
- **An alley across a block has one place at a block of 10**: four rows from the north edge, with
  four rows south of it (499 alleys in the 40 cities, all there, as many as today). On today's
  block it lies two or four rows down by the roll. It costs no way through.
- **What four rows cost**: 29% of the lots (1,788 of 6,226) are under six rows deep and stand one
  floor high whatever their height rolls, where the block of 12 has a fifth; today 35% of the lots
  are under six rows deep, and 891 of 6,326 are two rows deep and show one row of wall. The rows
  of houses on both sides of an alley across, north and south of a court, and beside a plaza are
  among them.
- **What the generator's suites say** (`t7_suites_court_4x4.out.txt`: `test_generator`,
  `test_home_block`, `test_blocks` on that tree): 340 fail, in five groups, and each is a sentence
  of a test that states today's shape: the dead end's wall named two tiles deep and at one end
  (120); the home's notch leaving three buildings and the building lots covering every building
  tile (156, from her doorstep's two pieces); the home block's three buildings and its roof
  furniture (2); the calm zone's relation (3, section 4); and "no building piece is one row deep"
  (59), which reads the constant and is told the lot's own least. The suites state each as a relation
  that holds on both lattices, except the calm zone's, which G rewrites with the rate.
- **The two pieces beside her doorstep** are 4 by 2 tiles on a block of 10 and cannot hold a floor
  and a roof. They stay what they are in rows, one of wall and one above it, and are drawn as what
  that is at K: a front yard, a small front garden behind a low iron fence on a stone curb, with
  flat stones, a flowering tree or a barrel, bushes and ivy, and no hedge (the name **front
  yard** is this plan's; a part of the kit). Each is a picture of 132 by 120 px, cut out of one
  model with the six steps of her stoop and the foot of her house, so that the steps and both
  gardens stand in one scene under one light. They are unwalkable on the
  map as today, and each keeps a body of its whole lot, 128 by 64 px (item 1 of the five
  things below), so that nothing about where she walks at her door changes. Her building behind them is 10 by 8: three
  floors and two rows of roof. Her front is five bays wide and her door is its middle bay, so
  every bay is whole.
  The generator names the two pieces a lot of their own kind: a piece beside the doorstep
  that cannot hold a floor and a roof is a front yard, so on today's lattice, where it can, it
  stays the building it is. **This reads the player's "no building shall be only one tile high"
  (inbox #1957 in minty-gecko: one wall and one roof at the least) as kept, since a garden
  is no building; it is a reading, told with the first sheet, which shows her doorstep.** From G
  to N they are drawn as today's two side pieces are. A garden that is a lot of 4 by 2 tiles has the body of the lot
  and no more of the picture: the lots of today's lattice are buildings of 96 by 64 px. **A yard has its body in the game
  already**: `City` stands a low `Building` on each `CityMap.front_yard_lots()` entry as on each `building_lots()` entry
  (`City._lots_with_a_building()`), so what is left of a yard is its picture in place of that building's. **Five things are
  the step's that sets the least rows, which a brief written from this plan carries**: (1) a yard keeps its body, of its
  whole lot, 128 by 64 px, when its picture replaces the building; (2) `RecipeCityContext` carries the yards: its
  `RECT_LISTS` gains `front_yard_rects`, since `capture()` drops them and `validate()` refuses a
  field it does not know; (3) `recipe_city_builder.gd` (the check at line 186 that refuses an
  authored lot shallower than `Tuning.MIN_BUILDING_ROWS`) asks the lot's own least, since at 4 it refuses
  the three-row houses the generator itself makes beside a court; (4) `tests/test_meters.gd` (line
  210) takes its leg from the walk the generator asks of the lattice, 36 tiles on G's lattice, and
  not from `MIN_HOME_TO_PARK_TILES`, which stays 30; (5) `tests/test_reachability_grid.gd` (line 25)
  hands its cities on blocks of 8 their least rows, 2, since a block of 8 cannot hold 4 on each
  side of an alley across it and every seed there fails its guarantees.
- **Widths**: 28 of the 6,226 lots are one column wide, and the pieces west and east of a court
  are one to five columns, since the court's column is rolled as today (134 pieces beside 67 courts:
  16 of one column, 39 of two, 24 of three, 39 of four, 16 of five). Every odd width takes one half
  bay of blank wall, a kit part; no lot is refused for its width. A block's whole side is five bays: two shops of two bays and a door, where a
  block of 12 holds three shops.
- **A floor's count never eats the roof**: floors are capped at (depth - 2) / 2 and are at least
  one, so a lot of three or four rows has one floor and one of six has two.
- **Every house window of a ground floor has iron bars** (inbox #2412 in woolly-hedgehog), dark or lit,
  with flowers or a cooling machine, hers, the public building's and a burnt house's too. Round a
  machine they are a cage that stands out of the wall (inbox #2426 in woolly-hedgehog), of three kinds after the
  photographs `ac-cage-*` (inbox #2631 in grassy-walrus), in the bars of the house's other windows and no wider than its
  opening (inbox #2658 in silky-bison), but the mesh, which is black (inbox #2702 in spry-marten). Tall
  windows, upper floors, shop windows and doors have none.
- **A sheet hangs in three places** (inbox #2412 in woolly-hedgehog): on the wall between two windows, on a
  shop that is shut or boarded up, and on an open shop's window; never on a house window, on any
  floor. The wall between a window and a portico, and the half bay of blank wall at the end of a
  house of odd width, count as wall between windows (the orchestrator's reading). On a wall 5 px
  stay free on each side of a sheet, 30 with it. N does it.
- **The resistance's signs go where the sheets go** (the orchestrator's pick, open to the player's
  overturn), and N does that too: on the same walls, on the shutter of a shut shop's door, on the
  boards over a boarded up shop's door, and over a sheet on an open shop's window, there the small
  sprout, never on bare glass. Today a sign stands in a blank column one tile wide whose two
  neighbors are blank as well (`PosterWalls.cells_for_tags()`). Here a window, a door, a
  portico or the house's end is beside every place, so that rule finds none: N writes it anew and
  measures how many places a day finds. N keeps the rest of it: no sign within `GRAFFITI_ALLEY_CLEARANCE` (3 tiles)
  of an alley's ground, where the chalk mark stays the one sign, `GraffitiPlaces.SPACING` (12
  tiles) between two, and no sheet and no sign on her own block. A sign shifts by 2 px to a side at
  most, where today it is 6. The scribble on a shut shop's shutter is no sign
  of the resistance: it stays, and it does not grow with her tasks (inbox #2412 in woolly-hedgehog).

### 3.4 Where a parked vehicle stands across its sidewalk

**The rule: a vehicle parked on a sidewalk stands along its street. On a street running up the middle of its footprint is on the middle line of its sidewalk; on a street running across 27 px are free behind it, up the screen, where its drawn body hides them, and the rest in front** (the player's later words, inbox #2428 in bouncy-llama; the entry curly-marmot's plan, section 5, has the table of every vehicle, and one function says it). From golden-pelican's step I, which brings the vehicles to real size, a parked vehicle stands in the middle of its sidewalk on both kinds of street: the player's later "center" (inbox #2497 in plush-beaver) replaces the place further south on a street running across, the filer's reading (golden-pelican's plan, section 2). The player's later word moves it from there on a street running across, lower on its sidewalk, once these steps are in, and leaves it in the middle on one running up: the entry sunny-hare (inbox #2554 in fluffy-koala, inbox #2575 in frosty-elk).

- **The footprint** is the rectangle the vehicles' table gives (`VehicleFootprint.of(look)`, the
  signed plan's 4.1: the tire box and whatever rests on the ground).
- **The sidewalk's middle line** is the line halfway across its band, 40 px from the road's edge on a street running up and 36 on one running across, as `StreetLattice` hands the band out. It
  is not the middle of the block's length.
- **The middle is measured by the footprint; the roof, the shadow and the mirrors do not count.**
  The view draws a vehicle's roof up the screen from its footprint and its shadow west and south
  of it, so a picture's box is never centered on its wheels; open doors and running boards hang
  over the footprint. None of them is read. No curb is read either.

The player: "make sure the van is in the _middle_ of the sidewalk otherwise it looks odd";
"middle based on the bounding box / footprint, not overall sprite"; "middle of the sidewalk as in
middle of two tiles, not the center of 10 tiles in the block" (inbox #2369 in spotted-lark).

**Which of the player's earlier words it follows, and which it replaces.**

- It follows "the van should be placed in the middle" (inbox #2336 in amber-lemur), said of a van
  at the curb of a street running across.
- It replaces the reading of "unless curbside van is large enough to block the full sidewalk"
  (inbox #2336 in amber-lemur) as an exception that keeps a wide vehicle at the curb on a street
  running up. No vehicle stands at the curb.
- It keeps "if it's blocking it should actually block. place the objects on the sidewalk in a way
  that the player can't pass", and "for a van to block the sidewalk it will need to block the
  whole sidewalk. plus a tiny margin that is not enough to walk past" (inbox #2336 in amber-lemur):
  the table below.

**Every footprint at its stance** (the entry curly-marmot's plan, section 5; she needs 28):

| Vehicle at real size | Free on each side, street up | Behind / in front, street across |
|---|---|---|
| Delivery van, 140 by 55 px | 12.5 | 27 / 9.6 |
| Car, taxi, police car | 16.7 | 27 / 15.0 |
| Ice cream truck, unmarked van, army truck | 15.3 | 27 / 13.2 |
| Repair van | 14.9 | 27 / 12.7 |
| Fire truck | 13.4 | 27 / 10.8 |

- **Each shuts its sidewalk.** On a street running up a body over 24 px wide leaves under 28 on each side. On a street running across the gap in front is 45 less the body's depth as seen: under 28 for every depth over 17, and not over the curb up to 45. A vehicle's length does not enter. The widest gap in the table is 16.7 px, 11.3 under what she needs.

- **A street running up is where it changes.** The signed stance there was the curb, with 10.8 to 17.3 px left toward the house; now 12.5 to 16.7 px are left on each side.
- **Its field goes with it.** The field's point is the vehicle's own middle (the signed plan's 4.2), so it goes with the vehicle across its sidewalk.
- **Its role does not change.** Every row of the signed plan's 5.2 that is a wall by where it
  stands today is one after: the widest free strip is under 28 on both sides (`EventScheduler`'s
  reading of the band, which makes a row a wall when the widest gap is under
  `RouteSidewalkRule.HER_LANE_CLEARANCE`, 28 px).

**What stands round a vehicle.**

- **No parked vehicle is pinned to the curb** (`EventDef.Pavement.PARKED`, `tools/decisions.sh merry-sparrow`): the
  delivery van, the repair van, the ice cream truck, the moving van and the raid's van, and the skip with them. The
  food cart keeps the curb, and the lane it leaves on purpose.
- **The repair van's hole, its frame and its cones** are 58 px along the sidewalk and as wide as the van (#2316). Beside a van there are 12.7 to 14.9 px, so the site does not stand beside the van: **it stands behind the van along the sidewalk, on both kinds of
  street, and in front of its nose where the van faces down the screen, since the van would hide it there (the assistant's pick, open to the player's overturn), its own middle on the sidewalk's middle line**, wholly inside the sidewalk
  (inbox #2348 in woolly-elk: "just place it further in"). One stance serves both streets, and
  the model's render (#2316) is the one both use.
  - **The site is a piece of the row's body** (`BodySpec.declared_pieces()`, the pieces a row's
    body is declared in), a rectangle at that end of the van's, so the dawn and she both meet it. The
    signed footprint is the van alone, since beside the van she could not get to the site; behind
    it she can, and would walk over the open hole up to the van's doors. Today's disc of 48 px
    covers both.
  - **A repair van is offered no tile where van and site leave under 28 px of a junction's
    corner.** Van and site together are 196 px along the sidewalk (138 and 58, #2316). On the first
    tile beside a junction they leave 25 px of the crossing street's sidewalk on a street running up
    and nothing on one running across, so that sidewalk is shut as well; on the next tile they leave
    57 and 30, which she passes. That is against "blocked paths will still be blocked the same way"
    (inbox #2336 in amber-lemur). So no tile beside a junction is offered, at either end of the
    block: 8 of a block's 10 are left. A vehicle over 136 px long loses the tile beside a
    junction on a street running across (golden-pelican's plan, 4.2); every other row keeps its tiles.
  - I measures the site at its install and what each vehicle leaves of a corner, the moving van's
    with its ramp first.
- **The ice cream truck's window.** Its model has a sales window on both sides with a seller
  leaning out of it, who is part of its picture. A small motion of the seller is owed ("all of
  them should have some motion or animation", inbox #2418 in speckled-marmot; the entry jolly-penguin); the
  model has none yet. No line of customers exists in the game. If one is ever drawn, it stands at the truck's end along the sidewalk, since the
  strip beside it holds nobody.
- **The doors men get in and out of.** Between a vehicle in the middle and the wall or the curb
  there are 5 to 17 px, and a walker's body is 18 across. Nobody is stood there: a man a parked
  vehicle lets out appears at its end, on the sidewalk's middle line, or from behind it, as the
  entry olive-raven (the man comes out from behind the vehicle on the far side) designs it. On a
  street running up the signed stance left 11 to 17 px on the house side, no room for him either.
- **The raid's vans** stand on the far sidewalk of her street, a street running across, three
  tiles to each side of her door (`ResistanceHappenings.RAID_VAN_OFFSET_TILES`), each standing as above, with 27 px free behind it. At a block of 10 her door is the block's
  fifth and sixth columns, so the vans' middles are 80 and 272 px along a block of 320, and a van
  87 to 95 px long ends inside the block's corner, by 4 px or less. At today's block of 8 the east
  one would reach about 30 px into the junction's corner at real size. I reads it again against
  the riot van's measured footprint.
- **The truck backing into a building** is not parked along its street: it stands across the sidewalk, its back in the wall and at most 27 px free at its nose until I, when its nose is at the curb, and leaves nothing on either side. A footprint 176 px long (pull request #2546) has no middle on a sidewalk of 80 that keeps it off the road: centered, 48 px of it would stand in the near lane. The rule does not move it. Its stance
  is settled: across the sidewalk (inbox #2395 in jolly-otter), as option 1 of the signed plan's
  `backing-truck-across`.
- **The dawn's readers and the suite** read the footprint where it stands, as signed; nothing
  about them changes but the place.
- **The clips are taken again** with the vans in the middle on both kinds of street.

**The check that holds it** is in the signed suite `tests/test_sidewalk_is_shut.gd` (the signed
plan's 5.4), on a street of each direction of the fixture:

- **where it stands**: for every vehicle the rules stand on a sidewalk along its street, on a street running up the middle of its footprint's rectangle across the sidewalk is the sidewalk's middle line, the two gaps are equal and each is under 28 px; on a street running across 27 px are free behind it and the rest in front. It is asked of the one function that says where a body stands
  across a sidewalk (the signed plan's 5.1, which `BodyStance`, the role and `validate()` all
  call); that function is handed the footprint and the band and no picture;
- **the picture does not move it**: the same answer comes back for a picture of any size and
  offset, and an installed vehicle's picture is drawn with the footprint's middle, as its install
  writes it into the vehicles' table, on the body's middle;
- **a corner stays open**: no parked vehicle, its work site counted in, leaves under 28 px of a
  junction's corner of 80 or 72 (the repair van's withheld tiles, above);
- the signed checks stand (by the bodies, by walking, the dawn agrees, the other way round). No check on the curb's line is made: no curb is read.

### 3.5 The water tower

**Decided: one section of its tank shorter than the first sheet's tower, at the player's word:
4.1 m to its top where a real one is 9 m, 0.46 of true size: a picture of 113 px from the front of
its foot to the far rim of its top, 54 px across its tank as before.** The player: "scale water
towers down a bit. people usually see them from the street so a smaller scale is already what
people have in mind" (inbox #2360 in sunny-dolphin); and of the tower of 128 px on the first
sheet, "take one segment out of the water tower" (inbox #2368 in spotted-lark). The tank loses one
of the three sections between its hoops; its width, its legs and its roof stay, and the tower
stands 79 px.

Against its roofs at a block of 10 (`t2_numbers_with_square_courts.out.txt` section 7, over the
5,731 lots of homes and shops of `t5_court_4x4_rows3.out.txt`; a thing stands on no outermost row
or column of its roof, its picture's top stays inside its lot, and the tank spans two columns at
every height):

| Tower's picture | Of true | Roofs that carry anything and hold it, block 10 | The same at a block of 12 |
|---|---|---|---|
| 96 px (three rows of roof) | 0.41 | 98.7% | 98.6% |
| **113 px (four rows)** | **0.46** | **49.6%** | 92.7% |
| 128 px (four rows) | 0.54 | 49.6% | 92.7% |
| 160 px (five rows) | 0.68 | 49.6% | 92.7% |

- **A tank of two sections instead of three changes no roof.** At 113 px as at 128 the tower needs four rows of roof
  from its foot's row to its lot's north edge, so a roof of six rows.
- **The block of 10 changes the roofs.** A lot a whole block deep is ten rows: three floors leave
  four rows of roof and two floors leave six. Of all roofs 37% are one or two rows and carry
  nothing, 31% are four rows and 31% six; at a block of 12 the roofs that carry anything are six
  and eight rows. So, with two and three floors rolled as often as each other, the tower stands on
  half of the roofs that carry anything: the buildings of two floors on a whole block's depth. No
  building of three floors on a block of 10 carries one, and her own building, with two rows of
  roof, carries nothing.
- **What would put it on the three-floor buildings, and is not taken**: a picture of 96 px or
  less, 0.41 of true, a size the player has not asked for after setting it twice; or its foot in
  the roof's front row, against the rule that nothing stands on a roof's outermost cells, which
  are the ones that draw the roof's lip. The roofs' kit sheet (M3) shows a roof of four rows with
  what it does carry.
- **Its share of its building**: it stands 79 px on a front of 128 or 192, where today's tank is
  drawn 48 px on a front of 64 to 96.
- **Its foot's cells** (two columns, one row) come from the kit's table, and
  `Building._roof_layout()` reserves them.
- **Its shadow is correct for the size drawn**: the model's outline at 4.1 m, its far end 51 px
  west and 51 south of its foot, dropped by the building's height where it leaves the roof.
- The first sheet shows it at 128 px; the roofs' kit sheet (M3) shows it at 113 on a roof of six
  rows. **M3's sheet also shows a roof of two rows with a chimney and a skylight on it, as the
  picture of four blocks has them, beside a bare one.** Bare is what the rule gives: nothing
  stands on a roof's outermost cells, and a roof of one or two rows has no others. The rule rests
  on today's drawn roof tiles, which the kit replaces, so it is the player's eye that decides;
  building it is P's, and one number.

### 3.6 Walkers beside the door

**Decided: the opening is 54 by 32 px, its leaf's head at 48 px with a transom light of 6 above
it. The walkers keep their pictures.**

- The parents and the policeman are rendered from a camera 25 degrees up and stand 39 to 44 px
  over their ground point; a walker of the crowd is rendered at 40 degrees and stands 34
  (`c_heights_over_ground.py`, `p8_people_and_doors-x4.png`). One door cannot be both people's
  door by its opening alone: at 40 px a parent's head is in the lintel, at 54 a walker reaches
  63% of it.
- **The leaf is what reads as the door, so its head clears the people who use it.** 48 is 1.09 to
  1.12 of a parent and 1.17 to 1.23 of the policeman, so no head crosses the bar; a walker (34)
  reaches 71% of it. At K the leaf is 2.5 m and the opening 2.8 m, a tall old street door. A leaf
  at 40 would put the transom's bar at 40 to 42 px, across the mother's hair in her own doorway:
  the first row of `p8_people_and_doors-x4.png`.
- **The figures the game sends to a door are on the parents' camera**: she stands at her own
  every morning, and a man a vehicle lets out goes in at one (`EventInstance.go_in_at()`); the
  guard and the robber are built on the policeman's model.
- **People keep their size** (the player's rule for this entry), and the two heights are side by
  side in the game today, since the parents are in (inbox #2340 in amber-lemur: "the new parents
  look good"). The plan does not re-render the walkers.
- The first sheet stands the father in her doorway (he is as tall as she is, and she is beside the
  van), and the policeman and a walker at another. If a
  walker reads wrong there, re-rendering the walkers is an entry of its own.

### 3.7 Trees

**Decided: a street tree is a young tree of about 5 m, the larger of the two modelled (the
orchestrating session's pick, open to the player's overturn, on the player's words that "the big
versions of the trees generally look better than the small versions", inbox #2451 in bouncy-finch):
a picture of 74 by 109 px (the linden), 76 by 110 (the acacia) or 59 by 110 (the birch), its trunk
clear up to a crown that begins at 37 px, over a walker's head, and is 69, 70 or 54 px wide and 43 to
45 high. Where trees are planted, and how rare they are, does not change.** The smaller one, 4.2 m,
a picture 61 by 95, 62 by 95 or 52 by 95 px with a crown 46 to 58 wide and 34 to 35 high, is the other
choice and is modelled beside it (`docs/evidence/sandy-penguin-the-streets-furniture-2026-12-19/`).

- **The player's words are about what a tree hides and how many there are**: "trees read like
  obstacles (they add noise) so it makes detecting actual obstacles harder [...] trees must be
  quite rare to be able to still place vans restaurants etc. also, trees make it harder to spot
  events like yeller, dog walker, etc." (the record M115, and `src/city/street_trees.gd`).
- **Rarity follows the periods, not the pixels**: six runs of three to five blocks, a pit every
  two periods, planted 55% of the time; 28 street trees a city at a block of 10 (24 to 32, `t5_court_4x4_rows3.out.txt`) where there are 27 today (23 to 33, `j2_block8.out.txt`).
- **What the larger tree hides**, measured with somebody of the crowd, 37 px high, walking behind it
  (`sizes.py` of the furniture's folder): walking past, nobody is hidden whole for longer than a step
  (1.1 at most); standing still, somebody is hidden for as long as they stand, on a street running up
  over 2.3 to 3.5 times the ground the smaller tree's crown hides (479 to 626 px of ground against 163 to
  243; the pit covers 864), and on the upper sidewalk of a street running across over no more than the
  smaller one (87 to 103 against 103 to 170, since the wall ends the ground behind it). Her with the pram is hidden by at most 89% where the
  smaller tree hides 80%, and a car by at most a third.
- **A taller tree moves its cover, it does not remove it.** A crown cannot be kept off the road: it is
  drawn north of its foot, over the road from the south curb or over the front from the north one.
  Planting on north curbs only would put every crown on a front's ground floor and on the people at it,
  the ones the player named.
- **The rule that replaces the tree of 72 px with a crown of 26 high, which never hid a whole person**
  (its numbers are in the furniture's README, "What putting it into the game needs"):
  - **A tree stands 38 px or more from a door, an alley's mouth or a way into a park**, measured from
    the middle of its foot, on the upper sidewalk of a street running across; on the lower sidewalk,
    where its crown hangs over the road, only its pit, 16 px to each side, must not lie before one. On
    a street running up it stands 102 px or more south of the south edge of an alley's mouth or a way
    in, or north of its north edge by the 14 px of its pit, since a nearer tree covers the sidewalk
    before it from the curb to 28 px from the wall.
  - **Two trees never stand close enough to hide a car between them.**
  - **The marks that show an event are drawn over the crowns** (the man who shouts, the dog walker),
    in a layer over the trees and under the houses, or over a house too where none can be found.
  - **Planting stays as rare as above.**
- The sheet of the furniture shows the larger tree beside the man who shouts on his beat, and the
  smaller one beside it (`tree-sizes-upper.png`, `tree-sizes-lower.png`). The player judges both in the
  game by eye (the review item freckled-magpie).

### 3.8 Events against fronts

**Decided: what is drawn on a front's grid moves with the fronts; what stands on the sidewalk is
the entry velvet-magpie's (the comparison of each thing's outline against its body) and comes
after the vehicles.**

- **On or against a front, each asking `FrontGrid` from the pull request L on** (or the value a
  building answers about its front, `BuildingFacade`, which names its windows by column and row,
  its entrance, its shops and what stands out from the wall): the fire of the burning building
  (`BuildingFire`), the posters (`PosterWalls`), the doors a figure goes in at
  (`EventInstance.go_in_at()`), the window the neighbor is at, and the fire escapes and porticos.
  L is not ready while one of them reads a tile where it means a bay or a floor, and N changes only
  the grid's numbers.
- **Not on the grid, though the first list named them: the collapsed frontage, the scaffolding and
  the crane's tower over a block** (`RoadClosure.CRANE_REACH_TILES`, the width of its picture, which
  comes from the kit's table). None of them counts a bay or a floor: the crane's strip is its
  tower's picture over building lots, which are tiles, and the scaffolding's picture is made to the
  floors' height by the kit (section 13). They ask `FrontGrid` nothing in L and are not in its files;
  the record of L says that this departs from the plan as signed.
- **On the sidewalk** (the stall, the café's tables, the skip, the checkpoint's hut, the works
  fence, the food cart): each keeps its body, which is balance, and its picture is modelled at K
  to stand on that body. The signed plan gives them to velvet-magpie's comparison, "for what is
  not a vehicle", after K. This plan does not move them earlier; the kit's table is what that
  entry writes its sizes into.
- **Nothing that blocks changes with a picture**: "the overall placement logic will still stay
  the same and blocked paths will still be blocked the same way"
  (inbox #2336 in amber-lemur).

### 3.9 The lower sidewalk and the controls

The player: "my question is still what happens if the player is on the lower sidewalk. their
thumbs are surely gonna block most of the important screen" (inbox #2367 in spotted-lark), after
"the controls of the game with the camera change now are on top of the other sidewalk which is
probably fine but how would it work when the player walks on the lower sidewalk?"
(inbox #2349 in woolly-elk).

**Decided: this plan changes neither the camera nor the controls. It hands their entries one
rule, measured to the thumbs, with its numbers, and the order the rule needs: the controls' lower
place before the new camera is judged. A street running across is 240 px. For the whole far sidewalk the camera's middle stands 60 px or more above the street's lower edge; the thumbs allow 23.5 (63.5 with the lower rings). The bound handed to the camera's entry is the half of the far sidewalk beside the road, 24 px.**

All sizes are px of the game's world, of which the screen shows 640 by 360
(`t2_numbers_at_10.py` section 8, `t6_court_and_thumbs.out.txt` section 2).

- **What the controls cover.** The game counts two corners as hidden (`ScreenCover`, the object
  that tells the world what the controls hide): each from its screen edge to its ring's far edge
  and from the ring's top down, the player's own measure (inbox #581 in feathery-lynx). With the
  rings where they are (`TouchControls.FOCUS_LEFT` and `FOCUS_RIGHT`, 120 px under the middle of
  the 1280 by 720 design box and 400 to each side, the running ring 49 in radius) the corners
  begin 35.5 px under the screen's middle and 175.5 px to each side of it.
- **A thumb covers more than its ring.** The picture made for the player's question
  (`6-lower-sidewalk-and-thumbs.png` of the first sheet's folder) draws a thumb 100 px wide with
  its tip 12 px over the top of its ring. That is an estimate, 19 mm on a screen 68 mm high, and
  not yet a look on a phone. By it a thumb's tip is 23.5 px under the screen's middle, and about
  300 px of the screen's width stay open between the two thumbs, where 351 are open between the
  rings.
- **The street against it**: above the rings' top the screen has 215.5 px, 23.5 more than a
  street running across; above the thumbs' tips it has 203.5, 11.5 more; and above the thumbs and
  under the meter bars, which cover the top 15.5 px where they stand, 188, 4 less than the street.

**The rule, for the entries leafy-moose** (the camera moves smartly and keeps in view what
matters) **and bouncy-penguin** (the controls lower on the screen), **checked by the entry
quiet-beaver** (her sidewalk never lies under the thumbs):

> While she walks along the lower sidewalk of a street running across the screen, and the touch
> controls are the ones in use, the camera's middle stands no higher above that street's lower
> edge than a thumb's tip is under the screen's middle: the rings' top (35.5 px with the rings
> where they are, 75.5 with the lower ones) less what a thumb reaches over its ring (12 px, until
> it is looked at on a phone), so 23.5 and 63.5. And no lower than 12 px above that edge, so that
> the far sidewalk is whole on the screen; 27.5 px keeps it clear of the meter bars too. The
> bounds are read from the controls and the lattice; only the thumb's reach is a number of its
> own.

**What today's camera, which is on her, does to it.** She walks from 14 to 50 px above the
street's lower edge (a sidewalk of 64, her body 28; measured on 64, and the camera's entry measures it again on 72). Px of her sidewalk's 64 that are lost, in the
two outer stretches of the screen:

| She walks | Rings where they are: beside a ring; under a thumb | The lower rings: ring; thumb |
|---|---|---|
| against the houses | 0; 0 | 0; 0 |
| the middle line | 0; **8.5** | 0; 0 |
| against the curb | 14.5; **26.5** | 0; 0 |
| the middle line, turned to face up the screen | 28.7; **40.7** | 0; 0.7 |

- **With the controls where they are, today's camera keeps the rule only in part**, on today's
  streets as after the flip: the half of her sidewalk against the houses, and not its middle
  line. What is lost is the strip against the houses, far to each side of her; nothing near her
  is under a thumb, since the thumbs begin about 150 px to each side of the screen's middle.
- **No camera keeps all of it with the controls where they are.** It has 11.5 px to stand in (12
  to 23.5), which holds her sidewalk above the thumbs and the far sidewalk on the screen, with a
  line 8.5 px or more under her sidewalk's middle line; and it cannot clear the meter bars as well
  (27.5).
- **With the lower rings the camera has 51.5 px** (12 to 63.5), and today's camera keeps the rule
  wherever she walks on her sidewalk.
- **Today's look-ahead** (`Stroller.CAMERA_LOOK_AHEAD`: the view leads her by 46 px the way she
  faces, 0.7 of it up and down the screen) moves the view along the street only while she walks
  straight along it. When she faces up the screen, as she does to cross, it lifts the view
  32.2 px: the table's last row. Turning to cross is the moment she leaves her sidewalk, and the
  rule does not ask for it then.
- **What the player asked of that camera** (inbox #2336 in amber-lemur):
  - "like moving it towards the middle etc": on the lower sidewalk a camera on the street's middle
    puts her sidewalk 32 to 96 px under the screen's middle, nearly all of it in the rings' rows.
    **It breaks the rule, with the rings where they are and with the lower ones.** The lower rings
    give it 31.5 px of the 64 (from her sidewalk's middle line at 32 to 63.5), at which the view
    reaches 51.5 px up the fronts across the street, most of a ground floor of 64 px with its door
    of 54; from the middle line today it reaches 20 px, 15.5 of them under the meter bars. On the
    upper sidewalk it is free: the lower sidewalk lies in the rings' rows there whether the camera
    is on her or on the middle, the case the player calls "probably fine"
    (inbox #2349 in woolly-elk);
  - "when the player steers towards an alley it can move up and won't have to show the other side
    of the street anymore": an alley that goes up opens beside the upper sidewalk, and moving up
    from there costs the lower sidewalk, which those words allow. From the lower sidewalk an alley
    goes down: the camera moves down, the far sidewalk leaves the top of the screen, and the
    alley, 64 px wide under her, lies between the two thumbs. Neither breaks the rule.

**What it means for the entries.**

- **The lower rings are what answers the player's question, and the camera keeps the answer.**
  The entry bouncy-penguin moves the rings to 200 px under the middle of the design box where they
  are 120, the orchestrator's pick, open to the player. **It is built before the camera of the
  entry leafy-moose is judged**, so that the camera is designed and looked at against the room it
  will have. The controls stay after the city's scale, as the entry bouncy-penguin has it. The
  flip needs neither.
- **The plainest way for the camera to keep it**, named here and left to that entry's design: on a
  street running across, the camera's height is taken from the street and not from her feet or her
  facing. While she is on the lower sidewalk it holds a line inside the rule's bounds, wherever
  across the sidewalk she walks and whichever way she slants, and it follows her up only once she
  steps onto the road. It is also a camera that does not move when she weaves round a walker.
- **The check on a phone** (quiet-beaver) comes after both, and settles the thumb's reach.

**Two more facts for the camera's entry.**

- **A street running up is 288 px after the flip.** From the middle of her sidewalk the far sidewalk lies 168 to 248 px to the side. Whether its outer lane falls in a ring's columns at those widths is the camera entry's to measure; her own sidewalk is never under a thumb there.
- **On the upper sidewalk of a street running across** the lower sidewalk lies in the rings' rows
  with the rings where they are and with the lower ones.

## 4. Every timing and reach the city's size sets

The player: "well timings and noise etc need to be scaled, too" (inbox #2361 in sunny-dolphin).
Nothing is kept by default. A number is kept only where it is tied to a person or a vehicle, whose
sizes and speeds do not change, and the tables say which.

### 4.1 The factors

`t2_numbers_at_10.py` section 1.

| What grows | Today | Block 10 | Factor |
|---|---|---|---|
| A block's side | 256 px | 320 px | 1.25 |
| A period along a street running across | 448 px, 4.87 s walked | 608 px, 6.61 s | 1.36 |
| A period along a street running up | 448 px, 4.87 s | 560 px, 6.09 s | 1.25 |
| The mean period | 448 px | 584 px | 1.30 |
| A calm zone of two by two blocks, corner to corner | 10.82 s | 13.9 s | 1.28 |
| Her door to the nearest calm area, median (`p6`, `t5`) | 45 tiles, 15.7 s | 21.4 s (24 cities, the entry curly-marmot) | 1.36 |
| A street's width | 192 px | 240 across, 288 up | 1.25, 1.50 |
| Street inside the crowd's box of 1,600 px (`p10`) | 11,429 px | 8,782 px | 0.77 |

**The factors above are the entry curly-marmot's, whose plan keeps the signed lengths in tiles. A length along the city takes the period's factor, rounded to 6/5; a number pitched against a
block's side and not a period takes 5/4.** Each is a start value: it is set, the cost table is
regenerated (`tools/cost-table.sh`), and the measurement named in 4.5 is taken before its pull
request merges (the skill **balance**: a density is measured, never derived).

**A day is not a length.** `j4_walked_days.sh` walks days 6, 9 and 12 on two seeds with the real
game, mark to task to calm to home, at a block of 8 and of 12 with nothing else changed. Five of
the six days finished (day 12 on one seed reached no calm area at either size), and those five
together took 1.06 times as long at a block of 12 (492 s against 462), one by one 0.72 to 1.78
times, each pair in a different city: too few to set a clock by. Where the mark and the task are,
and the wait in the calm area, are not lengths of the lattice. So the clock gets no factor from
the period: it is measured (4.2, T1).
No day is walked at a block of 10: `j4_walked_days.sh` walks 8 and 12, and 10 lies between them.

### 4.2 What moves

| Number (main's value) | Factor | Becomes | Measured effect |
|---|---|---|---|
| The day's clock (`Tuning.DAY_LENGTH_SECONDS` 210, `CURFEW_DAY_LENGTH_SECONDS` 180) | measured; the period's 1.30 at most | set in T1 so that the walked days take the share of the clock they take today, on the sum over days 6 to 14 and three seeds, leaving out a day that does not finish on both lattices | no day is walked at a block of 10; the five walked days of `j4` are 1.06 times as long in sum at a block of 12. By arithmetic on the medians a day walked well (out, calm, back) is 41.9 s today, 45.3 s at a block of 10 with nothing moved (1.08) and 47.8 s with the calm rate moved (1.14) |
| The sleep meter's rate on a street (`Tuning.SLEEPINESS_GAIN_WALKING` 0.42 a second) | the clock's, inverted | 0.42 x 210 / the new clock (0.368 at 240, 0.356 at 248) | a whole day of street alone reaches 88% of the meter, as its comment and `tests/test_meters.gd` hold it; at a clock of 240 with this kept it reaches 101% |
| The calm zone's multiplier (`Tuning.SLEEPINESS_CALM_ZONE_MULTIPLIER` 21) | to the zone | the calm rate 6.72 a second: 16 at a street rate of 0.42 | a zone fills in 14.9 s against 13.9 s to cross it: 1.07 laps (1.05 today); the flip measures it, and T1 sets it again with the clock |
| The bar's fall while walking (`Tuning.EXCITEMENT_DECAY_WALKING` 6.0 a second) | to the period | 5.1, **in T3 with the scale of 4.4 and never alone** | a period of quiet street (584 px) gives back today's 18.5 points (the entry curly-marmot's plan). **Alone, the fall makes the protest a wall**: its cost through its middle passes the line at 48, and the passes by the man who shouts and the street musician cost a fifth more. With the peaks of 4.4 no row changes its role, and the dog walker stays just under the line |
| The crowd's people (`Tuning.CROWD_PEDESTRIANS_PER_ACT` 200, 150, 42, 70) | 0.77 | 154, 115, 32, 54 | the same people on each px of street: the box round her holds 0.77 of the street. Unmoved, the sidewalks are 1.30 times as full and the quiet street's floor rises |
| The crowd's cars (`Tuning.CROWD_CARS_PER_ACT` 34, 26, 8, 16) | measured | at G and at H | the signed plan measures the traffic at G and at H, where a car becomes its real length; this plan adds no factor |
| The beat of the man who shouts and of the chatting mother (8 tiles each way, on their catalogue rows) | 5/4 | 10 tiles | from a sidewalk tile a beat of 8 passes a junction or a side route 100% of the time on a block of 8 and 84% on 10; a beat of 10 passes one 100% again (`t5`, 163,280 beats). One way takes 10.7 s where it takes 8.5 |
| The routes of what walks or drives a round: the dog walker 30 tiles, the police patrol 40, the unmarked van 50, the army column 50, a route with no length written 24 (`RouteSpec.DEFAULT_TILES`) | 6/5 | 36, 48, 60, 60, 28 | each covers the periods it covers today: 2.18, 2.91, 3.64, 3.64, 1.70 (today 2.14, 2.86, 3.57, 3.57, 1.71; kept, they cover 1.82, 2.42, 3.03, 3.03, 1.45) |
| The patrol car's reach from her door on the night of the raid (`ResistanceHappenings.RAID_PATROL_REACH_TILES` 7) | by formula | to the middle of the junction at either end of her block, asked of the lattice: 9 tiles west and 8 east of the door's tile, which is the block's sixth | as today |
| How far a crossing is looked for by the hints (`NearestCrossing.SEARCH_TILES` 10) | 6/5 | 12 | a crossing is at most half a period off: 7 tiles today, 8.5 |
| The least walk from her door to a park (`CityGenerator.MIN_HOME_TO_PARK_TILES` 30, the number the generator scales to the lattice) | 6/5, done by the generator | 36, from nothing G sets: the constant stays 30 (set to 36 it asks for 43 tiles on G's lattice) | 2.18 periods of walking (2.14 today); 12.5 s where it is 10.4. Measured: all 40 seeds make a city with it (`t5_court_4x4_rows3.out.txt`) |
| The plaza in a shops' block (`CityGenerator.SQUARE_SIZE_TILES` 4) | kept | 4 | half a block of 10 is five rows, no even cut. At 4 the block keeps a row of buildings six rows deep along its whole side, two floors, and a piece of four rows beside the plaza; at 6 the row along the whole side is four rows deep and one floor. Measured at 4 (320 plazas, `t5`) |
| The apartment court (`CityGenerator._apartment_court_tiles()`: a block's side and two tiles, 10 today) | to the mass, done by the generator | 12, from nothing G sets | crossed in 5.9 s against 7.0 s to fill, where its comment holds 4.9 against 5.7; six and eight rows of building north and south of it. Measured (39 courts of 12 by 12, `t5`). Kept at 10 it is crossed in 4.9 s against 7.0 |
| The lights' cycle (by `Tuning.signal_cycle_seconds()`) | follows | 21.3 s from 17.1 | her longest wait to cross the main road about 14 s from 10.1. At a wave of two blocks the cycle is 13.0 s and the main road's green 31% of it, from 47%. Measured at both at the flip |
| A noise's reach (the 42 rows that make one; what chases her and the explosion of the last day keep theirs) | 1.25 | the radii of a row's noise times 1.25 (`Tuning.NOISE_REACH_SCALE`) | 4.4; the plan of azure-elk has the rule, the peaks row by row and the steps |
| What reads the lattice by formula: where a task is put from its mark (`MarkReach`), a leg of a walk-on (`WayOn`), the draw band (`UnitDraw.draw_ahead()`), the trees' pits, a walker's look ahead, the outside's depth, a closure's rectangle | follows | | nothing is written; each asks `StreetLattice` |
| How far across her sidewalk a thing still counts as on it for a thought (`SeenThings`), which tiles are a junction's box on her way (`HerWay`) | follows | half a sidewalk and half a lane; the box's own count | nothing is written; both ask the map's `StreetLattice` |
| The lesson's dog walker, sent 3.5 s of her walking short of the corner of his street (`EventDirector.LESSON_WALKER_SEND_SECONDS`), half a picture's height up it | re-measured | | no tiles are written: her pace and the picture set both, and the record grassy-kestrel has what it measures on these streets |

**What the bar's fall is held against.** The fall is not a free number: four lines in the code and
two in its tests read it, and a value of T3 is checked against each (`r3_checks.out.txt`,
`r4_checks.out.txt`).

- **The wall line** (`EventScheduler.WALL_WORTH_OF_COST`, 48 points): a row whose cost through its
  middle (`EventDef.walk_through_cost()`: its mean emission on that line less the fall, over the
  time the crossing takes) is 48 or more is a wall, and `EventScheduler.role_for()` takes a wall
  off every route. The protest is where a resistance task sends her, and its row's comment says "a
  protest off the corridor is a task she cannot reach".
- **The far lane** (`StreetLattice.far_lane_px()`, asked of the lattice for the direction: 36 px on a street running across, 40 on one running up): a standing row whose loud reach
  (`EventDef.line_reach()`, the distance at which its peak emission crosses the fall) is 32 px or more leaves no line along a sidewalk and is a wall. The food cart's is 29.9 px today; the entry curly-marmot's plan keeps it under 36 px.
- **The way across** (`EventDef.is_heard_at_the_far_column()`, asked of the lattice for the direction: 150 px on a street running across, 188 on one running up, 112 today; from a sidewalk's curb to the
  middle of the column against the buildings across the street): `EventDef.validate()` refuses on
  load a row slower than she walks that comes down her sidewalk with a loud reach of that bound or more.
  The dog walker's is 97.5 px today.
- **The hints** (`SeenThings`): a thing is one whose noise reaches her where its peak emission at
  the far lane of her own sidewalk is over the fall, so a row whose peak is under the fall is
  never one. The poster crews' peak is 5.0, so a fall under 5.0 makes them loud, and by the far
  lane a wall (a loud reach of 48 px at a fall of 4.75). No peak lies between the two falls, 6.0 and 5.1.

- **Running past** (`tests/test_events_costs.gd`): running through a row costs more than walking
  through it, for every row but the crash of two cars. A row crosses where its mean emission on the
  line passes 29.6 a second at a fall of 6.0, and a little less at T3's. The loose dog's is 28.8, and its
  row's comment says so: 39 "is the loudest this field gets before that flips". With its peak set by the plan of azure-elk (about 0.88) its mean is 25.3, and it needs no cut of its own.
- **The cyclist's pass** (the same suite): pinned at 16.0 points, within 0.1. At T3's fall it is higher; with his peak set by the plan of azure-elk (a factor of 0.841) it is 16.0 again.

So 5.1 has 0.1 points of room over the poster crews, and the food cart's lane is tight (the entry curly-marmot's plan, section 6). **A
measured value of 5.0 or less re-sets those two rows in the same pull request or is not taken.**

### 4.3 What is kept, and what ties it

| Number | Tied to |
|---|---|
| Walking 92 and running 168 px/s; the walkers' 46 to 74 | a person's pace; the walk cycles are drawn for it |
| Her body (radius 14, the 28 she needs); a walker's field (22 and 30 px), the yield distance (96), the sidestep (four tiles before a body) | a person's body, and two sidewalk lanes 48 px apart crossed at a walker's steering speed |
| A car's speeds (130 to 185), headway, gap, sights of 200 px; its field (38 and 104); the horn's radii | a vehicle; H works its body numbers out again from the footprint, as signed |
| The horn's time (2.2 s on a road of 96, 2.9 s on one of 128) | a road's width over her walking speed, by formula, as signed in F |
| The side green (5 s) and the amber (2.4 s) | a person crossing a road of two cars' footprints; F holds their relations on both widths |
| A pursuit's 30 s and its speeds; the two seconds of `AHEAD_LEAD_DISTANCE` (248 px); the telegraph of a row that chases her | a person's time to react, and a pursuer between her walk and her run |
| `OUT_OF_SIGHT` (420), the crowd's box (800), the events' stream (900 and 260), a guard's farthest stand (14 tiles) and the ring he moves in (3), how far ahead her way is drawn (10 tiles) | the screen, which shows people at their size: 640 by 360 px at the same zoom |
| How far back she walks before the hint to turn round (6 tiles, "two seconds of walking"), how much nearer a target must be for the arrow to leave its own (4 tiles), the neighbor's walk home in seconds and its band of 8 tiles | a time at a person's pace |
| A court inside a block (`CityGenerator.COURTYARD_SIZE_TILES` 4, both ways) | two bays of a front; the 16 tiles under which the escape's planner counts no place to rest (`FinalePlanner._SMALLEST_CALM_AREA`) |
| Her doorstep (2 by 2 tiles), a monument's footing (2 by 2), an alley (two tiles) | a door's bay; a statue's base; a way for people on foot, 2.6 m at K |
| The raid's vans, three tiles from her door (`RAID_VAN_OFFSET_TILES`) | a van's length beside a doorstep one bay wide; at a block of 10 both stand inside her block's length (3.4); read again in I against the footprint |
| The room kept round a checkpoint's door (`CHECKPOINT_EVENT_GAP` 176 px) | the gate's own field (120 px), which 4.4 keeps |
| The crane's strip over a block (`RoadClosure.CRANE_REACH_TILES` 7) | the width of its tower's picture, a machine's; from the kit's table once it is modelled |
| The radii of a row that makes no noise, stops short of the far sidewalk, or is sent at her | 4.4 |
| The six sidewalk locations and three sections of a street (`StreetLocations.SECTION_ENDS`, thirds) | shares of a street's length, so they follow; "the overall placement logic will still stay the same" (inbox #2336 in amber-lemur). The declared table of what a day places is not touched |

### 4.4 How far noise carries

**The player's word answers whether noise scales and how it is shaped: it scales, and its reach need not be a circle** (inbox #2361 in sunny-dolphin; inbox #2389 in jolly-otter). **Decided: the plan of azure-elk, `docs/todo/2026-12-14-azure-elk/plan.md`, holds the rule and T3's files, waits and checks.** A noise is a circle a quarter larger, as the city is: the radii of a row's noise are multiplied by 1.25 (`Tuning.NOISE_REACH_SCALE`), and from the far sidewalk it costs no more than today. What chases her (seven rows) and the explosion of the last day keep their reach, and every row that makes no noise stays as it is. The peaks, the sixteen telegraphs and the dog walker's role are that plan's section 4, set in T3 from the cost table. What follows stays good under it.

- **Why the shape is a circle.** The blocks grow by a quarter and so does the street she crosses (192 to 240 px across), so a px of street and a px of block count alike. The far sidewalk is the way round a thing: "all obstacles should be routable around by eg crossing to the other side of the street" (PLAYTEST-69), and a reach that stops short of the far sidewalk is tied to a vehicle's size, the one reason this section allows for keeping a number; from the middle of her sidewalk the middle of the far one is 168 px on a street running across and 208 on one running up.
- **The game holds the same line on load.** The way-across bound of 4.2 is what a slow walker on her sidewalk must stay under, "so that the far column is out of its reach from every line of hers" (its comment in `event_def.gd`). A reach scaled by 1.25 stays under it on both kinds of street; T3's check holds it row by row.
- **Of the catalogue's 63 rows 42 make noise.** 22 of them reach the middle of the far sidewalk
  today and 20 stop short (the dog walker 105 px, the schoolchildren 120, the poster crew 110, the
  cyclist 90 and the rest); they do so after T3 as well.
- **Placement** is measured with the scaled radii (`tests/probes/placement_rows.gd`, main and branch), in
  T3: a field is refused more ground along a block by a route's junctions, a calm
  area's inside and a region's doors (`MastSites` reads the loudspeaker's own reach, and all six
  masts must still find a place). Whether the places of the man who shouts, whose beat is 10 tiles
  (320 px one way), still pass the rule that a beat leaves her an opening (`PacingOpeningRule`) is
  part of that measurement.
- **A street running up**: the two silent vans and the playground stop short of its far sidewalk
  (160 px) and cost nothing either way; the loose dog is sent at her. The truck backing in stands
  on no other kind of street: its field's place is 176 px from the far sidewalk's middle on the wide
  road and its reach is 175, as today.
- **A parked vehicle's field** keeps its point, the vehicle's own middle, which 3.4 moves across its sidewalk with it; its radii are the catalogue's.
- **The noise pass after the sizes stays the player's** ("we can figure that out once we decide
  on the right sizes", inbox #2336 in amber-lemur): inbox #2361 says noise scales, not that their
  pass is done. The signed plan's list for it stands (its section 7).

### 4.5 Where each is measured

- **G, the flip**: the calm multiplier and the beats, since its own tests need them; the lights at
  a wave of two and three; what a day places (`tests/probes/placement_cells.gd`,
  `placement_rows.gd`), as signed. G sets the multiplier to 16, the calm rate of 6.72 a second at the unmoved street rate.
- **T1**: the clock, the sleep meter's rate on a street, and the calm multiplier re-set for the
  same calm rate. Measured by the walked days (`tests/probes/m184_route_timing.gd`, days 6 to 14,
  three seeds, on main and on the branch).
- **T2**: the crowd's people, by the crowd's floor and its contacts (`tests/crowd_rig.gd`, and
  the four measurements of **balance**, "Crowd density"), after H, so that the cars are their real
  length.
- **T3**: the fall, the scale of the radii (1.25) and the peaks, by the cost table (`tools/cost-table.sh`, both passes
  of every row beside today's), the roles (section 6) and what a day places.
- **T4**: the routes and the two lengths in tiles, by what a day places.

## 5. The order of pull requests

**One mechanism each, one fresh builder each** (inbox #2106 in azure-stork). The signed letters A
to K stand with their files as signed. A brief reads its file list again from `origin/main` when
its step starts. `FrontGrid`'s and `CityKit`'s own files go where `tools/check_layers.py` puts the
data layer.

| | Mechanism | Files it changes | Waits on | She sees after it |
|---|---|---|---|---|
| **0** | the sheet of section 10; it is made, and the player's decision came from it | its evidence folder | nothing | nothing in play |
| **B to F** | as signed | as signed | as signed | as signed |
| **L** | **one object owns a front's grid** (`FrontGrid`), one tile a bay and a floor for now. Every reader of 3.8's first list asks it, and what 3.8 leaves out of it (the crane, the scaffolding, the collapsed frontage) counts no bay | `src/city/front_grid.gd`, `building.gd`, `building_facade.gd`, `front_drawer.gd`, `city_fronts.gd`, `city.gd`, `poster_walls.gd`; `src/events/simulation/views/building_fire.gd`; `src/resistance/resistance_director.gd` | A | nothing |
| **the least rows** | **no building under four rows deep** (`Tuning.MIN_BUILDING_ROWS` 2 to 4; a run is played on it with `--house-rows 4`), and what is too shallow beside her door is a front yard, whose body stands (section 3.3's list). The streets, the blocks of 10, the calm multiplier and the beats are in the game without it (`tools/decisions.sh golden-pelican`) | `src/autoload/tuning.gd` (the one number), `src/city/recipe_city_context.gd` (`front_yard_rects`), `src/city/recipe_city_builder.gd` (the lot's own least), `tests/test_reachability_grid.gd` (the least rows on blocks of 8), `docs/CITY.md` | nothing | every house a floor and two rows of roof; a front yard on each side of her door |
| **H** | the crowd's cars at real size, as signed | as signed | G | as signed |
| **T1** | **the day's clock and the sleep meter** (4.5) | `src/autoload/tuning.gd`, `tests/test_meters.gd` | G, T4 | a day as long as its walks ask |
| **T2** | **the crowd's people** on each length of street | `src/autoload/tuning.gd`; measured by `tests/crowd_rig.gd` | G, H | sidewalks as full as today's |
| **I, J, K** | as signed, with the footprints; the rule of 3.4 is in the game (`tools/decisions.sh merry-sparrow`), with its checks "where it stands" and "a corner stays open" in the suite | as signed | as signed | as signed, and no van at a curb |
| **T4** | **a length along the city covers the periods it covers today**: the routes, the patrol car's reach on the night of the raid, the hints' search for a crossing | `src/events/data/event_catalogue.gd`, `parts/route_spec.gd`, `src/resistance/happenings.gd`, `src/player/hints/nearest_crossing.gd` | G | a patrol that covers its blocks |
| **T3** | **noise**: the bar's fall of 4.2 and the scale of 4.4: the scale 1.25, the fall 5.1, the peaks, the sixteen telegraphs, the dog walker's role pinned (the azure-elk plan's T3) | `src/autoload/tuning.gd`, `src/events/data/event_catalogue.gd`, `tests/test_events_catalogue.gd`, `docs/COSTS.md`, `docs/EVENTS.md`, `docs/MECHANICS.md` | K, T2, T4 | noise that fills a block as it does today |
| **M1 to M4** | **the kit, a family each**: M1 the script, the camera, the table (`CityKit`) and the fronts with their doors, shops, states, fire escapes, posters and front yards; M2 the ground; M3 roofs, a roof of one row among them for the houses north and south of a court, towers and their outlines, its sheet showing the tower at 113 px and a roof of two rows both bare and with a chimney and a skylight (3.5); M4 furniture and the one-of-a-kind buildings. Four building pull requests; each family is shown on the one gathering pull request with every part beside today's, where the player decides one by one (**illustrated-png**), and no part waits for a yes to a picture before it goes into the game. That is the assistant's reading of "let's build it for now anyway; I want to see everything we planned in game" (inbox #2451 in bouncy-finch), whose second half is about everything; it overlaps the player's earlier "decide one by one" (inbox #2209 in woolly-raven), which stays as their right to send back each part, now after seeing it in the game. **Nothing is left of M1**: the parts are the family `art/illustrated/house-fronts/`, made again with `tools/render-models.sh house-fronts`, and `CityKit` (`src/city/city_kit.gd`) is their table: each part's picture, ground point, bays, openings, the bare wall beside it, the places of a sheet and a sign, and what a house has to know to lay it. The half bay of blank wall (3.3) is the first 32 px of the strips and the bricks and has no picture of its own. Nothing takes the family's page until N, which takes it, lets today's fronts go and chooses which house gets which part (`tools/decisions.sh sandy-penguin-sunny-otter`). **Left of M2**: the models of the grounds no other step owns: the sand, the forest, the spoiled calm places and the land round the city (sea wall, fence, mountain, scree), and the grass; the game draws these as today until they are modelled. The ground of the streets, alleys, squares, her steps and a park's paths is the family `art/illustrated/ground/` with a table of its own, `GroundKit` (the record sandy-penguin-quiet-walrus), and the review item sandy-penguin asks whether the alley is right now and what else looks wrong. The models, their scripts and the pictures are in `docs/evidence/sandy-penguin-the-ground-2026-12-19/`. **Left of M3**: the roofs' part of the table (`CityKit`), with each thing's foot and the outline of its shadow, and the roofs as a family under `art/illustrated/` which the player has said yes to, the low roofs bare (inbox #2439 in bouncy-llama); the models, their script and the pictures, the tower at 113 px among them, are in `docs/evidence/quiet-gecko-roofs-and-water-tower-2026-12-19/`. **Left of M4**: the one-of-a-kind buildings, not modelled; and for the furniture, what the street's things leave: **the street's things (the lamps, the traffic lights and the lights for people on foot, the hydrants, the mailboxes, the newspaper boxes, the bicycle stands and the bin) stand installed by the entry spotted-moose, as a family of their own under `art/illustrated/street-fixtures/` with their feet in its own table (`FixtureKinds`), and not by M4 or R1** (the signed plan of spotted-moose, section 4; `tools/decisions.sh spotted-moose`). What stays with M4 is the part of the table (`CityKit`) and the family under `art/illustrated/` for the trees, the quay's lantern and rail and the parks' things (benches, flower beds, the playground's pieces, park lamps, gateposts and bins); **the trees' pictures are installed once, by that family, and the street trees stand by step 18 of spotted-moose's plan and the parks' trees by its step 19e, both waiting for the family**, which the player likes (inbox #2445 in plush-yak), the trees modelled again after the oak (inbox #2444 in plush-yak): they "look mostly good now", with the birch turned so that no cut branches show, the upper trunks mostly behind leaves and the larger versions preferred (inbox #2451 in bouncy-finch), which the models follow. All of it stays: street and park lamps, bins, flower beds, the playground's pieces, and the lights for people on foot at the main road's crossings only. Where each thing stands is the signed plan of the entry spotted-moose, which builds the street's things in its own steps, the pictures among them, before the flip and the parks' after it. A mailbox, a relay mailbox (the box with no slot), hydrants with their posts and six things nobody asked for (newspaper boxes, a telephone, a parking meter, a fire alarm, a street sign and a bicycle stand, empty and with a bicycle) are modelled in `docs/evidence/sandy-penguin-mailbox-and-hydrants-2026-12-19/`. The player's "we can also do mailbox, hydrants, etc." (inbox #2445 in plush-yak) allows things of that kind. Of the six they like the newspaper boxes and the bicycle stand with and without a bicycle, and they take out the telephone, the parking meter, the fire alarm and the street sign (inbox #2451 in bouncy-finch), which are modelled and not used. Where each that stays stands is the entry spotted-moose's plan, and their pictures are game art (`art/illustrated/street-fixtures/`). The street tree is the larger one of 3.7, about 5 m, the orchestrating session's pick, open to the player's overturn; the smaller is modelled beside it. The high hedge and its gateposts are picked for the hedged parks (the entry feathery-hawk), with ways in of three tiles on the east and west sides in place of the two (48 px) of that entry's plan, section 6, since two are hard to see; both are the orchestrating session's picks, open to the player. The furniture's models, their scripts and the pictures are in `docs/evidence/sandy-penguin-the-streets-furniture-2026-12-19/` | a direct PNG family under `art/illustrated/` and its evidence folder; nothing in `src/` but the table | 0; M2 to M4 after M1 | nothing in play |
| **N** | **a bay and a floor are two tiles**: the grid's numbers, heights in floors, M1's parts (the cooling machines among them, behind their house's cage on the ground floor: section 13, "How a front is laid"), her building and its front yards, and where the sheets and the resistance's signs go (3.3); a front is laid in the order of section 13, "How a front is laid", and its doors and open shops go dark with the power as its windows do; **the fire of a burning house in the new openings**, from `KitFire` in the place of `BuildingFire`'s own loops (section 13, "How a front burns"), and with it `art/illustrated/burning-building/` goes but for its strip of smoke; **the stone of a public building** (section 13, "The stone of a public building"), each a variant on some public buildings and none on all of them, with the loops of its own that its windows and doorways burn with; the new pictures cover about twice today's area on as many floors, so **the fire's drawn area is measured on the new houses and brought down if it costs frames** | `FrontGrid`, `src/city/building.gd`, `building_facade.gd`, `city.gd` (`_HEIGHT_TILES`; `MAX_HEIGHT_FRACTION` goes), `poster_walls.gd`, `graffiti_places.gd`, `src/events/simulation/views/building_fire.gd` and `fire_look.gd`, the pages `house_fronts` and `front_fire` | L, G, M1 | doors she fits, shops of two bays |
| **O** | the ground drawn from M2: sidewalk, curb, road, crossings, alleys, the squares, the courtyard, the precinct, the doorstep and a park's paths. It is in the game (the record sandy-penguin-quiet-walrus); what is left is each ground M2 still has to model, drawn the same way | `src/city/ground_kit.gd`, `ground_paving.gd`, `ground_pieces.gd` and the family `art/illustrated/ground/` | G, M2 | the ground of the streets, the squares and the parks at K |
| **P** | roof things from M3, placed by their foot's cells, shadows from the table's outlines; the building's one tile kept | `src/city/building.gd` (`_roof_layout()`), `roof_drawer.gd`, `roof_shadows.gd`; `roof_silhouettes.gd` goes | N, M3 | the towers and their shadows |
| **R1** | the quay's lantern and rail from M4. Nothing else of the scenery is left to it: the trees' pictures are installed once, by M4's family, and the street trees stand by step 18 of the plan of spotted-moose and the parks' trees and things by its steps 19b to 19e, the street's own things are installed as pictures, with their long shadows, by its steps P1 and P2 and stand by the steps that lay them, and the bin's states are the entry spotted-stork's | `src/city/quay_lantern.gd`, `quay_rail.gd` | M4 | the quay in one style |
| **R2** | the one-of-a-kind buildings from M4 | `src/city/building.gd` | P, M4 | the rest of the city in one style |

- **After the flip two lines run side by side**: the vehicles' line (H, T2, I, J, K, T4, T1, T3)
  and the kit's (M1 to M4, N, O, P, R1, R2). Until 2026-12-18 one runs at a time, the vehicles'
  first (3.1).
- **The vehicles' line goes one pull request at a time, in this order: H, T2, I, J, K, T4,
  T1, T3**, since every one of them writes `tuning.gd` or the catalogue.
  - T1 and T3 do not wait for the entry snowy-ferret, whose shares up and down the screen stay at 1
    (inbox #2565 in fluffy-koala). T1 comes after T4 and not after H; nothing in I, J, K and T4 reads
    what T1 sets. (The orchestrator's pick, open to the player's overturn.)
  - H goes straight after G, so that small cars drive on wide roads for the one pull request the
    signed plan tells the player of, and T2 measures the crowd beside cars of their real length.
  - T2 is one file and waits on nobody but H: the sidewalks' fullness is off for two merges after G. The day's
    clock stays today's until T1.
  - I, J and K before the noise, since the player's words put the sizes first, and I moves the
    place a parked vehicle's noise comes from, which T3 measures.
    - T3 last. Until it, the longer blocks give back more calm than today's, which makes a day easier and breaks nothing.
  - T4 waits only on G. It moves up where I, J or K is waiting for a model.
- **No release is cut until K, T4, T1 and T3 are in**, and the least rows and the courtyards' second archway
  (the entry minty-bunny) with them: between them the city is large and its day is not yet set. The two city steps are
  one pull request each, after the switch to the new streets and not in it, so that each change to the cities is looked at by itself (the
  orchestrator's pick, open to the player's overturn).
- **What stays small in between**: the fronts from G to N (floors of 32 px on blocks of 10), and
  the vehicles from G to H. Each pull request says so.
- **The sidewalk things** follow K in velvet-magpie's entry (3.8), and the player's noise pass and
  the camera follow as signed.
- **The camera is asked for one rule, measured to the thumbs** (3.9), and is handed these facts:
  a screen shows 1.18 by 0.70 periods at a block of 10; its lead is the number that
  `Tuning.OUT_OF_SIGHT` and nine readers rest on (`p10`); a street running across becomes 240 px and one running up 288. The flip does not wait for it.
- **The controls follow this entry, and the camera is judged after them**: the rings' new place
  (the entry bouncy-penguin) after the city's scale; the camera in the game (the second item of
  the entry leafy-moose) judged with the rings there; then the check on the lower sidewalk (the
  entry quiet-beaver). The camera's design, that entry's first item, waits on nothing here (3.9).
- **Changing the block's size after the flip** costs a save and the recipes again; before it, one
  constant and the fixture's runs.

## 6. Checks that hold

Each is a relation a test holds on both lattices, not a setting restated:

- no building lot is under four rows deep, or under three beside a court inside a block, and a
  front yard is no building (the generator's suite, over its seeds);
- over the generator's seeds on the fixture most cities have a court inside a block (35 of 40 in
  `t5`), and the escape's planner counts every one there is: a rule that can only be kept by making no court, or none that
  is a place, is caught;
- until the flip every seed's city is what it is today (the fingerprints of
  `tests/probes/no_one_tile_buildings.gd`);
- a calm zone is not filled by one walk across it, and a block and a zone cost about the same a
  walk (`tests/test_generator.gd`, already there);
- a whole day of street alone stays under a full meter (`tests/test_meters.gd`, already there);
- a vehicle parked on a sidewalk stands as 3.4 says, whatever its picture's size: on a street running up the middle of its footprint is on its sidewalk's middle line with the same gap, under 28 px, on both sides, and on one running across 27 px are free behind it (`tests/test_sidewalk_is_shut.gd`, the check "where it stands" of 3.4);
- no parked vehicle, its work site counted in, leaves under 28 px of a junction's corner of 80 or 72
  (the same suite, the check "a corner stays open"). If I finds that a vehicle other than the
  repair van fails it, that is the signed plan's own fork (its 4.2), and it goes to the player
  with the numbers;
- a pacing beat reaches a junction or a side route from every tile it can start on;
- **no row of the catalogue changes its role (`EventScheduler.role_for()`) between main and T3**:
  the dog walker and the protest stay friction, the leaf blower stays a wall
  (`tests/test_events_catalogue.gd` holds the protest's relation today). The line of 48 is not
  moved to keep a row on its side. It is set by the dog walker under it and the leaf blower over
  it, and is re-derived only if the measured cost table moves one of those two across it, as the
  **balance** skill asks of a rate that moves (`references/route-costs.md`); at the start values
  they stand at 46.8 and 54.2, and it stays 48;
- **no row's loud reach crosses the far lane's 32 px or the way across's 112 px between main and
  T3, and no row's peak crosses the fall** (4.2);
- running through a row costs more than walking through it for every row but the crash, and the
  cyclist's pass stays 16.0 (`tests/test_events_costs.gd`, already there), with no name added to
  the suite's list of exceptions (4.2);
- every scaled row's telegraph covers its walk out of its field (`EventDef.validate()`, on load),
  and the events' stream (`Tuning.EVENT_STREAM_RADIUS`, 900 px) stays wider than the widest
  forward reach (the fire truck's, 548 px today and 685 with the radii scaled by 1.25; T3's check holds it);
- a roof part's picture stays inside its lot, and its foot's cells are the ones the layout
  reserved;
- every front's reader gets bays and floors from `FrontGrid`, and none multiplies a tile itself;
- nothing but `CitySizes` reads the numbers of the layout (`tools/check_lattice_readers.py`,
  which cannot see a width written out as a number: those are found by the suites on the fixture);
- on the lower sidewalk of a street running across, her sidewalk is above the thumbs' tips while
  she walks along it: not this plan's check; the entry quiet-beaver writes it, with the bounds of
  3.9 and one number of its own, the thumb's reach over its ring.

## 7. For the player

Both questions are answered.

**Answered: `sidewalk-two-or-three-tiles`.** Two tiles on both kinds of street, with the block 10
tiles long and every parked vehicle in the middle of its sidewalk on a street running up and 27 px from the houses on one running across
(inbox #2369 in spotted-lark), and the widths of the entry curly-marmot. Sections 2, 3.3, 3.4 and 4 carry it.

**Answered: `noise-on-longer-blocks`.** How far noise carries on the longer blocks is the player's
to shape "in the way that suits the game", "not travel as far over the street or only in a certain
direction", with fun first, consistency next and realism last (inbox #2389 in jolly-otter). None of
the three options asked is built as written: a noise stays round and reaches a quarter further, by
the plan of azure-elk, `docs/todo/2026-12-14-azure-elk/plan.md`, a pick told to the player and open
to their overturn (section 4.4).

**Told, not asked.** One list, in the words the player is told it in. Each item is built on the
pick and is theirs to overturn on sight. It begins with what the picture of four blocks shows and
the game does not, since they judged the block by that picture (`8-four-blocks.png` of the first
sheet's folder, put together by hand).

*What your picture of four blocks shows and the game will not:*

1. **The court.** The picture shows a pocket six tiles wide and two deep, open to the street. In
   the game a court stays what it is today: four tiles by four, closed in by one building on all
   four sides, in one color, entered by an archway a tile wide. The whole of that building is one
   floor high, where the picture has a house of two floors beside its court, and its parts north
   and south of the court have a roof one row deep. The second entrance you asked for ("inner
   court yards should have two entrances", PLAYTEST-24 1) comes with the bigger blocks.
2. **The low roofs.** The picture puts a chimney or a skylight on every roof. In the game a roof
   one or two rows deep stays bare, as today: nearly four roofs in ten of the homes and shops, and
   the roof of her own house. The sheet of the roofs' parts shows a low roof both ways, bare and
   with a chimney and a skylight, and you pick.
3. **Shops and homes.** The picture has a bread shop beside an alley and a fruit shop beside a
   court, in blocks with homes. In the game shops stand in blocks of their own, with a small
   square of four tiles by four at one corner and no alley; alleys and courts are in blocks of
   homes. That is as today.
4. **Parked vehicles.** The picture has six on four blocks. The game has about one on every two
   blocks.
5. **Street trees.** The picture has three on four blocks. The game has about one on every four
   blocks, as rare as today.
6. **The ice cream truck.** Somebody stands at its window in the picture. In the game nobody
   does.

*What the game has as the picture shows it:* her house (three floors, five windows wide, the door
in the middle, a front yard on each side of it, a garden behind a low iron fence), the alley between two houses, the water
tower on a house of two floors, every parked vehicle in the middle of its sidewalk, and two houses
in six with one floor.

*What follows from blocks of 10 tiles and from the middle:*

7. **Every parked vehicle stands in the middle of its sidewalk on a street running up**, measured by the ground it stands on and not by its picture, and on a street running across 27 px are free behind it, hidden by its body, and the rest in front. Each one blocks its sidewalk: 12 to 17 px are left on each side on a street running up, and on one running across 27 hidden behind and 10 to 15 in front; she needs 28. Its noise comes from where it stands. From golden-pelican's step I, which brings the vehicles to real size, a parked vehicle stands in the middle of its sidewalk on both kinds of street: the player's later "center" (inbox #2497 in plush-beaver) replaces the place further south on a street running across, the filer's reading (golden-pelican's plan, section 2).
8. **The repair van's open hole**, with its frame and cones, stands behind the van and not beside
   it, in front of its nose where it faces down the screen, and she cannot walk over it. The repair
   van is never placed on a tile beside a junction, since van and hole together would shut the corner and with it
   the sidewalk of the crossing street.
9. **The truck that backs into a building** is not moved by the middle rule. It stands
   across the sidewalk, its back in the wall, as the player says (inbox #2395 in jolly-otter).
10. **An alley that runs across a block lies in the block's middle**, always; today it lies
    nearer one street or the other, by the roll.
11. **About three houses in ten have one floor** (29% of the lots; a fifth at blocks of 12):
    those on both sides of an alley that runs across, the building round a court, and those beside
    the shops' small square.
12. **The water tower**, one section shorter as you asked (113 px tall), fits only on houses of
    two floors that fill their block's depth: half of the roofs that carry anything, where blocks of 12 give it nine in ten. A house of three floors on a block of 10 has no roof deep enough.
13. **The city is 194 by 182 tiles**, 1.36 times as wide and 1.25 times as high as today's. The walks, the day's clock, the two meters' rates, the crowd and the lights move with it, each measured when its step is built.
14. **Your thumbs on the lower sidewalk.** With the controls where they are and the camera as it
    is, your thumbs cover about 8 of her sidewalk's 64 px when she walks along its middle and up
    to about 26 when she walks by the curb. It is the strip against the houses, in the two outer
    stretches of the screen, never near her, and it is so today; the bigger city does not change
    it. Moving the controls 80 px lower on the screen of 720, which is the open offer of the
    entry bouncy-penguin (the controls lower on the screen), ends it wherever she walks on her
    sidewalk. The new camera is judged after that. On a street running across the outer 24 px of the far sidewalk are off the top of the screen from her sidewalk's middle (3.9). Moving the camera toward the middle of the
    street, which you asked for, puts her sidewalk under your thumbs on the lower sidewalk and is
    done there only as far as the lower controls leave room.

*What stands from the first pictures:*

15. A building casts the one tile of shadow you asked for; the towers cast their own outlines
    (shadows by height are shown on the sheet of the roofs' parts).
16. A door's opening is 54 px tall with its leaf at 48; a walker of the crowd reads smaller at it
    than the parents, as beside them today.
17. A street tree is a young tree of about 5 m, the larger of the two modelled (the smaller, 4.2 m,
    is the other choice; 3.7).
18. The two pieces beside her door are front yards, which reads "no building shall be only
    one tile high" as kept, since a yard is no building.

**And the one question only they could answer**, `noise-on-longer-blocks`, above, with their answer; the plan of azure-elk tells what follows from it.

**A courtyard's second entrance** (PLAYTEST-24 1) is the entry minty-bunny's. It is built
(`Tuning.COURTYARD_ARCHWAYS`, 1; a run is played on two with `--archways 2`), and that entry's own step switches it on.

## 8. The probes of this plan

| Probe | What it measured | Output |
|---|---|---|
| `probes-joint/j1_numbers.py` | the factors; the calm zone's and the day's relations at each set of rates; the lengths written in tiles; the curb-or-middle rule for every footprint, curb line and threshold; the tower against the roofs; a tree's crown; the shadow's lengths | `j1_numbers.out.txt` |
| `probes-joint/j2_city_at_12.gd` | at a block of 12 and of 8, over 40 seeds: cities made, lots by depth and width, beats of 8 and 12, shade under three rules, street trees | `j2_block12_rows2.out.txt` (main's generator), `j2_block12_rows4.out.txt` (with the row rule), `j2_block8.out.txt` (main as it is) |
| `probes-joint/j2_rows_rule.patch` | the row rule of 3.3 as a patch to the generator | read by the two beside it |
| the generator's, the home block's and the blocks' suites on that tree | which sentences of today's tests the row rule and the block change | `probes-joint/j3_suites_rows4.out.txt` |
| `probes-joint/j4_walked_days.sh` | days 6, 9 and 12 on two seeds walked by the real game, mark to task to calm to home, at a block of 8 and of 12 | `j4_block8.out.txt`, `j4_block12.out.txt` |
| `probes-opus-r2/r2_noise.py` | what a field costs when its radii are kept, stretched, or scaled with its peak, at a fall of 6.0, 5.1 and 4.5; which rows change side of the wall line; which rows that make noise reach the far sidewalk | `r2_noise.out.txt` |
| `probes-fable-r3/r3_checks.py` | the fall alone against the wall line; every emitting row's loud reach against the far lane and the way across, kept and scaled; the peaks between the falls; the telegraph each scaled row owes | `r3_checks.out.txt` |
| `probes-opus-r4/r4_checks.py` | running against walking through every row, and the cyclist's pinned pass, at a fall of 6.0 and 5.1; the telegraph each scaled row owes with a moving field's stretch and the double of a deadly core; each one's forward reach | `r4_checks.out.txt` |
| `probes-amendment/t1_city_at_10.gd` | at a block of 10, over 40 seeds: cities made and how far the search goes, lots under four rows by the block's purpose, her block's lots, courts and plazas by size, where an alley across is cut, her door to the nearest calm ground, beats of 8, 10 and 12, shade at one tile, street trees, lots by depth and width | `t0_block10_plan_rule_as_signed.out.txt` (the row rule as signed), `t1_block10_court_from_the_lot.out.txt` (a court two rows deep), `t1_block10_start_values.out.txt` (the same with the apartment court at 12 and the park at 36 tiles) |
| `probes-amendment/t1_rows_rule_at_10.patch` | the cut with a court two rows deep, which is not this plan's court (3.3), as a patch to the generator; kept as the record of what was tried | read by the two runs beside it |
| the generator's, the home block's and the blocks' suites on that tree | which sentences of today's tests the block of 10 and that cut change | `t4_suites_block10.out.txt` |
| `probes-amendment/t2_numbers_at_10.py` | the factors; the calm zone's and the day's relations at each set of rates; the lights; the lengths written in tiles; the crowd's box and the cars a lane holds; every footprint in the middle of a sidewalk of 64 px; the tower against the roofs of a block of 10 and of 12; the screen, the rings and the two sidewalks | `t2_numbers_at_10.out.txt` |
| `probes-amendment/t3_noise_at_10.py` | the plan's three noise probes in one, at any radius factor, peak factor, fall and period | `t3_noise_at_10.out.txt` (6/5, 0.87, 5.4, 528 px), `t3_noise_at_12_check.out.txt` (the plan's own values, which give its printed figures) |
| `probes-amendment/t5_court_shapes.gd` | `t1_city_at_10.gd` with what a court inside a block is to the game: the calm areas a city has, how many the escape's planner counts, the parks each of its two ways out passes, and how far from a chalk mark in a court's archway the robber can stand | `t5_court_4x4_rows3.out.txt` (the court of this plan), `t5_court_4x2_rows4.out.txt` and `t5_court_6x2_rows4.out.txt` (courts two rows deep), `t5_today_block8.out.txt` (main's generator at a block of 8) |
| `probes-amendment/t5_court_shapes.patch` | the row rule with the court's rows from its block and the least rows asked of the lot, as a patch to the generator | read by the runs beside it |
| `probes-amendment/t6_court_and_thumbs.py` | arithmetic: a court by its shape; the lower sidewalk against the rings and the thumbs; the repair van's site at a junction's corner; the start values of section 4 worked out a second time | `t6_court_and_thumbs.out.txt` |
| `t2_numbers_at_10.py` over the lots of the city with square courts | the tower against its roofs | `t2_numbers_with_square_courts.out.txt` |
| the three suites with the square court | which sentences of today's tests change | `t7_suites_court_4x4.out.txt` |

Where a section of this plan now gives a number for a block of 10, the
probes of `probes-amendment/` are its source; the other folders' outputs for a block of 12 stand
as the record of what was measured there.

Each folder's `README.md` says how its probes were run. `j1_numbers.out.txt` section 2 still
prints the first draft's figures for noise (a pass taken as the cost through the middle, and rows
counted whether or not they make noise); the measurements 4.4 keeps rest on the three later probes and not on it.
`r3_checks.out.txt` section 4 leaves out the stretch and the double that `r4_checks.py` adds.

## 9. Not measured

- **Streets of seven tiles**: every Godot probe ran on main's streets of six, at a block of 10 as
  at 12; the lattice of seven and six is a fixture (`tests/lattices.gd`). On it the apartment mass
  is 27 tiles wide and 26 deep where the probes had 26 by 26.
- **The plaza at 6** was not run at a block of 10.
- **A roof of one row at K, and a court between two houses of three rows**: nothing has looked at
  either. M3's sheet is where the roof is seen.
- **Noise**: section 4.4's figures are arithmetic on the cost table over a standing disc, a
  pulsing row at its mean. No pass was walked, no day was placed, and no thought of the hints was
  read with the new shape. T3 measures them.
- **The bar over a played day** at the scaled fall and crowd: T2 and T3.
- **What a day places** on the new lattice, and the traffic: at G and H, as signed.
- **Nothing of the kit is rendered.** The sizes of the door, the tower and the tree are measured
  as boxes against the people's pictures; the first sheet is where they are seen.
- **The walked days** are five finished days on two seeds at a block of 8 and of 12, not the nine days on three of the probe they copy; none is walked at a block of 10. They ran on main's generator at a block of 12 without the row rule and with no
  rate moved, and under `--invincible`, which freezes the bar. They say how long a day's walks
  are, not whether she wins it.
- **The middle rule in the game**: the free room of 3.4 is arithmetic on the signed footprints.
  The riot van's and the moving van's are measured at their installs, as signed. The repair van's
  site is taken as 32 px along its sidewalk; I measures it at its install, and what every parked
  vehicle leaves of a junction's corner. How many repair vans stand with their back to a junction
  was not counted: 26 in 84 days stand beside one.
- **The camera's numbers** of 3.9 are arithmetic on the controls' and the camera's settings; no
  frame was taken. A thumb's reach of 12 px over its ring is an estimate from a picture, not a
  look on a phone.
- **Shade by height** at a block of 10.

## 10. The first step

**The sheet is made, and the player decided from it**: sidewalks of two tiles, blocks of 10, the
vehicle in the middle (inbox #2369 in spotted-lark), and the tower one section shorter
(inbox #2368 in spotted-lark). What follows is the record of what it was asked to show. The
pictures made for the decision since (both vans in the middle, the shorter tower, the lower
sidewalk with the thumbs drawn in, four blocks of 10) are in the sheet's folder; nothing waits on
them.

**Starts from**: `probes-fable/p4_kit_corner.py` of this plan's evidence (the camera 40 degrees
down, the vehicles' four tones, a front that fills its lot, paving that repeats), copied into the
folder; `places.py` and `screens.py` of `docs/evidence/sizes-at-example-places-2026-12-14/`, which
already stand people and real-size vehicles on streets of any width. **Pictures used as they
are**: the vehicles in `docs/evidence/how-big-the-vehicles-are-2026-12-14/models/1.90/` (no
vehicle is installed at real size); the mother with the stroller, the father, the policeman and
the walkers in `art/illustrated/`; today's fronts from `art/buildings/` through
`tools/svg-preview.sh`.

**The corner**: 768 by 600 px of the game, shown twice as large in hard pixels: one junction box
in the middle across the width, the two blocks north of it with their fronts, the street running
across, the street running up, the edge of the blocks to the south. Picture 3 is 64 px taller, since
its street running across is.

1. **Today's corner**: blocks of 8, streets of 6, today's fronts, the vehicles at real size.
2. **The corner as planned**: streets 192 across and 224 up, blocks of 384.
   - North-east: the middle of her building, four floors of 64 and two rows of roof, her doorstep
     of 2 by 2 tiles and the front yards on both sides of it.
   - North-west: a building of three floors with two shops of 128 and its door, six rows of roof,
     the water tower of 128 px on it with its outline shadow.
   - The building's shadow at one tile. One street tree of 72 px, the tree of the first sheet (3.7 now decides a tree of about 5 m), with the man who shouts beside
     it.
   - The father in her doorway (opening 54 by 32, leaf 48), the policeman and a walker at the other
     door. A delivery van centered on the street across, the mother with the stroller stopped behind
     it, one at the curb on the street up, two cars passing.
3. **The same with sidewalks of 96** (streets 256 across and 288 up), both vans centered and the
   mother walking past the one on the street across.
4. **Three whole screens**, 640 by 360, she on a sidewalk in the middle of a block, at blocks of
   10, 12 and 16, put together from picture 2's parts.

Under each picture one line of plain words saying what it is. The parts are rough: right in size
and color, plain in detail.

**What it decides**: the sidewalk, by the player's answer; by their eye the scale, the block and
the door. **What it shows as planned, with the alternative on a kit sheet**: the tower (on the sheet at 128 px, on M3's sheet at the 113 px it is built at), the shadow by height (M3), the tree of 5 m (M4), her front yards (M1). B to F and L do not wait for it. The flip waits on no answer of the player's; M1 starts from the sheet as it is.

## 11. What this replaces in the signed plan

The signed plan is `docs/todo/2026-12-14-golden-pelican/plan.md`. Whatever of it is not named here
stands: the lattice as one object, odd widths in the generator, the route search's cells as bands,
the lanes and turns, the horn from the nose, the vehicles' footprints, the fairness relations, the
question `backing-truck-across` with its second option corrected (the table's last row). **The
signed plan's own text carries that correction.**

| The signed plan | Here |
|---|---|
| Section 1, "The map is 172 by 160 tiles" | 194 by 182 tiles: 11 blocks of 10 with streets of 7 across the map and of 6 down it. A junction box stays 7 by 6 |
| Section 1, "No noise number moves"; section 2's row "no noise number moves; section 7 lists what the noise pass will touch"; section 7, "Noise: nothing moves." | section 4 here, after the player's later word (inbox #2361 in sunny-dolphin): the bar's fall, the peaks and the telegraphs move in T3, and a noise's reach is measured by the shape of 4.4; no radius changes. The signed section 7's list for the player's noise pass stands |
| Section 1, "The pull requests are B to K" | B to K stand; this plan adds 0, L, T1 to T4, M1 to M4, N, O, P, R1 and R2 (section 5). Saved runs are still dropped once, at G |
| Section 2's row "The sidewalk a van blocks whole: Sidewalk 64 everywhere" | sidewalks of 80 px on a street running up and 72 on one running across, the player's (inbox #2427 in speckled-marmot; inbox #2434 in bouncy-llama), in the entry curly-marmot's plan |
| Section 2's row "the van should be placed in the middle ... unless curbside van is large enough", built as "At the curb where that shuts the sidewalk, else centered" | in the middle of the sidewalk on a street running up, and 27 px behind it on one running across (3.4); the player's later words replace the exception (inbox #2369 in spotted-lark; inbox #2428 in bouncy-llama) |
| Section 2's row "Placement and blocked paths stay", "every row is offered and chooses the tiles it does today", and section 11's told item on a parked vehicle beside a junction, "so that every placement stays as it is" | stand for every row but the repair van, which with its site is offered no tile beside a junction at either end of a block (3.4), and a vehicle over 136 px long, which is not offered the first tile after a junction on a street running across (the entry curly-marmot's plan, section 5) |
| Section 3.1, "a block of 8 tiles" and "the period per axis (15 tiles across the map, 14 down it)" | 10 from G on; 17 and 16 |
| Section 3.3, "The lights' cycle is built along the main road (a block and a street running across, 448 px) and does not move" | the stretch is 560 px, so the cycle follows to 21.3 s from 17.1; G measures it at a wave of two blocks and of three (4.2) |
| Section 3.5, "4.7 for a block and its street on a street running across (6.8 today), 6.3 on one running up" | a period is longer, so a lane holds 5.9 and 7.9 real-size cars of 3.5 m (the entry curly-marmot's plan); "the car count is not changed" stands, and H measures |
| Section 4.2, "The field keeps its shape (a point) and its radii" | the shape (a point), the place and the radii stand; how a reach is measured along a block is 4.4's |
| Section 4.2, "carries its field 16 px with it, and 9 px on one running up (its middle 25.1 from the curb, 16 today)" | the field goes with the vehicle across its sidewalk, wherever its stance puts it (3.4) |
| Section 4.2, "A parked vehicle on the tile beside a junction stands where it is placed ... every row is offered and chooses the tiles it does today" | stands for every row but the repair van, which with its site is offered no tile beside a junction at either end of a block (3.4), and a vehicle over 136 px long on a street running across |
| Section 1, "at the curb where that leaves under 28 to the house, otherwise in the middle of the sidewalk" | in the middle of the sidewalk on a street running up and 27 px behind it on one running across, by the footprint (3.4) |
| Section 9, Events, "no field moves" | stands for B to K; T3 changes how a field's reach is measured along a block and the peaks and warnings that go with it (4.4) |
| Section 5.1, rule 1, "if that leaves under 28 to the house, otherwise in the middle" | a vehicle parked on a sidewalk stands as 3.4 says: the middle of its footprint on the sidewalk's middle line on a street running up, 27 px free behind it on one running across. Rules 2 and 3 stand |
| Section 5.2, the columns "After" of the rows "Delivery van and truck", "Ice cream truck", "Riot van" and "Moving van" | the stance of 3.4 and its table, and by their measure for the two measured at their install |
| Section 5.2, the row "Repair van with its hole", and the paragraph under the table, "beside the van on a street running across and behind it on one running up ... the van stands at the curb" | the van at its stance on both kinds of street, 14.9 each side on a street running up and 27 behind and 12.7 in front on one running across, its work site behind it on both, and in front of its nose where it faces down the screen, as wide as the van; the site is a solid piece of the body, and the row is offered no tile where the two shut a junction's corner (3.4) |
| Section 5.2, the rows "Riot van" and "Moving van" on a street running across, "by its measure (5.3)" | the stance of 3.4 |
| Section 5.3, "A footprint up to 36 deep as seen on a street running across ... is centered there; a wider one stands at the curb" | every footprint takes the stance of 3.4; the installs measure the two footprints and the suite prints what each leaves |
| Section 5.4, the suite | two checks added: "where it stands" (3.4), the stance of every vehicle, the same for a picture of any size; and "a corner stays open" (section 6) |
| Section 8, row B | stands |
| Section 8, row G | stands, and carries the block of 10, the calm multiplier and the beats; the least rows of 4 are a step of their own after it (section 5) |
| Section 8, row I, "the curb-or-middle rule" | the stance of 3.4, which is in the game (`tools/decisions.sh merry-sparrow`); "#2316 needs its render with the hole behind" is done, and that render serves both kinds of street |
| Section 9, "No building one tile high" | no lot under four rows deep from the step that sets the least rows on, three beside a court inside a block (3.3, section 6) |
| Section 13, "Whether a seed's lots are the same after the flip" | they are not, since the blocks change; until the flip they are, and the fingerprints of `tests/probes/no_one_tile_buildings.gd` hold it |
| Section 10, "Nothing." | one rule, measured to the thumbs, and three facts (3.9, section 5) |
| Section 11, the told list, "a van that stands in the middle of its sidewalk makes its noise from there (I)" | stands, and holds for every parked vehicle on both kinds of street, from where its stance puts it (S) |
| Section 11, `backing-truck-across`, option 2, "It stands on half the streets it does today" | as signed that was wrong, and the signed plan is corrected: the truck stands only on streets running up the screen, since its row asks for a wall to its east or west (`RowGround._wants_this_side()`, for `AGAINST_THE_BUILDING`). Option 2 keeps none of its places. The same holds wherever that plan gives the truck a street running across, which it never stands on: 4.2 (the field's exception, the nearest approach of 38.7), 5.2 (its row), section 11 (71 px shown, 7 inside the front) and the told list (7 px before she touches its side). Its figures on a street running up stand: 110 px long, 47 inside the front, its core reaching 16 px past its side |

## 12. Still disagreed

Nothing. The points open after round 2 were settled in rounds 3 and 4 (`discussion/r3-fable.md`,
`discussion/r4-opus.md`):

- how far noise carries: the player leaves its shape to what suits the game, and the plan of azure-elk holds the answer (4.4, section 7);
- the bar's fall moves only with the noise, with every row's role held (4.2, section 6);
- the door's leaf has its head at 48 px (3.6);
- the sidewalk question, answered by the player, and the flip waiting on no answer (section 7);
- the first sheet is four pictures, and the steps are cut one mechanism each with their files
  (sections 5 and 10);
- the order inside the vehicles' line after the flip: the crowd's cars at real size first, the
  noise last (section 5).

Nothing is left disagreed for a block of 10 either. Its round settled:

- the court inside a block: it stays 4 by 4, and the houses north and south of it are three rows
  deep (3.3). A court two rows deep is under the 16 tiles the escape's planner counts as a place to
  rest;
- the repair van's site: a solid piece of its body, and no van on the tile where the two shut a
  junction's corner (3.4);
- the rule for the lower sidewalk: measured to the thumbs, with the lower controls before the new
  camera is judged (3.9);
- the start values of section 4, each worked out by both sides (4.2);
- one told list, which begins with what the picture of four blocks shows that the game does not
  (section 7).

## 13. What pull request N meets in the fronts

Found while the grid was made one object (the record sandy-penguin-curly-otter); none of it is
decided here:

- a window's picture is one tile in its cell, and on a bay of two tiles the cell is two: the
  picture is N's;
- her building's wall is four rows of tiles (`HOME_BUILDING_WALL_ROWS`), which is two floors of two
  tiles, so the neighbor's boarded window on "the third floor of four" needs a rule of its own;
- the strip of a front a crane reaches over changes nothing at N: it is its tower's picture over the
  building lots, which are tiles (`RoadClosure.CRANE_REACH_TILES`, 7), so it counts no bay and no
  floor, and its width is the kit's number with the tower's;
- the fire in the new openings is made (`KitFire`, `art/illustrated/front-fire/`), and `BuildingFire` lays today's
  loops by a tile and by a door's 36 px until N hands it the new ones ("How a front burns", below);
- a house one bay wide whose bay a fire escape stands in has no door: today a house one tile wide,
  with bays of two tiles one of two or three;
- the scaffolding's picture is made to the new floors' height by the kit; the scaffolding and the
  collapsed frontage count no bay;
- how many floors a fire escape asks for (`FIRE_ESCAPE_MIN_FLOORS`) and the lines its balconies
  stand on are counted in floors, which are then twice as high.

### How a front is laid

The rules of the house, which N builds, over what `CityKit` answers for each part. They are how the fronts the
player said yes to were put together; `docs/evidence/azure-lynx-all-the-fronts-2026-12-19/README.md` ("Laying one") has
the reasons for the fire escape's, and `assembled.gd` in
`docs/evidence/sandy-penguin-the-fronts-as-pictures-2026-12-22/` lays six fronts by them.

- **The order**: the bricks; the stone at the foot; a band at each floor's line; the rain pipes; the edge, a dark line
  of one pixel down each side of the house, its own on each of two houses that stand side by side; the windows of the
  top floor that are whole; the ledge, which throws its shade on them; then everything else, since a burnt window's soot
  runs out on the ledge and a door, a shop and a portico stand out farther than it
  (`CityKit.Part.goes_over_the_ledge()`).
- **All of it is cut at the house's two ends** (`Part.piece_on_a_house()`): the shade at a shop's foot runs 8 px past
  its bays, over the wall beside it, and must not show past the house. The half bay of blank wall comes of the same
  rule.
- **A rain pipe** stands at one side of a house or at both, 4 px inside its end (`Part.at_the_end()`). In a bay with a
  shop its ground floor's length is left out, so that it ends on the shop's roof.
- **Cooling machines** are dealt by `CoolingMachines` with the house's own rolls, since the deal reads what else stands
  in a bay. A house has one roll for its cage (`cage()`). A quarter of its columns of windows are cooled (`COLUMNS`), and
  a cooled column has one roll for its kind (`kind()`), in its windows or through the wall under them, and a machine on
  three quarters of its floors (`FLOORS`). A machine in a window is that window's look (`DARK_COOLER`, `LIT_COOLER`),
  behind the house's cage on the ground floor and bare above (`CityKit.window()`). A machine through the wall is
  `CityKit.wall_machine()`, laid with the whole windows, its ground point that of the window over it: on upper floors
  alone, with its grille (`within_reach`) on the first floor over the ground one. No window with a machine stands on a
  floor with a landing behind a fire escape, and no machine goes through the wall in an escape's two bays. **None goes
  through the wall under a tall window** (`leaves_the_wall_under_it()`), whose balcony and sill come down to where it would stand: `wall_machine()` is
  handed the window over it and answers null there, and the column has nothing on that floor. A house that burns or is
  burnt asks for the `burnt` machine.
- **A burnt house** takes the burnt stone, pipes and openings throughout, and on its top floor the windows whose soot
  ends on the ledge: on a house of one floor those behind bars. Its bands and its ledge take turns by the bay, the
  band of each floor one bay on from the last. A public building's portico burns with it; the one of today stays whole.
  One of one floor has a portico too, with no wall over it for soot: it is asked for under the ledge
  (`CityKit.portico(true, true)`).
- **A house of one floor has no door and no shop**, as today (`Building._entrance_door_bay()`), so a burnt door and a
  burnt shop always have a floor of wall for their soot. If that changes, the two need a picture with short soot.
- **A portico** rises 17 px over its floor and its soot 36, so on the floor above no window stands in its two bays and
  no fire escape hangs there.
- **A public building's carved stone** is one of three sets, a roll of the building's own, and stands only where its
  portico does. The relief (`CityKit.over_the_portico()`) lies in the portico's two bays on the first floor over it,
  before the ledge. A: the ox skull, and on the lines at the two sides of the portico's bays a pier on every floor over
  the ground floor (`pier()`, the lowest on its bracket) and a head (`on_the_ledge()`), the one with the visor to the
  west. B: the eagle, `Strip.NOTCHED` in place of `Strip.LEDGE`, and a crouched eagle on those two lines and on every
  second line on from them, asked for with its place and the building's width (`gargoyle()`), by which it looks outward,
  away from the building's middle. The portico takes the middle two bays (of an odd number the middle one and the one
  west of it), so an eagle never stands on the very middle. C: the wreaths, and a lion on every line between two bays.
  What stands at the ledge is laid after it and only on a line with a bay of the house on both sides and the ledge on
  both; over a relief that is on the top floor nothing hangs. **The notches of B go round the whole roof**: where the
  roof has its west, east and north edge overlays today (`Building`'s `ROOF_EDGE_BIT_*`), and by the same flags, it lays
  `CityKit.round_the_roof()` in their place, before the front. **They end where the roof of any other building ends**:
  16 px over a sidewalk behind it (`Tuning.ROOF_REACH_PX`, the player's choice, by which a dog there stays
  recognizable), and at the lot's end over an alley, a courtyard, a square, a park or another roof. The teeth at the
  back stand 8 px over the roof's last row, so the roof itself, its fill and all, ends 8 px earlier
  (`CityKit.NOTCHES_OVER_THE_ROOF`): 8 px over a sidewalk, 8 px inside its lot elsewhere. Between two teeth one sees
  what is behind the house, and whoever walks there is covered no farther than behind any roof. The back is laid a tile
  at a time with its ground point on that last row, its first and last tile the two corners; a side a tile at a time
  from the wall's head up to 24 px under that row, where the corner's picture ends, half a tile last where half a tile
  is left. Where the columns of a roof end at different rows, each run of them has its own back and corners. A lower or
  a covering roof ends the edge where it ends the overlays. What stands on the roof keeps 12 px off the west side, 20
  off the east and 24 off the roof's last row, where the stone and its shade lie. The recipe is
  `docs/evidence/sandy-penguin-carved-stone-on-public-buildings-2026-12-22/`.
- **A fire escape** hangs over two bays, on every floor from the first over the ground floor. It is laid from the lowest
  landing up, each flight after the landing it goes down to and the ladder to the roof last. Behind its landings stand
  only the windows `CityKit.stands_behind_an_escape()` allows. It does not hang in a house's first bay beside a rain
  pipe at the west end, since its drawn up ladder needs that room; over a door, a shop or a barred window it does.
- **With the power out** no part of a front shows a light, on the last night and through the escape: "yes all lights
  should go out. that actually applies also to the escape sequence" (PLAYTEST-119). The windows are the dark ones, as
  today, and every door, hers and every shop are asked for `dark` (`CityKit.door()`, `shop()`, `her_door()`); what has
  no light answers with its own picture. `Building.switch_power()` is where a house hears of it.

### How a front burns

What N builds over `KitFire`, as `house.py` in `docs/evidence/crisp-toad-the-fire-in-the-new-fronts-2026-12-22/` lays it:

- **Every loop is laid with its point on the ground point of the part it burns in**, over the whole part; nothing of the
  part is taken away first. The exceptions are a window boarded up and the neighbor's sealed one, whose boards are wider than
  the burnt frame, and one with a cooling machine in its cage, whose foot hangs lower than it (35 to 52 px stay in sight, of the
  other barred windows 15 at most): a house that burns lays its burnt window under the fire there, or has none.
- **The order**: the smoke along the wall's head, the hole in the roof, the door, the shops and a portico's porch, then the
  windows from the top floor down and each floor from its east end, and last the fire escape again.
- **A ground floor's window** burns with `KitFire.Opening.BARRED`: the player had the bars put between the fire in the room
  and the flame that comes out (inbox #2613 in merry-alpaca).
- **Open: the barred windows' loops still have the bars that bellied out** (`window_barred_*` and `window_open_barred_*`
  of `art/illustrated/front-fire/`). The windows' own bars stand flat (inbox #2702 in spry-marten), so these loops are made
  again from the flat model with `tools/render-models.sh front-fire`, which runs the fire's simulation, before a house
  burns behind them. Until then `tools/render-models.sh --check front-fire` names them as differing from what the scripts
  make.
- **Which flame**: the rule `BuildingFire._kind_of()` has, by the bay and the floor, with the ground floor's windows now
  among them. The last window of each floor before the wall ends or a lower roof begins has `KitFire.Flame.SMALL`, and on the top
  floor so have the one or two under the hole in the roof (`KitFire.beside_the_hole()`), on a house of one floor too.
- **The hole in the roof** lies `KitFire.HOLE_OVER_THE_HEAD` over the wall's head, and where equipment stands it moves
  aside. **Its foot is about 9 px wider on each side than the old picture's**: it reaches 32 px west and 31 east of the
  hole's middle, for 23 and 22 (measured on both fires' pictures, alpha over 40 of 255 in the lowest 16 rows). So N keeps
  the roof's equipment clear of that reach: `BuildingFire`'s `_HOLE_WEST` (24) and `_HOLE_EAST` (22), which say how far
  the foot reaches, become 33 and 31, and `_ROOF_EAST` (26), the room the wall's smoke leaves free east of the hole, is
  less than the new foot and grows with it.
- **The water of the firefighters** (the entry crisp-toad) reaches a window's opening, `CityKit.Part.openings()`.

### The stone of a public building

Each of these is one variant among others and never the rule for all; a public building may keep the portico and brick from
the ground (inbox #2631 in grassy-walrus). `docs/evidence/pebbly-sparrow-stone-fronts-2026-12-22/sheet.py` lays four fronts
by these rules.

- **Smooth stone** (`CityKit.smooth_stone()`) goes on the bricks of the ground floor. That is the rule: the stone is there
  for who walks by, who looks at the lowest floor, and more of it would cost too much for what it shows (inbox #2650). **Two floors
  of it are the rare one**, only on a building of three floors, about one in five of the buildings with stone (the builder's
  pick, open to the player). With it go the round foot in the place of the plinth, and at its uppermost floor the cornice or the
  balustrade in the place of the band. Between two floors of stone runs no band.
- **Corner stones** stand on the stone's floors at both ends, after the wall and before the windows, and where they stand no
  rain pipe does. The round foot is laid after them: it stands farther out and runs on under them to the building's edge. In the bay beside them stands only what `stands_beside_corner_stones()` allows: a plain window, no surround.
- **An entrance** (`CityKit.entrance()`) takes the portico's place and its two bays, on a building of two floors or more. The
  window over it is laid at `Part.window_place()`, with the other windows of its floor, and the entrance after the ledge. The
  one under a face has a heavy surround round that window, laid between the two.
- **A surround** is laid right after its window, before the ledge on a whole building and after it on a burnt one, round
  a window `stands_in_a_surround()` allows. The one with a garland is for a floor with smooth stone over it.
- **A relief in a bay** stands in a window's place. The horns of plenty do so only on a floor over another, in a bay with a
  window under them.
- **A small relief** (`CityKit.small_relief()`), the same two at the size they have on a real house, is laid after the windows
  beside it. The winged figure stands on the line between two windows, at their height, where a sheet would fit
  (`a_sheet_fits_between()`) and no sheet hangs then, on brick or smooth stone; not on a line with a pier. The horns of plenty
  stand over a window (`Part.horns_place()`), under the window of the next floor: on smooth stone that runs on there, or on
  brick, on the band. The window under them has no surround. None stand over the stone's uppermost floor, whose cornice or
  balustrade fills that place, so **with stone on the ground floor alone they stand on the brick, over a window of the first
  floor over it**, and such a building of two floors has none. With brick from the ground two floors are enough.
- **Under a tall window** stand no small horns and runs no balustrade, on brick or on stone, as no machine goes through the wall
  there (`CityKit.leaves_the_wall_under_it()`): its balcony and sill come down to 4 px over its floor's line. So a building with tall
  windows on the floor right over its stone has the cornice, and its small horns, if any, under a floor of plain windows.
- **No horns of plenty, small or big, stand over a building's way in**, neither a portico nor one of the three entrances
  (the player's correction of the pictures).
- **How often**, the builder's pick, open to the player: a small one and a big one never stand on one building, both small
  ones may, one of each. Of ten public buildings about three have the small figure, three the small horns, where a window has
  room over it, and one a big relief.
- **No cooling machine goes through the wall** (`wall_machine()`) on the floor right over the stone's uppermost one, where the
  cornice or the balustrade runs, over the small horns, or over an entrance; and none stands in a window with a surround
  (`stands_in_a_surround()`).
- **The carved sets** go with a portico. A building with one of the three entrances has none, whose relief would lie on the
  window over the door.
- **Posters** hang on smooth stone as on brick, by the same rule (`a_sheet_fits_between()`): on the line between two plain
  windows, and between an entrance and a plain window. Beside a surround or a relief there is no room for one. The resistance's signs painted on a wall lie on smooth stone as on brick.
- **How deep each part is**, px out of the wall. On the sidewalk stand an entrance's step (`entrance_vase`,
  `entrance_framed` and `entrance_face`, 4.4 each, the framed one's pilasters with it) and the round foot (`base`, 4.7), about
  as far as the portico's lowest step today (4.6). Over the ground, taking none of it: the vase and the hood of the framed
  entrance 7.2, the pediment round the vase 6.6, the face over the third entrance 12.5 and its balcony 13.2, 91 px (3.6 m)
  up. Every other part stands at most 7 out. Her ground and how close she sneaks along a front are N's to hold against these.
- **When such a building burns**, the burnt parts lie under the fire and the rules above hold, with other loops where there is
  heavy stone. A window with a surround, and the window over any of the three entrances, burns with
  `KitFire.Opening.IN_STONE`, on the ground floor `BARRED_IN_STONE`: the fire, its light and nothing of a frame, so that the
  gable, the garland and the vase under it stay whole. In the entrance's doorway burns its hall (`KitFire.entrance()`), at
  the door's place in the order, one leaf of the door gone and no boards: the burnt entrance has fresh boards across it, which
  belong to the days after, and the loop covers them.
