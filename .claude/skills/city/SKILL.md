---
name: city
description: Rules for the city — the lattice and what may change about it, tile types, block purposes, closures, the street hierarchy, and the guarantees that keep every day winnable. Load this BEFORE touching the city-making, city-dressing, routes, closures-and-regions or seals crates, CityMap, StreetNetwork, RouteTree, or anything about streets, blocks, calm areas or road closures.
---

# The city

This is about the game in Rust; the old game in `src/` keeps these rules under its own names,
still ships and gets nothing new.
A path below that begins with a crate's name is under `game/crates/`.

**The rules not to miss:**

- **The lattice is fixed for the run.** Only a block's purpose changes, along the arc planned for
  it, and no purpose change moves a walkable tile.
- **Where a street starts and how wide it is are asked of `StreetLattice`**, for the street that is
  meant (`CityMap::lattice()`). The compiler lets no crate but `base` read the size constants, and
  `tools/game.sh check` (`RULES` in `tools/lib_game_crates.py`) lets a lattice and a city's sizes be
  made only in the files it names. **A block's width and its depth differ in a run
  started on other sizes** (`docs/CITY.md`, "The sizes are settings"), and so may a tile's: a reader asks the axis it means
  (`StreetSection::block()`), and `lattice.sizes()` (`CitySizes`) for a size that is no street's. How many tiles a px reach may
  cover is `TileGrid::most_tiles_in()`, never the reach over 32. **A middle, a curb, a lane's line and half a
  tile across a street are asked in px of its `StreetSection`**: a sidewalk and a road have a width in px each and their
  tiles share it out, so none of them is a count times 32. No check sees a half of one written as
  `tuning::TILE_SIZE as f64 * 0.5`; a test asks on `base::test_lattices::the_players_streets()`, whose tiles across a street
  are not 32 px.
- **Which tile a place is in, and where a tile lies in px, are asked of the map's grid** (`WorldMap::grid()`, `TileGrid`):
  no reader divides a place by a tile's size or multiplies a tile's number by it. `tools/game.sh check` holds it, and
  fails the grid of no map (`TileGrid::even`) outside the files it names.
- **How long a way is, for a mover that covers it or a reach that is held over it, is asked of the map's ground rule**
  (`WorldMap::ground_rule()`, `GroundRule`: `travel()` and `reach()`), since a px up the screen need not count as one across it: a run is
  given the two shares by `--up-the-screen`. A vector's own length is right only at the shipped shares, so nothing shows a
  reader left on it. **Nothing holds this rule**, at any share: whoever sets the two shares otherwise than 1 finds the
  lengths by `distance_to`, `direction_to` and `length`.
- **The street trees, the crossings' lamps and the main road's lights are asked of the map's fixtures** (`WorldMap::fixtures()`, `CityFixtures`; a precinct's posts are in
  `CityDraft::index_posts()`'s record; the traffic lights stand where `TrafficSignals::heads()` says): which there are, the tiles the day is refused for them, the streets that have one, the nearest to a
  place. A lamp stands in a junction's box and is on no street (`Fixture::is_on_a_street()`). Only
  `city_dressing::fixtures_for()` asks the placers, once, when the city is made, and the root lays what it answers
  (`CityDraft::lay_fixtures()`);
  whatever changes what stands after that lays them again, and no reader asks a placer past it. **A kind is laid by the game
  when `fixture_kinds::laid()` names it**; its place is settled either way, and a test hands `lay_fixtures()` the fixtures it asks about.
- **Where a park's paths, its open place and its playground lie, and where a bench may stand, are asked of its layout**
  (`CityMap::park_layout()`, `ParkLayout`), worked out once from the lot and the seed: the paths first, everything else beside
  them. Whatever comes to stand in a park asks it (`is_clear()`) before it is placed. **What stands there, and whether her way
  stays free past it, is asked of `CityMap::park_furniture()`** (`ParkFurniture`: `solids()`, `leaves_her_way()`, `share_hidden()`), its one owner.
- **Which route cell a tile is in, and how big that cell is, are asked of `CityMap::route_cells()`**:
  a cell is one band of the lattice (`RouteCells`), so its tiles all lie in the same band of a street each way, or in the same block; whether they can be walked is asked tile by tile.
