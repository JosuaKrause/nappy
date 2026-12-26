# Critique of the Opus plan, by the Fable planner

Of `plan-opus.md` and its folder `opus/`, for the queue entry azure-elk, "the timings and the noise
scale with the city", its item "a noise carries along its street". Read against main at d49bd2c72,
in the worktree `design-noise-fable`. My side's plan is `design.md` beside this file.

**What was checked, and how.**

- Every claim of the Opus plan that this critique relies on was read in the code, the skills, the
  records and the playtests; each point names the file and what is there.
- The Opus arithmetic was run again (`opus/noise.py` on this worktree): its output is the file
  `opus/noise.out.txt`, byte for byte.
- Two small scripts of mine run over that same `noise.py`, arithmetic only, no Godot:
  `fable-critique/checks.py` and `places.py`,
  outputs beside them (`checks.out.txt`, `places.out.txt`). A figure below marked *(checks)* or
  *(places)* is from them.
- Not checked: that "the lanes' work" (the Opus plan's name for a running change) holds
  `src/crowd/`; any figure by a Godot run.

**Words.** A **row** is one entry of the event catalogue (`EventCatalogue`). A **noise** is a
row's field of excitement, what raises the baby's bar near it. **The Opus shape**: the distance a
noise is priced by is measured on a ground where each px of a block counts 0.8 and each px of a
street's width counts 1, on each axis apart (its `NoiseGround.between()`). **My side's shape**: two
factors read at the place the thing stands, 6/5 along its street and 1 across it, 6/5 both ways in
a junction box and off the streets, with a fade over one tile. **The signed plan** is
`docs/todo/2026-12-14-sandy-penguin/plan.md`; **T3** is its pull request for noise, **G** its flip
to blocks of 10. **The fall** is what walking takes off the bar each second
(`Tuning.EXCITEMENT_DECAY_WALKING`, 6.0 today, 5.4 in the signed plan).

## In short

- **The Opus shape is the better shape, and I would now take it.** It is one distance between two
  places, it has no fade, no kinds of place and no corner to decide, and nothing new is heard
  across a street at a junction. Section 1 says where it beats my side's, plainly.
- **What is wrong with the Opus plan is around the shape, not in it**: the things that chase her
  are stretched with no figures and no question; T3 is the first time the game runs the new
  arithmetic; several readers of a reach are missed or handed the wrong test; five figures are not
  what the text says; the number has no clear holder; the steps have no file lists.
- **Twelve points**, two high, six medium, four low. Section 3 has the differences with my pick
  for each.

## 1. Where the Opus plan is better than my side's

1. **The rule's form.** A distance between two places that is the plain distance on a stretched
   ground is still a distance: it is the same from A to B as from B to A, and one px walked changes
   it by at most one px. My side's shape reads its factors at the thing's place, so a thing 200 px
   to a listener's side changes its measured distance by 33 px while it walks the 32 px of the fade
   (200 / 1 against 200 / 1.2): continuous, but twice as steep as a walk. The Opus plan's "there is
   nothing that can jump" is true, and my side's "it is continuous" is the weaker claim.
2. **The corner.** Inside a junction box both axes are street, so a noise there keeps today's
   reach across both streets. My side's shape gives the box 6/5 both ways, lets three rows be heard
   at a far sidewalk while they pass through a junction (the cat that dashes over the road, the
   schoolchildren, the street chase), and has to ask the player about it. With the Opus shape that
   fork is gone.
3. **A thing off the streets, beside a street.** My side's shape makes a thing in a park a disc of
   6/5, so the street musician in his park goes from a far pass that calms her (−1.5) to one that
   costs (2.2), in my side's own table. With the Opus shape a thing that stands the same share of
   the way into its block is as far from the sidewalk, to a noise, as today *(places: the near
   sidewalk beside his park 1.6 today, 1.2 with the shape)*.
4. **A pacing man's denied ground.** `EventPlan.denies()` tests a beat by its corners alone, and
   its comment says why that is exact: "a disc is convex, so a point within `reach` of both ends of
   a straight run is within `reach` of every point of it". On the Opus ground a beat along a
   street is still a straight run and the field still a disc, so the argument holds. With my side's
   shape the field is wider at the ends of a beat (in a box, or in the fade) than in its middle, so
   a point across the street can lie in the field at both corners and outside it between them: the
   corner test would deny ground the man leaves free. My side's plan did not see this.
5. **The caret's projection.** `ExcitementSource._sample_expected_landed()` holds the source still
   and slides her past it ("the field translates, a wall does not", its comment). A field that
   depends on place does not translate. The Opus plan says so and asks at both projected places. My
   side's plan reads the stretch once and holds it for the horizon, which is wrong to the side for
   a thing that enters or leaves a junction inside those seconds.
6. **The rows that make no noise.** `EventDef.validate()` holds every row that is not ambient to
   `Tuning.validate_event()`, silent or not, and eleven rows are written
   `FieldSpec.of(0.0, 40.0, 120.0)` with `WarningSpec.lasting(0.9)` (the barricade, the fallen
   tree, the skip and the other seal pictures; `event_catalogue.gd`: "Radii still have to satisfy
   `EventDef.validate()` even at zero intensity"). They owe 0.87 s today. My side's probe printed
   only rows with a peak, so its list of 17 telegraphs misses them: at 6/5 each would owe 1.04 s
   and be refused on load. The Opus plan found them.
7. **The arithmetic.** The Opus copy of the pass gives the cost table's own figure for 22 of the 29
   rows it can be compared on (counted in `opus/noise.out.txt`, section 1: the man who shouts 10.9
   against the table's 11.0). My side's arithmetic prices a standing disc and reads 14.5 there.
8. **The fork it asks.** Whether crossing the street should take her further out of a noise than
   today is open by the record itself: the note's "Read as" ends "What carries across the street
   today and what does not is not settled by these words" (inbox #2389 in jolly-otter), and "across
   it exactly as far as today" is the entry's "Proposed, not asked for". My side's plan states it as
   settled. The Opus plan asks it, built on the pick. That is the right handling.

## 2. What is wrong with it

### 1. The things that chase her are stretched with no figures and no question (high)

- **What the plan says.** Section 6, last bullet: "What chases her, and the last day's explosion:
  peak kept as a start. A chase lasts seconds, not blocks, so a pass is the wrong measure." T3 then
  "measures an escape with the real meter and lowers the peak until it costs today's". Its own
  list of doubts opens "The chasers: not worked out, only bounded".
- **What the signed plan and the board said.** The signed plan keeps them, with a reason: "what is
  sent at her or chases her (the loose dog, the pigeons, the chases, the robber), tied to the
  screen and a person's reaction" (4.4, "Kept"), and "A pursuit's 30 s and its speeds" (4.3). The
  question the player answered told them so: option 1 keeps "what runs at her or chases her, the
  pigeons and the last day's explosion" (inbox #2389 in jolly-otter, the question as it stood).
  Their answer is about the shape and names none of these rows. So it is a fork their words leave
  open, and the Opus plan decides it without saying that it does.
- **What changes in play.** The catch and the distance at which a man notices her stay plain
  circles (the plan's section 3), and the field grows. A charger that waits for her warns "while
  she stays inside his one radius" (`CHARGER_WARNING`, inbox #788 in minty-lemur), a radius the
  catalogue widens his field to reach, so that he notices her inside it. On the Opus ground the
  two part: the robber waiting in his alley (`alley_robbery`, 245 px) is felt from 306 px along the
  alley and notices her where he does today.
- **The figures are missing, and one is inconsistent.** `noise.py` leaves 12 rows out of every
  pass (its list `CHASES`: the seven that chase her, the mouse in the alley, the pigeons, the man
  in the mask, the explosion, the steam) and prints them in its section 3 at a peak of ×0.85, where
  the plan says the peak is kept. The brief's item 6 asks for the numbers; for these rows there are
  none.
- **What I would take.** My side's fork `noise-of-what-chases-her`, built on its pick: a row that
  chases her (`EventDef.pursues()`) is measured in plain px, which the row answers, and a chase
  plays as today. On the Opus object that is the row choosing the even ground.

### 2. T3 is not "a table of numbers, undone by one constant" (high)

- **The game does not run the new arithmetic until T3.** "While that constant equals the block's
  length the composition root hands out `EvenGround`, so today is bit for bit today." So steps 1
  to 3 change nothing because the stretched ground (`BlockGround`) is never made in the game, and
  T3 is at once its first run in play, the fall, some 33 peaks, 16 telegraphs, the peaks of the
  chasers found by trial, and a cost table in a new form. A wrong placement or a slow frame that
  shows in T3 cannot be told from a number.
- **It need not be so.** Written as `N(v) = v − (1 − share) × (the px of block before v)`, the
  stretched ground at a share of 1 answers `v` exactly (0 times a finite number is 0), so the
  difference of two places is the plain difference, bit for bit. Then one class runs in the game
  from the first step, the even ground is only what a map with no streets answers, and T3 moves
  the share.
- **The flip is edited.** Step G "sets the block to 10 and leaves a block counting as 10". So the
  constant goes 8, 10, 8, and the signed flip has to write a noise number for no other reason than
  to keep noise still. Forgotten, every noise stretches at G with today's peaks and no check
  fails. A share of 1.0 until T3 leaves G as signed.
- **The constant's meaning is a past state.** "A block counts as 8 tiles" is today's block kept as
  a number; after T3 nothing in the tree says why 8 (CLAUDE.md, "Documentation is written in the
  present tense"). "A px of block counts 0.8 to a noise" states the rule with no history.

### 3. Placement's disc tests are handed a box or a bound (medium)

- **What the plan says.** One row of its table: "Doors, masts, unused calm, a lethal row's clear
  ground, park spoilers, streaming, `PlanBoxes`", today "`field_reach()` in px", becomes
  "`box_round()` with a place, `furthest()` without".
- **What the code does.** Two kinds of test stand in that list. Some grow a rectangle
  (`EventPlan.reaches()`, which `spoils()` and `UnusedCalmRule` ask; `PlanBoxes`): for those a box
  is exact, and the Opus object's `box_round()` is the right answer. The others are discs: the
  gap round a region's door (`DoorClearanceRule.clear_of_the_doors()`), a mast's field against a
  calm lot's inside and against a door (`MastSites._circle_touches_rect()`,
  `at.distance_to(position) < limit`), and the ground a row that ends the day keeps clear
  (`StreetInvalidation.room_around()`, `EventDirector`: `gap < plan.field_reach()`).
- **Why it matters.** A disc test answered by a box changes days on today's streets (a square is
  not a disc), which breaks step 2's "every seed's day is the same". Answered by `furthest()` used
  as a radius, it refuses at T3 a disc of 262 px round a loudspeaker's mast in every direction,
  where its field reaches 210 px across the street; the signed plan asks that "all six masts must
  still find a place". The plan's own doubt 2 says the step is "reasoned, not run".
- **What I would take.** My side's table for these readers, on the Opus object: each disc test
  asks the plan whether a point lies in its field (through `between()`), and only the coarse
  filters ask a box.

### 4. Readers of a reach that are missed (medium)

- **The thought that crossing is the answer.** The table's first row says of "the thoughts'
  `loudest_at()`, the far-sidewalk check" that "nothing of theirs changes". But
  `FarSidewalk.pass_net_beside()` walks the far sidewalk from `along − heard_within()` to
  `along + heard_within()` in plain px, and `SeenThings._crossing_answers()` hands the same bounds
  to it and to `is_a_way_across()`. With the Opus shape a thing is heard up to 5/4 as far along, so
  the stretch is cut short. *(checks, section 3)*: no row's answer changes sign, but the sum is
  off by up to 2 points (the protest 11.0 where the whole stretch gives 9.0), and the stretch of
  far sidewalk that must be open is the shorter one.
- **The tutorial's street mouth.** `SealPlanner._seal_a_named_mouth()` stands the crash of two
  cars "past how far the picture's field reaches along the street (`EventDef.heard_within()`, 96px
  for the crash ...) so the field reaches no tile of the box": "the crash is felt walking up to
  the mouth, never from the route". On the Opus ground the crash is heard 120 px along its block.
  The plan names neither this reader nor `src/routes/` in a step.
- **Named in the brief and not in the table:** the sound lines and the danger edge. Both are
  small (a picture; a gap used for order), but item 4 of the brief lists them.

### 5. Five figures are not what the text says (medium)

- **The truck backing in owes 3.76 s, not 3.50.** The plan says the catch stays a plain circle
  (section 3), and `EventDef.lethal_reach()` is the field's own core, 46 px for this row. The walk
  out is then from 46 plain px to the field's edge, 219 px along a block, twice over: 3.76 s. The
  plan's 3.50 stretches the core as well *(checks, section 2; the firefight comes out 7.70 either
  way)*.
- **The protest is 0.4 under the wall line, not 1.0.** `furthest()` is "the most px that `reach`
  can cover from anywhere", and the probe's section 4 takes the larger of the two street
  directions, but its section 3 (the roles) takes one. Along a street running up the protest at
  ×0.89 costs 47.6 through its middle against the line of 48
  (`EventScheduler.WALL_WORTH_OF_COST`), and 48.5 at ×0.90 *(checks, section 1)*. And the plan's
  words, "the line down the middle of a block", are a third figure, 45.9. One number of a row has
  three readings, and the plan does not say which the row answers.
- **"Both passes of every row come out as they are today"** is shown for 21 of the 42. Beside the
  12 of point 1, the probe leaves out the cat that dashes over the road, the crash of two cars, the
  two checkpoint rows and the chatting mother, and the plan's table leaves out four it did price.
- **Three rows are priced where they never stand.** Every row of the table stands on the sidewalk
  of a street running across. The street musician stands in a park or on a square, and the protest
  and the firefight in a junction or on a square (the catalogue's grounds, in my side's
  `noise_shape_rows.out.txt`); a mast stands there only in one of its three kinds of place
  (`MastSites`). Priced where they stand the conclusion holds *(places: the protest in a junction 21.7 and 10.2 where the table has 22.1 and
  10.8; the firefight 67.0 and 54.4 where it has 66.3 and 55.1)*, so this is a table to redo, not
  a result that falls.
- **"Only the peaks come down"** (In short) against the plan's own section 4: sixteen rows warn
  for longer, the firefight by 1.2 s. The list "Told, not asked" does not tell the player of them,
  and a telegraph is a time they see. The probe would also raise one peak (the burnt shell,
  ×1.038), which the plan does not say.

### 6. The number has no clear holder, and three class points (medium)

- **Who is handed what.** The plan has the number in `Tuning.NOISE_BLOCK_TILES`, the composition
  root choosing the implementation, "the map answers it" and "the catalogue is handed it with its
  lattice". The map and the catalogue are each built with a `StreetLattice` already
  (`CityMap._init(street_lattice, ...)`, `EventCatalogue._init(chargers, lattice)`), at 113 and 17
  places (`rg "CityMap\.new\("`: 3 in `src` and `tools`, 110 in `tests`; `EventCatalogue.new(`: 3
  and 14). Either each gains an argument, and the two can be handed different grounds; or each
  defaults to the even ground, and a suite on a fixture of 10 silently measures plain px. The
  lattice is "the one object that owns its arithmetic" and the only reader of its numbers in
  `Tuning` (`tools/check_lattice_readers.py`): the share belongs there, as my side's plan has it,
  and the map and the catalogue then cannot disagree (**designing-classes**: "A fact derived from
  stored data lives in one object that derives it once").
- **The telegraph's contract** is `Tuning.required_telegraph_time()`, a function of the autoload
  that is handed two radii. The plan says it asks `furthest()` and not who calls it: an autoload
  cannot be handed a ground, so the row has to turn its radii into px before it asks.
- **The crowd is pulled into step 1 for nothing it gains.** "The ellipse becomes a function of `g`
  and a velocity, which the crowd calls with a plain difference": that changes
  `GroundShape.eccentric_distance()`'s arguments at two calls in `crowd_excitement.gd`, beside the
  override the plan names, and makes the step wait for another change. My side keeps the three arguments.
- **Names.** `EvenGround` and `BlockGround` read as kinds of ground to stand on, beside
  `WorldMap.open_ground()`, `RuledRoadblockGround` and `RouteLineGround`, and the code's word for a
  noise is a field (`Field`, `FieldSpec`, `field_at()`). The skill asks that an interface be
  "named for what a caller gets out of it": a caller gets a distance.

### 7. The lattice alone answers the ground (medium)

- **A street a calm zone absorbed counts as a street.** The plan says so: "that strip counts in
  full, a difference of at most a fifth over its width". The skill **city** names this kind of
  reading: "The lattice is not a full grid ... `CityMap.has_street()` says which of them this city
  has", and an absorbed street's "tiles are park". So a park of two by two blocks has an unseen
  band, 192 or 224 px wide, across which a noise carries up to 45 px less far than beside it. It
  cannot be mended inside this shape: the exact boxes rest on each axis being mapped apart.
- **"The bigger city is then today's city to a noise" is not exact.** The signed plan keeps the
  plaza at 4 tiles, a court at 4 and an alley at 2 (its 4.2 and 4.3). A thing on such ground is
  heard 5/4 as far over ground that did not grow.
- **"Across a street exactly as far as today" holds for a thing standing on street ground.** A
  thing on block ground beside a street reaches a quarter of its own distance from the street
  further across it: *(places)* the street musician as many px into his park as today costs 4.3
  from the sidewalk beside the park where he costs 1.6.
- **What I would take.** The shape as it is, with the band and the kept sizes said in
  `docs/EVENTS.md` and a check that pins the band's size. My side's shape asks the map and gets
  the park right, at the price of every other point of section 1.

### 8. The steps have no file lists, and two hold more than one mechanism (medium)

- **No step names its files.** The brief's item 7 and the signed plan's table do. Without them
  the steps cannot be ordered against running work: step 2 reaches `src/routes/` (point 4) and the
  street rules, which my side's plan found held by the work on the day's routes.
- **Step 1 is four things**: the object and its implementations, every reader of a field, the
  caret's change of logic, and the debug outline. The caret's change is right on today's streets
  too (asking both places answers what sliding answers) and can be reviewed alone, first.
- **Step 3 is two**: the contracts, and the cost table's new column and rig. My side's first step
  is the cost table's far column alone, landed today, so that T3's diff shows both passes of every
  row beside today's.
- **The cost table becomes a mean over eight places**, of a pass that is already a mean over
  eight phases of a row's beat (`M174Pass.PHASE_SAMPLES`): 64 walks a cell. The mean hides a
  spread the plan itself gives (point 10), so the table should print the least and the most.

### 9. Along a street running across, a noise grows less than its period (low)

- The junctions along such a street are the streets running up, which grow from 192 to 224 px
  and count in full. *(checks, sections 5 and 6)*: the period grows by 1.21 and a noise's mean
  stretch along it is 1.13. The stretch of a period where the man who shouts is not heard on his
  own sidewalk goes from 28 px to 62 px (0.30 s of walking to 0.67 s); with 6/5 it is 40 px. The
  plan's own figure is 89% of a period against today's 94%.
- The entry asks that a noise be "heard as far along the street, in proportion, as it is today".
  It is a third of a second, and it follows from the rule; it belongs in what the player is told.

### 10. A standing thing's field is lopsided, and a pass costs by where it happens (low)

- The plan says it (doubt 4): the man who shouts is heard 210 px one way and 262 the other at a
  block's end *(checks, section 4; the man walking his dog 105 and 131)*, and a pass costs 10.1 to
  11.4 by where the two pass, the curfew's announcement 70.6 to 75.0. A moving thing's reach ahead
  swells in a block and shrinks in a junction. My side's shape is the same oval anywhere on a
  street.
- The player allows it in words ("or only in a certain direction and less so in another",
  inbox #2389 in jolly-otter), nobody sees a field, and the change is gradual. I would keep it.
  The sentence in "What she learns" does not cover it, and need not.

### 11. The rows that make no noise: the rule is only half said (low)

- The plan exempts them from the telegraph's stretch. The same rows' radii are read elsewhere: the
  mark over her head keeps "the whole outer radius, because that is exactly what the fairness
  contract promises her time to walk out of" (`WarningBoard`), and a row that ends the day keeps
  its field clear of other rows; the roadblock is silent with radii of 86 and 179. If the mark
  goes through the stretched ground and the contract does not, the two radii differ by 45 px.
- One sentence settles it: a row with no noise is measured in plain px by every reader, and the
  row answers which ground it is on.

### 12. The fork's form, and words left unexplained (low)

- The skill **board** has a question as "one nested list (Question, Context, My pick, You, Me)",
  with `(built on my pick)` ending the Question line. The fork has no You and Me lines, its pick
  stands outside the Context, and its Question line does not say it is built on the pick.
- "K, T2, T4", "the lanes' work", "the convoy" and "the halo" are used without saying what each
  is, which the brief asks for.

## 3. The differences, one line each

| | The Opus plan | My side's plan | I would now take |
|---|---|---|---|
| The rule | a distance between two places, a block's px counting 0.8 and a street's 1 | two factors read where the thing stands, with a fade of one tile | **Opus's**: no fade, no kinds of place, the same both ways, never steeper than a walk |
| How far along | 5/4 over block px, 1 over a junction's (1.13 to 1.14 on the mean) | 6/5 everywhere along | **Opus's**, since it is what makes a block today's block; the player is told of the longer quiet stretch (point 9) |
| At a corner | today's reach across both streets | 6/5 both ways, three rows newly heard across, and a fork | **Opus's**: the fork is gone |
| In a park or on a square | about 5/4 all round; an absorbed street's strip counts as street | 6/5 all round, asked of the map | **Opus's**, with the strip said and pinned (point 7) |
| What chases her | stretched, peak found by trial in T3, not asked | kept as today, asked, built on the pick | **mine**: the signed plan kept them for a reason, and there are no figures |
| The rows with no noise | plain radii in the contract | not seen | **Opus's**, said for every reader (point 11) |
| The caret's projection | asks both projected places | holds the stretch for the horizon | **Opus's**: it is exact |
| A pacing man's denied ground | the corner test stays exact | breaks, and was not seen | **Opus's** |
| Placement's tests | a box or a bound for seven readers | each reader named with its own test | **mine**, on the Opus object (point 3) |
| Readers named | misses the far sidewalk's bounds and the tutorial's mouth | names both | **mine** |
| The object | `NoiseGround` with `between()`, `box_round()`, `furthest()`, `place()` | `FieldStretch`, `StreetStretch`, a question of the map | **Opus's** methods, under a name that says distance |
| Who holds the number | `Tuning`, chosen by the root | the lattice's fifth number | **mine**: the map and the catalogue are built with the lattice |
| The number itself | a block counts as 8 tiles; 8, 10, 8 across G and T3 | a factor of 1 until T3 | a share on the lattice, 1.0 until T3, then 0.8 (point 2) |
| Before T3, in play | the even ground stands in for the stretched one | the new code runs with factors of 1 | the stretched ground exact at a share of 1, run from the first step |
| The steps | 1, 2, 3, G, T3; no files; the cost table inside step 3 | N0 (the cost table's far column), N1, N2, T3, with files | **mine**, with the caret's change as a step of its own before N1 |
| The arithmetic | a walked pass that matches the cost table for 22 of 29 rows; 21 rows shown | a standing disc; all 33 shaped rows shown | **Opus's** probe, run for every row and at the place each stands |
| The cost table | a mean over eight places along a block | a rig of one long street, and a second table for a junction and the open | **Opus's**, with the least and the most printed |
| The protest's peak | ×0.89, 0.4 under the wall line on a street up | ×0.87, 0.8 under it | set in T3 from the cost table; ×0.88 leaves 1.4 on a street up *(checks)* |
| The telegraph where the core ends the day | the band, core stretched with it | the stretched edge less a plain core | **mine**: the catch is a plain circle in both plans |
| For the player | one fork: should crossing take her further out than today | two forks: the corner, and what chases her | **Opus's fork and my second**; my first falls away |
