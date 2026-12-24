extends RefCounted
## `DawnSpoilers`' one thing more in sight of a park she is to see spoiled (`DawnContext.seen_from()`,
## `DawnSpoilers._stand_one_in_sight()`), on a hand-laid map of streets with two one-block parks, one
## of them used, as the day's dawn is handed it. The context is a stand-in that answers
## `seen_from()` and `keeps_the_routes()` as each case sets them and is every other question the
## game's context: what the tiles to be seen from are, which route a day has and what it keeps are
## `tests/test_dawn_context.gd`'s and `tests/test_tutorial_route.gd`'s; here the phase is asked what it
## stands for the tiles it is handed. What the grid of a park stands is the phase's own and is the
## list a case reads the extra thing against. The map's `CalmAreas` and `GamePlanBuilder` are real: they are the
## dawn's own plumbing for a hand-laid map, handed in as the game hands them, not collaborators whose
## answers a case sets.

const SEED := 4711
## The one-block park she settled in, the other the day keeps clean.
const USED := Vector2i(4, 4)
const CLEAN := Vector2i(1, 1)

## The dawn's context with the answers of the case: the tiles the used park is seen from
## (`seen_from()`), and the tiles a body may not stand on (`keeps_the_routes()`), as the day's
## routes would refuse them.
class _Seen extends DawnContext:
	var tiles: Array[Vector2i] = []
	var refused := {}

	## Overrides DawnContext.seen_from.
	func seen_from(_block: Vector2i) -> Array[Vector2i]:
		return tiles

	## Overrides DawnContext.keeps_the_routes.
	func keeps_the_routes(plan: EventPlan) -> bool:
		return not refused.has(map().world_to_tile(plan.placed_at()))

func run(t: TestRunner) -> void:
	var map := _map_with_two_parks()
	var lot := ClosurePlanner.calm_area_rect(map, USED)
	var without := _planned(map, [], {})
	t.check(not without.is_empty(), "the used park is spoiled where nothing is seen from anywhere (%d)"
			% without.size())
	_test_a_park_seen_from_a_box_gets_one_thing_nearest_it_unless_the_strip_has_one(t, map, lot, without)
	_test_the_grid_is_the_same_with_and_without_it(t, map, lot, without)
	_test_a_grid_spoiler_on_the_tile_it_is_seen_from_leaves_nothing_more(t, map, without)
	_test_the_thing_stands_where_the_routes_allow_it(t, map, lot, without)
	_test_nothing_stands_against_a_bench_or_behind_a_tree(t, map, lot)

## Two one-block parks on a street map with a home, as the generator's calm blocks are planned.
func _map_with_two_parks() -> CityMap:
	var map := StreetMap.full()
	var home := (Tuning.CITY_BLOCKS - Vector2i.ONE) / 2
	map.record_home_block(home)
	var home_lot := Lattices.game().block_rect(home)
	map.lay_home(Rect2i(home_lot.position.x + home_lot.size.x / 2 - 1, home_lot.end.y - 2, 2, 2))
	for block: Vector2i in [USED, CLEAN]:
		map.plan_block(block, BlockPlan.of(GameEnums.BlockPurpose.PARK))
		map.fill_rect(Lattices.game().block_rect(block), GameEnums.TileType.PARK)
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), 2)
	map.recompute_calm(state)
	return map

## What the phase stands in the used park, as `[row id, tile]` in the order it stands them, when the park
## is seen from `tiles` and `refused` tiles keep no body.
func _planned(map: CityMap, tiles: Array[Vector2i], refused: Dictionary) -> Array[Array]:
	var used: Array[Vector2i] = [USED]
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var context := _Seen.new(Shipped.rows(), DaySpec.for_day(2), rng.seed, map, RouteSource.new(),
			CalmAreas.of(map, used), GamePlanBuilder.over(map), EventScheduler.row_ground)
	context.use_the_run([], [], 0)
	context.tiles = tiles
	context.refused = refused
	DawnSpoilers.new().run(context)
	var found: Array[Array] = []
	for plan in context.events().placements():
		found.append([plan.row_id(), map.world_to_tile(plan.placed_at())])
	return found

## How far `tile` is from the nearest of `tiles`.
func _distance_to(tile: Vector2i, tiles: Array[Vector2i]) -> float:
	var best := INF
	for from in tiles:
		best = minf(best, Vector2(tile - from).length())
	return best

