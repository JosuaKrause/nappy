# The streets the player chose: the one plan (curly-marmot)

Joined from the Fable plan and the Opus plan (`design-fable.md`, `plan-opus.md`; why each point went as it did is `critique.md`; the signature is `sign-opus.md`; all four, with the probes, are in `docs/evidence/curly-marmot-tiles-plans-2026-12-19/`, and `opus/` and `fable/` below name its two folders of probes). Read against main at 0c9da89d3. A design only: nothing is built. **Signed by both planners**: the Fable planner wrote it out of two plans and the Opus planner signed it; the changes the signature asks for are in the text.

**Where a number is from.** "Arithmetic" is worked out here from a setting named beside it. "Opus probe" is a run in `opus/` (its prototype laid over #2414, #2416 and #2421). Nothing was run for this plan. A name marked *new* is this plan's.

**Words.**
- A **street running up** runs north to south on the screen; a **street running across** runs east to west.
- A **band** is one strip of a street: a sidewalk, the road, the other sidewalk.
- A **junction box** is the rectangle where two streets cross, its four sidewalk corners included.
- A **period** is a block and the street after it.
- The **lattice** (`StreetLattice`) is the one object that says where every street and block lies; a **section** (`StreetSection`) is its answer for the streets of one direction.
- A **footprint** is the box on the ground a vehicle stands on, round its tires.
- **She** is the mother with the stroller. She needs **28 px** to pass (twice `Tuning.PLAYER_BODY_RADIUS`, 14).
- **The flip** is step G, where streets and blocks change size in the game.
- **The signed plans** are golden-pelican's (vehicles), sandy-penguin's (the city at people's scale) and azure-elk's (noise), each `docs/todo/2026-12-14-<name>/plan.md`.

## 1. The tile and the counts

**The counts are the signed ones. Only the px of a street's tiles change.**

| | Today | Signed plans | This plan |
|---|---|---|---|
| A block | 8 tiles, 256 px | 10 tiles, 320 px | 10 tiles, 320 px, every tile 32 by 32 |
| Street up: sidewalk, road, sidewalk | 2, 2, 2 tiles; 64, 64, 64 px | 2, 3, 2; 64, 96, 64 | 2, 3, 2; **80, 128, 80**: tiles 40 40, 44 40 44, 40 40 wide |
| Street across | 2, 2, 2; 64, 64, 64 | 2, 2, 2; 64, 64, 64 | 2, 2, 2; **72, 96, 72**: tiles 36 36, 48 48, 36 36 deep |
| A junction box | 6 by 6 tiles, 192 by 192 px | 7 by 6, 224 by 192 | 7 by 6, 288 by 240 px |
| The map | 160 by 160 tiles, 5,120 px square | 194 by 182, 6,208 by 5,824 px | 194 by 182, 6,976 by 6,400 px |
| A period along a street across | 448 px, 4.87 s | 544 px, 5.91 s | 608 px, 6.61 s |
| A period along a street up | 448 px, 4.87 s | 512 px, 5.57 s | 560 px, 6.09 s |
| The mean period against today | 1 | 1.18 | 1.30 |
| Across the road, street across / up | 0.70 / 0.70 s | 0.70 / 1.04 s | 1.04 / 1.39 s |
| Middle of her sidewalk to the middle of the far one, across / up | 128 / 128 px | 128 / 160 | 168 / 208 |
| Her door to the nearest calm area, median (Opus probe, 24 cities) | 15.7 s | 19.1 s | 21.4 s |

- **No width moves**: 80 and 128, 72 and 96 are the player's (inbox #2427 in speckled-marmot; inbox #2434 in bouncy-llama).
- **A tile along a street is 32 px long.** Only its size across the street changes, and in a junction box both.
- **Everything a block holds stays as signed**: lots of a floor and a roof, courts, plazas, parks, the long park of 27 by 10 tiles.
- **The lattice refuses a band whose tiles are under 32 px or 56 px and over.** Under 32 a search that steps 32 px skips a tile. From 56 a tile holds her and a body side by side, so "this tile is blocked" stops meaning "no way here". The second bound is this plan's rule, not one the code has today.
- **Why three road tiles on a street up, and not two of 64 or four of 32.** With three, each lane's line (32 px from its curb) lies inside the tile at its curb, which is how #2416 names a lane. Four of 32 put each line on a border between two tiles. Two of 64 break the bound above, and three pieces of work in flight count on seven tiles (#2416, the modelled ground, the long park).

## 2. Is a tile that is not square needed?

**One tile shape for the whole city is not. A street's tiles are.**

| Way | Gives 80, 128, 72, 96? | Cost |
|---|---|---|
| **Bands in px on the signed counts (chosen)** | exactly | one object for place and tile; five tile shapes, in streets only |
| Square tiles of 32 | no: 64 or 96 for the sidewalks | none; not what was chosen |
| 32 wide by 24 deep everywhere | no: 80 is two and a half tiles | a block is 13.3 rows, a floor of 64 px is 2.7 rows; every lot is cut again |
| 16 wide by 24 deep, the largest one tile that fits | yes | nearly three times the tiles; a sidewalk of five lanes; a free tile she does not fit in |
| Square tiles of 8 | yes | sixteen times the tiles |
| Bands in px over square tiles that stay put | yes | a tile half road and half sidewalk; route cells, tile types and lanes rest on a tile lying in one band |

The player allowed rectangles and liked how the streets looked on them (inbox #2425 and #2427 in speckled-marmot). What they chose is the widths. A tile's own lines are not drawn, and the paving's slabs are a picture over the band.

## 3. Every reader of a tile's size

`Tuning.TILE_SIZE` (32) is read in 89 files of `src/` (`rg 'TILE_SIZE' src`). Sorted by what each asks (the Opus count, line by line, with the three open pull requests laid over; a builder sorts its own files again):

| What the line asks | Lines | Who answers | What happens |
|---|---|---|---|
| Which tile a place is in, where a tile's middle or rectangle is, **through the map** (`WorldMap.world_to_tile()`, `tile_to_world()`, `tile_rect_to_world()`) | every call | the map, from its grid | right already |
| The same, **by hand** (a place divided by 32, a tile's number times 32) | 87 | `TileGrid`, through the map | moved (W2: the crowd's) |
| A width or a place **across a street** | 7, and 6 lane middles | `StreetSection`, in px | moved (W3) |
| The lattice's own sums | 16 | `StreetLattice`, `StreetSection` | rewritten once (W3) |
| How many tiles cover a reach (a reach over 32, rounded up) | 27 | stays | still enough: no tile is under 32 |
| A plain length: a step of a search, a margin, a slack | 84 | stays | it never was a tile |
| Inside a block, a building, the sea, the land outside | 34 | stays 32 | |
| A tile's picture | 20 | the ground's drawing | W4 |

- **`TileGrid`** (*new*; data layer, `src/tile_grid.gd`; the prototype is `opus/tile_grid.gd`): the px of every column and row. It answers the tile at a place, a tile's start, middle and size, the rectangle of a tile or of a rect of tiles, and the tiles a line crosses. Two kinds: the lattice's, and an even one of 32 for a building's inside and a rig's open ground.
- **Who hands it out**: `StreetLattice` makes one from its numbers. `WorldMap.grid()` answers its lattice's, or the even one where it has no lattice, in one method of the base class. Code with no map is handed it.
- **`WorldMap`'s two walks along a line** (its clear line and `wall_between()`) step the grid's lines, not multiples of 32. Its two static conversions, which know no map, go.
- **A place across a street is asked of the section in px**: a sidewalk's middle, the road's middle, a curb, a lane's line. "Half a tile" is not 16 px everywhere.
- **No reader multiplies by a size itself**: `tools/check_tile_arithmetic.py` (*new*, run by `tools/lint.sh`) fails a place divided by the tile's size and floored, or a tile's number multiplied by it, outside the grid's files.
- **Right since golden-pelican's steps**: the lattice as one object; the generator and the route cells on bands; what spans a street placed by band (#2414); lanes as records in px (#2416, when merged).

## 4. Distances

- **A px costs the same up the screen as across it.** Her speed (92 px a second), the crowd's speeds, every reach and every clock are in px and read no tile. The camera shortens ground running up the screen; that is so today.
- **A tile walked is 34.3 to 36.4 px in the mean** (Opus probe, her door to every calm area of 24 cities), and ranking calm areas by tiles or by px differs in 2 of 801 pairs. Searches go on counting tiles.
- **Lengths written in tiles keep the signed values**: routes of 36, 48, 60, 60 and 28 tiles, beats of 10, a park at least 36 from her door, the hints' search of 12.
- **Going a block up the screen is 8% shorter than a block across** (560 against 608 px), because the street crossed on the way is 240 and not 288. It is what the picture shows.
- **The numbers that follow the period** (arithmetic, each a start value its step measures): the calm multiplier 16 (a calm zone takes 13.9 s to cross and fills the sleep meter in 14.9); the bar's fall 5.1 a second (the bar is the baby's excitement bar of 100; a period of quiet street gives back today's 18.5 points); the crowd's people 154, 115, 32, 54 (0.77 of today's: the crowd's box of 1,600 px holds 8,782 px of street against 11,429); the lights' cycle 21.3 s.
- **Two bounds now differ by direction**: the two lanes of a sidewalk are 40 px apart on a street up and 36 on one across (32 today); from her curb to the lane against the far houses is 188 and 150 px (112 today). A reader says which street it means, or takes the one that binds.

## 5. Where a parked vehicle stands

**One function says where a body stands across its sidewalk and what it leaves**, from the row, the section and what the body stands on (golden-pelican's 5.1). `BodyStance`, the row's role and `EventDef.validate()` call it.

- **On a street up**: the middle of the body on the middle of its sidewalk.
- **On a street across**: 27 px free behind it, up the screen, where its drawn body hides them; the rest in front. On both sidewalks. 27 is her 28 less 1. The player: "placed further south to not give the impression you could squeeze by" (inbox #2428 in bouncy-llama).
- **Never over the curb's line or into a house.** Where 27 does not fit, what there is lies behind. A body deeper than its sidewalk is centered.
- **Who takes this stance**: every vehicle parked along its street, and the skip. The truck that backs into a building keeps its back in the wall, and at most 27 px stay free at its nose: 20 today, 27 after the flip, with 3 px of its body still in the wall. From I, at real size, its nose is at the curb. The food cart keeps the curb and the poster crew the wall: both leave a lane on purpose, 42 to 53 px.

| Vehicle at real size | Free on each side, street up | Behind / in front, street across |
|---|---|---|
| Delivery van, 140 by 55 px | 12.5 | 27 / 9.6 |
| Car, taxi, police car | 16.7 | 27 / 15.0 |
| Ice cream truck, unmarked van, army truck | 15.3 | 27 / 13.2 |
| Repair van | 14.9 | 27 / 12.7 |
| Fire truck | 13.4 | 27 / 10.8 |

- **Why no gap is 28.** On a street up a body over 24 px wide leaves under 28 on each side. On a street across the gap in front is 45 less the body's depth as seen: under 28 for every depth over 17, and not over the curb up to 45. A vehicle's length does not enter. The check refuses a row outside these bounds on load.
- **Before the flip, with today's bodies** (the same function; arithmetic). Today's delivery van is a disc 44 px wide: it leaves 10 and 10 on today's street up and 20 behind, none in front, on today's street across. After the flip it leaves 18 and 18, and 27 and 1. Without this step it would leave 32 and 38 px after the flip, the game would take it for something to walk past, and she would.
- **What stands beside it.** The repair van's work site stays behind the van along the sidewalk, as wide as the van, so nothing is left beside it. Nobody is stood in a free strip.
- **The crowd does not walk where she cannot** (step C). A sidewalk lane counts as shut to the crowd where its line lies in a free strip under 28 px. Otherwise walkers pass behind a van on a street across (their line is 18 px from the houses, the van begins at 27), which says there is a way.
- **A junction's corner stays open by formula.** A parked vehicle is offered no tile from whose middle it leaves under 28 px of the crossing street's sidewalk. On the tile beside a junction that is a vehicle over 136 px long on a street across and over 187 on one up: of today's table only the delivery van of 140, on a street across. The repair van's withheld tile stands as signed.
- **A body that stands in a lane of the road stands on the lane's line** (`StreetLane.line()`, 32 px from the curb on a street up), not on its tile's middle, which is 22 px from the curb.
- **Not vehicles** (the bodies' own widths, centered): what is 64 px wide leaves 8 and 4; the market stall 12 and 8; café tables 16 and 12; a steam vent 24 and 20. All shut. **A man with a leaf blower** (22 px) leaves 29 on each side on a street up: accepted, since his noise makes him a wall and not his body. The loudspeaker's post is not counted as shutting and stays.
- **The check**: `tests/test_sidewalk_is_shut.gd`, as signed, on a map with the player's widths: every row the rules call sidewalk-blocking by its body, every seal by all its bodies together, on both kinds of street and both sidewalks. The widest free strip is under 28, she is walked at it along every line, and the dawn's reading agrees.

## 6. The other things to settle

**The region wall.** A wall's three bodies stand on the middles of the bands and are 64 px wide. On a street up that leaves two holes of 40 px beside the road's body, and she walks through the wall. **The road's body spans its road**, as a door's boom already does (`BodySpec.spanning()`); the holes left are 8 and 4 px beside the sidewalks' bodies. Step E2. Its picture spans the road with it, with no guard on it, as today, and it stays 64 px deep, as today, so it reaches over no alley's mouth.

**Noise: a circle again.** The noise plan counts a px of block as 0.8 and a px of street as 1, because its blocks grew by a quarter and its streets did not. A street across has now grown by the same quarter (192 to 240 px). With both at 0.8 the shape is a circle a quarter larger, and that is built as what it is: **`Tuning.NOISE_REACH_SCALE`** (*new*), 1.0 until T3 and 1.25 from it, by which the catalogue multiplies the radii of a row's noise when it drafts the row. Every reader then reads px, as today.
- It does not scale: what chases her, the last day's explosion, a row with no noise, a deadly core, a body, a catch, a hold, the crowd's own fields.
- Nor the leaf blower's loud core: it reaches across the sidewalk he stands on, so it is the wider sidewalk's width asked of the lattice, 80 px.
- **What it gives** (arithmetic on the Opus figures, `opus/noise_tiles.out.txt`): a period counts 448 along a street up (today 448) and 486 along one across. Crossing a street across counts 134 (today 128), one up 166. The curfew's loudspeaker from the far sidewalk of a street across costs 28.6 points (33.5 today), the protest 9.6 (11.4).
- **The player's bound holds**: from the far sidewalk no noise costs more than today, on either kind of street. In px a noise reaches a quarter further, as the street is a quarter wider.
- **Left of the noise plan's steps**: **N2 to N7 are not built.** N0 and N1 are merged. N5's contracts read the row's own radii and so hold the scaled ones as they are. N2, N3, N4, N6 and N7 carried a distance object whose answer is now a multiplication. T3 sets the scale, the fall and the peaks.
- **If the player wants a road that swallows noise later**, the noise plan's shape is the way, and it stays on record.
- **Tight**: the food cart's loud reach is 35.4 px at the peak that keeps its pass, against 36 px between a street across's two sidewalk lanes. T3 sets it under 36 and a check holds it. If the cost table gives no peak that keeps both its pass and the 36 px, the food cart keeps its own radii, unscaled: its loud reach is then 31.4 px at today's peak.

**The horn.** She needs twice the road's width at her speed (`Tuning.required_horn_time()`): 2.09 s on 96 px and 2.78 s on 128. The horn is **2.2 s and 2.9 s**; 2.8 would leave one tick. The watch (`Crowd.CAR_HORN_SIGHT`) is 581 px: the fastest car's 185 px a second over 2.9 s and half a car. On the main road the horn starts from a car still off the screen.

**The amber.** A car that commits as the amber begins must have its deadly front half out of the box before the side street's green: its braking distance (26.4 px at 130 px a second), the box (240 px along the main road) and its half length (28.45 px at real size), so 2.27 s. The amber is **2.4 s**. Her longest wait to cross the main road is about 14 s (10 today); G measures it at a wave of two blocks and of three.

**The ground on tiles of 36, 40, 44 and 48 px.** No picture is stretched and no cell is smaller than a tile.
- **A floor** (sidewalk slabs, asphalt, alley, grass) is a picture that repeats. It is laid by its place in px and cut at the tile's rectangle, so it runs on over a tile's line with no seam. Where a tile's rectangle crosses the picture's own edge it is drawn in parts, four at most. W4 counts them in its measure of the frame's time.
- **An edge piece** (curb, gutter, line, the bar where a car waits) is rendered 32 px long along its street, which every tile is, and is laid on its band's line in px.
- **A corner and a crossing** are rendered once for their bands: a corner of 80 by 72 px, crossings over 128 and over 96.
- **A mark of one tile** (a crack, a cover) is laid unscaled on its tile's middle.
- **How**: `SceneryGround`'s regions draw each tile's pictures into the rectangle the grid gives, in place of a tile map with one cell size. **Not tried.** W4 measures the time to prepare a region and the frame's time beside today's; if drawing is too slow, a region is drawn once into one picture.
- **From the flip until the new ground (step O)** today's pictures lie on the wider bands, repeated and not stretched.

**A fifth more bodies a day.** Opus probe, 42 dawns: 4,257 bodies on the signed counts at 32 px, 5,144 on the player's widths (today 4,135).
- **Where**: junction boxes 804 to 1,303, sidewalks 2,652 to 3,025, everything else, the road's tiles among it, nearly unchanged (801 to 816).
- **The likely cause, not traced**: the rules that refuse a draw measure px (a row's field, the room between two things), and the bag is counted by location. The same reach covers less of a wider street and of a box 1.6 times as large, so fewer draws are refused exactly where the ground grew. The rise in boxes (1.62) matches the box's area (1.61).
- **Known parts**: vans that no longer shut their sidewalk count as passable and are let onto routes (delivery vans 211 to 284, ice cream trucks 113 to 182); step S ends that. The hard seal's wrecks are no part of it. They stand edge to edge across the street, 4 today, 5 on 240 px and 6 on 288, and leave nothing free; the probe's 24 to 48 px are what one wreck alone leaves.
- **Pick**: no cell of the declared table changes at the flip. Her walks are 1.30 times as long, so a quarter more bodies than today is about today's number met on a walk. G measures the four counts of the skill **balance** beside main's, after S and E2, and the cause is traced before a cell is touched.

**How long a day gets.** Not derived. T1 sets the clock so that the walked days take the share of it they take today (days 6 to 14, three seeds). The bound is the period's 1.30: 273 s for today's 210, 234 for the curfew's 180. Expect 250 to 273 s. Unproved until T1.

**The far sidewalk off the screen.** The screen shows 360 px up it. From the middle of her sidewalk on a street across the far edge is 204 px away, 180 fit, so the outer 24 px of the far sidewalk's 72 are off the screen. **Pick: the flip is built unless the player objects.** `screen-lower.png` in `docs/evidence/sandy-penguin-the-ground-2026-12-19/` is that whole screen, 640 by 360, with her on the lower sidewalk, and the page of pictures #2231 shows it to them. The cure, if wanted, is the camera's entry (leafy-moose): on a street across the camera's height is taken from the street.

## 7. What changes in the signed plans

### golden-pelican

| Where | New text |
|---|---|
| 1, "Streets running up the screen are 7 tiles ... Tiles stay 32 px. The map is 172 by 160 tiles, a junction box 7 by 6" | Streets running up are 7 tiles (sidewalk 2, road 3, sidewalk 2), 80, 128 and 80 px; streets running across are 6, 72, 96 and 72 px. A block's tile is 32 px; a street's tiles share out their band's px. The map is 194 by 182 tiles, a junction box 7 by 6 tiles, 288 by 240 px |
| 1 and 3.6, "1.6 s on a road of 64 and 2.2 s on a road of 96. The amber stays 2.0 s" | 2.2 s on a road of 96 and 2.9 s on a road of 128 (the least fair are 2.09 and 2.78 s). The amber is 2.4 s. The watch is 581 px |
| 2, "64.2 across and 97.4 up, rounded to whole tiles, 64 and 96" | 96 across and 128 up, the player's choice by eye (inbox #2425 in speckled-marmot): a car has 9.0 and 8.6 px free on each side of its half |
| 2 and 5.1 rule 1, "Sidewalk 64 everywhere"; where a vehicle stands | Sidewalk 80 on a street running up, 72 on one running across. On a street up a parked vehicle stands in the middle of its sidewalk; on one across 27 px are free behind it and the rest in front |
| 3.1, "is made from four numbers"; the two numbers that keep today's value | is made from four counts and four widths in px (the sidewalk and the road of each direction) and makes the `TileGrid`. `ON_HER_STREET_PX` and `OFF_THE_LINE_PX` ask the lattice: from her sidewalk's middle to her street's far edge (204 and 248 px), and the widest street (288) |
| 3.3, "A box is 224 by 192 px ... 1.04 s"; the cycle; the amber | A box is 288 by 240 px. Crossing the main road takes 1.39 s. The cycle is built along 560 px and is 21.3 s. The side green's 5.0 s covers 2.78 s. The amber's relation gives 2.27 s at 240 px |
| 3.4, lanes "48 wide with lines 24 and 72"; the least turn "24 from G" | On a street running up the car lanes are 64 wide with lines 32 and 96 from the west curb; on one running across 48 wide with lines 24 and 72. The least turn is a circle of 32 from G |
| 3.5, "Spare in its lane 1, 0.6"; "4.7 ... 6.3" | 9.0 and 8.6; a lane holds 5.9 and 7.9 cars of 3.5 m, the length the player kept (inbox #2442 in plush-yak) |
| 4.2, "A parked vehicle on the tile beside a junction stands where it is placed" | A parked vehicle is offered no tile from whose middle it leaves under 28 px of the crossing street's sidewalk |
| 5.2, the columns "After" | curly-marmot's plan, section 5. The skip takes the vehicles' stance. The truck backing in keeps its back in the wall, with at most 27 px free at its nose and 3 px of its body in the front, not 47 |
| 6, "128 or 160 ... 192 or 224 ... 64 or 96"; the region wall | the roadblock 168 or 208, what closes a street 240 or 288, the boom 96 or 128. A region wall's body on the road spans its road |
| 7, "104 from the middle of her sidewalk" | 136 on a street up and 108 on one across, both outside a car's field of 104 |
| 8, row F | as signed; the horn's time is a formula of the road's px and the amber's relation one of the box's px. Waits for D (#2416) |
| 8, row G | **The streets and blocks take their sizes**, once: `ROAD_TILES_UP` 3, the block 10, the four widths 80, 128, 72 and 96, the amber 2.4 s, the horn 2.2 and 2.9 s with its watch of 581 px, the calm multiplier 16 and the beats of 10. Pictures one street wide fitted to 240 and 288; recipes converted; save 4; the docs' numbers. Waits for F, W2, W3, W4, E2, S, C, U |
| 8, row I | Its place rule is step S, before G. I brings the footprints, the field kept, the work site, `validate()`'s nearest approach and each parked vehicle at real size |
| 10, "A street running across is today's 192" | 240 of the screen's 360 px up it, and 288 of its 640 across. The far sidewalk's outer 24 px are off the screen from her sidewalk's middle |

### sandy-penguin

| Where | New text |
|---|---|
| The note under the title, "wait for the plan of the entry curly-marmot" | are those of curly-marmot's plan |
| 1 and 2, "a sidewalk of 64 px everywhere"; "tile 32 px" | sidewalks of 80 px on a street up and 72 on one across; a block's tile 32 px |
| 3.4, the rule and its table | On a street up the middle; on a street across 27 px behind and the rest in front (the player's later words, inbox #2428 in bouncy-llama). curly-marmot's plan, section 5, has the table |
| 3.4, the checks "in the middle" and "a corner stays open" | "in the middle" holds on streets up, "27 behind" on streets across; a corner of 80 or 72 |
| 3.9, "stays today's 192 px, so the flip changes nothing under the thumbs" | A street running across is 240 px. For the whole far sidewalk the camera's middle stands 60 px or more above the street's lower edge; the thumbs allow 23.5 (63.5 with the lower rings). Handed to the camera's entry: the bound is the half of the far sidewalk beside the road, 24 px |
| 4.1, the factors | 1.36 and 1.25 for the period, mean 1.30; the crowd's street 0.77 |
| 4.2, the clock "the period's 1.18 at most" | 1.30 at most |
| 4.2, the calm multiplier 17; the fall 5.4; the crowd 170, 128, 36, 60; the cycle 19.5 s | 16; 5.1; 154, 115, 32, 54; 21.3 s and a wait of about 14 s |
| 4.2, "A noise's reach" | the radii of a row's noise times 1.25 (`Tuning.NOISE_REACH_SCALE`); what chases her and the last day's explosion keep theirs |
| 4.2 and 4.4, the far lane 32 and the way across 112 | asked of the lattice for the direction: 36 and 40; 150 and 188 |
| 4.4, "a px inside a block counts 0.8 ... exactly as far across the street" | A noise is a circle a quarter larger. From the far sidewalk it costs no more than today |
| 5, the order | W2 to W4, E2, S and C before G. T3 no longer waits for N2 to N7 |
| 7, told 7, 13, 14 | 12 to 17 px on each side on a street up, 27 hidden behind and 10 to 15 in front on one across; the city is 1.36 times as wide and 1.25 times as high as today's; the far sidewalk as above |

### azure-elk

| Where | New text |
|---|---|
| 1, the rule | A noise is priced by plain px. The radii of a row's noise are multiplied by `Tuning.NOISE_REACH_SCALE`, 1.0 until T3 and 1.25 from it, when the catalogue drafts the row. A deadly core, the leaf blower's loud core (the wider sidewalk's width, 80 px), a body, a catch and a hold are not; nor is a row that chases her or the last day's explosion |
| 1, the table of the man who shouts | heard 262 px in every direction (210 today) |
| 2 and 3 | not built: every reader reads the row's px, as today |
| 4, the peaks | set by T3 from the cost table with the fall 5.1: about 0.81 to 0.88 of today's. The food cart's loud reach stays under 36 px |
| 6, N2 to N7 | **N2 to N7 are not built.** N0 and N1 are merged. N5's contracts read the row's own radii and so hold the scaled ones as they are |
| 6, T3 | The scale 1.25, the fall 5.1, the peaks, the telegraphs, the roles pinned. Waits for K, T2 and T4. Checks as signed, and: no row's pass from the far sidewalk costs more than today's on either kind of street |
| 8, told 1, 5, 6 | Crossing a street running across gets her as far out of a noise as today, a street running up further. A noise is round, a quarter larger |

## 8. The steps

One mechanism a pull request, one fresh builder each. A brief reads its file list again from `origin/main`.

| | Mechanism | Files | She sees | Waits on |
|---|---|---|---|---|
| **W2** | **The crowd asks its street for a place along and across** | `src/crowd/lane_mover.gd`, `walker_strategy.gd`, `car_strategy.gd`, `crowd.gd`, `crowd_lanes.gd`, `car_turn.gd`, `car_free_start.gd`, `walker_door_hold.gd`, `lane_strategy.gd`; the lane mover holds its tile's px edges and asks the grid only when it leaves the tile (a division costs about 100 ns, `WorldMap.tile_of()` through the grid 300, `map.world_to_tile()` 257, `tile_at()` on uneven tiles about 480, and a step asks about 700 times), `WorldMap.tile_of()` deleted; the check's list emptied; **gate: the crowd step no slower than main's** | nothing | F |
| **F** | as signed, with the horn's and the amber's relations in px | as signed | the horn 26 px earlier, as signed | #2416 |
| **W3** | **A street's four widths in px**, 64 each. The sections answer every width, middle, curb and lane in px; a sidewalk's width and its lanes' distance by direction; the bounds of 32 and 56; a fixture of the player's widths (`Lattices.the_players_streets()`, *new*) | `src/autoload/tuning.gd`, `src/city/street_lattice.gd`, `street_section.gd`, `street_lane.gd`, `src/routes/street_spread.gd`, the seven readers of a sidewalk's width; `tests/lattices.gd`, `test_street_lattice.gd`; `tools/check_lattice_readers.py` | nothing | none |
| **W4** | **The ground is laid into each tile's rectangle** | `src/city/scenery_ground.gd`, `scenery_water.gd`, `sea_wall_splash.gd`, `south_water_tile.gd`, `city_decals.gd`, `city.gd`, `ground_tiles.gd`, `src/visuals/ground_layers.gd`, `src/dev/debug_layers.gd` | nothing | none |
| **E2** | **A region wall's road body spans its road** | `src/routes/region_planner.gd`, `street_spread.gd`, `seal_planner.gd`, `src/events/data/event_catalogue.gd`; `tests/test_regions.gd`, `test_seals.gd` | nothing | W3 |
| **S** | **Where a body stands across its sidewalk is one function** (section 5), with today's bodies: the stance, the role by direction, the curb's pin off the four vehicle rows and the skip, the corner's formula, the lane line for a body on the road, the suite | `src/events/model/body_stance.gd`, `event_scheduler.gd`, `src/events/data/event_def.gd`, `event_catalogue.gd`, `src/routes/seal_planner.gd`; new `tests/test_sidewalk_is_shut.gd`; `docs/EVENTS.md` | parked vans and skips in the middle of a sidewalk on a street up, and inside the curb's line on a street across | W3, E2, #2416 |
| **C** | **The crowd does not walk where she cannot** (section 5): a sidewalk lane whose line lies in a free strip under 28 px is shut to walkers | the crowd's record of standing bodies, `src/crowd/walker_strategy.gd`; the suites of the crowd's bodies and streets | walkers turn round at a parked van | S, W2 |
| **U** | **Days run on tiles that are not square**: dawns planned and days walked on the tests' uneven lattice, over several seeds and days, and what stands, where she can walk and what the seals leave open asked of the running game | a probe or a suite beside `tests/probes/tile_grid_dawns.gd` and the generator's suites; the files a failure names | nothing | W2, W3, W4, E2, S, C |
| **G** | **The flip** (section 7, row G) | as signed, and the four widths | the player's streets, longer blocks, a larger map; today's ground pictures and small vehicles on them | F, W2, W3, W4, E2, S, C, U |
| **H, T1, T2, I, J, K, T4, T3** | as signed, with section 7's rows | as signed | as signed | as signed; T3 on K, T2, T4 only |
| **O** | the ground from the pieces of `docs/evidence/sandy-penguin-the-ground-2026-12-19/`, laid as section 6 says | as signed | the streets' new ground | G, and what is left of sandy-penguin's M2 |

- **Starts now**: the three signed plans' rows (section 7), which are the orchestrating session's to write. The steps of section 8 wait for what their rows name.
- **W3 and W4** touch different files and run side by side; W2 joins them once F is merged. E2 follows W3, S follows E2, C follows S and W2.
- **Saves and recorded runs break once, at G**: the save's format goes from 3 to 4 and the 26 scene recipes are converted by the signed script. W2 to W4 and E2 move no px. S moves parked bodies by a few px: its builder runs the save's and the recipes' suites and redrafts a recipe whose drafted field moved.
- **No release is cut from G until T3, T4 and K are in**, as signed.

**The checks of each step**

| Step | Holds |
|---|---|
| W2 | the dawns of several cities equal main's body by body (the Opus probe's hash, `opus/o2_dawns.gd`); the lint check; the suites touched |
| W3 | on the game's lattice every answer in px equals today's; on the fixture of the player's widths the suites of the lattice, the route cells, the route tree, the lanes, the turns and what spans a street pass. The 84 failing checks of `test_turns` and `test_crowd_bodies` (Opus probe) are traced here |
| W4 | stills before and after are the same pixel for pixel; the time to prepare a region and the frame's time beside main's |
| U | the same seeds and days on today's lattice and on the uneven one, compared by kind: nothing stands on a kind of tile, reaches into a wall or walks on a roadway outside a crosswalk that does not today, every route end is reached and walked to, every seal closes what it closes |
| E2 | on the fixture no strip of 28 px lies across a walled or sealed street; on the game's lattice every wall stands as today |
| C | on both fixtures no walker stands in a strip under 28 px beside a body; the crowd's floor and contacts (`tests/crowd_rig.gd`) beside main's |
| S | `tests/test_sidewalk_is_shut.gd` on today's lattice and on the fixture; stills of a van on each kind of street; what a day places beside main's (`tests/probes/placement_rows.gd`) |
| F | `tests/test_tuning_fairness.gd`: horn, watch, side green and the amber's front half, on both fixtures |
| G | the generator's seeds; the three closure suites; the lights at a wave of two and three; what a day places, by the four counts of **balance**, beside main's |
| T3 | the cost table, both passes of every row beside today's; no role changes; the far pass no dearer than today; all six masts placed |

## 9. Weighed and set aside

- Every other tile of section 2.
- **Two road tiles of 64 on a street up**: section 1.
- **A second share for the street with the noise plan's shape kept**: the same game as one scale, for six more pull requests.
- **Noise as signed, a px of street at 1**: the pass from the far sidewalk falls to a quarter, and crossing answers nearly everything.
- **The place rule in I, after the flip**: vans leave 32 to 38 px in between.
- **A vehicle moved along its street at a corner**: it moves a body after it was accepted.
- **The ground on cells of 4 px**: 64 to 144 cells a tile.
- **27 px behind on a street up as well**: nothing hides them there, and the player asked for the middle.
- **Shrinking the block to keep the map's size**: the block of 10 is the player's (inbox #2369 in spotted-lark).

## 10. For the player

Nothing blocks a step. Each pick is built unless they object.

1. **The far sidewalk on a street across.** From her own sidewalk its outer third is off the top of the screen; today all of it shows. Pick: the streets change as the picture "Lower sidewalk" on the page #2231 shows them, and the camera's own entry cures it if you want it cured.
2. **Noise is round again, a quarter larger, like the city.** Crossing a street running across gets her as far out of a noise as today; a street running up, further. Pick: so. The other way, a road that swallows noise, stays on record.

**Told:**
- walkers of the crowd turn round at a parked van as she must;
- a skip stands like a parked vehicle, and the long delivery van is never parked on the first tile after a junction on a street across;
- a man with a leaf blower leaves 29 px beside him on a street up: she can slip past at the price of his noise;
- the horn on a street running up starts 2.9 s ahead, from a car still off the screen; the amber is 2.4 s; the wait at the main road's lights is up to about 14 s;
- her walks are about a third longer than today's; the day's clock is measured to match, 250 to 273 s by estimate;
- a day places about a quarter more things than today on a city 1.7 times as large; it is measured at the flip before any number is changed.

## 11. Not proved

- **The ground's drawing** (W4): not tried.
- **The day's length**: T1.
- **Why a day places a fifth more**: a likely cause, not traced.
- **Noise as one scale**: arithmetic on the Opus figures; the food cart has 0.6 px of room.
- **A saved run across S**: not checked.
- Not read whole for this plan: the skill **events**, `docs/CITY.md`, the prototype's patch.
