# The streets the player chose: the Opus plan

The plan of the queue entry curly-marmot, wider streets and where a van stands on them. It is read against main at d24b86fb8 with the open pull requests #2414, #2416 and #2421 laid over it. Every figure is from a probe in `opus/` (section 8) or arithmetic in a script there. A name or a number marked *pick* is mine.

**Words.**
- A **street up** runs north to south on the screen, a **street across** runs east to west.
- A **band** is one strip of a street: a sidewalk, the road, the other sidewalk.
- A **period** is a block and the street after it.
- The **lattice** (`StreetLattice`) is the one object that says where every street and block lies.
- **The signed plans** are those of golden-pelican (vehicles), sandy-penguin (the city at people's scale) and azure-elk (noise). **The flip** is golden-pelican's step G, where streets and blocks change size in the game.
- **She** needs 28 px to pass.

## 1. In short

- **The streets are the player's to the pixel**, and they have settled them: "the cross looks good now" (inbox #2434). No width moves: 80, 128, 80 on a street up and 72, 96, 72 on a street across.
- **The tile counts are the signed ones**: a block of 10, a street up of 7 (2, 3, 2), a street across of 6 (2, 2, 2), a map of 194 by 182.
- **Only a street's tiles change size.** A block's tiles stay 32 by 32. A street's tiles share out their band's px: 40 40, 44 40 44, 40 40 on a street up, and 36 36, 48 48, 36 36 on a street across. So tiles are not square on a street, but there is no new tile shape for the whole city.
- **One object turns a place into a tile and back** (`TileGrid`, *pick*). Today 87 lines divide or multiply by 32 to do it.
- **I built a prototype of that object and ran it.** With every tile at 32, seven dawns of one city come out identical to main's, body by body. With the player's widths, whole cities and dawns are made by today's code.
- **Parked vehicles are placed before the flip**, not after it. Otherwise every van leaves 32 or 38 px beside it from the flip on, and she walks past.
- **Noise: a px of street counts 0.8, like a px of block.** That one number keeps the signed noise plan's result on the wider streets.

## 2. The tile and the counts

| | Today | Signed plans | This plan |
|---|---|---|---|
| Block | 8 tiles, 256 px | 10 tiles, 320 px | 10 tiles, 320 px |
| Street up: sidewalk, road, sidewalk | 64, 64, 64 (6 tiles) | 64, 96, 64 (7 tiles) | 80, 128, 80 (7 tiles) |
| Street across | 64, 64, 64 (6 tiles) | 64, 64, 64 (6 tiles) | 72, 96, 72 (6 tiles) |
| Map, tiles | 160 by 160 | 194 by 182 | 194 by 182 |
| Map, px | 5120 by 5120 | 6208 by 5824 | 6976 by 6400 |
| A period along a street across | 448 px, 4.87 s | 544 px, 5.91 s | 608 px, 6.61 s |
| A period along a street up | 448 px, 4.87 s | 512 px, 5.57 s | 560 px, 6.09 s |
| Mean period against today | 1 | 1.18 | 1.30 |
| Crossing the road, street across / up | 0.70 s / 0.70 s | 0.70 s / 1.04 s | 1.04 s / 1.39 s |
| Middle of one sidewalk to the other, across / up | 128 / 128 px | 128 / 160 px | 168 / 208 px |
| Her door to the nearest calm area, median | 15.7 s | 19.1 s | 21.4 s |
| A calm zone of 2 by 2 blocks | 704 by 704 px | 864 by 832 px | 928 by 880 px |

The signed plan gives 17.4 s from her door to the nearest calm area, measured on streets of 6 tiles; 19.1 s is measured on its own streets of 7 and 6.

**The rule for a band's tiles: a tile is one person wide, at least 28 px and under 56.** Every question about a tile is "is it free", and it means "does she fit". Under 28 px a free tile is one she does not fit in. At 56 or more a blocked tile hides a way past. The narrowest tile here is 32, the widest 48.

**Why the road of a street up stays three tiles.** Its two lane lines are 32 px from their curbs, each inside an outer tile of 44. So #2416's rule works as built: a car's lane is named by the tile at its own curb, and the middle tile names none. Four tiles of 32 would put each lane line on the border of two tiles. Two of 64 break the rule above.

**The paving she sees is not the tile.** The slabs of the pictures are a picture over the band, so the 32 by 24 slabs the player liked can stay.

## 3. Is a tile that is not square needed?

A uniform one is not. These are the ways to get the streets, cheapest first:

| Way | The player's widths | What it costs |
|---|---|---|
| **Bands in px on the signed lattice (this plan)** | exact | one object for place and tile; tiles of five shapes on streets |
| Square tiles of 32 everywhere | 64 or 96 for 80; 64 or 96 for 72 | nothing, and it is not what they chose |
| 32 wide by 24 deep everywhere | across exact; up: 80 is two and a half tiles | a block is 13.3 rows, a floor of 64 px is 2.7 rows; every lot, court and modelled part is cut again |
| Square tiles of 16 | up exact; across 80, 96, 80, 8 px more on each sidewalk | four times the tiles; a sidewalk of five lanes; a free tile she does not fit in; every number written in tiles changes |
| 16 wide by 24 deep (the largest uniform rectangle that is exact) | exact | the same, and a block is 13.3 rows |
| Square tiles of 8 | exact | sixteen times the tiles: about 700,000 |
| 40 wide by 36 deep everywhere | up 80, 120, 80; across 72, 108, 72 | roads move by 8 and 12 px; 320 is not a whole number of rows of 36 |

The block is what decides it. Its fronts, floors, alleys, courts and modelled parts are all multiples of 32 or 64 px, and the player has chosen them. A uniform tile that fits the streets does not fit the block.

## 4. Who reads a tile's size

`Tuning.TILE_SIZE` stands in 88 files of `src/`. With the three open pull requests that is 285 lines of code, comments left out. Read one by one, this is what they ask:

| What the line asks | Lines | Who answers |
|---|---|---|
| **Which tile is this place in, where is this tile** | 87 | `TileGrid`, through the map |
| **A length that is not a tile at all**: a step, a margin, a slack | 90 | nobody; it stays what it is. Each gets its own name or stays a multiple of 32. Six are the middle of a curb lane and ask the lattice |
| **How many tiles a reach can span** (a reach divided by 32, rounded up) | 27 | stays right: no tile is under 32, so the answer is never too small |
| **The width of a street, a lane or a sidewalk** | 7 | `StreetSection`, in px |
| **The lattice's own sums** | 16 | `StreetLattice`, `StreetSection` |
| **Inside a block, a building or a hallway** | 25 | stays 32 |
| **A tile's picture** | 20 | the ground's drawing (step W4) |
| **The sea, the cliff and the border outside the map** | 9 | stays 32 |
| **A distance shown in meters** | 2 | stays: it is a length |
| The two constants themselves | 2 | |

**`TileGrid`** (data layer, *pick of the name*) holds the px of every column and row. It answers: the tile at a place, a tile's start, middle and size, and the px of a rectangle of tiles. It is a table looked up by px, so it costs what dividing costs. Two kinds exist: the lattice's, and an even one of 32 for a building's inside and a test's open ground. `StreetLattice` makes it, the map answers it, and code with no map is handed it.

**No reader multiplies by a size itself.** A check like `tools/check_lattice_readers.py` fails a place divided or multiplied by 32 in the city's code.

**What golden-pelican's steps already made right:** who asks where a street starts, the route search's cells as bands, what spans a street by its bands, and lanes as records in px from the curb. Those take the new px inside the lattice's own two files.

**What the prototype shows.** 91 lines in 32 files change. Two kinds hid from a search for 32: code that steps along a line adding one tile's length each time (`WorldMap`'s three sight lines), and a static function that turns a place into a tile with no map at hand (about ten callers).

