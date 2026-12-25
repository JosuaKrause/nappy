extends RefCounted
## The route's own curbstones, tinted whole: `City.tint_the_route()` re-sets cells on `_ground`
## itself where the walk marks the kerb (`RouteSource.marks_the_kerb_at()`, a day's tree at
## `Corridor.depth(tile) == 0`), the same street-grained membership
## `RouteTree.streets_on_the_walk()`/`is_on_the_tree()` and `GroundTiles.source_for` already answer
## independently, but past a courtyard's archway that no route walks past (`ArchwayTintEnd`, whose
## own rules are `test_archway_tint_end.gd`'s).
##
## Checks every neighborhood as its ground becomes resident, then revisits it after eviction.
## A real city is needed to check both route planning and lazy visual reconstruction.

## Built only by the test below, which needs a real scene tree rather than the bare
## `CityMap`/`RouteTree` pair every other route test works from directly.
const CITY_SCENE := preload("res://scenes/world/city.tscn")
const GroundCells := preload("res://tests/ground_cells.gd")
## The seed of the run the city is handed (`RunCity.started_run()`).
const RUN_SEED := 2

## What `_visit_every_neighborhood()` read off the ground: each cell's source id and atlas coordinates.
class VisitedCells extends RefCounted:
	var sources := {}
	var atlas := {}

func run(t: TestRunner) -> void:
	_test_the_route_kerb_tint_matches_the_cells_the_tree_carries(t)
	_test_a_tutorial_day_is_tinted_on_the_lesson_streets_and_not_on_the_open_ones(t, 1,
			DaySpec.TutorialWalk.FIRST)
	_test_a_tutorial_day_is_tinted_on_the_lesson_streets_and_not_on_the_open_ones(t, 2,
			DaySpec.TutorialWalk.SECOND)


