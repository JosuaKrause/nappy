# One rule for speeds and distances: the joint plan (snowy-ferret)

Draft 1, by the Fable side, for the Opus side to answer. Build steps only. It stands on `design.md` (the Fable plan), cites its sections by heading and corrects them; where the two differ, this file is the plan. Nothing is built by it.

**Where a number is from.** "Lights" is `fable/lights_joint.py` (output beside it), which is `opus/lights.py` with the amber worked out by `Tuning.signal_amber_seconds()`'s own sum, the share 0.4 added and three ways of building the cycle: arithmetic on one car alone, no crowd. "N1" to "N7" and "W" are the Fable probes, "Probe 1" to "Probe 5" the Opus ones, as `design.md` and `plan-opus.md` name them. "Arithmetic" is worked out here from numbers named beside it. No game was run for this file. A name marked *new* is this plan's.

**Words**, as in `design.md`: the **share of speeds** and the **share of distances** are the two numbers of `--up-the-screen <speeds> <distances>`, each how much of a length running up the screen counts beside one running across (1 is today's game; 0.643 is what the street's camera shows of the ground). A **pair** is both, speeds first. **Seen** is px of the screen. **Up** is up or down the screen. **She** is the mother with the stroller. `GroundRule` is the object that holds the pair for one run and is handed out by the map: `travel()` answers a length a mover covers, `reach()` a length a reach is held over, `drawn()` a shape that has to match a picture.