## 5. Distances, and is it fair?

**A step up the screen costs what it costs across, px for px.** Her speed, the crowd's, the noise, the clock and the beats are all in px, and none of them reads a tile. That stays. The picture shortens ground that runs up the screen, so a px up is more meters than a px across. That is so today and she cannot tell, since everything else shares it.

**A tile walked is the same length everywhere, near enough.** Over a period a tile is 35.8 px along a street across and 35.0 along a street up. Measured from her door to every calm area of 24 cities, the mean is 34.3 to 36.4 px a tile. Two of 801 pairs of calm areas change order when they are ranked by px instead of tiles. So searches may go on counting tiles.

**Crossing costs more, and it should.** It takes 1.83 s from sidewalk to sidewalk on a street across and 2.26 s on a street up, against 1.39 s today. That follows from the widths they chose.

**Noise.** The noise plan counts a px of block as 0.8 and a px of street as 1, because the blocks grew and the streets did not. Now a street across has grown by the same quarter as the blocks. With a px of street at 1, crossing would take her far out of every noise. At 0.8 everything lands where that plan put it:

| What a noise counts | Today | Noise plan as signed | These streets, street 1 | These streets, street 0.8 |
|---|---|---|---|---|
| A period, across / up | 448 / 448 | 480 / 448 | 544 / 496 | 486 / 448 |
| Crossing, across / up | 128 / 128 | 128 / 160 | 168 / 208 | 134 / 166 |
| The curfew's loudspeaker from the far sidewalk of a street across, points of the bar's 100 | 33.5 | 34.0 | 8.5 | 28.6 |
| The same on a street up | 33.5 | 13.5 | -3.7 | 8.4 |
| The protest, across | 11.4 | 11.7 | 3.4 | 9.6 |

