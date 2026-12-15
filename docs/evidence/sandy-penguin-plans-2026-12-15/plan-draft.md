# The city at people's scale: the joint plan

The entry sandy-penguin, "The city drawn and modelled at people's scale". Round 2: one plan out of
`design-fable.md` and `plan-opus.md`, after each side's critique of the other
(`critique-of-opus-by-fable.md`, `critique-of-fable-by-opus.md`). It builds on the signed plan of
round 1 (`plan.md`, the entry golden-pelican, "Real-size vehicles on footprint-sized streets"),
whose pull requests keep their letters A to K here.

Every number below is measured by a probe named beside it, or is a setting of main named with its
value. A name invented in this design is said to be. Probes of this plan are in
`round2/probes-joint/` (section 8); `p1` to `p10` are in `round2/probes-fable/` and the `c_` ones
in `round2/probes-opus/`.

A word used throughout: a **floor** is one level of a building, 64 px of wall, two rows of tiles.
Round 2's documents call it a storey; a new name in the repository is American.

## 1. In short

- **One scale, K = 25 px a metre, and one stated exception, the door.** Every part of the city is
  modelled in Blender at its real size at K and assembled by the game from a kit: a floor of 64 px,
  a bay of 64 px, a shop of two bays. A door's opening is 54 px high and 32 wide, set by the drawn
  parents, with its leaf's head at 40 px, which is where a walker of the crowd reads right (3.6).
- **Blocks of 12 tiles, 11 by 11 of them, on the signed streets** (seven tiles on a street running
  up, six across, a sidewalk of 64 px everywhere). People and vehicles keep their sizes and speeds.
- **A building piece is at least four rows deep**: one floor and two rows of roof. The generator
  cuts on even rows, four or more from a lot's north and south edges, and makes cities that way
  (3.3).
- **The building's shadow stays the player's one tile.** The models give the shadows the player
  named, the water tower's and the other roof things', as outlines (3.2).
- **The water tower is 4.9 m to its top where a real one is 9**, a picture of 128 px on a roof of
  six rows (3.5).
- **Every time and length the city's size sets moves with it** (section 4): the day's clock by
  what the walked days measure, the sleep meter's rate with it, the calm rate by the zone, the
  excitement bar's fall and the routes by the period, the beats by the block, the crowd by the
  street it stands on. A field's radius is kept, and section 4.4 says why and what it costs.
- **The order**: one picture; the signed A to F with the front's grid and the generator's cuts;
  one flip; then the vehicles at real size at once, and the kit beside them (3.1).
- **One question for the player**, the sidewalk of two tiles against the three they sketched,
  answered on the first picture (section 7).

## 2. What both sides hold

Nothing here is disagreed on; each is in both critiques' section D.

| | |
|---|---|
| Scale | K = 25 px a metre across the screen, 19.15 up a wall and 16.07 into the screen, through the vehicles' camera |
| A front | a floor 64 px (two rows), a bay 64 px (two columns), a shop two bays; `FrontGrid` (design-fable.md's name) is the one object that owns a front's arithmetic, and a table the kit's script writes (`CityKit`, plan-opus.md's name) names each part's picture, size, foot, height and shadow outline |
| The door | an opening 54 by 32 px, set by the parents and the policeman, who stand 43 to 44 and 39 to 41 px over their ground point (`c_heights_over_ground.py`) |
| The lattice | tile 32 px; the signed streets; block 12; 11 by 11 blocks; walking speed 92 px/s |
| Heights | rolled in floors from today's table (`City._HEIGHT_TILES`: homes, shops and courts two or three, industry one or two, civic three or four, the big building five or six), with two rows of roof left; the cap `MAX_HEIGHT_FRACTION` (0.55 of a lot's depth) goes |
| The kit | parts modelled once, assembled by the game, one view, the vehicles' camera and shading; direct PNG families on one gathering pull request |
| Shadows' direction | as far west as south on the map, laid by `ShadeArea` and `RoofShadows` |
| The calm rate | measured at the flip, not worked out |
| The first step | one picture, before anything is built |

## 3. The differences, decided

### 3.1 The vehicles at real size against the new fronts

**Decided: the vehicles go straight after the flip, and the kit runs beside them. Neither waits
for the other.** plan-opus.md's order (the kit first, "so the first real-size vehicle in the game
stands at a door she fits") gives way, for four reasons.

1. **The flip widens every street running up to 96 px of road, and the signed plan lets small
   cars drive on it for one pull request only** (plan.md section 8, row G: "for this one pull
   request small cars drive on wide roads"; H follows). The kit is five pull requests whose art
   waits on the player's eye. Behind it, the main road carries toy cars for all of them.
2. **The player has seen real-size vehicles at today's doors and has not seen new fronts with
   today's vehicles.** The pictures of plan Q (a police car at a door, the repair van, the ice
   cream truck) are what their note answers: "right now for example the door is also too small"
   (inbox #2348 in woolly-elk). That in-between is known and named; the other is new.
3. **Their words put the sizes first**: "let's focus on the size first", and "judging the
   abduction or full argument (not only the animations) or anything right now needs the sizes to
   be fixed / correct" (inbox #2336 in amber-lemur). The scenes that wait on a vehicle's size (the
   crash, the men out of vehicles, the abduction) wait on H to K, not on a front.