**The signed plans and their steps**, as `design.md` names them: golden-pelican's (the new streets; its step G switches them on, and H gives the cars their footprints), sandy-penguin's (the numbers and the order H, T2, I, J, K, T4, T1, T3: T2 sets how many people and cars the crowd has, I, J and K are the vehicles' later steps, among them a parked vehicle's body and the man a vehicle lets out, T4 writes the hints, T1 sets the day's clock and the sleep meter, T3 the noise's scale), azure-elk's (the noise) and curly-marmot's (the streets' sizes). V1 to V9, B1 and P are `design.md`'s steps, S1 to S6 `plan-opus.md`'s.

**Every command below** runs on the step's pushed branch, or on the trial branch `trial-sizes-and-speed`, which joins this rule with the city's sizes and is never merged; there `--block 10x13` and the other sizes go on the same line.

## 1. What stands of `design.md`, and what is corrected

| `design.md` | Stands | Corrected to |
|---|---|---|
| "The object, who is handed it, and what stays seen" | `GroundRule` with its three answers, made once from the run's configuration, handed out by the map; `UnshortenedGround` as an object built with one share | each setting runs from 0.4 to 1 (`GroundRule.LEAST`), not from 0.643. No line in the save: a run with any dev flag uses none (`GameSave._uses_save()`). A scene recipe is refused at a pair that is not the shipped one, since 18 of the 26 walk her up or down the screen by seconds |
| the same, "What stays seen" | bodies, touch, tiles, lanes, the camera | **added: whatever is measured round a solid body.** The reach that ends the day round a solid row and the checkpoint's hold are seen px, whole (section 2.2) |
| "Every thing on the item's list" | every row but those named here | the lights (2.1); a stand-off (2.2); what ends the day and a hold (2.2); the dawn's rules, which stay as they are but for two (steps 2 and 4); the day's length, which is left to T1 with no formula |
| "'Nothing behaves differently': what a test holds" | the three statements, module by module, on rules handed in (`tests/ground_rules.gd`, *new*) | the pairs: 1 and 1; 0.643, 0.8 and 0.4 with both alike; 0.643 and 1; 1 and 0.643; 0.7 and 0.9; 0.4 and 1; 1 and 0.4 |
| "The shares, the diagonal and the figures" | what a figure is handed is what its mover covered | two arrow keys held are a heading on the ground (33 degrees on the screen at 0.643); a pointer goes where it points (`Stroller.press_for()`). Which picture is shown (V9) is leafy-stork's and polite-raven's. No figure waits for an answer (inbox #2515) |
| "What gets longer, and what follows the settings" | the walks' table; the horn and the amber by formula | the lights (2.1). The clock, the sleep meter and the calm have no formula: T1 sets them on the pick. A block's depth is the city's sizes' (`CitySizes`, `--block`), and B1 leaves this plan |
| "Every reader, and the check that holds the list" | `tools/check_ground_lengths.py` with its two tables, `SEEN` and `STILL_TO_DO` | it reads the folders that hold lengths of the world (her, the crowd, the events, the resistance, the world, the routes, the city) and leaves `src/ui`, `src/dev` and `src/telemetry` out by folder |
| "The steps" | each step works at every pair, ships 1 and 1 and changes nothing there | five builds and the pick (section 3) |

## 2. Settled here, each with its number

### 2.1 The lights

**Neither critique's way holds over the range. The joint way is the Opus side's with a floor: the main road's green keeps 54% of the cycle, and is never shorter than two blocks' drive and half a second.**

- **What stops a car against the wave** (arithmetic on `TrafficSignals._offset()`, which starts each junction's cycle one block's drive after the last): a car that leaves a light as it turns green reaches the next one two blocks' drive into that light's cycle, one for the drive and one for the offset. If the main green is over by then, it is stopped at every light. All 54 lines of `opus/lights.out.txt` agree: a line has 80% or more stopped exactly where its main green is shorter than two blocks' drive (checked line by line), and so do Lights' 24.
- **Kept at 21.3 s** (the Fable critique): at 0.643 the main green is 9.5 s against a drive of 11.1 s, so that car is stopped at 96% of lights for 9.5 s each; at 0.4 the main road has 5.9 s of green, 28% of the cycle. Out.
- **54% of the cycle** (the Opus critique): holds at 1, 0.8 and 0.643 on both depths, and fails at 0.4 on blocks 416 deep: 18.1 s of green against a drive of 20.8 s, 94% stopped, 11.5 s a light.
- **The joint arithmetic**: amber = `Tuning.signal_amber_seconds()` of the box as driven; a block's drive = `Tuning.signal_travel_seconds()` of the period as driven; main green = the larger of (side green + two ambers) x 0.540625 / 0.459375 and two blocks' drive + 0.5 s; cycle = main green + side green + two ambers. The offsets stay as they are. `Tuning.SIGNAL_PROGRESSION_BLOCKS` (how many blocks apart the wave repeats, 3) goes, and two constants come (*new*): the main green's share, 173/320, which is what it has on today's lattice, and the half second.

| Speeds | Blocks 320 deep: cycle, her longest wait, a car against the wave | Blocks 416 deep |
|---|---|---|
| 1 | 21.3 s, 16.3 s, 3.3 s a light (today's, the same cycle) | 21.3 s, 16.3 s, 2.3 s |
| 0.8 | 23.5 s, 18.5 s, 2.8 s | 23.5 s, 18.5 s, 1.5 s |
| 0.643 | 25.7 s, 20.7 s, 1.9 s | 25.7 s, 20.7 s, 1.0 s |
| 0.4 | 33.7 s, 28.7 s, 4.2 s | 36.7 s, 31.7 s, 3.4 s |

- A car with the wave waits 0.2 to 0.3 s a light in every case. The side street's green stays 5.0 s, and she crosses the main road sideways in 1.39 s at every pair.
- **Not measured**: any of it with a crowd. Step 3 measures the stopped share and the mean speed at 1, 0.8, 0.643 and 0.4 beside main's, since the new streets already raised the stopped share from 0.24 to 0.33.

### 2.2 A pair with unequal shares: what stays fair

**A length is sorted by what it is made of, and a sum is measured by its parts.**

| The length is | Asks | Example |
|---|---|---|
| a radius a row is written with | `reach()` | a noise's two radii, a notice, a pursuer's catch |
| seconds of somebody's speed | `travel()` | two seconds of walking ahead of her, a horn's way, a lunge |
| one of each, end to end | both, each for its part: `GroundRule.seen_span(heading, reached, covered)` (*new*), how far along a heading on the screen they lie | a pursuer's stand-off (`PursuitSpec.standoff()`: his catch and 0.6 s of his approach); the least gap a man is put down from her (`PursuitSpec.least_gap_beside_her()`) |
| measured round a solid body | seen px, whole | the truck that backs in; the firefight; the checkpoint's hold |

- **The day-3 dog's three answers hold from above as from beside at every pair**, not only where the shares are equal: 0.35 s walking into him, 0.60 s standing, 2.05 s walking away. His stand-off is 26 px of catch by `reach()` and 78 px of lunge by `travel()`; the catch is in the gap at both ends, and what is left is covered at speeds that go by one share (arithmetic). `design.md` gave the whole stand-off to `reach()`, which at 1 and 0.643 makes them 0.23 and 0.39 s (the Opus critique, a2).
- **Round a solid body it is seen px whole, not by parts.** At a share of distances of 0.4 the firefight's 84 px would be 33.6 going up, inside the 44 where her body stops against its band (it fails under 0.524); the hut's hold, 32 of body and 48 past it by parts, is 51.2 against the 54 where the stroller stops. So the rule is by kind: a row that is solid and ends the day, and a hold.

**What an unequal pair still moves, and what the game does about it:**

| Pair | What moves | The game |
|---|---|---|
| distances over speeds | her walk out of a reach takes longer going up, by `GroundRule.slowest_way_out()` (*new*: distances over speeds; 1.56 at 0.643 and 1, 2.5 at 0.4 and 1) | **every time that prices such a walk is multiplied by it where the catalogue is made**, as a run's `ChargerTiming` (how every charger's warning and notice play) reaches it today: the warning of each of the 47 rows held to the walk out of its field (step 2), a waiting charger's warning clock (step 4). The curfew's announcement warns 3.1 s at 0.643 and 1 where it warns 2.0. The contract (`Tuning.required_telegraph_time()`) carries the same factor, so the log names nothing at any pair |
| speeds over distances | a pursuer covers the ground between his notice and his stand-off in less time, by `GroundRule.quickest_way_in()` (*new*: speeds over distances) | the pursuit's contract (`Tuning.validate_pursuit()`) prices the lunge's part of a stand-off by it. **A row that fails is named in the log and the trial plays.** The dog who waits (notice 162.5 px as shipped, catch 26, 130 px a second) fails where the distances are under 0.571 of the speeds: `1 0.5` and `0.8 0.4` are named, `1 0.643` is not (arithmetic: 136.5 x distances against 78 x speeds) |
| either | the horn, the amber, the lights (speeds alone); a body, a hold, a deadly touch (neither) | nothing |

### 2.3 The cut: the noise second, a chaser's ranges with his steps

- **The second pull request carries the noise alone** (the Opus side's cut): the field's distance is asked in six places outside `GroundShape`, and it waits for no vehicle.
- **A chaser's ranges never land before his steps.** With every range by `reach()` and his step still at its whole seen speed (the Fable critique's J2 before its J3), the day-3 dog above her at 0.643 and 0.643 leaves 0.39 s standing and 0.71 s walking away (arithmetic: 50.2 px of gap at 130, and at 130 less her 59.2). With his ranges and steps in one pull request it is 0.60 and 2.05 s the day that lands. Until then a chase up the screen is the one step 1 leaves: 0.60 s standing, 1.10 s walking away.
- **What ends the day round a row that does not pursue goes with the noise**, so that her day never ends outside the field the meter shows.

### 2.4 T2, and what the crowd's count reads

**The count reads the street as seen in the crowd's box and no share. T2 stays where it is signed, straight after H.**

- Bodies, the bump and the 28 px she needs are seen px in both plans, so how full a sidewalk is on the screen is people for each seen px of it. That is sandy-penguin's 0.77 (154, 115, 32 and 54), and it follows the city's sizes, not the pair.
- **What the pair does is split them, and no count mends a split**: walkers spend longer on streets running up, so of 200 there are 115 up and 85 across at 0.643 where it is 91 and 109 (Probe 3); 135 and 65 at 0.4 (arithmetic, the same lanes at their paces).
- **The cost of T2 behind the pick** (both critiques' original line): every trial is played on sidewalks 1.3 times as full as today's, and the ones running up 1.64 times at 0.643 (1.30 x 1.26) and 1.9 times at 0.4. With T2 in, they are 0.97 and 1.14 times today's running up, 0.60 and 0.46 running across.
- The floor of a quiet street running across (0.67 to 0.03 points a second at 0.643 and 0.643, Probe 3, one city) is a walker's reach against the 56 px between a sidewalk's two lanes, which no count brings back. It is told with step 2 and is T3's.
- P measures the split, the floor and the gaps on the pick, and sets the count again only if they ask for it.

### 2.5 "Nearest" by walking

**It is the fifth build and is not put to the player**: the red arrow's "closest" is path closeness by their own words (inbox #561 in coral-bunny), and a count of tiles is that only while every step costs the same.

- At 0.643 the calm area nearest by tiles is not the nearest to walk in 7 of 24 cities, by 3.6 to 8.9 s (Probe 2, W). The city's sizes make it so with no share at all once a tile is not square (`--tile`, 28 to 48 px each way).
- **A step costs its px as she walks them**: a tile's width going across, its height over the share of speeds going up, each asked of the tile grid and `travel()`, in whole px, so the sweep keeps a queue of buckets and needs no heap (the longest step, a tile 48 px high at 0.4, is 120).
- **Only the two readers that lead somebody**: the red arrow (`WalkField`) and a chaser's way round the buildings (`ChaseWay`, which follows the same field). The generator's least walk to a park, a beat and a route stay tiles: they are sizes of the city, and one seed stays one city at every pair.
- It does not wait for the pick: at every pair but 1 and 1 a trial's arrow can point at the further place, and the player follows it for whole days.

## 3. The steps

**One fresh builder each. Every step works at every pair from 0.4 to 1, ships 1 and 1, and at 1 and 1 changes nothing** (`design.md`, "'Nothing behaves differently'", the first statement: the traced crowds and days the same as main's, tick for tick). A brief reads its file list again from `origin/main`. Each step empties its own entries of the check's `STILL_TO_DO`.

### Step 1. The two shares are settings, and she walks by the share of speeds

- **Made from** V1 of `design.md`, under way on `feature-snowy-ferret-she-walks-by-the-share-of-speeds`.
- **As corrected in section 1**: the range from 0.4; no line in the save; a recipe refused at a pair not shipped; two keys a heading on the ground, a pointer where it points.
- **Owes before it merges**: the check (`tools/check_ground_lengths.py`, run by `tools/lint.sh`) with every unconverted file in `STILL_TO_DO`. The branch does not have it yet.
- **Its suites hold**: `design.md`'s rows for the object, the flags and her.
- **Waits on**: the new streets (#2511).
- **For the player**: `tools/run.sh --day 1 --invincible --up-the-screen 0.643 1`, and 0.8 or 0.5 in the first place.
- **A trial does not follow yet**: the second number moves nothing. The crowd, the cars and whoever chases her still go at their whole speed up the screen. A horn on a street running across is 2.2 s where crossing it takes her 1.62 s, a margin of 1.36 where 2 is asked (N3), hence `--invincible`. Walking away up the screen from the day-3 dog leaves 1.10 s where it is 2.05 s. 35 of 47 rows warn too briefly going up (N5). The arrow counts tiles.

### Step 2. A noise is measured by the share of distances, and so is what ends the day inside it

- **Made from** V5, the telegraph's half of V7, and the Opus plan's S4 less its chases.
- **The mechanism**:
  - `GroundShape`'s two distances and its outline ask `reach()`; a moving field's stretch reads the speed it covers ground at; the crowd's and the events' sources and their culls follow.
  - The event answers one gap to what ends the day (*new*, in `EventInstance`), which both the end (`is_lethal_at()`) and the mark over her head (`EventExcitement`, `WarningBoard`) ask: seen px for a solid row, `reach()` for any other that does not pursue. A pursuer's catch stays as it is until step 4.
  - `GroundRule.slowest_way_out()`; the telegraph's contract and the 47 warnings lengthened by it where the catalogue is made (2.2).
  - The one dawn rule of the noise that asks "near enough": the grid of the park she used yesterday (`DawnSpoilers._spoiling_grid()`) counts the ground's depth by `reach()`, so its rows of noise still meet. Every other dawn rule is untouched, and a seed is the same day at every pair but for that park.
  - No row's role moves: the bounds a role is held to stay seen.
- **Files**: V5's of `design.md`, and `src/events/simulation/warning_board.gd`, `src/events/data/event_catalogue.gd`, `src/autoload/tuning.gd` (the telegraph's contract), `src/ground_rule.gd`, `src/events/model/dawn_phases/dawn_spoilers.gd`.
- **Its suites hold**: with the shares equal a pass up a row costs what the pass across costs, for every row with a point's field; a band's field is measured from where its body is seen; the truck that backs in ends her day when she walks into it from above at 1 and 0.4; every row passes the telegraph's contract at every pair of `tests/ground_rules.gd`; at 1 and 1 `docs/COSTS.md` is the same byte for byte.
- **Waits on**: step 1. Not on the vehicles' step I.
- **For the player**: `tools/run.sh --day 1 --invincible --layers 1 --up-the-screen 0.643 0.643` beside the same with `0.643 1`; `--layers 1` draws each field's outline.
- **Told with it** (Probe 1, today's radii): from the far sidewalk of a street running across, at 0.643 and 0.643 the man who shouts goes from 4.7 points off the bar to not heard, the curfew's announcement from 2.0 points to not heard, the fire truck from 25.2 to 8.8. A quiet street running across loses nearly all of its floor. Above and below a solid thing that ends the day, her day ends where the meter is not yet full.
- **A trial does not follow yet**: chases (as after step 1); the crowd and the roads until step 3.

### Step 3. The crowd and its traffic: a lane is covered by the share of speeds, and the road's contract reads what is walked and driven

- **Made from** V2 and V3; the Opus plan's S2.
- **The mechanism**: the lane step along and across, held as the lane's two paces in numbers (a call on a handed object costs 174 ns against 22, N7); every length along a lane (the gap, the sights, the brake's room, the stop line); the pace along a turn's arc; the walkers' and the cars' pictures handed what they covered. The horn asked for the road as she walks it, its watch, the way to her as the wheels roll; the amber and the lights of 2.1; the event cars' horn and stand.
- **Files**: V2's and V3's of `design.md`.
- **Its suites hold**: `tests/crowd_rig.gd` and `test_car_strategy.gd` on a lane up as on a lane across; the fairness suite and its three tables with a car along each kind of street at four shares of speeds; `test_traffic_signals.gd`: the main green outlasts two blocks' drive at every pair on blocks 320 and 416 deep, and at 1 and 1 on 320 the cycle is main's; a car's speed has no step where a turn lands, where the share of speeds is the pictures'.
- **Its description measures**, at 1, 0.8, 0.643 and 0.4 beside main's: the stopped share, the mean speed, the gaps to cross a street running across and the main road, the walkers' split by direction, the crowd's tick (`tests/probes/m159_crowd_tick_cost.gd`).
- **Waits on**: step 1 and H, which writes the same car code. The event cars' part merges with J, whichever lands second.
- **For the player**: `tools/run.sh --day 1 --up-the-screen 0.643 0.643`, and `0.8 0.8`; `--invincible` only while step 4 is out.
- **Told with it**: at 0.643 she waits up to 20.7 s at the main road where it is 16.3 (28.7 at 0.4); a horn on a street running across comes 3.4 s ahead where it is 2.2, from a car up to 655 px off, twice the screen's half (5.4 s and about 1025 px at 0.4, arithmetic); an ordinary street running across takes her 1.62 s to cross where it takes 1.04; sidewalks running up are about a quarter fuller and those running across a fifth emptier.

### Step 4. Whoever walks or comes after her among the events keeps his seconds in every direction

- **Made from** V4, V6 and the rest of V7; the Opus plan's S3 and the chases of S4.
- **The mechanism**: his step by the share of speeds (`Navigator.walk()` and a step along a heading; a route, a beat, a departure, a trail; every figure's `walk_on()`); his ranges by the share of distances (a notice, a catch, a set-off, the yield of a walker making way); a stand-off and a least gap by their parts (`GroundRule.seen_span()`); the pursuit's contract with `quickest_way_in()`, and a waiting charger's clock with `slowest_way_out()`. What starts off screen counts the screen's edge as it is walked (`Offscreen`, `EventDef.warning_time()`); the lead ahead of her; the hint to turn round; the cordon. The second dawn rule that asks "near enough": the guard near a mark stands where his notice by `reach()` covers it (`ResistanceDirector`).
- **Files**: V4's, V6's and V7's of `design.md`, less the telegraph's contract, with `src/events/data/parts/pursuit_spec.gd`.
- **Its suites hold**: the day-3 dog's three answers with the dog above her as beside her, at every pair of `tests/ground_rules.gd`; a walk down a list of points and its turned copy take the same seconds and show the same pictures; `tests/test_no_pop_in.gd` at every pair; the pursuit's contract names the waiting dog at 1 and 0.5 and not at 1 and 0.643.
- **Waits on**: step 1. Not on I, J or K: whichever lands second merges.
- **If its brief finds it more than one review reads**, the cut is by who moves, never by share: first whoever walks a way and comes after nobody (routes, beats, departures, what starts off screen, the hints), which is the share of speeds alone; then whoever comes after her or a passer-by, steps and ranges together, with the resistance.
- **For the player**: `tools/run.sh --day 3 --up-the-screen 0.643 0.643` for the dog, then any day at any pair with no `--invincible`.
- **A trial does not follow yet**: the arrow counts tiles (step 5). The day's clock is today's 210 s: step G's walked days take 86.5 s of it in the mean, about 110 s at 0.643 and 150 s at 0.4 by the walk of a period (arithmetic on N2), so `--day-length` is at hand for a slow pair on deep blocks.

### Step 5. The nearest place is the nearest to walk

- **Made from** the Opus plan's S6, as 2.5 corrects it.
- **Files**: `src/world/walk_field.gd`, `src/world/chase_way.gd`, `src/city/city_map.gd` (the sweep the arrow is handed).
- **Its suites hold**: the arrow's pick is a slow exact search's pick on a mocked map at four pairs and on a tile that is not square; at 1 and 1 on a square tile the field is main's, label for label. Its description has the sweep's cost beside main's (`tests/probes/plush_moose_arrow_cost.gd`).
- **Waits on**: step 1. After step 4 where both write `chase_way.gd`.
- **For the player**: `tools/run.sh --day 6 --up-the-screen 0.643 0.643`, a day with a task and its arrow.

### P. The pick ships

- **Made from** P of `design.md`. The pair in `Tuning`; the 18 recipes with a leg up or down walked again; the save's format number raised once; `docs/COSTS.md` regenerated; the docs and skills of `design.md`, "What it overturns".
- **Measures, on main and on the branch**: the traffic (as step 3); the pull-off walks and their horns; the walkers' split, a quiet street's floor and the crowd's count against T2's; the far sidewalks' passes on both kinds of street; the escape's two walks against their clocks; a day of the noise-filled park. What a day places is not measured again: the dawn is untouched.
- **Waits on**: steps 2 to 5, K, T4, and the player's pair. Empty if the pair is 1 and 1.

## 4. Among H, T2, I, J, K, T4, T1, T3

    vehicles:   H    T2   I    J    K    T4                  P    T1   T3
    the rule:   1    2    3 (after H)    4    5              P

- Steps 2, 4 and 5 wait on step 1 alone and can be built side by side; step 3 follows H. The player has both numbers for a pass one pull request after her walk, the streets after H, chases with no vehicle waited for.
- H, T2, I, J, K and T4 stand as signed. P takes its turn after K and T4, and T1 and T3 measure on what P ships. No release is cut from G until T3, as signed.
- leafy-stork (the parents' walk in 32 pictures) waits on nothing here: her pictures keep today's camera, and the speed up the screen is free to play with (inbox #2515).

## 5. What it overturns, beyond `design.md`'s list

`design.md`, "What it overturns", stands with these lines changed:

| Where | `design.md` has | The joint plan has |
|---|---|---|
| golden-pelican 3.6, sandy-penguin 4.2, curly-marmot 6: a wave of three blocks, her wait about 14 s | a wave of two by formula, 22.1 s | no number of blocks: the main green 54% of the cycle and no shorter than two blocks' drive; 25.7 s and a wait of 20.7 s at 0.643. The comment on `Tuning.SIGNAL_PROGRESSION_BLOCKS` keeps its reasoning (the wave serves one direction) on the new constants |
| sandy-penguin 5, curly-marmot 8: the order | H, I, J, K, T4, P, T2, T1, T3 | H, T2, I, J, K, T4, P, T1, T3: only P is added |
| curly-marmot 6 and 10, sandy-penguin 4.2: the clock | by formula from T1's reference | as signed, set by T1, on the pick |
| curly-marmot 9: the block's depth | a setting of this plan | the city's sizes' |
| azure-elk and curly-marmot on the dawn | the dawn's reaches by `reach()` | untouched but for the noise-filled park's grid and the guard near a mark |

## 6. Not verified

- The lights with a crowd on them, at any pair.
- The truck, the firefight and the hut in a running game: 2.2 is worked out from the rows' numbers.
- What a waiting charger does at a pair the contract names (distances under 0.571 of the speeds).
- That the 47 lengthened warnings sit well with what follows them in a row's own script; step 2's builder reads each.
- The walkers' split at 0.4, and a walked day's length at any pair but today's.
- Whether step 4 fits one builder.

## Still disagreed

**Two lines where this draft does not take the Opus critique's way:**
1. **T2 straight after H, as signed** (2.4), where the critique has it after the pick. The number: 1.64 times today's fullness on sidewalks running up in every trial at 0.643, against 0.97 with T2 in.
2. **"Nearest" by walking built before the pick, and the generator left counting tiles** (2.5), where the critique has it after the pick and the Opus plan has the generator in it.

**Three things neither critique has, for the Opus side to check:**
3. The lights' floor of two blocks' drive (2.1), and whether the half second is enough: at 0.4 on blocks 320 deep the car against the wave waits 4.2 s a light where it waits 3.3 today.
4. A stand-off by its parts (2.2), which takes the place of the critique's "way in" for the dog's timing and leaves that factor to the contract alone.
5. What ends the day round a solid row in seen px whole, the firefight with the truck (2.2), and that reach landing with the noise in step 2 and not with the chases.

## For the player

**Nothing to answer.** Every open thing is a run: the pair to keep is found by playing steps 1 to 4, and what each step tells beside its run is in its section.