- **Whatever stands on a sidewalk is measured on the whole sidewalk**, under the roof too ("The sidewalk is
  measured whole").
- **Every day stays winnable**: at least two distinct calm areas stay reachable from home.
- **Closures and events are checked before they are accepted, never repaired afterwards.**
- **Anything new that closes a street goes through the closure planner** (the `closures-and-regions` crate).
  `tools/game.sh check` holds it.
- **Every route search takes `CityNow::blocked_segments()`**, the absent streets with the closures.
- **Anything that travels the lattice asks `CityMap::is_street()`**, not `is_walkable()`.
- **The street outside the home is never closed**: a doorway is not a route.
- **A closure is silent**: it shapes the route and adds nothing to the meter.
- **One main road, two precincts**, and every reader of the street hierarchy agrees.
- **Never the bare word "blocker"**: it answers three questions with one word.
- **No building is one tile high**: every piece has a row of wall and a row of roof at the minimum,
  courtyards and every other cut included.

Three reference files beside this one are read on demand: `references/adding-things.md` before
adding a tile type, a block purpose or a closure kind; `references/sweeps.md` before writing a
flood fill or any per-tile sweep; `references/street-kinds-and-ground.md` before changing the
street hierarchy or a ground's decay multiplier.

## The lattice is fixed; what a block *is* is not

The street lattice, the block boundaries, the carves and the building footprints are all fixed for
the run. What may change is a block's **purpose** — a park can be requisitioned, a commercial street
can go dark, a residential block can burn — and only ever along the arc the `city-making` crate planned for
it up front. **The geometry the player learns stays true; the meaning of it does not.**

**No purpose change may move a walkable tile.** `no_purpose_a_block_can_take_moves_a_walkable_tile()`
(`facts/src/map/today/tests.rs`) holds it on a drawn city; no test pushes a made city's blocks to the
end of their arcs. Per-day *closures* remain events with an `obstructs_within()`, not tile edits.

## The lattice is not a full grid

Every city has one or two calm zones (`tuning::CALM_ZONE_SHAPES`: 2x2, 2x1 or 1x2), each absorbing
the streets between its blocks, so the lattice has holes in it — T-junctions where an absorbed
street used to meet one, and in a square zone a junction in the middle that nothing reaches (counts
in `docs/CITY.md`, "Calm zones"). Three consequences:

- **Route redundancy is not true by construction.** A full lattice cannot be disconnected by
  removing one corridor; this one can. It is checked by search — `StreetNetwork::route_count()`.
- **The absent streets are a set, not a hole in the enumeration.** `StreetNetwork` still enumerates
  the full grid; `CityMap::has_street()` says which of them this city has, and
  `CityNow::blocked_segments()` merges the ones it does not with today's closures. **Every route search takes that
  merged set** — one that takes only the closures will happily route down the middle of a park and
  overstate the redundancy.
- **A block is not the unit; a lot is.** `block_plans`, `block_layouts` and the blocks
  `Today::calm_blocks_now()` answers are keyed by the block that *anchors* a lot, so a zone is one
  entry with several blocks of ground. Anything counting calm areas counts a zone once.
  `CityMap::anchor_of()` and `lot_rect()` reach its other blocks.

**An absorbed street is calm ground, not a closure.** The tiles are park and the player walks over
them — a zone is a shortcut as well as a destination. Only the *lattice* lost the street, which is
why the absent streets are a set of segment keys and `Today::closed_tile_set()` is a set of tiles.
**Anything that travels the lattice asks `CityMap::is_street()`, not `is_walkable()`.**

## No building is one tile high

**Every building piece the city's making stands is at least its lot's least rows deep, the one number
`tuning::MIN_BUILDING_ROWS` (4) unless the city's sizes say another (`CitySizes::house_rows()`; one row of wall and one of
roof at the minimum, one floor and two rows of roof at 4), asked of `least_rows_in()` (`city-making/src/pieces.rs`), and that holds for the pieces of a
courtyard, the strips beside an archway or an alley and every other cut** (the player's words, inbox #1957 in minty-gecko). A roof with no wall or a wall with no roof is a strip and not a
building. **Only the depth, what shows as height on the screen, is held; that width is free is this skill's own
reading of the rule, not the player's, and open to overturn** (a one-wide, four-deep piece is a narrow building).

- **A cut that would leave a shallow piece is laid differently, and the piece is never dropped**: a
  solid tile with no building over it is a wall she walks through unseen. `court_rect()` keeps the
  rows of building a court's block leaves north and south of it (never more than the least), and
  `without_shallow_pieces()` joins any other shallow piece to its neighbor above or below, the same
  tiles in recut pieces. The one exception to joining is the pair beside her doorstep: where one cannot
  hold the least rows it is a front yard (`CityMap::front_yard_lots()`), unwalkable on the map and in no
  `building_lots()` entry. There are two at the game's own sizes and with six house rows, and none with two. **What
  stops her is the house over a lot, never the map's tile**, so the `houses` crate stands a low one on each yard too;
  a reader that must put something over every solid tile asks `front_yard_lots()` as well.
- **A new source of holes or lots needs no rule of its own** when its pieces reach `CityMap::building_lots()`
  through a block's carved rects; `without_shallow_pieces()` runs over every block's pieces. A lot
  added any other way (a dead end's plug, a recipe's authored lot) is held to the same depth by hand.
- **`city-making/src/tests.rs` holds it over many seeds** and asserts the solid tiles are covered
  exactly once.

## The sidewalk is measured whole

**Whatever stands on a sidewalk is measured on the whole sidewalk, the strip a building's roof hides
included** (inbox #2752 in calm-gecko). On the lower sidewalk of a street running across, a thing is as deep
as on the upper one and goes on under the roof, which covers its near part. How much of the sidewalk a thing
takes is its own: the market stall on a sidewalk is to take half of it, at the curb, a half of the whole
sidewalk (inbox #2812 in grassy-pelican), and the stalls in alleys stay as they are (inbox #2883 in plush-hedgehog).
No thing is made shorter to end at the roof's edge, or moved to the curb to get clear of the roof; that
moving it is no way out is the orchestrating session's reading, open to the player's overturn.

## Every day stays winnable, and always has somewhere else to go

The day's planning guarantees one unspoiled park and a walkable route from home to a park. On top of
that, the closure planner keeps **at least two distinct calm areas reachable**
(`MIN_CALM_AREAS_REACHABLE`, `closures-and-regions/src/day/closures.rs`), checked **before accepting each closure**.
Anything new that closes a street must go through it. `closures-and-regions/src/day/closures/tests.rs`
holds planned days to the count, and the recorded dawns hold it over real cities. **A closure made outside
the planner is one no test sees**, so `tools/game.sh check` fails a street shut or a closure built anywhere
but in the files its table names, each with its reason.

**Two areas is the count; reachability is the strength.** Two *areas* is what stops a day arriving
where the only calm left is the one this morning spoiled; dropping to one reachable area is an
unwinnable day. **No one street cuts off all the calm** is the guarantee's own statement — by
Menger, two routes to different areas means no single street is a cut — and
`city-making/src/tests/guarantees.rs` asserts that sentence directly, about the city rather than about
each area.

**A day's narrow target is kept reachable the same way.** On day 9 (a named door), day 12 (a
park's swing) and the last night (the power station's front door), the route tree, the closure planner
(`places_to_reach_today()`, `facts/src/plan/placing.rs`) and the day's route rules in
`street-judge/src/rules/` (`RouteLine`, her line followed from a route's junction box onto the
sidewalks she walks, `WayAcross`, a way across the street kept at each junction box she crosses,
`RouteSidewalk`, `PacingOpening` and `RouteGround`, no body or
cost on a route's ground off the streets, and for the scars and the park spoilers no body on any
route tile or the street she starts on, and neither line rule failing) each keep
at least one tile of the day's target pool (`narrow_target_tiles()`, for the step
`resistance_steps::narrow_target_on()` names) reachable from home, checked before a closure or a body
is accepted. Anything new that closes a street or stands a body on those days goes through the same
checks; `docs/CITY.md`, "Guarantees", states what the guarantee does not cover. **No test plans the three
days' narrow places with their seals and bodies.**

Two exemptions, and they are the same exemption at both ends of the journey: **a doorway is not a
route.** The street outside the home is never closed (the home is a notch with one exit, so sealing
that street seals the player in), and an area is reached by arriving at *either end* of a street it
opens onto, so a courtyard with one archway is still reachable two ways. The day's route tree says it
at the area's end too: a route to a park ends at one of the park's junctions with one cell touching
it, and the street that cell stands on is not on the walk (`RouteTree`, `docs/CITY.md`, "How the
corridor is built").

**Counting distinct routes is a max flow, not a search for routes.** Two BFS augmentations over the
junction graph, not a flood fill over every tile — which is why it can run on every candidate
closure, every day.

## Check before accepting; never repair afterwards

**Closures and events are checked before they are accepted.** The obvious shape — place N closures,
then drop them until the day is legal — has an order-dependent answer and a window where the day is
illegal, and the guarantee then rests on the repair with nothing checking the result. Testing each
candidate against the invariant before accepting it is the same cost and has neither problem. The
same holds for events: refusing the ground (`CalmAreas::unused_ground()`) keeps every unvisited
calm area clean and *raises* the density, because a repair empties ground the draw already filled. **If
you find yourself writing a pass that deletes what a previous pass placed in order to make a
guarantee true, this is the rule you are about to rediscover.**

**One exception, and the direction is what makes it one:** a pass that only ever *removes*
obstruction is safe, because every guarantee here is about **reaching** somewhere and taking a
barrier away can only add reachable ground. The seal-thinning pass
(`thin_soft_pairs()` in `seals/src/plan.rs`, which drops one body of `SEAL_THINNING_FRACTION` of the
day's soft seals so the walls do not read as guardrails) is that case, where a pass that added or
moved a seal would not be. **The test is monotonicity, not intent**: a pass that removes some things
and places others is not covered, and neither is one whose removal could make a *cost* guarantee
false rather than a reachability one. State the direction argument next to any such pass, or the
next reader deletes it on sight.

## The words for placement

The full table is `docs/CITY.md`, "The words for it". Three axes, not one:

- **Permanence** — `hard` (pruned into the layout, whole run) or `soft` (placed for one day).
- **Effect** — `lethal` (ends the day), `impassable` (stops passage, does not kill), or `costly`
  (passable at a readable price).
- **Role** — what the scheduler placed it *for*: `wall` (bounds the corridor), `friction` (sits
  inside it), or `set piece` (placed so she meets it).

The **corridor** is the ground a day's routes run through. **Do not reintroduce the bare word
"blocker"** for any of these: it answers three questions with one word.

## A closure is silent

Closures change the shape of the route and contribute nothing to the meter — the noise of a street
is the crowd, the danger is the events, the shape is the closures. A noisy roadworks already exists
as the `construction` event. **Do not let a closure emit**; it would be a third owner among
the `ExcitementSources` the baby sums (the root hands her the events' and the crowd's,
`the-game/src/play.rs`), and that list is exactly two long on purpose.

**One seal is loud, and it is the shape of the exception that matters.** `car_accident` is solid
only where its two cars are (PLAYTEST-63), so its picture's own gaps are walkable and
`event_catalogue::CAR_ACCIDENT_INTENSITY` is what stands in them, an excitement field that keeps her from
walking past. **That is a catalogue row emitting, not a closure emitting** — a seal is an
`EventDef`, so nothing is added to the sum. A `RoadClosure` contributes nothing, and a seal whose
picture leaves no gap (`fallen_tree`, `burst_water_main`) carries `intensity = 0.0`. The test for a
new one is whether the body can match the picture: where it can, the silence stands.

Diversions (`docs/CITY.md`, "Diversions — the design") ask that closures and events be **placed to
point somewhere** — a scheduler decision, not a change to what a closure is.

## The street hierarchy

`city-making/src/street_kinds.rs` decides *where* (`CityMap::main_road_corridor()`,
`CityMap::precinct_stretches()`); `tuning::PRECINCT_BLOCKS`, `CrowdLanes::PRECINCT_BUSYNESS`,
`PRECINCT_WEIGHT` (`street-judge/src/row_ground.rs`) and `GroundForTheBaby`'s `QUIETS_*` family
(`ports/src/her.rs`) decide *what it means*.

**Every place that reads it has to agree, and the failure mode of each is silent:**

- `CityMap::street_kind_at()` — what kind of street a stretch is
- `city-dressing/src/ground.rs` — what it looks like
- `CrowdLanes::busyness_for()` + `walkable_offsets()` — who walks and drives there
- `GroundForTheBaby::of_the_city()` — what the ground does to the meter
- `TrafficSignals::has_lights()` — whether its junctions have lights standing on them, a fact about
  the street. Whether a light decides a junction now is `is_signalled()`, the traffic's question,
  false with the power off (the **crowd-traffic** skill, "The traffic fairness contract")

**There is one main road and there are two precincts, and that is the design rather than a
parameter**; which corridor is the main road is read off the map, never computed per axis. **The
ground is a rate, not a category**: calm, precinct, ordinary street, alley and main road each
multiply the excitement decay (`GroundForTheBaby::of_the_city()`), so choosing a route is choosing a
recovery rate. The traps of both, and how the multipliers are re-derived when the walking decay
moves, are `references/street-kinds-and-ground.md`.