So the promise "crossing gets her as far out of a noise as today" holds on a street across at 0.8, and not at 1.

**An honest consequence:** with both shares at 0.8 the shape is a circle again, a quarter larger. The same result could come from larger radii in the catalogue and no shape at all. The noise plan's steps N2 to N7 would then buy only the freedom to set street and block apart later. I keep them, because the player asked for a shape they can steer (inbox #2389 in jolly-otter). This is for the other planner to judge.

**The food cart needs care.** Its loud reach grows to 39 px at its present peak. A thing loud past the far lane of its own sidewalk (36 px on a street across) counts as a wall. At the peak that keeps its pass at today's price the reach is 35.4. T3 sets it and a check holds it.

## 6. The parked vehicle's place

**The rule, one function of the row's footprint and the sidewalk's band:**
- **On a street up** the footprint stands in the middle of its sidewalk.
- **On a street across** 27 px stay free behind it (up the screen, where it hides them) and the rest is in front. 27 is her 28 less 1. It is so on both sidewalks.
- **It never stands over the curb line or inside a house.** Where 27 does not fit, what is left is behind it.

| Vehicle | Seen depth on a street across | Behind / in front | Each side on a street up |
|---|---|---|---|
| Delivery van, 140 by 55 px | 35.4 | 27 / 9.6 | 12.5 |
| Car | 30.0 | 27 / 15.0 | 16.7 |
| Ice cream truck | 31.8 | 27 / 13.2 | 15.3 |
| Repair van | 32.3 | 27 / 12.7 | 14.9 |
| Fire truck | 34.2 | 27 / 10.8 | 13.4 |
| Riot van (measured at its install) | about 38 | 27 / 7 | about 10 |

**Why no gap is 28.** The front gap is 45 less the depth. It is under 28 for every depth over 17 px and not negative up to 45. On a street up a vehicle over 24 px wide leaves under 28 on each side. The load-time check refuses a row outside those bounds. A vehicle's length does not enter. Cars stay 3.5 m long, as the player decided (inbox #2442), and a later change of that would move no gap here.

**What stands beside or behind it:**
- **The repair van's open hole** stands behind the van. Its solid piece is as wide as the van, with the cones at its corners. At its own 20 px it would leave 30 on each side on a street up.
- **At a junction's corner** the long delivery van, centered on the tile beside the box, reaches 54 px into a corner of 80 and leaves 26. *Pick:* a vehicle is moved along its street until 28 stay, 2 px for this van, and by half a tile at most. Where that is not enough the tile is withheld, which is the signed rule for the repair van. At 3.5 m that van and its hole leave 35 px; at the delivery van's 5.6 m they would shut the corner, so the rule stays. The other vans and trucks are measured at their installs.

**What is not a vehicle.** A probe stood the bodies of 42 dawns on the new streets. These leave 28 or more where they shut the sidewalk today, and need a new place:

