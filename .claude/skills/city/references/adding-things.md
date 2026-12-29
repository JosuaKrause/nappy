# Adding a tile type, a block purpose or a closure kind

Read this before adding any of the three. Each list is every place that has to change, in order.

A path below that begins with a crate's name is under `game/crates/`. The compiler names every `match`
over the enum that a new value is missing from; it names none of the lists and tables below.

**Add a tile type** — `base::TileType`, appended at the end since a map keeps the type's number, then
`facts/src/map/tiles.rs` (`Tile`: walkable, with its `WALKABLE` table, calm, alley, road, and the list
`EVERY`), then an SVG in `art/tiles/`, then `assets/ground_tileset.tres` **and** `rows/src/ground_tiles.rs`
(the source numbers are mirrored by hand), then `city-dressing/src/ground.rs`, which picks a tile's source,
its word in `game/crates/scene-recipes/src/words.rs`, then wherever `city-making` should emit it.

**Add a block purpose** — `base::BlockPurpose`, the ground it puts down in
`CityMap::open_tile_for()`, `BlockPlan::is_calm()` (and `Tile::is_calm()` for its tile type) if it is calm
ground, the arcs that may reach it in `city-making/src/arcs.rs`, its word in `purpose()`
(`game/crates/scene-recipes/src/words.rs`) and its place in the city file's `PURPOSES` (`facts/src/map/city_map/file.rs`).
If it is calm, check `MIN_CALM_BLOCKS_AT_END` still holds — `city_making::validation_problems()` will tell
you, in the tests over many seeds, if it does not.
**Write it against `map.lot_rect(block)` rather than `StreetLattice::block_rect(block)`**, or it will cover
one block of a multi-block calm zone and nobody will notice on the lots that are one block.

**Add a closure kind** — `ClosureKind` (`facts/src/ways/road_closure.rs`), appended at the end so no number
moves, a row in `CLOSURE_KINDS` beside it (name, first day, weight, whether its street offers it), its word
in `CLOSURE_WORDS` (`game/crates/scene-recipes/src/words.rs`, by which a scene recipe pins it; every kind but `Park` has
one), two SVGs in `art/closures/` — `<cause>.svg` lying across a north-south street and
`<cause>_vertical.svg` lying across an east-west one, drawn in the game's projection rather than rotated —
with a line for both in `CAUSES` (`street-things/src/closures.rs`) and both in
`assets/atlases/membership.json` — unless it has nothing to leave in the road, like `Cordon`, in
which case the barriers are the whole of it. That is the whole of an ordinary kind: the kinds differ
in look and timing only, because a street you cannot walk down is a street you cannot walk down.

**A kind that fits only some streets is offered by its street** (`offered_by_street: true`, as
the fallen tree and the crane are): it is no marble of the act's bag (`kinds_for()`,
`closures-and-regions/src/day/counts.rs`), and `name_kind()` (`day/closures.rs`) gives it a street the
planner has already accepted, on the street's own question (`CityFixtures::streets_with()` for the fallen
tree, `RoadClosure::takes_a_crane()` for the crane) and odds that never read the planner's stream out of
order, so no other closure's street or kind moves: the crane's offer is drawn from a generator of its own
(`crane_offered()`), and a new kind offered by its street does the same. Such a kind may have one axis only
(the crane closes only east-west streets), and a scene that pins one on a street that does not fit it is
refused with a refusal of its own (`NotClosed::NoRoomForACrane`) and a test that hits it
(`day/pinned/tests.rs`). **A kind that fills its street from wall to wall**, as
the crane does, has no picture in `CAUSES`: it is a row of `rows`' `street_filling` rendered from a model, stood by
`street-things` (`stand_the_crane()`), with what moves on it a loop of pictures of its own (`crane_load`).
