extends "../facts/city_file.gd"
## Makes cities in the old game and writes each try down as a line of JSON: the city as it came out, what the routes and the
## regions answered while it was made, and every guarantee it does not keep.
##
## The generator asks those two in the middle of its work and tells nobody what they said. So the steps of
## `CityGenerator._attempt()` are taken here one by one, with the two loops that ask the regions
## (`_place_big_buildings()`, `_place_power_station()`) written out again beside a note of each answer. **The city is then
## made once more by `_attempt()` itself, and a city that differs ends the program**, so the copy cannot go wrong unseen.

## The seeds `tests/test_generator.gd` checks.
const FIRST_SEED := 1000
const SEED_STEP := 7919

## The sizes the cities stand on, by name: the game's, and what else a run may be started on.
const SIZES := {
	"even": {},
	"uneven": UNEVEN,
	"shallow": {"block": "10x13"},
	"wide": {"block": "14x10", "tile": "28x48", "house-rows": "4", "archways": "2"},
	"narrow": {"block": "10x14", "tile": "48x28", "house-rows": "6", "streets-up": "64,64", "streets-across": "96,208"},
	"large": {"block": "14x14", "tile": "28x28", "archways": "2"},
}

## A city with one pin of each kind, and one more of each that cannot be laid.
const EVERY_PIN := {
	"context_seed": 4242, "main_road": 7, "precincts": [[0, 11, 1, 3], [1, 3, 6, 8]],
	"lots": [
		{"blocks": [8, 8, 2, 2], "purpose": "forest"}, {"blocks": [1, 1, 2, 2], "purpose": "courtyard"},
		{"blocks": [9, 5, 1, 1], "purpose": "quiet_square"}, {"blocks": [1, 8, 1, 1], "purpose": "courtyard"},
		{"blocks": [0, 0, 1, 1], "purpose": "civic"}, {"blocks": [5, 5, 1, 1], "purpose": "residential"},
		{"blocks": [0, 4, 1, 1], "purpose": "park"}, {"blocks": [5, 5, 1, 1], "purpose": "commercial"},
		{"blocks": [8, 7, 2, 1], "purpose": "park"}],
	"layouts": [{"block": [0, 1], "seed": 5}, {"block": [9, 1], "seed": 6}, {"block": [0, 1], "seed": 7}],
	"dead_ends": [{"segment": [0, 2, 0], "end": "a"}, {"segment": [5, 6, 0], "end": "b"},
		{"segment": [0, 7, 0], "end": "b"}],
	"power_station": {"blocks": [8, 2, 2, 1], "door_block": [9, 2]},
}

## A station whose door is asked for on a block that is none of its own.
const A_DOOR_ELSEWHERE := {"context_seed": 4243, "power_station": {"blocks": [8, 1, 2, 1], "door_block": [3, 1]}}

var _regions: Array[String] = []


## Every try of `seed_value` on the sizes `sizes`, until the generator is content.
func of_a_seed(seed_value: int, sizes: String) -> Array[String]:
	var lines: Array[String] = []
	var lattice := _lattice(sizes)
	for attempt in CityGenerator.MAX_ATTEMPTS:
		var line := one(seed_value + attempt, sizes, {})
		lines.append(line)
		if line.contains("\"problems\":[]"):
			break
	var kept := CityGenerator.generate(seed_value, lattice)
	if kept.city_seed() != seed_value + lines.size() - 1:
		_stop("seed %d gives the city of %d" % [seed_value, kept.city_seed()])
	return lines


## One try. `choices` are an authored scene's, empty for a run's city.
func one(seed_value: int, sizes: String, choices: Dictionary) -> String:
	var lattice := _lattice(sizes)
	_regions.clear()
	var witness: Array[String] = []
	var map := _made(seed_value, lattice, choices, witness)
	var city := _laid(map)
	if city != _laid(CityGenerator._attempt(seed_value, lattice, choices)):
		_stop("the steps taken here give another city than the generator for seed %d" % seed_value)
	var walks: Array[String] = []
	if map.tutorial_ground():
		for walk in map.tutorial_ground().walks():
			var route := TutorialRoute.on(map, walk)
			walks.append(_text("none" if not route else "reaches" if route.reaches_a_second_area() else "stuck"))
	return "{%s}" % ",".join([
		_named("seed", str(seed_value)), _named("sizes", _text(sizes)),
		_named("pins", JSON.stringify(choices) if not choices.is_empty() else "null"),
		_named("witness", "[%s]" % ",".join(witness)), _named("regions", "[%s]" % ",".join(_regions)),
		_named("walks", "[%s]" % ",".join(walks)),
		_named("problems", _list(CityGenerator.validation_problems(map), _text)),
		_named("city", city)])


