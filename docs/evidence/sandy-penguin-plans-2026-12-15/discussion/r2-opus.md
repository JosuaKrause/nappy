Objects

The Opus side's answer to `joint-plan.md`. Checked against main at 3b96351b8, the entry on origin/main,
the playtests woolly-elk and amber-lemur, the notes #2360 and #2361, both sides' probes, and one new
probe, `probes-opus-r2/r2_noise.py` (arithmetic on `docs/COSTS.md`; no Godot run). Five points are
disagreed (O1 to O5); each has replacement text. Everything else is agreed, some of it with a
correction.

## Point by point

| Draft | Answer |
|---|---|
| 1, 2 | Agreed, but for the lines O1 to O5 change |
| 3.1 the vehicles straight after the flip, the kit beside them | Agreed. The Opus order gives way: the two lines share no file, and the player's words put the sizes first |
| 3.2 the building's shadow stays one tile | Agreed, and it is a reading, not a question: inbox #2205 in sandy-gecko says building shadows need not match and would otherwise "need to be much longer". The Opus side's second fork is withdrawn |
| 3.3 four rows, even cuts | Agreed, with C1 and C2 |
| 3.4 the curb line at 20 | Agreed, with C3 |
| 3.5 the water tower at 128 px | Agreed, with C4 |
| 3.6 the door | **O3**: the leaf's head at 40 |
| 3.7 trees | Agreed. The Opus rule "crowns cover no road" is withdrawn: the view does not allow it |
| 3.8 events against fronts | Agreed; the refit's readers belong in L (O5) |
| 4.1 the factors | Agreed, with C5 |
| 4.2 the clock, the sleep rate, the calm rate, crowd, beats, routes, the lattice's own lengths | Agreed, with C5 |
| 4.2 the bar's fall at 5.1 | **O2** |
| 4.3 what is kept | Agreed, but for the line of the radii (O1) |
| 4.4 the field's radii kept | **O1** |
| 4.5, 5 where it is measured, the order | **O5** |
| 6 checks | Agreed, with one added (O2) |
| 7 the question | Open and rightly asked; the wording is corrected in **O4**, and a second question is added in O1 |
| 8, 9 | Agreed, with C5 |
| 10 the first step | **O5** |

## O1. How far noise carries (4.4, and 4.3's line of the radii)

**What is wrong.** The player: "well timings and noise etc need to be scaled, too" (inbox #2361). The
draft keeps every field's radius, scales other things, and tells the player so in half a line. That is
less than they asked for. By **board** and **playtest-feedback** a pick that narrows their words is asked
and not built until they answer. Its reasons are also weaker than they read:

- **"Scaled by 4/3, a pass costs a third more" holds only if the loudness is not scaled with it.** A city
  scaled in proportion has fields 4/3 as long and rates lower by about as much. With outer radius x4/3
  and peak x0.8 the street musician's pass at 20 px is 11.4 points (12.1 today) and the shouting man's
  13.7 (14.5). The draft's own choice gives 15.8 and 18.6 (probe, section 4).
- **34.7 points is not what a pass costs.** It is `walk_through_cost()`, straight through the middle at
  full loudness. `docs/COSTS.md`, "The pass", has the musician at 12.0 at 20 px. Two in a row are
  about 24 of the bar's 100, not 69.
- **"Crossing stops being an answer for 23 rows" counts 12 rows that make no noise** (skip, scaffolding,
  fallen tree: intensity 0). Of the 42 rows that make noise 22 reach the far sidewalk's middle today and
  11 more would at x4/3.

**What is right in it.** For those 11 the far sidewalk must stay a way past: "all obstacles should be
routable around by eg crossing to the other side of the street" (PLAYTEST-69). The street's width is set by
the vehicles, so a reach that stops short of the far sidewalk is tied to a vehicle's size, the one reason
#2361's reading allows for keeping a number. A noise that already carries across has no such tie.

**Replacement for 4.4's decision** (its bullets on the excitement bar, the crowd, the beat and the routes
stay; its numbers of 34.7, 46.3, 93, 69 and "23 rows" go):

