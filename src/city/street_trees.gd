class_name StreetTrees
extends RefCounted
## Where street trees stand: a handful of **tree-lined runs**, each a straight stretch of three to
## five consecutive blocks along one street line, with pits on both kerbs — chosen from the city's
## own seed at generation and fixed for the run, the same "fixed for the run" contract a building
## keeps, and for the same reason: the geometry she learns has to stay true.
##
## **A pure function of `CityMap`, not a scene, and the map's fixtures are its one reader**
## (`CityFixtures.laid_for()`). Which trees stand, what ground the day is refused for them and which
## streets have one are asked of that object (`WorldMap.fixtures()`), never of this class: what the
## city draws, where a `fallen_tree` closure may happen and where an event may stand are then one
## planting, so the drawing and the planning can never disagree about which street has trees on it.
##
## **Most streets are bare, and that is the design.** *(2026-09-12, the player: "trees read like
## obstacles (they add noise) so it makes detecting actual obstacles harder … trees must be quite
## rare to be able to still place vans restaurants etc. also, trees make it harder to spot events
## like yeller, dog walker, etc.")* A tree and an event never share ground, so every pit is a tile
## the day may not put a van, a café, a market stall, a yeller or a seal on. The four numbers that
## keep that bill small are `STREET_TREE_RUNS`, the two run-length bounds, and
## `_pit_spacing()`; `tests/test_blocks.gd` holds the rule that keeps a run to the streets
## it may take and the runs to `STREET_TREE_RUNS`, and `tests/probes/m115_tree_rarity.gd` prints the
## share of a generated city's ordinary streets they line.
##
## **The mouth margin is what keeps a pit off a crossing and off a checkpoint.** A boundary
## segment's wall or door structure always stands at one of its two one-tile-deep mouths
## (`RegionPlanner.boundary_segments`'s own doc: "the wall stands at a boundary crossing's mouth,
## one tile deep, never its midpoint" — fixed at generation, independent of which day makes it a
## wall or a door; the main road's door stands two tiles in, and no tree stands on the main road,
## which is crossed rather than walked), and a zebra crossing is painted at the same junction-adjacent tiles. A generic
## one-tile buffer from both ends of *every* segment therefore already clears both without a
## special case for which segments are boundaries, and it holds inside a run exactly as it held
## when every qualifying street was planted.

## Streets fronted by one of these purposes (`CityMap.starting_purpose`, fixed for the run — a
## requisitioned park does not change what a street outside it was built as) may carry trees.
const _DISTRICTS := {
	GameEnums.BlockPurpose.RESIDENTIAL: true,
	GameEnums.BlockPurpose.COMMERCIAL: true,
}

## Tiles kept clear at each end of a segment — see the class doc for why one tile already covers
## both "never on a crossing" and "never within a tile of a checkpoint".
const _MOUTH_MARGIN_TILES := 1

## How many placements `runs()` may try before it gives up on reaching `STREET_TREE_RUNS`.
## A run needs three to five consecutive ordinary streets fronting housing or shops and not
## already taken by another run, which most of the lattice satisfies and some of it cannot — a
## bound rather than a `while true`, so a hostile seed ends with fewer runs instead of hanging.
const _RUN_TRIES := 240

## Chance a candidate pit inside a run is actually planted, rolled in scan order. What stops a run
## from being a perfectly regular colonnade — the first roll to succeed sets the phase and
## `_pit_spacing()` sets the rest, so the row jitters without ever crowding.
const STREET_TREE_PLANT_CHANCE := 0.55

const STREET_TREE_RUN_MAX_BLOCKS := 5

## The shortest and longest a run may be, in blocks — *(2026-09-11, the player: "it should be
## continuous segments of 3/4/5 blocks randomly placed on the map in both directions")*. Three is
## long enough to read as deliberate planting rather than two stray trees; five is short enough
## that a run still ends somewhere she can see.
const STREET_TREE_RUN_MIN_BLOCKS := 3

## How many tree-lined runs the city plants. A run is one straight stretch of consecutive blocks
## along a single street line, so this is the whole of "how much of the city has trees": at
## `STREET_TREE_RUN_MIN_BLOCKS`–`STREET_TREE_RUN_MAX_BLOCKS` streets each, six runs is well under
## a quarter of a city's ordinary streets, the share `tests/probes/m115_tree_rarity.gd` prints.
##
## **The count is per city, not per block**, unlike the events' density: a tree-lined street is
## meant to be a *place* you recognise, and a number of places does not grow with the lattice the
## way a density does.
const STREET_TREE_RUNS := 6