func _lattice(sizes: String) -> StreetLattice:
	var asked: Dictionary = SIZES[sizes]
	var read := CitySizes.read(asked)
	if read.refusal() != "":
		_stop(read.refusal())
	return StreetLattice.new(read)


func _stop(why: String) -> void:
	printerr("making.gd: %s" % why)
	OS.crash(why)


## `CityGenerator._attempt()`, step by step.
func _made(seed_value: int, lattice: StreetLattice, choices: Dictionary, witness: Array[String]) -> CityMap:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var map := CityMap.new(lattice)
	map.generated_from(seed_value)
	CityGenerator._assign_street_kinds(map, choices)
	StreetLayout.lay(map)
	var purposes := CityGenerator._assign_purposes(map, rng, choices)
	var pieces := CityGenerator._build_blocks(map, purposes, rng, choices)
	map.index_posts()
	CityGenerator._place_home(map, pieces)
	CityGenerator._plan_arcs(map, purposes, rng)
	CityGenerator._plan_the_swing_park(map)
	map.repaint(CityState.new())
	var home := ClosurePlanner.home_street(map)
	var areas := ClosurePlanner.calm_areas(map)
	if home and not areas.is_empty():
		var reference := RouteTree.for_the_run(map)
		for segment in map.street_network().segments():
			if reference.is_on_the_tree(segment.key()):
				witness.append(_street(segment.key()))
		var calm := CityGenerator._calm_blocks_set(map)
		CityGenerator._place_dead_ends(map, home, areas, reference, calm, rng, choices)
		_place_big_buildings(map, purposes, pieces, home, areas, reference, calm, rng, choices)
	_assign_regions(map)
	for block: Vector2i in pieces:
		var rects: Array[Rect2i] = pieces[block]
		map.add_building_lots(CityGenerator._without_shallow_pieces(rects, CityGenerator._least_rows_in(map, block)))
	map.lay_fixtures()
	map.lay_calm_edges()
	return map


func _assign_regions(map: CityMap) -> void:
	CityGenerator._assign_regions(map)
	_regions.append("{%s}" % ",".join([
		_named("of_junction", _list(Array(map._region_of_junction), _whole)),
		_named("has_calm", _list(Array(map.region_has_calm()), _yes)),
		_named("wall_at_a", _pairs(map._boundary_wall_at_a, _street, _yes))]))


func _place_big_buildings(map: CityMap, purposes: Dictionary, pieces: Dictionary, home: StreetNetwork.Segment,
		areas: Array[ClosurePlanner.CalmArea], reference: RouteTree, calm: Dictionary, rng: RandomNumberGenerator,
		choices: Dictionary) -> void:
	var wanted := rng.randi_range(CityGenerator.MIN_BIG_BUILDINGS, CityGenerator.MAX_BIG_BUILDINGS)
	var pool := CityGenerator._big_building_candidates(map, purposes, home, reference, calm, rng)
	var made := 0
	var pinned := Rect2i()
	var door := Vector2i(-1, -1)
	if choices.has("power_station"):
		var at: Array = choices["power_station"]["blocks"]
		var asked: Array = choices["power_station"]["door_block"]
		pinned = Rect2i(int(at[0]), int(at[1]), int(at[2]), int(at[3]))
		door = Vector2i(int(asked[0]), int(asked[1]))
	for pair in pool:
		if made >= wanted - 1:
			break
		if pinned.has_area() and pair.intersects(pinned) \
				or not CityGenerator._the_pair_is_free(map, purposes, pair, home, reference, calm):
			continue
		var between := CityGenerator._street_between(map, pair)
		map.mark_street_absent(between.key())
		if CityGenerator._the_calm_survives(map, home, areas):
			CityGenerator._make_the_pair_solid(map, purposes, pieces, pair, between)
			made += 1
		else:
			map.restore_street(between.key())
	if pinned.has_area():
		pool.clear()
		pool.append(pinned)
	_place_power_station(map, purposes, pieces, home, areas, reference, calm, pool, door)
	if pinned.has_area() and map.power_station_blocks() != pinned:
		map.note_diagnostic("power_station.ineligible")
	elif pinned.has_area() and map.power_station_door_tiles() != CityGenerator._door_rect(door, map.lattice()):
		map.note_diagnostic("power_station.door_ineligible")


