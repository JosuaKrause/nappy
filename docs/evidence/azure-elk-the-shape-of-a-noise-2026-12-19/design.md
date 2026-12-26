# The shape of a noise's reach: the Fable planner's design

The design of the queue entry azure-elk, "the timings and the noise scale with the city", its
second item, "a noise carries along its street". Read against main at d49bd2c72. Nothing is built.
Every number is either a setting of main named with its value, or comes from one of two probes in
`fable/` beside this file, named where it is used:

- `noise_shape_rows.gd` (output `noise_shape_rows.out.txt`): one Godot run through `tools/test.sh`
  that prints, for every row of the catalogue with a peak above zero, the numbers the game itself
  answers (its radii, its telegraph, what it owes, where it stands). Copy it to `tests/probes/` to
  run it again.
- `shape_numbers.py` (output `shape_numbers.out.txt`): arithmetic, no Godot, on the geometry table
  of `docs/COSTS.md` and the curve of `Field.falloff()`, built the way the plan of sandy-penguin
  built its probe `t3_noise_at_10.py` (a standing thing, a pulsing row at the mean of its beat), so
  its figures stand beside that plan's. **It compares; the cost table measures.**

Words used throughout:

- a **row** is one entry of the event catalogue (`EventCatalogue`): the man who shouts on his beat
  is the row `homeless_yeller`;
- a **noise** is a row's field of excitement, what raises the baby's bar near it; 42 of the 63 rows
  make one (the first probe counts them);
- a **level** is a distance as a field measures it. A row's two radii in the catalogue are levels:
  the field is at its full rate inside the inner one and at nothing past the outer one. Today a
  level is a straight-line distance, so every field of a standing thing is a disc;
- **along** a street is the way it runs, **across** it is from one sidewalk to the other;
- a **junction box** is the rectangle where two streets cross, its four sidewalk corners included
  (`StreetLattice.box_rect()`); a **segment** is a street between two junction boxes;
- **the bar** is the baby's excitement bar of 100 points, and its **fall** is what walking takes
  off it each second (`Tuning.EXCITEMENT_DECAY_WALKING`, 6.0 today, 5.4 in the plan of
  sandy-penguin for blocks of 10);
- **the plan** is the signed plan of the entry sandy-penguin, the city drawn at people's scale
  (`docs/todo/2026-12-14-sandy-penguin/plan.md`); **T3** is its pull request for noise;
- **S** is the one new number, 6/5: how many times as far as today a noise carries.

Names this design invents are said to be where they first appear.

## In short

- **A noise carries 6/5 as far as today in every direction but one: across the street it stands
  on, between that street's two junctions, it carries exactly as far as today.** On a street the
  field of a standing thing is an oval, S times as long as today along the street and as wide as
  today across it. In a junction box, in a park, on a square, in an alley it is a disc S times
  today's.
- **No radius in the catalogue changes.** The radii are levels, and a level across a street is
  what it is today. One number, S, is added, and each row's peak comes down by a factor of its own
  (0.84 to 0.94) so that walking past it costs what it costs today.
- **A walk past a thing along its street is today's walk past it, taking 6/5 as long**, at any
  distance across. That is why both passes keep their price: past the man who shouts 14.5 points at
  20 px and 0.7 from the far sidewalk, where they are 14.5 and 1.2 today (and 14.2 and 4.8 in the
  plan's split).
- **The same 22 things are heard at the middle of the far sidewalk and the same 20 are not**, from
  every place the day stands a thing on a street.
- **What gets dearer is the corner**: a thing down a side street is heard a fifth further out of
  that street's mouth, and a thing in a junction a fifth further down all four streets (section 6
  has the figures).
- **One rule for 33 of the 42 rows.** The nine left as they are: the seven that chase her, whose
  noise is about him and her and no place, and the two inside the building, whose map has no
  streets. The crowd's walkers and cars, which are no rows, keep their fields as well.
- **A moving thing keeps the player's own shape**, the oval stretched ahead of it by its speed,
  laid over the street's oval: on a street it reaches S times as far ahead and behind as today and
  exactly as far to its side.