> **Decided: a noise that already carries across the street carries 4/3 as far, and a noise that stops short
> of the far sidewalk keeps stopping short. The second half is asked (`noise-on-longer-blocks`).**
>
> - **Scaled**, the rows that sound at a place or along a street and reach the far sidewalk's middle
>   (128 px) today: the man who shouts, the street musician, the leaf blower, the ice cream truck, the
>   loudspeaker, the curfew's announcement, the protest, the police patrol, the army column, the unmarked
>   van, the night raid, the fire truck, the firefight, the truck backing in. Outer radius, a leaf
>   blower's core reach and inner radius x4/3; the inner radius is kept where the core ends the day (the
>   firefight, the truck backing in), since that is a body's. Where the telegraph is a walk out of the
>   field it takes x4/3 too: `Tuning.required_telegraph_time()` is that distance over her walk.
> - **The peak comes down so that a pass costs what it costs today**: about x0.8, set row by row from
>   "The pass" at 20 px in `docs/COSTS.md`. No row changes its role (6).
> - **Kept**: a noise that stops short of the far sidewalk (the dog walker 105, the schoolchildren 120, the
>   poster crew 110, the cyclist 90 and the rest), because crossing the street is the way round it; what
>   is sent at her or chases her (the loose dog, the pigeons, the chases, the robber), tied to the screen
>   and a person's reaction; day 14's explosion, a scene of its own; every row that makes no noise.
> - **Measured effect** (arithmetic, `r2_noise.out.txt` section 4; the cost table is the measurement): the
>   shouting man covers 95% of a period (94% today, 71% kept), the musician 86% (85%, 64%). The far
>   sidewalk gets dearer: 6.1 points past the shouting man where it is 1.2 (4.5 with radii kept).
> - **Placement** is measured with it (`tests/probes/placement_rows.gd`, main and branch): a wider field is refused
>   more ground by a route's junctions, a calm area's inside and a region's doors (`MastSites` reads the
>   loudspeaker's own reach, and all six masts must still find a place).
> - **A street running up**: the two silent vans and the playground stop short of its far sidewalk and cost
>   nothing either way; the loose dog is sent at her. Nothing is lost there.

In 4.3 the line "The radii of the catalogue's 63 rows | 4.4" becomes "The radii of a row that makes no noise,
stops short of the far sidewalk, or is sent at her | 4.4". In section 1 "A field's radius is kept, and
section 4.4 says why and what it costs" becomes "A noise that carries across the street carries further by
the same factor; one that stops short of the far sidewalk keeps doing so (4.4, a question)". In section
7's told list "and a field of noise keeps its size while the quiet between two of them is scaled" goes.

**Added to section 7:**

