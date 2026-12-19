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
- **Blocks of 10 tiles, 11 by 11 of them, on the signed streets** (seven tiles on a street running
  up, six across, a sidewalk of 64 px everywhere), by the player's decision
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
- **A parked vehicle stands with the middle of its footprint on the middle of its sidewalk**, on
  both kinds of street, and shuts it from there (3.4).
- **Every time and length the city's size sets moves with it** (section 4): the day's clock by
  what the walked days measure, the sleep meter's rate with it, the calm rate by the zone, the
  routes and the bar's fall by the period, the beats by the block, the crowd by the street it
  stands on. **A noise that carries across the street carries further by the same factor; one that
  stops short of the far sidewalk keeps doing so** (4.4; the player's answer gives a noise a shape
  of its own in place of this split).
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
| A front | a floor 64 px (two rows), a bay 64 px (two columns), a shop two bays. `FrontGrid` (this design's name) is the one object that owns a front's arithmetic, and a table the kit's script writes (`CityKit`, this design's name) names each part's picture, size, foot, height and shadow outline |
| The door | an opening 54 by 32 px, set by the parents and the policeman on foot, who stand 43 to 44 and 39 to 41 px over their ground point (`c_heights_over_ground.py`, `p8_people_and_doors.out.txt`) |
| The lattice | tile 32 px; the signed streets; block 10; 11 by 11 blocks; walking speed 92 px/s |
| Heights | rolled in floors from today's table (`City._HEIGHT_TILES`: homes, shops and courts two or three, industry one or two, civic three or four, the big building five or six), with two rows of roof left (one on the pieces of three rows beside a court, 3.3); the cap `City.MAX_HEIGHT_FRACTION` (0.55 of a lot's depth) goes |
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
- **Why the generator and not the constant alone**: with `CityGenerator.MIN_BUILDING_ROWS` (2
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
    north and south of it**: `(BLOCK_SIZE - COURTYARD_SIZE_TILES) / 2`, at most
    `MIN_BUILDING_ROWS`. That is two on today's block, three on a block of 10 and four on one of
    12. So the flip still changes one number, and at today's the court is where it is now. On a
    block of 10 its two cuts fall on the block's third and seventh rows, the only cuts on an odd
    row; a piece of three rows is one whole floor and one row of roof, so no floor is cut through.
    The apartment complex's court keeps four rows, on even rows;
  - **the least rows are the lot's own**, asked by every reader in the generator: the cut, the
    join of shallow pieces (`_without_one_row_pieces()`, `_join_one_row_piece()`) and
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
- **The rule is written over one number, the least rows of a piece** (`MIN_BUILDING_ROWS`): a cut
  falls on a multiple of half of it, at least that many rows from a lot's north and south edges,
  and beside a court inside a block the least is what the block leaves, never more than that
  number. At 2 that is today's rule, so the pull request that writes it (B2) changes no city. The
  flip changes the one number.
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
  (59), which reads the constant and is told the lot's own least. B2 and G rewrite those sentences
  as relations.
- **The two pieces beside her doorstep** are 4 by 2 tiles on a block of 10 and cannot hold a floor
  and a roof. They stay what they are in rows, one of wall and one above it, and are drawn as what
  that is at K: a walled front yard, a wall 32 px high with a yard behind it (the name **front
  yard** is this plan's; a part of the kit), two bays wide each. They are solid, as today, so
  nothing about where she walks at her door changes. Her building behind them is 10 by 8: three
  floors and two rows of roof. Her front is five bays wide and her door is its middle bay, so
  every bay is whole.
  The generator names the two pieces a lot of their own kind: a piece beside the doorstep
  that cannot hold a floor and a roof is a front yard, so on today's lattice, where it can, it
  stays the building it is. **This reads the player's "no building shall be only one tile high"
  (inbox #1957 in minty-gecko: one wall and one roof at the least) as kept, since a walled yard
  is no building; it is a reading, told with the first sheet, which shows her doorstep.** From G
  to N they are drawn as today's two side pieces are.
- **Widths**: 28 of the 6,226 lots are one column wide, and the pieces west and east of a court
  are one to five columns, since the court's column is rolled as today (134 pieces beside 67 courts:
  16 of one column, 39 of two, 24 of three, 39 of four, 16 of five). Every odd width takes one half
  bay of blank wall, a kit part; no lot is refused for its width. A block's whole side is five bays: two shops of two bays and a door, where a
  block of 12 holds three shops.
- **A floor's count never eats the roof**: floors are capped at (depth - 2) / 2 and are at least
  one, so a lot of three or four rows has one floor and one of six has two.

### 3.4 A parked vehicle stands in the middle of its sidewalk

**The rule: a vehicle parked on a sidewalk stands along its street with the middle of its
footprint on the middle line of its sidewalk, on both kinds of street.**

- **The footprint** is the rectangle the vehicles' table gives (`VehicleFootprint.of(look)`, the
  signed plan's 4.1: the tire box and whatever rests on the ground).
- **The sidewalk's middle line** is the line between its two tiles, 32 px from the line where the
  road ends and 32 from the line where the lots begin, as `StreetLattice` hands the band out. It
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

**Every footprint in the middle of 64 px** (`t2_numbers_at_10.py` section 6, the footprints of the
signed plan's 4.1; she needs 28):

| Vehicle | Across its sidewalk, as seen | Free on each side, street across | Free on each side, street up |
|---|---|---|---|
| a car, taxi, police car | 30.1 and 46.7 px | 16.9 | 8.6 |
| delivery van, delivery truck, repair van | 32.3 and 50.2 | 15.9 | 6.9 |
| ice cream truck, unmarked van, army truck | 31.8 and 49.4 | 16.1 | 7.3 |
| moving van (measured at its install) | about 32.5 and 50.5 | about 15.8 | about 6.8 |
| fire truck | 34.2 and 53.2 | 14.9 | 5.4 |
| riot van (measured at its install) | about 38 | about 13 | by its measure |
| a hard seal's wreck, which lies across a street running across and along one running up | 56.9 and 46.7 | 3.6 | 8.6 |

- **Each shuts its sidewalk.** From the middle, a footprint leaves 28 px on a side only if it is
  8 px or less across the sidewalk. The widest gap in the table is 16.9 px, 11.1 under what she
  needs; the narrowest is 3.6.
- **Nothing turns on a line's place.** Both gaps are the same by construction, and the outcome
  does not depend on where a curb is drawn.
- **A street running up is where it changes.** The signed stance there was the curb, with 10.8 to
  17.3 px left toward the house; now 5.4 to 8.6 px are left on each side. On a street running
  across the vehicles were centered already, the repair van aside (below).
- **Its field goes with it.** The field's point is the vehicle's own middle (the signed plan's
  4.2), so it stands 16 px further from the road than today's, on both kinds of street, where the
  signed plan has 16 on a street running across and 9 on one running up.
- **Its role does not change.** Every row of the signed plan's 5.2 that is a wall by where it
  stands today is one after: the widest free strip is under 28 on both sides (`EventScheduler`'s
  reading of the band, which makes a row a wall when the widest gap is under
  `RouteSidewalkRule.HER_LANE_CLEARANCE`, 28 px).

**What stands round a vehicle, placed for one at the curb.**

- **The rows pinned to the curb.** Four vehicle rows are pinned there on main
  (`EventDef.Pavement.AT_THE_KERB`): the delivery van, the repair van, the ice cream truck and the
  moving van. I takes the pin off them. A seal's pair of delivery vans stands as the delivery van
  does, as signed; `SealPlanner.sealed_draft()`, which pins a seal's unpinned bodies to the curb
  so that they are not centered, is read again in I so that it puts no vehicle back there. The
  food cart and the skip are not vehicles; they keep the curb, and the food cart keeps the lane it
  leaves on purpose.
- **The repair van's hole, its frame and its cones** are 20 px across. Beside a van in the middle
  there are 15.9 px on a street running across and 6.9 on one running up, so the site does not stand beside the van: **it stands behind the van along the sidewalk, on both kinds of
  street, its own middle on the sidewalk's middle line**, wholly inside the sidewalk
  (inbox #2348 in woolly-elk: "just place it further in"). One stance serves both streets, and
  the model's render with the hole behind (#2316) is the one both use.
  - **The site is a piece of the row's body** (`BodySpec.declared_pieces()`, the pieces a row's
    body is declared in), a rectangle behind the van's, so the dawn and she both meet it. The
    signed footprint is the van alone, since beside the van she could not get to the site; behind
    it she can, and would walk over the open hole up to the van's doors. Today's disc of 48 px
    covers both.
  - **A repair van is offered no tile where van and site leave under 28 px of a junction's
    corner.** Van and site together are about 121 px along the sidewalk. On the tile beside a
    junction the van alone reaches 28.6 px into the corner of 64 on a street running across and
    leaves 35.4, which she passes; with its site on that side it reaches 60.7 and leaves 3.3, so
    the sidewalk of the crossing street is shut as well, which neither today's disc nor the signed
    stance does (`t6_court_and_thumbs.out.txt` section 3, with a site of 32 px; on a street
    running up 19.3 px are left where the van alone leaves 51.3). That is against "blocked paths
    will still be blocked the same way" (inbox #2336 in amber-lemur). The van cannot be turned to
    put its back away from the junction: a parked vehicle is headed the way the lane beside it
    drives (`PlanBuilder.parked_heading()`; inbox #2332 in pebbly-otter). So the one tile is
    withheld: the tile beside a junction at the van's back, at most 26 repair vans in the 84 days
    measured for the signed plan (`corner_shift.out.txt`; how many of the 26 have their back to
    the junction was not counted). Every other row keeps its tiles, as signed.
  - I measures the site at its install and what each vehicle leaves of a corner, the moving van's
    with its ramp first.
- **The ice cream truck's window.** Its model has a sales window on both sides and nobody is
  drawn at it; no line of customers exists in the game. Nothing stands beside it, so nothing
  moves. If a line of customers is ever drawn, it stands at the truck's end along the sidewalk,
  since 16.1 px beside it hold nobody.
- **The doors men get in and out of.** Between a vehicle in the middle and the wall or the curb
  there are 5 to 17 px, and a walker's body is 18 across. Nobody is stood there: a man a parked
  vehicle lets out appears at its end, on the sidewalk's middle line, or from behind it, as the
  entry olive-raven (the man comes out from behind the vehicle on the far side) designs it. On a
  street running up the signed stance left 11 to 17 px on the house side, no room for him either.
- **The raid's vans** stand on the far sidewalk of her street, a street running across, three
  tiles to each side of her door (`ResistanceHappenings.RAID_VAN_OFFSET_TILES`), each in the
  middle of that sidewalk with about 13 px on each side. At a block of 10 her door is the block's
  fifth and sixth columns, so the vans' middles are 80 and 272 px along a block of 320, and a van
  87 to 95 px long ends inside the block's corner, by 4 px or less. At today's block of 8 the east
  one would reach about 30 px into the junction's corner at real size. I reads it again against
  the riot van's measured footprint.
- **The truck backing into a building** is not parked along its street: it stands across the
  sidewalk, nose at the road's line and 47 px inside the building's front, and leaves nothing on
  either side. A footprint 110.6 px long has no middle on a sidewalk of 64 that keeps it off the
  road: centered, 23 px of it would stand in the near lane. The rule does not move it. Its stance
  is settled: across the sidewalk (inbox #2395 in jolly-otter), as option 1 of the signed plan's
  `backing-truck-across`.
- **The dawn's readers and the suite** read the footprint where it stands, as signed; nothing
  about them changes but the place.
- **The clips are taken again** with the vans in the middle on both kinds of street.

**The check that holds it** is in the signed suite `tests/test_sidewalk_is_shut.gd` (the signed
plan's 5.4), on a street of each direction of the fixture:

- **in the middle**: for every vehicle the rules stand on a sidewalk along its street, the middle
  of its footprint's rectangle across the sidewalk is the sidewalk's middle line, the two gaps are
  equal, and each is under 28 px. It is asked of the one function that says where a body stands
  across a sidewalk (the signed plan's 5.1, which `BodyStance`, the role and `validate()` all
  call); that function is handed the footprint and the band and no picture;
- **the picture does not move it**: the same answer comes back for a picture of any size and
  offset, and an installed vehicle's picture is drawn with the footprint's middle, as its install
  writes it into the vehicles' table, on the body's middle;
- **a corner stays open**: no parked vehicle, its work site counted in, leaves under 28 px of a
  junction's corner of 64 (the repair van's withheld tile, above);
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

**Decided: a street tree is a newly planted tree at K, 3.75 m: 72 px tall, its trunk clear to
46 px, its crown 44 px wide and 26 high. Where trees are planted, and how rare they are, does not
change.**

- **The player's words are about what a tree hides and how many there are**: "trees read like
  obstacles (they add noise) so it makes detecting actual obstacles harder [...] trees must be
  quite rare to be able to still place vans restaurants etc. also, trees make it harder to spot
  events like yeller, dog walker, etc." (the record M115, and `src/city/street_trees.gd`).
- **Rarity follows the periods, not the pixels**: six runs of three to five blocks, a pit every
  two periods, planted 55% of the time; 28 street trees a city at a block of 10 (24 to 32, `t5_court_4x4_rows3.out.txt`) where there are 27 today (23 to 33, `j2_block8.out.txt`).
- **The crown is sized by what it must not hide** (`j1_numbers.py` section 7): 26 px high, so it
  never covers a whole person (a walker is 34, a parent 44); 44 px wide, so it never covers half
  a car (88.5); an area of about 900 px2, where today's two pictures cover 783 and 570.
- **A taller tree moves its cover, it does not remove it.** Today's crown is drawn 10 to 39 px
  above its foot and covers a figure at the trunk (24 of a walker's 34 rows) and none at the
  wall. A crown that begins at 46 px clears every head at the trunk and covers a figure standing
  at the wall behind a tree on the north curb (24 rows). A young tree of 5 m (96 px, with a crown
  3 m across, 75 by 50 px, about 2,950 px2) covers that figure whole and the far lane's whole
  width.
- **A crown cannot be kept off the road**: it is drawn north of its foot, over the road from the
  south curb or over the front from the north one. Today's crowns lie over 23 to 30 px of the near
  lane; the new one lies over 26 px, most of it the far lane. Planting on north curbs only would
  put every crown on a front's ground floor and on the people at it, the ones the player named.
- The first sheet shows one beside the man who shouts on his beat (the row `homeless_yeller`).
  The tree of 5 m is shown beside it on the furniture's kit sheet (M4), where the parks' trees are
  judged too.

### 3.8 Events against fronts

**Decided: what is drawn on a front's grid moves with the fronts; what stands on the sidewalk is
the entry velvet-magpie's (the comparison of each thing's outline against its body) and comes
after the vehicles.**

- **On or against a front, each asking `FrontGrid` from the pull request L on** (or the value a
  building answers about its front, `BuildingFacade`, which names its windows by column and row,
  its entrance, its shops and what stands out from the wall): the fire of the burning building
  (`BuildingFire`), the posters (`PosterWalls`), the doors a figure goes in at
  (`EventInstance.go_in_at()`), the window the neighbor is at, the collapsed frontage, the fire
  escapes and porticos, the scaffolding, whose picture stands against a front's floors, and the
  crane's tower over a block (`RoadClosure.CRANE_REACH_TILES`, the width of its picture, which
  comes from the kit's table). L is not ready while one of them reads a tile where it means a bay
  or a floor, and N changes only the grid's numbers.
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
place before the new camera is judged. With sidewalks of two tiles a street running across stays
today's 192 px, so the flip changes nothing under the thumbs on such a street.**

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
street's lower edge (a sidewalk of 64, her body 28). Px of her sidewalk's 64 that are lost, in the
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

- **A street running up is 224 px after the flip.** From the middle of her sidewalk the far
  sidewalk lies 128 to 192 px to the side: its outer 16.5 px, the lane against the houses, fall in
  a ring's columns below the rings' top, and up to 42 px of it in a thumb's; on today's 192 none
  of it is in a ring's columns. Her own sidewalk is never under a thumb there. A move of 16.5 px
  toward the street's middle clears the rings' columns.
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
| A period along a street running across | 448 px, 4.87 s walked | 544 px, 5.91 s | 1.21 |
| A period along a street running up | 448 px, 4.87 s | 512 px, 5.57 s | 1.14 |
| The mean period | 448 px | 528 px | 1.18 |
| A calm zone of two by two blocks, corner to corner | 10.82 s | 13.04 s | 1.21 |
| Her door to the nearest calm area, median (`p6`, `t5`) | 45 tiles, 15.7 s | 50 tiles, 17.4 s | 1.11 |
| A street's width | 192 px | 192 across, 224 up | 1.00, 1.17 |
| Street inside the crowd's box of 1,600 px (`p10`) | 11,429 px | 9,706 px | 0.85 |

**A length along the city takes the period's factor, rounded to 6/5; a number pitched against a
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
| The day's clock (`Tuning.DAY_LENGTH_SECONDS` 210, `CURFEW_DAY_LENGTH_SECONDS` 180) | measured; the period's 1.18 at most | set in T1 so that the walked days take the share of the clock they take today, on the sum over days 6 to 14 and three seeds, leaving out a day that does not finish on both lattices | no day is walked at a block of 10; the five walked days of `j4` are 1.06 times as long in sum at a block of 12. By arithmetic on the medians a day walked well (out, calm, back) is 41.9 s today, 45.3 s at a block of 10 with nothing moved (1.08) and 47.8 s with the calm rate moved (1.14) |
| The sleep meter's rate on a street (`Tuning.SLEEPINESS_GAIN_WALKING` 0.42 a second) | the clock's, inverted | 0.42 x 210 / the new clock (0.368 at 240, 0.356 at 248) | a whole day of street alone reaches 88% of the meter, as its comment and `tests/test_meters.gd` hold it; at a clock of 240 with this kept it reaches 101% |
| The calm zone's multiplier (`Tuning.SLEEPINESS_CALM_ZONE_MULTIPLIER` 21) | to the zone | the calm rate 7.14 a second: 17 at a street rate of 0.42, 20 at 0.356 | a zone fills in 14.0 s against 13.0 s to cross it: 1.07 laps (1.05 today); a block 1.42 (1.44); a strip 1.05 (1.05). Unmoved: 0.87 laps, one walk across fills the meter and three checks of `tests/test_generator.gd` fail (`t7`). At 18 a strip is filled by one walk. The calm rate goes from 8.82 to 7.14 a second, the zone's 1.21 and a little more |
| The bar's fall while walking (`Tuning.EXCITEMENT_DECAY_WALKING` 6.0 a second) | to the period | 5.4, **in T3 with the reaches of 4.4 and never alone** | a period of quiet street gives back 18.4 points (18.5 today); unmoved, 21.8. The bar's net fall on a quiet street is 3.2 a second where it is 3.8: a full bar empties in 31 s where it takes 26. **Alone, the fall makes the protest a wall**: the protest's cost through its middle goes from 46.4 to 49.9 against the line at 48; a pass by the man who shouts costs 19% more and one by the street musician 21%. With 4.4's scaled rows the protest is 47.2 and no row changes its role. A row that is kept costs 0.6 points more for each second inside it: the dog walker 42.7 to 44.1. At 5.1 a period gives back 16.6, less than today |
| The crowd's people (`Tuning.CROWD_PEDESTRIANS_PER_ACT` 200, 150, 42, 70) | 0.85 | 170, 128, 36, 60 | the same people on each px of street: the box round her holds 0.85 of the street. Unmoved, the sidewalks are 1.18 times as full and the quiet street's floor rises |
| The crowd's cars (`Tuning.CROWD_CARS_PER_ACT` 34, 26, 8, 16) | measured | at G and at H | the signed plan measures the traffic at G and at H, where a car becomes its real length; this plan adds no factor |
| The beat of the man who shouts and of the chatting mother (8 tiles each way, on their catalogue rows) | 5/4 | 10 tiles | from a sidewalk tile a beat of 8 passes a junction or a side route 100% of the time on a block of 8 and 84% on 10; a beat of 10 passes one 100% again (`t5`, 163,280 beats). One way takes 10.7 s where it takes 8.5 |
| The routes of what walks or drives a round: the dog walker 30 tiles, the police patrol 40, the unmarked van 50, the army column 50, a route with no length written 24 (`RouteSpec.DEFAULT_TILES`) | 6/5 | 36, 48, 60, 60, 28 | each covers the periods it covers today: 2.18, 2.91, 3.64, 3.64, 1.70 (today 2.14, 2.86, 3.57, 3.57, 1.71; kept, they cover 1.82, 2.42, 3.03, 3.03, 1.45) |
| The patrol car's reach from her door on the night of the raid (`ResistanceHappenings.RAID_PATROL_REACH_TILES` 7) | by formula | to the middle of the junction at either end of her block, asked of the lattice: 9 tiles west and 8 east of the door's tile, which is the block's sixth | as today |
| How far a crossing is looked for by the hints (`NearestCrossing.SEARCH_TILES` 10) | 6/5 | 12 | a crossing is at most half a period off: 7 tiles today, 8.5 |
| The least walk from her door to a park (`CityGenerator.MIN_HOME_TO_PARK_TILES` 30) | 6/5 | 36 | 2.18 periods of walking (2.14 today); 12.5 s where it is 10.4. Measured: all 40 seeds make a city with it (`t5_court_4x4_rows3.out.txt`) |
| The plaza in a shops' block (`CityGenerator.SQUARE_SIZE_TILES` 4) | kept | 4 | half a block of 10 is five rows, no even cut. At 4 the block keeps a row of buildings six rows deep along its whole side, two floors, and a piece of four rows beside the plaza; at 6 the row along the whole side is four rows deep and one floor. Measured at 4 (320 plazas, `t5`) |
| The apartment court (`CityGenerator.APARTMENT_COURT_TILES` 10) | to the mass | 12 | crossed in 5.9 s against 7.0 s to fill, where its comment holds 4.9 against 5.7; six and eight rows of building north and south of it. Measured (39 courts of 12 by 12, `t5`). Kept at 10 it is crossed in 4.9 s against 7.0 |
| The lights' cycle (by `Tuning.signal_cycle_seconds()`) | follows | 19.5 s from 17.1 | her longest wait to cross the main road 12.5 s from 10.1: 2.2 periods of walking from 2.1. At a wave of two blocks the cycle is 13.0 s and the main road's green 31% of it, from 47%. Measured at both at the flip |
| A noise that carries across the street (14 catalogue rows) | 6/5 on the radii, about 0.87 on the peak, 6/5 on the telegraph where it is a walk out of the field | 4.4 | 4.4; the shape of a noise's reach is designed first (azure-elk) |
| What reads the lattice by formula: where a task is put from its mark (`MarkReach`), a leg of a walk-on (`WayOn`), the draw band (`UnitDraw.draw_ahead()`), the trees' pits, a walker's look ahead, the outside's depth, a closure's rectangle | follows | | nothing is written; each asks `StreetLattice` |
| How wide a street the hints ask about (`OpenStreet`), how many tiles make a junction's box on the route's line (`RouteLine`) | follows | 6 or 7; the box's own count | nothing is written; both ask `StreetLattice` |
| The lesson's dog walker, sent seven tiles short of the street's end (`LESSON_WALKER_SEND_TILES`) | re-measured | | its record's own measurement, taken on the new street at the flip; the tutorial's other updates come after this entry (inbox #2356 in woolly-elk) |

**What the bar's fall is held against.** The fall is not a free number: four lines in the code and
two in its tests read it, and a value of T3 is checked against each (`r3_checks.out.txt`,
`r4_checks.out.txt`).

- **The wall line** (`EventScheduler.WALL_WORTH_OF_COST`, 48 points): a row whose cost through its
  middle (`EventDef.walk_through_cost()`: its mean emission on that line less the fall, over the
  time the crossing takes) is 48 or more is a wall, and `EventScheduler.role_for()` takes a wall
  off every route. The protest is where a resistance task sends her, and its row's comment says "a
  protest off the corridor is a task she cannot reach".
- **The far lane** (`StreetLattice.far_lane_px()`, 32 px): a standing row whose loud reach
  (`EventDef.line_reach()`, the distance at which its peak emission crosses the fall) is 32 px or
  more leaves no line along a sidewalk and is a wall. The food cart's is 29.9 px today and 30.9 at a fall of 5.4; it crosses 32 at a fall of 4.7.
- **The way across** (`EventDef.is_heard_at_the_far_column()`, 112 px, from a sidewalk's curb to the
  middle of the column against the buildings across the street): `EventDef.validate()` refuses on
  load a row slower than she walks that comes down her sidewalk with a loud reach of 112 or more.
  The dog walker's is 97.5 px today and 98.2 at 5.4.
- **The hints** (`SeenThings`): a thing is one whose noise reaches her where its peak emission at
  the far lane of her own sidewalk is over the fall, so a row whose peak is under the fall is
  never one. The poster crews' peak is 5.0, so a fall under 5.0 makes them loud, and by the far
  lane a wall (a loud reach of 48 px at a fall of 4.75). No peak lies between the two falls, 6.0 and 5.4.

- **Running past** (`tests/test_events_costs.gd`): running through a row costs more than walking
  through it, for every row but the crash of two cars. A row crosses where its mean emission on the
  line passes 29.6 a second at a fall of 6.0, and 28.3 at 5.4. The loose dog's is 28.8, and its
  row's comment says so: 39 "is the loudest this field gets before that flips". **T3 takes its peak from 39 to 38**, the most at which its mean stays under the line (38.3).
- **The cyclist's pass** (the same suite): pinned at 16.0 points, within 0.1. At 5.4 it is 17.2. **T3 takes his peak from 18 to about 17.2**, which gives 16.0 again.

So 5.4 has 0.4 points of room over the poster crews and 1.1 px under the food cart's lane. **A
measured value of 5.0 or less re-sets those two rows in the same pull request or is not taken.**

### 4.3 What is kept, and what ties it

| Number | Tied to |
|---|---|
| Walking 92 and running 168 px/s; the walkers' 46 to 74 | a person's pace; the walk cycles are drawn for it |
| Her body (radius 14, the 28 she needs); a walker's field (22 and 30 px), the yield distance (96), the sidestep (four tiles before a body) | a person's body, and two sidewalk lanes 48 px apart crossed at a walker's steering speed |
| A car's speeds (130 to 185), headway, gap, sights of 200 px; its field (38 and 104); the horn's radii | a vehicle; H works its body numbers out again from the footprint, as signed |
| The horn's time (1.6 s; 2.2 s on a road of 96) | a road's width over her walking speed, by formula, as signed in F |
| The side green (5 s) and the amber (2 s) | a person crossing a road of two cars' footprints; F holds their relations on both widths |
| A pursuit's 30 s and its speeds; the two seconds of `AHEAD_LEAD_DISTANCE` (184 px); the telegraph of every row 4.4 keeps | a person's time to react, and a pursuer between her walk and her run |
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

**The player's word answers whether noise scales: it does** (inbox #2361 in sunny-dolphin).
**Decided: a noise that already carries across the street carries 6/5 as far, at a pass's cost
kept; a noise that stops short of the far sidewalk keeps stopping short. That narrows their word
for 28 of the 42 rows that make noise: the 20 that stop short, and 8 that carry across and are
kept for a reason of their own (the "Kept" bullet below). It was asked
(`noise-on-longer-blocks`, section 7), and the player's answer replaces the split: a noise's reach is
shaped to suit the game and need not be a circle (inbox #2389 in jolly-otter). The shape is designed in the
entry azure-elk before the pull request that changes noise (T3) is built; the measurements below stay good.**

- **Why the two halves pull apart.** The blocks grow by a quarter and the street she crosses does not:
  its width is the vehicles' ("the road needs only be so large to fit the footprint of the cars
  next to each other + plus the yellow line", inbox #2336 in amber-lemur). From the middle of her
  sidewalk the middle of the far one is 128 px on a street across, as today. And the far sidewalk
  is the way round a thing: "all obstacles should be routable around by eg crossing to the other
  side of the street" (PLAYTEST-69). A reach that stops short of the far sidewalk is therefore
  tied to a vehicle's size, the one reason this section allows for keeping a number. A noise that
  already carries across has no such tie.
- **The game holds the same line on load.** The way-across bound of 4.2 (112 px) is what a slow
  walker on her sidewalk must stay under, "so that the far column is out of its reach from every
  line of hers" (its comment in `event_def.gd`). The dog walker at 6/5 has a loud reach of 117 px and is refused.
- **Of the catalogue's 63 rows 42 make noise.** 22 of them reach the middle of the far sidewalk
  today and 20 stop short; at 6/5, 8 of those 20 would reach it (the cat's dash, the
  schoolchildren, the street chase, the two poster crews, the guard at a door and two who give
  chase).
- **Scaled**, the 14 rows that sound at a place or along a street and reach the far sidewalk's
  middle today: the man who shouts, the street musician, the leaf blower, the ice cream truck,
  the loudspeaker, the curfew's announcement, the protest, the police patrol, the army column,
  the unmarked van, the night raid, the fire truck, the firefight, the truck backing in. Outer radius, a leaf blower's core reach and inner radius x6/5; the inner radius is kept where the core ends the day (the firefight, the truck backing in), as signed, since that is a body's.
- **The peak comes down so that a pass costs what it costs today**: about x0.87, set row by row
  from "The pass" at 20 px in `docs/COSTS.md` (0.85 to 0.90 over the 14). **The protest is set
  first**: at 0.88, where its pass costs today's, its cost through its middle is 48.2 and over the
  wall line; at 0.87 it is 47.2, 0.8 under the line where it is 1.6 under today, and its pass
  costs 15.2 where it costs 15.7. No row changes its role (section 6).
- **The telegraph follows where it is a walk out of the field**:
  `Tuning.required_telegraph_time()` is that distance over her walk, and `EventDef.validate()`
  refuses a row that warns for less. It also stretches the distance for a row that moves and
  doubles it where the core ends the day (`r4_checks.out.txt` section 3). At 6/5 eleven of the 14 owe more than they warn for (what each warns for today in brackets): the street musician 1.89 s (1.7), the leaf blower 1.89 (1.8), the ice cream truck 2.50 (2.2), the curfew's announcement 2.15 (2.0), the police patrol 2.16 (1.97), the unmarked van 4.41 (4.4), the night raid 3.39 (3.0), the protest 3.00 (2.6), the army column 5.15 (4.43), the truck backing in 3.57 (3.0) and the firefight 7.93 (6.5). The man who shouts owes 2.29 and warns for 2.6, and the loudspeaker 2.15 and 3.0: theirs stand. The fire truck is warned of before it exists and owes a flat second, which
  stands.
- **Kept**: a noise that stops short of the far sidewalk (the dog walker 105 px, the
  schoolchildren 120, the poster crew 110, the cyclist 90 and the rest), because crossing the
  street is the way round it; what is sent at her or chases her (the loose dog, the pigeons, the
  chases, the robber), tied to the screen and a person's reaction; day 14's explosion, a scene of
  its own; every row that makes no noise. Two of the kept, the loose dog and the cyclist, keep
  their reach and lose a little of their peak, for the two lines of 4.2.
- **Measured effect** (arithmetic on a standing disc, a pulsing row at its mean; the cost table is
  the measurement): the man who shouts covers 95% of a period (94% today, 80% with his radius
  kept), the street musician 86% (85%, 72%). A pass at 20 px costs 14.2 points past the man who
  shouts (14.5 today) and 11.8 past the musician (12.1). With the radii kept and the fall alone
  moved they cost 17.2 and 14.6.
- **What it costs: the far sidewalk gets dearer.** Past the man who shouts it costs 4.8 points
  where it costs 1.2 (3.4 with his radius kept, since the slower fall is most of it); past the
  musician 2.0 where the bar falls by 1.5 today. The curfew's announcement, a wall that does not
  pulse, rises most: 47 where it is 33. T3 prints this column for every scaled row beside today's.
- **Placement** is measured with it (`tests/probes/placement_rows.gd`, main and branch): a wider
  field is refused more ground by a route's junctions, a calm area's inside and a region's doors
  (`MastSites` reads the loudspeaker's own reach, and all six masts must still find a place). A beat of 10 tiles (320 px one way) is longer than the scaled loud reach of the man who shouts (218 px), as today's 256 is than his 183; whether his places still pass the rule that a beat
  leaves her an opening (`PacingOpeningRule`) is part of that measurement.
- **A street running up**: the two silent vans and the playground stop short of its far sidewalk
  (160 px) and cost nothing either way; the loose dog is sent at her. The truck backing in stands
  on no other kind of street: its field's place is 176 px from the far sidewalk's middle on the wide
  road, its reach 175 today and 210 scaled, so scaled it still carries across. Nothing is lost
  there.
- **A parked vehicle's field** keeps its point, the vehicle's own middle, which 3.4 moves 16 px
  toward the house on both kinds of street; its radii are this section's.
- **Weighed and not offered**: a field stretched along its street, longer along the block and no
  wider across it, would keep both of the player's words for every row. A field has no street at
  a junction, on a square or in a park, where the protest, the street musician and the
  loudspeakers stand, and a field's shape is the player's own design (an ellipse by a thing's
  speed).
- **The noise pass after the sizes stays the player's** ("we can figure that out once we decide
  on the right sizes", inbox #2336 in amber-lemur): inbox #2361 says noise scales, not that their
  pass is done. The signed plan's list for it stands (its section 7).

### 4.5 Where each is measured

- **B2** (the generator on a fixture of 10): the cuts with the rows beside a court from its
  block, the plaza at 4, the apartment court at 12, the walk to a park at 36, over the generator's
  seeds; `t5` ran them on main's streets of six.
- **G, the flip**: the calm multiplier and the beats, since its own tests need them; the lights at
  a wave of two and three; what a day places (`tests/probes/placement_cells.gd`,
  `placement_rows.gd`), as signed. G sets the multiplier to 17, the calm rate of 7.14 a second at
  the unmoved street rate.
- **T1**: the clock, the sleep meter's rate on a street, and the calm multiplier re-set for the
  same calm rate. Measured by the walked days (`tests/probes/m184_route_timing.gd`, days 6 to 14,
  three seeds, on main and on the branch).
- **T2**: the crowd's people, by the crowd's floor and its contacts (`tests/crowd_rig.gd`, and
  the four measurements of **balance**, "Crowd density"), after H, so that the cars are their real
  length.
- **T3**: the fall and the reaches, by the cost table (`tools/cost-table.sh`, both passes of
  every scaled row beside today's), the roles (section 6) and what a day places.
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
| **B2** | **every lot holds a floor and a roof**: the cuts of 3.3 over the one number, the rows beside a court from its block, the least rows asked of the lot by the cut, the join and the validation, the front yard's own kind, and the apartment court and the park's distance of 4.2 answered from the lattice the generator is handed. `MIN_BUILDING_ROWS` stays 2 until G: at 2 and a block of 8 every seed's city is what it is today (the fingerprints of `tests/probes/no_one_tile_buildings.gd`); tested at 4 on the fixture of 10 | `src/city/city_generator.gd`, `city_map.gd`, `block_layout.gd`; `tests/test_generator.gd`, `test_home_block.gd`, `test_blocks.gd` | B | nothing |
| **B3** | **how many archways a courtyard has is one number**, 1 until G, so that every seed's city is what it is today (B2's fingerprints), and 2 tested on the fixture of 10: the entry minty-bunny, a courtyard has two entrances, with every reader of a courtyard's one archway. It is the orchestrator's addition to the signed steps | the files minty-bunny's item names | B2 | nothing |
| **L** | **one object owns a front's grid** (`FrontGrid`), one tile a bay and a floor for now. Every reader of 3.8's first list asks it | `src/city/building.gd`, `building_facade.gd`, `city_fronts.gd`, `city.gd`, `poster_walls.gd`, `roof_shadows.gd`; `src/events/simulation/event_instance.gd`, `views/fire_look.gd`, `views/building_fire.gd`, `views/spread_look.gd`, `views/event_pictures.gd`; `src/routes/road_closure.gd` | A | nothing |
| **G** | **the flip**, as signed, and the lattice's numbers change once: the road three tiles on a street up, the block 10, the least rows 4, a courtyard's archways 2; with them the calm multiplier 17 and the beats of 10, which the suites ask for; saves and recipes once | as signed, and `src/autoload/tuning.gd`, `game_save.gd` (format 4), `src/city/city_generator.gd` (the one number), `src/events/data/event_catalogue.gd` (two beats), `src/events/simulation/event_director.gd` (the lesson walker's distance), the recipes by a script, `docs/CITY.md`, `docs/COSTS.md` | F, B2, B3 | wide roads up the screen, longer blocks, a larger map; for this pull request today's fronts on larger lots and small cars on wide roads |
| **H** | the crowd's cars at real size, as signed | as signed | G | as signed |
| **T1** | **the day's clock and the sleep meter** (4.5) | `src/autoload/tuning.gd`, `tests/test_meters.gd` | G | a day as long as its walks ask |
| **T2** | **the crowd's people** on each length of street | `src/autoload/tuning.gd`; measured by `tests/crowd_rig.gd` | G, H | sidewalks as full as today's |
| **I, J, K** | as signed, with the rule of 3.4 in I: every parked vehicle's footprint in the middle of its sidewalk, the four rows' pin to the curb taken off and the seal's pin read again, the repair van's site behind it on both kinds of street as a solid piece of its body, the one tile at a junction withheld from it, the checks "in the middle" and "a corner stays open" in the suite | as signed | as signed | as signed, and no van at a curb |
| **T4** | **a length along the city covers the periods it covers today**: the routes, the patrol car's reach on the night of the raid, the hints' search for a crossing | `src/events/data/event_catalogue.gd`, `parts/route_spec.gd`, `src/resistance/happenings.gd`, `src/player/hints/nearest_crossing.gd` | G | a patrol that covers its blocks |
| **T3** | **noise**: the bar's fall, the reaches, peaks and telegraphs of 4.4, and the two peaks of 4.2 | `src/autoload/tuning.gd`, `src/events/data/event_catalogue.gd`, `docs/COSTS.md` | K, T2, T4, the design of a noise's shape (azure-elk) | noise that fills a block as it does today |
| **M1 to M4** | **the kit, a family each**: M1 the script, the camera, the table (`CityKit`) and the fronts with their doors, shops, states, fire escapes, posters and front yards; M2 the ground; M3 roofs, a roof of one row among them for the houses north and south of a court, towers and their outlines, its sheet showing the tower at 113 px and a roof of two rows both bare and with a chimney and a skylight (3.5); M4 furniture and the one-of-a-kind buildings. Four building pull requests; each family is shown on the one gathering pull request with every part beside today's, where the player decides one by one (**illustrated-png**). **Left of M1**: the table (`CityKit`), the fronts as a family under `art/illustrated/` after the player's yes to their look (the review item azure-lynx), and the half bay of blank wall (3.3); the models, their script and camera and the pictures are in `docs/evidence/azure-lynx-all-the-fronts-2026-12-19/` (the record azure-lynx) | a direct PNG family under `art/illustrated/` and its evidence folder; nothing in `src/` but the generated table | 0; M2 to M4 after M1 | nothing in play |
| **N** | **a bay and a floor are two tiles**: the grid's numbers, heights in floors, M1's parts, her building and its front yards | `FrontGrid`, `src/city/building.gd`, `building_facade.gd`, `city.gd` (`_HEIGHT_TILES`; `MAX_HEIGHT_FRACTION` goes), the fire's views | L, G, M1 and the player's yes to it | doors she fits, shops of two bays |
| **O** | the ground drawn from M2: sidewalk, curb, road, crossings, alleys | `src/city/ground_tiles.gd` and its tiles | G, M2 | the streets' ground at K |
| **P** | roof things from M3, placed by their foot's cells, shadows from the table's outlines; the building's one tile kept | `src/city/building.gd` (`_roof_layout()`), `roof_drawer.gd`, `roof_shadows.gd`; `roof_silhouettes.gd` goes | N, M3 | the towers and their shadows |
| **R1** | trees, lamps, signals, benches and the park's things from M4 | `src/city/tree_pictures.gd`, `street_trees.gd`, `traffic_light_drawer.gd`, `quay_lantern.gd`, `quay_rail.gd`, `scenery_drawer.gd` | M4 | the street's furniture in one style |
| **R2** | the one-of-a-kind buildings from M4 | `src/city/building.gd` | P, M4 | the rest of the city in one style |

- **After the flip two lines run side by side**: the vehicles' line (H, T1, T2, I, J, K, T4, T3)
  and the kit's (M1 to M4, N, O, P, R1, R2). Until 2026-12-18 one runs at a time, the vehicles'
  first (3.1).
- **The vehicles' line goes one pull request at a time, in this order: G, H, T1, T2, I, J, K, T4,
  T3**, since every one of them writes `tuning.gd` or the catalogue.
  - H goes straight after G, so that small cars drive on wide roads for the one pull request the
    signed plan tells the player of, and T2 measures the crowd beside cars of their real length.
  - T1 and T2 are one file each and wait on nobody: the day's clock and the sidewalks' fullness are
    off for three merges after G at most.
  - I, J and K before the noise, since the player's words put the sizes first, and I moves the
    place a parked vehicle's noise comes from, which T3 measures.
  - T3 last, the one step that waits on a design of its own (the shape of a noise, azure-elk), so that nothing stands behind it. Until it, the
    longer blocks give back more calm than today's, which makes a day easier and breaks nothing.
  - T4 waits only on G. It moves up where I, J or K is waiting for a model.
- **No release is cut from G until T3, T4 and K are in**: between them the city is large and its
  day is not yet set.
- **What stays small in between**: the fronts from G to N (floors of 32 px on blocks of 10), and
  the vehicles from G to H. Each pull request says so.
- **The sidewalk things** follow K in velvet-magpie's entry (3.8), and the player's noise pass and
  the camera follow as signed.
- **The camera is asked for one rule, measured to the thumbs** (3.9), and is handed these facts:
  a screen shows 1.18 by 0.70 periods at a block of 10; its lead is the number that
  `Tuning.OUT_OF_SIGHT` and nine readers rest on (`p10`); a street running across stays 192 px and
  one running up becomes 224. The flip does not wait for it.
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
  `tests/probes/no_one_tile_buildings.gd`, B2);
- a calm zone is not filled by one walk across it, and a block and a zone cost about the same a
  walk (`tests/test_generator.gd`, already there);
- a whole day of street alone stays under a full meter (`tests/test_meters.gd`, already there);
- a vehicle parked on a sidewalk has the middle of its footprint on its sidewalk's middle line, on
  both kinds of street, whatever its picture's size, and leaves the same gap, under 28 px, on both
  sides (`tests/test_sidewalk_is_shut.gd`, the check "in the middle" of 3.4);
- no parked vehicle, its work site counted in, leaves under 28 px of a junction's corner of 64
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
  they stand at 44.1 and 54.3, and it stays 48;
- **no row's loud reach crosses the far lane's 32 px or the way across's 112 px between main and
  T3, and no row's peak crosses the fall** (4.2);
- running through a row costs more than walking through it for every row but the crash, and the
  cyclist's pass stays 16.0 (`tests/test_events_costs.gd`, already there), with no name added to
  the suite's list of exceptions (4.2);
- every scaled row's telegraph covers its walk out of its field (`EventDef.validate()`, on load),
  and the events' stream (`Tuning.EVENT_STREAM_RADIUS`, 900 px) stays wider than the widest
  forward reach (the fire truck's, 658 px);
- a roof part's picture stays inside its lot, and its foot's cells are the ones the layout
  reserved;
- every front's reader gets bays and floors from `FrontGrid`, and none multiplies a tile itself;
- nothing but the lattice reads the four numbers of the layout (`tools/check_lattice_readers.py`,
  which cannot see a width written out as a number: those are found by the suites on the fixture);
- on the lower sidewalk of a street running across, her sidewalk is above the thumbs' tips while
  she walks along it: not this plan's check; the entry quiet-beaver writes it, with the bounds of
  3.9 and one number of its own, the thumb's reach over its ring.

## 7. For the player

One question, answered. It was searched in the playtests and the records before it was written (noise, reach, the other side of
the street), and its Context carries the closest of the player's words found.

**Answered: `sidewalk-two-or-three-tiles`.** Two tiles on both kinds of street, with the block 10
tiles long and every parked vehicle in the middle of its sidewalk
(inbox #2369 in spotted-lark). Sections 2, 3.3, 3.4 and 4 carry it.

### noise-on-longer-blocks

- **Question:** does every noise carry further on the longer blocks, or only those that already
  carry across the street? (blocks the step that changes noise; nothing else waits)
- **Context:**
  - **Your words:** "well timings and noise etc need to be scaled, too"
    (inbox #2361 in sunny-dolphin). And earlier: "all obstacles should be routable around by eg
    crossing to the other side of the street" (PLAYTEST-69).
  - **They pull apart** because the blocks grow by a quarter and the street she crosses does not:
    its width comes from the vehicles. A noise that carries a fifth further reaches the other
    sidewalk more often.
  - **Today** 42 things in the game make noise. 22 are heard in the middle of the other sidewalk
    (the man who shouts on his beat, the street musician, the man with the leaf blower, the
    loudspeakers on their masts, the fire truck). 20 are not (the man walking his dog on her
    sidewalk, the schoolchildren who run down it, the crew pasting posters, the cyclist).
  - **Option 1, what carries across the street today carries a fifth further; everything else
    keeps its reach.** That is what stops short of the other sidewalk, and also what runs at her
    or chases her, the pigeons and the last day's explosion. The man who shouts fills as much of a
    block as today, and walking past him costs about what it does today (14.2 points of the bar's
    100, where it is 14.5). The man walking his dog is still passed for free from the other
    sidewalk. Passing the man who shouts from there costs about 5 points where it costs 1. What
    keeps its reach costs a little more to pass, about 1.5 points for the man walking his dog,
    because the bar falls more slowly on the longer blocks.
  - **Option 2, every noise carries a fifth further.** For 8 more things, the schoolchildren and
    the crew pasting posters among them, the other sidewalk is no longer out of earshot. The man
    walking his dog stays just short of it, but the game's own check that the other sidewalk is
    out of a slow walker's reach has to go for him.
  - **Option 3, no noise carries further.** Only the quiet between two noises grows. A block has
    more silent sidewalk than today, and each pass costs about 2 to 5 points more, because the bar
    falls more slowly on the longer blocks: the man who shouts 17.2 where he costs 14.5, a police
    car on patrol 8.1 where it costs 5.7, the unmarked van 8.6 where it costs 5.4. The protest,
    where a resistance task sends her, is made a little quieter so that it stays on her routes.
  - **Changing it later** costs one table of numbers and its measurement; no city and no save
    changes.
  - **My pick:** option 1. It scales noise as you asked wherever crossing the street is not what
    saves her.
  - **You:** the player's answer is inbox #2389 in jolly-otter: the noise is shaped to suit the game, "not
    travel as far over the street or only in a certain direction", with fun first, consistency next
    and realism last.
  - **Me:** none of the three options is built as written; the shape is the entry azure-elk's.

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
in the middle, a walled front yard on each side of it), the alley between two houses, the water
tower on a house of two floors, every parked vehicle in the middle of its sidewalk, and two houses
in six with one floor.

*What follows from blocks of 10 tiles and from the middle:*

7. **Every parked vehicle stands in the middle of its sidewalk**, measured by the ground it
   stands on and not by its picture, on every street, and each one blocks its sidewalk: 13 to
   17 px are left on each side on a street running across and 5 to 9 on one running up, and she
   needs 28. Its noise comes from the middle too.
8. **The repair van's open hole**, with its frame and cones, stands behind the van and not beside
   it, and she cannot walk over it. The repair van is never placed on the first tile after a
   junction with its back to it, since van and hole together would shut the corner and with it
   the sidewalk of the crossing street.
9. **The truck that backs into a building** is not moved by the middle rule. It stands
   across the sidewalk, its nose at the curb, as the player says (inbox #2395 in jolly-otter).
10. **An alley that runs across a block lies in the block's middle**, always; today it lies
    nearer one street or the other, by the roll.
11. **About three houses in ten have one floor** (29% of the lots; a fifth at blocks of 12):
    those on both sides of an alley that runs across, the building round a court, and those beside
    the shops' small square.
12. **The water tower**, one section shorter as you asked (113 px tall), fits only on houses of
    two floors that fill their block's depth: half of the roofs that carry anything, where blocks of 12 give it nine in ten. A house of three floors on a block of 10 has no roof deep enough.
13. **The city is 194 by 182 tiles**, about a fifth wider and a seventh taller than today's. The
    walks, the day's clock, the two meters' rates, the crowd and the lights move with it, each
    measured when its step is built.
14. **Your thumbs on the lower sidewalk.** With the controls where they are and the camera as it
    is, your thumbs cover about 8 of her sidewalk's 64 px when she walks along its middle and up
    to about 26 when she walks by the curb. It is the strip against the houses, in the two outer
    stretches of the screen, never near her, and it is so today; the bigger city does not change
    it. Moving the controls 80 px lower on the screen of 720, which is the open offer of the
    entry bouncy-penguin (the controls lower on the screen), ends it wherever she walks on her
    sidewalk. The new camera is judged after that. Moving the camera toward the middle of the
    street, which you asked for, puts her sidewalk under your thumbs on the lower sidewalk and is
    done there only as far as the lower controls leave room.

*What stands from the first pictures:*

15. A building casts the one tile of shadow you asked for; the towers cast their own outlines
    (shadows by height are shown on the sheet of the roofs' parts).
16. A door's opening is 54 px tall with its leaf at 48; a walker of the crowd reads smaller at it
    than the parents, as beside them today.
17. A street tree is a newly planted one (a tree of 5 m is shown on the sheet of the street's
    furniture).
18. The two pieces beside her door are walled front yards, which reads "no building shall be only
    one tile high" as kept, since a yard is no building.

**And one question only they could answer**, `noise-on-longer-blocks`, above, with their answer.

**A courtyard's second entrance** (PLAYTEST-24 1) is the entry minty-bunny's: the step B3 of
section 5, switched on by G.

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
counted whether or not they make noise); section 4.4 rests on the three later probes and not on it.
`r3_checks.out.txt` section 4 leaves out the stretch and the double that `r4_checks.py` adds.

## 9. Not measured

- **Streets of seven tiles**: every Godot probe ran on main's streets of six, at a block of 10 as
  at 12; the lattice of seven and six is a fixture (`tests/lattices.gd`). On it the apartment mass
  is 27 tiles wide and 26 deep where the probes had 26 by 26.
- **The row rule at 2 on today's block**: that it leaves every city as it is, with the rows
  beside a court from its block, has not been run; the fingerprints are B2's check. The plaza at 6
  was not run at a block of 10.
- **A roof of one row at K, and a court between two houses of three rows**: nothing has looked at
  either. M3's sheet is where the roof is seen.
- **Noise**: section 4.4's figures are arithmetic on the cost table over a standing disc, a
  pulsing row at its mean. No pass was walked, no day was placed, and no thought of the hints was
  read with the scaled rows. T3 measures them.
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
     of 2 by 2 tiles and the walled front yards on both sides of it.
   - North-west: a building of three floors with two shops of 128 and its door, six rows of roof,
     the water tower of 128 px on it with its outline shadow.
   - The building's shadow at one tile. One street tree of 72 px, with the man who shouts beside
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
the door. **What it shows as planned, with the alternative on a kit sheet**: the tower (on the sheet at 128 px, on M3's sheet at the 113 px it is built at), the shadow by height (M3), the tree of 5 m (M4), her front yards (M1). B to F, B2, B3 and L do not wait for it. The flip waits on no answer of the player's; M1 starts from the sheet as it is.

## 11. What this replaces in the signed plan

The signed plan is `docs/todo/2026-12-14-golden-pelican/plan.md`. Whatever of it is not named here
stands: the lattice as one object, odd widths in the generator, the route search's cells as bands,
the lanes and turns, the horn from the nose, the vehicles' footprints, the fairness relations, the
question `backing-truck-across` with its second option corrected (the table's last row). **The
signed plan's own text carries that correction.**

| The signed plan | Here |
|---|---|
| Section 1, "The map is 172 by 160 tiles" | 194 by 182 tiles: 11 blocks of 10 with streets of 7 across the map and of 6 down it. A junction box stays 7 by 6 |
| Section 1, "No noise number moves"; section 2's row "no noise number moves; section 7 lists what the noise pass will touch"; section 7, "Noise: nothing moves." | section 4 here, after the player's later word (inbox #2361 in sunny-dolphin): the bar's fall and 14 rows' reaches move in T3. The signed section 7's list for the player's noise pass stands |
| Section 1, "The pull requests are B to K" | B to K stand; this plan adds 0, B2, B3, L, T1 to T4, M1 to M4, N, O, P, R1 and R2 (section 5). Saved runs are still dropped once, at G |
| Section 2's row "The sidewalk a van blocks whole: Sidewalk 64 everywhere" | stands, and is the player's decision (inbox #2369 in spotted-lark) |
| Section 2's row "the van should be placed in the middle ... unless curbside van is large enough", built as "At the curb where that shuts the sidewalk, else centered" | in the middle, always, by the footprint (3.4); the player's later words replace the exception (inbox #2369 in spotted-lark) |
| Section 2's row "Placement and blocked paths stay", "every row is offered and chooses the tiles it does today", and section 11's told item on a parked vehicle beside a junction, "so that every placement stays as it is" | stand for every row but the repair van, which is not offered the tile beside a junction at its back (3.4) |
| Section 3.1, "`BLOCK_SIZE` 8" and "the period per axis (15 tiles across the map, 14 down it)" | 10 from G on; 17 and 16 |
| Section 3.3, "The lights' cycle is built along the main road (a block and a street running across, 448 px) and does not move" | the stretch is 512 px, so the cycle follows to 19.5 s from 17.1; G measures it at a wave of two blocks and of three (4.2) |
| Section 3.5, "4.7 for a block and its street on a street running across (6.8 today), 6.3 on one running up" | a period is longer, so by the same arithmetic a lane holds 5.3 and 7.2 real-size cars; "the car count is not changed" stands, and H measures |
| Section 4.2, "The field keeps its shape (a point) and its radii" | the shape and the place stand; the radii of the ice cream truck, the truck backing in and the night raid's vans are T3's (4.4) |
| Section 4.2, "carries its field 16 px with it, and 9 px on one running up (its middle 25.1 from the curb, 16 today)" | 16 px on both kinds of street: its middle is 32 px from the road's line (3.4) |
| Section 4.2, "A parked vehicle on the tile beside a junction stands where it is placed ... every row is offered and chooses the tiles it does today" | stands for every row but the repair van, which is not offered the tile beside a junction at its back (3.4) |
| Section 1, "at the curb where that leaves under 28 to the house, otherwise in the middle of the sidewalk" | in the middle of the sidewalk, always, by the footprint (3.4) |
| Section 9, Events, "no field moves" | stands for B to K; T3 moves 14 rows' fields and their warnings (4.4) |
| Section 5.1, rule 1, "if that leaves under 28 to the house, otherwise in the middle" | a vehicle parked on a sidewalk stands with the middle of its footprint on the sidewalk's middle line (3.4). Rules 2 and 3 stand |
| Section 5.2, the column "After, street up" of the rows "Delivery van and truck", "Ice cream truck", "Riot van" and "Moving van" | centered: 6.9 / 6.9, 7.3 / 7.3, and by their measure for the two measured at their install |
| Section 5.2, the row "Repair van with its hole", and the paragraph under the table, "beside the van on a street running across and behind it on one running up ... the van stands at the curb" | the van centered on both, 15.9 / 15.9 and 6.9 / 6.9, its work site behind it on both, centered too; the site is a solid piece of the body, and the row is offered no tile where the two shut a junction's corner (3.4) |
| Section 5.2, the rows "Riot van" and "Moving van" on a street running across, "by its measure (5.3)" | centered (3.4) |
| Section 5.3, "A footprint up to 36 deep as seen on a street running across ... is centered there; a wider one stands at the curb" | every footprint is centered; the installs measure the two footprints and the suite prints what each leaves |
| Section 5.4, the suite | two checks added: "in the middle" (3.4), the footprint's middle on the sidewalk's middle line, equal gaps, the same for a picture of any size; and "a corner stays open" (section 6) |
| Section 8, row B | stands; B2 follows it with the cuts of 3.3 |
| Section 8, row G | stands, and carries the block of 10, the least rows of 4, the calm multiplier and the beats (section 5) |
| Section 8, row I, "the curb-or-middle rule" | the middle rule of 3.4; "#2316 needs its render with the hole behind" stands, and that render serves both kinds of street |
| Section 9, "No building one tile high" | no lot under four rows deep from G on, three beside a court inside a block (3.3, section 6) |
| Section 13, "Whether a seed's lots are the same after the flip" | they are not, since the blocks change; until the flip they are, and B2 holds it |
| Section 10, "Nothing." | one rule, measured to the thumbs, and three facts (3.9, section 5) |
| Section 11, the told list, "a van that stands in the middle of its sidewalk makes its noise from there (I)" | stands, and holds for every parked vehicle on both kinds of street |
| Section 11, `backing-truck-across`, option 2, "It stands on half the streets it does today" | as signed that was wrong, and the signed plan is corrected: the truck stands only on streets running up the screen, since its row asks for a wall to its east or west (`RowGround._wants_this_side()`, for `AGAINST_THE_BUILDING`). Option 2 keeps none of its places. The same holds wherever that plan gives the truck a street running across, which it never stands on: 4.2 (the field's exception, the nearest approach of 38.7), 5.2 (its row), section 11 (71 px shown, 7 inside the front) and the told list (7 px before she touches its side). Its figures on a street running up stand: 110 px long, 47 inside the front, its core reaching 16 px past its side |

## 12. Still disagreed

Nothing. The points open after round 2 were settled in rounds 3 and 4 (`discussion/r3-fable.md`,
`discussion/r4-opus.md`):

- how far noise carries: what carries across the street today carries 6/5 as far, what stops short keeps stopping short, and the player is asked (4.4, section 7);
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
- the fire in a door or a shop stands as high as its own picture (36 px), so N's taller pictures
  bring their own height;
- a house one bay wide whose bay a fire escape stands in has no door: today a house one tile wide,
  with bays of two tiles one of two or three;
- the scaffolding's picture is made to the new floors' height by the kit; the scaffolding and the
  collapsed frontage count no bay;
- how many floors a fire escape asks for (`FIRE_ESCAPE_MIN_FLOORS`) and the lines its balconies
  stand on are counted in floors, which are then twice as high.
