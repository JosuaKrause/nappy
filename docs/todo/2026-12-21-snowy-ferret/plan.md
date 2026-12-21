# One rule for speeds and distances: the plan (snowy-ferret)

Signed by both planners, 2026-12-21.

The plan of the entry snowy-ferret, "Everything moves slower up and down the screen, so feet stay planted" (`docs/todo/2026-12-21-snowy-ferret/`). Joined from the Fable plan and the Opus plan (`design.md`, `plan-opus.md`), their two critiques, the first joint draft and the Opus side's answer to it (`discussion/`); all of them, with the probes, are in `docs/evidence/snowy-ferret-plans-2026-12-21/`, and `fable/` and `opus/` below name its two folders. Planned against the tree with the new streets switched on (pull request #2511). Where one of those files differs from this one, this one is the plan.

**The player's words it rests on.** Speeds differ by direction, the expected speeds with their vertical axis shrunk, as one general transformation so that nothing behaves differently (inbox #2502 in spry-lynx; inbox #2501 in spry-lynx is the note beside it). The speed up the screen, the distances up the screen and the city's sizes are settings to try by playing (inbox #2514 in olive-hawk). Blocks get bigger, not less deep (inbox #2506 in olive-hawk). How much a foot may slide up and down the screen is played with (inbox #2515 in olive-hawk); that the walks keep today's camera is the assistant's pick there, open to the player's overturn. The red arrow's "closest" is closeness by path (inbox #561 in coral-bunny).

**Where a number is from.** "Lights" is `opus/lights_slow.py` and `fable/lights_joint.py` (each with its output beside it): arithmetic on one car alone, no crowd. "N1" to "N7" are the lines of `fable/snowy_ferret_numbers.out.txt`, "W" is `fable/snowy_ferret_walks.out.txt`, "Probe 1" to "Probe 5" are `opus/sf1_passes.out.txt` to `opus/sf5_scale.out.txt`. "Arithmetic" is worked out here from numbers named beside it. No game was run for this file. A name marked *new* is this plan's.

**Words.**
- **Seen** is as the screen shows it: the map's px, in which every place, tile, street width and picture is held.
- **Up** is up or down the screen. A **street running up** runs north to south on the screen, a **street running across** east to west. A **period** is a block and the street after it.
- A **share** says how much of a length running up the screen counts beside one running across: 1 is all of it, 0.643 is what the street's camera, 40 degrees down, shows of the ground. **The share of speeds** is how fast things go up beside sideways; **the share of distances** is how far a reach goes up beside sideways. A **pair** is both, speeds first.
- A length **as walked** or **as driven** is a seen length divided by the share of speeds along it.
- **She** is the mother with the stroller.
- **The signed plans and their steps**: golden-pelican's (the vehicles and the new streets; its step G switches the streets on, H gives the cars their footprints, I, J and K are the vehicles' later steps, among them a parked vehicle's body and the man a vehicle lets out), sandy-penguin's (the city at people's scale: T2 sets how many people and cars the crowd has, T4 writes the hints, T1 sets the day's clock and the sleep meter, T3 the noise's scale; its order is H, T2, I, J, K, T4, T1, T3), azure-elk's (the noise), each `docs/todo/2026-12-14-<name>/plan.md`, and curly-marmot's (the streets' sizes, `docs/todo/2026-12-19-curly-marmot/plan.md`).

## 1. In short

- **The rule.** A place stays where it is seen. A length a mover covers is turned by the share of speeds, a length a reach is held over by the share of distances, in one object made when the game starts and handed on. Nothing reads a share of its own.
- **Two settings, one flag.** `--up-the-screen <speeds> <distances>` (`?up-the-screen=speeds,distances` on the page), each from 0.4 to 1. The game ships 1 and 1 until the player picks.
- **Five builds and the pick.** Her walk; the noise; the crowd and its traffic; whoever walks or chases among the events; the nearest place by walking; then the pair the player keeps. Each build works at every pair, and the player tries it from its pushed branch.
- **What it costs at 0.643 and 0.643**: she, the crowd and the cars go 0.643 as fast up; a block and its street take 9.5 s going up against 6.6 s across; her door to the nearest calm area is 26.2 s where it is 21.4 (W); a horn on a street running across comes 3.4 s ahead where it comes 2.2; she waits up to 20.7 s at the main road where she waits 16.3; from the far sidewalk of a street running across most noises are not heard.

## 2. The rule

### 2.1 The object

- **`UnshortenedGround`** (`src/unshortened_ground.gd`) is an object built with one share. It answers a way as seen put before its shortening and back (`of_seen()`, `seen()`), the same for a length along one axis (`length_of_seen()`, `seen_length()`), how long a seen way is by its share (`length()`), how far a mover heading some way on the screen is seen to go for each px it covers (`pace()`: 1 across, the share up) and that step as a seen move (`step()`).
- **`GroundRule`** (`src/ground_rule.gd`, *new*) holds three of them and is what is handed on: `travel()` (the share of speeds), `reach()` (the share of distances) and `drawn()` (the pictures' share, 0.643, the camera the cars are rendered from, which is no setting). `GroundRule.LEAST` is 0.4, a little under the 0.423 of its length a stride up the screen shows at in the parents' pictures.
- **Who makes it**: the composition root, once, from the run's configuration (`RunConfig.ground_rule()`), which answers the shipped rule (`Tuning.SPEEDS_UP_THE_SCREEN`, `Tuning.DISTANCES_UP_THE_SCREEN`, both 1.0) or the one `--up-the-screen` asks for; the flag is refused outside 0.4 to 1 before anything is built.
- **Who hands it out**: the map (`WorldMap.ground_rule()`). The navigator, the lane movers, she and every event figure hold a map already; a suite hands a map another rule.
- **A run with the flag uses no save** (`GameSave._uses_save()` answers no for any dev flag), and **a scene recipe is refused at a pair that is not the shipped one**: 18 of the 26 walk her up or down the screen by seconds, so at another share of speeds she ends elsewhere.
- **A path in a tick asks no object**: a lane mover holds the two paces of its axis as numbers, since a call on a handed object costs 174 ns against 22 ns for plain arithmetic (N7) and the crowd steps hundreds of movers a tick.

### 2.2 Which share a length asks

**A length is sorted by what it is made of, and a sum is measured by its parts.**

| The length is | Asks | Examples |
|---|---|---|
| covered by a mover, or seconds of somebody's speed | `travel()` | a step; a gap by headway; the room to brake in; a horn's way; a road's width as she walks it; a period as a car drives it; two seconds of walking ahead of her; a lunge; the ground a figure's step is fed |
| a radius a row is written with | `reach()` | a noise's two radii; a notice; a pursuer's catch; a set-off |
| one of each, end to end | each for its part: `GroundRule.seen_span(heading, reached, covered)` (*new*), how far along a heading on the screen they lie | a pursuer's stand-off (`PursuitSpec.standoff()`: his catch and 0.6 s of his approach); the least gap a man is put down from her (`PursuitSpec.least_gap_beside_her()`) |
| a shape that has to match a picture | `drawn()` | a car's footprint and strike box; the arc of a turn |
| measured round a solid body | seen px, whole | the reach that ends the day round a solid row (the truck that backs in, the firefight); the checkpoint's hold |
| a body, a tile, the screen | seen px | her 14 px, the stroller's 8, the 28 px she needs, a walker's bump; tiles, the lattice, a street's widths, a lane's line; a press, the camera, what is out of sight, the crowd's box, the badges at the screen's edge |

- **Round a solid body it is seen px whole, not by parts.** By the share of distances the firefight's 84 px falls inside the 44 where her body stops against its band once that share is under 0.524, and the hut's hold (32 px of body and 48 past it) is 51.2 px by parts at 0.4, short of where the stroller ahead of her is stopped. So it is by kind: a row that is solid and ends the day, and a hold.
- **A length by any share is never shorter than its seen length.** So a check that something is far enough in seen px still holds, and only a check that something is near enough has to ask. **The dawn's rules stay as they are** for that reason, and a seed is the same day at every pair. Two of them ask "near enough" and are converted: the grid of the park she used yesterday (step 2) and the guard near a mark (step 4).
- **Two arrow keys held are a heading on the ground**: 33 degrees on the screen at 0.643, at 77 px a second. **A pointer goes where it points** (`Stroller.press_for()` turns a heading on the screen into what is pressed). What she covers is 92 walking and 168 running in every direction, so there is still one walk and one run (PLAYTEST-27).
- **Every figure is handed what its mover covered**, so a cycle is one number of px covered in every direction at every pair. Which of its pictures a figure is shown in is not this plan's.
- **Searches that count tiles** (a beat, a route, the generator's least walk to a park, a way round) go on counting tiles: they are sizes of the city, and one seed stays one city at every pair. The two sweeps that lead somebody count px as walked (step 5).

### 2.3 A pair with unequal shares

| Pair | What moves | The game |
|---|---|---|
| distances over speeds | her walk out of a reach takes longer going up, by `GroundRule.slowest_way_out()` (*new*: distances over speeds where that is over 1; 1.56 at 0.643 and 1, 2.5 at 0.4 and 1) | every time that prices such a walk is multiplied by it where the catalogue is made, as a run's `ChargerTiming` (how every charger's warning and notice play) reaches the rows: the warning of each of the 47 rows held to the walk out of its field (step 2), a waiting charger's warning clock (step 4). The curfew's announcement warns 3.1 s at 0.643 and 1 where it warns 2.0. The contract (`Tuning.required_telegraph_time()`) carries the same factor |
| speeds over distances | a pursuer covers the ground between his notice and his stand-off in less time, by `GroundRule.quickest_way_in()` (*new*: speeds over distances where that is over 1) | the pursuit's contract (`Tuning.validate_pursuit()`) prices the lunge's part of a stand-off by it. A row that fails is named in the log and the game plays. The dog who waits (notice 162.5 px, catch 26, 130 px a second) fails where the distances are under 0.571 of the speeds: `1 0.5` and `0.8 0.4` are named, `1 0.643` is not (arithmetic: 136.5 x distances against 78 x speeds) |
| either | the horn, the amber, the lights (speeds alone); a body, a hold, a deadly touch (neither) | nothing |

- **The day-3 dog's three answers hold from above as from beside at every pair**: 0.35 s walking into him, 0.60 s standing, 2.05 s walking away, the timing the player approved (PLAYTEST-145). His stand-off is 26 px of catch by `reach()` and 78 px of lunge by `travel()`; the catch is in the gap at both ends, and what is left is covered at speeds that go by one share (arithmetic).
- Without the lengthening, 35 of the 47 rows warn too briefly going up at 0.643 and 1: the barricade 0.90 s of 1.35, the curfew's announcement 2.00 of 2.79 (N5).

### 2.4 The lights

**The main road's green keeps 54% of the cycle and is never shorter than the slowest car's drive to the next light.**

- **What stops a car against the wave** (`TrafficSignals._offset()` starts each junction's cycle one block's drive after the last, at the cars' mean pace, 157.5 px a second): a car that leaves a light as it turns green reaches the next one a block's drive at its own pace and one block's offset into that light's cycle. If the main green is over by then, it is stopped at every light. Cars drive at 130 to 185 px a second (`Tuning.CAR_SPEED`) and one cannot pass another, so the slowest sets the floor.
- **The arithmetic**: amber = `Tuning.signal_amber_seconds()` of the box as driven; main green = the larger of (side green + two ambers) x 0.540625 / 0.459375 and one block's drive at the mean pace (the offset) + one block's drive at the slowest car's (`Tuning.CAR_SPEED.x`, 130) + 0.5 s; cycle = main green + side green + two ambers. The offsets stay as they are. `Tuning.SIGNAL_PROGRESSION_BLOCKS` (how many blocks apart the wave repeats, 3) goes; two constants come (*new*): the main green's share, 173/320, which is what it has on blocks 320 deep at 1, and the half second. The reasoning on that constant, that the wave serves one direction, stays with them.

| Speeds | Blocks 320 deep: cycle, her longest wait, the most a car against the wave waits a light | Blocks 416 deep |
|---|---|---|
| 1 | 21.3 s, 16.3 s, 3.7 s | 21.3 s, 16.3 s, 2.8 s |
| 0.8 | 23.5 s, 18.5 s, 3.3 s | 23.5 s, 18.5 s, 2.2 s |
| 0.643 | 25.7 s, 20.7 s, 2.6 s | 26.6 s, 21.6 s, 3.1 s |
| 0.4 | 35.6 s, 30.6 s, 3.7 s | 38.9 s, 33.9 s, 4.4 s |

- The last number is the worst of a car at 130, 145, 157.5 and 185 px a second (Lights). The side street's green stays 5.0 s, and she crosses the main road sideways in 1.39 s at every pair.
- **Weighed and out**: a cycle kept at 21.3 s (at 0.643 the main green is 9.5 s, and a car against the wave is stopped at 96% of lights for 9.5 s each); a wave of two blocks (the same, 10.2 s each); 54% with no floor (at 0.4 on blocks 416 deep, 94% stopped, 11.5 s a light); a floor at the mean pace (a car at 130 is stopped at 93 to 95% of lights for 10.3 to 12.7 s at 0.643 on 416 and at 0.4 on both depths).

### 2.5 The crowd's count

**The count reads the street as seen in the crowd's box and no share, so T2 stands where it is signed, straight after H.**

- Bodies, the bump and the 28 px she needs are seen px, so how full a sidewalk is on the screen is people for each seen px of it. That is sandy-penguin's 0.77 (154, 115, 32 and 54), and it follows the city's sizes, not the pair.
- **What the pair does is split them, and no count mends a split**: walkers spend longer on streets running up, so of 200 there are 115 up and 85 across at 0.643 where it is 91 and 109 (Probe 3); 135 and 65 at 0.4 (arithmetic, the same lanes at their paces).
- With T2 in, sidewalks running up are 1.26 times as full as today's at 0.643 and 1.48 at 0.4, those running across 0.78 and 0.60; without it 1.64 and 1.93, and 1.01 and 0.78.
- The floor of a quiet street running across (0.67 to 0.03 points a second at 0.643 and 0.643, Probe 3, one city) is a walker's reach of 30 px against the 56 px that lie between a sidewalk's two lanes by `reach()`, which no count brings back. It is T3's.

### 2.6 What a test holds

Three statements, held module by module (a suite tests the one module it is named for), each on a map handed the rule of its case. `tests/ground_rules.gd` (*new*) has the pairs: 1 and 1; 0.643, 0.8 and 0.4 with both alike; 0.643 and 1; 1 and 0.643; 0.7 and 0.9; 0.4 and 1; 1 and 0.4.

1. **At 1 and 1 the game is today's.** After each of steps 1 to 4, the place, heading and speed of every mover and every meter are the same on every tick as on main, in the traced crowds and days the crowd's and the events' steps are held by (`tools/decisions.sh cozy-owl` has the form: two cities, 1800 ticks). Step 5 is the one step that may differ (its section says by how much).
2. **With the two shares equal, a scene turned a quarter plays the same.** A scene on open ground whose movers are points is laid out once, and once more with every way from her starting place, every heading and every press turned a quarter before the shortening. Stepped by the same ticks, each mover's way from that place in the second is the first's turned the same quarter (within 0.01 px), every meter reads the same (within 0.001), every change of state falls on the same tick, and every figure has covered the same ground.
3. **With the two shares apart, each reader follows its own.** A mover covers the same px a second by `travel()` in every direction whatever the share of distances is, and a reach ends at the same `reach()` length whatever the share of speeds is, so a line that asks the wrong share, or multiplies by a number of its own, fails.

**What cannot satisfy the second, and is told as such**: the streets (at 0.643 a street running across is 240 px seen and 373 as walked, one running up 288; a road 149 against 128; so crossing takes 1.62 s against 1.39 s); bodies and the 28 px; tiles; the screen (640 by 560 px as walked at 0.643); what is measured round a solid body; the pictures of people rendered from 25 degrees.

**The check that holds the list**: `tools/check_ground_lengths.py` (*new*, run by `tools/lint.sh`, built as `tools/check_tile_arithmetic.py` is) fails a `distance_to`, a `distance_squared_to`, a `direction_to` or a vector's `length` in the folders that hold lengths of the world (her, the crowd, the events, the resistance, the world, the routes, the city) outside the two classes' files, unless the line's function is listed. Two tables, each entry a file, a function and a reason: `SEEN` (a body, the screen, a tile's vector, round a solid body) and `STILL_TO_DO` (a file a later step converts, with its step). An entry that no longer holds a line fails too, so a step empties its own, and nothing but 1 and 1 ships before `STILL_TO_DO` is empty. It cannot see a length written as a difference of two coordinates or a product of a speed and a time; the suites on pairs with unequal shares hold those. `fable/readers.out.txt` lists the 535 lines under `src/` that measure a length or advance a place, and `design.md`, "Every thing on the item's list" and "Every reader", sorts them; a builder sorts its own files again by 2.2.

## 3. The steps

**One fresh builder each, one pull request each. Every step works at every pair from 0.4 to 1 and ships 1 and 1. Steps 1 to 4 change nothing at 1 and 1** (2.6, the first statement); step 5 may. A brief reads its file list again from `origin/main`. Each step empties its own entries of `STILL_TO_DO`, and writes the doc sentences of section 5 that it makes untrue.

**The player plays each step from its pushed branch.** The orchestrating session also joins a step's branch with the city's sizes on a trial branch that is never merged, where `--block 10x13` and the other sizes go on the same line.

### Step 1. The two shares are settings, and she walks by the share of speeds

- **The mechanism**: 2.1 whole; the car's turn asks the lattice's `drawn()`; her velocity is eased as she covers ground and moved as seen (`Stroller._physics_process()`), so she is seen at 59.2 and 108 px a second going up at 0.643 (N1); `current_speed()`, `is_idle()` and `run_excess_ratio()`, which the baby reads, answer what she covers; a walk the game leads (`Stroller.lead()`) the same; her figure and wheels are handed what she covered; two keys and a pointer as 2.2 has them; the check with every unconverted file in `STILL_TO_DO`.
- **Files**: `src/unshortened_ground.gd`, `src/ground_rule.gd`, `src/dev/dev_flags.gd`, `tools/lib_dev_flags.sh`, `src/run_config.gd`, `src/autoload/tuning.gd` (the three shares), `src/city/street_lattice.gd`, `src/world/world_map.gd`, `src/city/city_map.gd`, `src/interior/interior_map.gd`, `src/main.gd`, `src/simulation_builder.gd`, `src/crowd/car_turn.gd`; `src/player/stroller.gd`, `src/player/pushing_figure.gd`, `src/ui/touch_controls.gd`, `src/day/door_step_out.gd`, `src/day/opening_shot.gd`, `src/day/escape_walk_in.gd`, `src/dev/walk_plan.gd`, `src/dev/route_rig.gd`, `src/dev/scene_recipe_runtime.gd`; `tools/check_ground_lengths.py`, `tools/lint.sh`.
- **Its suites hold**: `tests/test_unshortened_ground.gd` and `tests/test_ground_rule.gd` (*new*): `seen()` and `of_seen()` undo each other, `pace()` is 1 across and the share up, `step()` covers what it was handed, a share of 1 answers plain px. `tests/test_run_config.gd` and `tools/test_cli_help.sh`: the flag is refused outside its range before anything is built, and a recipe with it. `tests/test_stroller_ground.gd` and `tests/test_touch.gd`: two seconds east and two seconds south cover the same ground and show the same picture of the walk; a pointer at 45 degrees on the screen walks her at 45 degrees on the screen, two keys at 33 at 0.643; the baby is charged for a run alike both ways. `tests/test_walk_plan.gd` on several rules.
- **Waits on**: the new streets.
- **For the player**: `tools/run.sh --day 1 --invincible --up-the-screen 0.643 1`, and 0.8 or 0.5 in the first place.
- **A trial does not follow yet**: the second number moves nothing. The crowd, the cars and whoever chases her go at their whole speed up the screen. A horn on a street running across is 2.2 s where crossing it takes her 1.62 s, a margin of 1.36 where 2 is asked (N3), hence `--invincible`. Walking away up the screen from the day-3 dog leaves 1.10 s where it is 2.05 s (arithmetic). 35 of 47 rows warn too briefly going up (N5). The arrow counts tiles.

### Step 2. A noise is measured by the share of distances, and so is what ends the day inside it

- **The mechanism**:
  - `GroundShape.field_distance()` and `eccentric_distance()`, which `Field.falloff()` prices, and the shape's outline ask `reach()`: a point's field is seen 1 wide by the share deep, and a band's is measured from its spine, which stays where its body is seen. A moving field's stretch (`Field.eccentricity()`) reads the speed it covers ground at. The crowd's and the events' sources and their culls follow.
  - The event answers one gap to what ends the day (*new*, in `EventInstance`), which both the end (`EventInstance.is_lethal_at()`) and the mark over her head (`EventExcitement`'s projection, `WarningBoard`) ask: seen px for a solid row, `reach()` for any other that does not pursue. A pursuer's catch stays seen px until step 4.
  - `GroundRule.slowest_way_out()`; the telegraph's contract and the 47 warnings lengthened by it where the catalogue is made (2.3).
  - The grid of the park she used yesterday (`DawnSpoilers._spoiling_grid()`, whose rows are spaced by how far one noise reaches) counts the ground's depth by `reach()`, so its rows still meet. That park is the one thing a day places differently by pair.
  - No row's role moves: the bounds a role is held to stay seen.
- **Files**: `src/ground_shape.gd`, `src/field.gd`, `src/world/excitement_source.gd`, `src/crowd/crowd_excitement.gd`, `src/crowd/crowd_sources.gd`, `src/events/simulation/event_excitement.gd`, `src/events/simulation/event_instance.gd`, `src/events/simulation/warning_board.gd`, `src/events/data/event_def.gd`, `src/events/data/event_catalogue.gd`, `src/autoload/tuning.gd` (the telegraph's contract), `src/ground_rule.gd`, `src/events/model/dawn_phases/dawn_spoilers.gd`, `src/player/hints/far_sidewalk.gd`, `src/player/hints/seen_things.gd`, `src/dev/debug_layers.gd`.
- **Its suites hold**: `tests/test_events_costs.gd`, `tests/test_shapes.gd`, `tests/test_excitement_source.gd`: with the shares equal a pass up a row costs what the pass across costs, for every row with a point's field; a band's field is measured from where its body is seen; the drawn outline is the priced one. The event's suite: the truck that backs in ends her day at 42 px from its middle, where her own body stops, above it as beside it, at 1 and 0.4; the mark and the end ask one gap. `tests/test_events_catalogue.gd`: every row passes the telegraph's contract at every pair of `tests/ground_rules.gd`. At 1 and 1 `docs/COSTS.md` is the same byte for byte.
- **Waits on**: step 1. Not on the vehicles' step I.
- **For the player**: `tools/run.sh --day 1 --invincible --layers 1 --up-the-screen 0.643 0.643` beside the same with `0.643 1`; `--layers 1` draws each field's outline.
- **Told with it** (Probe 1, today's radii): from the far sidewalk of a street running across, at 0.643 and 0.643, the man who shouts goes from 4.7 points off the bar to not heard, the curfew's announcement from 2.0 points to not heard, the fire truck from 25.2 to 8.8. A quiet street running across loses nearly all of its floor (2.5). Above and below a solid thing that ends the day, her day ends where the meter is not yet full; the mark over her head still comes 0.7 s ahead.
- **A trial does not follow yet**: chases, as after step 1; the crowd and the roads until step 3.

### Step 3. The crowd and its traffic: a lane is covered by the share of speeds, and the road's contract reads what is walked and driven

- **The mechanism**:
  - The lane step along and across (`LaneMover._propose_the_step()`), as the lane's two held paces; every length along a lane the strategies read (the gap by headway, the sights, the brake's room, the stop line's setback), with the car's own length in a gap by `drawn()`; the pace along a turn's arc, whose shape stays `drawn()`; the walkers' and the cars' pictures handed what they covered.
  - The horn is asked for the road as she walks it (`StreetSection.road_walked_px()`, *new*, and the map's): 128 px on a street running up, and 149 on one running across at 0.643, so 2.9 s and 3.4 s. Its watch and the way to her as the wheels roll follow. The event cars' horn and stand the same.
  - The amber and the lights of 2.4.
- **Files**: `src/crowd/lane_mover.gd`, `src/crowd/lane_strategy.gd`, `src/crowd/car_strategy.gd`, `src/crowd/walker_strategy.gd`, `src/crowd/crowd.gd`, `src/crowd/car_look.gd`, `src/crowd/walker_look.gd`, `src/crowd/car_turn.gd`, `src/crowd/car_strike.gd`, `src/world/give_way.gd`, `src/city/street_section.gd`, `src/city/street_lattice.gd`, `src/world/world_map.gd`, `src/city/traffic_signals.gd`, `src/events/simulation/behaviours/event_car_driving.gd`, `src/events/simulation/way_on.gd`, `src/autoload/tuning.gd` (the lights).
- **Its suites hold**: `tests/crowd_rig.gd` and `tests/test_car_strategy.gd`: a queue's gaps and the headway on a lane up as on a lane across. `tests/test_tuning_fairness.gd` and the three table suites (`tests/way_table_rig.gd`): the horn she gets is at least `Tuning.required_horn_time()` of the road as she walks it, with the car along each kind of street, at four shares of speeds. `tests/test_traffic_signals.gd`: the main green outlasts the slowest car's drive to the next light at every pair on blocks 320 and 416 deep, the amber clears the box as driven, and at 1 on 320 the cycle is main's. `tests/test_turns.gd`: where the share of speeds is the pictures', a car's speed has no step where a turn lands. `tests/test_car_driving.gd`.
- **Its description measures**, at 1, 0.8, 0.643 and 0.4 beside main's: the stopped share and the mean speed (the new streets raise the stopped share from 0.24 to 0.33), the gaps to cross a street running across and the main road, the walkers' split by direction, the crowd's tick (`tests/probes/m159_crowd_tick_cost.gd`).
- **Waits on**: step 1 and H, which writes the same car code. The event cars' part and J: whichever lands second merges main.
- **For the player**: `tools/run.sh --day 1 --up-the-screen 0.643 0.643`, and `0.8 0.8`; with `--invincible` while step 4 is out.
- **Told with it**: at 0.643 she waits up to 20.7 s at the main road, 21.6 on blocks 416 deep (30.6 and 33.9 at 0.4), where it is 16.3; a horn on a street running across comes 3.4 s ahead where it is 2.2, from a car up to 655 px off, twice the screen's half (5.4 s and about 1025 px at 0.4, arithmetic); an ordinary street running across takes her 1.62 s to cross where it takes 1.04, against cars at their whole seen speed; sidewalks running up are about a quarter fuller and those running across a fifth emptier.
- **A trial does not follow yet**: chases, until step 4.

### Step 4. Whoever walks or comes after her among the events keeps his seconds in every direction

- **The mechanism**:
  - His step by the share of speeds: `Navigator.walk()` and a step along a heading (`Navigator.cover()`, *new*: the seen move of so much covered, less what a solid takes); a pursuer's, a grabber's and a leaver's step; the length of a route, a trail and a walked line; every figure's `walk_on()`.
  - His ranges by the share of distances: a notice, a catch, a set-off, the lead of a walker making way (`Tuning.CROWD_YIELD_DISTANCE`). A stand-off and a least gap by their parts (`GroundRule.seen_span()`). The pursuit's contract with `GroundRule.quickest_way_in()`, and a waiting charger's clock with `slowest_way_out()` (2.3).
  - What starts off screen counts the screen's edge as it is walked (`Offscreen`'s lead, `EventDef.warning_time()`): 320 px to the side and 280 above or below at 0.643, so a thing at 130 px a second created just out of sight above her arrives in 2.15 s where it takes 1.38 (N6). The lead ahead of her (`Tuning.AHEAD_LEAD_DISTANCE`, two seconds of walking) is laid as she walks it; the hint to turn round, the neighbor's band and the cordon's walk to the gap the same.
  - The guard near a mark stands where his notice by `reach()` covers it (`ResistanceDirector`, the upper end of his band).
- **Files**: `src/world/navigator.gd`, `src/world/chase_way.gd`; under `src/events/simulation/behaviours/`: `event_route_walk.gd`, `event_departure.gd`, `event_officer.gd`, `event_trail.gd`, `event_pursuit.gd`, `event_grab.gd`, `event_investigation.gd`, `event_notice_run.gd`, `event_unreachable.gd`, `roadblock_far_guard.gd`; under `src/events/simulation/`: `event_instance.gd`, `event_excitement.gd`, `warning_board.gd`, `set_off_watch.gd`, `checkpoint_controller.gd`, `event_spawner.gd`, `pending_warning.gd`, `event_director.gd`, `events_ahead.gd`; `src/events/data/event_def.gd`, `src/events/data/event_catalogue.gd`, `src/events/data/parts/pursuit_spec.gd`; `src/offscreen.gd`, `src/world/spawn_siting.gd`; `src/resistance/resistance_director.gd`, `src/resistance/park_cordon.gd`; `src/crowd/walker_strategy.gd` (the yield); `src/player/hints/her_way.gd`, `src/player/hints/route_line.gd`, `src/player/hints/turn_back_watcher.gd`; `src/telemetry/telemetry_observer.gd` (a distance printed beside a reach is the one the game compared); `src/autoload/tuning.gd` (the pursuit's contract), `src/ground_rule.gd`.
- **Its suites hold**: `tests/test_events_pursuit.gd`: the day-3 dog's three answers with the dog above her as beside her, at every pair of `tests/ground_rules.gd`; a waiting charger's warning clock and a shake-off the same. The navigator's suites, `tests/test_event_route_walk.gd` and `tests/test_event_departure.gd`: a walk down a list of points and its turned copy take the same seconds and show the same pictures. `tests/test_pursuer_on_foot.gd`, `tests/test_checkpoints.gd`: the hold starts walking straight at the hut from above at 0.4. `tests/test_no_pop_in.gd` at every pair. `tests/test_events_catalogue.gd`: the pursuit's contract names the waiting dog at 1 and 0.5 and not at 1 and 0.643.
- **Waits on**: step 1. Not on I, J or K: whichever lands second merges main.
- **If its brief finds it more than one review reads**, the cut is by who moves, never by share: first whoever walks a way and comes after nobody (routes, beats, departures, what starts off screen, the hints), which is the share of speeds alone; then whoever comes after her or a passer-by, steps and ranges together, with the resistance. A chaser's ranges never land before his steps: with his ranges by 0.643 and his step still whole, the day-3 dog above her leaves 0.39 s standing and 0.71 s walking away (arithmetic).
- **For the player**: `tools/run.sh --day 3 --up-the-screen 0.643 0.643` for the dog, then any day at any pair with no `--invincible`.
- **A trial does not follow yet**: the arrow counts tiles (step 5). The day's clock is 210 s at every pair: the walked days of the new streets take 86.5 s of it in the mean, about 110 s at 0.643 and 150 s at 0.4 by the walk of a period (arithmetic on N2), and `--day-length` is there for a slow pair on deep blocks.

### Step 5. The nearest place is the nearest to walk

- **The mechanism**: the sweep that says which of several places is closest (`WalkField`) counts each step in px as she walks them: a tile's width going across, its height over the share of speeds going up, each asked of the tile grid and `travel()`, in whole px, so the sweep keeps a queue of buckets and needs no heap (the longest step, a tile 48 px high at 0.4, is 120). Its two readers lead somebody: the red arrow (`ResistanceDirector._retarget_the_arrow()`) and a chaser's way round the buildings (`ChaseWay`). Two readers compare the sweep's length with a count of tiles and are put in px with it: the arrow's hold (`ARROW_HOLD_TILES`, 4, so that it does not flicker between two places) and how stale a chaser's way may get (`ChaseWay.REFRESH_SHARE`, a quarter of his walk, held against tiles she has moved).
- **Why**: at 0.643 the calm area nearest by tiles is not the nearest to walk in 7 of 24 cities, by 3.6 to 8.9 s (Probe 2, W), and a trial's arrow then points at the further place for whole days.
- **It is the one step that may change the game at 1 and 1**, since the streets' tiles are not square there (a road of 128 px is tiles of 44, 40 and 44, one of 96 px two of 48): by px 2 of 799 pairs of calm areas rank differently, and no nearest one in 24 cities (Probe 2).
- **Files**: `src/world/walk_field.gd`, `src/world/chase_way.gd`, `src/resistance/resistance_director.gd`. `CityMap.walk_field_from()` stays, and with it the wrong-way arrow of day 1 (`WayToRoute`), which asks for the way back and compares no places, and the generator's fields.
- **Its suites hold**: the arrow's pick is a slow exact search's pick on a mocked map at four pairs; on a map of square tiles at 1 and 1 the field is main's, label for label; the hold and the refresh in px. Its description says how often the arrow and a chaser's way differ on the game's city at 1 and 1, and has the sweep's cost beside main's (`tests/probes/plush_moose_arrow_cost.gd`).
- **Waits on**: step 1; after step 4, which writes `src/world/chase_way.gd` too.
- **For the player**: `tools/run.sh --day 6 --up-the-screen 0.643 0.643`, a day with a task and its arrow.
- **A trial does not follow yet**: nothing of the rule. The day's clock, the sleep meter and the crowd's count are measured on the pick (P, T1).

### P. The pick ships

- **The mechanism**: the player's pair in `Tuning`; the 18 recipes with a leg up or down walked again; the save's format number raised once; `docs/COSTS.md` regenerated; the signed lines, docs and skills of section 5 rewritten for the pair.
- **Measures, on main and on the branch**: the traffic, as step 3; the pull-off walks and their horns (`tests/probes/golden_pelican_pull_off_walks.gd`); the walkers' split, a quiet street's floor and the crowd's count against T2's; the far sidewalks' passes on both kinds of street; the escape's two walks against their clocks; a day of the noise-filled park. What else a day places is not measured again: the dawn is untouched.
- **Waits on**: steps 2 to 5, K, T4, and the player's pair. It is empty if the pair is 1 and 1.
- **For the player**: the game with no flag.

## 4. Among H, T2, I, J, K, T4, T1, T3

    vehicles:   H    T2   I    J    K    T4                  P    T1   T3
    the rule:   1    2    3 (after H)    4    5              P

- Steps 2, 4 and 5 wait on step 1 alone and are built side by side; step 3 follows H. So the player has both numbers for a pass one pull request after her walk, the streets after H, and chases with no vehicle waited for.
- H, T2, I, J, K and T4 stand as signed. P takes its turn after K and T4, and T1 and T3 measure on what P ships: the day's clock and the sleep meter have no formula here, and T3 sets the noise's scale and a walker's reach. No release is cut from G until T3, as signed.
- leafy-stork (the parents' walk in 32 pictures) waits on nothing here.

## 5. What it overturns

**Signed lines.** At 1 and 1 none moves but the lights' constant. The orchestrating session rewrites each for the pair that ships (P); the right column is 0.643 and 0.643 on blocks 320 deep.

| Where | Line | Becomes |
|---|---|---|
| curly-marmot, 4 | "A px costs the same up the screen as across it. Her speed (92 px a second), the crowd's speeds, every reach and every clock are in px and read no tile." | what a px up the screen costs is two settings, one for speeds and one for distances; at 0.643 a px up is 1.56 px walked |
| curly-marmot, 4 | "Going a block up the screen is 8% shorter than a block across" | 9.47 s against 6.61 s |
| curly-marmot, 4 | "Searches go on counting tiles" | they do, but for the red arrow's and a chaser's sweep, which count px as walked |
| curly-marmot, 1 and 4 | a period up 6.09 s; across the road 1.04 and 1.39 s; her door to calm 21.4 s | 9.47 s; 1.62 and 1.39 s; 26.2 s |
| curly-marmot, 6, and golden-pelican, 1, 3.3 and 3.6 | the horn 2.2 s on a road of 96 px; the watch 563 and 581 px; the amber 2.4 s from a box of 240 px; her wait about 14 s; a wave of three blocks | 3.4 s, the road being 149 px as she walks it; 655 px as driven; 3.4 s from 373 px; 20.7 s; no number of blocks (2.4) |
| golden-pelican, 3.5 | the least gap 70.9 and the stop line 36.5 heading up | 65.9 and 33.6 as seen: the nose of 14 and the 8 are driven |
| sandy-penguin, 4.1 and 4.3 | her speeds, a car's speeds and sights, a pursuit's speeds and `AHEAD_LEAD_DISTANCE` as px | px as covered, and a reach by the share of distances; `OUT_OF_SIGHT`, the crowd's box and the stream stay px of the screen |
| sandy-penguin, 5, and curly-marmot, 8 | the order H, T2, I, J, K, T4, T1, T3 | P between T4 and T1 |
| azure-elk, 1, 5 and 8 | "A noise is priced by plain px"; "heard 262 px in every direction"; "A noise is round"; crossing a street running across gets her as far out of a noise as today | by the share of distances: 262 px to either side and 168 above and below; further out |
| snowy-ferret's README | "about 0.64"; "Blocks 256 px deep, the pick"; T1 and T3 wait for the rule's build | two settings from 0.4 to 1; a block's depth is the city's sizes'; they wait for P |

**Records**: none is rewritten. The step that changes a thing a record describes cites it: golden-magpie (her pictures step by what she covered), teal-osprey (a walker's one cycle for every 54 px, whichever way), freckled-swan (the horn counts the way a car covers), cozy-owl (the lengths tuned against lanes keep their px), bouncy-tapir (the horn and the amber as formulas of the street's px: of the street as walked and driven).

**Doc sentences and skills, each in the pull request that makes it untrue**: `docs/MECHANICS.md`, "Movement" (the speeds and the two settings; step 1), "A car is lethal", "The traffic fairness contract", "How a car turns", "Traffic queues" (step 3), "Excitement falloff" (step 2), "Running that matters" (step 1), "Telegraphing" (steps 2 and 4); `docs/EVENTS.md`, "The emission model" (step 2) and "Everything arrives from off screen" (step 4); `docs/CITY.md` (the lights, step 3); `docs/ARCHITECTURE.md` (where the two classes live, step 1); `docs/COSTS.md` (regenerated at P); the skills **crowd-traffic** (the horn as long as the road she stands on is wide; `references/turns.md`; the wave; step 3), **events** (a warning stated over distance and checked by walking; steps 2 and 4), **balance** (`references/route-costs.md`, a pass at the walking speed; P), **city** (a rule line for the check; step 1), **using-tools** and **verify** (the flag; step 1).

## 6. Not verified

- Everything in 2.4 is one car alone: a queue's start, and slow cars holding up fast ones, are first seen in step 3.
- The truck, the firefight and the hut in a running game: 2.2 is worked out from the rows' numbers.
- What a waiting charger does at a pair the contract names (distances under 0.571 of the speeds).
- How the 47 lengthened warnings play: a warning of 6.5 s is 16 s at 0.4 and 1. Step 2's builder reads each row's own script against it.
- The walkers' split at 0.4, and a walked day's length at any pair but 1 and 1.
- Whether step 4 fits one builder.
- The file lists are sorted from `fable/readers.out.txt` by file, not line by line.

## Still disagreed

Nothing.

## For the player

**Nothing to answer.** Every open thing is a run: the pair to keep is found by playing steps 1 to 4, and what each step tells beside its run is in its section.