4. **The two lines touch different files** (the crowd and the events against the city's
   drawing), and the kit's first pull request is art under review, so the vehicles are built
   while it is looked at. Until 2026-12-18 the player limits parallel work
   (inbox #2353 in woolly-elk): one line runs at a time until then, the vehicles first.

What plan-opus.md asked for is kept where it bites: **a scene that is judged at a building's door
is judged after both lines** (the police car at a door, the movers carrying into a house), and the
pull request of each vehicle says what is seen in between. The crash is judged after K alone.

No probe decides an order; the facts behind it are the signed plan's row G and the player's words.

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

So the words answer both, each for its own thing. What the models add is the correct outline: the
kit's script projects each roof part's mesh along the light onto its roof and writes the polygon
into the kit's table, for the size the part is drawn at (the tower's far end falls 61 px west and
61 south at 4.9 m, `j1_numbers.py` section 6).

**Measured, why by height is not built on a guess** (`j2_city_at_12.gd`, 40 cities at a block of
12): one tile shades 16.4% of the sidewalk, 0.1% of the road and 45.9% of the alleys' ground
(today, at a block of 8: 14.7%, 0.1% and 43.8%, so the one tile reads on the new lattice as it
reads now). By
height, at one tile a floor, it shades 31 to 33% of the sidewalk, 2 to 24% of the road, and 74 to
78% of the alleys' ground. The one tile was asked for so that an alley, two tiles wide, "will have
part of those shadows"; by height an alley is mostly dark, and a front of three floors puts a tile
of the road in shade. At the people's and cars' own rule, half the height, it is longer still: a
front of two floors shades its whole sidewalk (`j1_numbers.py` section 8).

Shadows by height are a panel of the first picture, theirs to take on sight.

### 3.3 The rows a building needs

**Decided: four rows, with the generator's cuts made for it. Three is not a size the city makes.**

- **Why four**: a floor is two rows and a roof is at least two, and the player's rule is that
  every building has a wall and a roof, courts included (inbox #1957 in minty-gecko). At three
  rows a piece has one row of roof, the one exception to the height rule of section 2.
- **Why the generator and not the constant alone**: with `MIN_BUILDING_ROWS` 3 and nothing else
  changed a block of 12 makes no city at all (`c_block12_rows3_calm14`: 54 seed searches fail, 50
  of them on lots of 6 by 2). Main's generator at a block of 12 leaves 512 of 6,312 lots two rows
  deep (`j2_block12_rows2.out.txt`): the two pieces beside her doorstep, the wall across a dead
  end, and bands of 12 by 2 beside an alley or a court.
- **The cuts** (`j2_rows_rule.patch`, 57 lines against `src/city/city_generator.gd`):
  - an alley across a block is cut on an even row, four or more from the lot's north and south
    edges;
  - a court keeps four rows of building north and south of it, on even rows;
  - the wall across a dead end is four rows deep on a street running up and stays two columns
    on a street running across (it is then six rows deep);
  - the two pieces beside her doorstep are not buildings (below).
- **Measured with them** (`j2_block12_rows4.out.txt`, 40 seeds): 37 seeds make a city themselves
  and all 40 find one nearby (39 and 40 without the rule; 38 and 40 on main as it is,
  `j2_block8.out.txt`); no lot is under four rows deep; 6,223
  lots, of which 1,198 are four rows deep, 55 five, 659 six. No lot is three rows deep, which is
  why three is not worth a rule: with cuts on even rows the generator does not make one.
- **What the generator's suites say** (`j3_suites_rows4.out.txt`: `test_generator`,
  `test_home_block`, `test_blocks` on that tree): 281 of 145,346 checks fail, in four groups, and
  each is a sentence of a test that states today's shape, not a city that does not work: the
  dead end's wall named two tiles deep (120); the home's notch leaving three buildings and the
  building lots covering every building tile (157, from her doorstep's two pieces, which the
  patch takes out of the building lots and gives no kind of their own); the home block's roof
  furniture (1); and the calm zone's relation (3, section 4). B rewrites those sentences with the
  cuts.
