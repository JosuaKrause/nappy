# One rule for speeds and distances: the Fable plan (snowy-ferret)

The Fable planner's own plan for the entry snowy-ferret, "Everything moves slower up and down the screen, so feet stay planted" (`docs/todo/2026-12-21-snowy-ferret/`), step 1 of the debate. Read against the tree with the new streets switched on, a checkout of the tree with the new streets on at 798427686. A design only: nothing is built.

**Where a number is from.** "Probe N" is `fable/snowy_ferret_numbers.gd` (its output `fable/snowy_ferret_numbers.out.txt`, lines N1 to N7): the game's own formulas (`Tuning`, `StreetLattice`, the catalogue) asked with lengths on the ground. "Probe W" is `fable/snowy_ferret_walks.gd` (output beside it): the quickest walk from her door to every calm area of 24 generated cities, in seconds. "Probe R" is `fable/snowy_ferret_roles.gd`: every row's loud reach against the two bounds it is held to. "Readers" is `fable/readers.sh`, whose list is `fable/readers.out.txt`. All four ran in a scratch checkout at 798427686. "Arithmetic" is worked out here from a setting named beside it. A name marked *new* is this plan's.

**Words.**
- **Seen** is as the screen shows it: the map's px, in which every place, tile, street width and picture is held today.
- **On the ground** is before the camera shortens it. The camera of the street looks 40 degrees down, so ground running up the screen is seen at **0.643** of its length (**the share**) and ground running across it whole.
- A **place** is a point of the map. A **way** is what lies between two places, or what a mover covers in a tick.
- A **street running up** runs north to south on the screen, a **street running across** east to west. **She** is the mother with the stroller.
- **The flip of the streets** is golden-pelican's step G. **The flip of the share** is this plan's step V10.
- **The signed plans** are golden-pelican's, sandy-penguin's, azure-elk's (each `docs/todo/2026-12-14-<name>/plan.md`) and curly-marmot's (`docs/todo/2026-12-19-curly-marmot/plan.md`).

## 1. In short

- **The rule.** A place stays where it is seen. **Every length that is held against a speed and a time is a length on the ground**: a step, a gap, a lead, a reach of noise, of notice, of a chase or of a horn. One object turns a way between two places into ground, and a step on the ground into a move between two places. Nothing else changes.
- **Why not the speeds alone.** With only the speeds shrunk, 35 of the 47 catalogue rows that owe her the time to walk out of their field warn too briefly when she walks out up or down the screen (probe N5), and a horn on a street running across leaves her 1.36 times the crossing where the contract asks twice (N3).
- **Where it lives.** `UnshortenedGround` (`src/unshortened_ground.gd`), which today is four static functions that a car's turn and the lattice's tightest turn ask, becomes an object built with the share, handed to every world through its map as the tile grid is. `Tuning`'s numbers keep their values: each is a length or a speed on the ground.
- **What stays seen**: tiles and street widths, bodies and the 28 px she needs, touch, the camera and what is out of sight, lane lines. Each is a thing of the picture or of the screen (section 3).
- **The share is 0.643**, the one the cars' footprints and turns already use, so a wheel and a foot of a picture rendered from 40 degrees stay put at one rate in every direction.
- **What she notices**: she, the crowd and the cars go 0.643 as fast up and down the screen. A noise reaches 0.643 as far up and down the screen and costs the same to pass either way. A chase, a horn and a warning take the same seconds in every direction. Walks get longer: her door to the nearest calm area 26.2 s where it is 21.4 (probe W).
- **Ten steps** (section 9). Nine route one kind of reader each through the object while the game's own ground is flat (share 1.0), so nothing changes in play and each is held on a ground of 0.643 in its suites. The tenth sets the share. T2, T1 and T3 of sandy-penguin's plan measure after it.

## 2. Three ways, and what each breaks