## Least distance between two pits along one pavement, in px — **two lot-lengths**, a lot-length
## being one block plus the street that crosses there, which is the distance from a pit to the same spot
## on the next block, so a run down the screen and one across it each take their own. Measured along the whole run rather than within one street, so a run of
## four blocks carries about two pits a side rather than two per street.
##
## The spacing is what keeps a tree-lined street walkable *and* legible: a yeller or a dog walker
## standing between two pits is still the only silhouette in a hundred pixels of pavement.
static func _pit_spacing(lattice: StreetLattice, horizontal: bool) -> float:
	return 2.0 * lattice.cross_streets(not horizontal).period_px()

## One tree-lined run: a straight stretch of `length` consecutive blocks along one street line.
## `index` is the corridor the line runs down (the junction row for a horizontal run, the junction
## column for a vertical one) and `first` is the block it starts at.
class Run extends RefCounted:
	var horizontal := true
	var index := 0
	var first := 0
	var length := 0

	## The keys of the streets this run covers, in order along the line — the same
	## `StreetNetwork.Segment.key()` shape, built from the run's own geometry rather than searched
	## for.
	func segment_keys() -> Array[Vector3i]:
		var found: Array[Vector3i] = []
		for i in length:
			found.append(Vector3i(first + i, index, 0) if horizontal \
					else Vector3i(index, first + i, 1))
		return found

	## The streets this run covers, as `network`'s own `Segment` objects. Null for a key the
	## lattice does not enumerate, which `_run_is_plantable` refuses the run for.
	func segments(network: StreetNetwork) -> Array[StreetNetwork.Segment]:
		var found: Array[StreetNetwork.Segment] = []
		for key in segment_keys():
			var segment := network.by_key(key)
			if segment:
				found.append(segment)
		return found

## The city's tree-lined runs, fixed for the run from `map.city_seed()`.
##
## **Placed at random across the map in both directions** *(2026-09-11, the player: "continuous
## segments of 3/4/5 blocks randomly placed on the map in both directions")*, and rejected whole
## rather than trimmed: a run whose every street is not an ordinary street fronting housing or
## shops is not a shorter run, it is a different one, so the roll is taken again. Runs never
## overlap, which is what makes `STREET_TREE_RUNS` a count of *places* rather than a count
## of rolls.
##
## **Two runs on the same kerb line still have to keep the pit-spacing floor between them.**
## `_run_is_plantable`'s `taken` set only refuses a run that reuses a street another run already
## has, which says nothing about a second run landing a few blocks further down the same junction
## row or column — the two are planted by separate calls to `_plant_side`, each with its own
## spacing accumulator that has no way to see the other's pits. `_too_close_to_a_run_on_the_same_line`
## rejects that candidate here, before either run is planted, using the worst-case gap between the
## last candidate tile of one run's last block and the first candidate tile of the other's first
## block — the only distance this stage can know ahead of the random planting itself.
static func runs(map: CityMap) -> Array[Run]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("street_tree_runs:%d" % map.city_seed())
	var found: Array[Run] = []
	var taken := {}
	for _try in _RUN_TRIES:
		if found.size() >= STREET_TREE_RUNS:
			break
		var run := Run.new()
		run.horizontal = rng.randi_range(0, 1) == 0
		run.length = rng.randi_range(STREET_TREE_RUN_MIN_BLOCKS,
				STREET_TREE_RUN_MAX_BLOCKS)
		var along_blocks: int = Tuning.CITY_BLOCKS.x if run.horizontal else Tuning.CITY_BLOCKS.y
		var lines: int = Tuning.CITY_BLOCKS.y if run.horizontal else Tuning.CITY_BLOCKS.x
		if run.length > along_blocks:
			continue
		run.index = rng.randi_range(0, lines)
		run.first = rng.randi_range(0, along_blocks - run.length)
		if not _run_is_plantable(map, run, taken):
			continue
		if _too_close_to_a_run_on_the_same_line(map.lattice(), run, found):
			continue
		for key in run.segment_keys():
			taken[key] = true
		found.append(run)
	return found

