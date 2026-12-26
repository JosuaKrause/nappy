# Round 1, the Fable side: answer to critique-of-fable-by-opus.md, and a joint plan

Read against main at 0978a1d89 (the modelled police car is in the game), the skills **city**,
**crowd-traffic**, **events**, **balance** and **designing-classes**, and the models' own measures on
their branches. Every answer names the code it was checked against. No new probe was run: each
claim below is settled by a line of code, by arithmetic on constants named beside it, or by a probe
already in `probes-fable/` or `probes-opus/`. "Computed" marks arithmetic done here.

Part 1 answers the critique point by point. Part 2 is the joint plan, one line per difference
between design.md and plan-opus.md. Part 3 is the order of pull requests. Part 4 is what goes to the
player.

## 1. The critique, point by point

### 1.1 The amber: conceded that 2.1 s is wrong; held that no amber number moves

**Conceded.** design.md 3.4 puts the car's middle on the box's edge when the amber starts. The code
commits a car earlier: `LaneMover.box_held()` (`src/crowd/lane_mover.gd`) counts a car as in the
box when `distance < CarStrategy.braking_distance(_speed)`, and `distance_to_junction()` is "from
this agent's nose to the near edge of that box". At 130 px/s that is 26.4 px before the box. The
2.1 s goes.

**Held: the amber stays 2.0 s, and plan-opus.md's 2.5 s and the critique's 2.65 s go too.**

- **By the same commit rule the whole-car relation fails on main today**: 26.4 + 192 + 52 = 270.4 px,
  2.08 s (the critique's own first row, and A5 of the Fable critique). A relation in the fairness
  suite that today's game breaks is a new rule, not a restated one, and making it true costs the
  main road's green: 8.07 s to 6.77 s at 2.65 s, a sixth, on the street `references/signals.md`
  calls "a number about capacity as well as about noise".
- **What the amber is for is already held by something else.** `Crowd._give_way_at_junctions()`
  (`src/crowd/crowd.gd`) holds a car when `crossing_is_in_the_box or outranked or red or not
  _can_clear_the_box(...)`, with or without a light. A committed car still in the box when the
  other arm turns green keeps that arm's cars at their line. **crowd-traffic** says of the amber:
  "lengthening it buys her nothing and lengthening the side green buys her everything."
- **The part of it that is about her holds, before and after, and can be stated.** She crosses the
  main road on the side street's green; the cars that do not give way at a crosswalk are the main
  road's, and they cross a box 192 deep both today and at Q (the box is 224 wide and 192 high; the
  main road runs up). The crosswalks over the main road are inside the box (`StreetLayout._street_tile()`
  makes a box tile a crossing where exactly one of its two offsets is road). A crowd car is lethal
  only from its middle forward (`CarStrike.hits()`). So the lethal half of the last committed main
  road car is out of the box after 26.4 + 192 + half its length (computed):

  | | half-length heading up | px | at 130 px/s |
  |---|---|---|---|
  | today | 26 | 244.4 | 1.88 s |
  | Q, real size | 28.5 | 246.9 | 1.90 s |

  Both are under 2.0 s. That relation moves no number and is the one a crossing rests on.
- The side arm's car across the 224 (2.61 s tail and all, the critique's second row) is real, and it
  is the main road's cars that wait for it, by the box rule. Whether that wait shows is a
  measurement: the count of overlapping pairs in a box (the record round-plover) and the stopped
  share on the main road, on main and at the flip, as **balance** asks.

**design.md 3.4 becomes:** the amber stays 2.0 s. `tests/test_tuning_fairness.gd` gains one relation,
worked out from `CarStrategy.braking_distance(CAR_SPEED.x)`, the lattice's box along the main road
and the footprint's half-length (not from a copy of the arithmetic, which is the critique's point
(a) and is taken): the lethal half of the slowest cruising main road car that commits as the amber
begins is out of the box before the side street's green. The flip's pull request measures the
overlapping pairs and the main road's stopped share. If they rise, the measurement goes to the
player with the cost in green beside it.

### 1.2 The horn is measured from the car's middle: conceded

