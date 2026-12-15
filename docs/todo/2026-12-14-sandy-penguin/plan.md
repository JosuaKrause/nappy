# The city at people's scale: the plan

The plan of the queue entry sandy-penguin, "The city drawn and modelled at people's scale" (its
first item, the design). **Signed by both planners, the Fable side and the Opus side**: each wrote
a plan, criticized the other's, and answered in rounds
(`docs/evidence/sandy-penguin-plans-2026-12-15/discussion/`); nothing is left disagreed
(section 12). It builds on the signed plan of the entry
golden-pelican, "Real-size vehicles on footprint-sized streets"
(`docs/todo/2026-12-14-golden-pelican/plan.md`, called **the signed plan** here), whose pull
requests keep their letters A to K, and section 11 names every line of that plan this one replaces
or corrects.

Read against main at 3b96351b8. Every number is measured by a probe named beside it, or is a
setting of main named with its value. A name invented in this design is said to be. The probes are
in `docs/evidence/sandy-penguin-plans-2026-12-15/`, where every path of this plan that
begins with `probes-` or `discussion/` is found (section 8): `probes-joint/`, `probes-fable/`
(`p1` to `p10`), `probes-opus/` (the `c_` ones), `probes-opus-r2/`, `probes-fable-r3/` and
`probes-opus-r4/`. Nothing is built.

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
- **Blocks of 12 tiles, 11 by 11 of them, on the signed streets** (seven tiles on a street running
  up, six across, a sidewalk of 64 px everywhere). People and vehicles keep their sizes and speeds.
  The map is 216 by 204 tiles.
- **A building piece is at least four rows deep**: one floor and two rows of roof. The generator
  cuts on even rows, four or more from a lot's north and south edges, and makes cities that way
  (3.3).
- **The building's shadow stays the player's one tile.** The models give the shadows the player
  named, the water tower's and the other roof things', as outlines (3.2).
- **The water tower is 4.9 m to its top where a real one is 9**, a picture of 128 px on a roof of
  six rows.
- **Every time and length the city's size sets moves with it** (section 4): the day's clock by
  what the walked days measure, the sleep meter's rate with it, the calm rate by the zone, the
  routes and the bar's fall by the period, the beats by the block, the crowd by the street it
  stands on. **A noise that carries across the street carries further by the same factor; one that
  stops short of the far sidewalk keeps doing so** (4.4, a question).
- **The order**: one sheet of four pictures; the signed A to F with the generator's cuts and the
  front's grid; one flip; then the vehicles at real size at once, the day's proportions with them,
  and the kit beside them (section 5).
- **Two questions for the player** (section 7): the sidewalk of two tiles against the three they
  sketched, answered on the first sheet, which the flip waits for; and whether every noise carries
  further or only those that already cross the street, which one pull request waits for.

## 2. What both sides hold

