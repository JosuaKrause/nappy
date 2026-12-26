# One rule for speeds and distances: the Fable plan (snowy-ferret)

The Fable planner's own plan for the entry snowy-ferret, "Everything moves slower up and down the screen, so feet stay planted" (`docs/todo/2026-12-21-snowy-ferret/`), step 1 of the debate. Read against the tree with the new streets switched on, a checkout of the tree with the new streets on at 798427686. A design only: nothing is built.

**Two corrections from the player came while it was written, and the plan is built on them** (relayed by the orchestrating session):
- **The numbers are settings to try by playing** (inbox #2514): the code is structured so that the speed up the screen beside sideways, the distances up the screen beside sideways, a block's size and the like are easy to change, and the player decides by playing and not from pictures. So the share for speeds and the share for distances are two settings, each from 0.643 to 1, given when the game starts; both at 1 is today's game; no step works at one value only; and the steps reach a build the player can try as early as they can.
- **Blocks grow, they do not shrink** (inbox #2506): a house on a block 320 px deep holds no room and hallway. The plan holds for a depth of 320 to 416 px, itself a setting.

**Where a number is from.** "Probe N" is `fable/snowy_ferret_numbers.gd` (its output `fable/snowy_ferret_numbers.out.txt`, lines N1 to N7): the game's own formulas (`Tuning`, `StreetLattice`, the catalogue) asked with lengths as they are walked. "Probe W" is `fable/snowy_ferret_walks.gd` (output beside it): the quickest walk from her door to every calm area of 24 generated cities, in seconds, for three shares of speed and three depths of a block. "Probe R" is `fable/snowy_ferret_roles.gd`: every row's loud reach against the two bounds it is held to. "Readers" is `fable/readers.sh`, whose list is `fable/readers.out.txt`. All ran in a scratch checkout at 798427686. "Arithmetic" is worked out here from a setting named beside it. A name marked *new* is this plan's. `fable/design-before-the-two-settings.md` is this plan as it stood before the two corrections, with one share and blocks of 256 and 208.

**Words.**
- **Seen** is as the screen shows it: the map's px, in which every place, tile, street width and picture is held today.
- A **share** says how much of a length running up the screen is seen: 1 is all of it (today's game), 0.643 is what the street's camera, 40 degrees down, shows of the ground. There are three:
  - **the share of speeds** (a setting): how fast things go up and down the screen beside sideways;
  - **the share of distances** (a setting): how far a reach goes up and down the screen beside sideways (a noise, a notice, a chase's ranges);
  - **the pictures' share** (0.643, no setting): the angle the cars and the crowd's people are rendered from, which a car's footprint and its turn are already shown through.
- **The rule at full** is both settings at 0.643. A length **as walked** or **as driven** is a seen length divided by the share of speeds along it.
- A **place** is a point of the map. A **way** is what lies between two places, or what a mover covers in a tick.
- A **street running up** runs north to south on the screen, a **street running across** east to west. **She** is the mother with the stroller.
- **The flip of the streets** is golden-pelican's step G.
- **The signed plans** are golden-pelican's, sandy-penguin's, azure-elk's (each `docs/todo/2026-12-14-<name>/plan.md`) and curly-marmot's (`docs/todo/2026-12-19-curly-marmot/plan.md`).

## 1. In short

- **The rule.** A place stays where it is seen. **A length that a mover covers is turned by the share of speeds, and a length that a reach is held by is turned by the share of distances**, in one object made when the game starts and handed on. Nothing reads a share of its own.
- **Two settings, one command.** `--up-the-screen <speeds> <distances>` (*new*; `?up-the-screen=speeds,distances` on the page), each from 0.643 to 1. At 1 and 1 the game is today's, tick for tick, after every step.
- **The first step is already a build to try**: she walks by the share of speeds. The crowd follows in the second, everything else on foot in the fourth, the noise in the fifth (section 9).
- **The speeds alone is a setting, not a design** (0.643 and 1), and what it breaks is reported by the game: 35 of the 47 rows that owe her the time to walk out of their field warn too briefly going up or down (probe N5). With the two shares equal no contract moves.
- **What stays seen**: tiles and street widths, bodies and the 28 px she needs, touch, the camera and what is out of sight, lane lines (section 3).
- **A foot and a wheel stay put at one rate in every direction where the share of speeds is the pictures' share**, 0.643. Any other value slides them; the player sees by how much.
- **At the rule at full**: she, the crowd and the cars go 0.643 as fast up and down the screen; a noise reaches 0.643 as far there and costs the same to pass either way; a chase, a horn and a warning take the same seconds in every direction; her door to the nearest calm area is 26.2 s where it is 21.4, and 27.1 s on blocks 416 deep (probe W).
- **What follows the settings follows by formula**: the horn, the lights, and from step V8 the day's clock and the calm, so that any choice makes a day that can be played. What ships is measured: T2, T1 and T3 of sandy-penguin's plan, on the values the player picks.

## 2. Three ways to build it, and what each breaks

| Way | What it is | What it breaks |
|---|---|---|
| **A. The speeds alone, in each mover** (the plainest) | every mover multiplies its own step up and down the screen; every reach stays a circle on the screen | It is the rule with the distances left at 1, so everything a slower walk out of a round field costs: **the telegraph contract** (`Tuning.required_telegraph_time()`, the walk out of a field at her walking speed) is 1.56 times too short going up: 35 of 47 rows fail it (N5: the barricade 0.90 s of 1.35, the curfew's announcement 2.00 of 2.79, the truck backing in 3.00 of 4.36); at a share of 0.8, 32 rows; at 0.9, 24. **A pass**: she is in a noise 1.56 times as long going up or down, so `docs/COSTS.md` needs a second column, and a row can be friction one way and a wall the other. **A chase**: the day-3 dog's three answers, which the player approved in seconds, differ by direction. And as code it is a multiplication in every mover, which is what cannot be changed in one place. |
| **B. Positions on the ground** (a transform at the view) | the simulation holds every place before the camera shortens it; one node scales the world and every picture is scaled back | Every reader of a place against a tile, a street or a picture: the lattice (a block's tile would be 32 by 49.8), the tile grid curly-marmot's steps built, 26 scene recipes, saves, every `position` a look draws at, the engine's own collision. It also welds the two shares into one, so speeds and distances cannot be tried apart. The distance readers it spares are about 535 lines (Readers); the place readers it turns over are several thousand. |
| **C. Places seen, ways turned by one object** (chosen) | places, tiles and pictures as today; one object answers the seen move of a step, the length of a way as a mover covers it, and the length of a way as a reach is held by it; every such length asks it | The work: about 535 lines measure a length or advance a place (Readers), of which about 330 are sorted in section 5 as asking the object. A reader left out is not seen at 1 and 1, so a check holds the list (section 5). |

**A is one corner of C's settings**, and the player can stand in it: `--up-the-screen 0.643 1`. For anything going sideways every share is 1, so every number the player has tuned by eye keeps its meaning there.

## 3. The object, who is handed it, and what stays seen

**Two classes, both in the data layer, arithmetic only.**

- **`UnshortenedGround`** (`src/unshortened_ground.gd`), which today is four static functions and a constant that a car's turn and the lattice's tightest turn ask, **becomes an object built with one share**. No constant is left in it.

| It answers | For whom |
|---|---|
| `of_seen(way)`, `seen(way)`: a way as seen put before its shortening, and back (today's two, as methods) | her velocity, a field's way to her, a turn's arc |
| `length_of_seen(vertical, length)`, `seen_length(vertical, length)`: the same for a length along one axis (today's two) | everything in a lane: a gap, a sight, a step |
| `length(way)` *new*, `distance(from, to)` *new*: how long a seen way is by this share | a reach; a way walked |
| `pace(heading)` *new*: how far a mover heading that way on the screen is seen to go for each px it covers: 1 across, the share up, 0.765 at 45 degrees for a share of 0.643 | every free mover's step |
| `step(heading, covered)` *new*: that step as a seen move | the navigator, her, a flock |

- **`GroundRule`** (*new*, `src/ground_rule.gd`) **holds three of them** and is what is handed on: `travel()` (the share of speeds), `reach()` (the share of distances) and `drawn()` (the pictures' share). It also answers `slowest_way_out()`: how many times as long the walk out of a reach takes in its worst direction, the share of distances over the share of speeds where that is over 1, else 1.

| A reader asks | When the length is | Examples |
|---|---|---|
| `travel()` | covered by a mover, or held against a mover's speed and a time | a step; a gap by headway; the room to brake in; the way a horn counts; the width of a road as she walks it; a period as a car drives it; two seconds of walking ahead of her; the ground a figure's step is fed |
| `reach()` | how far something reaches from where it is | a noise's two radii; a notice, a stand-off, a catch, a deadly core; a set-off; the room the dawn keeps round a field |
| `drawn()` | a shape that has to match a picture | a car's footprint and strike box; the arc of a turn |
| nothing | a body, a tile, the screen | below |

- **Who makes it**: the composition root (`main.gd`), once, from the run's configuration: `RunConfig.ground_rule()` (*new*) answers the shipped rule or the one `--up-the-screen` asks for, as `RunConfig.charger_timing()` answers `--chargers`. The flag is parsed in `DevFlags` with the others, refused outside 0.643 to 1 before anything is built (**cli-tools**). The shipped values are two constants in `Tuning`, both 1.0 until the player picks; the pictures' share is a third, 0.643, with the comment that it is the renders' camera and no dial.
- **Who hands it out**: the map. `StreetLattice` is built with it (it already asks the pictures' share for the tightest turn, `tightest_turn()`), and `WorldMap.ground_rule()` (*new*) answers its lattice's, and on a map with no lattice (a building's inside, a rig's open ground) the one it was handed, in one method of the base class, as `WorldMap.grid()` answers the tile grid. The navigator, the lane movers, her and every event figure hold a map already. A suite hands a map another rule.
- **A run's save names the rule and the lattice it was played on**, and a save of another is dropped for a fresh start, as a save of another format is (`GameSave`).
- **`Tuning`'s numbers keep their values.** A speed is what a mover covers a second; a radius is a reach. The contracts between them (`validate_event()`, `validate_pursuit()`, `required_horn_time()`, the amber's sum) are sums of those and stand as written, with one factor: where a walk out of a reach is priced, the time is multiplied by `slowest_way_out()`, which is 1 whenever the two shares are equal.
- **A setting that breaks a contract is reported and still plays.** `EventDef.validate()` already pushes an error and lets the game run. So `--up-the-screen 0.643 1` plays, and the log names the 35 rows and by how much. The catalogue's suite holds the contracts at the shipped values, so no unfair pair can ship.
- **A mover holds its speed as it covers ground and its heading as seen**, as today: the heading is the datum the pictures and the strike box read (`LaneMover.heading()`), and `velocity()`, which predictions add to a place, stays the seen velocity. How fast something goes (her run's excess, a field's stretch `Field.eccentricity()`, a figure's step) is asked as `travel().length()` of that velocity.
- **A path in a tick asks no object**: a lane mover holds the two paces of its axis as numbers, set when its axis changes, and every other mover holds the `UnshortenedGround` it asks, since a call on a handed object costs 174 ns against 22 ns for plain arithmetic (N7) and the crowd steps hundreds of movers a tick.

**What stays seen, and why.**

| Stays in px of the screen | Why |
|---|---|
| Tiles, the lattice, a street's four widths, a block | the map as it is drawn; each is its own setting of the lattice (section 8, "A block's depth") |
| Bodies and contact: her 14 px, the stroller's 8, a walker's bump, an object "solid at half its silhouette", the 28 px she needs, the strips of `tests/test_sidewalk_is_shut.gd` | a body is what its picture covers, and a strip beside a van is a thing she sees. A vehicle's footprint is a rectangle shown through the pictures' share (golden-pelican's plan, 3.5), and stays so |
| Touch: a press, the rings, the dead zone | a press is a heading on the screen (section 7) |
| The camera, the view (640 by 360), `Tuning.OUT_OF_SIGHT` (420), where a warned thing is created just out of sight, the crowd's box (800), the events' stream (900 and 260), the badges at the screen's edge | they are about what the screen shows. Where one of them is held against a speed, the screen's edge is put through `travel()` first (section 4, "what starts off screen") |
| A lane's line and width, and how far off its line something still counts (`CROWD_YIELD_LATERAL` 30 px, the hut's and the boom's tolerances) | places across a street, asked of `StreetSection` in px |
| Searches that count tiles (the walk field, the route cells, a way round) | they answer what can be reached. Which of two walks is the quicker is another question (section 8) |

**A length by any share is never shorter than its seen length**, since no share is over 1. So a check that something is far enough in seen px (out of sight, outside the stream radius, outside a field when it streams in) still holds, and only a check that something is near enough has to ask the object.

## 4. Every thing on the item's list

"Today" is the tree at 798427686, and the game at 1 and 1 after every step. "Then" names the share each asks, with its numbers at the rule at full (0.643 and 0.643).

| Thing | What it reads today | What it asks then | Does she notice, at the rule at full |
|---|---|---|---|
| **Her walk and run**, pushing and carrying (`Stroller._physics_process()`: the pressed heading times 92 or 168 px a second, eased by `ACCELERATION` and `FRICTION`) | px of the screen | `travel()`: her velocity is eased as she covers ground, toward the pressed heading at 92 or 168, and moved as seen: 59.2 and 108 px a second up or down, 70.4 and 128.5 at 45 degrees on the screen (N1). `current_speed()`, `is_idle()` and `run_excess_ratio()`, which the baby reads, answer what she covers, so a run costs what it costs in every direction | yes: it is the change |
| A walk the game leads (`Stroller.lead()`: her step out of the door, the opening shot, the escape's walk in) | px a second | `travel()` | the door's step takes 1.56 times as long, as every walk up or down |
| The camera's look-ahead (`Stroller._lead()`, 46 px squashed by `OBLIQUE_Y` 0.7) | its own squash | stays its own: it is a place on the screen, and at 1 and 1 it has to be today's | no |
| **The crowd** (`LaneMover._propose_the_step()`: along its lane at its pace, across at `STEER_SPEED` 90) | px | `travel()`, as the lane's two held paces: walkers 30 to 48 px a second and cars 84 to 119 as seen on a street running up | yes |
| A walker making way (`CROWD_YIELD_DISTANCE` 96 px ahead of her, the sidestep) | px | `reach()` for the 96; how near her line (30 px) stays seen | no |
| **A car's following, braking and sights** (`CAR_HEADWAY_TIME` 0.85 s, `CAR_GAP_MIN`, `CAR_BRAKE` 320, `CAR_ZEBRA_SIGHT` and `CAR_JUNCTION_SIGHT` 200 px, the stop line's setback) | px along the lane against px a second | `travel()` for every length along the lane; the car's own length in a gap is `drawn()`. With step H's footprint a queue's gap is 102.5 as driven, seen 65.9 heading up (H signs 70.9: its nose of 14 is added in px of the screen) | a queue on a street up stands as close as its cars' pictures say |
| **A car's turn** (`CarTurn`) | a circle before the pictures' shortening; the car's pace along it seen through `seen_pace_at()` | the arc's shape is `drawn()`, the pace along it `travel()`: at 1 and 1 that is today's turn, at the rule at full the speed no longer steps where the arc lands on a street running up (`LaneMover.velocity()` says today that it does) | a car leaves a turn up the screen at the pace it took it |
| **The strike and the horn** (`CarStrike.covers()`, `CarStrategy._way_to()`, `Tuning.car_horn_time()` asked for `WorldMap.road_px_at()`) | the box and the way in px; the road's width in px | the box is the front half of the footprint, `drawn()` (H); the way is what the wheels roll, `travel()`; **the horn is asked for the road's width as she walks it**, `travel()`: 128 on a street up, and 96 seen, 149 as walked, on a street across, so 2.9 s and **3.4 s** (2.2 as signed; the least fair is 3.25, N3). The watch is 655 px as driven, 421 as seen along a street up | on a street across the horn comes 1.2 s earlier, from a car up to 655 px off; on the main road from 421 px, still off the screen |
| **The lights** (`TrafficSignals`: the cycle from the period along the main road, 560 px, the amber from the box, 240 px) | px | `travel()` for both, 871 and 373 as driven: an amber of 3.4 s, and a cycle of 33.2 s at the wave of three blocks, her longest wait 28.2 s where the signed plan has about 14 (16.3 by the formula on the flip's tree, N4). **The wave follows by formula** (section 8): two blocks, a cycle of 22.1 s and a wait of 17.1 s. The side street's green (5.0 s) covers her 1.39 s across the main road as today | the wait at the main road, about as today's plan has it |
| **Whoever pursues her** (`EventPursuit._chase()`: the range to her, the stand-off, the notice radius, the catch, a step of its speed straight at her through `Navigator.step()`) | px | `reach()` for every range, `travel()` for his step along his seen heading. `Tuning.validate_pursuit()` stands as written where the shares are equal, and takes `slowest_way_out()` where they are not | a chase takes the same seconds whichever way it runs. A waiting charger notices her 0.643 as far off above or below him on the screen |
| A pursuit's lead and what is sent at her (`Tuning.AHEAD_LEAD_DISTANCE` 184 px, "two seconds of walking"; `Offscreen.lead()`: the screen's edge and the closing speed times the notice) | px | `travel()`: 184 as she walks it along her heading, seen 118 going up (N6); the screen's edge stays seen and the notice's part is paced | no |
| **What starts off screen** (`EventDef.warning_time()` counts from `Offscreen.min_boundary()`, 180 px, the view's short axis; `EventSpawner`, `PendingWarning`, the explosion's set-off distance) | the edge in px against px a second | the edge put through `travel()`: 320 to the side, 280 above or below (the screen shows 640 by 560 px as walked, N1). A thing at 130 px a second created just out of sight above her arrives in 2.15 s where it takes 1.38 today (N6) | things from above and below come as late as things from the side |
| **The noise** (`GroundShape.field_distance()` and `eccentric_distance()`, priced by `Field.falloff()`; the crowd's fields the same) | the distance in px | `reach()`: a point's field is seen 1 wide by 0.643 deep; a band's is measured from its spine, which stays where its body is seen; a moving thing's stretch reads the speed it covers ground at | she is charged the same for a pass in every direction, so `docs/COSTS.md` stays one table. The meter, the rim and the caret say it; nothing draws a noise's edge (**cues**: no rings) |
| **The warnings** (a telegraph in seconds; the mark over her head: within `WarningBoard.LETHAL_MARK_LEAD`, 0.7 s, of the radius that ends the day and closing; the caret's projection) | seconds; the gap and its closing in px | `reach()` for the gap and its closing; the projection moves places by seen velocities, as today, and prices them by `reach()` | no |
| What ends the day at a distance, a hold, a set-off (`EventDef.lethal_reach()`, `core_within()`, the checkpoint's `detain_distance()`, `SetOffWatch`) | px | `reach()`; a body's own touch stays seen | a deadly core is seen 0.643 as deep above and below its thing |
| **The stroller's steps and wheels, and every walking figure's** (`PushingFigure.cover()`, `WalkerFigure.cover()`, `RollingWheels`, a figure's `walk_on()`) | the px moved | `travel()`: what the mover covered. One cycle for every `CYCLE` px covered, whichever way | section 7 |
| **Placements and lengths stated as a walk's time** | | | |
| the hint to turn round (6 tiles, "two seconds of walking"), the neighbor's band (8 tiles), the lesson's dog walker's head start (seconds times her speed, `EventDirector`), the cordon's `walk_to_the_gap` (px over 92) | tiles and px | `travel()`: a time, laid along the way it is walked | no |
| a beat (10 tiles), a route (36 to 60 tiles), the least walk to a park (36 tiles), the search for a crossing (12 tiles) | tiles | tiles, as signed: each stands for blocks covered (sandy-penguin's plan, 4.2). A beat of 10 tiles takes 1.56 times as long on a street up, and so does her walk past it, so the opening it leaves her (`PacingOpeningRule`) is the same share of it | a patrol up the screen takes longer to come round |
| **The dawn's rules** (the room a row's field needs: `EventPlan.distance_from()`, `MastSites`, `OneNoticeRule`, `DayReach`, `StreetInvalidation.room_around()`) | px between places | `reach()` where they hold a reach, seen where they hold a body with her 14 px beside it | along a street up a field denies fewer tiles: measured for the pick (section 9) |
| **The badges at the screen's edge, and where things enter** (`BadgeModel`, `DangerEdge`; `SpawnSiting.just_out_of_sight()`; the crowd's walkers and cars recycled at the edge of their box) | px of the screen | the same: each is about the screen. A badge's seconds are its row's own | no |
| **Collision bodies** (her circle of 14 px, the stroller's of 8, a body's `GroundShape`, the bump, the navigator's swept step) | px of the screen | the same (section 3) | no |
| **The day's length** (`Tuning.DAY_LENGTH_SECONDS` 210, the curfew's 180) | set for today's walks | follows the walk of a period by formula, and is measured by T1 for the pick (section 8) | a longer day |
| The run log's distances | px | a distance printed beside a reach is the one the game compared | in the log only |

## 5. Every reader, and the check that holds the list

535 lines under `src/` measure a length between two places or advance a place by a speed (Readers: `distance_to`, `length`, `move_toward`, `direction_to` and a product with `delta`, comments left out). Sorted by what each asks. The counts by kind are read off the list file by file, not line by line; a builder sorts its own files again.

| What the line asks | Where (lines in the list) | Then |
|---|---|---|
| A place advanced by a speed | her (`stroller.gd`), the lane step (`lane_mover.gd`, `car_strategy.gd`), the navigator's walk (`navigator.gd`), nine event behaviours, the cordon's officers (`park_cordon.gd`): about 35 | `travel()`, or the lane's held pace |
| A reach held against a way to her or to a place | the chase and its kin (`event_pursuit.gd`, `event_grab.gd`, `event_investigation.gd`, `event_officer.gd`, `event_notice_run.gd`, `checkpoint_controller.gd`, `event_instance.gd`, `warning_board.gd`, `set_off_watch.gd`): about 60; the resistance (`resistance_director.gd`, `park_cordon.gd`): about 70 of its 90 | `reach()` |
| A field's distance | `ground_shape.gd` (10), `crowd_excitement.gd`, `excitement_source.gd`, `event_excitement.gd`, `event_def.gd`: about 25 | `reach()`, in `GroundShape` |
| The dawn's room between things | `src/events/model/` and `data/` (50), `src/routes/` (6) | `reach()` for a reach; seen for a body (about one in five) |
| The length of a walked line | `her_way.gd`, `route_line.gd`, `event_route_walk.gd`, `event_trail.gd`, `opening_shot.gd`, `Navigator._length_of()`: about 25 | `travel()` |
| A length along a lane (not in the list: a difference of two `_along()`) | `lane_mover.gd`, `car_strategy.gd`, `walker_strategy.gd`, `crowd.gd`, `src/world/give_way.gd` | the lane's `Lane` view answers them as the mover covers them (`travel()`) |
| A body, a contact, a tolerance across a lane | `separation_pass.gd`, the bump in `crowd.gd`, `event_body.gd`, `route_sidewalk_rule.gd`, `walker_door_hold.gd`: about 30 | stays |
| The screen: out of sight, the view, a badge, the scenery's residency, touch | 12 lines read `OUT_OF_SIGHT`; `spawn_siting.gd`, `scenery_residency.gd`, `touch_controls.gd`, `danger_edge.gd`, `badge_model.gd`: about 45 | stays, but where the edge is held against a speed |
| A nearest of several, a tie, a tile's vector | 26 lines measure from `tile_to_world()`; the generator, `dawn_spoilers.gd`, `city/`: about 60 | stays where it only orders; `travel()` where the nearest is the quickest to walk to |
| Not a length of the world: a string's length, a color's ease, a frame's time, the developer's layers | `src/dev`, `src/ui`, `src/telemetry`, `sprites.gd`: about 100 | stays; the developer's fields layer draws the outline the object gives |

- **`tools/check_ground_lengths.py`** (*new*, run by `tools/lint.sh`), built as `tools/check_tile_arithmetic.py` is: it fails a `distance_to`, a `distance_squared_to`, a `direction_to` or a vector's `length` under `src/` outside the two classes' files, unless the line's function is listed. Two tables, each entry a file, a function and a reason: `SEEN` (a body, the screen, a tile's vector, not a length of the world) and `STILL_TO_DO` (a file a later step converts, with its step). An entry that no longer holds a line fails too, so a step's pull request empties its own, and nothing but 1 and 1 ships before `STILL_TO_DO` is empty.
- **What the check cannot see**: a length along a lane written as a difference of two coordinates, and a product of a speed and a time. Those are held by the suites of section 6, which run each case on several pairs of shares, so a line that multiplies by a number of its own, or asks the wrong one of the two, fails on a pair where they differ.

## 6. "Nothing behaves differently": what a test holds

Three statements, each one a suite can fail.

**1. At 1 and 1 the game is today's.** After every step, with both settings at 1, the place, heading and speed of every mover and every meter are the same on every tick as on main, in the traced crowds and days the crowd's and the events' steps are already held by (`tools/decisions.sh cozy-owl` has the form: two cities, 1800 ticks). This is what "each step leaves the game whole" rests on.

**2. With the two shares equal, a scene turned a quarter plays the same.** Take a scene on open ground (a rig's map with no streets, the even grid) whose movers are points. Lay it out once, and once more with every way from her starting place, every heading and every press turned a quarter before the shortening: a way `w` as seen becomes `seen(quarter(of_seen(w)))`. **Step both by the same ticks. At every tick each mover's way from that place in the second scene is the first scene's, turned the same quarter (within 0.01 px); every meter reads the same (the bar and the sleep meter, within 0.001); every change of state falls on the same tick (noticed, charged, caught, shaken off, a horn sounded, a mark raised); and every figure has covered the same ground, so it shows the same picture of its cycle.** Held at 0.643 and 0.643 and at 0.8 and 0.8.

**3. With the two shares apart, each reader follows its own.** A mover covers the same px a second by `travel()` in every direction whatever the share of distances is, and a reach ends at the same `reach()` length whatever the share of speeds is. Held at 0.643 and 1, at 1 and 0.643, and at 0.7 and 0.9, so a line that asks the wrong share, or multiplies by a number of its own, fails. And the contracts say what the pair costs: `GroundRule.slowest_way_out()` times the walk out.

They are held module by module (**writing-tests**: a suite tests the one module it is named for), each on a map handed the rule of its case (`tests/ground_rules.gd`, *new*, the pairs above):

| Suite | Holds |
|---|---|
| `tests/test_unshortened_ground.gd`, `tests/test_ground_rule.gd` (both *new*) | `seen()` and `of_seen()` undo each other; `distance()` of a way and of its quarter turn are equal; `pace()` is 1 across and the share up, and `step()` covers what it was handed; a share of 1 answers plain px; `slowest_way_out()` |
| `tests/test_run_config.gd` and the flags' help check (`tools/test_cli_help.sh`) | `--up-the-screen` and `--block-deep` are refused outside their ranges before anything is built |
| `tests/test_stroller.gd`, `test_stroller_gait.gd`, `test_touch.gd` | two seconds east and two seconds south cover the same ground and show the same picture of the walk; a press at 45 degrees on the screen walks her at 45 degrees on the screen; the baby is charged for a run alike both ways |
| `tests/test_navigator_*.gd`, `test_event_route_walk.gd`, `test_event_departure.gd` | a walk down a list of points takes the same seconds along its turned copy |
| `tests/test_events_pursuit.gd` | **the day-3 dog's three answers** (0.35 s walking into it, 0.60 s standing, 2.05 s walking away, the player's approved timing) **with the dog above her as with the dog beside her**, where the shares are equal; a waiting charger's warning clock and a shake-off the same |
| `tests/test_events_costs.gd`, `test_shapes.gd`, `test_excitement_source.gd` | with the shares equal, a pass up a row costs what the pass across costs, for every row with a point's field, so the cost table has no second column; a band's field is measured from where its body is seen |
| `tests/test_events_catalogue.gd` | every row is fair at the shipped rule; at a pair with the distances over the speeds a row is refused exactly where its warning is under its walk out times `slowest_way_out()`, and none is refused for the pair where the shares are equal |
| `tests/test_tuning_fairness.gd` and the three table suites (`tests/way_table_rig.gd`), `test_traffic_signals.gd`, `test_turns.gd` | the horn she gets is at least `Tuning.required_horn_time()` of the road as she walks it, with the car coming along a street up and along a street across, at every share of speeds; the amber clears the box as it is driven; where the share of speeds is the pictures', a car's speed is continuous through a turn's landing |
| `tests/crowd_rig.gd` | a queue's gaps and the headway hold on a lane up as on a lane across |

**What cannot satisfy the second statement, and is told as such:**

- **The streets.** At the rule at full a street running across is 240 px on the screen and 373 as walked; one running up is 288. A road is 149 against 128, a sidewalk 112 against 80, the two lanes of a sidewalk 56 against 40 apart, and a block 320 wide by 498 deep (647 at 416 deep). So crossing a street across takes 1.62 s and a street up 1.39 s, and a block and its street 9.47 s against 6.61 (N2). The city turned a quarter is another city. Section 8 has what follows.
- **Bodies.** Her 14 px are a circle on the screen. The 28 px she needs to pass are the same on both kinds of street.
- **Tiles.** A tile is 32 px on the screen both ways inside a block, so what counts tiles (a beat, a route, a search) counts more seconds going up.
- **The screen.** At the rule at full it shows 640 by 560 px as walked, so what is in her view, and when a badge comes down, differ a little by direction, less than today (640 by 360).
- **Pictures of people rendered from 25 degrees** (section 7).

## 7. The shares, the diagonal and the figures

**Each setting runs from 0.643 to 1.** 1 is today's game. 0.643 is the sine of the street's 40 degrees, the pictures' share: the cars' footprints (88.5 long as seen heading across, 56.9 heading up) and their turns are shown through it today. **Where the share of speeds is the pictures' share, a wheel and a foot of a picture rendered from 40 degrees stay put at one rate in every direction; at any other value they slide going up or down**, by the difference: at 0.8 a walker's foot is dragged a quarter of a stride (0.8 over 0.643, arithmetic). That is the one place a setting meets the art, and the player sees it by trying. Under 0.643 a thing would be slower on the screen than its own picture allows, so the range ends there.

`Stroller.OBLIQUE_Y` (0.7, where the look-ahead rests) and `EventFlock.GROUND_SQUASH` (0.55, a flock's wheel in the air) are places of a picture and keep their numbers: at 1 and 1 the game has to be today's.

**A diagonal** (N1, at 0.643).
- **A press is a heading on the screen, and she walks along it** (`docs/MECHANICS.md`, "Movement": a press is a heading; tap aims from where she stands; the ring's knob shows the heading she walks). A tap at 45 degrees walks her toward the tap, at 70.4 px a second as seen, between 92 and 59.2. Her speed as seen traces an ellipse; what she covers is 92 every way, so there is still one walk and one run (PLAYTEST-27).
- **The other reading**, the pressed vector with its up-down part shrunk (the player's words taken to the letter), walks a 45 degree press at 32.7 degrees on the screen: she would not go where a tap points. Not taken.
- **Which picture she is drawn in** is asked by her heading through `drawn()` (`EightDirection`'s caller, *changed*): the diagonal picture is a model turned 45 degrees, seen at 32.7 degrees on the screen, and the picture nearest her heading before the pictures' shortening is taken. That holds at every setting, since it is about the pictures; it changes which picture shows near a border between two (the diagonal view for headings between 14.9 and 57.2 degrees on the screen, 22.5 and 67.5 today), so it is a step of its own (V9) and not part of "today's game at 1 and 1".
- **A foot stays put exactly only on the headings that have a picture.** Walking 45 degrees on the screen in the diagonal picture, the foot slides sideways by 0.21 of a stride (the sine of the 12.3 degrees between the two headings, arithmetic). leafy-stork decides whether the diagonal pictures are rendered turned 57.3 degrees instead; the rule allows either.

**The figures: one mechanism whichever way the player answers about her pictures.**

- **Every figure is handed what its mover covered**, `travel()`: her (`Stroller` hands `PushingFigure.cover()` the length of her velocity), the crowd's walkers (`WalkerLook`), the cars' wheels (`CarLook`, `RollingWheels`), the stroller's wheels, every event figure (`Figure.walk_on()`). A cycle is `CYCLE` px covered in every direction: 54 for a walker (`WalkerFigure.CYCLE`), 92 over 1.7 for her (`PushingFigure.WALK_CYCLE`). So the step rate is one number in every direction at every setting, and at 1 and 1 it is today's.
- **The crowd's pedestrians are rendered from 40 degrees**, so at a share of speeds of 0.643 their feet stay put (less what eight pictures a cycle drag, which is leafy-stork's).
- **A model rendered from 25 degrees** (the parents, the policeman, the guard, the robber) shows a stride up the screen at 0.423 of its length. At a share of speeds of 0.643 that is 0.66 of what she covers, so a third of each stride up or down slides (arithmetic). The three answers of pull request #2504 as this rule reads them:
  - **M** (her pictures from 40 degrees): nothing more. One cycle length for every view.
  - **K** (today's pictures, quicker steps up and down) and **N** (a longer stride from behind): the cycle becomes a table by view, what one cycle covers in that view (*new*, in `PushingFigure` and each modelled figure). The figure is still handed what its mover covered, and the table is leafy-stork's to fill.
- **The rate she steps at** (1.7 cycles a second by the player's pick, 1.96 where her model's foot stays put going east) is leafy-stork's question.

## 8. What gets longer, and what follows the settings

**The walks** (probe W, 24 cities of the new streets; N2 for a block and its street). The first column is the flip's tree.

| | Speeds 1, blocks 320 deep | 1, 368 | 1, 416 | 0.8, 320 | 0.8, 416 | 0.643, 320 | 0.643, 368 | 0.643, 416 |
|---|---|---|---|---|---|---|---|---|
| A block and its street, going up | 6.09 s | 6.61 | 7.13 | 7.61 | 8.91 | 9.47 | 10.28 | 11.09 |
| The same going across | 6.61 s | 6.61 | 6.61 | 6.61 | 6.61 | 6.61 | 6.61 | 6.61 |
| The mean of the two against today's 4.87 s | 1.30 | 1.36 | 1.41 | 1.46 | 1.59 | 1.65 | 1.73 | 1.82 |
| Her door to the nearest calm area, median | 21.4 s | 21.9 | 22.0 | 22.6 | 24.3 | 26.2 | 26.9 | 27.1 |
| Her door to every calm area, median | 32.2 s | 33.7 | 35.0 | 36.5 | 39.8 | 41.6 | 44.0 | 45.7 |
| Cities whose nearest calm area is another one | | 5 of 24 | 6 | 6 | 7 | 7 | 8 | 8 |

- The 368 and 416 columns count the rows inside a block 1.15 and 1.3 as deep in the same cities: an estimate, since a city of deeper blocks is laid out anew.
- **A deeper block costs her little where she can go sideways**: the nearest calm area is 0.6 s further at 416 with speeds at 1, and 0.9 s at 0.643, since the quickest walk to it then runs up or down for a median of 0.16 of its px (0.72 on the flip's tree). The walks she cannot choose, to every calm area, grow by 9% and 10%.
- **The share of speeds costs more than the depth**: 4.8 s of the 21.4 at 320.

**A block's depth, 320 to 416 px, is the lattice's setting, not this rule's.** The rule reads no depth: every number below asks the lattice. `StreetSection` is already built with its own count of block tiles (`_init(runs_up, block, ...)`), so the lattice hands the streets running across a depth of 10 to 13 tiles (`--block-deep <tiles>`, *new*; shipped in `Tuning` beside `BLOCK_SIZE`). What has to follow is the city's: `StreetLattice.block()`, one number with 17 readers under `src/`, becomes a question of a direction; the generator's lots, least rows and her home are cut for a block that is not square; the save names the lattice. That is step B1 of section 9, the bigger block the reading of inbox #2506 already plans, and its own brief decides the houses.

**What follows the settings by formula, so that any choice plays.**

| Number | Today | Asks | At the rule at full, 320 and 416 deep |
|---|---|---|---|
| The horn (`Tuning.car_horn_time()`) | the road's px | the road as she walks it (`travel()`) | 3.4 s on a street across, 2.9 s on a street up |
| The amber (`Tuning.signal_amber_seconds()`) | the box's px | the box as driven | 3.4 s |
| The lights' cycle (`Tuning.signal_cycle_seconds()`, `SIGNAL_PROGRESSION_BLOCKS` 3) | the period's px, a wave of three | the period as driven, and **the wave that brings the cycle nearest the one the lights have on the flip's tree** (21.3 s; *new*, between 1 and 3 blocks) | a wave of 2: 22.1 s, her wait 17.1 s; at 416: 25.9 s and 20.9 s. At three it would be 28.2 and 33.9 s (N4) |
| The day's clock (`Tuning.day_length()`, 210 s and the curfew's 180) | a constant | the constant times the mean walk of a period, across and up, over the same on the lattice and rule it was measured at (*new*) | 1.27 of the flip's: 267 s; at 416: 1.39, 292 s |
| The sleep meter's rate on a street (`SLEEPINESS_GAIN_WALKING`) | a constant | the clock's factor, inverted, as sandy-penguin's plan signs it for T1 | 0.33 a second |
| The calm multiplier (`SLEEPINESS_CALM_ZONE_MULTIPLIER` 16) | a constant | nothing: it multiplies the street's rate, which follows the clock | a calm zone of two by two blocks is crossed in 17.8 s (13.9 on the flip's tree) and fills in 18.9 s, 1.06 laps where the signed plan has 1.07; at 416 deep 21.0 s and 20.7 s (arithmetic) |

- **Each is a start value** (**balance**: a number is measured, never derived). The formula keeps a trial playable and keeps 1 and 1 on the flip's lattice exactly today's; **T1 measures the clock, the sleep rate and the calm on the values the player picks**, and what it sets is the formulas' reference. Its bound, the mean period against today's 4.87 s, is 1.65 at the rule at full (347 s for today's 210) and 1.82 at 416 deep (382 s), where curly-marmot's plan has 1.30 and 273 s.
- **Crossing a road.** At the rule at full a road is crossed where its cars come at their full speed as seen (a street across) in 1.62 s where it takes 1.04, and on the main road in 1.39 s as today against cars seen at 0.643 of their speed. So an ordinary street gets harder to cross between cars and the main road easier (**balance**, "Crowd density": the safe gaps and the wait at the curb are measured for the pick).
- **The crowd** (T2). The people on each px of street stay. With distances at 0.643 a walker's field (22 and 30 px) is seen 0.643 as deep, and the two lanes of a sidewalk on a street across are 56 px apart by `reach()` against that 30, so the floor of a quiet street falls; by how much is not measured here.
- **The noise** (T3; section 10).

## 9. The steps

**One mechanism a pull request, one fresh builder each. Every step works at every pair of shares from 0.643 to 1, ships 1 and 1, and at 1 and 1 changes nothing** (section 6, the first statement). What a step adds is what `--up-the-screen` then moves; each description says what a trial does not follow yet. A brief reads its file list again from `origin/main`.

| | Mechanism | Files | Its suites hold | The player can try |
|---|---|---|---|---|
| **V1** | **The two shares are settings, held in one object and handed on, and she walks by the share of speeds.** `UnshortenedGround` as an object, `GroundRule`, the flag and the page's query, `RunConfig.ground_rule()`, the lattice built with it, `WorldMap.ground_rule()`, the save naming it; the car's turn asks the lattice's `drawn()`; the check with every unconverted file in `STILL_TO_DO`. Her velocity eased as she covers ground along the pressed heading; her speed's three answers; a led walk; what her figure and wheels are handed | `src/unshortened_ground.gd`, `src/ground_rule.gd`, `src/dev/dev_flags.gd`, `tools/lib_dev_flags.sh`, `src/run_config.gd`, `src/autoload/tuning.gd` (the three shipped shares), `src/autoload/game_save.gd`, `src/city/street_lattice.gd`, `src/world/world_map.gd`, `src/city/city_map.gd`, `src/interior/interior_map.gd`, `src/main.gd`, `src/simulation_builder.gd`, `src/crowd/car_turn.gd`; `src/player/stroller.gd`, `pushing_figure.gd`, `src/day/door_step_out.gd`, `opening_shot.gd`, `escape_walk_in.gd`, `src/dev/walk_plan.gd`, `route_rig.gd`; `tools/check_ground_lengths.py`, `tools/lint.sh`; the new suites and `tests/ground_rules.gd` | section 6's rows for the object, the flags and her | **her walk**: `tools/run.sh --day 1 --invincible --up-the-screen 0.643 1`, and any value between. The crowd and everything else still go at 1 |
| **V2** | **A lane mover covers its lane by the share of speeds.** The step along and across; every length along a lane the strategies read (the gap, the holds, the sights, the brake's room, the run-up); the walkers' and the cars' pictures handed what they covered; the pace along a turn | `src/crowd/lane_mover.gd`, `lane_strategy.gd`, `car_strategy.gd`, `walker_strategy.gd`, `crowd.gd`, `src/world/give_way.gd`, `car_look.gd`, `walker_look.gd`, `car_turn.gd` | `tests/crowd_rig.gd` and `test_car_strategy.gd` on a lane up as on a lane across; `test_turns.gd` | the streets: walkers and cars slower up the screen, feet and wheels at 0.643. The horn and the lights are still timed for 1 |
| **V3** | **The traffic's contract reads what is walked and driven.** The horn asked for the road as she walks it (`StreetSection.road_walked_px()`, *new*, and the map's); the watch; the way to her as the wheels roll; the cycle, its wave and the amber from the period and the box as driven; the event cars' horn and stand | `src/city/street_section.gd`, `street_lattice.gd`, `src/world/world_map.gd`, `src/crowd/crowd.gd` (the horn), `car_strike.gd`, `car_strategy.gd`, `src/city/traffic_signals.gd`, `src/events/simulation/behaviours/event_car_driving.gd`, `src/events/simulation/way_on.gd`, `src/autoload/tuning.gd` (the wave's formula) | the fairness suite and its three tables with a car along a street up and along one across, at three shares of speeds; `test_traffic_signals.gd`; `test_car_driving.gd` | roads that are fair to cross at any share of speeds |
| **V4** | **Whatever walks a way covers it by the share of speeds.** `Navigator.walk()` and a step along a heading (`Navigator.cover()`, *new*: the seen move of so much covered, less what a solid takes); a pursuer's, a grabber's and a leaver's step; the length of a route, a trail and a walked line; every figure's `walk_on()` | `src/world/navigator.gd`, `chase_way.gd`; `src/events/simulation/behaviours/event_route_walk.gd`, `event_departure.gd`, `event_officer.gd`, `event_trail.gd`, `event_pursuit.gd` and `event_grab.gd` (the step), `roadblock_far_guard.gd`; `src/events/simulation/event_instance.gd` (the figure's step); `src/resistance/park_cordon.gd`; `src/player/hints/her_way.gd`, `route_line.gd` | a walk and its turned copy take the same seconds and show the same pictures | **the speeds, whole**: everything that moves follows the first number |
| **V5** | **A field is measured by the share of distances.** `GroundShape`'s two distances and its outline; a moving field's stretch from the speed it covers ground at; the crowd's and the events' sources and their culls; a row's loud reach against the far lane and the way across, each asked of the lattice by `reach()` (56 and 40 px; 233 and 188 at 0.643), while a body's reach is held against them as seen (R) | `src/ground_shape.gd`, `src/field.gd`, `src/world/excitement_source.gd`, `src/crowd/crowd_excitement.gd`, `crowd_sources.gd`, `src/events/simulation/event_excitement.gd`, `event_instance.gd`, `src/events/data/event_def.gd`, `src/player/hints/far_sidewalk.gd`, `seen_things.gd`, `src/dev/debug_layers.gd` | with the shares equal a pass up costs what a pass across costs; `test_shapes.gd`; `test_danger.gd` | **the noise**: `--up-the-screen 0.643 0.643` beside `0.643 1`, with `--layers` drawing each field's outline |
| **V6** | **A chase's ranges are measured by the share of distances.** Every range of a pursuer, a charger, a guard and a grab; the stand-off and the lunge; the mark over her head; a place that sets a thing off; a hold | `src/events/simulation/behaviours/event_pursuit.gd`, `event_grab.gd`, `event_investigation.gd`, `event_notice_run.gd`, `event_unreachable.gd`; `event_instance.gd`, `event_excitement.gd` (the catch's closing), `warning_board.gd`, `set_off_watch.gd`, `checkpoint_controller.gd`; `src/resistance/resistance_director.gd`; `src/crowd/walker_strategy.gd` (the yield) | the day-3 dog's three answers from above as from beside; `tests/test_pursuer_on_foot.gd`, `test_checkpoints.gd` | chases and warnings |
| **V7** | **The contracts price the slowest way out, and what starts off screen counts the screen's edge as it is walked.** `slowest_way_out()` in the telegraph's and the pursuit's sums; `Offscreen`'s lead and the warning's time; the lead ahead of her; the explosion's set-off; the hint to turn round, the neighbor's band, the cordon's walk to the gap; the distances the log prints | `src/autoload/tuning.gd` (the two contracts), `src/offscreen.gd`, `src/events/data/event_def.gd`, `event_catalogue.gd` (the explosion's two lengths), `parts/pursuit_spec.gd`, `src/events/simulation/event_spawner.gd`, `pending_warning.gd`, `event_director.gd`, `events_ahead.gd`, `src/world/spawn_siting.gd`, `src/player/hints/turn_back_watcher.gd`, `src/resistance/park_cordon.gd`, `src/telemetry/telemetry_observer.gd` | `tests/test_events_catalogue.gd` (section 6); `tests/test_no_pop_in.gd` at every pair | a trial's log says which rows a pair makes unfair |
| **V8** | **The dawn reads a reach by the share of distances, and the day's clock and the calm follow the walk.** The room a row's field, notice or lethal reach needs from a route, a door, a mast, a calm area and another row; the clock's and the sleep rate's formulas of section 8 | `src/events/model/event_plan.gd`, `mast_sites.gd`, `day_reach.gd`, `event_scheduler.gd`, `walk_events.gd`, `roadblock_phase.gd`, `location_fit.gd`, `way_confirmation.gd`, `street_invalidation.gd`, the rules under `street_rules/` and `dawn_phases/`, `src/routes/seal_planner.gd`; `src/autoload/tuning.gd`, `src/player/baby.gd`, `tests/test_meters.gd` | each rule on a mocked city, a field up a street as one across it; a whole day of street alone reaches the share of the meter it reaches today, at every pair | **whole days at any pair**: a day long enough for its walks. `STILL_TO_DO` is empty |
| **V9** | **A figure is drawn in the picture nearest its heading before the pictures' shortening.** The one step that changes the game at 1 and 1: which of eight pictures shows near a border between two | the callers of `EightDirection` (`src/visuals/eight_direction.gd`): `src/player/stroller.gd`, `src/events/simulation/views/figure_look.gd`, `src/crowd/walker_look.gd`, `car_look.gd` | `tests/test_stroller.gd`, `test_walker_views.gd`, `test_car_views.gd`: the view by heading | pictures that face the way they go |
| **B1** | **A block has a depth of its own, 10 to 13 tiles, given at start** (section 8). The city's step, with its own brief for the houses | `src/dev/dev_flags.gd`, `src/run_config.gd`, `src/autoload/tuning.gd`, `src/city/street_lattice.gd` and the 17 readers of `block()`, `src/city/city_generator.gd`, `src/autoload/game_save.gd` | the generator's seeds at 10, 12 and 13 deep; the three closure suites | `--block-deep 13` with any pair of shares |
| **P** | **The player's pick ships.** The two shipped shares and the depth in `Tuning`; the measurements below; `docs/COSTS.md` regenerated; the docs and skills of section 11 | `src/autoload/tuning.gd`, the docs | everything above on the shipped values | the game as picked, with no flag |

**What P measures, on main and on the branch**: the traffic (mean speed, stopped share, the gaps to cross a street across and the main road, her wait); the pull-off walks (`tests/probes/golden_pelican_pull_off_walks.gd`: horns, strikes, each strike's horn); the crowd's tick (`tests/probes/m159_crowd_tick_cost.gd`); what a day places by the four counts of **balance** (`tests/probes/placement_cells.gd`, `placement_rows.gd`); the escape's two walks against their clocks; the cost table's diff, which is empty for a pass where the shares are equal.

**Where the steps sit among H, T2, I, J, K, T4, T1, T3.**
- **V1 waits for the flip of the streets (G) only**, and touches no file of H to K but `tuning.gd`, by three constants. It runs beside the vehicles' line, as the kit's line does (sandy-penguin's plan, 5), so the first build to try is one pull request after the flip.
- **V2 and V3 after H**, which rewrites the car's gap, stop line and strike from the footprint in the same files; the event cars' part of **V3 after J**. **V4 and V6 after J**, which meets the man a vehicle lets out. **V5 and V8 after I**, which moves a parked vehicle's body and the dawn's reading of it. **V7 after T4**, which writes the same hints. Where H to K are waiting for a model, a V step moves up and the later one merges main.
- **B1** is the city's and waits only for G; before or after any V step.
- **P waits for the player**, after V1 to V8, B1 and K. It writes `tuning.gd`, so it takes its turn in the vehicles' line: G, H, I, J, K, T4, **P**, T2, T1, T3.
- **T2 moves behind P** (it stands after H as signed): it sets the crowd's people by the floor, which the share of distances changes. The cost is sidewalks about 1.3 times as full as today's until then. The alternative is T2 as signed and measured again after P.
- **T1 and T3 after P**: they measure the day and the noise on the values that ship. If the player picks 1 and 1 and 320, P is empty and they are as signed. **No release is cut from G until T3**, as signed.
- **leafy-stork** (the walks) waits for the share of speeds in P and for the player's answer on pull request #2504.

**Weighed for the order.**
- **Every reader first and one switch at the end** (this plan before the corrections): nothing to try until the tenth pull request. Not taken.
- **The contracts before anything can be tried**: fair at every moment, and the first build to try comes four pull requests later. Not taken: a trial is run with `--invincible` or its log read, and V3 brings the roads' fairness third.

## 10. Where it meets azure-elk, and what chases her

**The shape of a noise is the share of distances.** At 1 it is the signed plan's circle on the screen; at 0.643 a circle on the ground, seen 1 wide by 0.643 deep: the man who shouts is heard 262 px to either side and 168 px above and below (arithmetic on azure-elk's plan, 1, at its scale of 1.25). The radii of a row's noise are multiplied by `Tuning.NOISE_REACH_SCALE` as signed, at either.

- **What equal shares give**: a pass costs the same both ways, so one cost table, one role a row, and the telegraph contract as written (section 2). The player's words allow a shape that differs by direction ("or only in a certain direction and less so in another direction", inbox #2389 in jolly-otter).
- **The player's bound holds at every setting**: from the middle of her sidewalk the middle of the far one is 168 px seen on a street across and 208 on a street up; by `reach()` at 0.643 they are 261 and 208. Counted as azure-elk's plan counts, against today's 128: 209 and 166 at a scale of 1.25. So at the rule at full crossing a street across gets her furthest out of a noise, where the signed plan has "as far as today".
- **Along a street up a noise then fills less of a block**: at 0.643 a period counts 697 against today's 448 (486 along a street across), and 816 at 416 deep. If the player wants a noise to fill a block up the screen as it does across, the scale is the lever, and the far sidewalk of a street up bounds it at 1.62 (208 over 128); the plan picks no number.
- **The two tight bounds get room at 0.643**: the food cart's loud reach (35.4 px) is held against the nearer pair of sidewalk lanes, 40 px on a street up (56 by `reach()` on a street across; 36 as signed); the way across is 188 (233; 150 as signed).
- **T3 lands after P**, and measures the peaks on what ships.

**What chases her, and the last day's explosion, keep their reach**, as azure-elk's plan has it, and that reach is asked through `reach()` like every other. With the shares equal a chase plays in every direction exactly as it plays sideways today. The explosion's field (520 px, `EventCatalogue.FINALE_EXPLOSION_HEARD_WITHIN`) is seen 520 by 334 at 0.643; the screen is 640 by 360.

## 11. What it overturns

**Signed lines.** At 1 and 1 on blocks of 320 none moves. Each is rewritten by the orchestrating session for the values that ship (P), as curly-marmot's section 7 was; the right column is the rule at full.

| Where | Line | Becomes, at 0.643 and 0.643 |
|---|---|---|
| curly-marmot, 4 | "A px costs the same up the screen as across it. Her speed (92 px a second), the crowd's speeds, every reach and every clock are in px and read no tile. The camera shortens ground running up the screen; that is so today." | What a px up the screen costs is two settings, one for speeds and one for distances; at 0.643 a px up is 1.56 px walked |
| curly-marmot, 4 | "Going a block up the screen is 8% shorter than a block across" | 9.47 s against 6.61 s; 11.09 s at 416 deep |
| curly-marmot, 4 | "Searches go on counting tiles"; calm areas ranked by tiles or px differ in 2 of 801 pairs | they do for what can be reached; by seconds the nearest calm area is another in 7 of 24 cities |
| curly-marmot, 1 (the table) and 4 | "A block: 10 tiles, 320 px"; a period up 6.09 s; the mean period 1.30; across the road 1.04 and 1.39 s; her door to calm 21.4 s; the numbers that follow the period (16; 5.1; 154, 115, 32, 54; 21.3 s) | 10 wide and 10 to 13 deep; 9.47 s; 1.65; 1.62 and 1.39 s; 26.2 s; each measured again by T1, T2 and T3; the cycle 22.1 s at a wave of two |
| curly-marmot, 6, and golden-pelican, 1, 3.3 and 3.6 | the horn 2.2 s on a road of 96 (least fair 2.09); the watch 563 and 581 px; the amber 2.4 s from a box of 240 px; her wait about 14 s; a wave of three blocks | 3.4 s (3.25): the road is 149 px as she walks it; 655 px as driven and H's half car; 3.4 s from 373 px; 17.1 s; the wave by formula |
| curly-marmot, 6 and 10, and sandy-penguin, 4.2 | the day's bound 1.30, 273 s, "expect 250 to 273 s"; the clock and the sleep rate as constants | 1.65, 347 s; they follow the walk by formula from the reference T1 measures |
| curly-marmot, 9 | "Shrinking the block to keep the map's size: the block of 10 is the player's" | the block's depth grows, 10 to 13 tiles, a setting (inbox #2506) |
| golden-pelican, 3.5 (the table) | the least gap 70.9 and the stop line 36.5 heading up | 65.9 and 33.6 as seen: the nose of 14 and the 8 are driven |
| sandy-penguin, 4.1 and 4.3 | the factors; "Walking 92 and running 168 px/s", a car's speeds and sights, a pursuit's speeds and `AHEAD_LEAD_DISTANCE` as px | px as covered (`travel()`), a reach as `reach()`; `OUT_OF_SIGHT`, the crowd's box and the stream stay px of the screen |
| sandy-penguin, 5, and curly-marmot, 8 | the order H, T2, I, J, K, T4, T1, T3 | H, I, J, K, T4, P, T2, T1, T3 |
| azure-elk, 1, 5 and 8 | "A noise is priced by plain px"; "heard 262 px in every direction"; "A noise is round"; crossing a street across "as far out of a noise as today" | section 10 |
| snowy-ferret's README | "the share: about 0.64"; "Blocks 256 px deep, the pick"; T1 and T3 "wait for the rule's build" | two settings from 0.643 to 1; a depth of 320 to 416; they wait for the pick (P) |

**Records**: none is rewritten (a record is history). The step that changes a thing a record describes cites it: golden-magpie and its leafy-llama (her pictures step by what she covered), teal-osprey (a walker's one cycle for every 54 px, whichever way), freckled-swan (the horn counts the way a car covers), cozy-owl (the lengths tuned against lanes keep their px), bouncy-tapir (the horn and the amber as formulas of the street's px: of the street as walked and driven).

**The player's words it rests on or meets**: "take the expected speeds and shrink their vertical axis. Can be a general transformation so nothing behaves differently" (inbox #2502 in spry-lynx); the two corrections above (inbox #2514, inbox #2506, each cited by its playtest's name once it is filed); "there should only ever be one speed (plus a second via running)" (PLAYTEST-27), which holds for what she covers; "1.7 (b) looks good" (inbox #2214 in woolly-lemur), which leafy-stork meets; the day-3 dog's timing (PLAYTEST-145), held in every direction where the shares are equal.

**Doc sentences and skills, each in the pull request that makes it untrue**: `docs/MECHANICS.md`, "Movement" (the table of speeds, and the two settings), "A car is lethal", "The traffic fairness contract", "How a car turns", "Traffic queues", "Excitement falloff", "Running that matters", "Telegraphing", "Calm zones", "Day timer"; `docs/EVENTS.md`, "The emission model" and "Everything arrives from off screen"; `docs/CITY.md`; `docs/ARCHITECTURE.md` (where the two classes live); `docs/COSTS.md` (regenerated at P); the skills **crowd-traffic** ("The horn is as long as the road she stands on is wide"; `references/turns.md`), **events** ("stated over distance and checked by walking"), **balance** (`references/route-costs.md`, a pass at the walking speed), **city** (a rule line for the new check) and **using-tools** and **verify** (the two flags, and a question about a size put as a run to play).

## 12. Risks, each with its number

| Risk | Number | What answers it |
|---|---|---|
| A reader is left on the screen's px, or asks the wrong share, and nobody sees it at 1 and 1 | 535 lines; about 330 ask the object | the check's `STILL_TO_DO`; the suites on pairs where the shares differ; the player's own trials from V1 on |
| A step changes today's game | every step ships 1 and 1 | section 6's first statement: the traced crowds and days the same as main's, tick for tick |
| A trial is unfair where a later step has not come | after V1 she is slow and the horn is not yet longer: 1.62 s to cross against a horn of 2.2 s (N3) | each step's description says what a trial does not follow; V3 is third; a trial runs with `--invincible` |
| A pair of unequal shares is unfair by itself | 35 of 47 rows at 0.643 and 1; 32 at 0.8 and 1; 24 at 0.9 and 1; none where the distances are not over the speeds (N5) | V7 reports it in the log; the catalogue's suite refuses it as a shipped value |
| The wait at the main road | 28.2 s at a wave of three, 17.1 s at two; 33.9 and 20.9 at 416 deep (N4) | the wave by formula; P measures |
| A horn she hears from a car she cannot see, on a street across | 3.4 s from up to 655 px; the screen's half is 320 (N3) | it is what crossing 149 px walked at 92 asks; P counts the horns of the pull-off walks beside main's |
| An ordinary street is harder to cross between cars | 1.62 s against 1.04 (N3) | P measures the gaps |
| The day gets long | the clock by formula 267 s at the rule at full, 292 at 416 deep; T1's bound 347 and 382 s (N2, W) | T1, on the pick |
| The hints point at a calm area that is not the quickest | 7 of 24 cities at 0.643; 6 of 24 at 416 deep with speeds at 1 (W) | told; a walk ranked by seconds is a step of its own, if the player wants it |
| The object costs time in the crowd's tick | 174 ns a call against 22 (N7) | a lane holds its paces as numbers; V2 measures the tick beside main's |
| A foot slides | a third of a stride up or down for a model seen from 25 degrees at 0.643; a quarter for the crowd's at 0.8 | leafy-stork, on the player's answer; the player's trials |
| A row's role moves with a bound | the far lane is 36 px as seen and 40 by `reach()` at 0.643; scaffolding and construction have a line reach of 36.0, and no other row lies between the two (R) | V5 holds a body's reach against the lanes as seen and a loud reach by `reach()`, lists every row's two reaches and changes no role at the shipped rule |
| A developer's walk by the clock (`--walk`, `WalkPlan`) ends elsewhere at another share | none of the 26 scene recipes walks her by seconds (a search for `"seconds"` under `scene-recipes/` finds none) | V1 keeps `tests/test_walk_plan.gd` on several rules |
| A save of one setting is loaded at another | a walker's place along its route is saved as the px it has covered (`EventSave`) | the save names the rule and the lattice and is dropped where they differ (V1, B1) |

**Not measured**: the crowd's floor with fields by `reach()` (T2); what a day places with the dawn's reaches by `reach()` (P); the escape's two walks against their clocks (P); the traffic's capacity with cars at 0.643 of their speed as seen on the main road (P); a city generated on blocks that are not square (B1). The 368 and 416 columns are estimates on cities of 320.

## 13. For the player

**Nothing here needs an answer from a picture.** Each question below is a run to play, from the step named, and the answer is the pair of numbers and the depth you keep.

**1. How fast up and down the screen?** From V1 (her), V2 (the crowd and the cars) and V4 (everything).
- `tools/run.sh --day 1 --invincible --up-the-screen 0.643 1`, and 0.8 or 0.9 in the first place.
- **What each costs:** at 0.643 feet and wheels of pictures seen from 40 degrees stay put; a block and its street take 9.5 s going up against 6.6 s across, and her door to the nearest calm area 26.2 s against 21.4. At 0.8 the walks are 22.6 s and a foot is dragged a quarter of a stride. At 1 nothing changes and the feet slide as today.
- **Pick: 0.643**, since only it holds the standing foot (inbox #2499 in plush-beaver).

**2. How far up and down the screen does a noise, a warning or a chase reach?** From V5 (the noise) and V6 (chases).
- `--up-the-screen 0.643 0.643` beside `--up-the-screen 0.643 1`, with `--layers` to see each field.
- **What each costs:** with the second number equal to the first, passing a thing costs the same whichever way she walks, and every warning is as long as it has to be. With it at 1 a noise is round on the screen, a pass up or down costs about one and a half times the pass across, and 35 of the 47 rows that owe her the time to walk away warn too briefly going up or down; shipping that needs those warnings made longer.
- **Pick: the same number as the speeds.**

**3. How deep is a block?** From B1.
- `--block-deep 13` (416 px), 12 or 11, with the pair above.
- **What each costs:** at the rule at full a block and its street going up take 9.5 s at 320 and 11.1 s at 416; her door to the nearest calm area 26.2 and 27.1 s; to a calm area she cannot choose, a tenth more. The houses a deeper block holds are the city's own question (inbox #2506), and its step shows them in the game.
- **Pick: none from here.** The rule holds at any of them.

**Told, each built unless you object** (at the rule at full):
- on a diagonal she walks where the press points, at 70 px a second on the screen, between 92 across and 59 up or down;
- a car's horn on a street running across comes 3.4 s ahead (2.2 as planned), since that road takes her 1.6 s to cross going up or down the screen;
- the main road's lights run a wave of two blocks, and she waits up to about 17 s there; at three it would be 28 s;
- an ordinary street is a little harder to cross between cars, the main road a little easier;
- things that come from above or below the screen arrive about as late as things from the side (2.2 s against 2.5 for a thing at a car's speed), where today they arrive in 1.4 s;
- a day gets longer, by formula while you try and by measurement for what ships: about 270 s for today's 210 at 320 deep, 290 at 416;
- the quickest calm area is more often one to the side;
- the crowd's fullness is set after your pick and not after the cars' sizes, so the sidewalks stay fuller than today's until then;
- a pair with the distances over the speeds plays, and its log names the things that warn too briefly;
- the walks of the mother, the father, the policeman, the guard and the robber keep sliding up and down the screen until your answer on pull request #2504: their pictures are seen from 25 degrees.