## The route's own curbstones, tinted whole: `City.tint_the_route()` re-sets cells on `_ground`
## itself where the day's tree marks the kerb, at `Corridor.depth(tile) == 0`, the same
## street-grained membership `RouteTree.streets_on_the_walk()`/`is_on_the_tree()` and
## `GroundTiles.source_for` already answer independently, so this test recomputes the expected set
## from those rather than trusting the paint to have used its own inputs correctly, and checks `_ground`'s cells directly since there
## is no second layer to read back.
func _test_the_route_kerb_tint_matches_the_cells_the_tree_carries(t: TestRunner) -> void:
	var kerb_sources := GroundTiles.ROUTE_KERB_SOURCES

	var run := RunCity.started_run(RUN_SEED)
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	RunCity.build(city, run, CityGenerator.generate(90210, Lattices.game()))

	# Day 5: no tutorial route is handed to the city (day 1's is the suite's other case), and this
	# city's tree walks a street there only partway, the case check 2 below is about.
	var day := 5
	var state := CityState.new()
	state.begin_day(city.map().plans_by_block(), day)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("m145-route-kerbs:closures:%d" % day)
	city.start_day(state, day, rng)

	var tree := city.streets().route_tree()
	var corridor := Corridor.of(tree)
	var expected := {}
	# The kerb tiles of a street on the tree that the tint leaves plain all the same: segment key ->
	# {tile: true}.
	var left_plain := {}
	# Every kerb tile in the map, grouped by street segment, with which of them sit at depth 0 --
	# the mark says *this street*, not *this sidewalk*, so the checks below ask whether a segment
	# is tinted whole on both sides or not at all, never a lone tile or a stretch of one.
	var tiles_by_segment := {}
	for y in city.map().size_in_tiles().y:
		for x in city.map().size_in_tiles().x:
			var tile := Vector2i(x, y)
			var source := GroundTiles.source_for(city.map(), tile, day)
			if not (source in kerb_sources):
				continue
			var segment := city.map().street_network().segment_containing(tile)
			if not segment:
				continue
			var entry: Dictionary = tiles_by_segment.get(segment.key(), {"tiles": {}, "sources": {}})
			(entry["tiles"] as Dictionary)[tile] = true
			(entry["sources"] as Dictionary)[source] = true
			tiles_by_segment[segment.key()] = entry
			if corridor.depth(tile) != 0:
				continue
			if tree.marks_the_kerb_at(tile):
				expected[tile] = true
			else:
				var plain: Dictionary = left_plain.get(segment.key(), {})
				plain[tile] = true
				left_plain[segment.key()] = plain
	t.check(expected.size() > 0, "the sweep found kerb tiles at depth 0 to check (%d)"
			% expected.size())

	var twin_source_ids := {}
	for source: int in kerb_sources:
		twin_source_ids[GroundTiles.route_twin_of(source)] = true

	var twinned := {}
	var observed := _visit_every_neighborhood(t, city)
	for cell: Vector2i in observed.sources:
		if twin_source_ids.has(observed.sources[cell]):
			twinned[cell] = true
	t.check(twinned.size() == expected.size(),
			"Ground carries a route-kerb twin on exactly the kerb tiles the walk marks "
			+ "(%d expected, %d twinned)" % [expected.size(), twinned.size()])
	for cell: Vector2i in twinned:
		t.check(expected.has(cell), "twinned cell %s is a kerb tile the walk marks" % cell)
	for tile: Vector2i in expected:
		var plain_source := GroundTiles.source_for(city.map(), tile, day)
		var expected_atlas := GroundLayers.atlas_coords_for(plain_source, city.map().city_seed(), tile,
				city.scenery_ground.tile_set())
		t.check(observed.sources.get(tile, -1) == GroundTiles.route_twin_of(plain_source),
				"Ground's cell at %s carries its kerb source's route twin" % tile)
		t.check(observed.atlas.get(tile, Vector2i(-1, -1)) == expected_atlas,
				"Ground's twinned cell at %s keeps the atlas coordinates the plain source would have had"
				% tile)
	var chunks_before: Array[int] = []
	for layer: SceneryRegion in city.scenery_ground.chunks().values():
		chunks_before.append(layer.get_instance_id())
	var revisited := _visit_every_neighborhood(t, city, true)
	t.check(chunks_before.any(func(id: int) -> bool: return not is_instance_valid(instance_from_id(id))),
			"revisiting the city crosses retention boundaries and frees ground chunks")
	t.check(observed.sources == revisited.sources and observed.atlas == revisited.atlas,
			"every revisited cell reconstructs the same route tint and seeded atlas variant")

	# 1. Whole or nothing: every real street segment is tinted on both kerb lines, every tile, or
	# not at all -- `RouteTree.is_on_the_tree(key)` is the independent, whole-segment membership
	# question, and this checks tile by tile that `Corridor.depth()` agrees with it exactly rather
	# than trusting the two were built the same way.
	var on_tree_segments := 0
	var off_tree_segments := 0
	for key: Vector3i in tiles_by_segment:
		var entry: Dictionary = tiles_by_segment[key]
		var segment_tiles: Dictionary = entry["tiles"]
		var segment_sources: Dictionary = entry["sources"]
		var tinted_count := 0
		for tile: Vector2i in segment_tiles:
			if expected.has(tile):
				tinted_count += 1
		if left_plain.has(key):
			continue
		if tree.is_on_the_tree(key):
			on_tree_segments += 1
			t.check(tinted_count == segment_tiles.size(),
					"street %s is on the tree, so every one of its %d kerb tiles is tinted (%d tinted)"
					% [key, segment_tiles.size(), tinted_count])
			t.check(segment_sources.size() == 2,
					"street %s carries kerb tiles on both its sides (%d distinct sources)"
					% [key, segment_sources.size()])
		else:
			off_tree_segments += 1
			t.check(tinted_count == 0,
					"street %s is not on the tree, so none of its kerb tiles are tinted (%d tinted)"
					% [key, tinted_count])
	t.check(on_tree_segments > 0, "the sweep found on-tree streets to check (%d)" % on_tree_segments)
	t.check(off_tree_segments > 0, "the sweep found off-tree streets to check (%d)" % off_tree_segments)

	# 2. A route that only walks part of a segment -- leaving it over a square, or ending at a calm
	# area partway along -- still tints the whole thing. Found independently of
	# `Corridor.depth()`: `RouteTree.branches_on(tile)` is non-empty on the exact cells a route
	# walks, so a segment where it is non-empty on some of the segment's kerb tiles and empty on
	# others (neither zero nor a whole pavement's worth) is a genuine partial run, and it still has
	# to come back tinted whole in the check above.
	var partial_run_found := false
	for key: Vector3i in tiles_by_segment:
		if not tree.is_on_the_tree(key) or left_plain.has(key):
			continue
		var segment_tiles: Dictionary = tiles_by_segment[key]["tiles"]
		var carried := 0
		for tile: Vector2i in segment_tiles:
			if not tree.branches_on(tile).is_empty():
				carried += 1
		var one_pavement: int = segment_tiles.size() / 2
		if carried > 0 and carried != one_pavement and carried != segment_tiles.size():
			partial_run_found = true
			var tinted_count := 0
			for tile: Vector2i in segment_tiles:
				if expected.has(tile):
					tinted_count += 1
			t.check(tinted_count == segment_tiles.size(),
					"street %s, walked by the tree on only %d of its %d kerb tiles, is tinted whole regardless"
					% [key, carried, segment_tiles.size()])
	t.check(partial_run_found,
			"the sweep found a street the tree only partly walked, to check (found one: %s)"
			% partial_run_found)

	# 3. A street the tree only crosses at a junction is never tinted. `RouteTree.gaps()` is
	# exactly that shape -- "one street of the tree crossing each end, and nothing of the tree on
	# the street itself" -- and a stretch of the main road the tree never walked is refused the
	# same way: its own pavements and carriageway are off the growth graph everywhere but at a
	# junction (`RouteTree._is_off_the_growths_graph`), so a main-road segment off the tree can
	# never carry a coloured cell to begin with.
	var gaps := tree.gaps()
	t.check(gaps.size() > 0, "the sweep found gap streets (crossed, not walked) to check (%d)"
			% gaps.size())
	for key: Vector3i in gaps:
		var entry: Dictionary = tiles_by_segment.get(key, {"tiles": {}})
		for tile: Vector2i in (entry["tiles"] as Dictionary):
			t.check(not expected.has(tile),
					"tile %s, on a street the tree only crosses at a junction, is not tinted" % tile)

	var main_road_off_tree := 0
	for key: Vector3i in tiles_by_segment:
		if key.z != 1 or key.x != city.map().main_road_corridor() or tree.is_on_the_tree(key):
			continue
		main_road_off_tree += 1
		for tile: Vector2i in (tiles_by_segment[key]["tiles"] as Dictionary):
			t.check(not expected.has(tile),
					"tile %s, on a main-road stretch the tree never walked, is not tinted" % tile)
	t.check(main_road_off_tree > 0,
			"the sweep found main-road streets off the tree to check (%d)" % main_road_off_tree)

	_check_the_plain_stretches_start_at_an_archway(t, city.map(), tiles_by_segment, left_plain)
	_check_what_a_route_walks_on_a_cut_street_is_tinted(t, city.map(), tree, tiles_by_segment,
			expected, left_plain)

	city.start_day(state, day + 1, RandomNumberGenerator.new(),
			DaySpec.for_section(DaySpec.Section.CITY, RunConfig.FINALE_LENGTH_SECONDS))
	var twinned_after_finale := 0
	var finale := _visit_every_neighborhood(t, city)
	for source: int in finale.sources.values():
		if twin_source_ids.has(source):
			twinned_after_finale += 1
	t.check(twinned_after_finale == 0,
			"the escape's dressing paints no route-kerb twin before its walk is handed in")

	city.free()

