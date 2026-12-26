# Round 1, the Opus side: answer to critique-of-opus-by-fable.md, and the joint plan proposed

Read against main at 0978a1d89 (the modelled police car is in the game, #2267), the Fable side's critique whole, and
its probes `probes-fable/route_tree_at_7.out.txt`, `doors_at_7.out.txt` and `across_224.gd` with its output. Each
claim was checked against the code at the lines it names; where it was re-measured that is said. The player's later
word, "show all objects we did so far in their new size with animation" (amber-lemur #2336 statement 44), is being
answered by the two clip pull requests art-real-size-moving-vehicles and art-real-size-standing-scenes, so neither
plan needs a step for it, and my critique's point 2 to that effect is withdrawn.

## 1. Point by point

### A1. The route cells: **conceded**

My own probe in critique-of-fable-by-opus.md section 5 ran the same suites on the same patch and got the same 636
failures in `test_route_tree.gd`, plus the day-14 target of seed 355218 in `test_resistance_reach_narrow.gd`.
`RouteTree` rests on "the box is exactly three by three `ReachabilityGrid` cells and a cell is never half in it"
(route_tree.gd:888-891) and on a cell never straddling street and block (1166-1168). plan-opus.md 3.2 changes to:
the cells are the lattice's bands (design.md 3.3, `RouteCells`), and before anything is built on them the grid's own
check (`flood()` against `CityMap.walk_field`) and `test_route_tree.gd` run on the 7-and-6 fixture.

### A2. The door and the wall across 224: **conceded**

`SealPlanner.positions_across()` lays `ceili(width / (2 × radius))` bodies (seal_planner.gd:1272); at 224 and a
radius of 32 that is four, at 32, 85.3, 138.7 and 192 (`across_224.out.txt`). `RegionPlanner._add_door_bodies()`
makes index `size / 2` the gate and every other a hut (region_planner.gd:734-741), so a hut stands on the road, and
`place_hard_on()` drops the road body's guards only `if positions.size() == 3` (seal_planner.gd:1088). My "respread
by themselves" was wrong, and `doors_at_7.out.txt` shows the suites saying so. plan-opus.md changes to: what stands
across a street is placed **by band**, one body on each sidewalk's middle and one on the road's middle, by a rule that
names the bands (asked of the lattice's section), not by an even spread; the gate's guards are dropped by the body
being the road's, not by a count of three. design.md 7.1 owes the same, as the critique says.

### A3. The middle tile of the wide road: **conceded**, and my critique's objection to design.md 4.1 withdrawn

A car 46.7 wide on its line 24 from the curb covers 0.65 to 47.35 of its 48 lane, so it covers 15.35 of the middle
tile, and a body on that tile only (the firefight's 18 to 78 of a 96 road) turns no car under "a lane keeps its tile"
(`CarStrategy.cannot_go_on()`, car_strategy.gd:1209-1229, turns a car only for "a body on its own lane tile"). My
critique (its 1.9) said design.md's shared middle tile over-shuts. Re-read with the footprints, it does not: a body
that covers the line, 48 from the curb, is within 0.65 of the other lane's cars' own footprints, so it is in their
way. plan-opus.md changes to design.md 4.1: each car lane of the wide road stands on two tiles, the middle one shared,
and the look-ahead and the give-way ask every tile of the lane.

### A4. The first pull request: **conceded**

- The street-less readers exist (`LaneMover.LOOKAHEAD`, lane_mover.gd:37-39; `EventDef.ahead_of_player_lead()` and
  `crouch_for_a_run()`, event_def.gd:1665-1682, each "a half crossing of `Tuning.STREET_WIDTH` tiles";
  `WAY_ACROSS_REACH_BOUND`, event_def.gd:2066; `Crowd._can_clear_the_box()`, crowd.gd:1206, which reads
  `STREET_WIDTH` for the box and which neither plan names). plan-opus.md takes design.md 3.2's three rules for them,
  with the critique's C9: `WAY_ACROSS_REACH_BOUND` is a bound a reach stays under, so the narrower street binds.
- With both widths 6 a wrong axis is invisible, and constants read by statics cannot make the promised lattice of 7.
  plan-opus.md takes design.md's injected `StreetLattice` and its 7-and-6 fixture (already conceded in my critique,
  section 4).
- It was not one mechanism. The spans, the horn, the generator fixes and the fairness relations each get their own
  pull request in the joint order below.

### A5. The amber: **conceded**; it stays 2.0, and my critique's 2.61 s is withdrawn

The arithmetic both critiques did is the same (a committed car's nose is within `braking_distance()` of the box,
lane_mover.gd:1314, so 26.4 + 224 + 88.5 = 339 px, 2.61 s), and plan-opus.md's 2.5 s was wrong by it. But the
critique's other point is the one that decides it: the amber is not what keeps cars apart. `Crowd._give_way_at_junctions()`
holds a car while `crossing_is_in_the_box` under a light as well (crowd.gd:976-981), so a car still in the box holds
the arm that has turned green. What the amber does decide is her: she crosses the main road on the side street's
green, after the main road's amber, and a main road car that committed on that amber must have its **front half**
(the only part that strikes, car_strike.gd:17-18) out of the box she crosses. That is
26.4 + 28.5 (half its length heading up) + 192 = 246.9 px, **1.90 s at 130, under 2.0**, at Q as today (1.88 s).
So the amber stays 2.0; the fairness suite gains that relation, stated from `braking_distance()`, the box's own size
and the footprint's half-length, so that a later change to any of them fails it. The main road's green keeps its 8.07 s.

### A6. The suite's fixtures have no sidewalk: **conceded**

`tests/east_west_street.gd` answers `(-1, 0)` for every tile (lines 7-10), and `closes_a_walked_sidewalk_band()`
counts only `SIDEWALK` tiles (route_sidewalk_rule.gd:313-321). The suite stands its bodies on a `CityMap` built from
the 7-and-6 lattice fixture, a street of each direction with real tiles, which the injected lattice makes possible.

### A7. `role_for()` missing from the readers: **conceded**

`_closes_the_band_by_its_own_placement()` reads `obstructs_within()` at 16 from the curb on a band of 64, with no
street (event_scheduler.gd:502-526). My critique of design.md (its 1.5) found the converse: the role cannot "ask the
stance" either, since it is decided before a street exists (512-517). Joint: the role is worked out from the row's
footprint on **both** directions by the same rule that places the body, and `validate()` fails a row whose two answers
differ (none does at Q: every vehicle shuts both ways). For a box, `obstructs_within()` is not used as a radius at all
by the dawn (A8); where a radius is still asked (the cost table's "solid within", the room round a placed plan) it is
the box's half diagonal, and `validate()`'s lethal check asks the nearest approach (A9).

### A8. The third pull request: **conceded**, both halves

- A today-size stage with vans in the middle, a second save drop, then the vans moved back: gone. The parked vehicles
  go to their real-size footprint and their place in one pull request.
- Reading every capsule and disc by its pieces changes what the dawn refuses for rows this task does not touch, against
  "the overall placement logic will still stay the same" (amber-lemur #2336 statement 5). Joint: the dawn reads a
  **rectangle** by its pieces where it stands (the riot van's half diagonal on the main road decides by half a pixel,
  critique C1, so the disc cannot stand for it), and every other shape keeps its disc of `blocking_radius()` exactly
  as today. `RouteSidewalkRule`'s Vector3 bodies gain a rectangle case; nothing else changes reading.

### A9. The backing truck: **conceded**, and my pick changes

- Its lethal core: the row ends the day at its core with an inner radius of 46 (event_catalogue.gd:1815-1821); at
  110.6 by 49.4 (`numbers.json` of #2328) a reach-based check refuses it. My critique found the same. Joint:
  `validate()` asks the nearest approach, the body's smallest half-extent on the ground plus her 14 (24.7 + 14 = 38.7
  across, 15.9 + 14 = 29.9 up, both under 46), which is the question "can she get within the core"; and the core stays
  at the box end, the lesson the row's comment gives ("the gap between the metal and the wall", event_catalogue.gd:1804-1806).
- Its lane: my pick put its nose 46 px into the road on a street running up, an empty lane junction to junction
  (`cannot_go_on()` turns cars at the last junction). That changes what it blocks. The row's comment already has "the
  62px silhouette has its box end buried in the frontage and its cab on the sidewalk" (event_catalogue.gd:1803-1804),
  so the picture already reaches into the building. **New pick: nose at the curb on both kinds of street, the rest of
  the box buried in the frontage as today's is** (7 px across, 47 up). It blocks the sidewalk and no lane, as today.
  The question to the player is rewritten in the board's form (design.md's three options become: nose at the curb with
  the box in the frontage, my pick; tail at the wall with the nose in the lane; along the street like the others).

### A10. Smaller errors: **conceded**, with one held

- The crowd car: a model in the game (tiny-badger, #2202), as pictures under `art/illustrated/svg-transfer/crowd/`.
  Conceded. And the police car since 0978a1d89.
- Capacity: the steps were swapped. Across, 480 / 102.5 = 4.7 a block; up, 448 / 70.9 = 6.3. Conceded.
- `market_stall`: 4 to 60, 4 / 4, as stood by `BodyStance` (`bodies_today.out.txt`). Conceded; my critique's point
  against design.md's figure is withdrawn (my probe retyped the catalogue rather than running it).
- The far arm: it starts half a car's length into the box (`CarTurn`, car_turn.gd:82-83), so its radius is the lane's
  distance less the half length, about 28 to 30 in the real ground at real size, over the least of 24. Conceded.
- The recipes: `tools/scene-draft.sh` keeps the authored fields, which are old-lattice tiles and pixels too. Conceded:
  the flip carries a conversion of every authored tile and pixel (a tile's block index and its offset in the
  corridor or the block, re-laid on the new lattice, offsets past the road shifted by the extra tile), written as a
  script under `tools/` (**using-tools**: a sequence done 26 times is a script), then a scene-draft of the drafted
  fields, and the scene suites run.

### B1. The full list of sidewalk bodies: **conceded** (already in my critique, section 4)

design.md 6.2's list, with the numbers its probe stood, replaces plan-opus.md's. The five vehicles without numbers
take their models' numbers at the build, the generated table's (B-points below).

### B2. The events' guarantees: **conceded**, one sub-point held

- `validate()`, the telegraph contract and "a lethal radius its own solid body covers never fires" are named, and the
  sentence "anything that stands still and is drawn is solid at half its silhouette" in **events** and
  `docs/EVENTS.md`, "Solid things are solid", is rewritten for a vehicle (solid on its footprint, its roof drawn over
  ground it does not close, inbox #2336) in the pull request that changes the bodies. Conceded.
- **Held:** the riot van is not a case. `night_raid` has no `lethal()` (event_catalogue.gd:2771-2781: body, ground,
  field, warning, hunt, no lethal line), so its field's inner radius of 70 is no lethal core and its body may cover it.

### B3. The bridge and the tunnel: **conceded**

`CityEdge` darkens "only as wide as the carriageway" (city_edge.gd:143-152) and the deck and the tunnel mouth are
pictures for a road of 64. In the flip.

### B4. Smaller gaps: **conceded**

- The speed in a turn: the arc is built and advanced in the real ground (y over 0.643), its arc length at
  `CAR_TURN_SPEED`; the screen position is the image of that point, the screen velocity the image of the real
  velocity, and `heading()` the tangent of the screen path, so both stay continuous through the turn
  (`references/turns.md`). The lateral relation in `tests/test_turns.gd` is checked in the real ground.
- The horn for the road she stands on: a car turning takes the longer (design.md 3.5).
- `StreetTrees._CURB_OFFSETS` `[1, 4]` (street_trees.gd:48) asks the lattice for each street's two inner sidewalk
  tiles.
- What the player is told: in the joint plan's last section.

### C. Where the critique finds plan-opus.md right

Taken into the joint plan as they stand: the dawn reads the rectangle where it stands (C1, limited to the rectangle by
A8); the real ground for a vehicle's box and its turn (C2); the recipes, the alleys and the footings in the plan (C3,
C4); the pop-in margin for every vehicle and for where a warned thing is created (C5), **with the critique's number**:
`Stroller.CAMERA_LOOK_AHEAD` pushes the far corner to about 410 (tuning.gd:713-715), so the margin is 10 px, not the
53 my critique gave; the car's noise radius inside its body as a fact for the noise pass (C6); the horn of 2.2 s
(C11); the dawn-and-street agreement as a check (C12).

## 2. One point the critique does not have, kept from my critique

**The horn is measured from the car's centre** (crowd.gd:1476) **and the strike from its nose** (car_strike.gd:17-18),
so the warning she gets is `CAR_HORN_TIME − half_length / speed`, and the fairness suite checks only
`CAR_HORN_TIME >= required_horn_time()` (test_tuning_fairness.gd:30-34). Today 1.6 − 26/130 = 1.40 against 1.39. At
real size 1.6 across leaves 1.26 against 1.39, and 2.2 up leaves 1.98 against 2.09; the horn fails on both kinds of
street. Joint: the horn is measured from the nose (her distance ahead less the footprint's half-length on the
heading), so 1.6 across and 2.2 up hold as `CAR_HORN_TIME` of travel before the strike; the horn's watch is the
fastest car's travel plus the longest half-length that horn applies to, 185 × 2.2 + 44.3 = 451 for a car turning
across into up (`Crowd.CAR_HORN_SIGHT` 452); the suite states both. It also needs `required_horn_time()` per road
width, and the patrol car, fire engine and unmarked van take the same (`VehicleSpec`). This has to land before the
flip: at 7 tiles today's car with today's horn leaves 1.40 against 2.09.

## 3. The joint plan proposed

One line per difference between plan-opus.md and design.md, with what the joint plan takes.

| Difference | Joint plan |
|---|---|
| The lattice | design.md: `StreetLattice` handed to `CityMap` and to every map-less caller by the composition root; `STREET_WIDTH`, `carriageway_width()` and the `CityMap` statics deleted; a 7-and-6 fixture from the first pull request; `tools/check_lattice_readers.py` |
| `src/` and `tests/` moved in one pull request or two with a freeze | plan-opus.md: one pull request, no freeze and no allowlist of old names left standing |
| Readers with no street | design.md's three rules, with `WAY_ACROSS_REACH_BOUND` on the narrower street (Fable C9) and `Crowd._can_clear_the_box()` on the box's own size |
| The route cells | design.md: `RouteCells`, a cell per band; probed on the fixture before it is built on |
| The alleys and the monument footings | plan-opus.md: both fixes, tested on the fixture |
| The lanes of the wide road | design.md: lanes as records, the middle tile in both lanes, the sidewalk lanes' spread by inner and outer, `StreetTrees` asking the lattice |
| The turn | plan-opus.md's frame (built, advanced and checked in the real ground, the screen its image), design.md's lanes; least radius 24 in the real ground; far arm 28 to 30 |
| The car's box at a diagonal heading | plan-opus.md: her offset mapped into the real ground, the box exact at every heading |
| What spans a street | by band, a body on each sidewalk's middle and the road's middle (new to both); the boom's body as long as the road (design.md); the roadblocks' and seals' reach from the street |
| The horn | new to both: measured from the nose; 1.6 across, 2.2 up (plan-opus.md's numbers), a turning car the longer (design.md); watch 452 |
| The amber | the Fable critique: stays 2.0; the suite states the front-half clearance of the box she crosses (1.90 s at Q) |
| The pop-in margin | plan-opus.md, with the corner at 410: the out-of-view check takes the vehicle's drawn reach off its distance, measured with `tests/test_no_pop_in.gd` for every vehicle and for where a warned thing is created |
| The footprint table | design.md: generated at a model's install, read by `VehicleFootprint.of(look)`; a vehicle still drawn has its two numbers beside its drawing until then |
| A vehicle still drawn | both plans' pick: its drawing at 1.9 from the pull request that gives it its real-size body |
| How the dawn reads a body | plan-opus.md for the rectangle (by its pieces where it stands), design.md's restraint for every other shape (its disc, as today) |
| The role | new to both: worked out from the footprint on both directions by the placing rule, `validate()` failing a row whose two answers differ |
| Where a parked vehicle stands | both: at the curb where that leaves under 28 toward the house, centred otherwise; one move, at real size (no today-size stage) |
| Parked vehicles near a junction | design.md: offered no sidewalk tile nearer a box than half its length (`RowGround`); the player told |
| The repair van | design.md: its hole beside it across (at the curb, 11.7 left), behind it up |
| The backing truck | new: nose at the curb on both kinds of street, the box buried in the frontage as today's is; `validate()`'s nearest approach keeps its core lethal; the question in the board's form |
| The suite of what blocks a sidewalk | design.md's list and its walk, plan-opus.md's check that the dawn's reading agrees with the footprint, on a `CityMap` street built from the fixture |
| "Solid things are solid" | design.md: rewritten for a vehicle in the pull request that changes the bodies |
| The crash | both: one lane a walker wide on each sidewalk, its field over it, both pictures (192 and 224) from #2342 |
| The 26 scene recipes | plan-opus.md, with the critique's correction: a conversion script for the authored fields, then a scene-draft |
| The bridge and the tunnel | design.md: remade to a road of 96 at the flip |
| The save | design.md: format 4 at the flip, once |
| The noise | plan-opus.md: no noise number moves; design.md's anticipation kept: if `tests/crowd_rig.gd`'s floor checks fail at the flip or the stopped share rises with real-size cars, that pull request stops and the measurement goes to the player |
| The forks | design.md's board form; three questions (the horn's earlier start on the wide roads, the drawings at 1.9 until each model, the backing truck), each built on its pick |

**The order, one mechanism each.** A–E change nothing she sees and are tested on the 7-and-6 fixture as well as on
the game's lattice.

- **A. The lattice is one object** (city, crowd-traffic): `StreetLattice`, every reader in `src/` and `tests/` with
  its direction, the three rules for readers with no street, the fixture, the check.
- **B. The generator on an odd lattice** (city): the alleys and the footings, held on the fixture.
- **C. The route search's cells are the lattice's bands** (city): `RouteCells`; `test_reachability_grid` and
  `test_route_tree` on both lattices.
- **D. Lanes and turns of any width** (crowd-traffic): lanes as records, the shared middle tile, inner and outer
  sidewalk lanes, the turn in the real ground.
- **E. What spans a street is placed by band** (events, city): the door, the wall, the roadblocks, the seals, the boom.
- **F. The horn is measured from the nose, per road width** (crowd-traffic, events): the horn, its watch, the event
  cars, the fairness suite's relations (the horn, the watch, the side green, the amber's front-half clearance).
- **G. Streets running up are seven tiles** (city): the flip; the map 172 by 160, the line tile, the crossings, the
  bridge and the tunnel, the closure pictures at 224, the recipes converted, the save at 4, `docs/CITY.md` and the
  skills' numbers, placements measured on main and the branch. *She sees:* the wider roads, today's cars on them.
- **H. The crowd's cars and the taxis at real size** (crowd-traffic): the generated footprint, the box, gap, setback,
  `FIGURE_WIDEST`, the box room, the pop-in margin, the traffic measured (balance). *She sees:* real-size traffic.
- **I. A parked vehicle is its footprint** (events, city): the rectangle, its place, the dawn reading it, the role,
  the junction corner, `validate()`'s nearest approach, the sidewalk suite, the sentence in **events**; every parked
  vehicle at 1.9 (delivery vans, ice cream truck, repair van, moving vans, riot van, backing truck).
- **J. The vehicles that drive at real size** (events): the police car from its installed model, the fire truck, the
  unmarked van, the army truck; their strike and horn from the footprint; #2341 rebased after.
- **K. The crash and the wrecks at real size** (events): #2342's two renders, its lanes kept.

**Told the player, not asked:** saved runs are dropped once, at G; for G alone today's cars drive on the wider roads;
parked vans keep off junction corners; the main road's green is unchanged; the noise numbers wait for them.
