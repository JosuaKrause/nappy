extends RefCounted
## What the game asks of a made city's map (`CityMap`, `WorldMap`), for `game/crates/facts/tests/old_game/the_city.rs` and
## `the_scenes.rs`. Asked by `cities.gd`, where every question's name ends with the city's seed, and by `scenes.gd`, where
## it ends with the scene and the state it is asked in.
##
## The day's record of the ground is filled by hand before the last questions: tiles that a soft seal and bodies shut, drawn
## like every other input. No street is closed here: closed ground is asked by the proof of the closures.

const Asking := preload("../base/asking.gd")
const Inputs := Asking.Inputs
const Answers := Asking.Answers

const _NOWHERE := Vector3i(-99, -99, -99)


func ask_all(asking: Asking, map: CityMap, label: String) -> void:
	var ask := func(name: String, question: Callable, rarer := 1) -> void:
		asking.ask("%s %s" % [name, label], question.bind(map), rarer)
	# What draws no input is asked once.
	var ask_once := func(name: String, question: Callable) -> void:
		asking.ask("%s %s" % [name, label], question.bind(map), 1000000, 1)
	ask_once.call("the whole city", _whole)
	ask_once.call("the tutorial's ground", _tutorial)
	ask.call("a tile", _tile)
	ask.call("a block", _block, 10)
	ask_once.call("a park", _park)
	ask_once.call("a calm edge", _calm_edge)
	ask.call("a street", _street, 10)
	ask.call("a kind of street", _kind)
	ask.call("a place", _place, 10)
	ask.call("a body on the main road", _body)
	ask.call("a wall between", _wall)
	ask.call("a line", _line)
	_fill_the_day(map, label)
	ask.call("a line today", _line)
	ask.call("a tile today", _tile_today)
	ask_once.call("the ground today", _ground_today)


## What an authored scene makes of the ground, one tile after another and all of it. `is_laid` where no day has painted the
## map, so that its chalk marks are those of the city as laid: a day's are asked by the proof of the streets.
func ask_of_a_scene(asking: Asking, map: CityMap, label: String, is_laid: bool) -> void:
	asking.ask("a tile of the scene %s" % label, _scene_tile.bind(map))
	asking.ask("the ground of the scene %s" % label, _scene_ground.bind(map, is_laid), 1000000, 1)


func _scene_tile(i: Inputs, o: Answers, map: CityMap) -> void:
	var tile := _any_tile(i, map)
	o.whole(map.tile_at(tile))
	# A map without one cannot be asked whether a tile is in its stretch: nobody does.
	o.yes(map.has_stretch() and map.in_stretch(tile))
	o.yes(map.is_void(tile))
	o.yes(map.is_cut_off(tile))
	o.yes(map.is_open(tile))
	o.whole(map.tile_type_at_world(map.tile_to_world(tile)))


func _scene_ground(_i: Inputs, o: Answers, map: CityMap, is_laid: bool) -> void:
	o.yes(map.has_stretch())
	_digest(o, Array(map.tile_types()))
	for type: GameEnums.TileType in GameEnums.TileType.values():
		_digest_of_cells(o, map.tiles_of_type(type))
	_digest_of_cells(o, map.calm_tiles())
	_digest(o, Array(map.walk_tiles()))
	_digest(o, Array(map.walk_field(map.world_to_tile(map.doorstep_world_position()))))
	for mover in _movers():
		_digest(o, Array(map.ground_for(mover)))
	if is_laid:
		_cells(o, map.chalk_marks().tiles())


## A long list as its length and one number that goes over all of it, in 64 bits that wrap.
func _digest(o: Answers, numbers: Array) -> void:
	var sum := 0
	for number: int in numbers:
		sum = sum * 1000003 + number
	o.whole(numbers.size())
	o.whole(sum)


func _digest_of_cells(o: Answers, tiles: Array) -> void:
	var numbers := []
	for tile: Vector2i in tiles:
		numbers.append(tile.y * 1000 + tile.x)
	_digest(o, numbers)