- **The two pieces beside her doorstep** are 5 by 2 tiles on a block of 12 and cannot hold a
  floor and a roof. They stay what they are in rows, one of wall and one above it, and are drawn
  as what that is at K: a walled front yard, a wall 32 px high with a yard behind it (the name
  **front yard** is this plan's; a part of the kit). They are solid, as today, so nothing about
  where she walks at her door changes. Her building behind them is 12 by 10: four floors and two
  rows of roof. The generator names them a lot of their own kind, so "every building is four rows
  deep" has no exception written into it. The first picture shows her doorstep.
- **Widths**: 15 of the 6,223 lots are one column wide. A half bay of blank wall is a kit part;
  no lot is refused for its width.
- **A floor's count never eats the roof**: floors are capped at (depth - 2) / 2, so a lot four
  rows deep has one floor and one six deep has two.

### 3.4 The curb-or-middle rule on a sidewalk of 64 px

The signed rule (plan.md 5.1): a parked vehicle stands at the curb if that leaves under 28 px
toward the house (she needs 28), otherwise centered.

**Decided: measured from the lattice's line, with a margin. A parked vehicle stands at the curb
when that leaves 20 px or less between it and the front; otherwise it stands centered on the
sidewalk's band.** The band's road edge is the line `StreetLattice` hands out, never a drawn curb.

**Why 20 and not 28.** The player was shown a van at the curb of a street across that left 24 of
her 28, and answered "the van should be placed in the middle"; then "unless curbside van is large
enough to block the full sidewalk", which the playtest's reading takes as the truck that leaves
14 on a street up (inbox #2336 in amber-lemur). So a gap of 24 at the curb is one they sent to the
middle, and one of 14 is one that stays. The footprints put a clear space between the two: at the
curb, wherever its line is drawn from 0 to 4 px in, a vehicle on a street up leaves at most
17.3 px and one on a street across at least 25.8. 20 lies in that space.

**The answer at 64 px** (`j1_numbers.py` section 5, every footprint of plan.md 4.1):

| Vehicle | On a street running across | On a street running up |
|---|---|---|
| a car, taxi, police car | centered, 16.9 px each side | at the curb, 13.3 to 17.3 left |
| delivery van, delivery truck, repair van | centered, 15.9 each side | at the curb, 9.8 to 13.8 left |
| ice cream truck, unmarked van, army truck | centered, 16.1 each side | at the curb, 10.6 to 14.6 left |
| moving van | centered, 15.8 each side | at the curb, 9.5 to 13.5 left |
| fire truck | centered, 14.9 each side | at the curb, 6.8 to 10.8 left |
| repair van with its hole | at the curb, hole beside it, 7.7 to 11.7 left | at the curb, hole behind it, 9.8 to 13.8 left |

- **Every outcome is the same wherever the curb's line is drawn from 0 to 4 px in** (a curb stone
  is 2.4 px at K; the clips stood their vans 4 px in), and the nearest any comes to turning is
  2.7 px (a car on a street up). At the signed 28, four of the eight footprints turn with that
  line: a delivery van leaves 31.7 px from the band's edge and 27.7 from a curb 4 px in, 0.3 px
  either side of her 28. The suite of plan.md 5.4 fails a rule whose outcome turns within one
  pixel; 20 passes it and 28 does not.
- **Nothing passable is left**: the widest gap the rule can leave at a curb is 20 px, and of
  these vehicles the widest is 17.3.
- **It blocks**: "if it's blocking it should actually block. place the objects on the sidewalk
  in a way that the player can't pass" (inbox #2336 in amber-lemur). Centered, a van leaves 15 to
  17 px each side, 11 to 13 under her 28.
- **The ice cream truck** is a blocking object by its role and takes the same rule (centered
  across, 16.1 each side).
- **The repair van's work site** stands wholly inside its sidewalk's band
  (inbox #2348 in woolly-elk: "just place it further in").
- **The clips are taken again** with the vans where the rule stands them.

### 3.5 The water tower

**Decided: 4.9 m to its top where a real one is 9 m, 0.54 of true size: a picture of 128 px from
the front of its foot to the far rim of its top, 54 px across its tank.** The player: "scale
water towers down a bit. people usually see them from the street so a smaller scale is already
what people have in mind" (inbox #2360 in woolly-elk).

Sized to its roofs (`j1_numbers.py` section 6, over the 5,743 lots of homes and shops of
`j2_block12_rows4.out.txt`; a thing stands on no outermost row or column of its roof, and its
picture's top stays inside its lot):

| Tower's picture | Of true | Roofs that carry anything and hold it | Rows it can stand in, mean |
|---|---|---|---|
| 96 px (three rows of roof) | 0.41 | 98.6% | 3.8 |
| **128 px (four rows)** | **0.54** | **92.7%** | **3.0** |
| 160 px (five rows) | 0.68 | 86.4% | 2.0 |
| 192 px (six rows) | 0.81 | 42.9% | 2.0 |
| 237 px (9 m, true) | 1.00 | 0.6% | 2.8 |

- **Why 128**: the roofs that carry anything are six and eight rows deep (31% and 30% of all
  roofs; 33% are two rows and carry nothing; 63% of roofs have an inner cell at a block of 12
  and 55% today). On a roof of six rows a tower of 128 px has two rows to stand in, so the
  layout has a choice; at 160 it has one, with its top on the lot's north edge. 128 is the
  largest that leaves the choice.
- **Its foot's cells** (two columns, one row) come from the kit's table, and `_roof_layout()`
  reserves them.
- **Its shadow is correct for the size drawn**: the model's outline at 4.9 m, its far end 61 px
  west and 61 south of its foot, dropped by the building's height where it leaves the roof.
- The first picture shows it at 128 beside 160, the true 9 m and today's tank.

### 3.6 Walkers beside the door

**Decided: the door stays 54 by 32 px, and its leaf's head is at 40 px with a transom above it.
The walkers keep their pictures.**

- The parents and the policeman are rendered from a camera 25 degrees up and stand 39 to 44 px
  over their ground point; a walker of the crowd is rendered at 40 degrees and stands 34
  (`c_heights_over_ground.py`, `p8_people_and_doors-x4.png`). One door cannot be both people's
  door by its opening alone: at 40 px a parent's head is in the lintel, at 54 a walker reaches
  63% of it.
- **A real tall street door answers both**: a leaf of 2.1 m (40 px at 19.15 px a metre) under a
  transom light of 0.7 m (14 px) is the 2.8 m door of critique-of-fable-by-opus.md D2. A walker
  stands under the leaf's head and a parent under the opening's. Nothing is scaled for it: both
  are real sizes at K.
- **People keep their size** (the player's rule for this entry), and the two heights are side by
  side in the game today, since the parents are in (inbox #2340 in amber-lemur: "the new parents
  look good"). The plan does not re-render the walkers.
- The first picture stands the mother, the policeman and a walker at this door and at a door of
  40. If a walker reads wrong there, re-rendering the walkers is an entry of its own.

### 3.7 Trees

**Decided: a street tree is a newly planted tree at K, 3.75 m: 72 px tall, its trunk clear to
46 px, its crown 44 px wide and 26 high. Where trees are planted, and how rare they are, does not
change.**

- **The player's words are about what a tree hides and how many there are**: "trees read like
  obstacles (they add noise) so it makes detecting actual obstacles harder [...] trees must be
  quite rare to be able to still place vans restaurants etc. also, trees make it harder to spot
  events like yeller, dog walker, etc." (the record M115, and `src/city/street_trees.gd`).
- **Rarity follows the periods, not the pixels**: six runs of three to five blocks, a pit every
  two periods, planted 55% of the time; 28 street trees a city at a block of 12 (23 to 34,
  `j2_block12_rows4.out.txt`) where there are 27 today (23 to 33, `j2_block8.out.txt`).
- **The crown is sized by what it must not hide** (`j1_numbers.py` section 7): 26 px high, so it
  never covers a whole person (a walker is 34, a parent 44); 44 px wide, so it never covers half
  a car (88.5); an area of about 900 px2, where today's two pictures cover 783 and 570.
- **A taller tree moves its cover, it does not remove it.** Today's crown is drawn 10 to 39 px
  above its foot and covers a figure at the trunk (24 of a walker's 34 rows) and none at the
  wall. A crown that begins at 46 px clears every head at the trunk and covers a figure standing
  at the wall behind a tree on the north curb (24 rows). plan-opus.md's young tree of 5 m
  (96 px; taken here with a crown 3 m across, 75 by 50 px, about 2,950 px2) covers that figure
  whole and the far lane's whole width.
- **"Where their crowns cover no road"** (critique-of-fable-by-opus.md D12) is not a rule the
  view allows: a crown is drawn north of its foot, over the road from the south curb or over the
  front from the north one. Today's crowns lie over 23 to 30 px of the near lane; the new one
  lies over 26 px, most of it the far lane. Planting on north curbs only would put every crown
  on a front's ground floor and on the people at it, the ones the player named.
- The first picture shows one beside the man who shouts on his beat (the row `homeless_yeller`),
  with the 5 m tree beside it. The parks' trees are parts of the furniture pull request and are
  judged on its sheet.

### 3.8 Events against fronts

**Decided: what is drawn on a front's grid moves with the fronts; what stands on the sidewalk is
the entry velvet-magpie's and comes after the vehicles.**

- **On or against a front, refitted in the fronts' pull request**, each through `FrontGrid` or
  the value a building answers about its front (`BuildingFacade`, which names its windows by
  column and row, its entrance, its shops and what stands out from the wall): the fire of the
  burning building (`BuildingFire`), the posters (`PosterWalls`), the doors a figure goes in at
  (`EventRouteWalk.go_in_at()`), the window the neighbor is at, the collapsed frontage, the fire
  escapes and porticos, the scaffolding, whose picture stands against a front's floors, and the
  crane's tower over a block (`RoadClosure.CRANE_REACH_TILES`, the width of its picture, which
  comes from the kit's table).
  The fronts' pull request is not ready while one of them reads a tile where it means a bay or a
  floor.
- **On the sidewalk** (the stall, the café's tables, the skip, the checkpoint's hut, the works
  fence, the food cart): each keeps its body and its field, which are balance, and its picture is
  modelled at K to stand on that body. The signed plan gives them to velvet-magpie's comparison,
  "for what is not a vehicle", after K. This plan does not move them earlier; the kit's table is
  what that entry writes its sizes into.
- **Nothing that blocks changes with a picture**: "the overall placement logic will still stay
  the same and blocked paths will still be blocked the same way"
  (inbox #2336 in amber-lemur).

## 4. Every timing and reach the city's size sets

The player: "well timings and noise etc need to be scaled, too" (inbox #2361 in woolly-elk).
Nothing is kept by default. A number is kept only where it is tied to a person or a vehicle, whose
sizes and speeds do not change, and the table says which.

### 4.1 The factors

`j1_numbers.py` section 1; a **period** is a block and the street after it.

| What grows | Today | Block 12 | Factor |
|---|---|---|---|
| A block's side | 256 px | 384 px | 1.50 |
| A period along a street running across | 448 px, 4.87 s walked | 608 px, 6.61 s | 1.36 |
| A period along a street running up | 448 px, 4.87 s | 576 px, 6.26 s | 1.29 |
| The mean period | 448 px | 592 px | 1.32 |
| A calm zone of two by two blocks, corner to corner | 10.82 s | 15.00 s | 1.39 |
| Her door to the nearest calm area, median (`p6`) | 45 tiles, 15.7 s | 55 tiles, 19.1 s | 1.22 |
| A street's width | 192 px | 192 across, 224 up | 1.00, 1.17 |
| Street inside the crowd's box of 1,600 px (`p10`) | 11,429 px | 8,655 px | 0.76 |

**A length along the city takes the period's factor, rounded to 4/3; a number pitched against a
block's side and not a period takes 1.5.** Each is a start value: it is set, the cost table is
regenerated (`tools/cost-table.sh`), and the measurement named in 4.5 is taken before its pull
request merges (the skill **balance**: a density is measured, never derived).

**A day is not a length.** `j4_walked_days.sh` walks days 6, 9 and 12 on two seeds with the real
game, mark to task to calm to home, at a block of 8 and of 12 with nothing else changed. A day
ends 0.72 to 1.78 times as late at a block of 12, each pair in a different city, and the six
together 1.07 times as late (536 s against 500). The longest takes 136 s of the curfew day's 180
where it takes 123. Where the mark and the task are, and the wait in the calm area, are not
lengths of the lattice. So the clock gets no factor from the period: it is measured (4.2).

### 4.2 What moves

| Number (main's value) | Factor | Becomes | Measured effect |
|---|---|---|---|
| The day's clock (`DAY_LENGTH_SECONDS` 210, `CURFEW_DAY_LENGTH_SECONDS` 180) | measured; the period's 4/3 at most | set in T so that the walked days take the share of the clock they take today | six walked days are 1.07 times as long in sum and 0.72 to 1.78 times one by one (`j4`). By arithmetic on `p6`'s medians a day walked well (out, calm, back) is 41.9 s today, 48.7 s at a block of 12 with nothing moved (1.16) and 53.2 s with the calm rate moved (1.27) |
| The sleep meter's rate on a street (`SLEEPINESS_GAIN_WALKING` 0.42 a second) | the clock's, inverted | 0.42 x 210 / the new clock (0.315 at 280) | a whole day of street alone reaches 88% of the meter, as its comment and `tests/test_meters.gd` hold it; at a clock of 280 with this kept it reaches 118% |
| The calm zone's multiplier (`SLEEPINESS_CALM_ZONE_MULTIPLIER` 21) | to the zone | the calm rate 6.30 a second: 15 at a street rate of 0.42, 20 at 0.315 | a zone fills in 15.9 s against 15.0 s to cross it: 1.06 laps (1.05 today); a block 1.34 (1.44); a strip 1.04 (1.05). Unmoved: 0.76 laps, one walk across fills the meter and three checks of `tests/test_generator.gd` fail. The calm rate goes from 8.82 to 6.30 a second, the zone's 1.39 |
| The fall of the excitement bar while walking (`EXCITEMENT_DECAY_WALKING` 6.0 a second) | to the period | 5.1 | a period of quiet street gives back 18.7 points (18.5 today); unmoved, 24.5. The bar's net fall on a quiet street is 2.9 a second where it is 3.8: a full bar empties in 34 s where it takes 26 (its comment: 85 s "reads as a bar that is not moving"). A pass costs about a tenth more (the street musician's, the row `busker`, goes from 34.7 points to about 38.4). At three quarters, 4.5, the bar takes 43 s and a period gives back 14.8, less than today |
| The crowd's people (`CROWD_PEDESTRIANS_PER_ACT` 200, 150, 42, 70) | 0.76 | 152, 114, 32, 53 | the same people on each px of street: the crowd is a population of the box round her, and the box holds 0.76 of the street. Unmoved, the sidewalks are 1.32 times as full and the quiet street's floor of 2.5 a second rises |
| The crowd's cars (`CROWD_CARS_PER_ACT` 34, 26, 8, 16) | measured | at G and at H | the signed plan measures the traffic at G and at H, where a car becomes its real length; this plan adds no factor |
| The beat of the man who shouts and of the chatting mother (8 tiles each way) | 1.5 | 12 tiles | from a sidewalk tile a beat of 8 passes a junction or a side route 100% of the time on a block of 8 and 73% on 12; a beat of 12 passes one 100% again (`j2`, 196,560 beats). One way takes 12.8 s where it takes 8.5 |
| The routes of what walks or drives a round: the dog walker 30 tiles, the police patrol 40, the unmarked van 50, the army column 50, a route with no length written 24 | 4/3 | 40, 54, 68, 68, 32 | each covers the periods it covers today: 2.14, 2.86, 3.57, 3.57, 1.71 (kept, they cover 1.62, 2.16, 2.70, 2.70, 1.30) |
| The patrol car's reach from her door on the night of the raid (`RAID_PATROL_REACH_TILES` 7) | by formula | half her block and half the street it ends at, 9.5 tiles | to the middle of the junction at either end of her block, as today |
| The least walk from her door to a park (`MIN_HOME_TO_PARK_TILES` 30) | 4/3 | 40 | 2.14 periods of walking, as today; 13.9 s where it is 10.4 |
| The plaza in a shops' block (`SQUARE_SIZE_TILES` 4) | 1.5 | 6 | half the block's side, as today |
| The apartment court (`APARTMENT_COURT_TILES` 10) | to the mass | 14 | crossed in 6.9 s against 7.9 s to fill, where its comment holds 4.9 against 5.7; eight rows of building each side |
| How far a crossing is looked for by the hints (`NearestCrossing.SEARCH_TILES` 10) | 4/3 | 14 | a crossing is at most half a period off: 7 tiles today, 9.5 |
| The lights' cycle (by `Tuning.signal_cycle_seconds()`) | follows | 21.9 s from 17.1 | her longest wait to cross the main road 14.9 s from 10.1: 2.3 periods of walking from 2.1. At a wave of two blocks the cycle is 14.6 s and the main road's green 38% of it, from 47%. Measured at both at the flip |
| What reads the lattice by formula: where a task is put from its mark (`NEAR_THE_MARK`), a leg of a walk-on (`WayOn.LEG_TILES`), the draw band (`EVENT_DRAW_AHEAD`), the trees' pits, a walker's look ahead, the outside's depth, a closure's rectangle | follows | | nothing is written; each is re-read in A, where the lattice becomes one object |
| What is written by hand against a street of six tiles: how wide a street the hints ask about (`OpenStreet.ACROSS_TILES` 6), how many tiles make a junction's box on the route's line (`RouteLine._BOX_TILES` 8) | from the lattice | 6 or 7; the box's own count | found by A's check that no reader holds a width of its own; named here because neither reads `Tuning` today |
| The lesson's dog walker, sent seven tiles short of the street's end (`LESSON_WALKER_SEND_TILES`) | re-measured | | its record's own measurement, taken on the new street at the flip; the tutorial's other updates come after this entry (inbox #2356 in woolly-elk) |

### 4.3 What is kept, and what ties it

| Number | Tied to |
|---|---|
| Walking 92 and running 168 px/s; the walkers' 46 to 74 | a person's pace; the walk cycles are drawn for it |
| Her body (radius 14, the 28 she needs); a walker's field (22 and 30 px), the yield distance (96), the sidestep (four tiles before a body) | a person's body, and two sidewalk lanes 48 px apart crossed at a walker's steering speed |
| A car's speeds (130 to 185), headway, gap, sights of 200 px; its field (38 and 104); the horn's radii | a vehicle; H works its body numbers out again from the footprint, as signed |
| The horn's time (1.6 s; 2.2 s on a road of 96) | a road's width over her walking speed, by formula, as signed in F |
| The side green (5 s) and the amber (2 s) | a person crossing a road of two cars' footprints; F holds their relations on both widths |
| Telegraphs; a pursuit's 30 s and its speeds; the two seconds of `AHEAD_LEAD_DISTANCE` (184 px) | a person's time to react, and a pursuer between her walk and her run |
| `OUT_OF_SIGHT` (420), the crowd's box (800), the events' stream (900 and 260), a guard's farthest stand (14 tiles) and the ring he moves in (3), how far ahead her way is drawn (10 tiles) | the screen, which shows people at their size: 640 by 360 px at the same zoom |
| How far back she walks before the hint to turn round (6 tiles, "two seconds of walking"), how much nearer a target must be for the arrow to leave its own (4 tiles), the neighbor's walk home in seconds and its band of 8 tiles | a time at a person's pace |
| The courts (`COURTYARD_SIZE_TILES` 4) | the row rule: four rows of building stand north and south of a court in a block of 12 (3.3) |
| Her doorstep (2 by 2 tiles), a monument's footing (2 by 2), an alley (two tiles) | a door's bay; a statue's base; a way for people on foot, 2.6 m at K |
| The raid's vans, three tiles from her door (`RAID_VAN_OFFSET_TILES`) | a van's length beside a doorstep one bay wide; read again in I against the footprint |
| The room kept round a checkpoint's door (`CHECKPOINT_EVENT_GAP` 176 px) | fields' radii (4.4) |
| The crane's strip over a block (`RoadClosure.CRANE_REACH_TILES` 7) | the width of its tower's picture, a machine's; from the kit's table once it is modelled |
| The radii of the catalogue's 63 rows | 4.4 |
| The six sidewalk locations and three sections of a street (`StreetLocations.SECTION_ENDS`, thirds) | shares of a street's length, so they follow; "the overall placement logic will still stay the same" (inbox #2336 in amber-lemur). The declared table of what a day places is not touched |

### 4.4 How far noise carries

**Decided: a field's radii are kept, and what lies between two fields is scaled.** The player's
word is that noise scales with the city, so this is the one place the plan says in full why a
number is kept.

- **A field is entered and left on foot, against a bar of 100 points that the city's size does
  not change.** What a pass costs is the field's length over her walking speed. Scaled by 4/3, a
  pass costs a third more of the same bar: the street musician's 34.7 points become 46.3, and two
  of them in a row 93 where they are 69 (`j1_numbers.py` section 2, arithmetic on
  `docs/COSTS.md`; the cost table is the measurement and is run at the flip).
- **Whether the other sidewalk is out of a field is the street's width, and the vehicles set
  that**: "the road needs only be so large to fit the footprint of the cars next to each other +
  plus the yellow line" (inbox #2336 in amber-lemur). From the middle of her sidewalk the middle
  of the far one is 128 px on a street across, as today. 29 of the 63 rows reach it today. With
  every radius scaled by the mean period, 52 do, and by the block, 55: crossing the street stops
  being an answer for 23 rows.
- **What the city's size does change is how much quiet lies between two things**, and that is
  scaled: a period gives back what it gives today (the bar's fall, 4.2), the same people stand on
  each px of it (the crowd), a man who shouts walks his whole block (the beat), a patrol covers
  its periods (the routes). With those, a day holds as many meetings as today, each costs within
  a tenth of what it costs today, and each is forgotten in as many blocks.
- **What it costs**: a field covers less of its block. The median radius of 120 px covers 54% of
  a period today and 39 to 42% at a block of 12. That is the entry itself, the city larger round
  people; a block is longer than a shout.
- **On a street running up the far sidewalk is further**, 160 px, and four rows whose fields end
  between 128 and 160 (the loose dog, the playground, the delivery van, the repair van) stop
  reaching its middle there. That joins the signed plan's list for the player's noise pass
  (plan.md section 7).
- **If the blocks read too quiet in play**, the radii of the rows that stand and sound (the
  street musician, the leaf blower, the man who shouts, the loudspeaker, the curfew's
  announcement, the ice cream truck, the protest) are the first thing to move, and each already
  reaches the far sidewalk, so scaling them changes no row's answer across a street. It is told
  with the flip; the noise pass after the sizes is the player's ("we can figure that out once we
  decide on the right sizes", inbox #2336 in amber-lemur).

### 4.5 Where each is measured

- **B** (the generator on a fixture of 12): the plaza at 6, the apartment court at 14, the walk to
  a park at 40, over the generator's seeds; `j2` ran with the first two at main's 4 and 10.
- **G, the flip**: the calm multiplier and the beats, since its own tests need them; the lights at
  a wave of two and three; what a day places (`tests/probes/placement_cells.gd`,
  `placement_rows.gd`), as signed.
- **T, the day's proportions** (a pull request of this plan, after G): the clock, the sleep
  meter's rate on a street with the calm multiplier re-set for the same calm rate, the excitement
  bar's fall, the crowd's people, the routes. Measured by the walked days
  (`tests/probes/m184_route_timing.gd`, days 6 to 14, three seeds, on main and on the branch),
  the crowd's floor (`tests/crowd_rig.gd`) and the cost table. G alone sets the multiplier to 15,
  the calm rate of 6.30 a second at the unmoved street rate.

## 5. The order of pull requests

The signed letters A to K stand; 0, L, M, N, O, P and R are design-fable.md's (none is lettered Q,
which names the plan Q of the streets); T is this plan's.

| | What | She sees after it |
|---|---|---|
| **0** | the picture of section 10: a script under `tools/` and one sheet, no game code | nothing |
| **A to F** | as signed. B also carries the cuts of 3.3 and the sizes of 4.5, tested on a fixture of 7 and 6 with a block of 12 | as signed |
| **L** | a front's grid is one object (`FrontGrid`), a bay and a floor one tile each for now; any time after A | nothing |
| **G, the flip** | as signed, and in the same pull request: blocks of 12, the row rule, the calm multiplier, the beats; saves and recipes once | wide roads up the screen, longer blocks, a larger map; for this pull request today's fronts on larger lots and small cars on wide roads |
| **T** | the day's proportions (4.5): the clock, the meters' rates, the crowd, the routes | a day as long as its walks ask, in a larger city as full as today's |
| **H to K** | the vehicles at real size, as signed, with the rule of 3.4 in I | as signed |
| **M** | the kit is rendered: its script, its models, the table, the families on the gathering pull request | nothing in play |
| **N** | the fronts: a bay and a floor are two tiles, heights in floors, doors, shops, her building and its front yards, with every reader of 3.8's first list | doors she fits, shops of two bays |
| **O** | the ground: sidewalk, curb, road, crossings, alleys | the streets' ground at K |
| **P** | roofs and shadows: the roof parts with their outlines, the water tower, the building's one tile kept | the towers and their shadows |
| **R** | furniture and the one-of-a-kind buildings: trees, lamps, signal heads, benches, the park's things | the rest of the city in one style |

- **After the flip two lines run side by side**: T and H to K on one, M to R on the other. Until
  2026-12-18 one runs at a time, the vehicles' first (3.1).
- **What stays small in between**: the fronts from G to N (floors of 32 px on blocks of 12), and
  the vehicles from G to H. Each pull request says so.
- **The sidewalk things** follow K in velvet-magpie's entry (3.8), and the noise pass and the
  camera follow as signed.
- **The camera is asked for nothing** and is handed the facts both critiques list: a screen shows
  1.05 by 0.62 periods at a block of 12, and its lead is the number `OUT_OF_SIGHT` and nine
  readers are built on (`p10`). The flip does not wait for it.
- **Changing the block's size after the flip** costs a save and the recipes again; before it, one
  constant and the fixture's runs.

## 6. Checks that hold

Each is a relation a test holds on both lattices, not a setting restated:

- no building lot is under four rows deep, and a front yard is no building (the generator's
  suite, over its seeds);
- a calm zone is not filled by one walk across it, and a block and a zone cost about the same a
  walk (`tests/test_generator.gd`, already there);
- a whole day of street alone stays under a full meter (`tests/test_meters.gd`, already there);
- a parked vehicle that blocks leaves no gap of 28 px on either side of it, on both kinds of
  street, and no outcome of the rule turns within one pixel (the suite of plan.md 5.4);
- a pacing beat reaches a junction or a side route from every tile it can start on;
- a roof part's picture stays inside its lot, and its foot's cells are the ones the layout
  reserved;
- every front's reader gets bays and floors from `FrontGrid`, and none multiplies a tile itself;
- no reader of a street's width holds a number of its own (A's check).

## 7. For the player

### sidewalk-two-or-three-tiles

- **Question:** does the sidewalk stay two tiles (64 px), the width a real-size van shuts, or
  become three as you sketched? (built on my pick)
- **Context:**
  - **Your sketch:** "sidewalk and road become three tiles and everything scales so that the
    relative size stays the same" (inbox #2348 in woolly-elk).
  - **Your rule:** a van that blocks takes the whole sidewalk "plus a tiny margin that is not
    enough to walk past? that's kind of the size of sidewalk we need to aim for"; "if it's
    blocking it should actually block" (inbox #2336 in amber-lemur).
  - **They pull apart** because people and vehicles keep their sizes. A delivery van is 32 px
    deep on a street running across the screen, and she needs 28 px to pass.
  - **Option 1, two tiles.** Every parked van shuts its sidewalk: centered on a street across
    (16 px each side), at the curb on a street up. The blocks grow by half and the fronts to
    twice their height, so a street looks narrower between its houses than today.
  - **Option 2, three tiles.** The street keeps its share of the picture. A van centered on a
    street across leaves 32 px each side and she walks past it, so those vans stop blocking,
    which changes what is blocked. A street is 288 px of the screen's 360.
  - **Option 3, two and a half tiles (80 px).** A van still shuts it (24 px each side). The curb
    leaves the tiles' edges, which costs a half-tile rule in the walking grid, the lanes and the
    route search.
  - **When it is seen:** on the first picture, options 1 and 2 side by side, before anything is
    built.
  - **Changing it later** costs the flip's measurements again before the flip merges, and the
    saves and recipes too after it.
- **My pick:** option 1. It keeps the rule you stated twice, and your one and a half goes into
  the blocks.
- **You:** 
- **Me:** 

**Told with the picture, not asked** (each is built on the pick, shown on the sheet, and theirs to
overturn on sight):

- the block is 12 tiles (the sheet shows whole screens at 10, 12 and 16);
- a building casts the one tile of shadow they asked for; the towers cast their own outlines (a
  panel shows shadows by height);
- the water tower is about half its true size (the sheet shows 128 px, 160 and the true one);
- a door is 54 px with its leaf at 40; a walker reads smaller at it than the parents, as beside
  them today;
- a street tree is a newly planted one, and trees stay as rare as they are;
- the two pieces beside her door become walled front yards;
- the day's clock and the meters' rates move with the city, by what the walked days measure,
  and a field of noise keeps its size while the quiet between two of them is scaled.

## 8. The probes of this plan

In `round2/probes-joint/`; its `README.md` says how each was run.

| Probe | What it measured | Output |
|---|---|---|
| `j1_numbers.py` | the factors; every row's reach against the street at each factor; the calm zone's and the day's relations at each set of rates; the lengths written in tiles; the curb-or-middle rule for every footprint, curb line and threshold; the tower against the roofs; a tree's crown; the shadow's lengths | `j1_numbers.out.txt` |
| `j2_city_at_12.gd` | at a block of 12 and of 8, over 40 seeds: cities made, lots by depth and width, beats of 8 and 12, shade under three rules, street trees | `j2_block12_rows2.out.txt` (main's generator), `j2_block12_rows4.out.txt` (with the row rule), `j2_block8.out.txt` (main as it is) |
| `j2_rows_rule.patch` | the row rule of 3.3 as a patch to the generator | read by the two below |
| the generator's, the home block's and the blocks' suites on that tree | which sentences of today's tests the row rule and the block change | `j3_suites_rows4.out.txt` |
| `j4_walked_days.sh` | days 6, 9 and 12 on two seeds walked by the real game, mark to task to calm to home, at a block of 8 and of 12 | `j4_block8.out.txt`, `j4_block12.out.txt` |

## 9. Not measured

- **Streets of seven tiles**: every Godot probe ran on main's streets of six; the lattice of
  seven and six exists as a fixture only after A.
- **The row rule with the plaza at 6, the apartment court at 14 and the park at 40 tiles**: `j2`
  ran with main's 4, 10 and 30. B measures them.
- **The excitement bar over a played day** at the scaled fall and crowd: section 4's figures are
  arithmetic on the cost table and on the map. T measures them.
- **What a day places** on the new lattice, and the traffic: at G and H, as signed.
- **Nothing of the kit is rendered.** The sizes of the door, the tower and the tree are measured
  as boxes against the people's pictures; the first picture is where they are seen.
- **The walked days** are three days on two seeds, not the nine days on three of the probe they
  copy; they ran on main's generator at a block of 12 without the row rule and with no rate
  moved, and under `--invincible`, which freezes the excitement bar. They say how long a day's
  walks are, not whether she wins it.

## 10. The first step

**One sheet, made by a script under `tools/` from rough models through the vehicles' camera, with
the people and the vehicles from their installed pictures. No game code, no kit art.** It goes to
the player in a pull request of evidence, with the question of section 7 on the board.

Its panels:

1. **Today's corner**: a junction, the mother, the policeman, a walker, a car and a delivery van
   at real size, at today's fronts.
2. **The corner as planned**: fronts at K with the door of 54 and its leaf at 40, sidewalks of
   64, a road of 64 across and 96 up, the van centered on the street across and at the curb on
   the street up, the same people at the door. Beside it, the door of 40.
3. **The same with sidewalks of three tiles**, the van on it and her walking past.
4. **Whole screens** at blocks of 10, 12 and 16.
5. **A roof with the water tower** at 128 px, at 160, at its true 9 m, and today's tank, each
   with its shadow.
6. **A building's shadow**: the one tile, and by height.
7. **A street tree** of 3.75 m beside the man who shouts, and one of 5 m.
8. **Her doorstep** with its two front yards.

**What it decides**: the sidewalk's width, by the player's answer; and by their eye, with nothing
yet built on any of them, the block's size, the door, the tower, the shadow, the tree and her
doorstep. A to F and L do not wait for it: none of them depends on an answer, and the fixture
they are tested on takes its block and its sidewalk as numbers. The flip waits for it.

Drafted by the Fable side.