| | |
|---|---|
| Scale | K = 25 px a metre across the screen, 19.15 up a wall and 16.07 into the screen, through the vehicles' camera |
| A front | a floor 64 px (two rows), a bay 64 px (two columns), a shop two bays. `FrontGrid` (this design's name) is the one object that owns a front's arithmetic, and a table the kit's script writes (`CityKit`, this design's name) names each part's picture, size, foot, height and shadow outline |
| The door | an opening 54 by 32 px, set by the parents and the policeman on foot, who stand 43 to 44 and 39 to 41 px over their ground point (`c_heights_over_ground.py`, `p8_people_and_doors.out.txt`) |
| The lattice | tile 32 px; the signed streets; block 12; 11 by 11 blocks; walking speed 92 px/s |
| Heights | rolled in floors from today's table (`City._HEIGHT_TILES`: homes, shops and courts two or three, industry one or two, civic three or four, the big building five or six), with two rows of roof left; the cap `City.MAX_HEIGHT_FRACTION` (0.55 of a lot's depth) goes |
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
drawn at (the tower's far end falls 61 px west and 61 south at 4.9 m, `j1_numbers.py` section 6).

**Measured, why by height is not built on a guess** (`j2_city_at_12.gd`, 40 cities at a block of
12): one tile shades 16.4% of the sidewalk, 0.1% of the road and 45.9% of the alleys' ground
(today, at a block of 8: 14.7%, 0.1% and 43.8%, so the one tile reads on the new lattice as it
reads now). By height, at one tile a floor, it shades 31 to 33% of the sidewalk, 2 to 24% of the
road, and 74 to 78% of the alleys' ground. The one tile was asked for so that an alley, two tiles
wide, "will have part of those shadows"; by height an alley is mostly dark, and a front of three
floors puts a tile of the road in shade. At the people's and cars' own rule, half the height, it is
longer still: a front of two floors shades its whole sidewalk (`j1_numbers.py` section 8).

The first sheet shows the one tile. Shadows by height are shown beside it on the sheet of the
roofs' kit (M3), the player's to take on sight.

### 3.3 The rows a building needs

**Decided: four rows, with the generator's cuts made for it. Three is not a size the city makes.**

- **Why four**: a floor is two rows and a roof is at least two, and the player's rule is that
  every building has a wall and a roof, courts included (inbox #1957 in minty-gecko). At three
  rows a piece has one row of roof, the one exception to the height rule of section 2.
- **Why the generator and not the constant alone**: with `CityGenerator.MIN_BUILDING_ROWS` (2
  today) at 3 and nothing else changed, a block of 12 makes no city at all
  (`c_block12_rows3_calm14`: 54 seed searches fail, 50 of them on lots of 6 by 2). Main's
  generator at a block of 12 leaves 512 of 6,312 lots two rows deep
  (`j2_block12_rows2.out.txt`): the two pieces beside her doorstep, the wall across a dead end,
  and bands of 12 by 2 beside an alley or a court.
- **The cuts** (`j2_rows_rule.patch`, 57 lines against `src/city/city_generator.gd`, a probe and
  not the build):
  - an alley across a block is cut on an even row, four or more from the lot's north and south
    edges;
  - a court keeps four rows of building north and south of it, on even rows;
  - the wall across a dead end is four rows deep on a street running up and stays two columns
    on a street running across (it is then six rows deep);
  - the two pieces beside her doorstep are not buildings (below).
- **The rule is written over one number, the least rows of a piece** (`MIN_BUILDING_ROWS`): a cut
  falls on a multiple of half of it, at least that many rows from a lot's north and south edges.
  At 2 that is today's rule, so the pull request that writes it (B2) changes no city, and at 4 it
  is the cuts above. The flip changes the one number.
- **Measured with them** (`j2_block12_rows4.out.txt`, 40 seeds): 37 seeds make a city themselves
  and all 40 find one nearby (39 and 40 without the rule; 38 and 40 on main as it is,
  `j2_block8.out.txt`); no lot is under four rows deep; 6,223 lots, of which 1,198 are four rows
  deep, 55 five, 659 six. No lot is three rows deep, which is why three is not worth a rule: with
  cuts on even rows the generator does not make one.
- **What four rows cost**: a fifth of the lots (1,253 of 6,223) are four or five rows deep and
  stand one floor high whatever their height rolls; today 891 of 6,326 lots are two rows deep and
  show one row of wall. It is seen in pictures 2 and 4 of the first sheet.
- **What the generator's suites say** (`j3_suites_rows4.out.txt`: `test_generator`,
  `test_home_block`, `test_blocks` on that tree): 281 fail, in four groups, and
  each is a sentence of a test that states today's shape, not a city that does not work: the
  dead end's wall named two tiles deep (120); the home's notch leaving three buildings and the
  building lots covering every building tile (157, from her doorstep's two pieces); the home
  block's roof furniture (1); and the calm zone's relation (3, section 4). B2 and G rewrite those
  sentences as relations.
- **The two pieces beside her doorstep** are 5 by 2 tiles on a block of 12 and cannot hold a
  floor and a roof. They stay what they are in rows, one of wall and one above it, and are drawn
  as what that is at K: a walled front yard, a wall 32 px high with a yard behind it (the name
  **front yard** is this plan's; a part of the kit). They are solid, as today, so nothing about
  where she walks at her door changes. Her building behind them is 12 by 10: four floors and two
  rows of roof. Her door is in the middle of a front six bays wide, where two bays would meet, so
  its bays are laid from the door outward: five bays, and a half bay of blank wall at each end.
  The generator names the two pieces a lot of their own kind: a piece beside the doorstep
  that cannot hold a floor and a roof is a front yard, so on today's lattice, where it can, it
  stays the building it is. **This reads the player's "no building shall be only one tile high"
  (inbox #1957 in minty-gecko: one wall and one roof at the least) as kept, since a walled yard
  is no building; it is a reading, told with the first sheet, which shows her doorstep.** From G
  to N they are drawn as today's two side pieces are.
- **Widths**: 15 of the 6,223 lots are one column wide. A half bay of blank wall is a kit part;
  no lot is refused for its width.
- **A floor's count never eats the roof**: floors are capped at (depth - 2) / 2, so a lot four
  rows deep has one floor and one six deep has two.

### 3.4 The curb-or-middle rule on a sidewalk of 64 px

The signed rule (the signed plan's 5.1, rule 1): a parked vehicle stands at the curb if that
leaves under 28 px toward the house (she needs 28), otherwise centered.

**Decided: measured from the lattice's line, with a margin. A parked vehicle stands at the curb
when that leaves 20 px or less between it and the front; otherwise it stands centered on the
sidewalk's band.** The band's road edge is the line `StreetLattice` hands out, never a drawn curb.

**Why 20 and not 28, and why it is within the player's words.** They were shown a van at the curb
of a street across that left 24 of her 28, and answered "the van should be placed in the middle";
then "unless curbside van is large enough to block the full sidewalk", which the playtest's
reading takes as the truck that leaves 14 on a street up (inbox #2336 in amber-lemur). So a gap of
24 at the curb is one they sent to the middle, and one of 14 is one that stays. The footprints put
a clear space between the two: at the curb, wherever its line is drawn from 0 to 4 px in, a
vehicle on a street up leaves at most 17.3 px and one on a street across at least 25.8 (the repair
van with its hole aside, which stands at the curb on both). 20 lies
in that space. No fairness contract moves, since both stances leave under 28 at 20 as at 28.

**The answer at 64 px** (`j1_numbers.py` section 5, every footprint of the signed plan's 4.1):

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
  either side of her 28. This plan adds a check to the signed suite
  (`tests/test_sidewalk_is_shut.gd`): no outcome of the rule turns when the curb's line moves by a
  pixel. 20 passes it and 28 does not.
- **What it replaces**: rule 1 of the signed plan's 5.1, and the sentence of its 5.3 that a
  footprint up to 36 deep is centered on a street running across: at 20 one under 44 deep is. So
  the riot van, measured with its boards at about 38, is centered there with about 13 on each
  side, where the signed rule stood it at the curb. **20 is for sidewalks of 64 px; another
  sidewalk works it out again.**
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
what people have in mind" (inbox #2360 in sunny-dolphin).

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

- **Why 128, since 0.54 is more than "a bit"**: it keeps the tower's share of its building.
  Today's tank is drawn 48 px (`roof_water_tank.svg`) on a front of 64 to 96, and at 128 px of
  picture the tower stands 93 px on a front of 128 to 192. At 160 it stands 117, nearly as high
  as a front of two floors.
- **And the roofs**: the roofs that carry anything are six and eight rows deep (31% and 30% of
  all roofs; 33% are two rows and carry nothing; 63% of roofs have an inner cell at a block of 12
  and 55% today). On a roof of six rows a tower of 128 px has two rows to stand in, so the layout
  has a choice; at 160 it has one, with its top on the lot's north edge.
- **160 is the next size up** if the player wants it nearer the real one; it stands on 86% of
  the roofs that carry anything, and costs one render.
- **Its foot's cells** (two columns, one row) come from the kit's table, and
  `Building._roof_layout()` reserves them.
- **Its shadow is correct for the size drawn**: the model's outline at 4.9 m, its far end 61 px
  west and 61 south of its foot, dropped by the building's height where it leaves the roof.
- The first sheet shows it at 128 on a roof of six rows. The roofs' kit sheet (M3) shows it
  beside 160.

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
  two periods, planted 55% of the time; 28 street trees a city at a block of 12 (23 to 34,
  `j2_block12_rows4.out.txt`) where there are 27 today (23 to 33, `j2_block8.out.txt`).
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

## 4. Every timing and reach the city's size sets

The player: "well timings and noise etc need to be scaled, too" (inbox #2361 in sunny-dolphin).
Nothing is kept by default. A number is kept only where it is tied to a person or a vehicle, whose
sizes and speeds do not change, and the tables say which.

### 4.1 The factors

`j1_numbers.py` section 1.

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
game, mark to task to calm to home, at a block of 8 and of 12 with nothing else changed. Five of
the six days finished (day 12 on one seed reached no calm area at either size), and those five
together took 1.06 times as long at a block of 12 (492 s against 462), one by one 0.72 to 1.78
times, each pair in a different city: too few to set a clock by. Where the mark and the task are,
and the wait in the calm area, are not lengths of the lattice. So the clock gets no factor from
the period: it is measured (4.2, T1).

### 4.2 What moves

| Number (main's value) | Factor | Becomes | Measured effect |
|---|---|---|---|
| The day's clock (`Tuning.DAY_LENGTH_SECONDS` 210, `CURFEW_DAY_LENGTH_SECONDS` 180) | measured; the period's 4/3 at most | set in T1 so that the walked days take the share of the clock they take today, on the sum over days 6 to 14 and three seeds, leaving out a day that does not finish on both lattices | the five walked days of `j4` are 1.06 times as long in sum. By arithmetic on `p6`'s medians a day walked well (out, calm, back) is 41.9 s today, 48.7 s at a block of 12 with nothing moved (1.16) and 53.2 s with the calm rate moved (1.27) |
| The sleep meter's rate on a street (`Tuning.SLEEPINESS_GAIN_WALKING` 0.42 a second) | the clock's, inverted | 0.42 x 210 / the new clock (0.315 at 280) | a whole day of street alone reaches 88% of the meter, as its comment and `tests/test_meters.gd` hold it; at a clock of 280 with this kept it reaches 118% |
| The calm zone's multiplier (`Tuning.SLEEPINESS_CALM_ZONE_MULTIPLIER` 21) | to the zone | the calm rate 6.30 a second: 15 at a street rate of 0.42, 20 at 0.315 | a zone fills in 15.9 s against 15.0 s to cross it: 1.06 laps (1.05 today); a block 1.34 (1.44); a strip 1.04 (1.05). Unmoved: 0.76 laps, one walk across fills the meter and three checks of `tests/test_generator.gd` fail. The calm rate goes from 8.82 to 6.30 a second, the zone's 1.39 |
| The bar's fall while walking (`Tuning.EXCITEMENT_DECAY_WALKING` 6.0 a second) | to the period | 5.1, **in T3 with the reaches of 4.4 and never alone** | a period of quiet street gives back 18.7 points (18.5 today); unmoved, 24.5. The bar's net fall on a quiet street is 2.9 a second where it is 3.8: a full bar empties in 34 s where it takes 26 (its comment: 85 s "reads as a bar that is not moving"). **Alone, the fall makes the protest a wall**: a row's role is worked out from the fall (below), and the protest's cost through its middle goes from 46.4 to 51.7 against the line at 48; a pass by the man who shouts costs 28% more and one by the street musician 30%. With 4.4's scaled rows the protest is 47.2 and no row changes its role. A row that is kept costs 0.9 points more for each second inside it: the dog walker 42.7 to 44.7. At three quarters, 4.5, the bar takes 43 s and a period gives back 14.8, less than today |
| The crowd's people (`Tuning.CROWD_PEDESTRIANS_PER_ACT` 200, 150, 42, 70) | 0.76 | 152, 114, 32, 53 | the same people on each px of street: the crowd is a population of the box round her, and the box holds 0.76 of the street. Unmoved, the sidewalks are 1.32 times as full and the quiet street's floor rises |
| The crowd's cars (`Tuning.CROWD_CARS_PER_ACT` 34, 26, 8, 16) | measured | at G and at H | the signed plan measures the traffic at G and at H, where a car becomes its real length; this plan adds no factor |
| The beat of the man who shouts and of the chatting mother (8 tiles each way, on their catalogue rows) | 1.5 | 12 tiles | from a sidewalk tile a beat of 8 passes a junction or a side route 100% of the time on a block of 8 and 73% on 12; a beat of 12 passes one 100% again (`j2`, 196,560 beats). One way takes 12.8 s where it takes 8.5 |
| The routes of what walks or drives a round: the dog walker 30 tiles, the police patrol 40, the unmarked van 50, the army column 50, a route with no length written 24 (`RouteSpec.DEFAULT_TILES`) | 4/3 | 40, 54, 68, 68, 32 | each covers the periods it covers today: 2.14, 2.86, 3.57, 3.57, 1.71 (kept, they cover 1.62, 2.16, 2.70, 2.70, 1.30) |
| The patrol car's reach from her door on the night of the raid (`ResistanceHappenings.RAID_PATROL_REACH_TILES` 7) | by formula | half her block and half the street it ends at, 9.5 tiles | to the middle of the junction at either end of her block, as today |
| How far a crossing is looked for by the hints (`NearestCrossing.SEARCH_TILES` 10) | 4/3 | 14 | a crossing is at most half a period off: 7 tiles today, 9.5 |
| The least walk from her door to a park (`CityGenerator.MIN_HOME_TO_PARK_TILES` 30) | 4/3 | 40 | 2.14 periods of walking, as today; 13.9 s where it is 10.4 |
| The plaza in a shops' block (`CityGenerator.SQUARE_SIZE_TILES` 4) | 1.5 | 6 | half the block's side, as today |
| The apartment court (`CityGenerator.APARTMENT_COURT_TILES` 10) | to the mass | 14 | crossed in 6.9 s against 7.9 s to fill, where its comment holds 4.9 against 5.7; eight rows of building each side |
| The lights' cycle (by `Tuning.signal_cycle_seconds()`) | follows | 21.9 s from 17.1 | her longest wait to cross the main road 14.9 s from 10.1: 2.3 periods of walking from 2.1. At a wave of two blocks the cycle is 14.6 s and the main road's green 38% of it, from 47%. Measured at both at the flip |
| A noise that carries across the street (14 catalogue rows) | 4/3 on the radii, about 0.8 on the peak, 4/3 on the telegraph where it is a walk out of the field | 4.4 | 4.4; waits on the player's answer |
| What reads the lattice by formula: where a task is put from its mark (`NEAR_THE_MARK`), a leg of a walk-on (`WayOn.LEG_TILES`), the draw band (`EVENT_DRAW_AHEAD`), the trees' pits, a walker's look ahead, the outside's depth, a closure's rectangle | follows | | nothing is written; each is re-read in A, where the lattice becomes one object |
| What is written by hand against a street of six tiles: how wide a street the hints ask about (`OpenStreet.ACROSS_TILES` 6), how many tiles make a junction's box on the route's line (`RouteLine._BOX_TILES` 8) | from the lattice | 6 or 7; the box's own count | found by A's check that no reader holds a width of its own; named here because neither reads `Tuning` today |
| The lesson's dog walker, sent seven tiles short of the street's end (`LESSON_WALKER_SEND_TILES`) | re-measured | | its record's own measurement, taken on the new street at the flip; the tutorial's other updates come after this entry (inbox #2356 in woolly-elk) |

**What the bar's fall is held against.** The fall is not a free number: four lines in the code and
two in its tests read it, and a value of T3 is checked against each (`r3_checks.out.txt`,
`r4_checks.out.txt`).

- **The wall line** (`EventScheduler.WALL_WORTH_OF_COST`, 48 points): a row whose cost through its
  middle (`EventDef.walk_through_cost()`: its mean emission on that line less the fall, over the
  time the crossing takes) is 48 or more is a wall, and `EventScheduler.role_for()` takes a wall
  off every route. The protest is where a resistance task sends her, and its row's comment says "a
  protest off the corridor is a task she cannot reach".
- **The far lane** (`EventDef._THE_FAR_LANE`, 32 px): a standing row whose loud reach
  (`EventDef.line_reach()`, the distance at which its peak emission crosses the fall) is 32 px or
  more leaves no line along a sidewalk and is a wall. The food cart's is 29.9 px today and 31.4
  at a fall of 5.1; it crosses at a fall of 4.7.
- **The way across** (`EventDef.WAY_ACROSS_REACH_BOUND`, 112 px, from a sidewalk's curb to the
  middle of the column against the buildings across the street): `EventDef.validate()` refuses on
  load a row slower than she walks that comes down her sidewalk with a loud reach of 112 or more.
  The dog walker's is 97.5 px today and 98.6 at 5.1.
- **The hints** (`SeenThings`): a thing is one whose noise reaches her where its peak emission at
  the far lane of her own sidewalk is over the fall, so a row whose peak is under the fall is
  never one. The poster crews' peak is 5.0, so a fall under 5.0 makes them loud, and by the far
  lane a wall (a loud reach of 48 px at a fall of 4.75).

- **Running past** (`tests/test_events_costs.gd`): running through a row costs more than walking
  through it, for every row but the crash of two cars. A row crosses where its mean emission on the
  line passes 29.6 a second at a fall of 6.0, and 27.6 at 5.1. The loose dog's is 28.8, and its
  row's comment says so: 39 "is the loudest this field gets before that flips". **T3 takes its peak
  from 39 to 37**, at which the mean is 27.3 and the cost through the middle 67.6 (69.3 today).
- **The cyclist's pass** (the same suite): pinned at 16.0 points, within 0.1. At 5.1 it is 17.8.
  **T3 takes his peak from 18 to about 16.8**, which gives 16.0 again.

So 5.1 has 0.1 points of room over the poster crews and 0.6 px under the food cart's lane. **A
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
| The courts (`CityGenerator.COURTYARD_SIZE_TILES` 4) | the row rule: four rows of building stand north and south of a court in a block of 12 (3.3) |
| Her doorstep (2 by 2 tiles), a monument's footing (2 by 2), an alley (two tiles) | a door's bay; a statue's base; a way for people on foot, 2.6 m at K |
| The raid's vans, three tiles from her door (`RAID_VAN_OFFSET_TILES`) | a van's length beside a doorstep one bay wide; read again in I against the footprint |
| The room kept round a checkpoint's door (`CHECKPOINT_EVENT_GAP` 176 px) | the gate's own field (120 px), which 4.4 keeps |
| The crane's strip over a block (`RoadClosure.CRANE_REACH_TILES` 7) | the width of its tower's picture, a machine's; from the kit's table once it is modelled |
| The radii of a row that makes no noise, stops short of the far sidewalk, or is sent at her | 4.4 |
| The six sidewalk locations and three sections of a street (`StreetLocations.SECTION_ENDS`, thirds) | shares of a street's length, so they follow; "the overall placement logic will still stay the same" (inbox #2336 in amber-lemur). The declared table of what a day places is not touched |

### 4.4 How far noise carries

**The player's word answers whether noise scales: it does** (inbox #2361 in sunny-dolphin).
**Decided: a noise that already carries across the street carries 4/3 as far, at a pass's cost
kept; a noise that stops short of the far sidewalk keeps stopping short. That narrows
their word for 28 of the 42 rows that make noise: the 20 that stop short, and 8 that carry across
and are kept for a reason of their own (the "Kept" bullet below). So it is asked
(`noise-on-longer-blocks`, section 7), and the pull request that changes noise (T3) is not built
before the answer.**

- **Why the two halves pull apart.** The blocks grow by half and the street she crosses does not:
  its width is the vehicles' ("the road needs only be so large to fit the footprint of the cars
  next to each other + plus the yellow line", inbox #2336 in amber-lemur). From the middle of her
  sidewalk the middle of the far one is 128 px on a street across, as today. And the far sidewalk
  is the way round a thing: "all obstacles should be routable around by eg crossing to the other
  side of the street" (PLAYTEST-69). A reach that stops short of the far sidewalk is therefore
  tied to a vehicle's size, the one reason this section allows for keeping a number. A noise that
  already carries across has no such tie.
- **The game holds the same line on load.** The way-across bound of 4.2 (112 px) is what a slow
  walker on her sidewalk must stay under, "so that the far column is out of its reach from every
  line of hers" (its comment in `event_def.gd`). The dog walker at 4/3 has a loud reach of 130 px
  and is refused.
- **Of the catalogue's 63 rows 42 make noise.** 22 of them reach the middle of the far sidewalk
  today and 20 stop short; at 4/3, 11 of those 20 would reach it (`r2_noise.out.txt` section 3).
- **Scaled**, the 14 rows that sound at a place or along a street and reach the far sidewalk's
  middle today: the man who shouts, the street musician, the leaf blower, the ice cream truck,
  the loudspeaker, the curfew's announcement, the protest, the police patrol, the army column,
  the unmarked van, the night raid, the fire truck, the firefight, the truck backing in. Outer
  radius, a leaf blower's core reach and inner radius x4/3; the inner radius is kept where the
  core ends the day (the firefight, the truck backing in), since that is a body's.
- **The peak comes down so that a pass costs what it costs today**: about x0.8, set row by row
  from "The pass" at 20 px in `docs/COSTS.md`. No row changes its role (section 6).
- **The telegraph follows where it is a walk out of the field**:
  `Tuning.required_telegraph_time()` is that distance over her walk, and `EventDef.validate()`
  refuses a row that warns for less. It also stretches the distance for a row that moves and
  doubles it where the core ends the day (`r4_checks.out.txt` section 3). At 4/3
  eleven of the 14 owe more than they warn for (what each warns for today in brackets): the street
  musician 2.10 s (1.7), the leaf blower 2.10 (1.8), the ice cream truck 2.78 (2.2), the curfew's
  announcement 2.39 (2.0), the police patrol 2.40 (1.97), the unmarked van 4.90 (4.4), the night
  raid 3.77 (3.0), the protest 3.33 (2.6), the army column 5.72 (4.43), the truck backing in 4.07
  (3.0) and the firefight 9.01 (6.5). The man who shouts owes 2.54 and warns for 2.6, and the
  loudspeaker 2.39 and 3.0: theirs stand. The fire truck is warned of before it exists and owes a flat second, which
  stands.
- **Kept**: a noise that stops short of the far sidewalk (the dog walker 105 px, the
  schoolchildren 120, the poster crew 110, the cyclist 90 and the rest), because crossing the
  street is the way round it; what is sent at her or chases her (the loose dog, the pigeons, the
  chases, the robber), tied to the screen and a person's reaction; day 14's explosion, a scene of
  its own; every row that makes no noise. Two of the kept, the loose dog and the cyclist, keep
  their reach and lose a little of their peak, for the two lines of 4.2.
- **Measured effect** (arithmetic on a standing disc, a pulsing row at its mean,
  `r2_noise.out.txt` section 4; the cost table is the measurement): the man who shouts covers 95%
  of a period (94% today, 71% with his radius kept), the street musician 86% (85%, 64%). A pass
  at 20 px costs 13.7 points past the man who shouts (14.5 today) and 11.4 past the musician
  (12.1). With the radii kept and the fall alone moved they cost 18.6 and 15.8.
- **What it costs: the far sidewalk gets dearer.** Past the man who shouts it costs 6.1 points
  where it costs 1.2 (4.5 with his radius kept, since the slower fall is most of it); past the
  musician 3.4 where the bar falls by 1.5 today. The curfew's announcement, a wall that does not
  pulse, rises most: 53 where it is 33. T3 prints this column for every scaled row beside today's.
- **Placement** is measured with it (`tests/probes/placement_rows.gd`, main and branch): a wider
  field is refused more ground by a route's junctions, a calm area's inside and a region's doors
  (`MastSites` reads the loudspeaker's own reach, and all six masts must still find a place). A
  beat of 12 tiles (384 px one way) is longer than the scaled loud reach of the man who shouts
  (242 px), as today's 256 is than his 183; whether his places still pass the rule that a beat
  leaves her an opening (`PacingOpeningRule`) is part of that measurement.
- **A street running up**: the two silent vans and the playground stop short of its far sidewalk
  (160 px) and cost nothing either way; the loose dog is sent at her. The truck backing in stands
  on no other kind of street: its field's place is 176 px from the far sidewalk's middle on the wide
  road, its reach 175 today and 233 scaled, so scaled it still carries across. Nothing is lost
  there.
- **A parked vehicle's field** keeps its point and its place, as the signed plan's 4.2 has it;
  its radii are this section's (the ice cream truck, the truck backing in and the night raid's
  vans are scaled, the silent vans have nothing to scale).
- **Weighed and not offered**: a field stretched along its street, longer along the block and no
  wider across it, would keep both of the player's words for every row. A field has no street at
  a junction, on a square or in a park, where the protest, the street musician and the
  loudspeakers stand, and a field's shape is the player's own design (an ellipse by a thing's
  speed).
- **The noise pass after the sizes stays the player's** ("we can figure that out once we decide
  on the right sizes", inbox #2336 in amber-lemur): inbox #2361 says noise scales, not that their
  pass is done. The signed plan's list for it stands (its section 7).

### 4.5 Where each is measured

- **B2** (the generator on a fixture of 12): the cuts, the plaza at 6, the apartment court at 14,
  the walk to a park at 40, over the generator's seeds; `j2` ran with the last three at main's 4,
  10 and 30.
- **G, the flip**: the calm multiplier and the beats, since its own tests need them; the lights at
  a wave of two and three; what a day places (`tests/probes/placement_cells.gd`,
  `placement_rows.gd`), as signed. G sets the multiplier to 15, the calm rate of 6.30 a second at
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
| **0** | the sheet of section 10 | its evidence folder | nothing | nothing in play |
| **A to F** | as signed | as signed | as signed | as signed |
| **B2** | **every lot holds a floor and a roof**: the cuts of 3.3 over the one number, the front yard's own kind, and the plaza, the apartment court and the park's distance of 4.2 answered from the lattice the generator is handed. `MIN_BUILDING_ROWS` stays 2 until G: at 2 and a block of 8 every seed's city is what it is today (the fingerprints of `tests/probes/no_one_tile_buildings.gd`); tested at 4 on the fixture of 12 | `src/city/city_generator.gd`, `city_map.gd`, `block_layout.gd`; `tests/test_generator.gd`, `test_home_block.gd`, `test_blocks.gd` | B | nothing |
| **L** | **one object owns a front's grid** (`FrontGrid`), one tile a bay and a floor for now. Every reader of 3.8's first list asks it | `src/city/building.gd`, `building_facade.gd`, `city_fronts.gd`, `city.gd`, `poster_walls.gd`, `roof_shadows.gd`; `src/events/simulation/event_instance.gd`, `views/fire_look.gd`, `views/building_fire.gd`, `views/spread_look.gd`, `views/event_pictures.gd`; `src/routes/road_closure.gd` | A | nothing |
| **G** | **the flip**, as signed, and the lattice's numbers change once: the road three tiles on a street up, the block 12, the least rows 4; with them the calm multiplier 15 and the beats of 12, which the suites ask for; saves and recipes once | as signed, and `src/autoload/tuning.gd`, `game_save.gd` (format 4), `src/city/city_generator.gd` (the one number), `src/events/data/event_catalogue.gd` (two beats), `src/events/simulation/event_director.gd` (the lesson walker's distance), the recipes by a script, `docs/CITY.md`, `docs/COSTS.md` | F, B2, the player's answer to `sidewalk-two-or-three-tiles` on the sheet of 0 | wide roads up the screen, longer blocks, a larger map; for this pull request today's fronts on larger lots and small cars on wide roads |
| **H** | the crowd's cars at real size, as signed | as signed | G | as signed |
| **T1** | **the day's clock and the sleep meter** (4.5) | `src/autoload/tuning.gd`, `tests/test_meters.gd` | G | a day as long as its walks ask |
| **T2** | **the crowd's people** on each length of street | `src/autoload/tuning.gd`; measured by `tests/crowd_rig.gd` | G, H | sidewalks as full as today's |
| **I, J, K** | as signed, with the rule of 3.4 in I | as signed | as signed | as signed |
| **T4** | **a length along the city covers the periods it covers today**: the routes, the patrol car's reach on the night of the raid, the hints' search for a crossing | `src/events/data/event_catalogue.gd`, `parts/route_spec.gd`, `src/resistance/happenings.gd`, `src/player/hints/nearest_crossing.gd` | G | a patrol that covers its blocks |
| **T3** | **noise**: the bar's fall, the reaches, peaks and telegraphs of 4.4, and the two peaks of 4.2 | `src/autoload/tuning.gd`, `src/events/data/event_catalogue.gd`, `docs/COSTS.md` | K, T2, T4, the player's answer to `noise-on-longer-blocks` | noise that fills a block as it does today |
| **M1 to M4** | **the kit, a family each**: M1 the script, the camera, the table (`CityKit`) and the fronts with their doors, shops, states, fire escapes, posters and front yards; M2 the ground; M3 roofs, towers and their outlines; M4 furniture and the one-of-a-kind buildings. Four building pull requests; each family is shown on the one gathering pull request with every part beside today's, where the player decides one by one (**illustrated-png**) | a direct PNG family under `art/illustrated/` and its evidence folder; nothing in `src/` but the generated table | 0; M2 to M4 after M1 | nothing in play |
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
  - T3 last, the one step that waits on an answer, so that nothing stands behind it. Until it, the
    longer blocks give back more calm than today's, which makes a day easier and breaks nothing.
  - T4 waits only on G. It moves up where I, J or K is waiting for a model.
- **No release is cut from G until T3, T4 and K are in**: between them the city is large and its
  day is not yet set.
- **What stays small in between**: the fronts from G to N (floors of 32 px on blocks of 12), and
  the vehicles from G to H. Each pull request says so.
- **The sidewalk things** follow K in velvet-magpie's entry (3.8), and the player's noise pass and
  the camera follow as signed.
- **The camera is asked for nothing** and is handed these facts: a screen shows 1.05 by 0.62
  periods at a block of 12, and its lead is the number that `Tuning.OUT_OF_SIGHT` and nine readers
  rest on (`p10`). The flip does not wait for it.
- **Changing the block's size after the flip** costs a save and the recipes again; before it, one
  constant and the fixture's runs.

## 6. Checks that hold

Each is a relation a test holds on both lattices, not a setting restated:

- no building lot is under four rows deep, and a front yard is no building (the generator's
  suite, over its seeds);
- until the flip every seed's city is what it is today (the fingerprints of
  `tests/probes/no_one_tile_buildings.gd`, B2);
- a calm zone is not filled by one walk across it, and a block and a zone cost about the same a
  walk (`tests/test_generator.gd`, already there);
- a whole day of street alone stays under a full meter (`tests/test_meters.gd`, already there);
- a parked vehicle that blocks leaves no gap of 28 px on either side of it, on both kinds of
  street, and no outcome of the rule turns when the curb's line moves by a pixel
  (`tests/test_sidewalk_is_shut.gd`);
- a pacing beat reaches a junction or a side route from every tile it can start on;
- **no row of the catalogue changes its role (`EventScheduler.role_for()`) between main and T3**:
  the dog walker and the protest stay friction, the leaf blower stays a wall
  (`tests/test_events_catalogue.gd` holds the protest's relation today). The line of 48 is not
  moved to keep a row on its side. It is set by the dog walker under it and the leaf blower over
  it, and is re-derived only if the measured cost table moves one of those two across it, as the
  **balance** skill asks of a rate that moves (`references/route-costs.md`); at the start values
  they stand at 44.7 and 54.8, and it stays 48;
- **no row's loud reach crosses the far lane's 32 px or the way across's 112 px between main and
  T3, and no row's peak crosses the fall** (4.2);
- running through a row costs more than walking through it for every row but the crash, and the
  cyclist's pass stays 16.0 (`tests/test_events_costs.gd`, already there), with no name added to
  the suite's list of exceptions (4.2);
- every scaled row's telegraph covers its walk out of its field (`EventDef.validate()`, on load),
  and the events' stream (`Tuning.EVENT_STREAM_RADIUS`, 900 px) stays wider than the widest
  forward reach (the fire truck's, 731 px);
- a roof part's picture stays inside its lot, and its foot's cells are the ones the layout
  reserved;
- every front's reader gets bays and floors from `FrontGrid`, and none multiplies a tile itself;
- no reader of a street's width holds a number of its own (A's check).

## 7. For the player

Two questions. The first blocks the flip, since changing the sidewalk after it drops saved runs
again. The second blocks one pull request, since its pick builds less than their word. Both were
searched in the playtests and the records before they were written (sidewalk, tile, three, wide,
margin; noise, reach, the other side of the street), and each Context carries the closest of the
player's words found.

### sidewalk-two-or-three-tiles

- **Question:** does the sidewalk stay two tiles wide, the width a real-size van shuts, or become
  three as in your sketch? (blocks the step that changes the streets and blocks in the game;
  nothing before it waits)
- **Context:**
  - **The picture** shows both on the same corner, with a delivery van and her beside it.
  - **Your sketch:** "although we could change the relative size of tiles. sidewalk and road
    become three tiles and everything scales so that the relative size stays the same"
    (inbox #2348 in woolly-elk). You then chose the city drawn bigger round the people. The other
    choice on offer, which you did not take, was the finer grid with three tiles a sidewalk.
    Neither says how wide the sidewalk is in the bigger city.
  - **Your rule:** "for a van to block the sidewalk it will need to block the whole sidewalk.
    plus a tiny margin that is not enough to walk past? that's kind of the size of sidewalk we
    need to aim for" (inbox #2336 in amber-lemur).
  - **Your yes** to the street plan with sidewalks as wide as today: "I like the plan. let's see
    it" (inbox #2336 in amber-lemur), said before the city's scale came up.
  - **They pull apart** because the vans and she keep their sizes: a van covers 32 px of the
    sidewalk's depth on a street running across the screen, and she needs 28 to pass.
  - **Option 1, two tiles (64 px, as today).** A parked van shuts its sidewalk on every street.
    Both sidewalks stay on the screen as she walks along. The houses grow to twice their height
    and the sidewalk does not, so a street looks narrower between its houses than today.
  - **Option 2, three tiles (96 px).** The sidewalk grows with the houses. A van in its middle
    leaves 32 px on each side on a street running across, so she walks past it there and it no
    longer blocks. A street running across is 256 px of the screen's 360, and almost a third of
    the other sidewalk is off the screen unless the camera moves toward the street's middle.
    Seeing both sides in full is what you called the main test.
  - **Option 3, two and a half tiles (80 px).** A van still shuts it, 24 px on each side. The
    curb falls in the middle of a tile, which the walking grid, the lanes and the route search
    each need a rule for. It is not on the picture.
  - **The road is not asked:** you said two cars and the yellow line, no margin.
  - **Changing it later** costs the new city's measurements again; after the streets have
    changed in the game it also drops saved runs once more.
  - **My pick:** option 1. It keeps your rule about the van, and the houses, shops and blocks
    still grow round the people.
  - **You:** 
  - **Me:** 

### noise-on-longer-blocks

- **Question:** does every noise carry further on the longer blocks, or only those that already
  carry across the street? (blocks the step that changes noise; nothing else waits)
- **Context:**
  - **Your words:** "well timings and noise etc need to be scaled, too"
    (inbox #2361 in sunny-dolphin). And earlier: "all obstacles should be routable around by eg
    crossing to the other side of the street" (PLAYTEST-69).
  - **They pull apart** because the blocks grow by half and the street she crosses does not: its
    width comes from the vehicles. A noise that carries a third further reaches the other
    sidewalk more often.
  - **Today** 42 things in the game make noise. 22 are heard in the middle of the other sidewalk
    (the man who shouts on his beat, the street musician, the man with the leaf blower, the
    loudspeakers on their masts, the fire truck). 20 are not (the man walking his dog on her
    sidewalk, the schoolchildren who run down it, the crew pasting posters, the cyclist).
  - **Option 1, what carries across the street today carries a third further; everything else
    keeps its reach.** That is what stops short of the other sidewalk, and also what runs at her
    or chases her, the pigeons and the last day's explosion. The man who shouts fills as much
    of a block as today, and walking past him costs about what it does today (13.7 points of
    the bar's 100, where it is 14.5). The man walking his dog is still passed for free from the
    other sidewalk. Passing the man who shouts from there costs about 6 points where it costs 1.
    What keeps its reach costs a little more to pass, about 2 points for the man walking his dog,
    because the bar falls more slowly on the longer blocks.
  - **Option 2, every noise carries a third further.** For 11 more things, the man walking his
    dog among them, the other sidewalk is no longer out of earshot, and the game's own check
    that it is out of a slow walker's reach has to go for him.
  - **Option 3, no noise carries further.** Only the quiet between two noises grows. A block has
    more silent sidewalk than today, and each pass costs about 3 to 7 points more, because
    the bar falls more slowly on the longer blocks: the man who shouts 18.6 where he costs 14.5, a
    police car on patrol 9.3 where it costs 5.7, the unmarked van 10.3 where it costs 5.4. The
    protest, where a resistance task sends her, is made a little quieter so that it stays on her
    routes.
  - **Changing it later** costs one table of numbers and its measurement; no city and no save
    changes.
  - **My pick:** option 1. It scales noise as you asked wherever crossing the street is not what
    saves her.
  - **You:** 
  - **Me:** 

**Told with the first sheet, not asked** (each is built on the pick, shown as planned, and theirs
to overturn on sight; an alternative is shown on the kit sheet named, before anything is built on
it):

- the block is 12 tiles, their one and a half (two tiles to three) applied to the block of 8, a
  reading; the sheet shows whole screens at 10, 12 and 16, and the flip is not built before they
  have seen it;
- a building casts the one tile of shadow they asked for; the towers cast their own outlines
  (shadows by height on M3's sheet);
- the water tower is about half its true size, 128 px (beside 160 on M3's sheet);
- a door's opening is 54 px with its leaf at 48; a walker reads smaller at it than the parents,
  as beside them today;
- a street tree is a newly planted one, and trees stay as rare as they are (a tree of 5 m on M4's
  sheet);
- the two pieces beside her door become walled front yards, which reads "no building shall be
  only one tile high" as kept, since a yard is no building;
- the day's clock and the meters' rates move with the city, by what the walked days measure.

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

Each folder's `README.md` says how its probes were run. `j1_numbers.out.txt` section 2 still
prints the first draft's figures for noise (a pass taken as the cost through the middle, and rows
counted whether or not they make noise); section 4.4 rests on the three later probes and not on it.
`r3_checks.out.txt` section 4 leaves out the stretch and the double that `r4_checks.py` adds.

## 9. Not measured

- **Streets of seven tiles**: every Godot probe ran on main's streets of six; the lattice of
  seven and six exists as a fixture only after A.
- **The row rule with the plaza at 6, the apartment court at 14 and the park at 40 tiles**: `j2`
  ran with main's 4, 10 and 30. B2 measures them. That the rule at 2 leaves every city as it is
  has not been run either; the fingerprints are B2's check.
- **Noise**: section 4.4's figures are arithmetic on the cost table over a standing disc, a
  pulsing row at its mean. No pass was walked, no day was placed, and no thought of the hints was
  read with the scaled rows. T3 measures them.
- **The bar over a played day** at the scaled fall and crowd: T2 and T3.
- **What a day places** on the new lattice, and the traffic: at G and H, as signed.
- **Nothing of the kit is rendered.** The sizes of the door, the tower and the tree are measured
  as boxes against the people's pictures; the first sheet is where they are seen.
- **The walked days** are five finished days on two seeds, not the nine days on three of the
  probe they copy; they ran on main's generator at a block of 12 without the row rule and with no
  rate moved, and under `--invincible`, which freezes the bar. They say how long a day's walks
  are, not whether she wins it.

## 10. The first step

**One sheet of four pictures. Its mechanism: the scale of the city is seen before it is built.**
It is drawing, which the model table gives to Opus. No game code and no file under `art/`. It goes
to the player in a pull request of evidence,
`docs/evidence/sandy-penguin-the-corner-at-peoples-scale-<date>/`: `corner.py` (Blender, no
window), `sheet.py` (the composer), the sheet, its README with the commands. The question
`sidewalk-two-or-three-tiles` goes on the board with it; `noise-on-longer-blocks` needs no picture
and goes up at once.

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
the door. **What it shows as planned, with the alternative on a kit sheet**: the tower at 128 and
160 (M3), the shadow by height (M3), the tree of 5 m (M4), her front yards (M1). A to F, B2 and L
do not wait for it: none of them depends on an answer, and the fixture they are tested on takes
its block and its sidewalk as numbers. The flip waits for it, and so does M1.

## 11. What this replaces in the signed plan

The signed plan is `docs/todo/2026-12-14-golden-pelican/plan.md`. Whatever of it is not named here
stands: the lattice as one object, odd widths in the generator, the route search's cells as bands,
the lanes and turns, the horn from the nose, the vehicles' footprints, the fairness relations, the
question `backing-truck-across` with its second option corrected (the table's last row). **The
signed plan's own text carries that correction.**

| The signed plan | Here |
|---|---|
| Section 1, "The map is 172 by 160 tiles" | 216 by 204 tiles: 11 blocks of 12 with streets of 7 across the map and of 6 down it. A junction box stays 7 by 6 |
| Section 1, "No noise number moves"; section 2's row "no noise number moves; section 7 lists what the noise pass will touch"; section 7, "Noise: nothing moves." | section 4 here, after the player's later word (inbox #2361 in sunny-dolphin): the bar's fall and 14 rows' reaches move in T3. The signed section 7's list for the player's noise pass stands |
| Section 1, "Eleven pull requests, A to K" | A to K stand; this plan adds 0, B2, L, T1 to T4, M1 to M4, N, O, P, R1 and R2 (section 5). Saved runs are still dropped once, at G |
| Section 2's row "The sidewalk a van blocks whole: Sidewalk 64 everywhere" | stands as the pick; it is asked on the first sheet (`sidewalk-two-or-three-tiles`), and G waits for the answer |
| Section 3.1, "`BLOCK_SIZE` 8" and "the period per axis (15 tiles across the map, 14 down it)" | 12 from G on; 19 and 18 |
| Section 3.3, "The lights' cycle is built along the main road (a block and a street running across, 448 px) and does not move" | the stretch is 576 px, so the cycle follows to 21.9 s from 17.1; G measures it at a wave of two blocks and of three (4.2) |
| Section 3.5, "4.7 for a block and its street on a street running across (6.8 today), 6.3 on one running up" | a period is longer, so by the same arithmetic a lane holds 5.9 and 8.1 real-size cars; "the car count is not changed" stands, and H measures |
| Section 4.2, "The field keeps its shape (a point) and its radii" | the shape and the place stand; the radii of the ice cream truck, the truck backing in and the night raid's vans are T3's (4.4) |
| Section 1, "at the curb where that leaves under 28 to the house, otherwise in the middle of the sidewalk" | at the curb when that leaves 20 px or less, otherwise centered (3.4) |
| Section 3.1, third rule, `Tuning.EVENT_DRAW_AHEAD` "keeps today's value" | it follows the lattice, one period, the longer of the two: 608 px from G (4.2) |
| Section 9, Events, "no field moves" | stands for A to K; T3 moves 14 rows' fields and their warnings (4.4) |
| Section 5.1, rule 1, "if that leaves under 28 to the house, otherwise in the middle" | at the curb when that leaves 20 px or less, otherwise centered (3.4) |
| Section 5.2, the rows "Riot van" and "Moving van" on a street running across, "by its measure (5.3)" | centered if under 44 px deep as seen (3.4) |
| Section 5.3, "A footprint up to 36 deep as seen on a street running across ... is centered there; a wider one stands at the curb" | one under 44 deep is centered (3.4) |
| Section 5.4, the suite | one check added: no outcome turns when the curb's line moves by a pixel |
| Section 8, row B | stands; B2 follows it with the cuts of 3.3 |
| Section 8, row G | stands, and carries the block of 12, the least rows of 4, the calm multiplier and the beats (section 5) |
| Section 8, row I | stands, with the rule of 3.4 |
| Section 9, "No building one tile high" | no lot under four rows deep from G on (3.3, section 6) |
| Section 13, "Whether a seed's lots are the same after the flip" | they are not, since the blocks change; until the flip they are, and B2 holds it |
| Section 11, `backing-truck-across`, option 2, "It stands on half the streets it does today" | as signed that was wrong, and the signed plan is corrected: the truck stands only on streets running up the screen, since its row asks for a wall to its east or west (`RowGround._wants_this_side()`, for `AGAINST_THE_BUILDING`). Option 2 keeps none of its places. The same holds wherever that plan gives the truck a street running across, which it never stands on: 4.2 (the field's exception, the nearest approach of 38.7), 5.2 (its row), section 11 (71 px shown, 7 inside the front) and the told list (7 px before she touches its side). Its figures on a street running up stand: 110 px long, 47 inside the front, its core reaching 16 px past its side |

## 12. Still disagreed

Nothing. The points open after round 2 were settled in rounds 3 and 4 (`discussion/r3-fable.md`,
`discussion/r4-opus.md`):

- how far noise carries: what carries across the street today carries 4/3 as far, what stops short
  keeps stopping short, and the player is asked (4.4, section 7);
- the bar's fall moves only with the noise, with every row's role held (4.2, section 6);
- the door's leaf has its head at 48 px (3.6);
- the sidewalk question's wording, and the flip waiting for its answer (section 7);
- the first sheet is four pictures, and the steps are cut one mechanism each with their files
  (sections 5 and 10);
- the order inside the vehicles' line after the flip: the crowd's cars at real size first, the
  noise last (section 5).