> ### noise-on-longer-blocks
>
> - **Question:** does every noise carry further on the longer blocks, or only those that already carry
>   across the street? (my pick is built only after you answer; only the noise step waits)
> - **Context:**
>   - **Your words:** "well timings and noise etc need to be scaled, too" (inbox #2361 in woolly-elk). And
>     earlier: "all obstacles should be routable around by eg crossing to the other side of the street"
>     (PLAYTEST-69).
>   - **They pull apart** because the blocks grow by half and the street she crosses does not: its width
>     comes from the vehicles. A noise that carries a third further reaches the other sidewalk more often.
>   - **Today** 42 things in the game make noise. 22 are heard in the middle of the other sidewalk (the man
>     who shouts, the street musician, the leaf blower, the loudspeakers, the fire truck). 20 are not (the
>     dog walker, the schoolchildren, the poster crew, the cyclist).
>   - **Option 1, what carries across the street today carries a third further; everything else stays as it
>     is, what runs at her or chases her included.** A
>     shouting man fills as much of a block as today and walking past him costs about what it does today.
>     The dog walker is still passed for free from the other sidewalk. Passing a shouting man from there
>     costs about 6 points of the bar's 100 where it costs 1.
>   - **Option 2, every noise carries a third further.** For 11 more things, the dog walker among them, the
>     other sidewalk is no longer out of earshot.
>   - **Option 3, no noise carries further.** Only the quiet between two noises grows. A block has more
>     silent sidewalk than today, and each pass costs up to a third more, because the bar falls more slowly.
>   - **Changing it later** costs one table of numbers and its measurement; no city and no save changes.
> - **My pick:** option 1. It scales noise as you asked wherever crossing the street is not what saves her.
> - **You:** 
> - **Me:** 

**If the player takes option 3**, O2's condition binds the wall line as well. The sentence "the noise pass
after the sizes is the player's" stays: #2361 says noise scales, not that their pass is done.

## O2. The bar's fall at 5.1 takes the protest off the routes (4.2)

**What is wrong.** A row's role is worked out from the fall. `EventScheduler.role_for()` calls a row a wall,
and takes it off every route, at `walk_through_cost()` of 48 or more (`WALL_WORTH_OF_COST`). With radii kept,
a fall of 5.1 moves the protest from 46.4 to **51.7** (0.9 a second over the 5.85 s inside). Its comment in
`event_catalogue.gd` says what follows: "a protest is where a resistance task sends her ... a protest off the
corridor is a task she cannot reach". It also breaks "the overall placement logic will still stay the same"
(inbox #2336 in amber-lemur). And "a pass costs about a tenth more" is the full-loudness figure again: the
pass at 20 px goes up by 30% for the musician and 28% for the shouting man.

**Replacement for the last two sentences of the row's measured effect** ("A pass costs about a tenth more
..." and "At three quarters ..."):

> The fall and the noises' reach move in one pull request (T3): alone, the fall makes the protest a wall
> (`walk_through_cost()` 46.4 to 51.7, the line at 48) and a pass 28 to 30% dearer. With 4.4's scaled rows the
> protest is 47.2 and no row changes side. A row that is kept costs 0.9 points more for each second inside
> it: the dog walker 42.7 to 44.7. At three quarters, 4.5, the bar takes 43 s and a period gives back
> 14.8, less than today.

**Added to 6:** "no row of the catalogue changes its role (`EventScheduler.role_for()`) between main and T3:
the dog walker and the protest stay friction, the leaf blower stays a wall, and the line of 48 is not moved to
make it so".

## O3. The door's leaf at 40 puts the bar back across her head (3.6)

**What is wrong.** The mother and the father reach 43 to 44 px over the ground. A leaf whose head is at 40 has
its transom bar at 40 to 42, across her hair at her own front door. That is the first row of
`p8_people_and_doors-x4.png`, the door `critique-of-opus-by-fable.md` A1 rejected for that reason. What a player
reads as the door is the leaf. The words are "the door is also too small", and the option they chose says
"doors as tall as a person". At 40 the leaf is 0.91 of a parent.

**Replacement for 3.6's decision and second bullet:**

> **Decided: the opening is 54 by 32 px, its leaf's head at 48 px with a transom light of 6 above it. The
> walkers keep their pictures.** 48 is 1.09 to 1.12 of a parent and 1.17 to 1.23 of the policeman, so no head
> crosses the bar; a walker (34) reaches 71% of it, where at a plain opening of 54 they reach 63%. At K the
> leaf is 2.5 m and the opening 2.8 m, a tall old street door.

Section 1: "with its leaf's head at 48 px, clear of a parent's head (3.6)". Section 7's told line: "a door is 54 px
with its leaf at 48". Section 10: the leaf at 48.

## O4. The sidewalk question's wording (7)

**Is it open?** Searched: sidewalk, tile, three, wide, margin, in `docs/playtests` and the records. Their rule
(the sidewalk is a van and a margin too small to pass) and their sketch (three tiles) are both theirs and pull
apart, and the pick builds less than the sketch, so it is asked. The road is not: "no margin over that needed,
really" and "we don't need to add the margins" answer it.

**What is wrong in the wording:**

- "(built on my pick)" contradicts section 10, where the flip waits for the answer. **board**: a pick that
  narrows their words is not built before they answer.
- The sketch is quoted without its "although we could", and the later choice is left out: the question they
  answered "option 1" to had "three per sidewalk instead of two" in the option they did not take.
- Option 2's "288 px of the screen's 360" counts a road of three tiles, which the question does not offer: with the
  road at 64 a street running across is 256.
- Option 2 does not name their own main test (amber-lemur, statement 11), which it fails without a moved camera:
  from the middle of her sidewalk the far one ends 208 px away and the screen 180, so 28 of its 96 px are off.
- "Your one and a half goes into the blocks" explains nothing.

**Replacement, whole:**

> ### sidewalk-two-or-three-tiles
>
> - **Question:** does the sidewalk stay two tiles wide, the width a real-size van shuts, or become three as in
>   your sketch? (the wider streets and blocks wait for your answer; the steps before them do not)
> - **Context:**
>   - **The picture** shows both on the same corner, with a delivery van and her beside it.
>   - **Your sketch:** "although we could change the relative size of tiles. sidewalk and road become three
>     tiles and everything scales so that the relative size stays the same" (inbox #2348 in woolly-elk). You
>     then chose the city drawn bigger round the people. The other choice on offer, which you did not take,
>     was the finer grid with three tiles a sidewalk. Neither says how wide the sidewalk is in the bigger city.
>   - **Your rule:** "for a van to block the sidewalk it will need to block the whole sidewalk. plus a tiny
>     margin that is not enough to walk past? that's kind of the size of sidewalk we need to aim for" (inbox
>     #2336 in amber-lemur).
>   - **They pull apart** because the vans and she keep their sizes: a van covers 32 px of the sidewalk's depth
>     on a street running across the screen, and she needs 28 to pass.
>   - **Option 1, two tiles (64 px, as today).** A parked van shuts its sidewalk on every street. Both
>     sidewalks stay on the screen as she walks along. The houses grow to twice their height and the
>     sidewalk does not, so a street looks narrower between its houses than today.
>   - **Option 2, three tiles (96 px).** The sidewalk grows with the houses. A van in its middle leaves 32 px on
>     each side on a street running across, so she walks past it there and it no longer blocks. The street is
>     256 of the screen's 360, and almost a third of the other sidewalk is off the screen unless the camera moves
>     toward the street's middle. Seeing both sides in full is what you called the main test.
>   - **Option 3, two and a half tiles (80 px).** A van still shuts it, 24 px on each side. The curb falls in
>     the middle of a tile, which the walking grid, the lanes and the route search each need a rule for. It is
>     not on the picture.
>   - **The road is not asked:** you said two cars and the yellow line, no margin.
>   - **Changing it later** costs the new city's measurements again; after the streets have changed in the game
>     it also drops saved runs once more.
> - **My pick:** option 1. It keeps your rule about the van, and the houses, shops and blocks still grow round the
>   people.
> - **You:** 
> - **Me:** 

## O5. The first step and the cut of the later ones (5, 10, 4.5)

**The first step is more than one judgement and cannot be built from its text.**

- Eight panels carry four further choices (tower, shadow, tree, doorstep) with their variants. Each needs models,
  and none is needed to judge the scale. The kit's pull request shows every part beside today's for a yes one
  by one anyway (**illustrated-png**). The entry's item asks for one corner beside today's and blocks of 10, 12
  and 16.
- "The vehicles from their installed pictures" is wrong: no vehicle is installed at real size. The pictures are in
  `docs/evidence/how-big-the-vehicles-are-2026-12-14/models/1.90/`.
- It names no canvas, no path and no starting script, though the composer exists: `places.py` and `screens.py` in
  `docs/evidence/sizes-at-example-places-2026-12-14/` already stand people and 1.9 vehicles on streets of any
  width.
- A script under `tools/` owes the catalogue and the help contract for one use; a model's script lives in its
  evidence folder (**illustrated-png**).

**Replacement for section 10:**

> **One sheet of four pictures. Its mechanism: the scale of the city is seen before it is built.** Opus builds it
> (it is drawing). No game code and no file under `art/`. It goes to the player in a pull request of evidence,
> `docs/evidence/sandy-penguin-the-corner-at-peoples-scale-<date>/`: `corner.py` (Blender, no window), `sheet.py`
> (the composer), the sheet, its README with the commands.
>
> **Starts from**: `p4_kit_corner.py` (the camera 40 degrees down, the vehicles' four tones, a front that fills its
> lot, paving that repeats), copied into the folder; `places.py` and `screens.py` of
> `docs/evidence/sizes-at-example-places-2026-12-14/`. **Pictures used as they are**: the vehicles in
> `docs/evidence/how-big-the-vehicles-are-2026-12-14/models/1.90/`; the mother with the stroller, the father, the
> policeman and the walkers in `art/illustrated/`; today's fronts from `art/buildings/` through
> `tools/svg-preview.sh`.
>
> **The corner**: 768 by 600 px of the game, shown twice as large in hard pixels: one junction box in the middle
> across the width, the two blocks north of it with their fronts, the street running across, the street running
> up, the edge of the blocks to the south.
>
> 1. **Today's corner**: blocks of 8, streets of 6, today's fronts, the vehicles at real size.
> 2. **The corner as planned**: streets 192 across and 224 up, blocks of 384.
>    - North-east: the middle of her building, four floors of 64 and two rows of roof, her doorstep of 2 by 2 tiles
>      and the walled front yards on both sides of it.
>    - North-west: a building of three floors with two shops of 128 and its door, six rows of roof, the water tower
>      of 128 px on it with its outline shadow.
>    - The building's shadow at one tile. One street tree of 72 px, with the shouting man beside it.
>    - The mother at her door (opening 54 by 32, leaf 48), the policeman and a walker at the other door. A delivery
>      van centered on the street across, one at the curb on the street up, two cars passing.
> 3. **The same with sidewalks of 96** (streets 256 across and 288 up), the van centered and her walking past it.
> 4. **Three whole screens**, 640 by 360, she on a sidewalk in the middle of a block, at blocks of 10, 12 and 16, put
>    together from picture 2's parts.
>
> Under each picture one line of plain words saying what it is. The parts are rough: right in size and colour, plain
> in detail.
>
> **What it decides**: the sidewalk, by the player's answer; by their eye the scale, the block, the door. **What it
> shows as planned and the kit's sheets ask about beside its alternatives**: the tower at 128 and 160 (M3), the shadow
> by height (M3), the tree of 5 m (M4), her front yards (M1). A to F, B2 and L do not wait for it; the flip does.

**The later steps.** B, T, M, N and R each hold more than one mechanism (inbox #2106 in azure-stork: one mechanism,
one fresh builder), no row of this plan names a file, and the row rule as drafted would change today's cities, where B
promises nothing seen. **Replacement for the rows of section 5 that are this plan's** (A to F and H to K stay as signed,
I with 3.4's rule; FrontGrid's and CityKit's own files go where `tools/check_layers.py` puts the data layer):

> | | Mechanism | Files it changes | After |
> |---|---|---|---|
> | 0 | the sheet of section 10 | its evidence folder | nothing |
> | B2 | **every lot holds a floor and a roof**: the cuts of 3.3, the front yard's own kind, the plaza, the courts and the park's distance of 4.2 as numbers of the block. `MIN_BUILDING_ROWS` stays 2 until G: at 2 and a block of 8 every seed's city is what it is today (`tests/probes/no_one_tile_buildings.gd`'s fingerprints); tested at 4 on the fixture of 12 | `src/city/city_generator.gd`, `city_map.gd`, `block_layout.gd`; `tests/test_generator.gd`, `test_home_block.gd`, `test_blocks.gd` | B |
> | L | **one object owns a front's grid** (`FrontGrid`), one tile a bay and a floor. Every reader of 3.8's first list asks it | `src/city/building.gd`, `building_facade.gd`, `city_fronts.gd`, `city.gd`, `poster_walls.gd`, `roof_shadows.gd`; `src/events/simulation/event_instance.gd`, `views/fire_look.gd`, `views/building_fire.gd` | A |
> | G | **the flip**: the lattice's numbers change once: road 3 up, block 12, least rows 4; with them the calm multiplier 15 and the beats of 12, which the suites ask for | `src/autoload/tuning.gd`, `game_save.gd` (format 4), `src/city/city_generator.gd` (the one number), `src/events/data/event_catalogue.gd` (two beats), the recipes by a script, `docs/CITY.md`, `docs/COSTS.md` | F, B2, the player's answer |
> | T1 | **the day's clock and the sleep meter** | `src/autoload/tuning.gd`, `tests/test_meters.gd` | G |
> | T2 | **the crowd's people** on each length of street | `src/autoload/tuning.gd`; measured by `tests/crowd_rig.gd` | G |
> | T3 | **noise**: the bar's fall and the reaches of 4.4 | `src/autoload/tuning.gd`, `src/events/data/event_catalogue.gd`, `docs/COSTS.md` | T2, the answer to `noise-on-longer-blocks` |
> | T4 | **the routes' lengths** | `src/events/data/event_catalogue.gd`, `parts/route_spec.gd` | T3 (one file) |
> | M1 to M4 | **the kit, a family each**: M1 the script, the camera, the table (`CityKit`) and the fronts with their doors, shops, states, fire escapes, posters and front yards; M2 the ground; M3 roofs, towers and their outlines; M4 furniture and the one-of-a-kind buildings. Each shows every part beside today's and waits for the player's yes | a direct PNG family under `art/illustrated/` and its evidence folder; nothing in `src/` but the generated table | 0; M2 to M4 after M1 |
> | N | **a bay and a floor are two tiles**: the grid's numbers, heights in floors, M1's parts | `FrontGrid`, `src/city/building.gd`, `building_facade.gd`, `city.gd` (`_HEIGHT_TILES`, `MAX_HEIGHT_FRACTION` goes), the fire's views | L, G, M1 |
> | O | the ground drawn from M2 | `src/city/ground_tiles.gd` and its tiles | G, M2 |
> | P | roof things from M3, placed by their foot's cells, shadows from the table's outlines | `src/city/building.gd` (`_roof_layout()`), `roof_drawer.gd`, `roof_shadows.gd`; `roof_silhouettes.gd` goes | N, M3 |
> | R1 | trees, lamps, signals, benches and the park's things from M4 | `src/city/tree_pictures.gd`, `street_trees.gd`, `traffic_light_drawer.gd`, `quay_lantern.gd`, `quay_rail.gd`, `scenery_drawer.gd` | M4 |
> | R2 | the one-of-a-kind buildings from M4 | `src/city/building.gd` | P, M4 |
>
> T1 to T4 all write `tuning.gd` or the catalogue, which H to K write too: they go one after another in the vehicles'
> line, T1 to T4 first. A brief reads its file list again from `origin/main` when its step starts. No release is cut
> from G until T4 and K are in: between them the city is large, its day is not yet set, and small cars drive on wide
> roads.

4.5's G and T follow the table: G sets the calm multiplier and the beats; T1 to T4 measure what T does there.

## Signed with these corrections

- **C1 (3.3, what the rule costs).** Add: "A fifth of the lots (1,253 of 6,223) are four or five rows deep and stand
  one floor high whatever their height rolls; today 891 of 6,326 lots are two rows deep and show one row of wall." It
  is the price of four rows and is seen in pictures 2 and 4.
- **C2 (3.3, the front yards).** They keep the player's "no building shall be only one tile high" (inbox #1957 in
  minty-gecko: one wall and one roof at the least) by not being buildings. Say so as a reading, in the told list.
  From G to N they are drawn as today's two side pieces are.
