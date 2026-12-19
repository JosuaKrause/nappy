# The shape of a noise's reach: the joint plan

For the queue entry azure-elk, "the timings and the noise scale with the city", its item "a noise
carries along its street". Joined from the two planners' plans, a Fable planner's and an Opus planner's,
and signed by both. The plans, the critiques, the discussion and the probes are in
`docs/evidence/azure-elk-the-shape-of-a-noise-2026-12-19/` (its README says what each is); what was
decided and set aside is the record `tools/decisions.sh azure-elk` finds.

**Where the numbers come from.** Arithmetic and two Godot probes, all in the evidence folder:
`opus/noise.py` copies the game's curve and the cost table's pass from `docs/COSTS.md`; `fable-joint/`
has the peaks, `fable-r3/` a reach in px and who reads one, `opus-r2/` the probes. All peaks are
start values: T3 sets each from the real cost table (**balance**: a number is measured, never
derived).

**Words.** A **row** is one entry of the event catalogue. A **noise** is a row's field of
excitement, what raises the baby's bar near it. A **junction box** is the rectangle where two
streets cross, its four sidewalk corners included. A **period** is one block and one box along a
street: on blocks of 10 tiles, 544 px along a street running across the screen, 512 px along one
running up. A **pass** is what walking past a thing costs, in points of the bar's 100: **near** at
20 px on her own sidewalk, **far** from the middle of the far sidewalk (128 px). The **fall** is
what walking takes off the bar each second (6.0 today, 5.4 in the signed plan,
`docs/todo/2026-12-14-sandy-penguin/plan.md`). **T3** is that plan's pull request for noise, **G**
its flip to blocks of 10. The **wall line** is 48: a row whose cost through its middle reaches it
is a wall and is taken off every route (`EventScheduler.WALL_WORTH_OF_COST`).

## 1. The rule

**A noise is priced by a distance between two places. On each axis apart, a px inside a block
counts as the share and a px inside a street's width counts as 1.**

    N(v) = v − (1 − share) × (the px of block before v)        on each axis
    g = ( Nx(her.x) − Nx(it.x),  Ny(her.y) − Ny(it.y) )
    distance = |g|                       standing; from the nearest point of its body
    distance = |g| − e (g · heading)     moving; e from its speed, as today

- The share is `Tuning.NOISE_BLOCK_SHARE` (new): **1.0 until T3, then 0.8**. At 1.0 `N(v)` is `v`
  exactly, so the game runs the real arithmetic from the step that adds it and nothing moves.
- The radii in the catalogue keep their values and are read in these px.

The man who shouts (reach 210) on blocks of 10 at a share of 0.8:

| Where he stands on his sidewalk | Heard one way along | The other way | Across |
|---|---|---|---|
| middle of a block | 242 px | 242 px | 210 px, as today |
| at a block's end, a junction beyond | 262 | 210 | 210 |
| middle of a junction box | 234 | 234 | 210, across both streets |
| today, anywhere | 210 | 210 | 210 |

- **At a corner, in a park, on a square**: the same rule, no special case and no fade. A street a
  calm area absorbed still counts as a street; `docs/EVENTS.md` says so and a check pins it.
- **Nothing can jump**: `N` is continuous with a slope of 0.8 or 1.
- **Its price, accepted**: a standing thing's reach along drifts by where in the block it stands,
  and the quiet stretch of a period on her own sidewalk grows from 28 px to 62 px along a street
  running across (0.30 s of walking to 0.67 s).
- **A long body not lying along an axis of the screen** is measured from its nearest point in
  plain px, as today: exact for a body along an axis, a close bound otherwise, and it cannot
  jump. The catalogue has none today: 145 long noisy bodies stood at 15 dawns, none off an axis.

## 2. Who holds it, who asks it

- **The number** is written in `Tuning` and carried by `StreetLattice` as its fifth number, read
  by `StreetLattice.of_the_game()` as its four are. The constructor takes it with no default:
  few calls make a lattice (one in `src`, six in five files of `tests`), and a default would give
  a suite plain px unseen.