## **On a street a route turns off into a courtyard from, the plain curbs are exactly the ones past
## the far jamb of its archway**, on both sidewalks, seen from the end the yellow comes from: the
## opening itself has yellow before it. `left_plain` is what the ground was found to leave plain on
## streets the tree is on, whose twins were checked against the drawn cells above.
func _check_the_plain_stretches_start_at_an_archway(t: TestRunner, map: CityMap,
		tiles_by_segment: Dictionary, left_plain: Dictionary) -> void:
	t.check(left_plain.size() > 0,
			"the sweep found streets the yellow stops short on, to check (%d)" % left_plain.size())
	var archways: Array[Rect2i] = []
	for block: Vector2i in map.blocks_with_layouts():
		archways.append_array(map.layout_of(block).passage_rects())
	for key: Vector3i in left_plain:
		var segment := map.street_network().by_key(key)
		var axis := 0 if segment.horizontal else 1
		var plain: Dictionary = left_plain[key]
		var kerbs: Dictionary = tiles_by_segment[key]["tiles"]
		var stops_at_one := false
		for archway in archways:
			if not segment.tile_rect().grow(1).intersects(archway):
				continue
			var past_it := {}
			var short_of_it := {}
			for tile: Vector2i in kerbs:
				if tile[axis] >= archway.end[axis]:
					past_it[tile] = true
				if tile[axis] < archway.position[axis]:
					short_of_it[tile] = true
			stops_at_one = stops_at_one or plain == past_it or plain == short_of_it
		t.check(stops_at_one,
				"street %s is left plain from an archway's far jamb to its end (%d of %d kerb tiles)"
				% [key, plain.size(), kerbs.size()])