Checked: `Crowd._horn()` sounds when she is ahead of the car's position by up to `agent.speed() *
Tuning.CAR_HORN_TIME`; `CarStrike.hits()` strikes at `CAR_STRIKE_HALF_LENGTH` ahead of the same
point. The warning she gets is the horn's time less half a car's length of travel. design.md's
"1.6 holds the first" is false at real size (1.6 − 44.3 / 130 = 1.26 s against 1.39 s).

Two things the critique does not say, both for the fix:

- **It is short today for a slow car.** At the turn's 60 px/s the warning is 1.6 − 26 / 60 = 1.17 s
  (computed), under the 1.39 s the suite states. The suite checks the constant and not the warning.
- **The event cars already measure from the nose.** `EventCarDriving` warns "past the nose" by
  `_course.speed() * seconds` (`src/events/simulation/behaviours/event_car_driving.gd`, the function
  that reads `spine_half_length()` as `nose`). Measuring the crowd's horn from the nose brings it to
  the contract **crowd-traffic** already words for both.

**design.md 3.5 becomes:**

- the horn is timed from the nose: her distance ahead less the footprint's half-length on the car's
  heading;
- 1.6 s on a road of 64 and 2.2 s on a road of 96 (plan-opus.md's number; the Fable critique
  conceded 2.4 as C11);
- **the time is asked for the road she stands on**, the wider of the two in a junction box. That is
  the contract's own wording ("long enough to walk the whole width of it") and covers the car that
  turns out of a narrow street into a wide one with no rule of its own;
- the watch is derived: the fastest car's travel over the longer horn plus the longest half-length,
  185 × 2.2 + 44.3 = 451 px (computed), checked in the fairness suite from the footprint;
- the fairness suite checks the warning (time from the horn's first frame to the strike box reaching
  her) and not the constant;
- **the side note is right too**: the horn's box is twice the strike's half-width to either side
  (`CAR_STRIKE_HALF_WIDTH * 2.0` in `_horn()`). The joint plan says so: the strike and the caret read
  the footprint's half-width, the horn reads twice it, as today. design.md 4.3's "stay one box" goes.

The fork `horn-on-the-wide-road` goes with it: 2.2 s on the wide road is the least the contract
allows, and one longer horn everywhere is a noise change the player left for later. It is told, not
asked.

### 1.3 The turn's relation at the wrong radius: conceded

Already C2 of the Fable critique. An ellipse of 24 by 16 on the screen bends tightest at 16² / 24 =
10.7 px, and 60² / 10.7 = 338 is over `CAR_BRAKE` 320.

**design.md 4.2 becomes:** the turn is built and checked in the unshortened ground (plan-opus.md 4),
where the same path is an ellipse of 24 by 24.9, its tightest bend 24² / 24.9 = 23.1 px, and the
relation 60² / 23.1 = 156 (computed), under 320. `CAR_TURN_RADIUS_MIN` is 24 there. One thing
plan-opus.md leaves open and the joint plan states (B4 of the Fable critique): the car's speed on the
arc is in the unshortened ground, so at the end of an arc that heads up the screen it is 60 × 0.643 =
38.6 px/s on the screen, and `CarTurn` hands `LaneMover` the screen speed for the lane it joins so
the velocity is continuous, as `references/turns.md` asks.

### 1.4 The dawn reads a disc: conceded, for the rectangle and not for every shape

Already C1 of the Fable critique: `EventPlan.blocking_radius()` is the extent the route rules, the
seal planner and `EventScheduler.blocked_by()` read, and a half diagonal of 45.9 for a van whose
half-depth is 16.2 changes which segments the dawn asks about. design.md 8.3's "its rectangle's half
diagonal" goes, and so does "the route rules ask `BodyStance.of_plan()`, the same stance" in 8.1
(they ask it for the middle only).

**Held, the scope (A8 of the Fable critique).** plan-opus.md moves every reader to the standing
pieces for every shape, so a capsule is no longer read as the disc round it and what the rules
refuse changes for the roadworks, the stall, the scaffolding and the café, none of which changes
size. The player: "the overall placement logic will still stay the same and blocked paths will
still be blocked the same way" (inbox #2336). The need is the new shape.

**design.md 6.1 becomes:** the readers ask the plan one question, how far its body is from a point
(`EventPlan`, one method), and the plan answers from its footprint rectangle where it stands when
its body is a footprint, and from today's disc otherwise. No reader names a shape. The suite of 6.3
gains plan-opus.md's check (the dawn's "shut" agrees with the footprint's under 28 on both sides),
on a street fixture with real sidewalk tiles, since `tests/east_west_street.gd` has none (A6).

### 1.5 The role has no street to ask: conceded

Checked: `EventScheduler._band_offset_of()` is "read here off the def alone because a role is decided
before any tile exists to ask the map about", and `leaves_no_line_along_a_sidewalk()` judges a row
"on the narrowest ground it may be rolled onto". A stance needs a street.

**design.md 6.1 becomes:** where a body stands across a sidewalk and what it leaves on each side is
one function of the row, the lattice and the street's direction, with no tile. `BodyStance` calls it
for the street it stands on; `role_for()` calls it for both directions; `EventDef.validate()` refuses
a row whose two answers differ, since a role cannot be a wall on one kind of street and friction on
the other. It is the same function design.md 6.1 already asks `validate()` to call "on either kind
of street", so the role, the placement and the live body stay one derivation, which is what A7 of
the Fable critique asked of plan-opus.md.

### 1.6 The backing truck: conceded

Checked on `origin/art-brisk-toad-backing-truck`,
`docs/evidence/brisk-toad-blender-backing-truck-2026-12-14/numbers.json`: "on the ground, long, wide
and high" 58.2, 29.8, 34.7, so 110.6 long at 1.9. The row stands `AGAINST_THE_BUILDING` on any
sidewalk tile and its comment says the box end is "buried in the frontage". There is no yard.
design.md's "86 or more" and "inside the yard's opening" go (C10 of the Fable critique).

One number plan-opus.md has wrong on the same vehicle: its width is 29.8 by that file, 56.6 at 1.9,
not the 49.4 (26 × 1.9) both its table and the critique use. The fork is rewritten in part 4.

### 1.7 The 26 scene recipes: conceded

C3 of the Fable critique; 26 files under `scene-recipes/`. They go into the flip. How (A10): the
authored fields are tiles and pixels of the old lattice, and `tools/scene-draft.sh` keeps them, so a
conversion from one lattice to the other comes first (a tile is a block or a street and an offset
in it on both; a road position maps lane line to lane line), then the redraft.

### 1.8 A crowd car already strikes only on the road: conceded

C8 of the Fable critique: `on_the_road := Tile.is_road(...)` and `if not on_the_road: continue`
before the strike and the horn in `Crowd._meet_the_player()`. The sentence and its line in pull
request 7 go.

### 1.9 The smaller points

- **The shared middle tile: conceded, and plan-opus.md's lane-by-tile is not the answer either.**
  `GroundShape.tiles_under()` takes a tile "when the body covers the middle of it", because "a car
  sits on its lane centre, which is a tile centre". On a road of 96 that premise is false for every
  tile: the lanes' lines are 24 and 72 from the curb, the tiles' middles 16, 48 and 80.

  | A standing body covering (px from the curb) | design.md: tiles 2+3 and 3+4 | plan-opus.md: tiles 2 and 4 | By the lanes' lines, 24 and 72 |
  |---|---|---|---|
  | a truck 53.2 wide in the near lane, −2.6 to 50.6 | both lanes shut (it covers 48) | near shut | near shut |
  | the firefight on a crossing, 18 to 78 | both shut | **neither** (16 and 80 are clear) | both shut |
  | a body from 20 to 46 | **neither** | **neither** | near shut |

  The critique's rule is the right one: a lane is shut when the body covers the lane's line. The
  joint plan gives it a mechanism that keeps the crowd's question a lookup: the record a placed body
  writes for the cars is taken at each lane's line (the lattice hands out the points), not at the
  tiles' middles, and a lane keeps one tile to be asked by (plan-opus.md's). On a street running
  across the two are the same points, so nothing changes there. A walker on a crossing is tested
  against the lane's band, 48 wide, not against a tile.
- **"The flip, a change of four numbers": conceded.** It is one number (`ROAD_TILES_UP` 2 to 3) and
  everything only the flip can carry: the third road tile, the three-tile crossings, the bridge and
  the tunnel at 96, the wide scenes at 224, the recipes, the save, the docs. Part 3 moves out of it
  what can go before (the horn's mechanism, the generator's two fixes, the door by band).
- **"Nothing else merges between 1 and 2": conceded.** The split kept the old statics alive for the
  tests through one pull request, and **designing-classes** names "a forwarder kept for an old name
  so callers or tests need not change" as legacy. Its one benefit (the tests untouched prove the
  conversion moved nothing) is small at 6 and 6, where a wrong axis passes either way; what shows a
  wrong axis is the 7-and-6 fixture. One pull request for `src/` and `tests/`, the old names deleted
  in it, the check with no list of exceptions.
- **The footprint at a diagonal heading: conceded** (C2). The unshortened ground is exact at every
  heading; "the ellipse through the two" goes.
- **`market_stall` at 56, 4 and 4: held.** The critique reads `SPREAD` as laid along the street. It is
  the other way: `BodySpec.Lie.SPREAD` is "drawn as a spread across its street", and
  `BodyStance.lies_vertically_at()` answers true on an east-west street, so the spine runs down the
  screen there, across the sidewalk. `probes-fable/bodies_today.out.txt` stood the row through
  `BodyStance` and measured its pieces: "covers 56", on both kinds of street. plan-opus.md's own
  table agrees for the same lie one row down (`construction`, a segment of 8 and a rounding of 24,
  "0 to 64"). It shuts either way; the number in the table stays 4 and 4.
- **The police car is a model in the game: conceded.** `ModelledVehicle`
  (`src/events/simulation/views/modelled_vehicle.gd`) is on main. design.md 5.1 and pull request 9
  start from it.

### 2. What design.md leaves out

- **Pop-in: conceded** (C5), with a tighter number. `Tuning.OUT_OF_SIGHT` is 420 and its own comment
  puts the far corner at "about 410" once the camera's look-ahead is counted, so the margin is 10 px
  and not 53. The joint plan: a vehicle is out of sight at `OUT_OF_SIGHT` plus its drawn half-length
  on its heading (as `EventDef.out_of_sight_beyond()` already adds what a row trails), for the
  crowd's cars and the event vehicles alike, and `tests/test_no_pop_in.gd` runs in each pull request
  that enlarges one.
- **The lethal backing truck: conceded**, and the fix is taken with what it rests on stated. The
  Fable critique raised the refusal (A9) and had no fix. `validate()` asking her nearest approach is
  right only if the field stays where it is: `GroundShape.distance_to_spine()` is "zero anywhere
  inside a rectangle", and a field is priced over that distance, so a body that simply becomes a
  rectangle has its field measured from its edge and every radius reaches further by the body's own
  half extents. That is the noise the player left for later, for every parked vehicle. So:
  - **a vehicle's field keeps its origin and its radii**; only what is solid becomes the footprint.
    The crash already has the two apart (`BodySpec.declared_pieces()`: solid in parts, the field over
    the whole);
  - `validate()` asks, for a footprint body, her nearest approach on the side she walks up to it
    from: half its extent along the street plus her 14. With the measured width, 28.3 + 14 = 42.3 on
    a street running across and 18.2 + 14 = 32.2 on one running up (computed), both under 46. Every
    other row keeps `solid_reach()`, so no other row's check loosens;
  - **told to the player**: on a street running up the truck ends the day 14 px before she touches
    it, where today it is 4.
- **The clips of every vehicle at real size**: two pull requests are making them now, outside this
  plan. Nothing added.

### 3. The two noise numbers: conceded

"The count comes down until it is today's" (4.3) and "the car's outer radius takes the 24 px" (9)
both decide what the player said they would decide. They go.

**What replaces them** uses the lattice as an object: the floor checks of `tests/crowd_rig.gd` and
the traffic's four measurements run on the 7-and-6 fixture as soon as the lanes are the lattice's
(pull request 3), before the flip is built. If a relation fails there, it goes to the player then,
with the two measured floors and the options (the car's field, the count, or the relation restated),
and the flip waits for the answer. The plan picks none.

### 4 and 5. Where the critique agrees with design.md

Nothing to answer. The probe of section 5 is the same run as `probes-fable/route_tree_at_7.out.txt`
(636 failures of `test_route_tree`, one of `test_resistance_reach_narrow`), from the other side.

## 2. The joint plan: one line per difference

"F" is design.md, "O" plan-opus.md. Each line says whose it is and why.

### The city

| Difference | Joint plan |
|---|---|
| The lattice: an object handed in (F) or statics with an axis (O) | F. `StreetLattice` handed to `CityMap` and to the map-less statics, a 7-and-6 fixture from the first pull request. It holds O's `StreetSection` per direction (the bands, the lanes' lines, the curbs) as the value it hands out |
| The first pull request: `src/` then tests (F), or both with more in it (O) | One pull request for `src/` and `tests/`, old names deleted (O's shape), holding the lattice and nothing else (F's "one mechanism"); spans, horn and generator fixes each in their own |
| The route search's cells: bands (F) or two tiles (O) | F, both probes agree. Built in its own pull request, with the flood check on both lattices and `test_route_tree` on the fixture before anything rests on it |
| Alleys and monument footings on an odd street (O only) | O's two fixes, built before the flip and held by the generator's suite on the fixture (which F's lattice makes possible) |
| Readers with no street (F's three rules; O lists five) | F's rules, with `WAY_ACROSS_REACH_BOUND` on the narrower street (C9) |
| What spans a street | Both: the body takes its length from its street. Neither had: the door and the wall stand by band (a hut on each sidewalk's middle, the gate on the road's), three bodies on 224 as on 192, so `positions_across()`'s fourth body and the `== 3` of the wall's guards never arise (A2) |
| The checkpoint's boom: body as long as the road (F) or picture only (O) | F |
| The scene recipes (O only) | O, in the flip; converted lattice to lattice, then redrafted |
| The save: one bump (F) or two (O) | F, at the flip |
| The bridge, the tunnel, `StreetTrees._CURB_OFFSETS` (F only) | F |
| The amber: 2.1 (F), 2.5 (O) | Neither: 2.0, the lethal-half relation in the fairness suite, the box's overlapping pairs measured (1.1) |
| The pictures at 224 | O's list of the closures' pictures (`art/closures/`) with F's table (segments need nothing; wide scenes fitted, then redrawn) |

### The traffic

| Difference | Joint plan |
|---|---|
| A lane: a record with tiles 2+3 and 3+4 (F), or tile 2 and tile 4 (O) | A record from the lattice (F) that keeps one tile to be asked by (O); a standing body shuts a lane when it covers the lane's line, recorded at the lines (1.9) |
| The sidewalk lanes' spread: inner and outer (F) or by offset (O) | F |
| A vehicle's shape by heading: an ellipse between two measures (F) or the unshortened ground (O) | O |
| The footprint table: generated at a model's install (F) or written by hand (O) | F, in O's frame (long and wide in the unshortened ground) |
| The turn: a screen ellipse checked at its smaller half-axis (F), or a circle in the unshortened ground (O) | O, with the speed's conversion at the arc's ends stated (1.3) |
| The horn's time: 1.6 and 2.4 (F), 1.6 and 2.2 (O) | O's 2.2 |
| Whose road the horn is for: the car's, the longer when turning (F); the car's (O) | The road she stands on, the wider in a box |
| Where the horn is measured from (neither) | The nose (1.2); the watch derived, 451 px; the suite checks the warning |
| "A car strikes only on the road" as new (F) | Dropped; it is there |
| The car count if the traffic jams: lowered (F), measured (O) | O: measured and put to the player |
| Pop-in (O, crowd cars) | O's, for every vehicle, the margin from the picture's half-length (section 2) |

### Vehicles and bodies

| Difference | Joint plan |
|---|---|
| Parked bodies: once, at real size (F); first at today's size (O's third) | F. One change of where a van stands, one judged state |
| The dawn's readers: the disc with a half diagonal (F); the pieces, for every shape (O) | The body where it stands, asked through one method of the plan, for footprint bodies; other shapes keep their disc (1.4) |
| The dawn and the street agreeing, as a check (O) | O's check in F's suite, on a fixture with sidewalk tiles in both directions |
| The role: asks the stance (F); not named (O) | One function of row, lattice and direction; both directions must agree on load (1.5) |
| A vehicle's field (neither) | Keeps its origin and radii; only the solid changes (section 2) |
| The list of what blocks a sidewalk: every row (F), twelve (O) | F's list; `market_stall` stays 4 and 4 |
| The vehicles with no measure | The curb-or-middle answer comes from the generated table, per vehicle and direction, and the suite prints it. The models' own files bound three of them: the backing truck 58.2 by 29.8, the riot van 49.9 by 31.0, a moving van 54.5 by 33.9 at today's scale. If those widths are their footprints, the riot van and the moving van stand at the curb on both kinds of street (26.1 and 22.6 left on a street running across, computed), not centered as both plans guess |
| The repair van on a street running across: hole beside it at the curb (F), centered with the site along the street (O) | F |
| A parked van and a junction's corner (F only) | F; told to the player as a change of placement |
| The lethal backing truck (neither) | `validate()` by nearest approach for a footprint body (section 2) |
| The crash's rule | Both: each sidewalk keeps one lane, at least 28 and under 56 (O's bounds), and no strip of 28 across the road (F's) |
| `validate()`, the telegraph, "solid things are solid" (F only) | F: the sentence in **events** and `docs/EVENTS.md` is rewritten in the pull request that changes the bodies |
| The police car | Both out of date: it starts from `ModelledVehicle` on main |
| Noise: what is listed | Both lists: the far lane 24 further and the floor checks (F); the car's inner radius inside its own body, the café's field, the decay per tile (O). Nothing moved |
| The forks' form | F's, the board's |

## 3. The order of pull requests

Ten, each one mechanism; 1 to 5 change nothing she sees but the horn's timing, and each is tested on
the 7-and-6 fixture.

1. **The lattice is one object.** `StreetLattice` with a section per direction, every reader in
   `src/` and `tests/`, the old names deleted, the check. *Sees*: nothing.
2. **A city on an odd street.** The route search's cells as bands, the alley on an even tile of the
   map, the footing within half a tile. *Sees*: nothing. *Holds it*: the generator's, the grid's and
   the route tree's suites on the fixture.
3. **Lanes are the lattice's.** Lane records, inner and outer sidewalk lanes, the cars' record at
   the lanes' lines, the turn in the unshortened ground. *Sees*: nothing. *Measured after it, on the
   fixture*: the noise floor's checks and the traffic, for the player (1, section 3).
4. **What spans a street takes its street's width.** Roadblocks, seals, a closure's barrier, the
   boom; the door and the wall by band. *Sees*: nothing.
5. **The horn is timed from the nose, for the road she stands on.** *Sees*: a horn 26 px of travel
   earlier than today, on every street.
6. **Streets running up are seven tiles.** One number; the third road tile, crossings, bridge and
   tunnel, the wide scenes at 224, the recipes, the save's version 4, the docs; the amber's relation
   and the box's measurement. *Sees*: wide roads, a larger map, the horn 2.2 s on them. *Stays*:
   every vehicle.
7. **The crowd's cars at real size.** The footprint table, the strike and the caret from it, the
   gap, the stop line, the box's room, the margin against pop-in; taxis. *Sees*: real-size traffic.
8. **Parked vehicles block by their footprint.** The rectangle as the solid, the curb-or-middle
   rule, the dawn reading it, the role by direction, the suite, the corner; each model installed at
   1.9. *Sees*: the player's rule.
9. **The event vehicles that drive**, from the police car's `ModelledVehicle`.
10. **The crash and the wrecks**, on both street widths.

The running branches meet it as design.md section 10 says, with #2267 merged.

## 4. For the player

**Asked** (two forks, in the board's form when the plan is written out):

- `vehicles-still-drawn`, as in design.md; both planners pick the drawing at 1.9 until its model is
  installed.
- `backing-truck-across`, rewritten with the measured truck. It is 110.6 long. Its tail stands
  against a house wall; there is no yard.
  - **Option 1, across the sidewalk on every street** (plan-opus.md's pick): on a street running
    across the screen it reaches 7 px into the road and cars pass; on one running up it reaches 47 px
    into the road, over the near lane's line, so that lane has no cars from one junction to the next.
  - **Option 2, along the street like every other parked vehicle**: no lane is touched; the picture
    is a truck at the curb and no longer one backing in.
  - **Option 3, across the sidewalk, and only on streets running across the screen**: the picture
    and its lesson stay and no lane is shut; the row stands on half the streets it does today.
  - **Fable's pick: option 3.** It is the one that changes neither the traffic nor what the truck is.

**Told, not asked**: saved runs are dropped when the streets change; for one pull request small
cars drive on the wide roads; the main road is quieter on its sidewalks until the noise pass; every
horn is timed from the car's nose, and on the wide roads it is 2.2 s because the contract asks it; a
parked van keeps half its length from a junction's corner; the backing truck ends the day a little
further from its metal on streets running up (if it stands there at all).

**Only if a measurement asks**: the noise floor on the 7-and-6 fixture (section 3), and the junction
boxes at the flip (1.1).