func _digest_of_streets(o: Answers, segments: Array[StreetNetwork.Segment]) -> void:
	var numbers := []
	for segment in segments:
		var key := segment.key()
		numbers.append((key.y * 1000 + key.x) * 2 + key.z)
	_digest(o, numbers)


## The ground as a new day finds it: no body, no seal and no hold.
func empty_the_day(map: CityMap) -> void:
	map.clear_day_obstructions()
	map.clear_day_soft_seals()
	map.clear_day_holds()


## Paints `map` as `day` has it when the arcs of its blocks were told of each day before.
func paint_the_day(map: CityMap, day: int) -> void:
	empty_the_day(map)
	var state := CityState.new()
	for each in range(1, day + 1):
		state.begin_day(map.plans_by_block(), each)
	map.repaint(state)


## The ground of day 13, when the arcs of its blocks are far on.
func ask_of_a_later_day(asking: Asking, map: CityMap, seed_value: int) -> void:
	paint_the_day(map, 13)
	asking.ask("a tile %d" % seed_value, _tile.bind(map))
	asking.ask("a wall between %d" % seed_value, _wall.bind(map))


func _cells(o: Answers, tiles: Array) -> void:
	o.whole(tiles.size())
	for tile: Vector2i in tiles:
		o.cell(tile)


func _cell_rect(o: Answers, rect: Rect2i) -> void:
	o.cell(rect.position)
	o.cell(rect.size)


func _key(o: Answers, segment: StreetNetwork.Segment) -> void:
	var key := segment.key() if segment != null else _NOWHERE
	o.cell(Vector2i(key.x, key.y))
	o.whole(key.z)


func _whole(_i: Inputs, o: Answers, map: CityMap) -> void:
	o.whole(map.city_seed())
	o.place(map.world_size())
	_key(o, ClosurePlanner.home_street(map))
	o.whole(RegionPlanner.home_region(map))
	o.cell(map.home_tile())
	o.place(map.home_world_position())
	o.place(map.doorstep_world_position())
	_cells(o, map.doorstep_tiles())
	o.place(map.stepping_out_position())
	o.yes(map.has_power_station())
	_key(o, map.power_station_door_street())
	o.place(map.power_station_door_position())
	o.number(map.mean_tile_of_walk())
	o.whole(map.outside_depth())
	o.whole(map.least_building_rows())
	o.cell(CityGenerator.swing_park(map))
	o.places(PackedVector2Array(map.post_positions()))
	_digest_of_cells(o, map.post_tiles().keys())
	o.places(MastSites.possible_door_points(map))
	_digest_of_streets(o, RegionPlanner.boundary_segments(map))
	_digest_of_streets(o, map.street_segments())
	_digest(o, range(-1, StreetNetwork.node_total() + 1).map(map.region_of_node))
	for type: GameEnums.TileType in [GameEnums.TileType.ALLEY, GameEnums.TileType.CROSSING, GameEnums.TileType.HOME]:
		_digest_of_cells(o, map.tiles_of_type(type))


func _tutorial(_i: Inputs, o: Answers, map: CityMap) -> void:
	var ground := map.tutorial_ground()
	o.yes(ground != null)
	if ground == null:
		return
	_cells(o, ground.park_blocks())
	_cells(o, ground.plain_blocks())
	for key in ground.marked_streets():
		o.cell(Vector2i(key.x, key.y))
		o.whole(key.z)
	for rect in ground.paving_kept_off():
		_cell_rect(o, rect)


func _any_tile(i: Inputs, map: CityMap) -> Vector2i:
	var x := i.whole(-3, map.size_in_tiles().x + 2)
	return Vector2i(x, i.whole(-3, map.size_in_tiles().y + 2))