## **On a cut street every kerb tile a route walks is tinted, bar what lies past an archway it turns
## in at**: read off the branches' routes and the tree's own cells, never off `ArchwayTintEnd`, whose
## answer this is the check of. A route that begins in an archway is excused the cells abreast of it
## on the first street it takes, which reach past the jamb, a cell being longer than the opening;
## every other cell of it is asked, and so is every cell of the trunk and the spur, which no branch
## holds. A cell a route only ends at is not walked (`end_tiles()`).
func _check_what_a_route_walks_on_a_cut_street_is_tinted(t: TestRunner, map: CityMap, tree: RouteTree,
		tiles_by_segment: Dictionary, expected: Dictionary, left_plain: Dictionary) -> void:
	var cells := map.route_cells()
	var archways: Array[Rect2i] = []
	for block: Vector2i in map.blocks_with_layouts():
		archways.append_array(map.layout_of(block).passage_rects())
	var in_a_branch := {}
	var walked := {}
	for branch in tree.branches():
		for route: Array in branch.routes:
			var excused := _cells_turned_in_by(map, archways, route)
			for cell: Vector2i in route:
				in_a_branch[cell] = true
				if not excused.has(cell):
					walked[cell] = true
	for cell in tree.cells():
		if not in_a_branch.has(cell):
			walked[cell] = true
	var ends := tree.end_tiles()
	var asked := 0
	for cell: Vector2i in walked:
		var rect := cells.rect_of(cell)
		var segment := map.street_network().segment_containing(rect.position)
		if segment == null or not left_plain.has(segment.key()) or ends.has(rect.position):
			continue
		var kerbs: Dictionary = tiles_by_segment[segment.key()]["tiles"]
		for tile in map.rect_tiles(rect):
			if not kerbs.has(tile):
				continue
			asked += 1
			t.check(expected.has(tile),
					"tile %s, walked by a route on the cut street %s, is tinted" % [tile, segment.key()])
	t.check(asked > 0, "the sweep found walked kerb tiles on cut streets to check (%d)" % asked)

## The cells `route` turns in by, as a set: where it begins in one of `archways`, those of the first
## street it takes that lie abreast of the archway.
static func _cells_turned_in_by(map: CityMap, archways: Array[Rect2i], route: Array) -> Dictionary:
	var found := {}
	var cells := map.route_cells()
	var start := cells.rect_of(route[0])
	for archway in archways:
		if not archway.intersects(start):
			continue
		var taken: StreetNetwork.Segment = null
		for cell: Vector2i in route:
			var rect := cells.rect_of(cell)
			var segment := map.street_network().segment_containing(rect.position)
			if taken == null:
				taken = segment
			elif segment == null or segment.key() != taken.key():
				break
			if taken == null:
				continue
			var axis := 0 if taken.horizontal else 1
			if rect.position[axis] < archway.end[axis] and rect.end[axis] > archway.position[axis]:
				found[cell] = true
	return found