- **C3 (3.4).** 20 is within the player's words: a gap of 24 at the curb is the one they sent to the middle, and "unless
  curbside van is large enough to block the full sidewalk" came after that. No fairness contract moves, since both
  stances leave under 28 at 20 as at 28. Add: "This replaces rule 1 of plan.md 5.1 and the sentence of 5.3 that a
  footprint up to 36 deep is centered on a street running across: at 20 one up to 44 deep is. So the riot van, measured
  with its boards at about 38, is centered there with about 13 on each side, where the signed rule stood it at the
  curb. 20 is for sidewalks of 64 px; another sidewalk works it out again."
- **C4 (3.5).** 0.54 is more than the player's "a bit", so the plan says why, and the reason is not the layout's choice of
  rows. Add first under "Why 128": "It keeps the tower's share of its building: today's tank is drawn 48 px on a front of
  64 to 96, and at 128 px of picture the tower stands 93 px on a front of 128 to 192. At 160 it stands 117, nearly as
  high as a front of two floors. 160 is the next size up if the player wants it nearer the real one; it stands on 86% of
  the roofs that carry anything, and costs one render."
- **C5 (4.1, 4.2, 9).** "The six together 1.07 times" counts day 12 on seed 4242, which never reached the calm area at
  either block and was cut off at 38 and 44 s (`j4_*.out.txt`). Write: "five of the six days finished, and those five together
  took 1.06 times as long (492 s against 462), one by one 0.72 to 1.78 times: too few to set a clock by. T1 sets it on
  the sum over days 6 to 14 and three seeds, leaving out a day that does not finish on both."

## Still disagreed

1. **How far noise carries (O1).** Fable: every radius is kept, the quiet between is scaled, and the player is told. Opus:
   what carries across the street carries 4/3 as far at a pass cost kept, what stops short stays, and the player is asked.
2. **The bar's fall (O2).** Fable: 5.1 in T on its own. Opus: only together with the noise, with every row's role held,
   since alone it makes the protest a wall.
3. **The door's leaf (O3).** Fable: its head at 40, for the walkers. Opus: at 48, clear of the parents' heads.
4. **The sidewalk question's wording (O4).** Fable: built on the pick, the sketch shortened. Opus: the flip waits for it,
   and the context carries the choice they passed over and their main test. The pick is the same.
5. **The first sheet and the cut of the steps (O5).** Fable: eight panels; B, T, M and R as one step each. Opus: four
   pictures from named inputs; B2, T1 to T4, M1 to M4, R1 and R2 on their own, with files.

Answered by the Opus side.