func _tile(i: Inputs, o: Answers, map: CityMap) -> void:
	var tile := _any_tile(i, map)
	o.yes(map.in_bounds(tile))
	o.yes(map.is_walkable(tile))
	o.yes(map.is_street(tile))
	o.yes(map.is_carriageway(tile))
	o.yes(map.is_crossing(tile))
	o.yes(map._open(tile.x, tile.y))
	o.cell(map.pavement_inward(tile))
	o.cell(map.corridor_offsets(tile))
	o.cell(map.street_runs_along(tile))
	o.cell(map.junction_box_at(tile))
	_cell_rect(o, map.alley_at(tile))
	_cell_rect(o, map.lot_at(tile))
	o.yes(map.is_in_a_through_alley(tile))
	o.yes(map.is_on_home_block(tile))
	o.whole(map.street_kind_at(true, tile))
	o.whole(map.street_kind_at(false, tile))
	o.yes(map.is_driveable_at(true, tile))
	o.yes(map.is_driveable_at(false, tile))
	o.number(map.road_px_at(tile))
	o.place(map.tile_to_world(tile))
	for layers: int in [Mover.GROUND, Mover.POSTS, Mover.STREETS, Mover.GROUND | Mover.POSTS | Mover.STREETS]:
		o.yes(map._ground_lets(tile, layers))


func _any_block(i: Inputs) -> Vector2i:
	return i.cell(-1, 11)


func _block(i: Inputs, o: Answers, map: CityMap) -> void:
	var block := _any_block(i)
	_cell_rect(o, ClosurePlanner.calm_area_rect(map, block))
	o.cell(map.anchor_of(block))
	_cell_rect(o, map.lot_blocks(block))
	o.whole(map.calm_lot_blocks(block))
	_cell_rect(o, map.lot_rect(block))
	o.whole(map.starting_purpose(block))
	o.yes(map.has_plan_for(block))
	o.yes(map.layout_of(block) != null)
	_cells(o, map.perimeter_tiles(block))
	o.place(map.swing_position(block))


## Every park of the city at each asking: which seed its paths and its things are drawn from is the map's to say.
func _park(_i: Inputs, o: Answers, map: CityMap) -> void:
	for block: Vector2i in map.blocks_with_layouts():
		var park := map.park_layout(block)
		o.yes(park != null)
		if park == null:
			continue
		_cell_rect(o, park.playground())
		o.text(park.middle())
		o.rect(park.way_in())
		o.place(park.paths().meets())
		var furniture := map.park_furniture(block)
		o.yes(furniture.playground() != null)
		o.whole(furniture.benches().size())
		o.whole(furniture.solids().size())
		for thing in furniture.solids():
			o.place(thing.at())


func _calm_edge(_i: Inputs, o: Answers, map: CityMap) -> void:
	for block: Vector2i in map.blocks_with_layouts():
		if map.layout_of(block).has_open_ground():
			_cells(o, map.calm_edge(block).cells())
			_cells(o, map.calm_edge(block).frontage())


func _street(i: Inputs, o: Answers, map: CityMap) -> void:
	var segments := map.street_network().segments()
	var segment := segments[i.whole(0, segments.size() - 1)]
	_key(o, segment)
	o.yes(map.has_street(segment.key()))
	o.yes(map.is_hard_blocker(segment.key()))
	o.yes(map.is_main_road_segment(segment))
	o.yes(TutorialRoute.is_a_precinct(map, segment))
	o.whole(RegionPlanner.ground_region_of(map, segment))
	o.yes(map.wall_stands_at_a(segment.key(), i.yes()))
	o.places(PackedVector2Array(RegionPlanner.door_positions(map, segment)))


func _kind(i: Inputs, o: Answers, map: CityMap) -> void:
	var vertical := i.yes()
	var index := i.whole(-1, 12)
	var along := i.whole(-3, 220)
	o.whole(map.street_kind(vertical, index, along))
	o.yes(map.is_driveable(vertical, index, along))
	o.yes(map.is_main_road(vertical, index))


func _place(i: Inputs, o: Answers, map: CityMap) -> void:
	var place := i.ground()
	o.cell(map.world_to_tile(place))
	o.cell(map.block_at(place))
	o.cell(map.lot_holding(place))
	o.rect(map.tile_rect_to_world(Rect2i(map.world_to_tile(place), i.cell(0, 9))))