## **A tutorial day is tinted where its tree walks, and not along the streets the route leaves open**
## (inbox #1953 in misty-panda: the tint is on all days): with the day's tutorial route handed to the
## city as `main` hands it, every kerb tile of each of its lesson streets is drawn as its route twin
## (day 1's four; day 2's remembered four and the leg), and none of the streets the route leaves open
## is (day 1's park street; day 2's own and day 1's, the spur), since the yellow stops at the box on
## the park's corner (`TutorialRoute.left_open_units()`).
func _test_a_tutorial_day_is_tinted_on_the_lesson_streets_and_not_on_the_open_ones(t: TestRunner,
		day: int, walk: DaySpec.TutorialWalk) -> void:
	var run := RunCity.started_run(RUN_SEED)
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	RunCity.build(city, run, CityGenerator.generate(90210, Lattices.game()))
	var walks := TutorialWalks.on(city.map())
	var route := walks.route_for(walk)
	t.check(route != null, "the city lays a tutorial route for day %d" % day)
	if route == null:
		city.free()
		return
	city.use_tutorial_walks(walks)
	var state := CityState.new()
	state.begin_day(city.map().plans_by_block(), day)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("day-%d-kerbs:closures" % day)
	city.start_day(state, day, rng)

	var lesson_kerbs := 0
	for segment: StreetNetwork.Segment in route.lesson_streets():
		var drawn := _kerb_cells_drawn(city, segment.tile_rect(), day)
		for tile: Vector2i in drawn:
			lesson_kerbs += 1
			t.check(drawn[tile] == GroundTiles.route_twin_of(GroundTiles.source_for(city.map(), tile, day)),
					"day %d: the kerb at %s on a lesson street is drawn tinted" % [day, tile])
	t.check(lesson_kerbs > 0, "the sweep found lesson-street kerb tiles to check (%d)" % lesson_kerbs)

	var open_kerbs := 0
	var open_units := route.left_open_units()
	for index in range(0, open_units.size(), 2):
		var drawn := _kerb_cells_drawn(city, open_units[index], day)
		for tile: Vector2i in drawn:
			open_kerbs += 1
			t.check(drawn[tile] == GroundTiles.source_for(city.map(), tile, day),
					"day %d: the kerb at %s on a street the route leaves open is drawn plain" % [day, tile])
	t.check(open_kerbs > 0, "the sweep found open-street kerb tiles to check (%d)" % open_kerbs)
	city.free()

## The kerb cells inside `rect` as the city's ground draws them, `{tile: source id}`, the scenery
## from the source the ground paints from (`City.scenery_ground_source()`).
func _kerb_cells_drawn(city: City, rect: Rect2i, day := 1) -> Dictionary:
	var found := {}
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var tile := Vector2i(x, y)
			var plain := GroundTiles.source_for(city.map(), tile, day)
			if not (plain in GroundTiles.ROUTE_KERB_SOURCES):
				continue
			found[tile] = city.scenery_ground_source(tile)
	return found

## Samples every map cell from its real resident region. Small destination views keep
## other neighborhoods free to unload; the reverse pass proves reconstruction after eviction.
func _visit_every_neighborhood(t: TestRunner, city: City, reverse := false) -> VisitedCells:
	var keys := city.scenery_ground.keys_in(city.map().tile_rect_to_world(
			Rect2i(Vector2i.ZERO, city.map().size_in_tiles())))
	if reverse:
		keys.reverse()
	var sources := {}
	var atlas := {}
	for key: Vector2i in keys:
		city.prepare_scenery_in(SceneryGround.bounds(key, city.map().grid()))
		t.check(city.scenery_ground.chunks().has(key), "visited neighborhood %s has a ground owner" % key)
		for y in SceneryGround.CHUNK_TILES:
			for x in SceneryGround.CHUNK_TILES:
				var tile := key * SceneryGround.CHUNK_TILES + Vector2i(x, y)
				if not Rect2i(Vector2i.ZERO, city.map().size_in_tiles()).has_point(tile):
					continue
				var source := GroundCells.source_id(city.scenery_ground, tile)
				if source >= 0:
					sources[tile] = source
					atlas[tile] = GroundCells.atlas_coords(city.scenery_ground, tile)
	var visited := VisitedCells.new()
	visited.sources = sources
	visited.atlas = atlas
	return visited