## Every standing street tree in the city, fixed for the run.
##
## Planted along the **whole run** rather than street by street, which is what makes
## `_pit_spacing()` mean "one pit every other lot-length" instead of one per
## street: the spacing accumulator crosses the junction between two blocks of the same run.
##
## **The ground a tree refuses the day reaches as far as the widest tree picture's ground shape**
## (`TreePictures.widest_reach()`), the same answer the street tree's prop takes its ground shape
## from, since which picture a pit gets is decided where the prop is built rather than here.
static func planted(map: CityMap) -> Array[Fixture]:
	var found: Array[Fixture] = []
	if map.has_recipe_dawn_ground():
		for tile in map.recipe_tree_tiles():
			var segment := map.street_network().segment_containing(tile)
			if not segment:
				continue
			found.append(_tree_at(map.tile_to_world(tile), tile, segment.key()))
		return found
	var door_tile := _door_tile(map)
	var bare := _kept_for_what_shuts_a_side_street(map)
	for run in runs(map):
		# A street tree stands against the curb, which keeps the lane along the building fronts clear
		# for anybody looking at a shop window.
		for offset in map.lattice().streets(not run.horizontal).curb_lanes():
			var rng := RandomNumberGenerator.new()
			rng.seed = hash("street_tree:%d:%d:%d:%d:%d" % [map.city_seed(),
					0 if run.horizontal else 1, run.index, run.first, offset])
			found.append_array(_plant_side(map.lattice(), run, offset, rng, door_tile, bare))
	for i in found.size():
		if map.has_tree_move_from(found[i].tile()):
			var moved_to := map.tree_move_from(found[i].tile())
			found[i] = _tree_at(map.tile_to_world(moved_to), moved_to, found[i].street())
	return found

static func _tree_at(at: Vector2, tile: Vector2i, street: Vector3i) -> Fixture:
	return Fixture.new(Fixture.Kind.STREET_TREE, at, tile, street,
			Vector2.ONE * TreePictures.widest_reach())

# ------------------------------------------------------------------ district ---

## Whether every street of `run` is one trees may line, and none of them is already in another
## run. An ordinary street — the main road is crossed rather than walked and a precinct's paving
## is the shops' own — fronting housing or shops, and actually in this city's lattice.
static func _run_is_plantable(map: CityMap, run: Run, taken: Dictionary) -> bool:
	for key in run.segment_keys():
		if taken.has(key) or not map.has_street(key):
			return false
		var segment := map.street_network().by_key(key)
		if not segment:
			return false
		if _street_kind_of(map, segment) != GameEnums.StreetKind.ORDINARY:
			return false
		if not _fronts_a_qualifying_block(map, segment):
			return false
	return true

## Whether `run` would land within `_pit_spacing()` of a pit an already-accepted
## run on the same kerb line (same direction, same junction row or column) could plant — the two
## are planted by separate calls to `_plant_side`, each with its own accumulator, so only the
## block gap between them is known before either is actually planted.
static func _too_close_to_a_run_on_the_same_line(lattice: StreetLattice, run: Run,
		found: Array[Run]) -> bool:
	var needed := _min_run_gap_blocks(lattice, run.horizontal)
	for other in found:
		if other.horizontal != run.horizontal or other.index != run.index:
			continue
		var gap := (run.first - (other.first + other.length - 1)) if run.first > other.first \
				else (other.first - (run.first + run.length - 1))
		if gap < needed:
			return true
	return false

## The fewest blocks on from one run's last block the next run on the same kerb line may start, for
## `_pit_spacing()` to hold between the closest pits either could plant: the last candidate tile of the
## one's last block (`_MOUTH_MARGIN_TILES` in from its end) and the first of the other's first block (as
## many in from its start). Worked out in px, since a block's tiles are not 32 px at every size.
static func _min_run_gap_blocks(lattice: StreetLattice, horizontal: bool) -> int:
	var crossing := lattice.cross_streets(not horizontal)
	var first := crossing.end_of(0) + _MOUTH_MARGIN_TILES
	var last := crossing.end_of(0) + crossing.block() - 1 - _MOUTH_MARGIN_TILES
	var over_a_block := crossing.px_of(last) - crossing.px_of(first)
	return maxi(ceili((_pit_spacing(lattice, horizontal) + over_a_block) / crossing.period_px()), 1)

static func _street_kind_of(map: CityMap, segment: StreetNetwork.Segment) -> GameEnums.StreetKind:
	var vertical := not segment.horizontal
	var index := segment.a.x if vertical else segment.a.y
	var mid := segment.a.y if vertical else segment.a.x
	var along := map.lattice().cross_streets(vertical).block_middle(mid)
	return map.street_kind(vertical, index, along)