| Body, standing as it does today | Widest strip left, street across | Street up |
|---|---|---|
| Delivery van | 32 | 38 |
| Ice cream truck, moving van, repair van | 30 | 36 |
| Skip | 32 | 38 |
| Truck that backs into a building | (none stands there) | 32 |
| Man with a leaf blower | 25 | 29 |
| Loudspeaker's post | 30 | 34 |

The game then takes the delivery van and the repair van for something to walk past and puts them on her route.

- **The skip** stands in the middle: 14 and 14, or 18 and 18.
- **The truck that backs into a building** stands with its nose at the curb, as signed.
- **A person alone** (the leaf blower, 22 px wide) leaves 29 on each side on a street up, and no place of his shuts 80 px. *Pick:* accept it. His noise still makes him a wall, and she may slip past him at that price. Told to the player.
- **The loudspeaker's post** leaves 30 and 34. The game does not count it as shutting a sidewalk, so it stays.
- **Bodies of 48 to 64 px** stay shut centered: 12 and 12 at the least wide, 4 and 4 at the widest on a street across; 16 and 16, 8 and 8 on a street up.

**The check** is the signed suite `tests/test_sidewalk_is_shut.gd`, on a map with the player's widths: the widest free strip is under 28 for every blocking row on both streets, and she is walked at it along every line.

## 7. What changes in the signed plans

### golden-pelican

