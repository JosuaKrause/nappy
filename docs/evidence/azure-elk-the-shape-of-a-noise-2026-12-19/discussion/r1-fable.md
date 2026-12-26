# Round 1, the Fable planner: the answer to the Opus critique, and a joint plan

For the queue entry azure-elk, "the timings and the noise scale with the city", its item "a noise
carries along its street". It answers `critique-of-fable-by-opus.md` point by point, then proposes
the joint plan. I have not opened `r1-opus.md`.

**What was checked.** Every point was read against the code at d49bd2c72 and against the Opus
probes in `critique/`. I recounted their
outputs where a number decides (the shares below are my recount of `noise_critique.out.txt` and
`noise_critique_fade.out.txt`, and they match). One new piece of arithmetic is mine:
`fable-critique/period_peaks.py` (output
beside it), over the Opus plan's own `noise.py`, for the question of how a peak is set. No Godot
run was made.

**Words.** A **row** is one entry of the event catalogue. A **noise** is a row's field of
excitement. A **junction box** is the rectangle where two streets cross, its four sidewalk corners
included. **The rule** is the Opus rule both sides now take: the distance a noise is priced by is
measured between the two places, each px of a block counting less than one and each px of a
street's width counting one, on each axis apart. **The share** is what a px of block counts for.
**The ground** is the object that answers that distance (the Opus plan's `NoiseGround`). **T3** is
the signed plan's pull request for noise (`docs/todo/2026-12-14-sandy-penguin/plan.md`), **G** its
flip to blocks of 10. **A pass** is what walking past a thing costs, in points of the baby's bar.

## 1. The critique, point by point

| | Its point | Verdict | Evidence |
|---|---|---|---|
| 1 | my shape breaks the way round the man walking his dog, at the junction box | **right** | My own output has it and my text does not: `shape_numbers.out.txt`, section 8, "0 px from the box: heard 126, loud 117", against the 112 px `EventDef.is_heard_at_the_far_column()` holds. `docs/CITY.md` says she "steps across at the box" and that the far column is "the one place out of his bark from every line of hers". By a little, as the critique says; it is still the guarantee. |
| 2 | most masts stand in a box, so the curfew's announcement comes out near the replaced split | **right** | Their run: 164 of 240 masts in a box, 70 on a street, 6 off the streets. My plan left this "read from the placed days in T3" and printed the street's figures (32.8 and 0.7); the box's (45.5 and 5.0) are in my own text, as the square's. |
| 3 | "across as far as today" holds on under half of a street | **right** | (320 − 64) / 544 = 47%. Recounted: of 2,168 noisy things at dawn 46% stand where my exception is whole, 19% in the fade, 25% in a box, 10% off the streets; the man who shouts walks 56% of his beat in a box. His noise would swell and shrink across as he paces, which is what I held against the other option of my own fork. |
| 4 | the claim the fade is built on is false | **right** | `LocationFit.tiles()` offers every tile of a location, not its middle. Recounted: 98 of 368 things on a street stand 16 px from the box. The suite I proposed ("the middle of every location lies outside the fade") would pass and hold nothing. |
| 5 | my first fork rests on a choice that need not be made | **right** | Said in my own critique (its section 1, item 2). The fork is dropped. |
| 6 | the silent rows would be refused on load | **right** | Said in my own critique. Their output has 15, one more than their text: the burning building warns 2.20 s and would owe 2.61. |
| 7 | my shape stretches bodies | **right** | `EventDef.line_reach()` is the larger of the loud reach and `obstructs_within()`, and I sent that one number through the stretch. Their output: for 22 rows the body is the larger, 17 of them silent. The test is the body in px or the loud reach on the ground. |
| 8 | `EventDef.stretch_on(ground, at)` breaks the layers | **right** | `tools/layer_map.py`: `src/events/data` is data, `src/world/world_map.gd` is model, and nothing under `src/events/data/` names a map today. With the rule, the row is handed the ground, a data type, and the fault is gone. |
| 9 | the caret would disagree with the meter for what moves | **right** | Said in my own critique. It is asked at both projected places. |
| 10 | the cat's crouch is missed; two readers are only file names | **right** | `EventDef.nearest_crouch()` is `heard_within() / sqrt(1 + (WALK_SPEED / speed)²)`, a plain radius, and is not in my table. The dog walker's stop and the patrol car's leaving are in my file list with no word on what they ask. |
| 11 | `holds_in_its_field(point)` drops the route | **right** | `EventPlan.gap_to()` measures between two whole routes ("the closest endpoint-to-route distance"). My wording asked the other's place only. |
| 12 | off the streets the far sidewalk also gets nearer | **right** | Said in my own critique. Their figure: a mast 48 px inside a square lands 10.1 a second across the street beside it, 0.7 today. |
| 13 | my step N2 cannot be reviewed alone | **right** | 29 files and three mechanisms. Section 3 splits it. |
| 14 | the number does not belong on `StreetLattice` | **right in part** | Right that it is a balance number: it is written in `Tuning`, where the hook of **balance** guards it. Not right that the lattice may not carry it: section 2, "the number", says why I still hold that. |
| 15 | what she learns takes four rules | **right** | Of my shape. With the rule it is one sentence again. |
| 16 | my table prices movers as standing | **right** | The fire truck 96.5 where the cost table has 31.5. The Opus arithmetic is the one to use. |
| 17 | my second fork should be told, not asked | **wrong, and so was I** | The entry itself: "A noise whose reach the design would leave as it is goes to the player as a question first, since their words name noise" (`docs/todo/2026-12-14-azure-elk/README.md`). The skill **board**: a pick that would "drop, narrow or reinterpret something the player asked for ... is not built until they answer". The signed plan calls keeping a reach a narrowing of their word (its 4.4). So it is asked. And my fork's "(built on my pick)" was wrong for the same reason: a narrowing is not built on a pick. |

**"Where it is better than ours"**: I take all six as written. The one that matters most for
what follows is their second: **the Opus peaks, set over the block, are too cheap in a box.**

## 2. The joint plan, one line for each difference

"Settled" is what I now sign. "Open" is what I propose and Opus has not yet agreed to.

| The difference | The joint plan | |
|---|---|---|
| The shape | the rule: a distance between two places, a block's px at the share, a street's at one | settled |
| At a corner | today's reach across both streets; no fork | settled |
| No jump | by construction; no fade | settled |
| Off the streets | the same rule; a street a calm zone absorbed counts as a street, said in `docs/EVENTS.md` and pinned by a check | settled on my side |
| Evenness along a block | the drift is accepted as the price of the corner; the cost table prints it | settled on my side |
| How a peak is set | over a whole period, box included | open (below) |
| What chases her | plain px, asked first | open (below) |
| Day 14's explosion | plain px, in the same question | open (below) |
| Rows with no noise | plain px for every reader, answered by the row | settled |
| Bodies | never stretched: the body in px, or the loud reach on the ground | settled |
| The caret | asked at both projected places | settled |
| Placement's tests | a box only where today's test is a box; a disc test asks the distance; spacing keeps the routes | settled on my side |
| The readers | my table, and with it: the cat's crouch, the bodies, the silent rows, the far sidewalk's bounds, the tutorial's street mouth | settled |
| The telegraph where the core ends the day | the stretched edge less a plain core (the truck backing in 3.76 s) | settled on my side |
| The object | one ground with `between()`, `box_round()`, `furthest()`, `place()`; I take the name `NoiseGround` | settled |
| The number, and who holds it | a share, 1.0 until T3; carried by the lattice | open (below) |
| Before T3, in play | the stretched ground itself, exact at a share of 1 | open (below) |
| The arithmetic | the Opus probe, for every row, at the place each stands | settled |
| The cost table | walks a period: the block, the box, and the period's mean | open with the peaks |
| The steps | N0 first; section 3 | open (below) |
| For the player | the Opus fork (should crossing gain her more than today), built on its pick; the question of the kept reaches, asked first | open with the chasers |

### What is still open, with my position

**The chasers.** Seven rows: the dog that charges her, the guard at a door, the robber in his
alley, and the four who give chase.

- We agree on the pick: they keep today's round reach.
- We differ on told or asked. It is asked, by the entry's own sentence and the board's rule (point
  17). The question blocks only their rows in T3. No step before T3 waits: the row answers which
  ground it is measured on, which the silent rows need anyway.
- What is not in the question: the loose dog, the cyclist and the schoolchildren come down her
  sidewalk and do not follow her, and are on the ground like the rest. The Opus probe has their
  passes. The pigeons and the mouse in the alley are owed theirs.

**Day 14's explosion.**

- It stands on a road of the city (`row.ground([GameEnums.TileType.ROAD])`), so the rule would
  reach it. My plan's text and its table disagreed about it; the table stretched it.
- I take the critique's pick: it keeps today's reach. The catalogue says why: "The radii are sized
  against the screen and not against taste. Outer radius 520 reaches a screen and a half", and the
  screen did not grow.
- It is a noise left as it is, so it goes in the same question as the chasers, as a part of its
  own. The two rows inside the building are not a choice: their map has no streets.

**The number, and who holds it.** Three things, and I hold all three.

- **It is a share, not "a block counts as 8 tiles".** At 1.0 until T3 the flip (G) is not edited;
  at "8 tiles" G has to write 10 and T3 write 8 again, and a forgotten G stretches every noise at
  today's peaks with no check failing. A share also states the rule in the present tense.
- **The stretched ground is exact at a share of 1**, written as
  `N(v) = v − (1 − share) × (the px of block before v)`. Then no second class stands in for it by a
  comparison of two constants, and the game runs the real one from the step that adds it. A map
  with no streets answers a ground with no lattice.
- **It is written in `Tuning` and carried by the lattice**, read by `StreetLattice.of_the_game()`
  as its four numbers are; the arithmetic stays in the ground, which is made from a lattice.
  - The evidence is where maps are made. `CityMap.new()` is called at three places in `src`: the
    generator (`CityMap.new(lattice)`), the map's own twin (`CityMap.new(_lattice, _size)`) and
    the map read back from a save (`CityMap.new(street_lattice, facts["size"])`). Each passes a
    lattice and nothing else. A ground handed in beside it has to be threaded through all three,
    through `CityGenerator.generate()` and through 110 calls in `tests`; one that is missed gives
    a map in plain px with no error.
  - The critique's objection is that the lattice is layout and this is balance. The lattice gains
    one number and one getter and no rule, and `tools/check_lattice_readers.py` keeps it the one
    reader.
  - What I would accept in its place: the root makes the ground and hands it to the map and the
    catalogue, with no default argument anywhere, and a check that the twin and the loaded map
    answer the ground the root made.

**Evenness along a block.** I accept the drift (the man who shouts heard 210 px one way and 262
the other at a block's end). It cannot be taken out of this rule: the px along a street through a
junction are the same px as those across the street that crosses there, so they cannot count
differently. It is told to the player in one line and printed by the cost table.

**How the peaks are set.** The critique is right that neither plan has it. My proposal:

- **A row that stands on streets is set so that its near pass, averaged evenly over a whole
  period (block and box), is today's.** A row whose grounds are a junction or a square alone (the
  protest, the firefight) is set at the box; a row in a park at its own place.
- **What that gives** (`period_peaks.out.txt`, a street running across, the fall at 5.4):

| Row | Today, near and far | Peak set over the block: factor; near in the block, in the box | Set over the period: factor; near in the block, in the box; far in the block, in the box |
|---|---|---|---|
| the man who shouts | 10.9, 0.9 | 0.870; 10.9, 9.1 | 0.891; 11.7, 9.8; 1.1, 0.5 |
| the loudspeaker on its mast | 14.5, 1.3 | 0.874; 14.5, 12.4 | 0.892; 15.4, 13.3; 1.4, 0.6 |
| the curfew's announcement | 73.0, 33.5 | 0.863; 73.0, 66.9 | 0.885; 75.5, 69.3; 35.0, 30.8 |
| the man with the leaf blower | 22.5, −1.6 | 0.857; 22.5, 18.9 | 0.885; 24.1, 20.3; −1.7, −2.1 |
| the man walking his dog | 15.3, 0.0 | 0.846; 15.3, 12.6 | 0.884; 16.5, 13.6; 0.0, 0.0 |
| the schoolchildren | 13.4, 0.0 | 0.843; 13.4, 11.2 | 0.884; 14.4, 12.0; 0.0, 0.0 |

- So the factors come out at about 0.89 where both plans had about 0.86. A pass in a block is 5
  to 8% dearer than today and one in a box 9 to 10% cheaper. The far pass stays within half a
  point of today's, but for the curfew's announcement (35.0 in a block and 30.8 in a box, where it
  is 33.5).
- **What I am not sure of**: the masts. 68% of them stand in a box, so by where they really stand
  a loudspeaker's mean pass is 14.0 where it is 14.5 today. Set at the box alone its factor is
  0.92 and a mast on a street costs 16.8. I would keep the even period for every street row and
  say the masts' figure, since one rule is easier to review than a weight for each row.
- **The roles are read again at these peaks.** A higher peak moves the protest toward the wall
  line of 48 (`EventScheduler.WALL_WORTH_OF_COST`); it is still set by hand first, in T3, from the
  cost table.
- These are start values. The cost table measures (**balance**: a number is measured, never
  derived).

## 3. The steps, with their files

One mechanism a pull request. Each brief reads its file list again from `origin/main`. Every step
before T3 changes nothing in play, and says how that is held.

| | Mechanism | Files | Lands | Held by |
|---|---|---|---|---|
| **N0** | the cost table prints the pass from the far sidewalk (128 px) | `tools/cost_table.gd`, `tests/probes/m174_pass.gd`, `docs/COSTS.md` | today | the other columns unchanged |
| **N1** | the caret asks its field at both projected places | `src/world/excitement_source.gd`, `src/events/simulation/event_excitement.gd`, `src/crowd/crowd_excitement.gd`; `tests/test_excitement_source.gd` | today, once the running work on lanes has left `src/crowd/` | the same numbers as sliding gives, in its suite |
| **N2** | a field is priced through the ground: the ground and its number at a share of 1, the map answers it, the live field, the flock, the mark over her head, the badge, the thoughts' bounds, the dog walker's stop, the patrol car's leaving, the debug outline | `src/noise_ground.gd` (new), `src/ground_shape.gd`, `src/city/street_lattice.gd`, `src/autoload/tuning.gd`, `src/world/world_map.gd`, `src/city/city_map.gd`, `src/events/data/event_def.gd`, `parts/field_spec.gd`, `src/events/simulation/event_instance.gd`, `event_excitement.gd`, `warning_board.gd`, `behaviours/event_flock.gd`, `event_route_walk.gd`, `event_investigation.gd`, `src/ui/danger_edge.gd`, `src/player/hints/seen_things.gd`, `far_sidewalk.gd`, `src/dev/debug_layers.gd`; `tests/test_shapes.gd` and a new suite | after N1, once the running work on lanes has left `street_lattice.gd` | `tools/cost-table.sh --check` reports nothing moved; on a fixture of 10 at a share of 0.8: across a street as plain px, no jump over any line, the outline equal to the distance |
| **N3** | a plan is made with the ground of its map | `src/events/model/event_plan.gd`, `plan_builder.gd` and the callers of `EventPlan.new()` (34 calls in 16 files of `src`) | after N2 | no test changes its answer |
| **N4** | what a day places asks the plan: `denies()` as body or noise, the boxes, the disc tests through the distance, spacing with the routes, the tutorial's street mouth | `event_plan.gd`, `plan_boxes.gd`, `street_invalidation.gd`, `mast_sites.gd`, `event_scheduler.gd`, `street_rules/` (five files), `dawn_phases/` (nine files), `src/routes/seal_planner.gd`, `src/events/simulation/event_director.gd`, `events_ahead.gd`, `nearby_plans.gd`, `src/dev/scene_recipe_runtime.gd`, `dev_rig.gd` | after N3, once the running work on the day's routes has left `src/routes/` | every seed's day is the same (`tests/probes/placement_rows.gd`, `placement_cells.gd`, main beside the branch) |
| **N5** | the contracts ask the ground: the telegraph, the cat's crouch, "created outside its own field", the cost through a row's middle and so its role; silent rows and the kept rows in plain px | `src/events/data/event_def.gd`, `src/autoload/tuning.gd`, `tests/test_events_catalogue.gd`, `test_events_costs.gd` | after N2 | every row's figures as today; on the fixture, the 15 silent rows still load |
| **N6** | the cost table walks a period: the block, the box and the period's mean | `tools/cost_table.gd`, `tests/probes/m174_pass.gd`, `docs/COSTS.md` | after N2 | at a share of 1 the three columns are equal |
| **T3** | noise on the bigger city: the share 0.8, the fall 5.4, the peaks and the telegraphs | `src/autoload/tuning.gd`, `src/events/data/event_catalogue.gd`, `docs/COSTS.md`, `docs/EVENTS.md`, `docs/MECHANICS.md`, `docs/TELEMETRY.md` | as signed, and after the question of the kept reaches is answered | the cost table, the roles, what a day places, all six masts finding a place |

- **N3 and N4 are split** as the critique asks (its point 13), and the contracts are a step of
  their own, as the Opus plan has them.
- **Open in this table**: whether N2 is too large (it could give up the thoughts' bounds and the
  two behaviours to a step of their own), and the file lists of N3 and N4, which I took from my
  plan and have not read again under the rule.

## 4. What I am least sure of

1. The masts, under one rule for the peaks (above).
2. That N4 changes no day. It is reasoned in both plans and run in neither.
3. The share's holder. The count of call sites is evidence, not a proof that the lattice is the
   right home.