## The open tile of `lot` nearest `tiles` that is not `refused`, and null-like INF where there is none:
## its distance.
func _nearest_distance(map: CityMap, lot: Rect2i, tiles: Array[Vector2i], refused: Dictionary) -> float:
	var best := INF
	for tile in map.rect_tiles(lot):
		if map.is_open(tile) and not refused.has(tile):
			best = minf(best, _distance_to(tile, tiles))
	return best

## The box a park is seen from at each of the lot's four corners: three tiles off the corner, as the
## junction box at a corner of a block is.
func _boxes(lot: Rect2i) -> Array[Array]:
	var boxes: Array[Array] = []
	for corner: Vector2i in [lot.position, Vector2i(lot.end.x, lot.position.y),
			Vector2i(lot.position.x, lot.end.y), lot.end]:
		var push := Vector2i(3 if corner.x >= lot.end.x else -3, 3 if corner.y >= lot.end.y else -3)
		var at := corner + push
		var tiles: Array[Vector2i] = [at, at + Vector2i.RIGHT, at + Vector2i.DOWN, at + Vector2i.ONE]
		boxes.append(tiles)
	return boxes

## Tiles a park is seen from beside each spoiler of the grid, `planned`: two tiles three off the side of the lot
## nearest that spoiler, level with it, as a route along the street beside the park passes it.
func _beside_the_grid(lot: Rect2i, planned: Array[Array]) -> Array[Array]:
	var boxes: Array[Array] = []
	for stood in planned:
		var at: Vector2i = stood[1]
		var to_the_side := {Vector2i.LEFT: at.x - lot.position.x, Vector2i.RIGHT: lot.end.x - 1 - at.x,
				Vector2i.UP: at.y - lot.position.y, Vector2i.DOWN: lot.end.y - 1 - at.y}
		var way := Vector2i.LEFT
		for side: Vector2i in to_the_side:
			if int(to_the_side[side]) < int(to_the_side[way]):
				way = side
		var out := at + way * (int(to_the_side[way]) + 3)
		var along := Vector2i(absi(way.y), absi(way.x))
		boxes.append([out, out + along])
	return boxes

## Whether a grid spoiler of `planned` stands within the strip of the park's tile nearest `tiles`.
func _strip_holds_one(map: CityMap, lot: Rect2i, tiles: Array[Vector2i], planned: Array[Array]) -> bool:
	var nearest := _nearest_distance(map, lot, tiles, {})
	var edge := Vector2i(-1, -1)
	# The first of the nearest tiles by row and then column, the one the phase measures the strip from.
	for tile in map.rect_tiles(lot):
		if map.is_open(tile) and is_equal_approx(_distance_to(tile, tiles), nearest):
			edge = tile
			break
	for stood in planned:
		var at: Vector2i = stood[1]
		if Vector2(at - edge).length() <= DawnSpoilers.SIGHT_STRIP:
			return true
	return false

## **Handed the tiles of a box at a corner of the park, the phase stands one thing more**, on the open
## tile of the park nearest those tiles, a row that stands and cannot end the day, unless a spoiler of
## the grid already stands in the strip beside that tile. Each of the lot's four corners is asked, and
## the tiles beside each of the grid's spoilers (`_beside_the_grid()`): the thing is added exactly where
## the grid leaves the strip empty, which on a lot of ten tiles is every corner, and beside a spoiler of
## the grid it is not.
func _test_a_park_seen_from_a_box_gets_one_thing_nearest_it_unless_the_strip_has_one(t: TestRunner,
		map: CityMap, lot: Rect2i, without: Array[Array]) -> void:
	var added := 0
	var left_alone := 0
	var stood_at: Array[Vector2i] = []
	for tiles in _boxes(lot) + _beside_the_grid(lot, without):
		var box: Array[Vector2i] = []
		box.assign(tiles)
		var planned := _planned(map, box, {})
		if _strip_holds_one(map, lot, box, without):
			left_alone += 1
			t.check(planned == without, "seen from %s a grid spoiler stands in the strip, so none is added"
					% [box[0]])
			continue
		added += 1
		t.check(planned.size() == without.size() + 1,
				"seen from %s one thing more than the grid stands (%d, the grid %d)"
				% [box[0], planned.size(), without.size()])
		if planned.size() != without.size() + 1:
			continue
		var extra: Array = planned.back()
		var at: Vector2i = extra[1]
		stood_at.append(at)
		t.check(is_equal_approx(_distance_to(at, box), _nearest_distance(map, lot, box, {})),
				"seen from %s it stands on the tile of the park nearest the box (%s)" % [box[0], at])
		var row := Shipped.rows().by_id(str(extra[0]))
		t.check(not row.ends_the_day() and not row.moves(),
				"seen from %s it is a thing that stands and cannot end the day (%s)" % [box[0], row.id()])
	t.check(added > 0 and left_alone > 0,
			"some corner of the park has the strip empty (%d) and some has a grid spoiler in it (%d)"
			% [added, left_alone])
	for i in stood_at.size():
		for j in range(i + 1, stood_at.size()):
			t.check(stood_at[i] != stood_at[j], "the corners it is added at are different tiles")

