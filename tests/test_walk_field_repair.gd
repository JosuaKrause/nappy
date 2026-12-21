extends RefCounted
## `WalkFieldRepair`: a walk field made over for more shut ground is exactly the field a sweep laid
## over all of it gives. **The one real object here is the city's own sweep** (`CityMap.walk_field()`
## on a street lattice drawn by hand), because what the repair has to equal is that sweep: a fake of
## it would restate the repair. Nothing else is built.

const WIDTH := 24
const HEIGHT := 16
## The streets of the lattice: sidewalk rows and columns, with loops, dead ends and a cul-de-sac.
const ROWS: Array[int] = [2, 7, 12]
const COLUMNS: Array[int] = [3, 11, 19]

func run(t: TestRunner) -> void:
	_test_a_detour_lengthens_the_tiles_that_walked_through_the_shut_one(t)
	_test_a_tile_nothing_else_leads_to_is_left_unreached(t)
	_test_a_tile_with_another_way_in_keeps_its_distance(t)
	_test_a_step_off_the_end_of_a_row_is_not_a_step_onto_the_next(t)
	_test_the_sources_own_tile_cannot_be_made_over(t)
	_test_tiles_shut_one_at_a_time_and_all_at_once_are_the_sweeps_over_them(t)

func _lattice() -> CityMap:
	var map := CityMap.new(Lattices.game(), Vector2i(WIDTH, HEIGHT))
	map.fill_rect(Rect2i(0, 0, WIDTH, HEIGHT), GameEnums.TileType.BUILDING)
	for y in ROWS:
		map.fill_rect(Rect2i(0, y, WIDTH, 1), GameEnums.TileType.SIDEWALK)
	for x in COLUMNS:
		map.fill_rect(Rect2i(x, 0, 1, HEIGHT), GameEnums.TileType.SIDEWALK)
	map.lay_home(Rect2i(0, 1, 1, 1))
	return map

func _door(map: CityMap) -> Vector2i:
	return map.world_to_tile(map.doorstep_world_position())

func _flat(tile: Vector2i) -> int:
	return tile.y * WIDTH + tile.x

func _flats(tiles: Array[Vector2i]) -> PackedInt32Array:
	var found := PackedInt32Array()
	for tile in tiles:
		found.append(_flat(tile))
	return found

func _set_of(tiles: Array[Vector2i]) -> Dictionary:
	var found := {}
	for tile in tiles:
		found[tile] = true
	return found

## The sweep over `before` and then `more` made over, and the one laid over both at once.
func _made_over_and_swept(map: CityMap, before: Array[Vector2i],
		more: Array[Vector2i]) -> Array[PackedInt32Array]:
	var field := map.walk_field(_door(map), _set_of(before))
	var all := before.duplicate()
	all.append_array(more)
	return [WalkFieldRepair.shut_more(field, WIDTH, _flats(more)),
			map.walk_field(_door(map), _set_of(all))]

func _test_a_detour_lengthens_the_tiles_that_walked_through_the_shut_one(t: TestRunner) -> void:
	var map := _lattice()
	# The top street's tile (6, 2) shut: the way east goes down column 3, along row 7 and up column 11.
	var more: Array[Vector2i] = [Vector2i(6, 2)]
	var field := map.walk_field(_door(map))
	var both := _made_over_and_swept(map, [], more)
	t.check(map.distance_at(both[1], Vector2i(12, 2)) > map.distance_at(field, Vector2i(12, 2)),
			"the way past the shut tile is longer than the one it cut (the case is not vacuous)")
	t.check(both[0] == both[1], "the field made over for it is the sweep laid over it")

