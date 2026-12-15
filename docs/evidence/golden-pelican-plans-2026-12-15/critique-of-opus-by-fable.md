# Critique of plan-opus.md, by the Fable side

Read against main at 26f9d0cb7, the commit both plans read. Main has since moved to 0978a1d89, which
installs the modelled police car (#2267), so "the police car is a drawing on main" is no longer true
of either plan. Every point names its evidence: a file and line, a number read from the code, or a
probe. The probes are in `probes-fable/` (`route_tree_at_7.out.txt`, `doors_at_7.out.txt`,
`across_224.gd` with `across_224.out.txt`), run headless, one at a time, on a scratch export of
26f9d0cb7 outside the repository.

Section A is what is wrong in plan-opus.md, B what is missing, C where plan-opus.md is right and
design.md (the Fable side's plan) is wrong or silent, D what follows for one plan.

## In short

1. **Two-tile route cells do not survive a street of 7 tiles.** plan-opus.md keeps them on the
   strength of a probe that ran eight suites and not the route tree's. Run on the same patch,
   `tests/test_route_tree.gd` fails 636 checks: the day's routes stand on carriageways between
   junctions and on the main road, and reachable calm areas have no branch (A1).
2. **The district door does not "respread by itself" on a street of 224.** The spacing function
   answers four bodies there, not three: a checkpoint hut stands on the carriageway, the boom
   stands 27 px off the road's middle, and a wall across the street posts eight guards where the
   player asked for four. The suites of the doors, the regions and the
   narrow targets fail 1,284 checks between them on the patch (A2).
3. **"A lane keeps its tile" leaves the middle tile of the wide road in no lane.** A body whose
   middle is on that tile turns no car, though each car's footprint covers 15 px of it (A3).
4. **The first pull request cannot show a wrong axis.** Both widths are 6 in it, the widths stay
   constants read by statics, and the "generator test on a lattice of 7" it promises has no way to
   build a lattice of 7 (A4).
5. **The amber of 2.5 s rests on a relation that fails today by the code's own commit rule, and costs
   the main road an eighth of its green** for a guarantee the junction box rule already holds (A5).
6. **plan-opus.md is right, and design.md wrong or silent,** on how the dawn reads a body (a disc),
   on working the vehicle's shape and the turn in the unshortened ground, on the 26 scene recipes,
   on the alleys and the monument footings, and on the margin against pop-in (C).

## A. What is wrong

### A1. The route search's cells (plan-opus.md 3.2)

plan-opus.md says the two-tile cell stays: "The header's sentence is a convenience the grid does not
rest on, and is corrected." Its probe (`probes-opus/odd-street-width.md`) ran
`test_reachability_grid`, `test_generator`, `test_blocks`, `test_routes_lattice`, `test_city_map`,
`test_routes_closures_a`, `test_street_network`, `test_city_map_kerb`. None of them is the suite of
`RouteTree`, the object that builds a day's routes out of those cells.

**`RouteTree` rests on the sentence in two stated places.**

- `src/routes/route_tree.gd`, lines 888 to 891: "A junction box is kept whole — all nine cells of
  it ... the period (14) and the width are both even, so the box is exactly three by three
  `ReachabilityGrid` cells and a cell is never half in it."
- Lines 1166 to 1168: a cell "resolves to a segment exactly when the cell is wholly street", and
  "never straddles that distinction".

**The probe** (`probes-fable/route_tree_at_7.out.txt`; the same one-line patch as
`probes-opus/odd-street-width.patch`, `Tuning.STREET_WIDTH` 6 to 7, then
`tools/test.sh test_route_tree test_calm_edge test_corridor test_route_lines`):
`test_calm_edge`, `test_corridor` and `test_route_lines` pass; `test_route_tree` fails 636 of its
checks.

| Count | The check that fails | What it is |
|---|---|---|
| 521 | "(area)'s route stands on the main road only where it crosses at a junction" | a tile of a route's cell is main road outside a junction box (`tests/test_route_tree.gd`, the check at line 510; it asks "every tile of a route's cell ... so a cell half on the spine could not slip through") |
| 69 | "a street a route runs through is on the tree" | line 399 |
| 27 | "calm area (block) is reachable, so it is on the tree" | a reachable calm area has no branch on the day's tree (line 671) |
| 1 | "no route cell stands on a carriageway between two junctions (8187 does ...)" | 8,187 tiles of route cells are carriageway between two junctions, where the suite's sample has none today (line 573) |
| 18 | the cells ahead of her, the next cell, the park's branch, an open area's ground | the hints' reading of the tree |

- The carriageway check holds the player's own rule, quoted in the suite's comment: "the routing
  should only cross the street at intersections" (PLAYTEST-69). A cell that holds a sidewalk column
  and a road column is one node, so a route along that sidewalk has road tiles in its cells.
- The route rules read a route's cells as her ground (`RouteGroundRule`, `RouteSidewalkRule`), and
  the middle of a cell the hints point her at (`RouteTree.cell_centre()`, `route_tree.gd`, line
  1533) is, for a cell that holds a sidewalk column and a road column, on the curb line.
- The run has 7 tiles on both axes, as plan-opus.md's own probe has. Q has them on one axis; the
  straddling is the same on that axis.
- Not separated here: which of the 636 are the tree and which the suite's own arithmetic. Either
  way it is a suite plan-opus.md does not name, on the object the guarantee "a day's narrow target
  stays reachable" (plan-opus.md 3.5) goes through.
- That guarantee's own suite, which plan-opus.md lists as what holds it and did not run, fails on
  the same patch for one of its days (`probes-fable/doors_at_7.out.txt`:
  `test_resistance_reach_narrow`, seed 355218 day 14, "some tile of step 17's target is legal,
  unobstructed and reachable from home (0 of 2)"). The cause is not separated either: the cells, or
  the door of A2.

So plan-opus.md 3.2 has no mechanism for the route tree. design.md 3.3 has one (a cell is one band
of the lattice: 2, 3, 2 tiles across a street running up, so a box stays three by three cells and
no cell straddles), and it is not probed either: it is the larger change to `ReachabilityGrid`, and
its own check (the flood agreeing with the walk field on both lattices) has not been run.

### A2. What spans a street of 224 (plan-opus.md 3.1, 7)

plan-opus.md: "`positions_across()` itself already reads the segment's own width, so the barricade
(62, two copies), the region wall's discs and the door's three bodies (two huts and the gate)
respread by themselves: on a street of 224 the door's three bodies of 32 leave gaps of 16, under
her 28, and the door still shuts."

**The code gives four bodies, not three.** `SealPlanner.positions_across()`
(`src/routes/seal_planner.gd`, lines 1269 to 1289) lays `ceili(width / (2 * radius))` bodies, the
outer two one radius in from the edges. The door asks it with a radius of 32
(`RegionPlanner.door_positions()`, `src/routes/region_planner.gd`, lines 703 to 711).
`probes-fable/across_224.out.txt`:

| Street | Bodies at (px from the street's edge) |
|---|---|
| 192, radius 32 | 3: at 32, 96, 160 (sidewalk, road, sidewalk) |
| 224, radius 32 | 4: at 32, 85.3, 138.7, 192 |

- `RegionPlanner._add_door_bodies()` (lines 725 to 742) makes the body at index `size / 2` the gate
  and every other one a hut. With four, a **checkpoint hut stands at 85.3**, on the carriageway
  (the road is 64 to 160), and the **gate's boom stands at 138.7**, 26.7 px off the road's middle
  (112). The hut is the body the crowd's walkers are held in one at a time (`DoorHolds`), and the
  gate is where the cars stop (`GateState`).
- The region wall has the same count. `SealPlanner.place_hard_on()` (line 1088) takes the guards
  off the road body only when there are exactly three positions
  (`_no_wall_guards(def) if positions.size() == 3 else null`), the answer to the player's "maybe
  four? one on each sidewalk" (PLAYTEST-135 8). With four positions no body loses its guards and a
  wall across a street running up posts eight.
- The main road runs up the screen, so every door and wall on it is on a street of 224.
- **The game's own suites say so on the patch** (`probes-fable/doors_at_7.out.txt`,
  `tools/test.sh test_regions test_checkpoints test_resistance_reach_narrow`, 1,284 failures): "a
  wall crossing stands three bodies (4)" 258 times, "a wall crossing posts four guards between its
  bodies (8)" 258 times, "two huts per street door (11 doors, 33 huts)" 36 times, "the door's huts
  stand on the sidewalks either side of its carriageway", and "the lowered arm of a north-south door
  crosses the whole carriageway (947.5..1037.5 over 944.0..1040.0)": the boom is 6 px short of a
  road of 96 at today's length. That last one plan-opus.md has (the arm "is lengthened in the
  picture"), with the body kept at 64.

plan-opus.md's own numbers (gaps of 16) are those of three bodies at 32, 112 and 192, which is what
the door has to become, by a rule that names the bands (a hut on each sidewalk's middle, the gate
on the road's middle) and not by an even spread. design.md 7.1 has the direction ("the planners
that clear a street by a row's reach ... ask the standing body") and names neither the count nor
the `== 3`; it owes the same rule.

### A3. The lanes of the wide road (plan-opus.md 3.1)

plan-opus.md: "the two lanes are the tiles at offsets 2 and 4, their middles 24 px from their
curbs, and offset 3 holds the line. A lane keeps its tile (what `GroundShape.tiles_under()` records
and the crowd asks of a body) and takes its middle from the section."

**The rule that makes one tile per lane right is the premise this breaks.**
`.claude/skills/crowd-traffic/references/lanes-and-junctions.md`, "A body's ground is the tiles
whose middle it covers": "Every lane here is travelled down its own centre line — a car on its lane
centre, which is a tile centre ... so a tile whose centre a body leaves clear still has a line down
it". And `CarStrategy.cannot_go_on()` (`src/crowd/car_strategy.gd`, lines 1209 to 1229) turns a car
only for a body "on its own lane tile".

- At Q on a street running up the lane's line is 24 from its curb and its tile's middle is 16; the
  car is 46.7 wide, so it covers its own tile and 15.4 px of the middle tile (0.65 to 47.35 from
  its curb).
- A body whose only covered middle on the road is the middle tile's is in neither lane's record.
  plan-opus.md's own example in section 7 is one: the firefight "leaves 18 at each side of a
  crossing of 96", so it covers 18 to 78 of the road, the middles of the two lane tiles are at 16
  and 80, and both are clear. Cars of both lanes drive on, each through 29 px of it.
- The same holds for anything else that stands on a road tile's middle and is under 32 from it to
  its edge.

design.md 4.1 has the rule this needs (the middle tile belongs to both lanes: the look ahead and
the give-way ask every tile a lane stands on) and calls it its own largest risk, which it is.

### A4. The first pull request (plan-opus.md 3.1, 3.2, 9, 10)

**"Every one of those calls already knows which axis it means (it passes `tile.x` or `tile.y`)" is
false for a class of readers.** The count is right (61 files and 323 places under `src/`, 120 files
under `tests/` and `tools/`, run again with plan-opus.md's own `rg`). But these are constants and
distances with no tile and no street:

| Reader | What it is | File and line |
|---|---|---|
| `LaneMover.LOOKAHEAD`, `LOOKAHEAD_TILES` | "a corridor's width plus a tile, so a probe fired from *anywhere* inside a junction clears it"; what a car decides its last junction by | `src/crowd/lane_mover.gd`, 37 and 39 |
| `EventDef.ahead_of_player_lead()`, `crouch_for_a_run()` | the lead a thing sent across her way is sited at, timed over "a half crossing of `Tuning.STREET_WIDTH` tiles": a fairness contract paid in geometry (**events**) | `src/events/data/event_def.gd`, 1665 to 1682 |
| `EventDef.WAY_ACROSS_REACH_BOUND` | the bound `validate()` holds a slow row's reach under, so the far column of her street is out of it | the same file, 2066 |
| `EventDirector.CROSSING_REACH_TILES` | how far to either side of her line a crossing runs | `src/events/simulation/event_director.gd`, 108 |
| `PendingWarning.FURTHER_TILES`, `LATERAL_TILES` | how far a warned thing's place may be moved to reach ground | `src/events/simulation/pending_warning.gd`, 103 and 119 |
| `SeenThings.ON_HER_STREET_PX`, `RouteLine.OFF_THE_LINE_PX`, `ResistanceDirector.NEAR_THE_MARK`, `RuledRoadblockGround.TASK_ROW_CLOSE_BY`, `PlanBuilder`'s margins | distances in any direction | `seen_things.gd` 63, `route_line.gd` 13, `resistance_director.gd` 1852, `ruled_roadblock_ground.gd` 33, `plan_builder.gd` 84 and 151 |

plan-opus.md names five readers of the step in one bullet ("Others that read the step") and gives
no rule for any of them. Three of the rows above are promises about fairness, and the plan does not
mention `EventDef.validate()` once (B2).

**With both widths 6, a wrong axis passes everything.** A reader has to say whether its coordinate
lies along a street running up or across it: in `LaneMover.junction_occupied()`
(`lane_mover.gd`, lines 981 to 989) a car driving up the screen asks `corridor_offset()` of a y
coordinate, about the streets running *across*: the street it asks about runs the other way from
the car, and the file's own `_vertical` is the car's.
The evidence plan-opus.md gives for the first pull request (the suite green, the fingerprints of
`tests/probes/no_one_tile_buildings.gd` the same) shows that nothing moved at 6 and 6. It cannot
show that one of 323 places says the right axis. Every such mistake appears in the second pull
request, together with the new tiles, the recipes, the pictures, the horn and the amber.

**The test on a lattice of 7 has nothing to build one with.** plan-opus.md keeps the widths as
constants in `Tuning` and "keeps the lattice's static functions with an axis" on `CityMap`
(`period(vertical)`, `corridor_offset(coordinate, vertical)`). It then promises "a generator test on
a lattice of 7" (3.2) and "a generator sweep on a lattice of 7" (9) inside the pull request where
both constants are 6. `Tuning.STREET_WIDTH` is a `const` of an autoload
(`src/autoload/tuning.gd`, line 193) and the functions are statics, so no test can hand in another
width. **designing-classes** names this shape: "A component is handed what it depends on, never
fetching it from an autoload, a group or a static, so a test hands it a fake." design.md 3.2's
lattice is an object the map is built with, so the 7-and-6 lattice is a fixture from its first pull
request and each later mechanism is tested on it before the game has it. That is the one structural
difference between the two plans: a suite on that fixture is where A1, A2 and A3 show before the
game's streets change, and under plan-opus.md they show in the flip.

**It is not one mechanism.** The first pull request holds the axis on every reader, the spans of
the roadblocks and the one-piece seals (a change of how a body gets its length), the horn per
direction, two fixes to the generator, and a new relation in the fairness suite. The task asks for
"an order of pull requests each of which builds one mechanism".

### A5. The amber (plan-opus.md 3.4)

plan-opus.md: "Nothing checks it today; at Q it binds. From the stop point ... today 34 + 192 + 26
= 252 px, 1.94 s, under the 2.0 s amber ... with real-size cars ... 320.6 px, 2.47 s.
`SIGNAL_AMBER_SECONDS` goes to 2.5, which leaves the main road's green at ... 7.07 s (8.07 today)".

- **The stop point is not where the last committed car is.** A car is "too close to stop" when its
  *nose* is within its braking distance of the box (`LaneMover.box_held()`, `lane_mover.gd`, line
  1314: `distance < CarStrategy.braking_distance(_speed)`; `distance_to_junction()`, line 996, is
  "from this agent's nose"). At 130 px/s that is 26.4 px (`speed² / (2 × CAR_BRAKE)`, `CAR_BRAKE`
  320), so its middle is 52.4 before the box, not 34. By plan-opus.md's own relation today is
  52.4 + 192 + 26 = 270.4 px, **2.08 s, over the 2.0 s amber**: the relation it adds to the
  fairness suite in the first pull request ("2.0 still holds, 1.94 s") fails on main.
- At Q across the main road the same sum is 26.4 + 44.3 + 224 + 44.3 = 339 px, 2.61 s, over its
  2.5. And a committed car below its cruise takes longer than either: one at 60 px/s, the
  speed of a turn, needs 5.3 s by the same sum. The "slowest cruise" is not a bound.
- **What keeps a crossing car out of an occupied box is not the amber.**
  `Crowd._give_way_at_junctions()` (`src/crowd/crowd.gd`, lines 976 to 981) holds a car when
  `crossing_is_in_the_box or outranked or red or not _can_clear_the_box(...)`, under a light too.
  The amber only decides how long the other arm waits. **crowd-traffic** says of it: "lengthening
  it buys her nothing and lengthening the side green buys her everything."
- **The cost is the main road's green**: 8.07 s to 7.07 s, an eighth, on the street whose traffic
  the crowd's noise floor is balanced on and whose capacity `references/signals.md` calls "a number
  about capacity as well as about noise". Only the side arm's cars cross the 224; the main road's
  cross a box of 192 as today, and one constant lengthens both ambers.
- `Tuning`'s own sizing sentence (lines 243 to 246: "At `CAR_SPEED.x` two seconds is 260px against
  a 192px junction") still holds at 224.

design.md's 2.1 s is wrong the same way and by more (C7). The amber stays 2.0 until a measurement
asks for more: the count of overlapping pairs in a box, which the record round-plover measures, on
main and at the flip.

### A6. The suite of section 6 cannot run on the fixtures it names

plan-opus.md: `tests/test_sidewalk_bodies.gd` "stands every catalogue row ... on the street
fixtures that already exist (`tests/east_west_street.gd`, `tests/north_south_street.gd`) ... and
checks the dawn's reading of the band (`closes_a_walked_sidewalk_band()` asked with the body's
pieces) ... The rows are data and the fixtures are the suite's own streets, so it mocks nothing."

- Both fixtures are `extends WorldMap`, "open ground that answers, for every tile, that it lies on
  an east-west street" with `corridor_offsets()` returning `(-1, 0)` for every tile
  (`tests/east_west_street.gd`, lines 1 to 10). Every tile is at offset 0: there is no second
  sidewalk tile, no road, no curb and no house.
- `RouteSidewalkRule.closes_a_walked_sidewalk_band()` takes a `CityMap` and counts only tiles whose
  type is `SIDEWALK` (`src/events/model/street_rules/route_sidewalk_rule.gd`, lines 313 to 321).

The suite needs a street with real sidewalk tiles in both directions, at both road widths, which
under plan-opus.md's statics is again a thing no test can build before the flip.

### A7. The dawn's readers: one is left with its own copy

plan-opus.md lists the readers it moves from the disc to the standing pieces. The list has no
`EventScheduler.role_for()`, which decides whether a row is a wall by
`_closes_the_band_by_its_own_placement()` (`src/events/model/event_scheduler.gd`, lines 502 to
526): the row's `obstructs_within()` at an offset read off its sidewalk side, 16 from the curb for
`AT_THE_KERB` (`_band_offset_of()`), on a band of 64, with no street.

- At Q a vehicle at the curb stands with its middle at 25 from the curb on a street running up and
  at 32 on one running across, never at 16, and its extent across the sidewalk differs by
  direction (32.3 and 50.2 for the delivery truck).
- The role decides which ground a row is offered: a wall is kept off her route. The formula's own
  comment quotes why it exists (PLAYTEST-94: "I still get hard walls on the side of the sidewalk
  that is on the path"). A role read from a third copy of the geometry is how that comes back.
- plan-opus.md does not say what `obstructs_within()` is for a box. Every use of it as a radius
  (`validate()`'s lethal-radius check, the room round a placed plan, the cost table's "solid
  within") needs the answer.

design.md 6.1 names it (the role asks the stance's answer).

### A8. The third pull request (bodies as boxes at today's size)

"`VehicleFootprints` at today's size (× 1.0) ... *She sees:* the parked vans in the middle of the
sidewalk instead of at the curb, shutting it as before."

- It builds a state nobody asked for and nobody judges (vans of today's size, bodies 17 deep, in
  the middle of the sidewalk), with a second drop of saved runs for it, and the fifth pull request
  replaces it. On a street running up a van goes from the curb to the middle and back to the curb.
- It changes the dawn's reading of **every** body, not only vehicles: a capsule is read by its
  pieces and no longer as the disc round it, so what the rules refuse changes for the roadworks,
  the stall, the scaffolding and the rest. plan-opus.md says so ("a dawn that reads bodies by their
  shape" changes "what the rules refuse") and measures it. The player's words are "the overall
  placement logic will still stay the same and blocked paths will still be blocked the same way"
  (inbox #2336). The need is real for the new rectangle (C1); for the shapes that do not change it
  is a change of placement with no reason in this task.
- It is two mechanisms: the dawn's readers, and where a parked vehicle stands.

### A9. The backing truck (plan-opus.md 6, "For the player")

- **Its lethal core is not mentioned.** The row ends the day at its core (`LethalSpec.at_its_core()`)
  with a field of inner radius 46, and its comment states the arithmetic `validate()` holds: "28 +
  her own 14 is inside the 46 that ends the day, so the metal is solid and touching it is still
  fatal" (`src/events/data/event_catalogue.gd`, lines 1810 to 1821). plan-opus.md's body is 110
  long: half of it and her 14 are 69, outside 46. Either `validate()` refuses the row on load, or
  its core moves, which is a balance number, a regenerated `docs/COSTS.md` and a telegraph to check
  again; and a core that covers a box 110 by 49 is no longer the lesson the row's comment gives
  ("the gap between the metal and the wall").
- **plan-opus.md's pick shuts a traffic lane on every street running up it stands on** (46 px over
  the road, over the lane's middle at 24). Today its body does not reach the road (20 to 76 from
  the curb, `probes-opus/sidewalk_gaps.out.md`). A parked body in a lane turns the crowd's cars at
  the junction before it (`CarStrategy.cannot_go_on()`), so that lane is empty for the whole
  stretch. That is a change of what a row blocks, which the player said stays, and a change of the
  noise on that street, which they left for later. The question does tell the player ("changes
  where that street's cars go"); it does not say the lane is empty from junction to junction.
- The question is not in the board's form (a level-3 heading over one nested list: Question,
  Context, My pick, You, Me; `.claude/skills/board/SKILL.md`, line 20), which the task asks for.

design.md's own option for a street running up (its tail "drawn inside the yard's opening") is no
better founded: the row's comment says the box end is "buried in the frontage", so there is no
opening on the map (C10).

### A10. Smaller errors of fact

| plan-opus.md says | The code or the record says |
|---|---|
| The crowd car is "a drawing in five views (`art/crowd/car_*`, side 52 × 30); a model exists (tiny-badger)" (5) | The record tiny-badger is "The crowd's cars are the ones modelled in Blender" (#2202): the model is what is in the game, as rendered pictures under `art/illustrated/svg-transfer/crowd/`. The task asks "where each is a model today and where still a drawing" |
| "A lane of a street running across holds 448 / 102.5 = 4.4 cars a block ...; up, 480 / 70.9 = 6.8" (4) | The two steps are swapped. A street running across runs along x, where a block and a street are 15 tiles, 480 px; one running up runs along y, 448 px (plan-opus.md's own table in 2). It is 4.7 across and 6.3 up |
| `market_stall` covers 8 to 56 of the sidewalk and leaves 8 and 8 (6) | Its shape is a spine of 4 with a rounding of 24 laid across the band: it covers 4 to 60 and leaves 4 and 4 (`probes-fable/bodies_today.out.txt`, stood through `BodyStance`). `probes-opus/sidewalk_gaps.py` is "Read-only arithmetic, no game code run", so its "today" column is the catalogue retyped |
| The far arms of a turn have "radii of ... 72 to 74.6" (4) | The arm that turns away from its own curb starts half a car's length inside the box (`CarTurn.into_an_arm()`, `src/crowd/car_turn.gd`, line 82), so its radius is the lane's distance less the half length: about 28 to 30 at real size, 4 to 6 over the new least radius of 24, where today it is 22 over a least of 16 |
| Each scene recipe "is drafted again on the new lattice with `tools/scene-draft.sh`" (3.3) | The tool replaces the drafted fields and keeps "everything else" (its usage text). The authored fields are tiles and pixels of the old lattice too (`task-09-crossing.json`: the mark at tile 108, 49, the start, the gate's segment), and they are moved by hand or by a conversion the plan does not name |

## B. What is missing

### B1. The list of what blocks a sidewalk

The task: "The plan lists every such object with the gap it leaves today and after." plan-opus.md's
table has twelve rows today. Not in it, each from `probes-fable/bodies_today.out.txt`:

- walls by where they stand: `burning_building` (covers 60: 2 and 2), `leaf_blower` (22 in the
  middle: 21 and 21);
- bodies of seals and doors on a sidewalk: `checkpoint_post`, `impact_crater` (64: 0 and 0),
  `burnt_out_car` (48: 8 and 8), `lane_crater` and `basement_steam` (32: 16 and 16);
- the row that leaves a lane on purpose at the wall, `poster_crew` (37 at the curb, 5 at the
  house), the counterpart of the food cart, which plan-opus.md's converse rule needs;
- the city's own: the bollards are in 3.4 and not in the list; a closure's barrier is not.

Five vehicles have no number at all ("measured at the build": the riot van, the army truck, the
moving vans, the unmarked van, the repair van), where the task asks for the curb-or-centered answer
"per vehicle and direction". design.md gives four of them from the models' own files (the riot
van's as "about"). The repair van's site, moved in line with the van on both kinds of street, is a
blocking object with no gap given.

### B2. The events' own guarantees

plan-opus.md has no sentence on `EventDef.validate()`, the telegraph contract, or "a lethal radius
its own solid body covers never fires" (**events**). Bodies that grow meet all three: the backing
truck (A9); the riot van, whose body is a disc of 44 under a field of inner radius 70
(`event_catalogue.gd`, lines 2774 to 2776); the room round a lethal plan. And "anything that stands
still and is drawn is solid at half its silhouette, never a balance value" is the rule a footprint
body deliberately breaks for a vehicle (the roof is drawn over ground the body does not close):
the sentence in **events** and in `docs/EVENTS.md`, "Solid things are solid", has to be rewritten in
the pull request that changes the bodies, and plan-opus.md does not say so. It cites that rule only
to ask for wider pictures of the seals (7).

### B3. The bridge and the tunnel

The main road leaves the map by a tunnel north and a bridge south. `CityEdge` darkens "only as wide
as the carriageway" inside the portal's opening (`src/city/city_edge.gd`, lines 143 to 152,
`Tuning.carriageway_width()`), and the opening and the deck are pictures
(`art/props/tunnel_mouth.svg`, `art/props/bridge_deck.svg`) made to a road of 64. plan-opus.md
names neither; at the flip the main road is 96.

### B4. Smaller gaps

- **The speed in a turn.** Positions and speeds stay in screen pixels (2), and "`CAR_TURN_SPEED` 60
  is measured along the arc in the real ground" (4). At the end of an arc that heads up the screen
  60 in the real ground is 38.6 on the screen, and the lane it joins counts in screen pixels. The
  plan does not say how the one number becomes the other, and
  `references/turns.md` asks that the heading and the velocity be continuous through a turn.
- **Whose road the horn is for.** "A time per direction of the street the car drives along."
  The contract is the road *she* stands on (**crowd-traffic**: "long enough to walk the whole width
  of it"). A car turning out of a street running across into one running up is not covered.
- **`StreetTrees._CURB_OFFSETS`** is `[1, 4]` (`src/city/street_trees.gd`, line 48), the two tiles
  beside the road by number; on a street running up the second is 5. One of the offsets written as
  numbers that the plan's `rg` does not match.
- **What the player is told.** Saved runs dropped twice, the main road's green shorter, small cars
  on wide roads for two pull requests, vans moved twice: none is said to the player.

## C. Where plan-opus.md is right and design.md is wrong or silent

1. **The dawn reads a body as a disc** (plan-opus.md 6). design.md 8.1 says the route rules "ask
   `BodyStance.of_plan()`, the same stance". They ask it for the *middle* only; the extent is
   `EventPlan.blocking_radius()` at `one_sidewalk_open_rule.gd` lines 97, 134 and 151,
   `route_ground_rule.gd` 60, `main_road_open_rule.gd` 30, `event_scheduler.gd` 549,
   `seal_planner.gd` 837, 913 and 1026. design.md 8.3 then makes a parked vehicle's reach "its
   rectangle's half diagonal". On the main road that disc comes within half a pixel of the first
   road tile's middle for the riot van (half diagonal 40.2, the tile's middle 40.7 from the van's)
   and `MainRoadOpenRule` refuses any candidate that covers one, so a measure that is "about" in
   design.md decides whether the riot van may ever stand on the main road. **The dawn has to read
   the rectangle where it stands.** plan-opus.md is right; its fix is wider than the need (A8).
2. **The vehicle's shape in the unshortened ground** (plan-opus.md 2, 4). One map (y divided by
   0.643) gives the strike box, the footprint and the arc exactly for every heading. design.md 4.3
   has "between, the ellipse through the two", which is not the box of a car at a diagonal, and
   4.2 states the turn's relation "over the smaller half-axis" (16), which is not the tightest
   curve of its ellipse (16² / 24 = 10.7 at the end of the long axis). In the unshortened ground
   the two roads are 96 and 99.5 wide with lanes 24 and 24.9 from their curbs, so today's
   construction (`CarTurn`: a circle whose radius is the joined lane's distance from the road's
   edge) carries over as it is, at one and a half times its size. design.md's "no circle does
   that" is true on the screen only.
3. **The 26 scene recipes** (plan-opus.md 3.3) are tiles and pixels of seeded cities, and
   design.md does not mention them. (How they are converted is A10's last row.)
4. **The alleys and the monument footings** (plan-opus.md 3.2): 601 alleys that no longer start on
   an even tile and 16 footings that cannot stand at the middle of a square 23 wide, measured.
   design.md 8.1 says the generator's suite runs "on the new map" and has neither.
5. **The margin against pop-in** (plan-opus.md 4). `Tuning.OUT_OF_SIGHT` is 420 against a far
   corner of about 410 (`tuning.gd`, lines 710 to 720), and a real-size vehicle reaches 44 to 56
   from its middle. design.md says nothing of it. plan-opus.md says it for the crowd's cars only;
   it holds for the event vehicles and for where a warned thing is created too.
6. **A car's inner radius of noise lies inside its own body** at real size (38 against 44.3 from
   middle to nose; plan-opus.md 8). A fact for the noise pass that design.md 9 lacks.
7. **The amber.** design.md's 2.1 s measures from the car's middle at the box's edge; by the commit
   rule it is short (2.61 s for the side arm, A5). plan-opus.md at least counts the approach and
   the tail. Both are a new relation where none is needed; of the two, design.md's costs less
   green.
8. **"A crowd car strikes only a body on the road ... Today nothing says so"** (design.md 4.3) is
   wrong: `Crowd._meet_the_player()` reads `Tile.is_road()` under her and skips the strike and the
   horn when she is off it (`src/crowd/crowd.gd`, lines 1317 and 1351). plan-opus.md adds no rule
   there and needs none.
9. **`WAY_ACROSS_REACH_BOUND` does not "take the wider street"** (design.md 3.2's second rule). It
   is a bound a reach has to stay *under* so the far column is out of it, so the narrower street
   binds (112, today's). plan-opus.md does not mention it (A4); design.md mentions it and gets it
   wrong.
10. **The backing truck's yard.** design.md 6.2 and its question draw the tail "inside the yard's
    opening". The row's comment says the box end is "buried in the frontage": there is no opening.
    plan-opus.md's numbers for it (70.9 and 110 from the wall) are the honest ones; neither plan
    has a body that fits a street running up without a lane or a wall giving way, which is why it
    is the player's.
11. **The horn of 2.2 s** against design.md's 2.4. Both pass the contract (2.09). design.md's 2.4
    keeps a ratio (15% over) that no rule asks for; 2.2 is the smaller change to what she hears,
    which the player left for later.
12. **The test that the dawn and the street agree** (plan-opus.md 6: the band is read "shut"
    exactly when the footprint leaves under 28 on both sides, and no edge lies in the two windows
    where the readings part, 34 to 36 and 28 to 30). design.md 6.3 checks the bodies and a walk and
    not the dawn's own reading. It belongs in the suite, on a street that has sidewalk tiles (A6).
13. **The converse rule**, that a body the rules read as passable leaves her 28 on one side, is in
    both plans; plan-opus.md states it as the rule it is.

## D. What follows for one plan

- **From design.md**: the lattice as an object handed to its readers, with the 7-and-6 fixture
  from the first pull request (A4); the route search's cells as the lattice's bands, probed before
  it is built on (A1); the middle tile in both lanes (A3); the three rules for the readers with no
  street, with `WAY_ACROSS_REACH_BOUND` moved to the narrower street (A4, C9); the role asking the
  stance (A7); the bridge and the tunnel (B3); the full list of what blocks a sidewalk (B1); one
  flip of the vans and not two (A8).
- **From plan-opus.md**: the unshortened ground as the one map for a vehicle's box and its turn
  (C2); the dawn reading the rectangle where it stands, for the rectangle and not for every shape
  (C1, A8); the scene recipes, the alleys and the footings in the flip (C3, C4); the margin against
  pop-in for every vehicle (C5); the horn of 2.2 s (C11); the dawn-and-street agreement as a check
  (C12).
- **From neither as written**: the door and the wall across 224 by band and not by an even spread
  (A2); the amber left at 2.0 until the overlapping pairs are measured (A5); the backing truck's
  lethal core (A9); the sentence "solid at the width it is drawn" rewritten for a vehicle (B2).