## **The grid is the grid it would be without the extra thing**: the plan seen from a box is the plan
## seen from nowhere with one thing after it, its rolls taken after the grid's on the same stream.
func _test_the_grid_is_the_same_with_and_without_it(t: TestRunner, map: CityMap, lot: Rect2i,
		without: Array[Array]) -> void:
	var boxes := _boxes(lot)
	var compared := 0
	for tiles in boxes:
		var box: Array[Vector2i] = []
		box.assign(tiles)
		if _strip_holds_one(map, lot, box, without):
			continue
		compared += 1
		var planned := _planned(map, box, {})
		t.check(planned.slice(0, without.size()) == without,
				"seen from %s the grid's spoilers stand as they do without it (%s against %s)"
				% [box[0], planned, without])
	t.check(compared > 0, "the grid is compared on a corner that is given one more (%d)" % compared)

## **Where a spoiler of the grid already stands in the strip, none is added**: the box is handed at the
## very tile a grid spoiler stands on, so the park's nearest tile is that one, and again the strip's
## width from it, and the plan is the one seen from nowhere.
func _test_a_grid_spoiler_on_the_tile_it_is_seen_from_leaves_nothing_more(t: TestRunner, map: CityMap,
		without: Array[Array]) -> void:
	var on: Vector2i = without[0][1]
	var tiles: Array[Vector2i] = [on]
	t.check(_planned(map, tiles, {}) == without,
			"a grid spoiler standing on the tile the park is seen from leaves nothing more")
	var beside: Array[Vector2i] = [on + Vector2i(int(DawnSpoilers.SIGHT_STRIP), 0)]
	t.check(_planned(map, beside, {}) == without,
			"nor does one standing the strip's width from it")

## **The thing stands where the day's routes allow it**: with the nearest tile and its neighbors refused,
## as tiles a route runs along are, it stands on the nearest tile that is not refused, and where every
## tile of the park is refused no body stands.
func _test_the_thing_stands_where_the_routes_allow_it(t: TestRunner, map: CityMap, lot: Rect2i,
		without: Array[Array]) -> void:
	var box: Array[Vector2i] = []
	for tiles in _boxes(lot):
		box.assign(tiles)
		if not _strip_holds_one(map, lot, box, without):
			break
	var nearest := _nearest_distance(map, lot, box, {})
	var refused := {}
	for tile in map.rect_tiles(lot):
		if _distance_to(tile, box) <= nearest + 1.5:
			refused[tile] = true
	var planned := _planned(map, box, refused)
	t.check(planned.size() == without.size() + 1 and not refused.has(planned.back()[1]),
			"with the tiles next the box refused it stands on one that is not (%s)"
			% [planned.back()[1] if not planned.is_empty() else null])
	if not planned.is_empty():
		t.check(is_equal_approx(_distance_to(planned.back()[1], box),
				_nearest_distance(map, lot, box, refused)), "and on the nearest of those that are allowed")
	var every := {}
	for tile in map.rect_tiles(lot):
		every[tile] = true
	t.check(_planned(map, box, every).is_empty(),
			"where every tile of the park is refused no body stands, the grid's included")