## The one or two blocks a segment runs beside, by the same NORTH/SOUTH/WEST/EAST geometry
## `StreetNetwork.beside_block` reads — inverted here rather than searched for, since a segment's
## own `a` already names which block sides it is.
static func _bordering_blocks(segment: StreetNetwork.Segment) -> Array[Vector2i]:
	if segment.horizontal:
		return [segment.a, segment.a + Vector2i.UP]
	return [segment.a, segment.a + Vector2i.LEFT]

static func _fronts_a_qualifying_block(map: CityMap, segment: StreetNetwork.Segment) -> bool:
	for block in _bordering_blocks(segment):
		if not map.has_plan_for(block):
			continue   # off the lattice — the boundary street outside the map's edge block
		if _DISTRICTS.has(map.starting_purpose(block)):
			return true
	return false

# ------------------------------------------------------------------ planting ---

## The home's own front door tile, kept clear the same one-tile margin as a crossing or a
## checkpoint — the single literal "door" in the game, `door.svg`, standing at the home's notch.
static func _door_tile(map: CityMap) -> Vector2i:
	return Vector2i(map.home_tile_rect().position.x, map.home_tile_rect().end.y)

## **All but the first and the last tile a pit may take on either curb of a street across that her first two walks mark**
## (`TutorialGround.marks()`), as a set: a tree further in would leave that sidewalk no room for the things that shut a side
## street of the walk at its mouth (`SealPlanner._body_in_a_mouth()`), which are half a block long, where a branch of the
## day's walk takes the street's other end. So no tree is planted on one, on any day. A street running up the screen is long
## enough for both. Where the walks lie follows from the main road, the seed and her home (`TutorialGround.for_city()`), so a
## map restored from its facts, which carries no ground of theirs, plants the same trees; a map with no home has no walks.
static func _kept_for_what_shuts_a_side_street(map: CityMap) -> Dictionary:
	var kept := {}
	if not map.home_tile_rect().has_area():
		return kept
	var ground := map.tutorial_ground()
	if ground == null:
		ground = TutorialGround.for_city(map.main_road_corridor(), map.city_seed(), map.home_block_coordinate(), map.lattice())
	for key in ground.marked_streets():
		var street := map.street_network().by_key(key)
		if street == null or not street.horizontal:
			continue
		var tiles := street.tile_rect()
		for lane in street.section().curb_lanes():
			for x in range(tiles.position.x + _MOUTH_MARGIN_TILES + 1, tiles.end.x - _MOUTH_MARGIN_TILES - 1):
				kept[Vector2i(x, tiles.position.y + lane)] = true
	return kept

## One kerb of one run, planted end to end. No pit is dug on a tile of `bare`. The `along` coordinate walks each block's own street
## tiles inside the mouth margin and simply skips the junctions between them, so the spacing is
## measured over the run and a junction never carries a pit.
static func _plant_side(lattice: StreetLattice, run: Run, offset: int, rng: RandomNumberGenerator,
		door_tile: Vector2i, bare: Dictionary) -> Array[Fixture]:
	var street := lattice.streets(not run.horizontal)
	var crossing := lattice.cross_streets(not run.horizontal)
	var cross_tile := street.start_of(run.index) + offset
	var cross := CrowdLanes.lane_centre(street, run.index, offset)
	var found: Array[Fixture] = []
	var last_along := -INF
	var spacing := _pit_spacing(lattice, run.horizontal)
	for i in run.length:
		var block := run.first + i
		var segment_key := Vector3i(block, run.index, 0) if run.horizontal \
				else Vector3i(run.index, block, 1)
		var base := crossing.end_of(block)
		for k in range(_MOUTH_MARGIN_TILES, crossing.block() - _MOUTH_MARGIN_TILES):
			var along_tile := base + k
			var tile := Vector2i(along_tile, cross_tile) if run.horizontal \
					else Vector2i(cross_tile, along_tile)
			if _chebyshev(tile, door_tile) <= 1:
				continue
			if rng.randf() >= STREET_TREE_PLANT_CHANCE or bare.has(tile):
				continue
			var along_world := lattice.grid().axis(not run.horizontal).middle_of(along_tile)
			if last_along > -INF and absf(along_world - last_along) < spacing:
				continue
			var at := Vector2(along_world, cross) if run.horizontal else Vector2(cross, along_world)
			found.append(_tree_at(at, tile, segment_key))
			last_along = along_world
	return found

static func _chebyshev(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))
