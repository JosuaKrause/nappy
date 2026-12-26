# Critique of round2/plan-opus.md, by the Fable side

Read against main at 0f0df04a2 (both plans read 94d9ef2d7; nothing either rests on has moved
since). Every point names its evidence: a file and what stands there, a number read from the code,
or a probe. The new probes are in `round2/probes-fable/` (`p6` to `p10`, listed in its README),
run on a scratch export of main outside the repository, one headless Godot at a time with a
user-data folder of its own, Blender headless with nothing installed, Python with `-I`. The scratch
is deleted.

Section A is what is wrong in plan-opus.md, B what is missing, C where plan-opus.md is right and
design-fable.md (the Fable side's plan) wrong or silent, D what follows for one plan.

Words used here: the **ground point** of a figure is the spot of its picture the game stands on the
ground; a **front** is a building's south wall, the only wall drawn; **K** is plan-opus.md's one
scale, 25 px a metre.

## In short

1. **At K the door fits the crowd's walker and nobody the game stands at a door.** The opening is
   40 px. The mother and the father reach 43 to 44 px above their ground point, the policeman 39 to
   41: the door is 0.91 to 0.93 of a parent. The player's complaint was the door beside her (A1).
2. **The water tower of 9 m does not stand where plan-opus.md says it does.** Its picture is 229 to
   237 px high, not 172: it fits no roof of six rows, and a roof of eight rows only with its foot
   on the roof's front edge. On a front of three storeys 0.5 percent of lots can carry one (A2).
3. **The crowd gets denser on a longer block, not thinner.** It is a number of people in a box
   round her, so on blocks of 12 the same walkers and cars stand on 0.76 of the street: 1.32 times
   as many a pixel, where plan-opus.md says "30 percent further apart" (A3).
4. **The camera is asked for a lead that breaks a number the same plan says does not move**, and
   is put before the pull request it is filed to wait for (A4).
5. **The vehicles' real sizes, the entry's band `now`, are put behind the whole kit** and its
   one-by-one review, though the two touch different files by the plan's own word (A5).
6. **A building's shadow by its height replaces a shape the player gave and confirmed**, and is
   told as "changes only how far the union is swept" (A6).
7. **Missing**: the calm zone's rule that fails on a block of 12; the pacing beat of 8 tiles that
   no longer reaches a junction; how the curb-or-middle rule reads when the kit models the curb;
   one owner of a front's arithmetic; the three-tile sidewalk on the first picture (B).
8. **plan-opus.md is right, and design-fable.md wrong or silent**, on the two cameras the people
   are drawn from, on the walk to the nearest calm area (19.1 s, not 18.1), on the height rule,
   on one scale as the rule for furniture, on the look-ahead up the screen, on the fuller list of
   numbers that follow the block, and on showing whole screens at three block sizes (C).

## A. What is wrong

### A1. The door at K (plan-opus.md 3.1 to 3.3, section 8's "told")

plan-opus.md takes K from the crowd's walker and the crowd's car, models a door of 2.1 m in a frame
of 2.2 m (40 px of opening, 42 with the frame) and tells the player: "the parents are drawn from a
lower camera than everything else and stand 42 px tall, as tall as a door; the walkers are 34".

**Who is drawn from the lower camera** (`PITCH` in each model's script under `docs/evidence/`):
the parents at 25 degrees (`mother.py`), and the policeman on foot at 25 as well (`policeman.py`),
with the guard and the robber built on him (`guard.py` and `robber.py` import him). The crowd's
walker and every vehicle are at 40 (`walker.py`, `car.py`). So "than everything else" is wrong: the
figures the game sends to a door are on the parents' camera. A man a vehicle lets out goes in at a
door (`EventInstance.go_in_at()`), and she stands at her own every morning.

**Measured** (`probes-fable/p8_people_and_doors.out.txt`, each standing picture's top above its
ground point; the sheet `p8_people_and_doors-x4.png` stands each figure at both doors):

| Figure | Top above its ground point | plan-opus.md's opening of 40 | design-fable.md's of 54 |
|---|---|---|---|
| Mother | 43 from the front, 44 from behind | 3 to 4 px over it: the door is 0.91 to 0.93 of her | 1.23 to 1.26 |
| Father | 43, 44 | the same | the same |
| Policeman on foot | 39, 41 | level with it: 0.98 to 1.03 | 1.32 to 1.38 |
| Crowd walker | 34 | 1.18 | 1.59 |

A real door of 2.03 m is 1.21 of a person of 1.68 m. plan-opus.md gets that ratio for the walker
alone. Its own table says why: "drawn as she is she reads as 2.2 m", and the door it models is
2.1 m.

**What it costs.** The player's words are "right now for example the door is also too small"
(inbox #2348), said of pictures with her and a police car at a door, and the option they chose
reads "doors as tall as a person". A door whose opening ends below her hair, at her own house
first, does not answer that; it is today's complaint at a smaller margin (today the opening is 26
of her 43). The sheet shows it without a number: in the top row her head touches the frame.

**What is right in it** is the finding itself, which design-fable.md missed (C1): the people are
not on one scale, so no single door is true to all of them. The pick has to say whose door it is.
plan-opus.md picks the crowd's; the door is used and looked at by the other group.

### A2. The water tower (plan-opus.md 3.3, 5.3, 5.5)

"A water tower 9 m on its stand, 172 px tall and 100 wide"; "a tower of 172 px stands within 20 px
of the front of a roof 6 rows deep, within 84 px of the front of one 8 rows deep".

- **172 px is the tower's height alone.** It also stands on ground: plan-opus.md's own probe gives
  the tank as 64 px deep on the screen (`probes-opus/scale_projection.out.json`, "water tank, 4 m
  deep"). Put through the same camera, the picture from the front of its foot to the far rim of
  its top is **236.6 px** on a stand as wide as the tank and 228.6 on a stand 3 m square
  (`probes-fable/p9_tower_on_a_roof.out.txt`).
- **A roof of six rows is 192 px.** The tower does not fit it at any place: with its top inside
  the lot its foot hangs 37 to 45 px over the front wall. A roof of eight rows (256 px) holds it
  only with its foot within 19 to 27 px of the roof's front edge, which is the row
  `Building._roof_interior_cells()` keeps free ("never on the perimeter row or column, so nothing
  overhangs the silhouette the parapet and edge tiles already draw").
- **Which lots that leaves**, from 6,312 lots of 40 cities on a block of 12 under plan-opus.md's own
  height rule: a front of two storeys, 57 percent (the lots as deep as the block, whose roof is
  eight rows); a front of three storeys, 0.5 percent. Homes and shops roll two or three storeys and
  roll the water tank three times in seven (`Building._RESIDENTIAL_KINDS`), so half the roofs that
  roll a tank cannot carry it, and every roof that can carries it in the same spot.
- **The layout cannot place it.** `Building._furniture_span()` answers how many roof cells a
  thing's base takes from its picture's width, and `_roof_layout()` reserves one cell or two; a
  base of 100 px is four. The count is a share of the roof's interior cells
  (`_FURNITURE_DENSITY`, 0.15 for homes), so a roof of 12 by 8 tiles rolls nine units. 5.7's rule
  that a size read off a picture becomes a constant first is the right rule; 5.5 does not apply it
  to its own largest part.

design-fable.md's tower (84 units to its tip) makes a picture of 84 px and fits 59 to 72 percent of
lots; it is small for a real one (3.4 m at K). Neither size is the answer (D3).

### A3. What a longer block does to the crowd (plan-opus.md 4.2, 4.6)

"The crowd is a population of the field round her, not of the city. So a route of three blocks has
the same events and the same people as today, 30 percent further apart." And in the guarantees:
"longer lanes hold more cars at the same count".

The first half is right and the conclusion is backwards. The crowd is a fixed number in a box of
1,600 px a side round her (`Tuning.CROWD_FIELD_RADIUS` 800; 200 walkers and 34 cars in the first
act), "so it does **not** scale with the lattice" (**balance**). A box that size holds 11,429 px of
street today and 8,655 px on blocks of 12 with plan Q's streets
(`probes-fable/p10_numbers.out.txt`, section 1). The same people on 0.76 of the street are **1.32
times as many on each pixel of it**, walkers and cars alike, and a walk of three blocks is 1.29 to
1.36 times as long, so she passes 1.7 to 1.8 times the walkers on it.

That is the side **balance** warns of ("A lane has a **capacity**, and past it the arterial jams
solid and no controller helps"), not the side plan-opus.md's guarantee row expects.
design-fable.md has the direction right (its proposal 7) and no number; both measure at the flip.
For one plan the sentence in 4.2 goes, and the flip's measurement is read for a jam, not for
emptiness.

"The same events" is a derived density as well, which **balance** forbids ("Never derive a
density"); B2 is one row for which it is false.

### A4. The camera (plan-opus.md 4.2, 4.5, 4.6, section 7's G′)

- **4.5 asks for a lead of 176 px walking across and 120 px walking up**; today's is 46
  (`Stroller.CAMERA_LOOK_AHEAD`), 0.7 of it up and down.
- **4.2 says `Tuning.OUT_OF_SIGHT` "keeps its pixels"** and 4.6 that nothing can break "nothing
  appears in her view", since "the screen and her speed keep their pixels". `OUT_OF_SIGHT` is 420
  because of the lead: its comment reads "its far corner is 367px away;
  `Stroller.CAMERA_LOOK_AHEAD` can push that to about 410 on the trailing side. 420 is the first
  round number outside it". With a lead of 176 the far corner is 528 px from her, 108 px inside
  the view past the distance at which a thing is created or deleted; with 120 up the screen, 439
  (`p10_numbers.out.txt`, section 2). Nine files read the lead by name, among them the director's
  reach, the warned-first watch, the walk's siting and the bridge's entry for cars.
- **A lead of 176 leaves 144 px of view behind her**, where it is 274. A pursuer at the top of its
  band closes 144 px in 2.6 s and 274 in 4.9 s: what comes from behind is seen half as long.
- **"The camera (leafy-moose) is in by now"** at G′. The entry's item is filed to wait for the
  streets of golden-pelican being in the game (`docs/todo/2026-12-14-leafy-moose/`,
  `the-camera-in-the-game.md`: "Waits on: the design, and the streets of the entry golden-pelican
  being in the game"). G′ is the pull request that puts them there, so each waits for the other.
- **It hands the camera a job its entry reads out**: "The camera's job is therefore alleys, danger
  and what she steers toward, and not making wider streets playable" (the entry's README). "The
  camera looks further ahead to make up for it" is among what section 8 tells the player as settled.

design-fable.md's 110 px up the screen passes 420 by 12 px too, and it says so nowhere; it does
hand its three figures to the camera's design as facts, which is the form to keep (D6).

### A5. The order: the kit before the vehicles (plan-opus.md section 7)

The order is S, A to F, K0, M1, G′, M2, M3, M4 and then H to K. The reason given is the player's
"nothing with vehicles is judged before it is seen at the right sizes".

- **Those words are about the vehicles' sizes** (inbox #2336 in amber-lemur, before #2348), and the
  entry's band `now` rests on "let's focus on the size first". The models of the repair van (#2316),
  the ice cream truck (#2318), the moving vans (#2327) and the backing truck (#2328), and the pull
  requests #2341 and #2342 the task lists with them, wait for H to K.
- **K0 is a gathering pull request on which the player says yes to every part of the city one by
  one** (**illustrated-png**), and M2 to M4 install what was said yes to. Its length is the
  player's, not the plan's. Putting H to K behind it puts the work in the band `now` behind an
  art review of unknown length.
- **plan-opus.md says itself that nothing forces it**: "the other order (H to K first) is possible,
  since the two touch different files".
- G′ is common to both, and after it the two lines are independent. One plan runs them side by
  side (D7).

### A6. Shadows (plan-opus.md 5.2, 5.5)

- **"`BuildingShadows` keeps its rule of a union of footprints and changes only how far the union
  is swept."** The rule is not a sweep. It is two tests on tiles (`src/city/building_shadows.gd`):
  a tile is shaded when the tile to its north-east is a building's, and is the corner triangle
  when the tile to its north is one and the tile to its north-east is not. A shadow of 125 by 80 px
  for one building and 209 by 134 for the one beside it is a new rule and a new class body.
- **The one-tile shape is the player's**, word for word in PLAYTEST-66 ("can we do a one tile
  diagonal shadow from all buildings ... this should make alleys more obvious since they will have
  part of those shadows, too") and confirmed by them the next day (the record M122). The record
  striped-raven rejected a falling shadow that slides further along the light because "the player's
  word is vertically, and a building's own shadow is one tile at any height". The new words name
  the water towers' shadows; that "etc etc" reaches the buildings' is a reading, and it replaces
  something they asked for, so it is theirs to decide (**playtest-feedback**). plan-opus.md tells
  it with no cost named and nothing to fall back on.
- **What it does**: with plan-opus.md's height rule a front may have five storeys, whose shadow is
  209 px west and 134 px south: a street running up is 224 wide. An alley two tiles wide lies
  wholly in shade beside any front of two storeys (84 px), where the shape was asked for so that
  an alley has "part of those shadows".
- **A roof thing's shadow as a rendered picture** ("white with its coverage as alpha", 5.2) is the
  form striped-raven rejected for roofs: "two that overlap are darker than one, and it cannot be
  cut at an edge". The game lays roof shadows as areas that never overlap, cuts them at the roof's
  edge and moves the rest down the wall (`ShadeArea`, `RoofShadows`). The kit has to hand an
  outline. design-fable.md 4.4 does, and does the same thing to the building's shadow with a
  fallback named; it does not cite PLAYTEST-66 either.

### A7. Street trees (plan-opus.md 5.5)

"Street trees are young trees, 5 m (96 px), and are planted where the crown covers no road: along
the north sidewalk of a street across ... and along streets up (it falls on the sidewalk ahead)."

The rule guards the cars and leaves the walkers. On a street running up the crown covers 48 to 96
px of the sidewalk north of the trunk, one and a half to three tiles of the ground she walks,
where a walker is 34 px. The reason trees are rare stands in `src/city/street_trees.gd`, in the
player's words of 2026-09-12: "trees make it harder to spot events like yeller, dog walker, etc."
On the north sidewalk of a street across the crown lies on the front
"between its doors", which is where the shops' windows and the day's posters are. And a run has
"pits on both kerbs" today; dropping the south curb halves the trees of every run across the
screen, a placement change nobody asked for. design-fable.md's tree is as tall (80 by 92) and says
only that it is not measured, so this is open on both sides (D3).

### A8. The numbers the player is asked with (plan-opus.md 4.1, section 8)

- **"A screen shows 0.66 of a block."** The figure is the screen's area over the area of a block
  and its street (640 × 360 / (608 × 576)). Along the screen it holds 1.05 periods across and 0.62
  up: a block is 384 px, and walking across she sees it whole with the box at each end
  (`p10_numbers.out.txt`, section 3). The question's three options carry the area figure as "a
  screen shows 0.83 / 0.66 / 0.44 of a block", which reads as less than a block in view.
- **Option 1, a block of 10, was not generated.** The probe ran 8, 12 and 16; the row for 10 in 4.1
  is arithmetic with the measured cells left empty. Run now (`p6_block10.out.txt`): 40 of 40 cities
  are made, the nearest calm area is 50 tiles of walking (17.4 s), and a street's three sections
  are 96, 128 and 96 px, so two of three are shorter than a fire truck (111 px) where on 12 none
  is. The city's eight suites on a block of 10 fail on the same calm zone relation as on 12 (12.8 s
  against 11.3) and on her building's roof (`p7_suites_block10.out.txt`).
- **Which pick goes to the player.** A question is for a pick that cannot be built, that is very
  costly to undo, or that builds less than the player asked for (**board**). The block of 12 is
  their own ratio (three for two), can be built, and is costly to change only after G′; the first
  picture comes before G′ and shows all three. The pick that builds less than their words, the
  sidewalk staying 64 px where they sketched three tiles, is the one plan-opus.md tells (D8).

### A9. Smaller points

- **The atlas** (5.8): "twice as large each way and half as many on a facade: the buildings' page
  about doubles". The page holds each picture once, however many a front draws: 82 pictures today,
  40 of them wall, window, door, shop and roof parts (`p10_numbers.out.txt`, section 5). Twice as
  large each way is four times the pixels: up to 0.96 megapixels for that page where the plan
  counts 0.5, and with the 0.4 it adds for towers, trees, lamps and signals about 1.4 of the 2
  megapixels it sets as the budget. It holds; the margin is half what 5.8 says.
- **The paving** (3.3, 5.4): a slab of 0.664 m is 10.67 px, "two by three to a tile". Three joints
  to a tile fall at rows 0, 10.67 and 21.33, so a joint one pixel wide lies on its two rows as
  0.50 and 0.50, 0.83 and 0.17, 0.17 and 0.83: three joints drawn three ways, repeating every tile
  (section 4). Two or four to a tile draw every joint alike.
- **The backing truck's loading door** (section 6): "the kit draws a loading door where it backs in
  on a street across". The truck stands on any sidewalk tile against the building
  (`EventCatalogue._reversing_lorry()`, `AGAINST_THE_BUILDING`). Only the building north of a
  street shows it a front; on the south sidewalk it backs toward a roof's edge. And a front that
  draws a door for today's truck is a front told about the day's events, which 5.7's list ("a
  loading door's bay") passes over.

## B. What is missing

### B1. The calm zone's rule fails on a block of 12

plan-opus.md 4.3 changes no rate "ahead of the measurement" and its B runs the generator's suite on
a fixture of 12. That suite fails there on three checks of one relation
(`probes-fable/p5_suites_block12.out.txt`; `tests/test_generator.gd`,
`_test_a_calm_zone_is_a_route_rather_than_a_lap`): a zone of two by two blocks is crossed corner to
corner in 14.8 s and fills the meter in 11.3 s (`Tuning.SLEEPINESS_CALM_ZONE_MULTIPLIER` 21), so
one traverse is the whole meter. A single block: 5.9 s against 5.7. It is a relation and not a
setting (**balance**: "decide whether the relationship or the number is wrong"), and plan-opus.md
decides neither. A fourth check fails on her building (`tests/test_home_block.gd`, "no roof
furniture on either seed"): on a lot of 12 by 10 tiles with today's four wall rows her roof is six
rows deep and takes furniture, and it holds again once her front is eight rows. In plan-opus.md's
order that is every commit from G′ to M2.

### B2. A beat of eight tiles no longer reaches a junction

The man who shouts (`homeless_yeller`) and the mother who chats (`chatting_mother`) pace a beat of
up to 8 tiles (`RouteSpec...up_to_tiles(8).pacing()`). The catalogue says why that is enough:
"His beat of eight tiles against a block of `Tuning.BLOCK_SIZE` (8) is why the first is the
ordinary case: a beat runs into a junction". A beat that passes neither a junction box nor a side
route makes its placement a wall, and a wall is refused where a route runs along it
(`StreetInvalidation._a_pacing_beat_walls_a_sidewalk()`, `begin_room()`).

Measured over every sidewalk tile of eight cities, both ways along the street
(`p6_block8.out.txt`, `p6_block10.out.txt`, `p6_block12.out.txt`): a beat passes a box or a side
route from 100 percent of places on a block of 8, 84 percent on 10 and **73 percent on 12**. On
blocks of 12 a quarter of the places these two rows stand today turn from friction into a wall, or
are refused on a route. That is a change to what blocks and where things stand, which the player
kept as it is (inbox #2336 in amber-lemur). Neither plan lists it; the beat follows the block, as
the reaches in 4.3's first list do (D5).

### B3. The curb-or-middle rule, which the task asks about

The task's "Measured since": at plan Q across, a van at the curb leaves 27.3 to 27.7 px to the
house, under 28 by less than a pixel, and "the plan should not rest a rule's outcome on a sub-pixel
margin: say how the rule reads at the new scale". plan-opus.md 3.4 repeats the signed table
(centered, 15.9 on each side) and says "nothing moves".

Something does: **the kit now models the curb**, and where "at the curb" is decides the hair. The
clips stood the van 4 px in from the road. plan-opus.md's curb top is 4 px on a street up and 2.4
px on one across. With the van's side on the lattice's line it leaves 31.7 px and stands
centered; 4 px in it leaves 27.7 and stays at the curb; 2.4 px in it leaves 29.3 and is centered
again. The rule's outcome follows a number of the art. Neither plan says which line "at the curb"
is (D4).

### B4. One owner of a front's arithmetic

"The facade stays on the tile grid, so `BuildingFacade`'s windows, entrance and shops stay
addressed by column and row, each now a pair", with a `ROWS_PER_STOREY` that is 1 until M2. The
pair is then written out by each reader: the height roll (`City._height_for()`), her building's
rows (`City.HOME_BUILDING_WALL_ROWS`), the neighbor's window row, the posters' blank cells, the
fire escapes, the fire's pieces, the roof shadows' wall rows, `tests/test_home_block.gd`'s count of
floors. **designing-classes**: "a fact derived from stored data lives in one object that derives it
once". design-fable.md's `FrontGrid` (its 4.1, pull request L) is that object and costs one pull
request that changes nothing she sees.

### B5. The sketch the player drew is on no picture

S shows the corner at K and whole screens at three block sizes. The three-tile sidewalk, the one
thing of inbox #2348 the plan does not build, is shown nowhere, so "told, not asked" leaves the
player nothing to overturn it on. design-fable.md's first picture has the panel.

### B6. What an event stands at a front

5.3 leaves out of the kit "what an event stands", to be "modelled at K when it is next drawn".
Named and not scheduled: scaffolding drawn for a storey of 32 px stands at fronts of 64, the
checkpoint's hut keeps a door of today's size beside doors of 40, and the café's tables stand at a
shop front twice as wide, for as long as nobody next draws them. Modelling one at K also changes
its silhouette and with it its body (**events**: "solid at half its silhouette"), which the signed
plan's table of what shuts a sidewalk lists as unchanged. design-fable.md does not name them at
all. One plan needs the list and a place in the order (D7).

### B7. Tile counts pitched against a block of 8 that do not read it

4.3 lists what reads `BLOCK_SIZE`. These do not read it and were set against 8, each to be read
once in A: the pacing beat of 8 (B2); the plaza of 4 tiles in a commercial block
(`CityGenerator.SQUARE_SIZE_TILES`); the apartment court of 10 in a mass of 22, whose comment
holds a traverse relation of its own ("crosses in 4.9s against the 5.7s it fills in"); the crane's
strip of 7 (`RoadClosure.CRANE_REACH_TILES`); the search of 10 tiles for a crossing
(`NearestCrossing.SEARCH_TILES`). plan-opus.md's B names the courtyard and the lessons' route;
design-fable.md names none.

## C. Where plan-opus.md is right and design-fable.md wrong or silent

1. **The people are drawn from two cameras** (3.2). design-fable.md 2.2 takes her model as "45 /
   0.766 = 58.7 units high", the vehicles' camera; `mother.py` renders her at 25 degrees and her
   model is 46 units. Every width "true to her" in that table is 1.28 times too large (a door leaf
   31.5 for 24.6, a shop front 174.8 for 137), and "the crowd's car ... is 2.5 by 1.3 m" is 3.2 by
   1.7 by her and 3.7 by 1.9 by the walker it was sized for. The sentence built on it, that the
   fronts are no further from her than the vehicles, goes.
2. **One number with each part at its real size is the better rule** (3.3), and "fronts take 2" is
   K's own row for a storey. Where the two differ on furniture K is right: design-fable.md 2.6
   doubles "bollard, signal head, lantern, rail, swing", which makes the quay's lantern 152 px,
   7.9 m, where it is 4 m today and a real one 4.5. K also gives the next part a size with no new
   decision. Its limits are A1 and A2.
3. **The walk to the nearest calm area** (4.1): 45 tiles today and 55 on blocks of 12, 15.7 s to
   19.1 s. Reproduced on the same 40 cities (`p6_block8.out.txt`, `p6_block12.out.txt`).
   design-fable.md's 16.7 s to 18.1 s is the shortest route of 12 cities' route trees; the same
   measure over 40 cities gives 15.3 s to 20.9 s. Its reason is wrong as well:
   `CityGenerator._too_near_the_home()` turns the 30 tiles into a clearance in blocks, the least
   `d` with `d × period − BLOCK_SIZE` over 30, which is 3 at blocks of 8, 10, 12 and 16. The
   nearest calm area is three blocks away at every size, so its walk grows with the block, as
   plan-opus.md says ("the route keeps its blocks").
4. **The height rule** (3.3). design-fable.md keeps `City.MAX_HEIGHT_FRACTION` (0.55 of the lot),
   which on a lot of 12 rows is three storeys for everything: the civic fronts lose their fourth
   and the big building, "what a player navigates by" (`City._HEIGHT_TILES`), stands no higher
   than a house, where today its cap of 4 rows is a row over the tallest home. plan-opus.md's
   rule (two rows of roof kept) leaves it five storeys.
5. **The look-ahead up and down the screen is 0.7 of 46** (`Stroller.OBLIQUE_Y`), not 0.643: the
   next junction box comes into view 44 px into a block today and 172 on 12, plan-opus.md's
   figures.
6. **The fuller list of what follows the block** (4.3): `ResistanceDirector.NEAR_THE_MARK`,
   `StreetTrees.STREET_TREE_PIT_SPACING`, `ParkPeople`'s block area, `MastSites`' block middle and
   `RoadClosure`'s rect are missing from design-fable.md 3.4. And `Tuning.EVENT_DRAW_AHEAD`: the
   signed plan (3.1, third rule) keeps its value; design-fable.md lets it grow "with no edit",
   against the plan it signed.
7. **Whole screens at blocks of 10, 12 and 16 on the first picture** (S). The block is
   design-fable.md's own largest cost to play, and its step 0 shows one corner.
8. **What it names that design-fable.md does not**: what is not in the kit (B6, the escape's
   interior), the burning building's fire refitted to the new front (its pieces are cut for
   today's windows, `BuildingFire`), a crown over the road, the yellow line already 4 px wide
   (two halves of 2), a check of the pages' size in every pull request that installs a part, and
   the visible result of the footprint rule in metres (a sidewalk across is 3.98 m and one up
   2.56 m).
9. **The storeys arrive in B on a fixture of 12**, before the flip, so the generator's cuts at
   three rows are tested before a seed's city changes.

## D. What follows for one plan

1. **K = 25 is the city's one number, with one stated exception: the door.** Every part is
   modelled at its real size at K (plan-opus.md 3.3). The door's opening is sized for the people
   who stand at it, who are drawn from the lower camera: 52 to 54 px (her 43 to 44 at a real
   door's 1.21), which is design-fable.md's door, in a storey of 64. A walker reads small at it,
   as beside her today. The parents and the policeman keep their pictures (the player: people
   keep their size). The first picture stands the mother, the policeman and a walker at both
   doors, 40 and 54; `p8_people_and_doors-x4.png` is that panel in flat rectangles.
2. **Both keep, and nothing is disagreed on**: a tile of 32 px; a storey and a bay of 64; a shop of
   two bays; plan Q's streets; a block of 12; 11 by 11 blocks; walking speed 92; no reach and no
   crossing time moved; a kit assembled by the game; one view; the vehicles' camera and shading;
   direct PNG families on one gathering pull request; no building under three rows.
3. **What stands on a roof or a sidewalk is sized by what must hold it and by what it hides.** A
   water tower's picture fits a roof of six rows with the front row free (160 px from foot to far
   rim), its foot's cells come from the kit's table, and `_roof_layout()` reserves them. A street
   tree is the tallest whose crown hides no walker on the sidewalk behind its trunk, judged on the
   first picture beside a man who shouts; its planting rule stays. The height rule is
   plan-opus.md's (C4).
4. **The curb-or-middle rule is stated on the lattice's line**: a van's footprint is measured from
   the edge of the sidewalk's band that `StreetLattice` hands out, never from a drawn curb. Then a
   van on a street across leaves 31.7 px and stands centered with 3.7 px to spare, and on a street
   up leaves 13.8 and stands at the curb. The suite of the signed plan's 5.4 fails a rule whose
   outcome turns within one pixel.
5. **What moves with the block, decided before the flip**: the calm zone's rate (design-fable.md's
   14, or the rule given up, with its three checks) and the pacing beat (12 tiles, so that it
   reaches a junction as today), each regenerating `docs/COSTS.md`; plan-opus.md's list of 4.3 and
   B7's are read in A. Measured at the flip and not derived: what a day places, the walked days,
   the lights' wave at 2 and 3, and the crowd for a jam (A3).
6. **The plan asks the camera for nothing and hands it facts**: the three both plans have, with
   two more: the lead is the number `OUT_OF_SIGHT` and nine readers are built on, and a lead ahead
   is view lost behind. The flip does not wait for the camera.
7. **The order.** The first picture (D8). Then the signed A to F, with design-fable.md's `FrontGrid`
   and plan-opus.md's storeys on a fixture of 12. Then one flip (streets and blocks; both agree).
   After it two lines side by side: H to K, the vehicles, as signed; and the kit (the gathering
   pull request, the ground, the fronts, the roofs, the furniture, then the event things of B6).
   Neither waits for the other.
8. **The first picture and the player.** It shows: today's corner; the corner at K with both
   doors; the same with a sidewalk of three tiles and a van on it; whole screens at blocks of 10,
   12 and 16; a roof with a tower; the shadows as today (one tile, the towers' own on the roofs)
   beside shadows by height. One question goes on the board, the sidewalk (design-fable.md's, its
   options 1 and 2): it is the one pick that builds less than their words. Told, with the picture:
   the block of 12 (and that changing it after the flip costs a save and the recipes), the door,
   and the building's shadow kept at one tile until they say otherwise.
9. **A building's shadow stays the player's one tile.** The models give what they named: the water
   towers' and the other roof things' shadows, as outlines in the kit's table. Shadows by height
   are a panel of the first picture, theirs to take.

## Not checked

- Nothing was rendered of plan-opus.md's kit, since it has no script; p8 and p9 measure sizes.
- The crowd's density (A3) and the beat's share (B2) are counted on the map, not over played days.
- Streets of seven tiles: every Godot probe ran on main's streets of six.
