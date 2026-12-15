# Critique of design-fable.md (round 2), by the Opus side

Read against main at 0f0df04a2 (every file cited is unchanged since 94d9ef2d7, the base both plans
read). Each claim was checked against the code, the skills (city, crowd-traffic, events, balance,
designing-classes, illustrated-png, playtest-feedback, board), Fable's probes, and three new probes in
`round2/probes-opus/` whose names start with `c_` (listed at the end). Words as in both plans: a
**street running across** runs east to west on the screen, a **street running up** north to south;
**K** is the Opus plan's scale, 25 px per metre; Fable's **fronts at 2** means a storey and a bay of
64 px. Section C turns the same scrutiny on `plan-opus.md`.

Both plans agree on more than they differ: streets as signed (sidewalk 64, road 64 across and 96
up), a tile of 32, a storey of two rows (64 px), a bay of two columns (64 px), a shop of two bays
(128 px), a block of 12, the map 11 by 11 blocks, walking speed 92, one kit of parts assembled by the
game, one view, a picture first, the lattice flipped once. The differences that carry weight are the
door, the water tower and furniture, the heights, the calm zone, the shadows, the fork, and the order.

## A. What is wrong in design-fable.md

### A1. The parents' camera is 25 degrees, not 40, so "true to her" is computed on a wrong height

- Fable's words: "The vehicles' and the parents' camera looks down 40 degrees", and "her model is
  45 / 0.766 = 58.7 units high" (2.2).
- The code: the mother's README (`docs/evidence/golden-magpie-blender-mother-2026-12-13/`) says she
  and the stroller "stand in one scene before one camera that looks down 25 degrees", and
  `figure.py` states "Lengths here are the game's pixels as they are seen" with her head's middle at
  40.8. The walker (`walker.py`) and the car (`car.py`) are at 40.
- Measured (`c_heights_over_ground.out.txt`): standing, both parents reach **43 to 44 px above the
  ground point** the game stands them on (`PushingFigure.PARENT_BELOW_THE_GROUND`, 6, under the
  canvas), a walker **34**.
- What falls with it: the "true to her" widths (a door leaf 31.5, a shop front 174.8) are about a
  quarter too wide; "the crowd's car at 1.9 ... is 2.5 by 1.3 m" is a wrong metre (at the parents'
  own 27 px/m it is 3.2 by 1.7, at K 3.5 by 1.9); "a shop front of 128 px is 0.73 of true and a
  storey of 64 px 0.82" is wrong (at K both are true: 5.1 m and 3.34 m); "64 px is a sidewalk of 1.8 m
  on a street running up and 2.8 m across" is 2.56 m and 3.98 m.
- What survives: every comparison in screen pixels of a height with her drawn height. The door
  decision (see C1) rests on that and stands.

### A2. The water tower is one storey tall, against the player's "correct water tower shadows"

- `p4_kit_corner.py` builds it 84 units from foot to tip ("four legs, a tank and its cap; 84 units"),
  where its own storey is 83.55 units: the tower is exactly **one storey** high. The design calls it
  "twice her height on its legs, as a real one is"; by Fable's own (wrong, A1) 58.7 units she is
  1.43 times shorter, by her real drawn height about 1.9.
