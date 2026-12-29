# Adding a tile type, a block purpose or a closure kind

Read this before adding any of the three. Each list is every place that has to change, in order.

**Add a tile type** — `GameEnums.TileType`, then `src/city/tile.gd` (walkable / calm / alley / road
/ colour), then an SVG in `art/tiles/`, then `assets/ground_tileset.tres` **and**
`src/city/ground_tiles.gd` in the same order (the source ids are positional and mirrored by hand),
then wherever the generator should emit it.

**Add a block purpose** — `GameEnums.BlockPurpose`, the ground it puts down in
`CityMap.open_tile_for`, `BlockPlan.is_calm` (and `Tile.is_calm` for its tile type) if it is calm
ground, and the arcs that may reach it in `CityGenerator._plan_arcs`. If it is calm, check
`MIN_CALM_BLOCKS_AT_END` still holds — `validate()` will tell you, on every seed, if it does not.
**Write it against `map.lot_rect(block)` rather than `StreetLattice.block_rect(block)`**, or it will cover
one block of a multi-block calm zone and nobody will notice on the lots that are one block.

**Add a closure kind** — `RoadClosure.Kind`, appended at the end so no stored value moves, a row in
`RoadClosure.KINDS` (name, first day, weight, whether its street offers it), two SVGs in
`art/closures/` — `<cause>.svg` lying across a north-south street and `<cause>_vertical.svg` lying
across an east-west one, drawn in the game's projection rather than rotated — with a line for each
in `ClosureMarker.CAUSES` and `ClosureMarker.CAUSES_VERTICAL` and both in
`assets/atlases/membership.json` — unless it has nothing to leave in the road, like `CORDON`, in
which case the barriers are the whole of it. That is the whole of an ordinary kind: the kinds differ
in look and timing only, because a street you cannot walk down is a street you cannot walk down.

**A kind that fits only some streets is offered by its street** (`"offered_by_street": true`, as
the fallen tree and the crane are): it is no marble of the act's bag (`ClosureDraw.kinds_for()`),
and `ClosurePlanner.name_kind()` gives it a street the planner has already accepted, on the
street's own question (`CityFixtures.streets_with()` for the fallen tree, `RoadClosure.takes_a_crane()` for the
crane) and odds that never read the planner's stream out of order, so no other closure's street or
kind moves; the routes closures suite holds that with `name_kind()` handed the planner's `rng` (the
stream and the hand end in the same state whether the kind is offered or not), and a new kind offered
by its street adds its case there. Such a kind may have one axis only (the crane closes only
east-west streets), and `RecipeCityBuilder` refuses a pinned one on a
street that does not fit it, with a refusal of its own and a recipe test that hits it. **A scene
recipe can pin every kind but `PARK`**: `SceneRecipe`'s list of the words a recipe may pin a street
closure as is read off `RoadClosure.Kind` (`_street_closure_words()`), so a new kind needs no line
there, only its word, which is the enum name in lower case. **A kind that fills its street from wall to wall**, as
the crane does, has no `ClosureMarker` picture: it is a row of `StreetFilling` rendered from a model, stood by `City`
(`_stand_the_crane()`), with what moves on it a loop of pictures of its own (`CraneLoad`, `CraneLoadSprite`).