func _test_a_tile_nothing_else_leads_to_is_left_unreached(t: TestRunner) -> void:
	var map := _lattice()
	# Column 19's top end (19, 0) and (19, 1) is reached only through (19, 2).
	var more: Array[Vector2i] = [Vector2i(19, 2)]
	var field := map.walk_field(_door(map))
	var both := _made_over_and_swept(map, [], more)
	t.check(map.distance_at(field, Vector2i(19, 0)) >= 0 and map.distance_at(both[0], Vector2i(19, 0)) < 0,
			"the column's end is reached before and not after (the case is not vacuous)")
	t.check(both[0] == both[1], "tiles no way leads to are unreached, as the sweep leaves them")
	# A tile ringed by four shut ones is left unreached though it was reached.
	var ring: Array[Vector2i] = [Vector2i(19, 3), Vector2i(19, 1), Vector2i(18, 2), Vector2i(20, 2)]
	var ringed := _made_over_and_swept(map, [], ring)
	t.check(map.distance_at(ringed[0], Vector2i(19, 2)) < 0 and ringed[0] == ringed[1],
			"a tile every neighbour of which is shut is unreached, as the sweep leaves it")

func _test_a_tile_with_another_way_in_keeps_its_distance(t: TestRunner) -> void:
	var map := _lattice()
	# A two-wide street: shutting one of its tiles leaves the one beside it a way in.
	map.fill_rect(Rect2i(8, 3, 1, 4), GameEnums.TileType.SIDEWALK)
	map.fill_rect(Rect2i(9, 3, 1, 4), GameEnums.TileType.SIDEWALK)
	var more: Array[Vector2i] = [Vector2i(8, 4), Vector2i(9, 5)]
	var both := _made_over_and_swept(map, [], more)
	t.check(both[0] == both[1], "a tile with a way in left keeps the distance it had")

func _test_a_step_off_the_end_of_a_row_is_not_a_step_onto_the_next(t: TestRunner) -> void:
	var map := _lattice()
	# The row's last tile and the next row's first: not neighbours, whatever the flat indices say.
	var more: Array[Vector2i] = [Vector2i(WIDTH - 1, 7), Vector2i(19, 6)]
	var both := _made_over_and_swept(map, [], more)
	t.check(both[0] == both[1], "tiles at a row's ends are made over as the sweep lays them")

func _test_the_sources_own_tile_cannot_be_made_over(t: TestRunner) -> void:
	var map := _lattice()
	var field := map.walk_field(_door(map))
	var more: Array[Vector2i] = [_door(map)]
	t.check(WalkFieldRepair.shut_more(field, WIDTH, _flats(more)).is_empty(),
			"shutting the tile the sweep starts from is answered with nothing, for a fresh sweep")

## Random sets of shut tiles on the lattice, added to a random earlier set, all at once and one by
## one: every made-over field is the sweep over everything shut.
func _test_tiles_shut_one_at_a_time_and_all_at_once_are_the_sweeps_over_them(t: TestRunner) -> void:
	var map := _lattice()
	var streets: Array[Vector2i] = []
	for y in HEIGHT:
		for x in WIDTH:
			var tile := Vector2i(x, y)
			if map.is_walkable(tile) and tile != _door(map):
				streets.append(tile)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261202
	var wrong := 0
	var shortened := 0
	for trial in 120:
		var before: Array[Vector2i] = []
		var more: Array[Vector2i] = []
		for i in rng.randi_range(0, 8):
			before.append(streets[rng.randi_range(0, streets.size() - 1)])
		for i in rng.randi_range(1, 12):
			more.append(streets[rng.randi_range(0, streets.size() - 1)])
		var both := _made_over_and_swept(map, before, more)
		if both[0] != both[1]:
			wrong += 1
		var stepped := map.walk_field(_door(map), _set_of(before))
		var all := before.duplicate()
		for tile in more:
			stepped = WalkFieldRepair.shut_more(stepped, WIDTH, _flats([tile]))
			all.append(tile)
		if stepped != map.walk_field(_door(map), _set_of(all)):
			wrong += 1
		if map.reach_count(both[1]) < map.reach_count(map.walk_field(_door(map), _set_of(before))):
			shortened += 1
	t.check(wrong == 0, "every set made over is the sweep over it (%d of 240 differ)" % wrong)
	t.check(shortened > 20, "and enough of the sets cut tiles off to have tested a lost way (%d)"
			% shortened)