func _place_power_station(map: CityMap, purposes: Dictionary, pieces: Dictionary, home: StreetNetwork.Segment,
		areas: Array[ClosurePlanner.CalmArea], reference: RouteTree, calm: Dictionary, pool: Array[Rect2i],
		door: Vector2i) -> void:
	var industrial := CityGenerator._industrial_blocks(purposes)
	for pair in CityGenerator._power_station_candidates(pool, industrial):
		if not CityGenerator._the_pair_is_free(map, purposes, pair, home, reference, calm):
			continue
		var doors := CityGenerator._door_blocks(map, pair)
		if door.x >= 0:
			var asked: Array[Vector2i] = []
			if doors.has(door):
				asked.append(door)
			doors = asked
		if doors.is_empty():
			continue
		var between := CityGenerator._street_between(map, pair)
		map.mark_street_absent(between.key())
		if not CityGenerator._the_calm_survives(map, home, areas):
			map.restore_street(between.key())
			continue
		var before := CityGenerator._Undo.new(map, purposes, pieces, pair)
		CityGenerator._make_the_pair_solid(map, purposes, pieces, pair, between)
		_assign_regions(map)
		var home_region := RegionPlanner.home_region(map)
		for block in doors:
			var street := map.street_network().beside_block(block, StreetNetwork.Side.SOUTH)
			if RegionPlanner.ground_region_of(map, street) != home_region:
				map.record_power_station(pair, street.key(), CityGenerator._door_rect(block, map.lattice()))
				return
		before.restore(map, purposes, pieces, between)


## The city in the names of `CITY_FORM`, each tile as one digit of its kind, and without its fixtures, which another part
## lays.
func _laid(map: CityMap) -> String:
	var tiles := PackedStringArray()
	for kind in map._tiles:
		tiles.append("%x" % kind)
	return "{%s}" % ",".join([
		_named("tiles", _text("".join(tiles))),
		_named("seed", str(map.city_seed())),
		_named("size", _cell(map.size_in_tiles())),
		_named("main_road", str(map.main_road_corridor())),
		_named("home_block", _cell(map.home_block_coordinate())),
		_named("home_rect", _cells(map.home_tile_rect())),
		_named("power_station", _cells(map.power_station_blocks())),
		_named("power_station_door_street", _street(map._power_station_door_key) if map.has_power_station() else "null"),
		_named("power_station_door", _cells(map.power_station_door_tiles())),
		_named("block_plans", _pairs(map.plans_by_block(), _cell, _plan)),
		_named("block_layouts", _pairs(map._block_layouts, _cell, _layout)),
		_named("zones", _pairs(map._zone_rects, _cell, _cells)),
		_named("precincts", _list(map.precinct_stretches(), _four)),
		_named("absent_streets", _list(map._absent_segments.keys(), _street)),
		_named("built_over", _pairs(map.streets_built_over(), _street, _cells)),
		_named("big_buildings", _list(map.big_building_pairs(), _cells)),
		_named("building_lots", _list(map.building_lots(), _cells)),
		_named("front_yards", _list(map.front_yard_lots(), _cells)),
		_named("alleys", _list(map.alley_lots(), _cells)),
		_named("squares", _list(map.square_lots(), _cells)),
		_named("courtyards", _list(map.courtyard_lots(), _cells)),
		_named("region_of_junction", _list(Array(map._region_of_junction), _whole)),
		_named("region_has_calm", _list(Array(map.region_has_calm()), _yes)),
		_named("boundary_wall_at_a", _pairs(map._boundary_wall_at_a, _street, _yes)),
		_named("posts", _list(map.post_tiles().keys(), _cell)),
		_named("diagnostics", _list(map.recipe_diagnostics(), _text)),
	])