## A few tiles side by side, near the main road more often than not.
func _body(i: Inputs, o: Answers, map: CityMap) -> void:
	var left := map.lattice().up().start_of(map.main_road_corridor())
	var tiles: Array[Vector2i] = []
	var x := left + i.whole(-6, 12)
	var y := i.whole(0, map.size_in_tiles().y - 1)
	for step in i.whole(0, 4):
		tiles.append(Vector2i(x + step, y))
	o.yes(map.main_road_has_any_of(tiles))


## Two places up to twelve tiles apart, on the edges and corners of tiles as often as inside them.
func _ends(i: Inputs, map: CityMap) -> PackedVector2Array:
	var tile := _any_tile(i, map)
	var from := map.grid().start_of(tile)
	if i.yes():
		from.x += i.between(0.0, 32.0)
	if i.yes():
		from.y += i.between(0.0, 32.0)
	if i.whole(0, 3) == 0:
		var other := tile + i.cell(-6, 6)
		return PackedVector2Array([from, map.grid().start_of(other)])
	var x := i.between(-200.0, 200.0)
	var away := Vector2(x, i.between(-200.0, 200.0))
	var bend := i.whole(0, 5)
	if bend == 0:
		away.x = 0.0
	elif bend == 1:
		away.y = 0.0
	elif bend == 2:
		away.y = away.x
	return PackedVector2Array([from, from + away])


func _wall(i: Inputs, o: Answers, map: CityMap) -> void:
	var ends := _ends(i, map)
	o.yes(map.wall_between(ends[0], ends[1]))
	var depth := i.between(1.0, 32.0)
	var thin := i.between(1.0, 32.0)
	o.yes(map.wall_between(ends[0], ends[1], depth, thin))


func _movers() -> Array[Mover]:
	return [Mover.lattice(), Mover.ground(), Mover.on_foot(), Mover.put_down(), Mover.vehicle(),
		Mover.of(Mover.GROUND | Mover.WALKER_GROUND), Mover.of(Mover.TODAY)]


func _line(i: Inputs, o: Answers, map: CityMap) -> void:
	var ends := _ends(i, map)
	var own := {}
	var beside := map.world_to_tile(ends[0])
	for _one in i.whole(0, 4):
		own[beside + i.cell(-2, 2)] = true
	o.yes(map.clear_line(ends[0], ends[1]))
	for mover in _movers():
		o.yes(map.clear_line(ends[0], ends[1], mover))
		o.yes(map.clear_line(ends[0], ends[1], mover, own))
		o.yes(map.step_is_clear(ends[0], ends[1], mover))


## Shuts ground for the day: small patches of a soft seal and of bodies, one in six of which gives way.
func _fill_the_day(map: CityMap, label: String) -> void:
	var i := Inputs.new("the day %s" % label)
	for _patch in 400:
		for tile in _patch_of(i, map):
			map.seal_soft_tile(tile)
	for number in 800:
		var tiles := _patch_of(i, map)
		map.obstruct_tiles(number + 1, tiles, i.whole(0, 5) == 0)
	for number in 100:
		map.release_obstruction(i.whole(1, 800))


func _patch_of(i: Inputs, map: CityMap) -> Array[Vector2i]:
	var at := _any_tile(i, map)
	var size := i.cell(1, 3)
	return map.rect_tiles(Rect2i(at, size))


func _tile_today(i: Inputs, o: Answers, map: CityMap) -> void:
	var tile := _any_tile(i, map)
	o.yes(map.is_obstructed(tile))
	for mover in _movers():
		o.yes(map.passable(tile, mover))
		o.yes(map.is_clear_today(tile, mover))


func _ground_today(_i: Inputs, o: Answers, map: CityMap) -> void:
	_digest_of_cells(o, map.obstructed_tiles().keys())
	_digest_of_cells(o, map.tiles_shut_to(Mover.TODAY).keys())
	for mover in _movers():
		var ground := map.ground_for(mover)
		o.whole(ground.size())
		o.whole(ground.count(WorldMap.BLOCKED))
		o.whole(ground.find(WorldMap.BLOCKED))
		o.whole(ground.rfind(WorldMap.BLOCKED))