| Where | New text |
|---|---|
| 1 and 2, "Sidewalk 64 everywhere", "64 and 96" for the roads | Sidewalk 80 on a street up and 72 on a street across; road 128 and 96 (inbox #2427 in speckled-marmot). Tile counts stay 7 and 6 |
| 3.1, "Tiles stay 32 px" | A block's tiles are 32 by 32; a street's share out their band's px. `StreetLattice` holds the four widths and makes the `TileGrid` |
| 3.1, the two numbers that keep today's value (`ON_HER_STREET_PX` 160, `OFF_THE_LINE_PX` 192) | They ask the lattice: from her sidewalk's middle to the street's far edge (204 and 248), and the widest street (288) |
| 3.3, the box and the amber | A box is 288 by 240 px. **The amber is 2.3 s** (*pick*): a car needs 2.16 s to clear 240 px where it needs 1.90 for 192. The side green of 5.0 s still covers the 2.78 s that the road of 128 asks |
| 3.4, lanes and turns | Lane lines stand 32 px from the curb on a street up and 24 on a street across. The least turn is a circle of 32 (24 px across is 37 in unshortened ground), from 24 |
| 3.6, the horn | Twice her walk over the road: 2.09 s on a road of 96 and 2.78 on 128. *Pick:* 2.2 s and 2.9 s. The watch grows to 581 px. The time is a formula of the road's px |
| 4.2, 5.1, 5.2, 5.3, the parked vehicle | Section 6 here |
| 6, "192 or 224", "128 or 160", "64 or 96" | What closes a street is 240 or 288 long, a roadblock 168 or 208, the boom 96 or 128. Pictures are fitted to 240 and 288 |
| **Row F** | As signed, and the amber from the box's px. Both are formulas, so F changes only what it changes today |
| **Row G** | The flip: `ROAD_TILES_UP` 3, block 10, **and the four widths**, in one pull request; recipes converted, saves dropped |
| **Row H** | As signed. A lane holds about 5.9 and 7.9 cars of 3.5 m over a period; the length is the player's (inbox #2442) |
| **Row I** | Its place rule moves out, to before G (step W3). I brings the footprints, the field, the hole and the corner |
| **Row J** | As signed. The fire truck, 53 px wide, now fits its lane of 64 (it reached over by 5) |

### sandy-penguin

| Where | New text |
|---|---|
| 1, 2, "a sidewalk of 64 px everywhere" | 80 and 72 |
| 3.4, the middle on both kinds of street | On a street up the middle; on a street across 27 behind. The player's later words replace "middle" there (inbox #2428). The check "in the middle" holds for streets up, "27 behind" for streets across |
| 3.4, the repair van's withheld tile | Stands, as the general rule of section 6: moved by half a tile at most, else withheld |
| 3.4, the hole behind the repair van | Its solid piece is as wide as the van |
| 3.9, "stays today's 192 px, so the flip changes nothing under the thumbs" | **No longer true.** A street across is 240 px high and the screen 360, with her in the middle. From the middle of her sidewalk the far sidewalk's outer 24 px are off the screen |
| 3.9, the camera's lower bound of 12 px (27.5 clear of the bars) | 60 px for the whole far sidewalk and 75.5 clear of the bars. With the lower controls the thumbs allow 63.5. *Pick:* the bound is the half of the far sidewalk beside the road, 24 px, so the camera has 24 to 63.5 |
| 4.1, the factors | 1.36 and 1.25 for the period, 1.30 mean; crowd's street 0.77 |
| 4.2, the clock | Measured in T1 as signed; 1.30 at most |
| 4.2, the calm multiplier 17 | **16**: a zone fills in 14.9 s against 13.9 to cross. At 17 a strip is filled by one walk |
| 4.2, the bar's fall 5.4 | **5.1**: a period gives back 18.4 points (18.5 today). It stays over 5.0, the poster crew's peak, by 0.1 |
| 4.2, the crowd 170, 128, 36, 60 | 154, 115, 32, 54 |
| 4.2, the lights' cycle 19.5 s | 21.3 s; her longest wait 14.0 s, or 6.9 s at a wave of two blocks. G measures both |
| 4.2, routes 36, 48, 60, 60, 28; beats 10; the search of 12; the walk of 36 | Stand: they are counted in tiles and the counts have not moved |
| 4.2, 4.4, the far lane 32 and the way across 112 | Asked of the lattice for the direction: 36 and 40; 150 and 188 |
| 5, the order | Steps W1 to W4 before G |
| 7, told items 7, 13, 14 | Gaps of section 6; a map about a third wider and a quarter taller than today's; the thumbs as above |

### azure-elk

| Where | New text |
|---|---|
| 1, "a px inside a street's width counts as 1" | A px of street counts `Tuning.NOISE_STREET_SHARE` (new): 1.0 until T3, then 0.8 |
| 1, 4, the far sidewalk at 128 px | 168 on a street across, 208 on a street up; they count 134 and 166 |
| N6, the walk of a period | 608 and 560 px |
| T3, the peaks | Solved again with the fall of 5.1: 0.81 to 0.88 of today's, where that plan has about 0.88 |
| 8, told 1, "as today" | Stands on a street across. On a street up she gets further out, as that plan already says |

## 8. The numbers, and how they were measured

- **`o1_cities_in_px.gd`**, 24 cities: all 24 are made, 7 to 11 calm areas each, 12 to 17 routes each, lots of 3 to 26 rows with none under the least. A route is 5,052 px at the median (4,480 on the signed plan). The prototype draws no part of this: the cities are the signed lattice's, measured in px.
- **`o2_dawns.gd`** with the prototype (`tile_grid.gd` and `tile_grid_prototype.patch`, which applies over the three open pull requests), days 2 to 14 in steps of 2, 6 cities:

| 42 dawns | Today's lattice | Signed counts, tiles of 32 | The player's widths |
|---|---|---|---|
| Bodies a day places, in all | 4,135 | 4,257 | 5,144 |
| On sidewalks | 2,652 | 2,652 | 3,025 |
| In junction boxes | 820 | 804 | 1,303 |
| Seals and walls standing before that | 10,882 | 11,144 | 11,661 |

  All six masts find a place in every dawn. **The wider streets place a fifth more than the signed counts do, most of it in junction boxes.** Part is the vans that count as passable until W3 (delivery vans 211 to 284, ice cream trucks 113 to 182), and leaf blowers rise from 356 to 474. The rest is not traced. G measures it again after W3, before anything is changed.

- **The prototype with every tile 32**: the seven dawns of one city match main's by hash, and the 14 suite files run on it report no failure (`suites.out.txt`).
- **The prototype with the player's widths**: the suites of the generator, the route search's cells, the route tree and the car's front pass as they are. `test_turns` and `test_crowd_bodies` fail, 84 checks; the lines I read are written for lanes and tiles of 32, and I did not trace every one. One check reads a checked-in scene of the old city.

- **`noise_tiles.py`**, **`numbers_tiles.py`**: the arithmetic of sections 2, 5, 6 and 7, on the signed plans' own formulas, printed for today and the signed lattice too.

**Not measured:** a walked day, the traffic, the drawing of the ground at these sizes, the frame rate. Most suites were not run on either setting.

## 9. The steps

One mechanism a pull request. "Nothing" means today's game is the same, held by dawns compared body by body.

| | Mechanism | Files | She sees | Waits on |
|---|---|---|---|---|
| **Art** | The ground's models rendered for 80, 128, 80 and 72, 96, 72 | `docs/evidence/` | nothing | **can start now** |
| **W1** | **`TileGrid`, every tile 32.** The 87 lines ask it; the check against dividing by 32 | `src/tile_grid.gd` (new), `world_map.gd`, `city_map.gd`, `street_lattice.gd`, `street_section.gd`, `ground_shape.gd`, about 26 more of `src/crowd`, `src/events`, `src/routes`, `src/city`, `src/world`; tests that make a lattice | nothing | #2414, #2416, #2421 merged |
| **F** | The horn by the road's px, the amber by the box's px | as signed | the horn 26 px earlier, as signed | #2416 |
| **W2** | **A street's four widths in px.** `Tuning` holds them at 64; a fixture with the player's widths in `tests/lattices.gd`; the suites of routes, lanes, spans and turns run on both | `tuning.gd`, `street_lattice.gd`, `street_section.gd`, `tests/lattices.gd` | nothing | W1 |
| **W3** | **Where a body stands across its sidewalk is one function** (section 6), with the bodies of today; the suite `test_sidewalk_is_shut.gd` | `body_stance.gd`, `event_def.gd`, `event_catalogue.gd`, `seal_planner.gd` | parked vans a few px further in, no longer over the curb | #2414 |
| **W4** | **The ground is drawn by a tile's own size**, today all 32 | `scenery_ground.gd`, `ground_layers.gd`, `ground_tiles.gd` | nothing | W1 |
| **G** | **The flip**, once: block 10, road 3, the four widths, the calm multiplier 16, the beats | as signed, and `tuning.gd`'s four widths | the player's streets | F, W2, W3, W4, B3 |
| **H, T1, T2, I, J, K, T4, T3** | as signed, with section 7 | as signed | as signed | as signed |

**Saves and recorded runs break once, at G**, as signed. W1 to W4 keep every px, so a saved run loads.

**What goes on unchanged:** #2420 and the noise steps (one more share), #2421, B3, L, the fronts, the roofs.

**How W4 draws it.** A `TileMapLayer` has one cell size. *Pick:* a layer with cells of 4 px, which divides every size here (32, 36, 40, 44, 48), one cell set for each tile and the picture cut to the tile's size by its place in the world, so paving and grass run on without a seam. This is the step I have not tried.

## 10. Weighed and set aside

- **Every other tile** of section 3.
- **The road of a street up as two tiles of 64 or four of 32** (section 2).
- **The road of a street up as three equal tiles**: 42.7 px. No px is whole.
- **A px of street counted 0.76**, which makes the crossing exact: 0.8 is within 6 px of it and is the number the block has.
- **Searches that count px instead of tiles**: 2 of 801 pairs differ.
- **The place rule after the flip, as signed**: from G to I every delivery van would leave 32 or 38 px.
- **The same 27 behind on a street up**: nothing hides there; the player asked for the middle.
- **Shrinking the block to keep the map's size**: the block of 10 is their choice (inbox #2369 in spotted-lark).

## 11. For the player

1. **The far sidewalk on a street across.** Standing on her own sidewalk, the outer third of the far one is off the screen; today all of it is on. *Pick:* accept it and let the planned camera follow the street. They should see one picture of a whole screen before the flip.
2. **How far noise carries over the wider street.** Built so that crossing helps as much as today. The other way, noise that fades over the road, is one number. *Pick:* as today. It is told, not asked.

**Told:** a wait of up to 14 s at the main road's lights, 10 s today, unless the shorter wave is better in play; every walk about a third longer in seconds, with the day's clock measured to match; the horn on the main road at 2.9 s; a lone man with a leaf blower leaves room to slip past him on a street up.

## 12. Least sure of

- **The ground's drawing** (W4), not tried.
- **The day.** The city grows by 1.30 and the walked day is measured only in T1, after the flip.
- **The bodies a day places**: a fifth more, and I know the reason for only part of it.
- **The bar's fall at 5.1**, 0.1 over the line where the poster crews turn loud.