- **The object**, `FieldDistance` (new, data layer, `src/field_distance.gd`): `between(from, to)`
  answers `g`; `box_round(at, reach)` the px box of every point within `reach` of `at`;
  `furthest(reach)` the most px `reach` covers along a street, from anywhere; `bound(reach)`,
  `reach / share`, the most px it covers in any direction; `place(from, g)` the px point at `g`.
  The two are one number up to a reach of 256. Past it each axis stretches on its own: the
  firefight's field (380) gets 444 px along a street and 470 px on a diagonal, and `bound()`
  answers 475. Two kinds: `PlainFieldDistance` and `LatticeFieldDistance`.
- **Who makes it**: the lattice makes one and holds it (`StreetLattice.field_distance()`). It is
  made from the lattice's numbers, never from the lattice: two counted objects that hold each other
  are never freed. The map answers it (`WorldMap.field_distance()`, beside `lattice()`), in one
  method of the base class: its lattice's where `lattice()` answers one, plain px where it answers
  none (the building, a rig's open ground). No map overrides it, so none can forget to.
- **Who picks plain or stretched: the row.** `EventDef.measured_by(distance)` answers plain px
  for a row with no noise, a row that chases her (`EventDef.pursues()`) and day 14's explosion
  (`EventDef.comes_all_at_once()`, so no row is named by its id), and the distance it was handed
  for every other row. A body, a catch and a hold never ask.
- **Three kinds of reader, one rule each:**
  1. **A verdict about a place** (is she charged, is this tile denied, does this field reach
     that ground) asks the map's distance, handed in as an argument **with no default**. In
     `room_around()` it stands before `boxes`, which has one. An object that has no map and asks a
     verdict is handed the distance where it is made (`DayEvents`) or asked (`WalkEvents`).
  2. **A filter before a verdict** (a box, a skip of far sources, an order) asks `bound()` of
     the row's reach, on the distance of the lattice the row was built with. It is never narrower,
     in any direction, than any map of the run gives. The row answers it in px, by one method for
     each reach a filter needs (heard, the field's whole extent, the line's, the rate that spoils a
     park), each through `measured_by()`; no filter takes a reach and stretches it itself.
  3. **A contract checked on load**, which has no map and no place, asks the row too: `furthest()`
     where she walks a street (out of a noise, or toward a thing coming down it), `bound()` where
     it holds a straight distance in any direction.
- **Four rules for a verdict:**
  - **A disc stays a disc.** The mark over her head, the dog walker's stop and the patrol car's
    leaving measure from the thing's middle: `between(it, her).length()` against the number each
    has today, by the distance its row picks. None asks the field's own shape (a long body's
    nearest point, the ellipse ahead of a thing that moves).
  - **A box that decides is no filter.** Where a box's answer refuses or withholds something,
    it is `box_round()` round where the thing stands and round each corner of its beat.
  - **A rect test keeps today's edges** (`Rect2.has_point()` counts the near edge and not the far
    one). A box that merely meets the rect answers otherwise at 931 of a city's places for the
    ice cream truck (240 px), since a tile's middle lies exactly on the edge.
  - **A gap in px and a reach are added and compared as one number** (a door's 176 px and the
    field, the patrol car's body and its reach, half a tile round her start): exact at a share
    of 1. At 0.8 it holds a mast at most 12 px further from a door along a block than the gap
    alone would.

## 3. Every reader

| Reader | Kind | Asks | Step |
|---|---|---|---|
| Her meter, the glow round a thing, her thoughts' loudest thing, the run log's "in its field" (`EventInstance.field_at()`, `field_reaches()`, `loudest_at()`); the pigeons, each bird a point | verdict | `between()`, through the one field arithmetic in `GroundShape` | N2 |
| The mark over her head (`WarningBoard`); the dog walker's stop inside his noise (`EventRouteWalk`); the patrol car, quiet until it has left her (`EventInvestigation`) | verdict | a disc round its middle, plain for what waits to chase her | N2 |
| The stretch of far sidewalk her thought of crossing needs open and quiet (`SeenThings._crossing_answers()`, `FarSidewalk`) | verdict | the extent along the street of `box_round()` at the thing's place | N2 |
| The caret that foretells her bar (`ExcitementSource._sample_expected_landed()`) | verdict | the field at **both projected places** each sample; today it holds the thing still and slides her | N1 |
| The debug view's fields layer (`DebugLayers`) | verdict | the outline through `place()` | N2 |
| The skip of far sources (`EventDef.silent_beyond()`); the caret's own skip (`EventExcitement._projection_reach()`); the badge at the screen's edge (`DangerEdge` fills `BadgeModel`'s gap to the field's edge, used for order) | filter | the row's `bound()` | N2 |
| The crowd (`CrowdExcitement`) | none | plain px; `GroundShape.eccentric_distance()` keeps its three arguments | N1 (one override) |
| What a row denies to a route's line (`EventPlan.denies()`, `is_loud_on()`; the rules of `street_rules/`) | verdict | the body in plain px **or** the loud reach by the distance; the pair is the plan's, and no caller passes a reach | N3 |
| Whether a row touches a sidewalk or a street the rules then ask about whole (`EventPlan.reach_touches()`) | verdict | `box_round()` at its place: a row let in is refused wherever the others already close that ground | N3 |
| Which sidewalks to ask (`EventPlan.reach_box()`); `RouteGroundRule`'s own box of tiles | filter | the row's `bound()` | N3 |
| The ground a field may not reach: unused calm (`EventPlan.reaches()`), a spoiled park (`spoils()`), a door's gap (`DoorClearanceRule`), a mast against a calm lot and a door (`MastSites`, `DawnMasts`, `DawnAmbient`), the field a row that ends the day keeps clear (`StreetInvalidation.room_around()`, `EventDirector`), the park cordon's and her walk's clear ground (`EventPlan.clearance()`, a number today: whether a point stands clear of the body and the catch in plain px, and of the field by the distance), the ground round where she steps out that no row that ends the day is offered (`EventScheduler.clearance_around_her()`, asked by `street_ground()`, `LocationFit`, `RuledRoadblockGround` and `ResistanceDirector`), the tutorial's street mouth (`SealPlanner._seal_a_named_mouth()`) | verdict | the distance: a disc test by `between()`, a rect test by `box_round()` | N4 |
| `PlanBoxes`, `NearbyPlans`, the roadblock's spacing (`RuledRoadblockGround`); how many spoilers a park takes and which (`DawnSpoilers._denial_radius()`); where the developer's rig stands her off a thing (`DevRig.first_event_position()`) | filter | the row's `bound()` | N4 |
| Spacing between two pictures (`EVENT_SPACING_ANY`, `EVENT_SPACING_SAME`, `EventPlan.gap_to()`) | none | plain px: a picture's room, not a noise | |
| The telegraph (`EventDef.minimum_telegraph()`), when a thing warned of first can reach her (`_time_to_reach_from()`), the cat's crouch (`nearest_crouch()`), "created outside its own field", the cost through a row's middle and so its role | contract | the row's `furthest()`; where the core ends the day, the stretched edge less a **plain** core; the cost on the dearest line | N5 |
| That a thing put in the world as she nears it is outside its own field: `Tuning.EVENT_STREAM_RADIUS` (900 px), which `tests/test_event_manager.gd` holds against the widest field | contract | the row's `bound()`; at 0.8 the widest is 685 px, ahead of the fire engine | N5 |
| The far lane (32 px), the same 32 px a tutorial street's mouth is sealed within (`SealPlanner._is_left_out_of_a_mouth()`) and the way across (112 px) | none | unchanged: all lie across a street, where a px counts 1 | |
| A car's gap to her (`EventCarDriving.gap_to_her()`) | none | a body's gap, plain px | |

## 4. The numbers

**The figures come from `docs/COSTS.md`, and T3 takes every peak from it and from nowhere else.**
The cost table gives the curfew's announcement 54.6 near and 23.3 far, the loudspeaker 14.4 and
1.2, the man who shouts 11.0 and 1.0, the man walking his dog 15.3 and 0, and the protest 26.0
and 13.7, the far figure being the column of the middle of the far sidewalk. Two rows change in
loudness as they last (`FieldSpec.swelling_by()`): the curfew's announcement fades to a fifth of
itself over its 26 s, and the protest grows to 1.9 times itself over its 150 s (the pigeon
flock, which no street row below covers, fades to 0.4).

**What the table measures.** `M174Pass._pass_net()` steps the row through its telegraph, 0.05 s
and a phase of the pulse, then walks her in from `LEAD` (500 px) at 92 px/s, so she is closest
about 5.4 s after that: the figure is read some seconds into the row's life, not at its start.
For the curfew that is about 8 s of its 26, a factor of about 0.75 of its peak (the swell is
`lerpf(1.0, swell, age / lasts)`), and for the protest 5 to 10 s of its 150, a factor of about
1.03 to 1.06. **For a row that changes in loudness T3 sets the peak, the value at age 0, so that
the pass read as the table reads it is the figure above**: it runs `M174Pass` itself with the new
peak and never divides by a factor by hand, and its description says for each such row the age
of the closest approach and the factor there. The factors and the derived columns of the table
below are not yet re-measured against the cost table's figures; T3 measures them again, and what an
earlier figure said is the record T3 writes.

**A street row's peak is set so that its near pass, averaged evenly over a whole period on a
street across and on one up, is today's.** A row the catalogue
never stands in a box (the café tables, the market stall, the ice cream truck, the food cart, the
truck backing in, the poster crew) is set over the block; the protest and the firefight at the
box; the street musician on a block's own ground.

| Row (the cost table's near, far) | Factor | Near: in a block, in a box, by where it stands | Far, by where it stands | Through its middle |
|---|---|---|---|---|
| the curfew's announcement (54.6, 23.3) | not yet re-measured | not yet re-measured | not yet re-measured | a wall already |
| the loudspeaker on its mast (14.4, 1.2) | 0.891, not yet re-measured | 15.4, 13.2, 13.9, not yet re-measured | 0.8, not yet re-measured | 40.8 |
| the man who shouts (11.0, 1.0) | 0.889, not yet re-measured | 11.6, 9.7, 10.6, not yet re-measured | 0.7, not yet re-measured | 40.7 |
| the man walking his dog (15.3, 0) | 0.882 | 16.4, 13.6, 15.3 | 0 | **46.8** |
| the protest (26.0, 13.7) | not yet re-measured | not yet re-measured | not yet re-measured | **46.6** at its start |

- **By where it stands** (the third figure) a loudspeaker or the curfew costs at most 4% under
  today's: most masts stand in a box (164 of 240 on blocks of 8, 87 of 144 on blocks of 10).
- **The protest** set at its box is 49.0 through its middle, over the wall line, so it is set by
  hand, as the signed plan sets it first, at a factor T3 measures again. **That line is read at the protest's start**:
  `EventDef.walk_through_cost()` integrates the field at its start, before the swell, and the
  protest ends 1.9 times as loud, so through its middle it is far over the line by the time it
  has grown. The
  line the protest is set by is where one hears it through a wall: T3 asks it knowing that the
  row grows, says in its description what a pass costs at the start and at the end of the
  150 s, and pins the role (a row friction at its start that is a wall at its end) by name in
  `tests/test_events_catalogue.gd`, so that a later peak is not set by the start alone.
- **The man walking his dog keeps 0.882**, 1.2 under the wall line. His cost reaches 48.0
  at a factor of 0.899. 46.8 is read on the dearest line there is, one lying whole inside a
  block; on a period's mean line he costs 42.8, where he costs 42.7 today. **T3 pins his
  role by name**, as `tests/test_events_catalogue.gd` pins the protest's; if the measured table
  puts him at 48 or over, his peak comes down until he is 1.0 under, and his pass is told.
- **Telegraphs**: sixteen rows warn for longer than today, the firefight 6.5 s to 7.70; the truck
  backing in owes 3.76 s, since its core is plain.
- **Loud reaches** stay inside their limits: the food cart 29.2 px (far lane 32), the man
  walking his dog 97.3 and the schoolchildren 108.2 (way across 112), also in a box.
- **The cyclist**: a suite pins his full pass at 16.0; a factor of 0.841 keeps it.
- **The loose dog** needs no special cut: 25.3 a second against the line of 28.3.
- **The leaf blower** stays a wall: 54.2.

## 5. What she learns

> "He's loud all down the block. Cross the street and you're mostly past it."

No new cue. The glow and the caret read the same distance as the meter.

## 6. The steps

One mechanism a pull request, one fresh builder each. Each brief reads its file list again from
`origin/main`. **Pull request #2341 (men pop out of a vehicle) is parked until step J of the
golden-pelican plan and no step here waits for it.** It writes `event_excitement.gd`,
`event_instance.gd`, `warning_board.gd`, `test_excitement_source.gd`, `test_events_catalogue.gd` and
`event_catalogue.gd`, which these steps change too, and it takes them in with its own merge of
`main` when it is picked up. **Every step before T3 changes nothing in play, on today's streets or after G.**
N0 to N7 are built on today's blocks of 8; only T3 waits for the bigger city.

**N0, the cost table prints the pass from the far sidewalk.** Tools.
- Files: `tools/cost_table.gd`, `tests/probes/m174_pass.gd`, `docs/COSTS.md`.
- A column at the middle of the far sidewalk, its distance asked of the lattice.
- Waits for nothing. Check: `tools/cost-table.sh --check` names the new column and no other.

**N1, the caret asks its field at both projected places.** World and simulation.
- Files: `src/world/excitement_source.gd`, `src/events/simulation/event_excitement.gd`,
  `src/crowd/crowd_excitement.gd` (its override takes the new arguments and still slides);
  `tests/test_excitement_source.gd`, `tests/test_prediction_reuse.gd`,
  `tests/fixtures/prediction_reference.gd`.
- Waits for nothing.
- Check: the reuse suite gives the numbers sliding gives, to a float's rounding. Must not
  change: the wall's question, already asked between the two projected places.

**N2, a field is priced by the distance its map answers, at a share of 1.0.** Data, with the
map's one method in the model.
- New: `src/field_distance.gd` and its two kinds; a suite of its own.
- Changed: `src/autoload/tuning.gd`, `src/city/street_lattice.gd`, `src/world/world_map.gd`,
  `src/ground_shape.gd`, `src/events/data/event_def.gd` (`measured_by()`, `silent_beyond()`),
  `src/events/simulation/event_instance.gd`, `event_excitement.gd`, `warning_board.gd`,
  `behaviours/event_behaviours.gd` (it hands the distance to what it makes, which has no map),
  `event_route_walk.gd`, `event_investigation.gd`,
  `src/player/hints/far_sidewalk.gd`, `seen_things.gd`,
  `src/ui/danger_edge.gd`, `src/dev/debug_layers.gd`, `tools/check_lattice_readers.py` (a fifth
  name) and its test, `tools/layer_map.py` (the new file's line), `tests/lattices.gd` (a fixture of
  10 at 0.8), `tests/test_street_lattice.gd`, `tests/test_shapes.gd`, and every other suite that
  calls `StreetLattice.new()` (`test_generator.gd`, `test_her_way.gd`, `test_open_street.gd`,
  `test_reachability_grid.gd`; the lanes' branch and #2385 add more); `docs/EVENTS.md` ("The emission
  model"), `docs/ARCHITECTURE.md` (the lattice's numbers); `tools/cost_table.gd`, `docs/COSTS.md` (the sentence is generated into it, and
  `tools/cost-table.sh --check` fails a change of the generator that does not regenerate it) and
  `tests/test_events_costs.gd` (below).
- **The far column follows the street.** The sentence that `tools/cost_table.gd` prints under the
  table, that a change to how far a noise reaches "shows in this column alone", is not true: the
  offset is the lattice's own (`M174Pass.far_sidewalk_offset()`), so the column moves when a
  street's width does, and a change to a noise's reach moves the near columns as well. N2 says
  so in the sentence: the column is what a pass from the far sidewalk costs, a change of a
  noise's reach shows in it beside the near columns, and a change of a street's width moves it
  through the lattice's offset (whether the near columns move with the width too is what the
  table shows once N2 prices a field by the map's distance, and the sentence says no more than
  that), and a test in
  `tests/test_events_costs.gd` holds that the far offset follows a street's width: two lattices
  whose streets differ in width give offsets that differ as the distance between the two
  sidewalks' middles does.
- Waits for N1; the
  branch `feature-golden-pelican-lanes-and-turns` (`tuning.gd`, `street_lattice.gd`,
  `ground_shape.gd`, `world_map.gd`, `layer_map.py`, `test_street_lattice.gd`). It meets #2405
  (one object owns a front's grid) in `layer_map.py` and #2385 (street picks tried the wrong way
  round) in `tests/test_far_sidewalk.gd`.
- Checks: `tools/cost-table.sh --check` reports nothing moved; the frame's cost is measured. On
  the fixture: across a street the distance is plain px; no jump over any line of the lattice;
  the outline equals the distance; a row with no noise, a row that chases and a map with no
  streets answer plain px; the far sidewalk's stretch is the box's extent along the street. No
  lattice leaks at exit.
- **A check of each disc at 1.0**: the dog walker still stands to look with her 110 px ahead of
  him (his disc is 105, his field's own shape 112); the patrol car has not left her 180 px behind
  it (206; 161); no mark shows 378 px along the firefight's body from its middle (374; 380).
- **For every suite at 0.8, in this step and after**: its rows are drafted on the fixture's
  lattice. A row of the shipped catalogue carries the game's bound, so its filters would drop what
  the fixture's map keeps.
- Must not change: the crowd's fields; every body, catch and hold.

**N3, what a row denies to a route's line is its body or its noise.** Model.
- `EventPlan.denies(at, distance)` and `is_loud_on(ground, distance)`: the body in plain px, or
  the loud reach (the whole field where the row ends the day) by `row.measured_by(distance)`; a
  beat over its corners, as today. `reach_touches(rect, distance)` and `reach_box()` lose their
  reach: the first asks `box_round()`, with today's edges, the second grows by the row's
  `bound()`, and `RouteGroundRule` takes its own box of tiles from it. The sidewalk rule's wider
  test (a body and hers) hands both her body's radius, which widens the body's part alone. A
  cache key may hold the row's reach (`RouteLineGround`). `EventDef.line_reach()` stays for the
  far lane and the way across.
- Files: `src/events/model/event_plan.gd`, `street_invalidation.gd` (it makes the rules and
  hands `QuietGroundRule` the map's distance), `street_rules/route_ground_rule.gd`,
  `route_line_ground.gd`, `route_sidewalk_rule.gd`, `pacing_opening_rule.gd`,
  `quiet_ground_rule.gd`, `src/events/data/event_def.gd`; their suites.
- Waits for N2. It meets #2385 in `tests/test_route_rules.gd`.
- Checks: every seed's day is the same (`tests/probes/placement_rows.gd`, `placement_cells.gd`,
  main beside the branch). On the fixture: from a row loud to 100 px, a tile 120 px along its
  block is denied and one 120 px across its street is not; it touches a sidewalk 120 px along its
  block and not one 120 px across; a barricade denies its 62 px both ways.

**N4, the ground a field may not reach is asked of the distance.** Model.
- `EventPlan.reaches(rect, distance)` and `spoils(ground, distance)`. `clearance()` answers a
  number of px today, and one number cannot hold a body in px and a field by the distance: it
  becomes a question about a point (the point, her reach, the distance), and
  `WalkEvents.is_clear_at()` asks it in place of the number it keeps for each plan.
- `DoorClearanceRule.clear_of_the_doors()` takes the row and the distance in place of a reach.
- `holds_in_its_field(other, distance)` (new) in place of `gap_to(other) <
  field_reach()` at its four callers: the two routes' corners are mapped by `between()` and the
  nearest is taken there, exact for a leg along a street. `gap_to()` stays in plain px for the
  two spacings.
- `EventScheduler.clearance_around_her()` becomes a question about a place: her body and the row's
  in plain px, or the field of a row that ends the day by the distance, half a tile on each as
  today. Left in px, T3 would offer the firefight ground 390 px from her door along a block, with
  the mark over her head reaching 438 px: it would show on her first frame, which the player
  refused (PLAYTEST-94 9).
- **`field_reach()`, `line_reach()` and `heard_within()` leave `EventPlan`.** Until T3 a reach and
  a px are one number, so comparing the two passes every suite and is wrong along a street
  afterwards. A caller in `src` asks a verdict, `reach_box()` or the plan's one bound in px (its
  field's); the developer's rig, which stands her off by the heard reach, asks the row's. A
  suite asks the row (`plan.row()`): 27 calls in nine suites, 5 in four probes.
- Files: `event_plan.gd`, `street_invalidation.gd`, `plan_boxes.gd`, `mast_sites.gd`,
  `event_scheduler.gd`, `location_fit.gd`, `plan_builder.gd` (it calls the room it is handed),
  `dawn_context.gd` (it makes `DayEvents`), `day_events.gd`, `walk_events.gd`,
  `street_rules/unused_calm_rule.gd`,
  `door_clearance_rule.gd`, `dawn_phases/dawn_masts.gd`, `dawn_ambient.gd`, `dawn_spoilers.gd`,
  `ruled_roadblock_ground.gd`, `src/routes/seal_planner.gd`, `src/resistance/park_cordon.gd`,
  `resistance_director.gd`, `src/events/simulation/event_director.gd`, `nearby_plans.gd`,
  `src/dev/scene_recipe_runtime.gd`, `dev_rig.gd`; their suites; `docs/EVENTS.md` (her start).
- Waits for N3 (two files shared). It meets #2385 in `tests/test_event_director.gd` and
  `test_plan_builder.gd`, and #2402 (duplicate tests merged) in `test_park_cordon_ground.gd`.
- Checks: the two placement probes as in N3. On the fixture at 0.8: all six masts find a place
  (a probe: 12 of 12 cities of blocks of 10, 284 places or more);
  a field of 100 px reaches a calm lot 120 px along its block and not one 120 px across a
  street; a row in the building keeps its plain clearance.

**N5, the contracts ask the row.** Data.
- `furthest()`: the telegraph, when a thing warned of first can reach her, the cat's crouch,
  "created outside its own field", and the cost through a row's middle on the dearest line (over
  both kinds of street). `bound()`: the stream radius against the widest field.
- Files: `src/events/data/event_def.gd`, `src/autoload/tuning.gd`,
  `tests/test_events_catalogue.gd`, `tests/test_events_costs.gd`, `tests/test_event_manager.gd`.
- Waits for N3 (`event_def.gd`); beside N4, which it meets
  in `test_event_manager.gd`.
- Checks: every row's figures as today. Rows drafted on the fixture at 0.8, one of each kind: a
  row with a noise owes the stretched telegraph, one whose core ends the day the stretched edge
  less its plain core, and a row with no noise or one that chases what it owes today. (A whole
  catalogue cannot be built at 0.8 before T3: sixteen rows would be refused on load.)

**N6, the cost table walks a period.** Tools.
- The pass is measured on a map that answers the game's distance, at 16 places of a period on a
  street across and on one up, and the table prints the mean, the least and the most.
- Files: `tools/cost_table.gd`, `tests/probes/m174_pass.gd`, `docs/COSTS.md`.
- Waits for N0 and N2. Check: at a share of 1.0 the mean is today's figure and the least and the
  most equal it. Its running time is measured.

**N7, a reach is read only where a list says.** Tools.
- `tools/check_reach_readers.py` (new, modelled on `tools/check_lattice_readers.py`, run by
  `tools/lint.sh`): under `src/`, a call of `heard_within()`, `field_reach()`, `line_reach()`,
  `loud_within()` or `reach_above()` fails outside `src/events/data/` and the files it lists, each
  with its reason
  (a disc kept, a bound, a cache key, a reach across a street). A listed file that calls none
  fails too; a checkout with no game code passes, since the lint's own tests run on one. Its message
  names the verdicts and the row's bounds in px.
- Why: N4 shuts one door of three. Ten files under `src` read a reach through a plan today and
  sixteen through the row or the live event, the three discs of N2 among them.
- Files: the check and its test, and every place that names `tools/check_lattice_readers.py` as one
  of the lint's checks: `tools/lint.sh`, `pycheck.sh`, `test_cli_help.py`, `test_cli_help.sh`,
  `test_prune_merged.py` (the last two copy the lint's checks into a scratch tree), `pyproject.toml`,
  and the skills **using-tools** (the catalogue of tools) and **python-tooling**.
- Waits for N4; beside N5, which changes nothing under `src/` that the check reads. It meets #2385
  in `pycheck.sh`, `test_cli_help.py` and **using-tools**.
- Check: the tree passes; a copy with `at.distance_to(x) < row.heard_within()` in an unlisted
  file fails.

**G**, as signed. It does not touch the share.

**T3, noise on the bigger city.** Balance.
- The share 0.8, the fall 5.4, the peaks of section 4 taken from `docs/COSTS.md` and measured row by
  row (a row that fades or swells, the curfew's announcement and the protest, at the age its
  description names), the sixteen telegraphs, the dog walker's role pinned.
- Files: `src/autoload/tuning.gd`, `src/events/data/event_catalogue.gd`,
  `tests/test_events_catalogue.gd`, `docs/COSTS.md`, `docs/EVENTS.md`, `docs/MECHANICS.md`.
- Waits for N0 to N7, the signed plan's order (after K, T2 and T4).
- Checks: the cost table, both passes of every row beside today's; no row changes its role; no
  loud reach crosses 32 or 112 px; all six masts find a place; no mark shows over her where she
  steps out; what a day places is measured beside main's. Must not change: any radius in the
  catalogue, what chases her, the explosion.

## 7. Weighed and set aside

- **Two factors read where the thing stands, with a fade**: at a junction box the man walking
  his dog is loud to 117 px against the 112 px way across.
- **A block counts as 8 tiles**: the constant would go 8, 10, 8 across G and T3.
- **The signed plan's split** (14 rows 6/5 all round): the curfew's far pass goes 23.3 to about 32.7 (the ratio of 47.0 to 33.5 that the split gave, applied to the cost table's far figure; not re-measured).
- **Circles kept**: near passes cost up to 4 points more.
- **A share of 0.7**, to close the longer quiet stretch: it overfills the streets running up.
- **Stretching what chases her**: the signed plan ties a chase to the screen and a person's time.
- **A drawn edge for a noise**: the ring the skill **cues** refuses.
- **Peaks weighted by where a row stands**: a mast on a street would cost 16.1, 11% over today,
  and every peak would hang on a count of placements.
- **0.85 for the man walking his dog**: 3.4 of room, and a pass of 14.3 where it is 15.3.
- **A plan handed its distance when it is made**: 387 calls make a plan, most of which never ask
  a reach; 76 calls ask the questions that do.
- **A plan asking its row's own lattice**: the building stands the mouse of the alley and the
  fire with the city's rows, so a row cannot know its map.

## 8. Told to the player, built on the pick

**No question blocks a step.** The player's words leave two choices open. Both are built on the
pick below and told as open to their overturn, in T3's description and in the entry's "Proposed,
not asked for"; neither goes on the board.

### Crossing the street (noise-over-the-road)

- **The choice:** should crossing the street take her further out of a noise than it does today?
- **Your words:** "We can make the noise not travel as far over the street" (inbox #2389 in jolly-otter); "all obstacles should be routable around by eg crossing to the other side of the street" (PLAYTEST-69).
- **As today:** noise stretches along the longer blocks and keeps its reach across. From the far sidewalk the man who shouts on his beat costs about 1 point of the bar's 100, the curfew's loudspeaker 32.
- **The other answer, a road that swallows noise** (a px of road counts half again): from over there the man who shouts is a rest (the bar falls 4), the curfew costs 13, the protest 4 where it costs 11.
- **What it costs:** crossing then answers nearly everything, so the loud things that make her pick another street stop doing so.
- **Later:** either is one number, with the peaks of what drives on the road measured again.
- **Pick:** as today. The streets running up the screen get one tile wider with the bigger city, so some of the other answer can be felt in play.

### What chases her (chases-on-longer-blocks)

- **The choice:** should the things that chase her be heard further along the longer blocks, like every other noise?
- **What chases her:** seven things come after her: the dog that charges, the guard at a door, the robber waiting in his alley, and the four who give chase. Each warns her inside one round distance, and the man notices her inside that same distance.
- **Your words:** the question you answered named "what runs at her or chases her, the pigeons and the last day's explosion" among what would keep its reach, and you answered "Let's shape the influence of the noise in the way that suits the game" (inbox #2389 in jolly-otter). Reading a kept reach as such a shape is the filer's reading.
- **As today:** a chase plays exactly as it does now. These, and the explosion of the last day, whose reach is sized to a screen and a half, are then the only noises that do not fill a longer block.
- **The other answer, further along the block:** she is warned earlier along a street. The warning and the distance at which he notices her come apart: the robber would be felt from 306 px along his alley where it is 245, and still notice her where he does today. Each chase is measured and tuned again; no figures exist yet.
- **Pick:** as today.

**Told:**
1. Crossing the street gets her as far out of a noise as today.
2. What chases her, and the explosion of the last day, keep their round reach.
3. Peaks come down by about a ninth, because a block takes longer to walk.
4. Sixteen things warn for longer, the firefight by 1.2 s.
5. The quiet between two noises along a street running across is a third of a second longer.
6. The same man is heard 210 to 262 px off along his street, by where in the block he stands.
7. A loudspeaker costs about 4% less to pass than today, since most masts stand at a junction.