- **One object answers how a field lies at a place** (`FieldStretch`, this design's name), the map
  hands it out (`WorldMap.field_stretch_at()`, this design's name), and every reader of a reach
  asks through it. Nothing draws the shape: the cues read it as the cost does.
- **Two steps can land today and change nothing in play**: the cost table prints the pass from the
  far sidewalk, and the whole mechanism with S at 1. T3 then sets S, the fall and the peaks.

## 1. The shape

### The rule

A thing stands at a place, and the place says how far its noise carries east to west and north to
south, as two factors:

| Where the thing stands | East to west | North to south | A standing thing's field |
|---|---|---|---|
| on a street running across the screen, between two junctions | S | 1 | an oval lying along the street |
| on a street running up the screen, between two junctions | 1 | S | an oval standing along the street |
| in a junction box | S | S | a disc S times today's |
| off the streets: a park, a square, a courtyard, an alley, a front yard | S | S | a disc S times today's |
| inside the building (the escape's stairwell), or on a rig's open ground with no city | 1 | 1 | today's disc |

The field is priced at **the distance measured with each part of the offset divided by its
factor**. For a thing at `c` and her at `p`:

    u = ((p.x − c.x) / east_west, (p.y − c.y) / north_south)
    d = |u|

and `d` goes into the one curve every price already goes through (`Field.falloff()`, through
`FieldSpec.emission_at_distance()`). With both factors 1 this is today's distance, bit for bit.

So for the man who shouts on his beat (`homeless_yeller`, outer radius 210 px) standing on the
sidewalk of a street running across: he is heard 252 px east and west of him and 210 px north and
south, as today. His field's edge is the oval `(x / 252)² + (y / 210)² = 1`.

### The drawing

A street running across, one character about 8 px wide and one line a tile. The man walking his dog
(`dog_walker`, outer radius 105 px) stands in the middle of the upper sidewalk. The middle of the
far sidewalk is 128 px from him.

```
     ████████████████████████  buildings  ██████████████████████████
     sidewalk       . · ' ' ' ●  ' ' ' · .                     ● the man walking his dog
     sidewalk    .'                        '.
     road       (     he is heard in here    )
     road        '.                        .'
     sidewalk       ' · . . _ _ _ . . · '                      the edge: 105 px across, as today
     sidewalk   - - - - - - - - - - - - - - - - - - - - -      the far sidewalk's middle, 128 px: silent
     ████████████████████████  buildings  ██████████████████████████
                |<---- 126 px ---->|<---- 126 px ---->|          105 each way today
```

At a corner the same man is in a junction box, and his field is a disc of 126 px:

```
     ██████████            ██████████
     ██████████     up     ██████████
     ██████████   . - - .  ██████████
     ─────────── '    ●    ' ─────────     heard 126 px down all four streets
        across   .         .   across
     ─────────── ' . _ _ . ' ─────────
     ██████████            ██████████
     ██████████     up     ██████████
```

### At a corner, and why the box is S both ways

At a corner the direction across one street is the direction along the other, so no shape can be
both "as far as today across" and "6/5 as far along" there. This design gives the box to *along*:
**a noise at a corner is heard 6/5 as far down every street that meets there.** A corner belongs to
two streets, each of which grew, and a thing standing in a junction box (the protest, the
firefight) has no one street to lie along.

What that costs is said in section 6: three things that pass through a junction are heard there at
the middle of a far sidewalk, which mid-block they are not, at about four tenths of their peak at
today's edge.

### No jump

The factor across a street does not switch at a line. Call the share of the exception **a**, from 0
(none: S both ways) to 1 (whole: 1 across). For a street running across:

    a = min(1, m / 32) × max(0, 1 − n / 32)
    north_south = S − (S − 1) × a          east_west = S

- `m` is how far the thing is, along the street, from the nearer junction box, in px (0 inside a
  box);
- `n` is how far it is outside the street's two building lines, in px (0 on the street);
- 32 px is one tile (`Tuning.TILE_SIZE`).

So the exception is whole on the segment, **fades to nothing over the last tile before each
junction box**, and fades to nothing over the first tile into the block beside the street. A street
running up is the same with the axes swapped, and a place within a tile of both a street across and
a street up has a share of each. A segment a calm zone absorbed is no street
(`CityMap.has_street()`): its ground is park, and its share is 0.

- **It is continuous**: `m` and `n` are distances, so a thing that walks from a street into a box,
  a park or an alley changes its field by a little for every step, and never at a line.
- **Why one tile and not more**: the day stands a thing on a street at the middle of one of the
  street's three sections (`StreetLocations`), and the middle of an end section is 48 px from its
  junction box on blocks of 8 and of 10 alike. A fade of one tile leaves every such place with the
  whole exception; a fade of a sidewalk's width (64 px) would not.
- **Why it cannot be kept whole up to the corner**: at the corner of a block a street across, a
  street up, their box and the block all meet at a point. A rule that held "1 across" on both
  streets up to that point would have to answer both `(S, 1)` and `(1, S)` there. Something must
  give within a short way of the corner, and here it is the exception.
- **Along its street nothing changes at a junction**: the factor along is S on the segment and S in
  the box. Only the reach to the side grows as a thing enters a box, and whoever stands to its side
  down the cross street is behind a building until it is in the mouth of the junction (no field
  reaches through a building, `WorldMap.wall_between()`).

## 2. Where there is no street

- **A junction box**: S both ways (section 1).
- **A park, a square, a courtyard, an alley**: S both ways. The player's word is that noise scales
  with the city (inbox #2361 in sunny-dolphin), and the one reason this design keeps a reach is a
  far sidewalk to walk on, which open ground does not have. The street musician in his park and
  the protest on its square then carry as the plan measured them (its 4.4), so those measurements
  stand.
- **Inside the building** (the escape's stairwell, an `InteriorMapPlan`): 1 both ways, today's
  disc. The building is not the city's lattice and nothing in it grew.
- **A thing that moves from one to the other** changes over one tile of its own walk (the fade
  above). The most a reach changes is one fifth of its level, to the side only.
- **What she can predict**: she sees where a thing stands. On a street it is loud along the street.
  At a corner and in the open it is loud all round. Section 5 has the sentence.

## 3. With the shape a moving thing already has

The player designed the moving shape: an oval with the thing at one focus, reaching further ahead
the faster it goes and exactly its resting width to the side (PLAYTEST-55; the record M114). Their
general rule is that a field is the thing's body widened by a kernel, a disc at rest and an oval
when moving (PLAYTEST-25). This design changes the kernel and nothing else: **the kernel is
measured in the place's own distance.**

One formula for every case, with `u` the offset divided by the place's two factors as above:

    d = |u| × (1 − e × cos θ)

- `e` is the eccentricity from the thing's speed, as today (`Field.eccentricity()`: speed over 500,
  at most 0.5; 0 at rest);
- `θ` is the angle between `u` and the thing's heading, the heading divided by the same two
  factors;
- for a thing at rest with a long body (a row of café tables, a parked van), `u` is measured from
  the nearest point of its body's middle line, body and point both divided by the factors, which
  is the body widened by the oval. Everything that moves is a point, as today.

What the edge at a level `R` is, for a thing moving along a street:

| | Today | With the shape |
|---|---|---|
| ahead of it | `R / (1 − e)` | `S × R / (1 − e)` |
| behind it | `R / (1 + e)` | `S × R / (1 + e)` |
| straight to its side, across the street | `R` | `R` |

The police car on patrol (`police_patrol`, 185 px, 74 px a second, `e` 0.148) reaches 217 px ahead
today and 261 with the shape, 161 and 193 behind, and 185 to its side either way. The fire truck
reaches 548 and 658 px ahead, inside the 900 px the events are streamed within
(`Tuning.EVENT_STREAM_RADIUS`).

Both of the player's rules about the moving shape hold as they are stated: the resting width is
kept, and a thing that stops does not grow to the side. A thing that crosses the street (the cat
that dashes over the road) is stretched ahead of it across the street by its speed alone, and S
times as far along the street, to its sides.

## 4. Every reader

### The objects

All names in this table are this design's.

| Object | Layer | What a caller gets |
|---|---|---|
| `FieldStretch` | data, beside `Field` | a value, never changed once made: the two factors of one place. `FieldStretch.none()` is today's disc. `squeezed(offset)` is the offset as a field there measures it; `reach(level, toward)` is how far a level reaches in a direction; `box(level)` is the half width and half height of the box a level fits in |
| `StreetLattice.noise_carries()` | data | S, the lattice's fifth number, read from `Tuning.NOISE_ALONG_STREET` by `of_the_game()` alone, as its four are. A suite's lattice sets its own |
| `StreetStretch` | data | made from a `StreetLattice` and the set of absent segments; `at(point)` answers the `FieldStretch` there by the rule of section 1. The only place the rule is written |
| `WorldMap.field_stretch_at(point)` | model | the question every world answers: `FieldStretch.none()` on a map with no streets (the building, a rig's open ground), and `CityMap` overrides it with its `StreetStretch` |
| `GroundShape.field_distance(at, axis, velocity, point, stretch)` | data | the one arithmetic of section 3, and `field_outline()` beside it draws the same edge for the debug view. `GroundShape.eccentric_distance()` keeps its three arguments: a caller hands it squeezed vectors, and the crowd calls it as it does today |
| `EventDef.stretch_on(ground, at)` | data | the row's stretch at a place: `none()` for a row that chases her (`pursues()`), else `ground.field_stretch_at(at)`. The live event and the plan both ask this, so which rows are left as they are is decided once |
| `EventDef.carries_along()`, `heard_along()` | data | for a reader with a row and no place: the most one of it reaches, its level times S (times 1 for a row that chases her) |

- **Why the number rides on the lattice**: it is one of the numbers the city's size sets, the map
  and the catalogue are both already made with the lattice, and so the two cannot be handed
  different values. Its own class does the arithmetic so the lattice gains one number and no rule.
- **Three things answer `field_stretch_at()`**: the city (the streets' rule), a map with no streets
  (none), and the cost table's rig, which stands a row on one long street. A suite hands in a fake
  holding the stretch it needs.
- **A radius stays a level.** `heard_within()`, `core_within()`, `loud_within()`, `line_reach()`
  and `reach_above()` keep their values and their meaning *across a street*. What changes is that
  no reader outside the row compares a level with a straight-line distance any more.

### Which reader asks what

**A check that a field is wide enough reads the level, which is the least it reaches anywhere. A
check that it is narrow enough, or of how long she needs to get out, reads the level times S, the
most. A check about one point asks the shape.**

| Reader | Today | With the shape |
|---|---|---|
| **The cost**: `EventInstance.field_at()` through `field_distance_from()`; a flock's birds (`_bird_distance()`); `field_reaches()`, `loudest_at()` | the body's shape and the velocity | the same call with the stretch of where it stands, asked of its map when it moves to a new place; a flock asks once, at its middle |
| **The early-out** `FieldSpec.silent_beyond()` | (widest level + 1) / (1 − 0.5) | times S: 900 px for the widest row on a street, where it is 750 |
| **The caret** (`EventExcitement`'s projection) and **the halo** | `field_at()`; the projection reads the body once before it samples | the stretch is read with the body, once; nothing else changes |
| **The mark over her head** (`WarningBoard`: "soon" while a row that ends the day telegraphs and she is inside its outer radius) | distance to its centre against `heard_within()` | `EventInstance.resting_distance_to(her)` against the level (this design's name: the squeezed distance with the thing held still, which at S of 1 is today's test). The "now" level reads the catch, a disc, as today: a catch is contact, not noise |
| **The badge at the screen's edge** (`DangerEdge.subject_for_def()`, the gap `BadgeModel` counts down) | `heard_within()` | `heard_along()`: what it warns of comes down her street |
| **The thoughts about a thing seen** (`SeenThings`, `FarSidewalk.pass_net_beside()`: is crossing the answer) | the stretch of far sidewalk from `along − heard_within()` to `along + heard_within()`, sampled with `loudest_at()` | the bounds from `EventInstance.heard_along(the street's way)`; the samples already read the shape |
| **The sound lines** on the loudspeaker's mast and in the walk-wide thought | a picture | unchanged: a picture, sized to nothing |
| **The debug view's fields layer** (`DebugLayers`) | `GroundShape.field_outline()` | the same with the stretch, so a screenshot shows the oval |
| **The telegraph's contract** (`Tuning.required_telegraph_time()`, through `EventDef.minimum_telegraph()`) | the band `outer − inner`, or the whole reach of a row faster than her walk, times the stretch ahead | the walk out along the street: `S × (outer − inner)`; for a row whose core ends the day `S × outer − inner`, since its catch is a disc that does not stretch, and twice that, as today; times the stretch ahead as today |
| **The pursuit's contract** (`Tuning.validate_pursuit()`: he stands off and notices her inside his own field) | the level | the level, unchanged: a row that chases her is not stretched |
| **A thing sent at her is created outside its field** (`EventDef.validate()`, against the 180 px it is created at) | `heard_within()` | `heard_along()`: the loose dog 168, the schoolchildren 144, the street chase 132, the cyclist 108, all under 180 |
| **The cost through the middle** (`EventDef.walk_through_cost()`, which the role and the caret's mark read) | the mean on a line of `2 × outer` | the same mean over `2 × S × outer`: the line she walks through a thing is along a street or over open ground |
| **The far lane and the way across** (`reaches_the_far_lane()`, 32 px; `is_heard_at_the_far_column()`, 112 px) | `line_reach()` | unchanged: both are distances across a street |
| **The routes' rules** (`RouteLineGround`, `RouteSidewalkRule`, `RouteGroundRule`, `PacingOpeningRule`: which ground a thing denies) | `plan.denies(at, plan.line_reach())`, `reach_touches(rect, reach)`, `reach_box(reach)`: discs and squares about `body_at()` | the plan owns the test: `denies(at)`, `touches(rect, level)`, `box(level)`, each through its own stretch |
| **Placement's spacing** (`StreetInvalidation.room_around()`, `EventDirector`: nothing stands inside a field that ends the day) | `gap_to(other) < field_reach()` | `plan.holds_in_its_field(point)` (this design's name) for the other's place; the box filter (`PlanBoxes`) grows by `box(level)` |
| **Placement's other reaches** (`MastSites`: a mast's field against a calm area and a door; `DawnSpoilers`: the calm a thing denies; `DawnAmbient`; `DoorClearanceRule`; `RuledRoadblockGround`) | discs of `heard_within()`, `field_reach()`, `reach_above()` | the plan's shape where a plan stands; `field_reach()`, which is the level times S and the body's length, where only a row is known |
| **Which plans are near enough to wake** (`NearbyPlans`) and **how far the caret's projection looks** (`EventExcitement`) | `field_reach()` | unchanged calls: `field_reach()` is the most a row reaches, so it is the level times what the row carries along |
| **Her first steps** (`EventScheduler.clearance_around_her()`), **the tutorial's street mouth** (`SealPlanner`, which reads how far the crash reaches along its street) | `heard_within()` | `heard_along()` |
| **The run log** (`TelemetryObserver`: what she met, what was near) | `EventInstance.field_reaches()` | unchanged: it already asks the shape |
| **The cost table** (`tools/cost_table.gd`, `M174Pass`) | a rig on open ground | a rig map that is one long street: the pass columns are walks along it, and the far sidewalk's pass is a column (section 7) |
| **The suites' rigs** (`WorldMap.open_ground()`, `tests/game_plan_builder.gd`, the hand-drawn maps) | a row stood on open ground or a drawn map | open ground answers none, so a suite that is not about the shape reads today's discs and does not change; a suite about the shape hands a fake that answers the stretch it names |
| **A figure's own reaches** (the dog's lead, `FigureLook`; the note given inside the man's core, `core_reaches()`; the robber's place, `ResistanceDirector`) | `core_within()` as a disc | unchanged: these are a body's and a catch's, not a noise's |
| **The crowd** (`CrowdExcitement`) | its own kernel | unchanged (section 8) |

- **`EventPlan` is made on its ground.** A plan answers its shape from the stretch at the place it
  stands, worked out once for each place and kept with `body_at()`. So `EventPlan.new()` is handed
  the map it is planned on. `rg "EventPlan.new\("` finds 34 calls in 15 files of `src/`; the
  builder most of the day goes through (`PlanBuilder`) holds its map already, and each of the
  others is checked for one when the step is briefed.
- **A rule never reads a level to draw its own disc.** After the step, `rg` for `line_reach()`,
  `heard_within()` and `field_reach()` outside `src/events/data/` and `event_plan.gd` finds only
  the readers this table names as reading a level on purpose, and the pull request lists them.

## 5. What she learns

**"A noise carries down its street: I hear it from further along the block than from across the
road."** And at a corner: "at a corner I hear it down both streets."

- **It is what she already does.** She crosses to the far sidewalk to get away from the man
  walking his dog and does not for the fire truck. Every one of those answers stays as it is.
- **The game shows nothing new.** No ring is drawn round a thing, by standing decision (the skill
  **cues**), and a field is one of the things that cannot be seen, where the player gives the most
  freedom (inbox #2389 in jolly-otter). She meets the shape where she meets a field today: the bar,
  the rim on the thing that is costing her, the caret, and her own thoughts about a thing seen
  ("I'll cross the street", "not on my side"), all of which read the same shape as the cost.
- **It never changes under her.** The shape arrives with the bigger city in one release (the plan
  cuts none between the flip and T3), so no run has a day where noise works one way and a later
  day where it works another.

## 6. The numbers

**Arithmetic** (`fable/shape_numbers.py`), on today's catalogue: S of 6/5, the fall of 5.4, each
peak at the factor that makes its pass at 20 px cost what it costs today. "20 px" is a walk along
the street 20 px across from the thing; "far" is the same walk on the middle of the far sidewalk,
128 px across. The plan's column is its own probe's (`t3_noise_at_10.out.txt`: every radius of
these rows times 6/5, every peak times 0.87). Points of the bar; a negative number is a walk that
calms her.

The 14 rows the plan scales:

| Row | Today, 20 px | Today, far | The plan's split, 20 px | The plan's split, far | The shape on a street, 20 px | The shape on a street, far | Peak factor |
|---|---|---|---|---|---|---|---|
| the man who shouts (`homeless_yeller`) | 14.5 | 1.2 | 14.2 | 4.8 | 14.5 | 0.7 | 0.877 |
| the street musician (`busker`), in his park | 12.1 | −1.5 | 11.8 | 2.0 | 12.2 | 2.2 | 0.878 |
| the man with the leaf blower | 22.7 | −1.5 | 23.2 | 2.0 | 22.7 | −2.3 | 0.868 |
| the ice cream truck | −0.3 | −6.3 | −1.4 | −5.6 | −0.3 | −6.8 | 0.901 |
| the loudspeaker on its mast | 14.5 | 1.2 | 14.2 | 4.8 | 14.5 | 0.7 | 0.877 |
| the curfew's announcement from the masts | 72.9 | 33.3 | 75.4 | 47.1 | 72.9 | 32.8 | 0.851 |
| the protest, in a junction | 15.7 | 5.3 | 15.2 | 7.8 | 15.2 | about 8 | 0.87 |
| the police car on patrol | 5.7 | −4.8 | 5.1 | −2.5 | 5.7 | −5.3 | 0.887 |
| the army column | 68.3 | 50.3 | 70.0 | 57.7 | 68.3 | 50.0 | 0.858 |
| the unmarked van | 5.4 | −2.0 | 4.5 | −0.6 | 5.4 | −2.4 | 0.891 |
| the night raid | 36.1 | 25.8 | 36.2 | 29.1 | 36.1 | 25.5 | 0.870 |
| the fire truck | 96.5 | 76.8 | 99.3 | 85.7 | 96.5 | 76.5 | 0.854 |
| the firefight, in a junction | 64.0 | 52.4 | 63.2 | 54.8 | 64.1 | 56.2 | 0.862 |
| the truck backing in | 5.7 | −5.1 | 4.6 | −3.5 | 5.7 | −5.7 | 0.887 |

- The three rows marked with a place stand in a junction box or off the streets, where the reach
  is S both ways: their figures are the disc's, close to the plan's.
- **A mast stands in one of three kinds of place** (`MastSites`): the middle of a block on the
  main road, where it has the oval and the figures above; a square, where it has the disc (the
  loudspeaker 14.6 and 5.0, the curfew's announcement 73.1 and 45.5); and a junction's corner,
  which is the nearest sidewalk tile to the corner of the box, found by a search, so it may stand
  in the box, in the fade or on the street two tiles off. Which a corner mast gets is read from
  the placed days in T3 and not from this arithmetic.
- The protest's peak is set first, at 0.87, as the plan has it: at the 0.879 that keeps its pass
  its cost through the middle is 48.1, over the line of 48 that makes a row a wall
  (`EventScheduler.WALL_WORTH_OF_COST`); at 0.87 it is 47.2 and its pass 15.2.

The rows the plan names as kept, which this design shapes like the rest:

| Row | Today, 20 px | Today, far | The shape, 20 px | The shape, far | Peak factor | Reach along, across |
|---|---|---|---|---|---|---|
| the man walking his dog (`dog_walker`) | 20.6 | 0.0 | 20.6 | 0.0 | 0.860 | 126, 105 |
| the schoolchildren who run down her sidewalk | 31.0 | 0.0 | 31.0 | 0.0 | 0.856 | 144, 120 |
| the crew pasting posters | −5.3 | 0.0 | −5.3 | 0.0 | 0.941 | 132, 110 |
| the cyclist | 15.2 | 0.0 | 15.2 | 0.0 | 0.862 | 108, 90 |
| the loose dog | 35.5 | −3.3 | 35.5 | −3.7 | 0.856 | 168, 140 |
| the cat that dashes over the road | 16.9 | 0.0 | 16.9 | 0.0 | 0.865 | 144, 120 |
| the street chase | 20.4 | 0.0 | 20.4 | 0.0 | 0.861 | 132, 110 |
| day 14's explosion | 165.0 | 157.4 | 165.0 | 157.3 | 0.853 | 624, 520 |

The rest of the 33 are in `shape_numbers.out.txt`, section 1.

**Why both passes hold.** A walk past along the street is today's walk taking S times as long, so
it lands S times today's points at the lowered peak and gives back S times today's seconds at the
new fall. The peak factor that makes the 20 px pass equal today's makes the far pass a little
*cheaper* than today's, never dearer, because the far pass is quieter for each second. The plan's
split made the far pass dearer (the man who shouts 4.8 where it is 1.2), and said so.

**What a noise covers of its block**: the man who shouts 93% of a period along a street across
(94% today), the street musician 84% (85%), the man walking his dog 46% (47%).

**Roles and lines. None changes.**

- **Wall or friction** (`EventScheduler.role_for()`, by the cost through the middle against 48):
  no row changes side with the protest at 0.87. The nearest: the man walking his dog 43.4 (42.7
  today), the man with the leaf blower 54.2 (52.9), the man who shouts 41.3 (40.0).
- **The far sidewalk**: the 22 rows heard at its middle and the 20 that are not are the same rows,
  from every place a street's locations stand a thing.
- **The far lane** (32 px across a sidewalk): the food cart's loud reach is 29.8 px (29.9 today).
- **The way across** (112 px, what a slow walker down her sidewalk must stay under): the man
  walking his dog 97.1 px (97.5).
- **Loud or never loud** (a peak against the fall): the same six rows are under the fall at their
  factors (the crews pasting posters at 4.7 against 5.4).
- **Cheaper to run through**: the loose dog's mean on its line is 24.6 against a line of 28.3
  (28.8 against 29.6 today), so the plan's cut of its peak to 38 is not needed; the crash of two
  cars stays the one row cheaper to run past (31.6).
- **The cyclist's pass**, which its suite pins at 16.0: 16.1 at his factor.
- **No peak rises**: the burnt shell of a building, scenery at 2.5 a second, would take 1.05 by
  the rule and keeps 2.5.

**What does change.**

- **In a junction.** From inside a junction box, three things reach the middle of a far sidewalk
  that do not from mid-block, each as it passes through: the cat that dashes over the road and the
  schoolchildren (144 px where 120), and the street chase (132 where 110). At today's edge such a
  thing lands about four tenths of its peak: the schoolchildren 8.4 a second against the fall of
  5.4. Within the last tile before the box it is between the two. The crew pasting posters on a
  square is heard 132 px all round where it is 110.
- **Across the mouth of a side street.** She walks one street and the thing stands down another,
  so she crosses the end of its oval, where it is a fifth nearer to her by the field's measure and
  the walk is no slower. Today, then with the shape (walls left out, as in every pass here; with
  them she hears it only while she is in the mouth): the man who shouts 120 px down his street 2.8
  and 5.2; the curfew's announcement 160 px down 12.9 and 24.5; the man walking his dog 80 px down
  2.1 and 6.1; the schoolchildren 80 px down 11.0 and 14.6. Near to, it is a wash (the man who
  shouts 80 px down 9.7 and 9.4). This is the rule doing what it says, a noise coming down its
  street and out of its end, and it is the dearest thing in this design (`shape_numbers.out.txt`,
  section 10).
- **The telegraph.** With the walk out measured along the street, 17 rows owe more than they warn
  for (what each warns for today in brackets): the cat 3.01 s (2.81), the street musician 1.90
  (1.70), the burnt shell 0.71 (0.70), the leaf blower 1.90 (1.80), the pigeons 1.85 (1.70), the
  ice cream truck 2.51 (2.20), the truck backing in 3.56 (3.00), the police patrol 2.16 (1.97), the
  two poster crews 1.04 (1.00), the curfew's announcement 2.15 (2.00), the unmarked van 4.40
  (4.40, short by a rounding), the night raid 3.40 (3.00), the army column 5.15 (4.43), the protest 3.00 (2.60), the
  firefight 7.93 (6.50), the crash of two cars 0.94 (0.90). T3 sets each to what it owes and the
  margin it has today, and moves no radius, as the record M114 did. Eleven of the plan's 14 are
  among them, at the plan's own figures to a hundredth.
- **A street running up**, at seven tiles: its far sidewalk's middle is 160 px away, so the loose
  dog (140) is no longer heard there. That is the wider road, as the plan has it, not the shape.
- **The nine rows left as they are** (the seven that chase her, the two in the building) cost a
  little more for each second she walks inside them, because the bar falls by 5.4 and not 6.0: 0.6
  points a second, as the plan says of every row it keeps.

**Not measured here, and measured in T3**: the real passes (the cost table walks a live event;
its pass by the man who shouts is 11.0 where this arithmetic has 14.5, so every factor above is a
start value); what a day places with wider fields along the streets (`tests/probes/placement_rows.gd`
and `placement_cells.gd`), all six masts finding a place, the opening a pacing man leaves
(`PacingOpeningRule`); the pigeons, which this arithmetic prices as one disc and far too wide.

## 7. The steps

One mechanism a pull request. Each brief reads its file list again from `origin/main` when it
starts.

| | Mechanism | Changes | Can land | She sees |
|---|---|---|---|---|
| **N0** | **the cost table prints the pass from the far sidewalk**: a column at 128 px beside the five it has, and its rig stands each row on a map that is one long street | `tools/cost_table.gd`, `tests/probes/m174_pass.gd`, `docs/COSTS.md` | today | nothing. T3's diff then shows both passes of every row beside today's |
| **N1** | **a field is priced through the stretch of where it stands**: `FieldStretch`, `StreetStretch`, `WorldMap.field_stretch_at()`, the lattice's fifth number at 1, the kernel, the live event, the flock, the caret's projection, the mark, the badge, the thoughts, the debug layer | `src/field_stretch.gd` and `src/city/street_stretch.gd` (new), `src/ground_shape.gd`, `src/city/street_lattice.gd`, `src/autoload/tuning.gd`, `src/world/world_map.gd`, `src/city/city_map.gd`, `src/events/data/event_def.gd`, `parts/field_spec.gd`, `src/events/simulation/event_instance.gd`, `event_excitement.gd`, `warning_board.gd`, `behaviours/event_flock.gd`, `behaviours/event_route_walk.gd`, `behaviours/event_investigation.gd`, `src/ui/danger_edge.gd`, `src/player/hints/seen_things.gd`, `far_sidewalk.gd`, `src/dev/debug_layers.gd`; `tests/test_shapes.gd` and two new suites | today, once the work on lanes and turns has merged (it holds `street_lattice.gd`) | nothing: with the number at 1 every stretch is none. `tools/cost-table.sh --check` reports nothing moved |
| **N2** | **a plan answers its own shape**: `EventPlan` made on its ground, `denies(at)`, `touches()`, `box()`, `holds_in_its_field()`; every rule and phase of section 4 asks it; the contracts read `carries_along()` | `src/events/model/event_plan.gd`, `plan_builder.gd`, `plan_boxes.gd`, `street_invalidation.gd`, `mast_sites.gd`, `event_scheduler.gd`, `street_rules/` (five files), `dawn_phases/` (nine files), `src/routes/seal_planner.gd`, `region_planner.gd`, `src/finale/building_plan.gd`, `src/events/simulation/event_director.gd`, `events_ahead.gd`, `nearby_plans.gd`, `src/dev/scene_recipe_runtime.gd`, `dev_rig.gd`, `src/autoload/tuning.gd` (the telegraph's formula); their suites | today, after N1 and once the work on the day's routes has merged (it holds `src/routes/`) | nothing: every seed's day is what it is today (the placement probes, main beside the branch) |
| **T3** | **noise on the bigger city**, the plan's step, with this design in place of its split: `Tuning.NOISE_ALONG_STREET` 6/5, the fall 5.4, 33 peaks, 17 telegraphs, a second pass table for a thing in a junction or in the open | `src/autoload/tuning.gd`, `src/events/data/event_catalogue.gd`, `tools/cost_table.gd`, `docs/COSTS.md`, `docs/EVENTS.md`, `docs/MECHANICS.md`, `docs/TELEMETRY.md` | after the flip and the steps the plan puts before it (its section 5) | noise that fills a block as it does today, and the far sidewalk still the way round |

- **N1 and N2 are tested at 6/5 before the game uses it**: their suites make a lattice of blocks
  of 10 with the number at 6/5 (`tests/lattices.gd`), as the plan's steps B2 and B3 test a number
  on the fixture before the flip sets it.
- **What the suites hold**, each a relation and none a setting:
  - straight across a street between two junctions, every row's field at every distance is what it
    is with no stretch, at rest and at speed;
  - along the street, the field at S times a distance is what it is with no stretch at that
    distance;
  - a thing walked one pixel at a time from a street into a box, into a park and out of an alley
    never changes its field at any listener by more than a small bound;
  - the rows heard at the far sidewalk's middle from every location of a street are the same rows
    with the stretch and without;
  - the middle of every location of a street lies outside the fade;
  - with a stretch of none, `GroundShape.field_distance()` answers what it answers today for every
    shape (the cost table's check is the whole-game form of it).
- **T3's measurements** are the plan's (its 4.5): the cost table, the roles, what a day places.
  Added: both passes of all 33 rows; the pursuit's rig (`tests/test_events_pursuit.gd`), unchanged
  rows at a new fall; the escape walked once with its explosion.
- **The architecture questions** (the skill **pr-review**) are answered in each pull request. In
  short: the value and the rule are data, the map's answer is model, and nothing fetches: the
  lattice is handed, the map is handed, a plan is handed its map.
- **What the orchestrator edits, not a builder**: the plan's section 4.4 and its row for T3, and
  the entry azure-elk, say what this design decides once it is signed.

## 8. Weighed and set aside

- **The plan's split** (14 rows scaled as discs, 28 kept). It is what the player's answer
  replaces. It makes the far sidewalk dearer for every scaled row and gives her two kinds of noise
  to tell apart with nothing to tell them by.
- **Every disc times 6/5.** Eight more things would be heard at the far sidewalk, and the man
  walking his dog would fail the game's own check on load (117 px against 112).
- **A longer body in place of an oval**: give each thing an unseen middle line along its street
  and keep the disc, which today's arithmetic already prices. A walk past would then hold the
  loudest moment for longer instead of slowing the whole pass: the far pass by the man who shouts
  gains about 37% of its points where the oval gains 20%, and no single peak keeps both passes. A
  moving thing has no body to lengthen, so it would be a second rule.
- **The thing's heading or its long axis in place of the street.** The shape would turn by a
  quarter at every corner, a thing standing in a junction has no axis, and a thing crossing the
  street would stretch across it, the one direction this design keeps.
- **Where she stands in place of where the thing stands.** The shape would change as she walks,
  and the caret and the debug view could not show one field for one thing.
- **Today's disc off the streets**, stretching along streets only. A park grew with its blocks and
  the player's word is that noise scales; and a junction would need a rule of its own between the
  two. It would also set aside the plan's measurements of the street musician, the protest and
  the firefight.
- **Today's reach inside a junction box**, so that nothing new is heard across at a corner. Every
  noise would shrink along both streets as it reaches a corner, the protest would lose its
  scaling, and a walker would pulse smaller at each junction. It is the alternative of the first
  fork in section 9.
- **Carrying less far across than today.** The player names it as a freedom. It would move things
  from the 22 to the 20, change which thoughts she has about a thing seen, and make the curfew's
  announcement passable from the far side: the game changing how it works, which their second
  priority rules out for now. With this design it is one factor to try in a later pass (the plan
  keeps the player's own noise pass after the sizes).
- **One factor for a street across (1.21) and another for a street up (1.14)**, each street's own
  period. Two numbers she would have to feel; the plan rounds both to 6/5.
- **The quieter peak as part of the rule** (a noise spread over more ground is quieter by a
  formula). A moving thing's loudness would then depend on where it is, and the factor differs by
  row (0.84 to 0.94). The peak stays a number of the row that the cost table shows.
- **The seven rows that chase her under the rule**, the filer's "all 42". A chase is a person's
  matter (30 seconds, a walk against a run, a notice she must feel before he decides), the screen
  did not grow, and the pursuit's contract is checked by walking. Stretching his field changes how
  long before his notice she feels him and how long a chase charges her, for no gain to how a
  block feels. It is the second fork in section 9.
- **The crowd under the rule.** The plan scales the crowd by its count, so that each length of
  street holds the people it holds today; stretching each walker's field as well would raise the
  quiet street's floor. A walker's and a car's field are a body's (the plan's 4.3).
- **A cue that shows the shape.** No rings, and the player's freedom is widest for what cannot be
  seen.
- **A fade of a sidewalk's width.** The middle of an end section, 48 px from the box, would not
  keep today's reach across.
- **The rule read off the lattice with no map.** A plan already reads where its body stands from
  the lattice alone. But a segment a calm zone absorbed is park, and a row in the building stands
  on another map's coordinates; both would be answered wrongly, the first being a mistake the
  skill **city** records.
- **A fall of 5.0 with every peak at 5/6**, at which every pass at every distance costs exactly
  today's. The fall is the plan's, set by what a period of quiet street gives back, and 5.0 moves
  two rows across their lines (its 4.2).

## 9. For the player

Their words settle these, so they are stated and not asked:

- **Noise scales with the city**: "well timings and noise etc need to be scaled, too"
  (inbox #2361 in sunny-dolphin).
- **Its reach need not be a circle, and may carry less far over the street**
  (inbox #2389 in jolly-otter).
- **Crossing the street stays the way round a thing** (PLAYTEST-69), and what she has learned
  stays true (inbox #2389 in jolly-otter): so across a street, today's reach.
- **A moving thing's shape is theirs** (PLAYTEST-55, PLAYTEST-25): kept as it is.

Two forks their words leave open. **Neither blocks a step**: both are built on the pick, either can
be turned over by one line of `StreetStretch` or of `EventDef.stretch_on()` and a new cost table,
and no city and no save changes.

### noise-at-a-street-corner

- **Question:** at a street corner, is a noise heard further down both streets, or only as far as today? (built on my pick)
- **Context:** from the design of how far a noise carries in the bigger city (the entry azure-elk, the timings and the noise scale with the city).
  - **Your words:** "We can make the noise not travel as far over the street or only in a certain direction and less so in another direction" (inbox #2389 in jolly-otter). And: "all obstacles should be routable around by eg crossing to the other side of the street" (PLAYTEST-69).
  - **What is built either way:** on a street, a noise is heard a fifth further along the street than today and exactly as far across it as today.
  - **Where they pull apart:** at a corner, across one street is along the other, so one of the two has to give.
  - **Either way** a thing down a side street is heard a fifth further out of that street's mouth: that is the street carrying it, and this question is only about a thing standing in the junction itself.
  - **Option 1, further down both streets.** A thing at a corner is heard a fifth further down all four streets.
    - The protest and the firefight in a junction fill their blocks as they do today.
    - Three things that crossing the street gets her away from mid-block are faintly heard across it while they pass through a junction: the cat that dashes over the road, the schoolchildren who run down her sidewalk, and the man running with a snatched handbag with the policeman after him.
    - At today's edge such a thing lands about four tenths of its loudest: the schoolchildren 8 points a second against the 5 the bar falls by.
  - **Option 2, as far as today.** Nothing new is heard across a street anywhere.
    - Every noise shrinks by a sixth as it comes to a corner and grows again as it leaves.
    - The protest covers less of its streets than it does today.
  - **Changing it later** costs one line and a new table of costs.
  - **My pick:** option 1. A corner is two streets and both grew, and what is added across is faint and short.
  - **You:** 
  - **Me:** 

### noise-of-what-chases-her

- **Question:** do the things that chase her keep the round reach they have today, or carry further along the street like every other noise? (built on my pick)
- **Context:** from the same design.
  - **Your words:** "well timings and noise etc need to be scaled, too" (inbox #2361 in sunny-dolphin). And: "We have freedom to do whatever suits the game best" (inbox #2389 in jolly-otter).
  - **The things meant**, seven: the dog that charges her, the guard at a door, the robber in his alley, and the four who give chase (the robber, the man from the van, the policeman, the guardsman).
  - **What is not in question:** the loose dog and the cyclist, who come down her sidewalk and do not follow her, carry along the street like the rest.
  - **Option 1, they keep today's reach.** A chase plays as it does today: she feels him as far off as today before he notices her, and a chase costs what it costs.
    - Standing near one costs her a little more than today, 0.6 points a second, because the bar falls more slowly on the longer blocks.
  - **Option 2, they carry along the street too.** One rule with no exception.
    - On a street she feels a waiting robber or dog about a fifth further off before it notices her, and a chase down a street charges her for about a second and a half longer, at its faint edge.
    - Every chase is walked again to check she can still get away.
  - **Changing it later** costs one line, a new table of costs and the walked chases.
  - **My pick:** option 1. A chase is timed to a person and to the screen, and neither grew.
  - **You:** 
  - **Me:** 