- A real rooftop water tank on its stand is 6 to 10 m, two to three storeys; the player named the
  water towers and their shadows as a reason to model the city (inbox #2348). Sized by eye, the
  tower of 2.6 ("about 42 by 80") would cast the shadow of a vent.
- The same table sizes furniture by eye ("twice today's, checked against her on the gathering pull
  request"; statue and fountain "kept until the picture shows them wrong"). With no metre for the
  city, every part is a judgment of its own, which is how today's parts came to be on no common scale
  (a storey at half, a tree at a fifth, the street at one; `plan-opus.md` 3.2).

### A3. The 0.55 cap flattens the landmark and the civic buildings to the residential top

- Fable keeps `City.MAX_HEIGHT_FRACTION` (0.55 of the lot's depth) and rounds down to whole storeys
  (2.3). On a lot 12 rows deep that is floor(6.6) = 6 rows, three storeys.
- `City._HEIGHT_TILES` rolls residential and commercial 2 to 3, civic 3 to 4, the big building 5 to
  6, and the code's comment says the big building is "the tallest thing in the city, and it is meant
  to be: a big building is what a player navigates by". A big building is two blocks
  (`_test_a_big_building_joins_two_blocks`: 2 by 1 or 1 by 2). On a 2 by 1 pair (12 rows deep) the
  cap makes it three storeys, as tall as a terrace; civic loses its fourth.
- Today the 2 by 1 landmark renders at the cap, 4 rows, the civic top. Fable's "Twelve rows of depth
  hold three storeys and six rows of roof" (2.5) is the cap read as a design, with half the lot roof.

### A4. MIN_BUILDING_ROWS 3 does not generate a city on a block of 12 (probed)

- Fable: "On a block of 12 the generator stands 155 of 1,876 lots two rows deep; those are joined to
  a neighbor or recut as today's one-row pieces are" (2.3). Its suites ran with the minimum at 2
  (`p5_suites_block12.out.txt`), so this was not run.
- `c_block12_rows3_calm14.out.txt` (scratch main, `BLOCK_SIZE` 12, `MIN_BUILDING_ROWS` 3, the calm
  rate 14): **no city was made.** Every one of the 54 maps the suite asked for in 25 minutes ended
  its seed search with "no seed near N satisfied every guarantee", each on a lot two rows deep (50
  of them 6 by 2); the run was stopped by its timeout inside `tests/test_generator.gd`.
- The reason is in `CityGenerator._join_one_row_piece()`: it joins a short piece only to a piece
  directly above or below it with the same columns, or takes a strip from one aligned with it; a
  slab two rows deep against a street or a hole has neither, stays, and `validation_problems()`
  makes `generate()` take the next seed. The Opus plan has the same hole (its B "the fewest rows
  3"), so the minimum needs the generator's cuts made at storey depth (alleys, courts, holes and the
  home's notch on even rows of a storey), which is a piece of work of its own in B, not a constant.

### A5. The calm zone's new rate goes the way its constant's own comment calls the failure

- The failure is real and Fable found it (C3): at a block of 12 a traverse of a four-block calm zone
  (14.8 s, 15.0 on plan Q's streets) is longer than the 11.3 s the meter takes to fill.
- But `Tuning.SLEEPINESS_CALM_ZONE_MULTIPLIER`'s comment says the number "moves whenever the walk out
  gets harder: leaving the reward the same length while adding to the journey turns a park from a
  reward into a wait". Fable's walk out grows (a route 50.8 s against 44.5) and the reward grows with
  it (17.0 s against 11.3): both moves the comment warns about, quoted by Fable only for its last
  clause.
- 14 is one of a range. `c_calm_rate.out.txt` runs the test's relation (`_test_a_calm_zone_is_a_route_rather_than_a_lap`)
  as arithmetic: on plan Q's streets it holds for every rate up to about 15.5. **15** keeps today's
  margin for the zone (1.06 traverses, 1.05 today) and costs 4.5 s more in the park; **14** keeps
  today's single block (1.44) and costs 5.7 s. Which the relation should keep is the balance skill's
  "decide whether the relationship or the number is wrong", taken with the walked days of
  `tests/probes/m184_route_timing.gd`, not worked out.
- Two readers Fable does not name: the busker's 19.3 (`event_catalogue.gd`, "the lowest tenth ... at
  which a whole day never fills the sleep meter", measured against the 42 times of a one-block park)
  is no longer the lowest tenth at a lower rate and is measured again with `tests/probes/m128_park_beats.gd`;
  `tests/test_meters.gd`'s shortest day rises from 31.7 to 37.1 s (still inside its 30 to 90).

### A6. Shadows: the player's one-tile building shadow is overturned unasked, and the angle is not the game's

- Fable makes a building's shadow go by its height, "41.8 px west and 26.9 px south for each storey"
  (4.4), "told, not asked" (6).
- The one-tile shadow at 45 degrees is the player's own request: "can we do a one tile diagonal
  shadow from all buildings? ... 45 ne to sw" (PLAYTEST-66, the record M122), for alleys to read.
  Replacing it is a reinterpretation, which **playtest-feedback** puts on the board first ("two
  instructions in tension is the exact case that has to go back"); "correct water tower shadows"
  (inbox #2348) does not say which.
- The angle: the game's shadows fall **as far west as south on the map**: `BuildingShadows` shades
  the tile whose north-east neighbor is a building; `RoofSilhouettes.FALL` is 0.65 both ways; the
  walkers' and cars' `shadow.py` says "as far one way as the other on the game's map". Fable's 41.8
  by 26.9 (and the probe's 83.5 by 53.7) foreshortens the south fall by 0.643 and puts the buildings'
  shadows at 33 degrees beside people's at 45. (`plan-opus.md` 5.5 makes the same mistake: 12.5 by
  8.04 per metre.)

### A7. Smaller errors

- **The camera's lead up the screen is 32 px, not 30**: `Stroller._lead()` scales it by
  `OBLIQUE_Y` 0.7, not 0.643 (3.1, 3.5 point 8).
- **`Tuning.EVENT_DRAW_AHEAD` does not "follow the block with no edit"** (3.4): the signed plan
  (`plan.md` 3.1, third rule) keeps it at today's value when `STREET_WIDTH` goes, and Fable says
  nothing else of `plan.md` changes. It is a band for when a unit's draw is paid ("It changes when a
  draw is paid, never what a day holds"), so either value is harmless; the design should say which.
- **The smaller tile is dropped for a reason that is not one** (2.4): a 16 px tile with a sidewalk of
  four tiles is still 64 px, so the needle quote (a one-tile sidewalk of 32) does not apply. The
  reasons that do are the 337 reads of `Tuning.TILE_SIZE` and four times the tiles.
- **The middle placement section being shorter than a vehicle** (2.5, reason 3) binds nothing: a
  candidate stands on one tile of its location (`LocationFit`, `PlanBuilder.build()`), and no rule
  asks a body to fit inside its section. It is a picture fact, not a reason.
- **An awning or a step drawn 10 px over the sidewalk, sorted at the lot's south edge** (4.2), puts
  whoever stands under the awning in front of it. Small, but it is the one case where the kit makes
  a new sorting error, and plaid-puffin is where it belongs.
- **The east and west curbs "mirrored, which is the true one"** (4.3) is asserted, not checked:
  **illustrated-png** has the mirrored picture laid beside a real render and the count of differing
  pixels kept.

## B. What is missing from design-fable.md

- **The walkers beside the new doors.** A door of 54 px fits the parents (43 to 44 px over the
  ground) at a real ratio (1.25), and makes a walker (34 px over the ground, drawn at 40 degrees)
  read as about 1.3 m beside it: today the parents and the walkers are not on one scale, and no
  door is true to both. Fable's first picture (step 0) has the parents, a van and the cars, and **no
  walker**, so the one mismatch a door of 54 creates is not on the picture that judges it.
- **"Measured since" is not answered.** The task asks how the 28 rule reads at the new scale without
  resting on a sub-pixel. At sidewalks of 64 the rule puts a delivery van in the middle on a street
  across (64 - 32.3 = 31.7 at the curb, which is 28 or more) and leaves 15.9 each side, and at the
  curb on a street up, leaving 13.8: 12 and 14 px under 28. The clips' 27.3 to 27.7 comes from
  standing the vans 4 px in from the curb, which is not the rule. The ice cream truck is a blocking
  object by its role (`wall` in `docs/COSTS.md`), so the rule centres it (16.1 each side). Fable's
  2.4 table holds these numbers and never draws the conclusion. (The Opus plan is silent too.)
- **Where a street tree stands.** A crown 92 px tall on the south sidewalk of a street across lies
  over the road north of it, the near lane and part of the far one, where cars and their carets are
  read; trees read like obstacles (`Tuning`'s street trees). `plan-opus.md` 5.5 plants them where the
  crown covers no road.
- **What an event draws against a front**: scaffolding, the burning building's fire on its windows
  (`BuildingFire`, `FireLook` read `BuildingFacade`), the poster crew's posters, the collapsed
  frontage, the doors figures walk in at. N lists the burnt and boarded fronts, not these.
- **The order of H to K against N.** The table lists H to K after G and N "after G and M", so real-size
  vehicles may stand beside today's 26 px doors for as long as the kit takes; the clips row says
  such a clip "is judged for the vehicles alone". The door was the player's complaint on seeing
  vehicles at real size (inbox #2348), and nothing with vehicles is judged before it is seen at the
  right sizes (inbox #2336 and #2343 in amber-lemur). The design should say which comes first and why.
- **The parents' 25-degree camera** as a told fact: it is why her doorway has to be 54 and a walker's
  would be 42, and why the city's K and her drawn size disagree.
- **The big building's 1 by 2 pair** (30 rows deep on a block of 12): at 5 to 6 storeys its front is
  320 to 384 px, more than a screen's height; the camera facts of 3.5 do not mention it.

## C. Where design-fable.md is right and plan-opus.md wrong or silent

- **C1. The door.** Opus's door is 42 px with its frame (2.2 m at K); the parents stand 43 to 44 px
  over the ground (`c_heights_over_ground.out.txt`), so her head is at the door's lintel and the
  opening, inside the frame, is under it: the player's complaint, smaller. Opus's own "told" line
  ("the parents ... stand 42 px tall, as tall as a door") states the defect and calls it a fact.
  Fable's opening of 54 px is 1.25 of her drawn height, a real door's ratio to a person. At K a door
  of 54 is 2.8 m, a tall door with its transom, which an old city has; nothing else in Opus's K moves.
- **C2. The question for the player.** The three-tile sidewalk (inbox #2348) collides with "if it's
  blocking it should actually block" (inbox #2336 in amber-lemur); **playtest-feedback** says two
  instructions in tension go back to the player, "the overlap is a question, not an inference".
  Opus built option 1 and told it, which is the silent overturn the skill names. Opus's own question,
  the block's size, is a choice the player's words leave open, which **board** and
  **playtest-feedback** say is built on the pick and played (inbox #1831 in dotted-raven), and its
  undoing is by Opus's own account cheap. Fable's step 0 with a panel of three-tile sidewalks lets the
  player answer on a picture.
- **C3. The calm zone.** Opus ran 40 cities at 12 and no suite; Fable ran eight suites and found
  three checks of `tests/test_generator.gd` that fail at a block of 12 (traverse 14.8 s against a fill
  of 11.3). Opus said nothing moves of the meters but the walk; that is wrong.
- **C4. Her longest wait at the main road**: 10.1 s today and 14.9 at 12 (Fable). Opus's 12.1 and
  16.9 count the side street's amber, but during it the main road is red
  (`TrafficSignals._phase_of()`: main green, main amber, side green, side amber), so she may cross.
- **C5. A shadow as an outline the game lays flat.** `ShadeArea` keeps shade as polygons that never
  overlap, "so that filling all of them in one translucent dark darkens no spot twice", and
  `RoofShadows` cuts them at a roof's edge and moves the rest down the wall. Opus's rendered shadow
  pictures with coverage as alpha (5.2) would darken twice where two overlap and cannot be cut by
  that mechanism; Fable's outline per part into the generated table fits it, and retires
  `RoofSilhouettes`'s traced guess.
- **C6. One object owns a front's arithmetic** (`FrontGrid`, Fable's name, data layer): a bay and a
  storey in tiles, a front's bays and its odd pier, a cell's rectangle, asked by `Building`, the
  posters, the fire escapes, the neighbor's window and the entrance's column. Opus has a constant
  (`ROWS_PER_STOREY`) and leaves the arithmetic to each reader, against **designing-classes**'
  "derived state held by one object that derives it once". Fable's L, the grid at one tile a storey
  before anything moves, is the right first step.
- **C7. The atlas.** The pages hold kinds of part, not parts on a facade: a front's parts at twice
  each way are four times the area each, as Fable says. Opus's "half as many on a facade" counts
  instances. Roof cells stay 32, so the buildings' page lands between two and four times; measured
  at the bake.
- **C8. A rendered probe.** Fable rendered a piece of street at its scale (the lot filled exactly by
  a model shorter than its lot, the paving repeating to 1.4 of 255, a tower's shadow on its roof);
  Opus rendered nothing.
- **C9. `EVENT_DRAW_AHEAD` is a draw band, not sight**: Opus's reason ("how far ahead a unit is drawn,
  a matter of sight") misreads "draw" as rendering; the constant's comment is about when a unit's
  placement draw is paid. Opus's value (448) is the signed plan's and is fine; the reason is not.
- **C10. The view from the other sidewalk** (Fable 3.5 point 8): from the south sidewalk of a street
  across the view holds 20 px of the fronts across the street, 84 from the street's middle. Opus has
  no figure for what of a front is seen while walking.

## D. What follows for one plan

1. **One scale for modelling, K = 25 px per metre** (Opus), every part in its real metres, so the
   water tower (9 m, about 170 px on its stand), the trees (a young 5 m, 96 px), lamps, signals and
   the furniture have one rule and no part is sized by eye; the shops, storeys and bays come out at
   both plans' 128, 64 and 64.
2. **The doors are set by the drawn parents, not by K**: an opening of 54 px over the ground, 32 px
   wide (Fable), modelled as a 2.8 m door with its transom. The walkers stay as they are (people keep
   their size) and the first picture shows a walker at that door; if it reads wrong, re-rendering
   the walkers is an entry of its own, not part of this one.
3. **Heights rolled in storeys from today's table, a roof of at least two rows where the lot allows**
   (Opus), so the civic buildings keep four and the landmark five or six; the cap of 0.55 goes.
4. **The fewest rows a building piece has becomes three only with the generator's cuts made at
   storey depth** (A4): B carries that, tested over the generator's seeds on a block of 12 before
   anything rests on it.
5. **The fork is the three-tile sidewalk** (Fable), judged on the first picture; the block's size is
   built at 12 and told, with the picture's whole-screen panels at 10, 12 and 16 (Opus) so the
   player can overturn it on sight.
6. **A second fork, the building's shadow**: one tile at 45 degrees as the player asked (PLAYTEST-66),
   or by height; the first picture shows both. Whatever is picked, every shadow falls as far west as
   south on the map, the game's rule; what stands on a roof casts its model's outline (the water
   towers' "correct" shadows), laid by `ShadeArea` and `RoofShadows` (Fable).
7. **The calm rate is measured at the flip, between 15 and 21, not worked out**: the relation of
   `tests/test_generator.gd` asks 15.5 or less on plan Q's streets; the constant's comment pulls the
   other way; the walked days of `m184_route_timing.gd`, the busker's 19.3 and the meter's suite are
   taken with it, and `docs/COSTS.md` regenerated (**balance**).
8. **The signals' figures are Fable's** (her longest wait 10.1 s today, 14.9 at 12), measured at a
   wave of 2 and of 3 (both plans).
9. **A front's arithmetic is one object** (`FrontGrid`, Fable's L before the flip); the kit's table
   (Opus's `CityKit`, Fable's generated table) names each part's picture, size, foot, height and
   shadow outline.
10. **The order**: the picture first (a junction, the parents and a walker at a door, a van and a
    car in each lane, a water tower and its shadow, three panels: today's, the plan, the plan with
    three-tile sidewalks, and both shadow forms); the signed A to F; L; the kit; the flip (streets up
    7, blocks 12, storey-deep cuts, the calm rate measured); the ground; the fronts; roofs and
    shadows; furniture; **then** the vehicles at real size (Opus), so the first real-size vehicle
    in the game stands at a door she fits. Where the vehicles must go first for the running branches,
    the pull request says so and the player is told what they see in between.
11. **The 28 rule at the new scale reads with 12 to 14 px to spare** where the rule places the vans
    (B); the clips are taken again with the vans where the rule stands them, and the ice cream truck
    is centred as a blocking object.
12. **Trees stand where their crowns cover no road** (Opus); the events drawn against a front are
    refitted with the fronts (B).

## The probes of this critique

In `round2/probes-opus/`; the scratch export of main and its own user-data folder were deleted when
done.

| Probe | What it measured | Output |
|---|---|---|
| `c_heights_over_ground.py` (Python, `-I`) | how far each person's picture reaches above the ground point the game stands it on | `c_heights_over_ground.out.txt` |
| `c_calm_rate.py` (Python, `-I`) | the calm zone's relation of `tests/test_generator.gd` and the meter's shortest day, at blocks of 8 and 12, streets of 6 and 7, rates 21 to 13 | `c_calm_rate.out.txt` |
| the generator's, the home block's and the meters' suites in scratch main with `BLOCK_SIZE` 12, `MIN_BUILDING_ROWS` 3 and the calm rate 14 (`tools/test.sh --serial test_generator test_home_block test_meters`, its own user-data folder) | whether a city is made with a storey-deep minimum (none was; stopped by its 25-minute timeout before the calm relation was reached) | `c_block12_rows3_calm14.out.txt` (and `.raw.txt`) |