## **In a park with benches and trees every spoiler leaves her way past each bench and stands where no tree hides it**
## (`ParkGroundRule`), the grid's and the one she sees from the box. **Where the routes leave only ground the trees hide, they
## stand there rather than not at all**, and never against a bench.
func _test_nothing_stands_against_a_bench_or_behind_a_tree(t: TestRunner, bare: CityMap, lot: Rect2i) -> void:
	var map := bare.copy()
	var layout := BlockLayout.new()
	layout.carve_open_ground(lot)
	map.carve_block(USED, layout)
	var park := map.park_furniture(USED)
	var stood := 0
	var against: Array[Vector2i] = []
	var hidden: Array[Vector2i] = []
	var seen_from: Array[Array] = [[]]
	for bench in park.benches():
		seen_from.append([map.world_to_tile(bench.at())])
	for from in seen_from:
		var tiles: Array[Vector2i] = []
		tiles.assign(from)
		for planned in _planned(map, tiles, {}):
			stood += 1
			var tile: Vector2i = planned[1]
			if not park.leaves_her_way(map.tile_to_world(tile), Shipped.rows().by_id(planned[0]).obstructs_within()):
				against.append(tile)
			if park.share_hidden(map.tile_to_world(tile), ParkGroundRule.SOMEBODY) > 0.0:
				hidden.append(tile)
	t.check(park.benches().size() >= 3 and stood > 0 and against.is_empty(),
			"none of %d spoilers stands against a bench (not at %s)" % [stood, against])
	t.check(park.trees().size() >= 3 and hidden.is_empty(), "and no tree hides one (not at %s)" % [hidden])
	var in_sight := {}
	for tile in map.rect_tiles(lot):
		if park.share_hidden(map.tile_to_world(tile), ParkGroundRule.SOMEBODY) == 0.0:
			in_sight[tile] = true
	var none: Array[Vector2i] = []
	var behind := _planned(map, none, in_sight)
	t.check(not behind.is_empty(), "with only hidden ground left the park is spoiled on that (%d)" % behind.size())
	t.check(behind.all(func(planned: Array) -> bool:
		return park.leaves_her_way(map.tile_to_world(planned[1] as Vector2i), Shipped.rows().by_id(planned[0] as String).obstructs_within())),
			"and none of them stands against a bench")
	_test_a_cell_its_benches_fill_gives_its_thing_to_the_ground_beside_it(t, map, lot)

## With only a few tiles of the park left, wherever they are, the tiles two quarters take may be next to one another: a quarter
## whose thing would stand on a neighbor's goes without.
func _test_where_little_ground_is_left_no_two_stand_on_each_other(t: TestRunner, map: CityMap, lot: Rect2i) -> void:
	var left := Vector2i(4, 4)
	var stood := 0
	for row in range(0, lot.size.y - left.y + 1, 2):
		for column in range(0, lot.size.x - left.x + 1, 2):
			var refused := {}
			for tile in map.rect_tiles(lot):
				if not Rect2i(lot.position + Vector2i(column, row), left).has_point(tile):
					refused[tile] = true
			var none: Array[Vector2i] = []
			var planned := _planned(map, none, refused)
			stood += planned.size()
			_check_none_stand_on_each_other(t, planned)
	t.check(stood > 1, "and some do stand there (%d)" % stood)

func _check_none_stand_on_each_other(t: TestRunner, planned: Array[Array]) -> void:
	for one in planned.size():
		for other in one:
			t.check(Vector2((planned[one][1] as Vector2i) - (planned[other][1] as Vector2i)).length() >= 2.0,
					"no two of them stand on each other")

## **A used park keeps as many things as its grid has cells where only its benches are in the way**: with every tile of one quarter
## that is clear of the benches refused, as tiles a route runs along are, the quarter's thing stands elsewhere in the park, two
## tiles or more from the others.
func _test_a_cell_its_benches_fill_gives_its_thing_to_the_ground_beside_it(t: TestRunner, map: CityMap, lot: Rect2i) -> void:
	var park := map.park_furniture(USED)
	var none: Array[Vector2i] = []
	var many := _planned(map, none, {}).size()
	_test_where_little_ground_is_left_no_two_stand_on_each_other(t, map, lot)
	var asked := 0
	for quarter: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE]:
		var ground := Rect2i(lot.position + quarter * lot.size / 2, lot.size / 2)
		var refused := {}
		for tile in map.rect_tiles(ground):
			if park.leaves_her_way(map.tile_to_world(tile), 1.0):
				refused[tile] = true
		if refused.size() == ground.get_area():
			continue
		asked += 1
		var planned := _planned(map, none, refused)
		t.check(planned.size() == many, "with only a bench's ground left in quarter %s the park still has its %d things (%d)" % [quarter, many, planned.size()])
		_check_none_stand_on_each_other(t, planned)
	t.check(asked > 0, "a quarter of the park has a bench (%d)" % asked)