| Way | What it is | What it breaks |
|---|---|---|
| **A. The speeds alone** (the plainest) | every mover's step is shrunk up and down the screen; every reach stays a circle on the screen | **The telegraph contract**: she walks out of a round field at 59 px a second going up, so the time `Tuning.required_telegraph_time()` asks (the walk out of a field at her walking speed) is 1.56 times too short there: 35 of 47 rows fail it (N5: the barricade 0.90 s of 1.35, the curfew's announcement 2.00 of 2.79, the truck backing in 3.00 of 4.36). **The horn**: the road of a street running across takes 1.62 s to cross against a horn of 2.2 s, a margin of 1.36 where `Tuning.required_horn_time()` asks 2 (N3). **A pass**: she is in a noise 1.56 times as long going up or down, so `docs/COSTS.md` needs a second column, and a row can be friction one way and a wall the other (the wall line is a cost through its middle of 48, `EventScheduler.WALL_WORTH_OF_COST`). **A chase**: a pursuer coming down the screen at 0.643 of his speed toward her standing gives 1.56 times the approach; the day-3 dog's three answers, which the player approved in seconds, differ by direction. Every one of these can be patched (longer telegraphs, a horn by direction, two cost columns), and each patch is a table by direction, which the player's words rule out ("a general transformation so nothing behaves differently"). |
| **B. Positions on the ground** (a transform at the view) | the simulation holds every place on the ground; one node scales the world by (1, 0.643) and every picture is scaled back | Every reader of a place against a tile, a street or a picture: the lattice (a block's tile would be 32 by 49.8), the tile grid curly-marmot's steps just built, 26 scene recipes, saves, every `position` a look draws at, the engine's own collision (her body, a circle of 14 px on the screen, would be a circle on the ground: 14 by 9 px as seen, and every "is shut" strip with it). The distance readers it spares are about 535 lines (Readers); the place readers it turns over are several thousand. |
| **C. Places seen, ways on the ground** (chosen) | places, tiles and pictures as today; one object answers the length of a way on the ground and the seen move of a step on the ground; every length held against a speed asks it | The work: about 535 lines measure a length or advance a place (Readers), of which about 330 are sorted in section 5 as asking the ground. A reader left out is not seen in play going sideways, so a check holds the list (section 5). |

**C is A's speeds with the reaches following them, through the object B would have put at the view.** For anything going sideways the ground and the screen are the same px, so every number the player has tuned by eye keeps its meaning there.

## 3. The object, who is handed it, and what stays seen

**`UnshortenedGround` becomes an object built with its share** (data layer, where it is; arithmetic only, the same for every place; no map, no node).

| It answers | For whom |
|---|---|
| `of_seen(way)`, `seen(way)`: a way as seen put on the ground, and back (today's two, as methods) | her velocity, a field's way to her, a turn's arc |
| `length_of_seen(vertical, length)`, `seen_length(vertical, length)`: the same for a length along one axis (today's two) | everything in a lane: a gap, a sight, a step |
| `length(way)` *new*, `distance(from, to)` *new*: how long a seen way is on the ground | every reach |
| `pace(heading)` *new*: how far a mover heading that way on the screen is seen to go for each px of ground: 1 across, 0.643 up, 0.765 at 45 degrees | every free mover's step |
| `step(heading, on_the_ground)` *new*: that step as a seen move | the navigator, her, a flock |

- **Who makes it**: the composition root (`main.gd`), once, as it makes the street lattice. `StreetLattice` is built with it and answers it (it already asks the camera's share for the tightest turn, `tightest_turn()`).
- **Who hands it out**: the map. `WorldMap.unshortened()` (*new*) answers its lattice's, and a map with no lattice (a building's inside, a rig's open ground) the one it was handed, in one method of the base class, as `WorldMap.grid()` answers the tile grid. The navigator, the lane movers, her and every event figure hold a map already, so nothing new is threaded through them. A test hands a map another ground.
- **`Tuning` asks nothing of it.** A speed, a radius, a gap, a lead and a horn's seconds are numbers on the ground, and the contracts between them (`validate_event()`, `validate_pursuit()`, `required_horn_time()`, the amber's sum) are sums of ground lengths, speeds and seconds: they stand as written. What changes is the length a caller hands in where that length is read off the streets (a road's width, a period, a box).
- **A mover holds its speed on the ground and its heading as seen**, as today: the heading is the datum the pictures and the strike box read (`LaneMover.heading()`), and `velocity()`, which predictions add to a place, stays the seen velocity. How fast something goes (her run's excess, a field's stretch `Field.eccentricity()`, a figure's step) is asked as the length of that velocity on the ground.
- **A path in a tick asks no object**: a lane mover holds the two paces of its axis as numbers, set when its axis changes, since a call on a handed object costs 143 ns against 21 ns for plain arithmetic (N7) and the crowd steps hundreds of movers a tick.

**What stays seen, and why.**

| Stays in px of the screen | Why |
|---|---|
| Tiles, the lattice, a street's four widths, a block | the map as it is drawn; the player chose the widths by eye on the screen (inbox #2427 in speckled-marmot) |
| Bodies and contact: her 14 px, the stroller's 8, a walker's bump, an object "solid at half its silhouette", the 28 px she needs, the strips of `tests/test_sidewalk_is_shut.gd` | a body is what its picture covers, and a strip beside a van is a thing she sees. A vehicle's footprint is already a rectangle on the ground shown through this object (golden-pelican's plan, 3.5), and stays so |
| Touch: a press, the rings, the dead zone | a press is a heading on the screen (section 7) |
| The camera, the view (640 by 360), `Tuning.OUT_OF_SIGHT` (420), where a warned thing is created just out of sight, the crowd's box (800), the events' stream (900 and 260), the badges at the screen's edge | they are about what the screen shows. Where one of them is held against a speed, the screen's edge is put on the ground first (section 4, "what starts off screen") |
| A lane's line and width, and how far off its line something still counts (`CROWD_YIELD_LATERAL` 30 px, the hut's and the boom's tolerances) | places across a street, asked of `StreetSection` in px |
| Searches that count tiles (the walk field, the route cells, a way round) | they answer what can be reached. Which of two walks is the quicker is another question (section 8) |

**A ground length is never shorter than the seen length of the same way.** So a check that something is far enough in seen px (out of sight, outside the stream radius, outside a field when it streams in) still holds for the reach on the ground, and only a check that something is near enough has to ask the object.

## 4. Every thing on the item's list

"Today" is the tree at 798427686. "Then" is after the flip of the share.

| Thing | What it reads today | What it reads then | Does she notice |
|---|---|---|---|
| **Her walk and run**, pushing and carrying (`Stroller._physics_process()`: the pressed heading times 92 or 168 px a second, eased by `ACCELERATION` and `FRICTION`) | px of the screen | her velocity is eased on the ground toward the pressed heading at 92 or 168 and moved as seen: 59.2 and 108 px a second up or down, 70.4 and 128.5 at 45 degrees on the screen (N1). `current_speed()`, `is_idle()` and `run_excess_ratio()`, which the baby reads, answer on the ground, so a run costs what it costs in every direction | yes: it is the change |
| A walk the game leads (`Stroller.lead()`: her step out of the door, the opening shot, the escape's walk in) | px a second | on the ground | the door's step takes 1.56 times as long, as every walk up or down |
| The camera's look-ahead (`Stroller._lead()`, 46 px squashed by `OBLIQUE_Y` 0.7) | its own squash | the object's (0.643) | no: 2.6 px |
| **The crowd** (`LaneMover._propose_the_step()`: along its lane at its pace, across at `STEER_SPEED` 90) | px | both on the ground through the lane's two paces: walkers 30 to 48 px a second and cars 84 to 119 as seen on a street running up | yes |
| A walker making way (`CROWD_YIELD_DISTANCE` 96 px ahead of her, the sidestep) | px | 96 on the ground along her way; how near her line (30 px) stays seen | no |
| **A car's following, braking and sights** (`CAR_HEADWAY_TIME` 0.85 s, `CAR_GAP_MIN`, `CAR_BRAKE` 320, `CAR_ZEBRA_SIGHT` and `CAR_JUNCTION_SIGHT` 200 px, the stop line's setback) | px along the lane against px a second | every length along the lane on the ground: a queue's gap of a car and a nose is 102.5 on the ground with step H's footprint, seen 65.9 heading up (H signs 70.9: its nose of 14 is added in px of the screen) | a queue on a street up stands as close as its cars' pictures say |
| **A car's turn** (`CarTurn`) | already a circle on the ground, the car's pace seen through `seen_pace_at()` | the same object; the speed no longer steps where the arc lands on a street running up (`LaneMover.velocity()` says today that it does) | a car leaves a turn up the screen at the pace it took it |
| **The strike and the horn** (`CarStrike.covers()`, `CarStrategy._way_to()`, `Tuning.car_horn_time()` asked for `WorldMap.road_px_at()`) | the box and the way in px; the road's width in px | the box is the front half of the footprint on the ground (H); the way is what the wheels roll; **the horn is asked for the road's width as she walks it**: 128 on a street up, and 96 seen, 149 on the ground, on a street across, so 2.9 s and **3.4 s** (2.2 as signed; the least fair is 3.25, N3). The watch is 655 px on the ground, 421 as seen along a street up | on a street across the horn comes 1.2 s earlier, from a car up to 655 px off; on the main road from 421 px, still off the screen |
| **The lights** (`TrafficSignals`: the cycle from the period along the main road, 560 px, the amber from the box, 240 px) | px | both on the ground, 871 and 373: an amber of 3.4 s and a cycle of 33.2 s at the wave of three blocks, her longest wait 28.2 s where the signed plan has about 14 (16.3 by the formula on the flip's tree, N4). **At a wave of two blocks the cycle is 22.1 s and the wait 17.1 s**, the main road's green 47% of it. The side street's green (5.0 s) covers her 1.39 s across the main road as today | the wave is set to two at the flip of the share and measured (section 8) |
| **Whoever pursues her** (`EventPursuit._chase()`: the range to her, the stand-off, the notice radius, the catch, a step of its speed straight at her through `Navigator.step()`) | px | every range on the ground, his step on the ground along his seen heading. `Tuning.validate_pursuit()` stands as written: walking loses and running wins by the same 20 px a second in every direction | a chase takes the same seconds whichever way it runs. A waiting charger notices her 0.643 as far off above or below him on the screen |
| A pursuit's lead and what is sent at her (`Tuning.AHEAD_LEAD_DISTANCE` 184 px, "two seconds of walking"; `Offscreen.lead()`: the screen's edge and the closing speed times the notice) | px | 184 on the ground along her heading, seen 118 going up (N6); the screen's edge stays seen and the notice's part is paced | no |
| **What starts off screen** (`EventDef.warning_time()` counts from `Offscreen.min_boundary()`, 180 px, the view's short axis; `EventSpawner`, `PendingWarning`, the explosion's set-off distance) | the edge in px against px a second | the edge put on the ground: 320 to the side, 280 above or below (the screen shows 640 by 560 px of ground, N1). A thing at 130 px a second created just out of sight above her arrives in 2.15 s where it takes 1.38 today (N6) | things from above and below come as late as things from the side |
| **The noise** (`GroundShape.field_distance()` and `eccentric_distance()`, priced by `Field.falloff()`; the crowd's fields the same) | the distance in px | the distance on the ground: a point's field is a circle on the ground, seen 1 wide by 0.643 deep; a band's is measured from its spine, which stays where its body is seen; a moving thing's stretch reads its speed on the ground | she is charged the same for a pass in every direction, so `docs/COSTS.md` stays one table. The meter, the rim and the caret say it; nothing draws a noise's edge (**cues**: no rings) |
| **The warnings** (a telegraph in seconds; the mark over her head: within `WarningBoard.LETHAL_MARK_LEAD`, 0.7 s, of the radius that ends the day and closing; the caret's projection) | seconds; the gap and its closing in px | the gap and its closing on the ground; the projection moves places by seen velocities, as today, and prices them on the ground | no |
| What ends the day at a distance, a hold, a set-off (`EventDef.lethal_reach()`, `core_within()`, the checkpoint's `detain_distance()`, `SetOffWatch`) | px | on the ground, where it is held against a walk; a body's own touch stays seen | a deadly core is seen 0.643 as deep above and below its thing |
| **The stroller's steps and wheels, and every walking figure's** (`PushingFigure.cover()`, `WalkerFigure.cover()`, `RollingWheels`, a figure's `walk_on()`) | the px moved | the ground covered. One cycle for every `CYCLE` px of ground, whichever way | section 7 |
| **Placements and lengths stated as a walk's time** | | | |
| the hint to turn round (6 tiles, "two seconds of walking"), the neighbor's band (8 tiles), the cordon's `walk_to_the_gap` (px over 92) | tiles and px | a time or a ground length, laid along the way it is walked | no |
| a beat (10 tiles), a route (36 to 60 tiles), the least walk to a park (36 tiles), the search for a crossing (12 tiles) | tiles | tiles, as signed: each stands for blocks covered (sandy-penguin's plan, 4.2). A beat of 10 tiles takes 1.56 times as long on a street up, and so does her walk past it, so the opening it leaves her (`PacingOpeningRule`) is the same share of it | a patrol up the screen takes longer to come round |
| **The dawn's rules** (the room a row's field needs: `EventPlan.distance_from()`, `MastSites`, `OneNoticeRule`, `DayReach`, `StreetInvalidation.room_around()`) | px between places | on the ground where they hold a reach, seen where they hold a body with her 14 px beside it | along a street up a field denies fewer tiles: measured at the flip of the share (section 8) |
| **The day's length** (`Tuning.DAY_LENGTH_SECONDS` 210, the curfew's 180) | set for today's walks | T1 (section 8) | a longer day |
| The run log's distances | px | a distance printed beside a reach is the one the game compared, on the ground | in the log only |

## 5. Every reader, and the check that holds the list

535 lines under `src/` measure a length between two places or advance a place by a speed (Readers: `distance_to`, `length`, `move_toward`, `direction_to` and a product with `delta`, comments left out). Sorted by what each asks. The counts by kind are read off the list file by file, not line by line; a builder sorts its own files again.

| What the line asks | Where (lines in the list) | Then |
|---|---|---|
| A place advanced by a speed | her (`stroller.gd`), the lane step (`lane_mover.gd`, `car_strategy.gd`), the navigator's walk (`navigator.gd`), nine event behaviours, the cordon's officers (`park_cordon.gd`): about 35 | the object, or the lane's held pace |
| A reach held against a way to her or to a place | the chase and its kin (`event_pursuit.gd`, `event_grab.gd`, `event_investigation.gd`, `event_officer.gd`, `event_notice_run.gd`, `checkpoint_controller.gd`, `event_instance.gd`, `warning_board.gd`, `set_off_watch.gd`): about 60; the resistance (`resistance_director.gd`, `park_cordon.gd`): about 70 of its 90 | the object |
| A field's distance | `ground_shape.gd` (10), `crowd_excitement.gd`, `excitement_source.gd`, `event_excitement.gd`, `event_def.gd`: about 25 | the object, in `GroundShape` |
| The dawn's room between things | `src/events/model/` and `data/` (50), `src/routes/` (6) | the object for a reach; seen for a body (about one in five) |
| The length of a walked line | `her_way.gd`, `route_line.gd`, `event_route_walk.gd`, `event_trail.gd`, `opening_shot.gd`, `Navigator._length_of()`: about 25 | the object |
| A length along a lane (not in the list: a difference of two `_along()`) | `lane_mover.gd`, `car_strategy.gd`, `walker_strategy.gd`, `crowd.gd`, `src/world/give_way.gd` | the lane's `Lane` view answers them as the mover covers them |
| A body, a contact, a tolerance across a lane | `separation_pass.gd`, the bump in `crowd.gd`, `event_body.gd`, `route_sidewalk_rule.gd`, `walker_door_hold.gd`: about 30 | stays |
| The screen: out of sight, the view, a badge, the scenery's residency, touch | 12 lines read `OUT_OF_SIGHT`; `spawn_siting.gd`, `scenery_residency.gd`, `touch_controls.gd`, `danger_edge.gd`, `badge_model.gd`: about 45 | stays, but where the edge is held against a speed |
| A nearest of several, a tie, a tile's vector | 26 lines measure from `tile_to_world()`; the generator, `dawn_spoilers.gd`, `city/`: about 60 | stays where it only orders; the object where the nearest is the quickest to walk to |
| Not a length of the world: a string's length, a color's ease, a frame's time, the developer's layers | `src/dev`, `src/ui`, `src/telemetry`, `sprites.gd`: about 100 | stays; the developer's fields layer draws the outline the object gives |

- **`tools/check_ground_lengths.py`** (*new*, run by `tools/lint.sh`), built as `tools/check_tile_arithmetic.py` is: it fails a `distance_to`, a `distance_squared_to`, a `direction_to` or a vector's `length` under `src/` outside the object's file, unless the line's function is listed. Two tables, each entry a file, a function and a reason: `SEEN` (a body, the screen, a tile's vector, not a length of the world) and `STILL_TO_DO` (a file a later step converts, with its step). An entry that no longer holds a line fails too, so a step's pull request empties its own, and V10 lands only on an empty `STILL_TO_DO`.
- **What the check cannot see**: a length along a lane written as a difference of two coordinates, and a product of a speed and a time. Those are held by the suites of section 6, on a ground of 0.643 and on one of 0.5, so a line that multiplies by a number of its own fails on the second.

## 6. "Nothing behaves differently": what a test holds

**The statement.** Take a scene on open ground (a rig's map with no streets, the even grid) whose movers are points. Lay it out once, and once more with every way from her turned a quarter on the ground: a way `w` as seen becomes `seen(quarter(of_seen(w)))`. **Step both by the same ticks. At every tick each mover's way from her in the second scene is the first scene's, turned the same quarter (within 0.01 px); every meter reads the same (the bar and the sleep meter, within 0.001); every change of state falls on the same tick (noticed, charged, caught, shaken off, a horn sounded, a mark raised); and every figure has covered the same ground, so it shows the same picture of its cycle.**

It is held module by module (**writing-tests**: a suite tests the one module it is named for), each on a map handed a ground of 0.643 and again on one of 0.5:

| Suite | Holds |
|---|---|
| `tests/test_unshortened_ground.gd` (*new*) | `seen()` and `of_seen()` undo each other; `distance()` of a way and of its quarter turn are equal; `pace()` is 1 across, the share up, and `step()` covers the ground it was handed |
| `tests/test_stroller.gd`, `test_stroller_gait.gd`, `test_touch.gd` | two seconds east and two seconds south cover the same ground and show the same picture of the walk; a press at 45 degrees on the screen walks her at 45 degrees on the screen; the baby is charged for a run alike both ways |
| `tests/test_navigator_*.gd`, `test_event_route_walk.gd`, `test_event_departure.gd` | a walk down a list of points takes the same seconds along its turned copy |
| `tests/test_events_pursuit.gd` | **the day-3 dog's three answers** (0.35 s walking into it, 0.60 s standing, 2.05 s walking away, the player's approved timing) **with the dog above her as with the dog beside her**; a waiting charger's warning clock and a shake-off the same |
| `tests/test_events_costs.gd`, `test_shapes.gd`, `test_excitement_source.gd` | a pass up a row costs what the pass across costs, for every row with a point's field, so the cost table has no second column; a band's field is measured from where its body is seen |
| `tests/test_tuning_fairness.gd` and the three table suites (`tests/way_table_rig.gd`), `test_traffic_signals.gd`, `test_turns.gd` | the horn she gets is at least `Tuning.required_horn_time()` of the road as she walks it, with the car coming along a street up and along a street across; the amber clears the box as long as it is on the ground; a car's speed is continuous through a turn's landing |
| `tests/crowd_rig.gd` | a queue's gaps and the headway hold on a lane up as on a lane across |

**What cannot satisfy it, and is told as such:**

- **The streets.** A street running across is 240 px on the screen, 373 on the ground; one running up is 288. A road is 149 against 128, a sidewalk 112 against 80, the two lanes of a sidewalk 56 against 40 apart, and a block 320 wide by 498 deep. So crossing a street across takes 1.62 s and a street up 1.39 s, and a block and its street 9.47 s against 6.61 (N2). The city turned a quarter is another city. Section 8 has what follows.
- **Bodies.** Her 14 px are a circle on the screen. The 28 px she needs to pass are the same on both kinds of street.
- **Tiles.** A tile is 32 px on the screen both ways inside a block, so what counts tiles (a beat, a route, a search) counts more seconds going up.
- **The screen.** It shows 640 by 560 px of ground, so what is in her view, and when a badge comes down, differ a little by direction, less than today (the screen shows 640 by 360 of today's px).
- **Pictures of people rendered from 25 degrees** (section 7).

## 7. The share, the diagonal and the figures

**The share is 0.643, `UnshortenedGround.UP_THE_SCREEN`, the sine of the street's 40 degrees.** It is not free: the cars' footprints (88.5 long as seen heading across, 56.9 heading up) and their turns are already shown through it, and a car moving up the screen at any other share would slide on its own wheels. `Stroller.OBLIQUE_Y` (0.7, the look-ahead) and `EventFlock.GROUND_SQUASH` (0.55, a flock's wheel and its animals' steps) are two more shares the code holds today; both become the object's at the flip of the share.

**A diagonal** (N1).
- **A press is a heading on the screen, and she walks along it** (`docs/MECHANICS.md`, "Movement": a press is a heading; tap aims from where she stands; the ring's knob shows the heading she walks). A tap at 45 degrees walks her toward the tap, at 70.4 px a second as seen, between 92 and 59.2. Her speed as seen traces an ellipse; on the ground it is 92 every way, so there is still one walk and one run (PLAYTEST-27).
- **The other reading**, the pressed vector with its up-down part shrunk (the player's words taken to the letter), walks a 45 degree press at 32.7 degrees on the screen: she would not go where a tap points. Not taken.
- **Which picture she is drawn in** is asked by her heading on the ground (`EightDirection`, *changed*): the diagonal picture is a model turned 45 degrees on the ground, seen at 32.7 degrees on the screen, and a press at 45 degrees on the screen heads 57.3 degrees on the ground. The picture nearest on the ground is taken, so the diagonal view shows for headings between 14.9 and 57.2 degrees on the screen (22.5 and 67.5 today).
- **A foot stays put exactly only on the headings that have a picture.** Walking 45 degrees on the screen in the diagonal picture, the foot slides sideways by 0.21 of a stride (the sine of the 12.3 degrees between the two headings, arithmetic). leafy-stork decides whether the diagonal pictures are rendered turned 57.3 degrees instead; the rule allows either.

**The figures: one mechanism whichever way the player answers about her pictures.**

- **Every figure is handed the ground it covered.** Her (`Stroller` hands `PushingFigure.cover()` the length of her velocity on the ground), the crowd's walkers (`WalkerLook`), the cars' wheels (`CarLook`, `RollingWheels`), the stroller's wheels, every event figure (`Figure.walk_on()`). A cycle is `CYCLE` px of ground in every direction: 54 for a walker (`WalkerFigure.CYCLE`), 92 over 1.7 for her (`PushingFigure.WALK_CYCLE`).
- **A foot stays put where the picture shortens a stride as the ground is shortened.** The crowd's pedestrians are rendered from 40 degrees, so theirs do from the flip of the share on (less what eight pictures a cycle drag, which is leafy-stork's).
- **A model rendered from 25 degrees** (the parents, the policeman, the guard, the robber) shows a stride up the screen at 0.423 of its length, 0.66 of what the ground asks, so a third of each stride up or down slides (arithmetic). The three answers of pull request #2504 as this rule reads them:
  - **M** (her pictures from 40 degrees): nothing more. One cycle length for every view.
  - **K** (today's pictures, quicker steps up and down) and **N** (a longer stride from behind): the cycle becomes a table by view, the ground one cycle covers in that view (*new*, in `PushingFigure` and each modelled figure): 0.66 of the side view's for K going up or down. The figure is still handed ground, and the table is leafy-stork's to fill.
- **The rate she steps at** (1.7 cycles a second by the player's pick, 1.96 where her model's foot stays put going east) is leafy-stork's question. This rule makes it one number for every direction.

## 8. What gets longer, and what the numbers that follow need

**The walks** (probe W, 24 cities of the new streets; "today's rule" is the flip's tree, where a px costs the same both ways).

| | Today's rule | The rule, blocks 320 deep | 256 deep | 208 deep |
|---|---|---|---|---|
| A block and its street, going up (N2) | 6.09 s | 9.47 s | 8.38 s | 7.57 s |
| The same going across | 6.61 s | 6.61 s | 6.61 s | 6.61 s |
| The mean of the two against the flip's 6.35 s | 1 | 1.27 | 1.18 | 1.12 |
| Her door to the nearest calm area, median | 21.4 s | 26.2 s | 23.8 s | 23.2 s |
| Her door to every calm area, median | 32.2 s | 41.6 s | 38.4 s | 36.6 s |
| A block and its street on the ground | | 608 by 871 px | 608 by 771 | 608 by 697 |

- The 256 and 208 columns count the rows inside a block 0.8 and 0.65 as deep in the same cities: an estimate, since a city of flatter blocks is laid out anew.
- **The quickest walk prefers going sideways**: the nearest calm area by seconds is another one than by today's rule in 7 of 24 cities, and the quickest walk to it runs up or down for a median of 0.15 of its px (W).
- **The rule reads no depth of a block.** Every number below asks the lattice, so it holds at 320, 256 or 208. What a flatter block costs is the city's: the lattice has one count for a block's side (`Tuning.BLOCK_SIZE`), so a block of 10 by 8 tiles is a second count, the generator's lots cut again, the save's format and the 26 scene recipes once more (sandy-penguin's plan, 5: "Changing the block's size after the flip costs a save and the recipes again").

**The day's clock, the calm and the sleep meter are T1's, measured after the flip of the share.**
- T1 sets the clock so that the walked days take the share of it they take today (sandy-penguin's plan, 4.2). Its bound, the mean period against today's 4.87 s, moves from 1.30 to **1.65**: 347 s for today's 210 and 297 for the curfew's 180 (1.54 at 256 deep: 323 and 277; arithmetic on N2). By the walks to calm, 1.22 to 1.29 times the flip's, expect 300 to 350 s where curly-marmot's plan expects 250 to 273. Unproved until T1.
- **The sleep meter's rate on a street** follows the clock, inverted, as signed.
- **The calm multiplier**: a calm zone of two by two blocks is crossed corner to corner in 17.8 s (640 px across at 92 and 640 up at 59.2, arithmetic) and fills the meter in 14.9 s at the multiplier 16, so it fills before she is across where the signed plan has 1.07 laps. T1 sets it again with the clock.

**The lights** follow by formula once `TrafficSignals` hands `Tuning` the period and the box on the ground (section 4). V10 sets `Tuning.SIGNAL_PROGRESSION_BLOCKS` from 3 to 2 and measures the main road at both (the mean speed, the stopped share, the gaps to cross in, her wait): 17.1 s of wait at two against 28.2 at three (N4; at 256 deep 14.6 and 24.4).

**Crossing a road.** A road is crossed where its cars come at their full speed as seen (a street across) in 1.62 s where it takes 1.04, and on the main road in 1.39 s as today against cars seen at 0.643 of their speed. So an ordinary street gets harder to cross between cars and the main road easier. V10 measures both (**balance**, "Crowd density": the safe gaps and the wait at the curb).

**The crowd** (T2, measured after V10). The people on each px of street stay. A walker's field (22 and 30 px) is seen 0.643 as deep, and the two lanes of a sidewalk on a street across are 56 px apart on the ground against that 30, so the floor of a quiet street falls; by how much is not measured here. T2 sets the people by the floor and the contacts, on both kinds of street.

**The noise** (T3, measured after V10; section 10).

## 9. The steps

**One mechanism a pull request, one fresh builder each.** Until V10 the root hands the game a flat ground (`UnshortenedGround` built with a share of 1.0, on which every answer is today's px), so V1 to V9 change nothing in play: each is held by its suites on grounds of 0.643 and 0.5 and by `tools/check_ground_lengths.py`. The cars' turns and footprints keep the camera's own ground (0.643) throughout, as today. A brief reads its file list again from `origin/main`.

| | Mechanism | Files | Its suites hold | She sees |
|---|---|---|---|---|
| **V1** | **The ground is one object, and every world is handed it.** The object and its answers (section 3); `StreetLattice` built with it; `WorldMap.unshortened()`; the root's flat one; the check, every unconverted file in `STILL_TO_DO`; a full run of three days on a ground of 0.643 handed in at the root (`main.use_ground()`, *new*, a hand-in as `use_run_log()` is), which each later step keeps green | `src/unshortened_ground.gd`, `src/city/street_lattice.gd`, `src/world/world_map.gd`, `src/city/city_map.gd`, `src/interior/interior_map.gd`, `src/main.gd`, `src/simulation_builder.gd`, `src/crowd/car_turn.gd` (asks the lattice's camera ground), `tools/check_ground_lengths.py`, `tools/lint.sh`, `tests/test_unshortened_ground.gd`, `tests/grounds.gd` | the object's arithmetic (section 6); a flat ground answers plain px | nothing |
| **V2** | **Whatever walks a way covers it on the ground.** `Navigator.walk()` and a step along a heading (`Navigator.cover()`, *new*: the seen move of so much ground, less what a solid takes) take ground; the length of a route, a trail and a walked line; every figure's `walk_on()` | `src/world/navigator.gd`, `chase_way.gd`; `src/events/simulation/behaviours/event_route_walk.gd`, `event_departure.gd`, `event_officer.gd`, `event_trail.gd`, `roadblock_far_guard.gd`, `event_door_queue.gd`; `src/events/simulation/event_instance.gd` (the figure's step); `src/resistance/park_cordon.gd`; `src/player/hints/her_way.gd`, `route_line.gd` | a walk and its turned copy take the same seconds and show the same pictures | nothing |
| **V3** | **Her.** Her velocity eased on the ground along the pressed heading; her speed's three answers; a led walk; the ground handed to her figure and wheels | `src/player/stroller.gd`, `pushing_figure.gd`, `src/player/baby.gd` (reads only), `src/day/door_step_out.gd`, `opening_shot.gd`, `escape_walk_in.gd`, `src/dev/walk_plan.gd`, `route_rig.gd` | section 6's row for her | nothing |
| **V4** | **A chase is measured on the ground.** Every range of a pursuer, a charger, a guard and a grab; the stand-off and the lunge; the mark over her head; a place that sets a thing off | `src/events/simulation/behaviours/event_pursuit.gd`, `event_grab.gd`, `event_investigation.gd`, `event_notice_run.gd`, `event_unreachable.gd`; `event_instance.gd`, `event_excitement.gd` (the catch's closing), `warning_board.gd`, `set_off_watch.gd`, `checkpoint_controller.gd`; `src/resistance/resistance_director.gd` | the day-3 dog's three answers from above as from beside; `tests/test_pursuer_on_foot.gd`, `test_checkpoints.gd` on both grounds | nothing |
| **V5** | **A lane mover covers its lane on the ground.** The step along and across; every length along a lane the strategies read (the gap, the holds, the sights, the brake's room, the run-up); a walker's yield; the walkers' and the cars' pictures handed ground; the turn's landing | `src/crowd/lane_mover.gd`, `lane_strategy.gd`, `car_strategy.gd`, `walker_strategy.gd`, `crowd.gd`, `src/world/give_way.gd`, `car_look.gd`, `walker_look.gd`, `car_turn.gd` | `tests/crowd_rig.gd` and `test_car_strategy.gd` on a lane up as on a lane across; `test_turns.gd`: the speed is continuous where an arc lands | nothing |
| **V6** | **The traffic's contract reads the ground.** The horn asked for the road as she walks it (`StreetSection.road_walked_px()`, *new*, and the map's); the watch; the strike and the way to her on the ground; the cycle and the amber from the period and the box on the ground; the event cars' strike, horn and stand | `src/city/street_section.gd`, `street_lattice.gd`, `src/world/world_map.gd`, `src/crowd/crowd.gd` (the horn), `car_strike.gd`, `car_strategy.gd`, `src/city/traffic_signals.gd`, `src/events/simulation/behaviours/event_car_driving.gd`, `src/events/simulation/way_on.gd`, `src/autoload/tuning.gd` (the words of the three formulas) | the fairness suite and its three tables with a car along a street up and along one across; `test_traffic_signals.gd`; `test_car_driving.gd` | nothing |
| **V7** | **A field is measured on the ground.** `GroundShape`'s two distances and its outline; a moving field's stretch from its ground speed; the crowd's and the events' sources and their culls; a row's loud reach against the far lane and the way across, each asked of the lattice on the ground (56 and 40 px; 233 and 188), while a body's reach is held against them as seen (R) | `src/ground_shape.gd`, `src/field.gd`, `src/world/excitement_source.gd`, `src/crowd/crowd_excitement.gd`, `crowd_sources.gd`, `src/events/simulation/event_excitement.gd`, `event_instance.gd`, `src/events/data/event_def.gd`, `src/player/hints/far_sidewalk.gd`, `seen_things.gd`, `src/dev/debug_layers.gd` | a pass up costs what a pass across costs; `test_shapes.gd`; `test_danger.gd` | nothing |
| **V8** | **The dawn reads a reach on the ground.** The room a row's field, notice or lethal reach needs from a route, a door, a mast, a calm area and another row; a body with her beside it stays seen | `src/events/model/event_plan.gd`, `mast_sites.gd`, `day_reach.gd`, `event_scheduler.gd`, `walk_events.gd`, `roadblock_phase.gd`, `location_fit.gd`, `way_confirmation.gd`, `street_invalidation.gd`, the rules under `street_rules/` and `dawn_phases/`, `src/routes/seal_planner.gd` | each rule on a mocked city, a field up a street as one across it | nothing |
| **V9** | **A length that stands for a time, and what starts off screen.** The lead ahead of her; `Offscreen`'s lead and the warning's time from the screen's edge on the ground; the explosion's set-off; the hint to turn round; the neighbor's band; the cordon's walk to the gap | `src/offscreen.gd`, `src/events/data/event_def.gd`, `event_catalogue.gd` (the explosion's two lengths), `src/events/simulation/event_spawner.gd`, `pending_warning.gd`, `event_director.gd`, `events_ahead.gd`, `src/world/spawn_siting.gd`, `src/player/hints/turn_back_watcher.gd`, `src/resistance/park_cordon.gd`, `src/telemetry/telemetry_observer.gd` (the distances it prints) | `tests/test_no_pop_in.gd` on both grounds; a warned thing reaches her no sooner from above than from the side | nothing |
| **V10** | **The share.** The root hands the camera's ground; `OBLIQUE_Y` and `GROUND_SQUASH` become the object's; `EightDirection` asked by the ground heading; the lights' wave 2; the save's format, since a walker's place along its route is saved as the px it has covered (`EventSave`); `docs/COSTS.md` regenerated, and its passes do not move; the docs and skills of section 11 | `src/main.gd`, `src/player/stroller.gd`, `src/events/simulation/behaviours/event_flock.gd`, `src/events/simulation/walk_siting.gd`, `src/autoload/tuning.gd`, `src/autoload/game_save.gd`, the docs | everything above on the game's own ground; the measurements below | everything of section 1 |

**What V10 measures, on main and on the branch**: the traffic at a wave of two and of three (mean speed, stopped share, the gaps to cross a street across and the main road, her wait); the pull-off walks (`tests/probes/golden_pelican_pull_off_walks.gd`: horns, strikes, each strike's horn); the crowd's tick (`tests/probes/m159_crowd_tick_cost.gd`); what a day places by the four counts of **balance** (`tests/probes/placement_cells.gd`, `placement_rows.gd`); the escape's two walks against their clocks; the cost table's diff, which is empty for a pass.

**Where the steps sit among H, T2, I, J, K, T4, T1, T3.**
- **V1 waits for the flip of the streets (G) only.** V1, V2 and V3 touch no file of H to K and run beside the vehicles' line, as the kit's line does (sandy-penguin's plan, 5).
- **V5 and V6 after H**, which rewrites the car's gap, stop line and strike from the footprint in the same files; the event cars' part of **V6 after J**. **V4 after J**, which meets the man a vehicle lets out. **V7 and V8 after I**, which moves a parked vehicle's body and the dawn's reading of it. **V9 after T4**, which writes the same hints.
- **V10 after K and after V1 to V9.** It writes `tuning.gd`, so it takes its turn in the vehicles' line: G, H, I, J, K, T4, **V10**, T2, T1, T3.
- **T2 moves behind V10** (it stands after H as signed): it sets the crowd's people by the floor, which V7 changes. The cost is sidewalks about 1.3 times as full as today's until then. The alternative is T2 as signed and measured again after V10.
- **T1 and T3 after V10**, as signed. **No release is cut from G until T3**, as signed, so the next release waits for all ten.
- **leafy-stork** (the walks) waits for V10 and for the player's answer on pull request #2504.

**Weighed for the order: reaches first, visibly.** Measuring reaches on the ground at 0.643 before the speeds change is fair at every step (she walks out of a field shortened up the screen faster than its telegraph counts). It was not taken: for the pull requests in between, a noise is cheaper up and down than across, the cost table moves twice, and the player judges states nobody means to keep.

## 10. Where it meets azure-elk, and what chases her

**A noise is a circle on the ground**, the radii of a row's noise multiplied by `Tuning.NOISE_REACH_SCALE` as signed. On the screen it is an ellipse 1 wide by 0.643 deep: the man who shouts is heard 262 px to either side and 168 px above and below (arithmetic on azure-elk's plan, 1).

- **Why**: it is what keeps a pass the same price both ways (section 2), and with it one cost table, one role a row, and the telegraph contract as written. The player's words allow a shape that differs by direction ("or only in a certain direction and less so in another direction", inbox #2389 in jolly-otter).
- **The player's bound holds with more room**: from the middle of her sidewalk the middle of the far one is 261 px on the ground on a street across and 208 on a street up (168 and 208 as seen). Counted as azure-elk's plan counts, against today's 128: 209 and 166 at a scale of 1.25. So crossing a street across now gets her furthest out of a noise, where the signed plan has "as far as today".
- **Along a street up a noise fills less of a block**: a period counts 697 against today's 448 (486 along a street across), at 256 deep 617. T3 measures the peaks on that. If the player wants a noise to fill a block up the screen as it does across, the scale is the lever, and the far sidewalk of a street up bounds it at 1.62 (208 over 128); the plan picks no number.
- **The two tight bounds get room**: the food cart's loud reach (35.4 px) is held against the nearer pair of sidewalk lanes, 40 px on a street up (56 on the ground on a street across; 36 as signed); the way across is 188 (233; 150 as signed).
- **T3 lands second**, as its plan says, and measures on what V10 built.

**What chases her, and the last day's explosion, keep their reach, on the ground.** azure-elk's plan keeps them "as today" so that a chase plays exactly as it does now; on the ground it does so in every direction, which a circle on the screen cannot (section 2, A). The explosion's field (520 px, `EventCatalogue.FINALE_EXPLOSION_HEARD_WITHIN`) is seen 520 by 334: the screen is 640 by 360, so it covers the screen's shape more evenly than a circle on the screen does. Its set-off distance is its reach and her run while its badge and its bang last, both on the ground.

## 11. What it overturns

**Signed lines** (each rewritten by the orchestrating session when the plan is signed, as curly-marmot's section 7 was):

| Where | Line | Becomes |
|---|---|---|
| curly-marmot, 4 | "A px costs the same up the screen as across it. Her speed (92 px a second), the crowd's speeds, every reach and every clock are in px and read no tile. The camera shortens ground running up the screen; that is so today." | A px up the screen is 1.56 px of ground. Speeds and reaches are on the ground |
| curly-marmot, 4 | "Going a block up the screen is 8% shorter than a block across" | 9.47 s against 6.61 s |
| curly-marmot, 4 | "Searches go on counting tiles"; calm areas ranked by tiles or px differ in 2 of 801 pairs | they do for what can be reached; by seconds the nearest calm area is another in 7 of 24 cities |
| curly-marmot, 1 (the table) and 4 | a period up 6.09 s; the mean period 1.30; across the road 1.04 and 1.39 s; her door to calm 21.4 s; the numbers that follow the period (16; 5.1; 154, 115, 32, 54; 21.3 s) | 9.47 s; 1.65; 1.62 and 1.39 s; 26.2 s; each measured again by T1, T2 and T3; the cycle 22.1 s at a wave of two |
| curly-marmot, 6, and golden-pelican, 1, 3.3 and 3.6 | the horn 2.2 s on a road of 96 (least fair 2.09); the watch 563 and 581 px; the amber 2.4 s from a box of 240 px; her wait about 14 s | 3.4 s (3.25): the road is 149 px as she walks it; 655 px on the ground and H's half car; 3.4 s from 373 px; 17.1 s |
| curly-marmot, 6 and 10, and sandy-penguin, 4.2 | the day's bound 1.30, 273 s, "expect 250 to 273 s" | 1.65, 347 s; expect 300 to 350 s |
| golden-pelican, 3.5 (the table) | the least gap 70.9 and the stop line 36.5 heading up | 65.9 and 33.6 as seen: the nose of 14 and the 8 are on the ground |
| sandy-penguin, 4.1 and 4.3 | the factors; "Walking 92 and running 168 px/s", a car's speeds and sights, a pursuit's speeds and `AHEAD_LEAD_DISTANCE` as px | px on the ground; `OUT_OF_SIGHT`, the crowd's box and the stream stay px of the screen |
| sandy-penguin, 5, and curly-marmot, 8 | the order H, T2, I, J, K, T4, T1, T3 | H, I, J, K, T4, V10, T2, T1, T3 |
| azure-elk, 1, 5 and 8 | "A noise is priced by plain px"; "heard 262 px in every direction"; "A noise is round"; crossing a street across "as far out of a noise as today" | section 10 |

**Records**: none is rewritten (a record is history). The step that changes a thing a record describes cites it: golden-magpie and its leafy-llama (her pictures step by the ground covered), teal-osprey (a walker's one cycle for every 54 px, whichever way), freckled-swan (the horn counts the way a car covers: on the ground), cozy-owl (the lengths tuned against lanes keep their px), bouncy-tapir (the horn and the amber as formulas of the street's px: of its ground).

**The player's words it rests on or meets**: "take the expected speeds and shrink their vertical axis. Can be a general transformation so nothing behaves differently" (inbox #2502 in spry-lynx); "there should only ever be one speed (plus a second via running)" (PLAYTEST-27), which holds on the ground; "1.7 (b) looks good" (inbox #2214 in woolly-lemur), which leafy-stork meets; the day-3 dog's timing (PLAYTEST-145), held in every direction.

**Doc sentences and skills, each in the pull request that makes it untrue** (V10 for what the share changes): `docs/MECHANICS.md`, "Movement" (the table of speeds), "A car is lethal", "The traffic fairness contract", "How a car turns", "Traffic queues", "Excitement falloff", "Running that matters", "Telegraphing", "Calm zones", "Day timer"; `docs/EVENTS.md`, "The emission model" and "Everything arrives from off screen"; `docs/CITY.md`; `docs/ARCHITECTURE.md` (where the object lives); `docs/COSTS.md` (regenerated); the skills **crowd-traffic** ("The horn is as long as the road she stands on is wide"; `references/turns.md`), **events** ("stated over distance and checked by walking"), **balance** (`references/route-costs.md`, a pass at the walking speed) and **city** (a rule line for the new check).

## 12. Risks, each with its number

| Risk | Number | What answers it |
|---|---|---|
| A reader is left on the screen's px and nobody sees it going sideways | 535 lines; about 330 ask the ground | the check's empty `STILL_TO_DO`; the suites on two shares; V1's three days on a ground of 0.643 |
| The wait at the main road | 28.2 s at a wave of three, 17.1 s at two (N4) | V10 sets two and measures |
| A horn she hears from a car she cannot see, on a street across | 3.4 s from up to 655 px; the screen's half is 320 (N3) | it is what crossing 149 px of ground at 92 asks; V10 counts the horns of the pull-off walks beside main's |
| An ordinary street is harder to cross between cars | 1.62 s against 1.04 (N3) | V10 measures the gaps |
| The day gets long | bound 347 s for 210; walks to calm 1.22 to 1.29 times the flip's (N2, W) | T1; the block's depth (section 13) |
| A calm zone fills before she is across it | 14.9 s to fill, 17.8 s to cross | T1 |
| The hints point at a calm area that is not the quickest | 7 of 24 cities (W) | told; a walk ranked by seconds is a step of its own, after V10, if the player wants it |
| The object costs time in the crowd's tick | 143 ns a call against 21 (N7) | a lane holds its paces as numbers; V5 and V10 measure the tick |
| A foot of a model seen from 25 degrees slides | a third of a stride up or down | leafy-stork, on the player's answer |
| A row's role moves with a bound | the far lane is 36 px as seen and 40 on the ground; scaffolding and construction have a line reach of 36.0, and no other row lies between the two (R) | V7 holds a body's reach against the lanes as seen and a loud reach against them on the ground, lists every row's two reaches and changes no role |
| A developer's walk by the clock (`--walk`, `WalkPlan`) ends elsewhere | none of the 26 scene recipes walks her by seconds (a search for `"seconds"` under `scene-recipes/` finds none) | V3 keeps `tests/test_walk_plan.gd` on both grounds; a plan written for today's px is the developer's to re-time |

**Not measured**: the crowd's floor with fields on the ground (T2); what a day places with the dawn's reaches on the ground (V10); the escape's two walks against their clocks (V10); the traffic's capacity with cars at 0.643 of their speed as seen on the main road (V10). The 256 and 208 columns are estimates on cities of 320.

## 13. For the player

**1. How deep is a block? (the question of pull request #2503, with what the rule adds)**
- **What is asked:** blocks are 320 px deep and 320 wide on the screen ("okay, let's do 2 tiles both directions, 10 tiles long", inbox #2369 in spotted-lark). With the rule she goes up and down the screen at 0.643 of her speed, so on the ground a block is 320 wide and 498 deep, and you asked: "We could update distances, too. So blocks would look rectangular? Does that look right?" (inbox #2502 in spry-lynx). Pull request #2503 shows 320, 256 and 208.
- **320 (as built at the flip of the streets):** a block and its street take 9.5 s going up against 6.6 s across; her door to the nearest calm area 26.2 s (21.4 without the rule); the day's clock is bounded at 347 s for today's 210. Nothing of the city is cut again.
- **256:** 8.4 s against 6.6; 23.8 s to calm; the clock bounded at 323 s. Her home loses its top floor and two rows of houses keep their alley under thin bare roofs (the pull request's own words). It costs a second change of the city's size: a block of 10 by 8 tiles, every lot and park cut again, the saves and the 26 scene recipes once more.
- **208:** 7.6 s against 6.6; 23.2 s to calm; 306 s. A block is then square on the ground (320 by 323). The second row of houses and its alley go, and the same second change of the city.
- **The rule works at any of them**, so the answer does not hold up its build. It holds up T1 and T3, which measure the day and the noise on the blocks there are.
- **Pick: 256**, the pick of pull request #2503: it takes a third off what the rule adds to a block going up, and half off what it adds to her walk to calm, and keeps the alley a block holds. If the second change of the city is not wanted now, 320 is built on and the day gets its time.

**2. Is a noise round on the ground, so that it reaches less far up and down the screen?**
- **What is asked:** the signed noise plan (azure-elk) makes a noise a circle on the screen, a quarter larger than today's. With the rule this plan measures it on the ground: the man who shouts is heard 262 px to either side and 168 px above and below.
- **Your words:** "We can make the noise not travel as far over the street or only in a certain direction and less so in another direction" (inbox #2389 in jolly-otter).
- **Round on the ground (built unless you object):** passing a thing costs the same whichever way she walks. Crossing a street across gets her further out of a noise than crossing a street up. Along a street up a noise fills about half a block where it fills four fifths of one across.
- **Round on the screen:** a pass up or down costs about one and a half times the pass across, a row can be something to walk past one way and a wall the other, and 35 of the 47 rows that owe her the time to walk away need a warning 1.56 times as long, or she is not warned in time going up or down.
- **Pick: round on the ground.**

**Told, each built unless you object:**
- on a diagonal she walks where the press points, at 70 px a second on the screen, between 92 across and 59 up or down;
- a car's horn on a street running across comes 3.4 s ahead (2.2 as planned), since that road takes her 1.6 s to cross going up or down the screen;
- the main road's lights run a wave of two blocks, and she waits up to about 17 s there; at three it would be 28 s;
- an ordinary street is a little harder to cross between cars, the main road a little easier;
- things that come from above or below the screen arrive about as late as things from the side (2.2 s against 2.5 for a thing at a car's speed), where today they arrive in 1.4 s;
- a day gets longer; how much is measured, 300 to 350 s by estimate at 320 deep;
- the quickest calm area is more often one to the side;
- the crowd's fullness is set after the rule and not after the cars' sizes, so the sidewalks stay fuller than today's for a few merges more;
- the walks of the mother, the father, the policeman, the guard and the robber keep sliding up and down the screen until your answer on pull request #2504: their pictures are seen from 25 degrees.
