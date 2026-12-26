# The streets the player chose, on tiles that keep their count: the Fable plan (curly-marmot)

A design only; nothing is built. Read against main at d24b86fb8 and the heads of the open pull requests #2414, #2416, #2420 and #2421.
Numbers are from the probes in `fable/` beside this file (`numbers.py`, `tiles_fable_cities.gd`, `sort_reads.py`, each with its output),
or are a setting of main named with its value. Names this plan invents are said to be.

Words: a **street running up** runs north to south on the screen and its width lies across the screen; a **street running across** runs
east to west and its width lies up the screen. A **band** is one strip of a street: a sidewalk or the road. A **junction box** is the
rectangle where two streets cross. A **period** is a block and the street after it. A **footprint** is the box on the ground a vehicle
stands on, round its tires. She needs **28 px** to pass (twice her body's radius of 14).

## 1. The tile and the counts

**The counts stay, and each band gets its width in px.** Every street is two tiles of sidewalk, two of road and two of sidewalk, as
today, and a block is 10 tiles. A tile inside a block is 32 px square. A tile inside a street is as wide across that street as its band
divided by its count:

| | Street running up | Street running across |
|---|---|---|
| Sidewalk, 2 tiles | 80 px, a tile 40 wide | 72 px, a tile 36 deep |
| Road, 2 tiles, a tile a lane | 128 px, a tile 64 wide | 96 px, a tile 48 deep |
| The whole street, 6 tiles | 288 px | 240 px |
| A junction box, 6 by 6 tiles | 288 px wide | 240 px deep |

- **No width moves.** These are the brief's four numbers exactly.
- **A block** is 10 by 10 tiles, 320 by 320 px, as the player decided (inbox #2369 in spotted-lark). Every lot, floor, bay, court and
  park of sandy-penguin's plan is counted in a block's tiles and stays as signed.
- **The map** is 182 by 182 tiles (11 blocks and 12 streets each way), 6,976 by 6,400 px. Today it is 160 by 160 tiles and 5,120 px
  square; the signed plans have 194 by 182 tiles, 6,208 by 5,824 px.
- **No tile is smaller than 32 px in either direction** (32, 36, 40, 48 and 64 occur). The lattice refuses numbers that break this,
  since 32 searches and the rule for how deep a wall shields rest on it (section 3).

**Her walking times**, at her 92 px a second (`numbers.out.txt`, `tiles_fable_cities.out.txt`):

| | Today | Signed plans | Here |
|---|---|---|---|
| A period along a street across | 448 px, 4.87 s | 544 px, 5.91 s | 608 px, 6.61 s |
| A period along a street up | 448 px, 4.87 s | 512 px, 5.57 s | 560 px, 6.09 s |
| Across the road of a street up / of one across | 0.70 / 0.70 s | 1.04 / 0.70 s | 1.39 / 1.04 s |
| Across a whole street up / across | 2.09 / 2.09 s | 2.43 / 2.09 s | 3.13 / 2.61 s |
| A calm zone of two by two blocks, corner to corner | 10.82 s | 13.04 s | 13.90 s |
| Her door to the nearest calm area, median of 40 cities | 44 tiles, 1,408 px, 15.3 s | 52 tiles, 1,664 px, 18.1 s | 49 tiles, 1,902 px, 20.7 s |
| To the second nearest | 18.8 s | 21.9 s | 24.5 s |

A period is 1.30 times today's in the mean and 1.11 times the signed plans'.

## 2. Is a tile that is not square needed?

**No single tile gives these streets, square or not, unless it is tiny.** The four widths are 80 and 128 across the screen and 72 and
96 up it. What was weighed:

| Way | Does it give 80, 128, 72 and 96? | What it costs |
|---|---|---|
| One tile of 32 by 24 px, the pictures' tile | No: 80 is two and a half tiles. It gives them only with the sidewalk at 64 (which the player found very narrow, inbox #2427 in speckled-marmot) or at 96, where 20 px are free on each side of a van, a whole walker's width | A row of 24 px breaks the block: a floor of 64 px is 2.67 rows, a block is 13 rows (312 px) or 14 (336), and every rule sandy-penguin's plan states in rows is decided again. Every one of the 299 reads of the tile's size has to say whether it means a width or a depth |
| The largest one tile that fits, 16 by 24 px | Yes | A sidewalk is 5 tiles on one street and 3 on the other, a road 8 and 4, a block 20 by 13.3. The tile stops being a lane, half a bay and half a floor, and every count in the code and in three signed plans changes, differently in each direction |
| A square tile of another size | Only at 8 px, with 16 times the tiles (872 by 800) and every count four times as large. At 16 px it fits if the sidewalk of a street across is 80 and not 72 | As above, and each later change of a width by eye has to land on a multiple |
| Bands in px over square tiles of 32 that stay where they are | No: a street across is 7.5 tiles, so blocks stop starting on a tile's line, and a curb falls inside a tile | A tile that is half road and half sidewalk: the route search's cells, the tile's type and the lanes all rest on a tile lying in one band |
| **Bands in px, and the tiles' lines move with them (chosen)** | Yes, and any other widths too | Section 3: a tile's size is asked of one object instead of read from a constant |

**Why the last one is the cheapest.** The widths were set by eye, in steps of a few px (64, 72, 80; 48, 54, 60, 72), and a vehicle's
size is still moving. A tile of one size has to be re-counted at every such step; a band in px costs one number. And the counts are
what the code and the plans reason in: a sidewalk is two lanes, a road two, a bay two tiles, a floor two rows. They all stay.

**So a tile in a street is not square, but nobody chooses its shape**: it is 40 by 32 on the sidewalk of a street running up, 32 by 36 on
one running across, 64 by 32 and 32 by 48 on the roads, and in a junction box 40 or 64 wide by 36 or 48 deep. A tile in a block is square.
The look the player liked ("I do like the new rectangle tile version", inbox #2427 in speckled-marmot) is the streets' widths, which
this gives exactly; the tile's own lines are not drawn.

**Why a road is two tiles and not four.** With two, a road's tile is a lane, so a thing placed on a road tile's middle stands in the
middle of its half of the road, as the player asked of every vehicle (inbox #2425 in speckled-marmot); every street stays six tiles,
so what is written for a street of six stays right in tiles; and no tile is under 32 px. With four, a tile on a street across is 24
deep, a lane's line lies on a line between tiles, and the map is 206 tiles. Three gives 42.7 px.

**What the signed plans gain.** Sandy-penguin's probes of a block of 10 all ran on streets of six tiles and name that as their gap.
Here those are the streets that are built: my probe lays the same 40 cities and counts the same 6,226 lots as its `t5`
(`tiles_fable_cities.out.txt`).

## 3. Every reader of a tile's size

`Tuning.TILE_SIZE` (32) is read 299 times in 88 files of `src/` (`sort_reads.py`: by pattern, the unclear ones read one by one; a
builder sorts its own files again). The map's three conversions are called far more often and are right already.

| What the reader asks | Reads | Who answers | What happens to it |
|---|---|---|---|
| Which tile a place is on, where a tile's middle or rectangle is, **through the map** (`WorldMap.world_to_tile()`, `tile_to_world()`, `tile_rect_to_world()`) | 518 calls in `src/`, 1,323 in `tests/` | the map, from its grid | **right already**: they get the new answer |
| The same, **worked out by hand** (a place divided by 32 and floored, a tile's number times 32) | 63 in 27 files; 27 of them in eight files of the crowd (`LaneMover` 10, `WalkerStrategy` 6, `CarStrategy` 4) | the grid, or for a place along or across one street that street's section | moved (W2, W3). `WorldMap`'s own two static conversions, which know no map, go; they have 11 callers |
| A width or a place **across a street**, said in tiles (half a lane, two lanes apart, a sidewalk's middle times 32) | 17 in 12 files | `StreetSection`, in px | moved (W2, W3) |
| The lattice's own answers in px (`StreetSection.width_px()`, `road_px()`, `start_px()`, `end_px()`, `period_px()`; `StreetLattice.sidewalk_px()`, `far_lane_px()`, `widest_street_px()`) | 13 inside the two files; 54 reads of them outside | `StreetSection` | the 13 are rewritten once (W1); the 54 readers are **right already**, except that a sidewalk's width and the distance between its two lanes now differ by direction, so their 7 readers say which street or ask for the one that binds |
| A lane's line and band (`StreetLane`, pull request #2416) | all the crowd's lanes | `StreetSection` | **right already** once #2416 is in: a lane is a record in px |
| **How many tiles cover a reach** (a reach divided by 32, rounded up) | 32 in 19 files | stays | still enough tiles, since no tile is under 32 px |
| **So many tiles along a block or outside the city**, as a length (a block's side, the tunnel's depth, an alley's width, how far ahead her way is drawn) | 27 in 16 files | stays; the four that mean a block's side ask the lattice | a block's tile is 32 |
| **A plain length** of 32 px or a part of it (a step of a search, a slack, how far a body steps aside, the wall's shielding depth) | 80 in 31 files | stays | it never was a tile's index |
| **A picture's or a drawn cell's size** | 36 in 16 files | the grid for the ground (W4); stays for fronts, roofs and shadows, which lie in blocks | the ground's 14 in `GroundLayers` go with W4 and O |
| The building's own grid indoors | 3 | stays | square, 32 |
| In a comment; the constant and three lengths set from it | 24; 4 | | comments are reworded where the code moves |

**Right since golden-pelican's steps A to E**: the lattice is one object and nothing else reads its counts (A); the generator and the
route search's cells count tiles and bands (B, C); a lane is a record in px from its street's edge (D, #2416); what
spans a street takes its length and its places from the section (E, #2414). What those steps could not see is a tile's size itself,
since every band was whole tiles of 32.

**An area and a distance walked.** No read squares the tile's size, so nothing turns tiles into an area in px. A walked length
becomes a count of steps in two places, `Navigator`'s limit on a search and the neighbor's walk home (both are among the 32 above
and stay bounds).
Routes, the route tree, the closures, the generator and the lots count tiles and cells and never px; they are untouched.

**The objects.**

- **`GroundAxis`** (this plan's name; data layer, `src/ground_axis.gd`): where the tiles' lines lie along one axis. It answers the
  tile at a px, a tile's low line, its middle and its size. Two kinds: an even one, every tile 32, and the one a `StreetSection`
  makes for the axis its width lies on, from its counts and its two widths in px.
- **`GroundGrid`** (this plan's name; data layer, `src/ground_grid.gd`): two axes. It answers the tile at a point, a tile's middle, the
  rectangle of a tile or of a rect of tiles, and the tiles a rectangle in px touches. `StreetLattice.grid()` hands out the game's;
  `WorldMap.grid()` answers its lattice's where it has one and an even one where it has none (the building, a rig's open ground),
  in one method of the base class, as azure-elk's plan does for its distance.
- **`StreetLattice`** is made from its four counts and four widths in px (`Tuning`: the sidewalk and the road of each direction), with
  no default. `tools/check_lattice_readers.py` holds that nothing else reads them.
- **No reader multiplies by a size itself**: a new check in `tools/lint.sh` (`tools/check_tile_arithmetic.py`, this plan's name) fails
  a place divided by the tile's size and floored, and a tile's number multiplied by it, outside the grid's files. And a fixture with
  these streets (`tests/lattices.gd`) makes a reader that still converts by hand wrong in every street, as the fixture of seven and
  six tiles did for directions.

**Three things a tile of one size gave for free and this takes away**, each with its remedy:

1. **The engine's tile map draws cells of one size.** The ground's chunks (`SceneryGround`) lay each tile's picture into its
   rectangle themselves (W4). A floor's picture is addressed by its place in px, so a wider tile shows more of the floor and nothing
   is stretched.
2. **A line walked from tile to tile** (`WorldMap`'s clear line and `wall_between()`) steps the grid's lines, not multiples of 32 (W1).
3. **Half a tile is not 16 px everywhere.** A place such as "2.5 tiles across the street" has no meaning in px; `StreetSection`
   answers a sidewalk's middle, the road's middle and a curb in px (W1), and the three readers that multiply one by 32
   (`BodyStance`, `StreetLattice.curb_beside()`, `StreetSpread.by_bands()` of #2414) ask it.

## 4. Distances

**A px costs the same in both directions, as today.** She walks 92 px a second up the screen and across it; the crowd's speeds,
every field, reach and radius are in px and do not change. The camera's tilt is not put into anybody's speed today and is not here.

**A step from tile to tile costs its tiles' size**: 32 px in a block and along a street, 36 or 40 across a sidewalk, 48 or 64 across
a lane. Along a street a period is 16 tiles either way, 608 px along a street across and 560 along one up. So going one block up the
screen is 8% shorter than one block across, because the street she crosses on the way is 240 and not 288. That is what the picture
shows, so it is fair: the time is the px she sees. Today the two are equal; the signed plans have 6%.

- **Lengths written in tiles** (the dog walker's 36, the patrol's 48, the two vans' 60, the beats of 10, a park at least 36 from her
  door, the hints' search of 12) keep sandy-penguin's values. A period is 16 tiles both ways here, so 36 tiles cover 2.25 periods
  either way, where the signed streets of seven and six give 2.12 and 2.25.
- **The day's clock and the sleep meter** are measured by walked days, as signed (T1). Its bound "the period's 1.18 at most" is 1.30.
- **The calm rate** starts at a multiplier of 16 and not 17: a zone takes 13.90 s to cross, and 16 fills the meter in 14.9 s, the
  signed 1.07 walks. G measures it with the generator's three checks, as signed.
- **The bar's fall** starts at 5.1 a second and not 5.4, by the signed arithmetic (a mean period of 6.35 s gives back today's 18.5
  points at a net fall of 2.9). 5.1 is 0.1 over the poster crews' peak, where the signed rule refuses 5.0 or less; T3 measures.
- **The crowd's people** start at 0.77 of today's and not 0.85 (154, 115, 32, 54): the crowd's box of 1,600 px holds 8,782 px of street
  where it holds 11,429 today. T2 measures.
- **Noise** (azure-elk): the rule stands, a px inside a block counts the share and a px inside a street counts 1. Its distance takes
  the px of a block and of a street from the sections, never tiles times 32. **What changes is how far the far sidewalk is**: from
  the middle of her sidewalk to the middle of the far one is 168 px on a street across and 208 on one up, where it is 128 today. A
  noise that reaches 128 to 168 px no longer reaches the far sidewalk, and crossing takes 1.04 s on the road where it takes 0.70.
  The player allowed a noise to "not travel as far over the street" (inbox #2389 in jolly-otter); T3 sets every peak from the cost
  table taken on these streets.
- **Two bounds follow by formula**: two lanes of a sidewalk are 36 and 40 px apart (32 today), and from her curb to the lane
  against the far houses is 150 and 188 px (112 today). A row is a wall when its loud reach leaves no lane (the food cart's is 29.9)
  and is refused on load when a slow walker's reaches the far lane (the dog walker's is 97.5). Both rows keep their side; G prints
  every row's role on both kinds of street before and after.
- **The horn** owes twice the road's width at her speed (`Tuning.required_horn_time()`): 2.09 s on a road of 96 and 2.78 s on one of
  128, so 2.2 and 2.8 s. At 2.8 s the fastest car is 515 px away when it starts, off the screen.
- **The amber** goes from 2.0 to 2.4 s: the main road's box is 240 px long, and a car that commits as the amber begins has its front
  half out after 2.27 s (2.33 if cars are 4.5 m). The lights' cycle follows to 21.3 s; her longest wait to cross the main road is
  14.3 s (12.5 signed, 10.1 today).

## 5. Where a parked vehicle stands

**On a street running up: the middle of its footprint on the middle of its sidewalk. On a street running across: its far edge 27 px
below the sidewalk's upper line, on both sidewalks.** The body is drawn up the screen from its footprint, so it hides the 27 px
behind it, and what shows in front is the smaller strip, as the player asked ("further south to not give the impression you could
squeeze by", inbox #2428). A footprint deeper than 45 px as seen, the wreck that lies across its street, is centered.

| Vehicle | Free on each side, street up | Behind and in front, street across |
|---|---|---|
| car, taxi, police car | 16.6 | 27 and 15.0 |
| delivery van of 5.6 m, 55 px wide | 12.4 | 27 and 9.6 |
| ice cream truck, unmarked van, army truck | 15.3 | 27 and 13.2 |
| repair van | 14.9 | 27 and 12.7 |
| fire truck | 13.4 | 27 and 10.8 |
| a hard seal's wreck | 16.6, lying along | 7.5 and 7.5, lying across |

- **The guarantee**: one function says where a body stands across a sidewalk and what it leaves, from the row, the section and the
  footprint (golden-pelican's 5.1). The suite `tests/test_sidewalk_is_shut.gd` asks it for every row the rules call
  sidewalk-blocking, on both kinds of street and both sidewalks, and fails a free strip of 28 or more. It shuts for any footprint
  wider than 24 px on a street up and deeper than 17 as seen on one across; a vehicle's length does not enter.
- **What stands beside a vehicle.** The repair van's work site (20 px across) stays behind the van along the sidewalk, on the van's
  line. Nobody is stood in the strip behind or in front.
- **What else changes on a wider sidewalk** (`numbers.out.txt`, last table). The skip, pinned to the curb, would leave 42 and 34 px
  toward the houses: it takes the vehicles' stance. A solid person 22 px wide in the middle leaves 29 px on each side of an 80 px
  sidewalk: no row may be a wall by such a body alone; the suite names any that is. Everything 32 px wide or more still shuts.
- **The crowd does not walk where she cannot.** Behind a van on a street across, the lane there has its line 18 px from the
  sidewalk's upper line and the van begins at 27, so a walker 18 to 20 px wide has room where she has none. A sidewalk lane counts
  as shut to the crowd where the free strip its line lies in is under 28 px; I reads the map's record of standing bodies
  (`BlockedLayer`) again for it. This is my pick.
- **The corner of a junction stays open by formula**: a parked vehicle is offered no tile from whose middle it leaves under 28 px of
  the crossing street's sidewalk. On the tile beside a junction that is a vehicle over 136 px long on a street across and over
  187 on one up. The van of 140 leaves 26 there on a street across and is withheld that one tile; every other vehicle keeps it.
- **Driving**: every vehicle in the middle of its half of the road, 4.4 to 9.0 px free on each side. None is wider than its half
  ("we don't want to go wider than the road", inbox #2428).

## 6. What changes in the signed plans

**Golden-pelican** (`docs/todo/2026-12-14-golden-pelican/plan.md`):

| Row | New text |
|---|---|
| 1, "Streets running up the screen are 7 tiles ... The map is 172 by 160 tiles, a junction box 7 by 6" | Every street is 6 tiles. A street running up is 80, 128 and 80 px, one running across 72, 96 and 72; a tile in a street takes its band's width and a tile in a block is 32 px. The map is 182 by 182 tiles, a junction box 6 by 6 tiles, 288 by 240 px. The lattice of 7 and 6 stays a fixture |
| 1 and 3.6, "1.6 s on a road of 64 and 2.2 s on a road of 96. The amber stays 2.0 s" | 2.2 s on a road of 96 and 2.8 s on one of 128; the amber is 2.4 s |
| 2, "64.2 across and 97.4 up, rounded to whole tiles, 64 and 96" | 96 across and 128 up, the player's choice by eye (inbox #2425 in speckled-marmot): a car has 9.0 and 8.6 px free on each side of its half |
| 2 and 5.1, "Sidewalk 64 everywhere"; the rule for a vehicle at the curb | 80 on a street running up, 72 on one running across; section 5 above |
| 3.1, "`ROAD_TILES_UP` 2 (3 after pull request G)"; "15 tiles across the map, 14 down it" | stays 2; the lattice takes four widths in px beside its four counts; 16 and 16 |
| 3.2, cells "2, 3 and 2 tiles wide"; a square "23 tiles wide" | 2, 2 and 2; 26 tiles, so the footing stands on its middle |
| 3.3, "A box is 224 by 192 px. Crosswalks ... 3 tiles long ... 1.04 s"; the cycle on 448 px | 288 by 240 px; two tiles, 128 px; 1.39 s; 560 px and 21.3 s; the side green's 5.0 s covers 2.78 s |
| 3.4, lanes "48 wide with lines 24 and 72"; the least turn "16 until G and 24 from G" | 64 wide with lines 32 and 96 on a street up, 48 wide with lines 24 and 72 on one across; 32 from G |
| 3.5, spare in its lane 1 and 0.6; 4.7 and 6.3 cars a lane | 9.0 and 8.6; 5.9 and 7.9 (4.8 and 6.5 at 4.5 m) |
| 4.2, a vehicle beside a junction "stands where it is placed" | the corner's formula of section 5 |
| 5.2, the columns "After" | section 5's table; the skip in the middle; the truck backing in has 30.6 px in the building's front, not 47 |
| 6, "128 or 160 ... 192 or 224 ... 64 or 96"; "a road tile with the yellow line down its middle, three-tile crossings" | a roadblock 168 or 208, what closes a street 240 or 288, the boom 96 or 128; the line lies between the road's two tiles, as today |
| 7, the far lane's line "104 from the middle of her sidewalk" | 136 on a street up and 108 on one across, outside a car's field of 104 |
| 8, row G | **The streets take their widths.** The four px numbers become 80, 128, 72 and 96; the counts stay. Pictures one street wide fitted to 240 and 288, recipes converted, save 4, the amber and the horn's times, the docs' numbers |
| 8, row I | stands, with section 5's stance, the skip, the lane the crowd may not take and the corner's formula |
| 10, "A street running across is today's 192; ... 224 of the screen's 640" | 240 of the screen's 360 px up it, and 288 of its 640 across: the camera's entry is handed both |
| 14, the suites that fail on a tile "written for a street of six" | they keep their tiles; what fails at G is a place written in px |

**Sandy-penguin** (`docs/todo/2026-12-14-sandy-penguin/plan.md`):

| Row | New text |
|---|---|
| 1 and 2, "on the signed streets (seven tiles ... a sidewalk of 64 px everywhere) ... 194 by 182 tiles"; "tile 32 px" | on streets of six tiles, 288 px running up and 240 running across; 182 by 182 tiles; a block's tile 32 px |
| 3.3, the lots, courts and cuts | **stand unchanged**: they are counted in a block's tiles, and its probes ran on these streets |
| 3.4, "32 px from the line where the road ends"; the table; "No vehicle stands at the curb" | section 5 above. The repair van's withheld tile stands: with its site it leaves 19 px of a corner of 80 and 27 of one of 72 |
| 3.9, the thumbs on the lower sidewalk | its figures are for a sidewalk of 64 and a street of 192; the camera's entry works them out at 72 and 240 |
| 4.1, the factors | section 1's table: 1.36, 1.25, mean 1.30; the zone 1.28; the crowd's box 0.77 |
| 4.2 | the clock's bound 1.30; the calm multiplier 16; the bar's fall 5.1; the crowd 154, 115, 32, 54; the lights 21.3 s and 14.3 s. The beats, the routes, the park's 36 tiles, the plaza and the apartment court stand |
| 4.3, "two sidewalk lanes 48 px apart" | 56 and 52 px; T2 measures the walkers' contacts |
| 4.4, "the middle of the far one is 128 px on a street across, as today" | 168 and 208 px; section 4 above |
| 5, rows G, I, O and M2 | G and I as above; M2's pieces are rendered for bands of 80, 128, 72 and 96 and a corner of 80 by 72; O lays them through the grid |
| 7, items 7, 13 and 14 | 10 to 17 px beside a parked vehicle and 27 hidden behind it; the city is 182 by 182 tiles, 1.36 times as wide and 1.25 times as high as today's; 14 is the camera's |
| 9, "Streets of seven tiles: every Godot probe ran on main's streets of six" | the probes' streets are the built ones in tiles; not measured is anything in px |

**Azure-elk** (`docs/todo/2026-12-14-azure-elk/plan.md`):

| Row | New text |
|---|---|
| Words, "544 px ... 512 px"; **far** "(128 px)" | 608 and 560 px; 168 px on a street across, where the cost table takes it, and 208 on one up |
| 1, the man who shouts "middle of a junction box 234"; the quiet stretch "28 px to 62 px" | 227 px along a street across and 233 along one up; 124 to 155 px along a street across, by where he stands |
| 2, "carried by `StreetLattice` as its fifth number"; the px of block before a place | beside its four counts and four widths; the px come from the sections |
| 4, the peaks and the telegraphs | start values taken again from the cost table on these streets; no rule changes |

## 7. The steps

One mechanism each. W1 to W4 (this plan's letters) change nothing she sees: at today's numbers every band is whole tiles of 32.

| | Mechanism | Files | Waits on |
|---|---|---|---|
| **W1** | **The ground's grid is one object.** `GroundAxis`, `GroundGrid`; the lattice's four widths in px, 64 each; the sections' px answers from them, with a sidewalk's width, its two lanes' distance and the three middles asked of a section; the map's three conversions and its two line walks ask the grid; the two static conversions go; the fixture of these streets and the check that no tile is under 32 px | new `src/ground_axis.gd`, `src/ground_grid.gd`, `tests/test_ground_grid.gd`; `src/city/street_lattice.gd`, `street_section.gd`, `src/autoload/tuning.gd`, `src/world/world_map.gd`, `src/events/model/body_stance.gd`, `src/routes/street_spread.gd`; `tests/lattices.gd`, `tests/test_street_lattice.gd`; `tools/check_lattice_readers.py`, `tools/layer_map.py` | #2416 and #2414, which change the same files |
| **W2** | **The crowd asks its street for a place along and across.** 29 conversions by hand and 6 widths said as a tile | `src/crowd/lane_mover.gd`, `walker_strategy.gd`, `car_strategy.gd`, `crowd.gd`, `crowd_lanes.gd`, `car_turn.gd`, `car_free_start.gd`, `walker_door_hold.gd`, `lane_strategy.gd`, `src/world/give_way.gd`, `src/events/simulation/way_on.gd`; `tests/test_crowd_on_two_widths.gd` on the new fixture | W1 |
| **W3** | **Nobody else converts by hand**, and the check that holds it. The other 24 conversions and 11 widths across a street | the 21 other files `sort_reads.py --list index` and `--list across` name; new `tools/check_tile_arithmetic.py`, `tools/lint.sh` | W1 |
| **W4** | **The ground is laid into each tile's rectangle**, a floor's picture by its place. Stills before and after are the same pixel for pixel | `src/city/scenery_ground.gd`, `scenery_water.gd`, `sea_wall_splash.gd`, `south_water_tile.gd`, `city_decals.gd`, `city.gd`, `src/visuals/ground_layers.gd`, `src/dev/debug_layers.gd` | W1 |
| **G** | the flip, as section 6 has it | as signed, less the third road tile | W2, W3, W4, F, B2, B3 |
| **I, O, T1 to T4, H, J, K** | as signed, with section 6's rows | as signed | as signed |

- **Can start now**: F, the horn from the nose by the road's width, which is signed and takes any width by formula; the ground's
  pieces rendered again for these bands (art, no code); and the entry's own first item, the picture. W1 starts when #2416 and
  #2414 are in.
- **Saves and recorded runs break once, at G**, as signed: the save's format goes from 3 to 4, the 26 scene recipes are converted
  by the signed script (a block or a street and an offset in it, now through the grid), and a test that names a place in px in a
  street is pinned again from the map. W1 to W4 move no tile and no place.
- **The tests** read the tile's size 590 times in 186 files and call the map's conversions 1,323 times. None changes before G; at
  G a test that works out a place in a street by hand asks the map, as the signed plan has it for a test that pins a width.
- **Between G and O** the streets show today's floor pictures on wider bands, unstretched, with today's curbs and lines; the signed
  plans already tell the player that this stretch shows old pictures on the new city.

## 8. The numbers

- **Whole cities** (`tiles_fable_cities.gd`, on #2421's generator, 40 seeds, three lattices in one run): all 40 seeds make a city on
  each. On these streets: 6,226 building lots, 163 of them three rows deep, 1,567 four, 58 five, 468 six, 3,850 ten, none
  shallower; 7 to 11 calm grounds a city (calm tiles that touch), median 9, as on the other two.
- **Her walk** to the nearest calm area and to the second: section 1's table. A step is 37.4 px in the mean on these streets.
- **Days**: the closure suites, which plan every day of their cities and hold that two calm areas stay reachable and that no one
  street cuts off all the calm, pass on blocks of 10 with streets of six tiles: 27,166 checks, none failing (`days.out.txt`, on
  #2421's head with the block's size and the least rows set locally). They count tiles and junctions, so the widths in px do not
  enter.
- **Everything else** is arithmetic (`numbers.out.txt`): gaps, corners, the horn, the amber, the lights, a lane's cars.
- **Not measured**: a played or walked day on these streets; what a day places, since fields reach less far across a wider street;
  the traffic; the frame time of the ground drawn rectangle by rectangle; the noise's cost table.

## 9. Weighed and set aside

- The four ways of section 2's table.
- **Four tiles of road**: section 2.
- **The lattice in px only, with no tiles in a street**: the route search, the lanes' names, the day's records and every placement
  rule find a street's ground by its tile.
- **Drawing the streets wider than they are walked** (the game on square tiles, the picture stretched): bodies and speeds are px on
  the screen, so a van would shut a sidewalk it does not fill, the very thing the player saw.
- **A van centered on a street running across**: 18 px show on each side, and the player asked for it further south.
- **Renaming `Tuning.TILE_SIZE`**: 80 reads are plain lengths of 32 px and stay true; the check and the fixture find the others.

## 10. For the player

**Asked** (only these are open in their words):

1. **The sidewalk of a street running across: 72 or 80 px?** They were shown both and answered about the van instead. My pick: 72,
   as picture `j-wider-van.png` has it: 10 px show in front of the van. At 80 it would be 18, close to a walker's width. Either is one
   number here.
2. **Do the cars grow from 3.5 to 4.5 m?** Already asked. My pick: yes, since everything else is 25 px a metre. It costs a lane
   about one car in five and 0.06 s of amber.

**Told, built on the pick:**

- walkers of the crowd do not pass behind a parked van either;
- a skip stands like a parked vehicle, and a long van is never parked on the first tile after a junction on a street across;
- the far sidewalk is quieter than today, since it is further away;
- the horn on a street running up starts 2.8 s ahead, from a car still off the screen, and the amber is 2.4 s;
- her walks are about a third longer than today's, a tenth longer than in the signed plans; the day's clock is measured for it.
