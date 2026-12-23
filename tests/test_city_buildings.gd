extends RefCounted
## **What a real `City` hands its buildings**: `City._spawn_buildings()`'s own wiring of
## `is_on_home_block()`, `mark_as_her_building()` and `covered_ground_cols()` off `CityMap.home_block_coordinate()`,
## `map.home_tile_rect()` and `map.is_walkable()`, and `City.assign_roof_extensions()`'s of the roof rows,
## asked of whatever the generator actually builds across a spread of seeds, and that a dawn
## (`City.start_day()`) leaves every building and its collision shape as they were. What a building does with
## those facts once it has them (which window, door, escape or roof unit it draws) is
## `tests/test_ground_floor.gd`'s, on buildings set up by hand.
##
## **This is a direct test of the city**: the wiring is the city's and no fixture reaches it, so a
## full city is built for every seed (buildings, street trees, crowd, events), from the cached maps
## of `tests/city_map_cache.gd`. Each check also reads what its building drew (`tests/front_reads.gd`)
## and what its roof stood (`tests/roof_reads.gd`), the real `Building` over the real wiring.
##
## The lamps at the crossings are asked of such a city too: one stands for each the map's fixtures hold; and so are
## the pieces beside her doorstep, of cities on other sizes, generated here since the cache holds the game's only.
##
## The fire's own flames are asked of the same buildings: they burn along the whole facade of the one
## a street fire stands before, and the dawn after it shows that building burnt.

const MapCache := preload("res://tests/city_map_cache.gd")
const CITY_SCENE := preload("res://scenes/world/city.tscn")
const RoofReads := preload("res://tests/roof_reads.gd")
const UI := preload("res://tests/ui_screens.gd")
const DrawnOrder := preload("res://tests/drawn_order.gd")
const HomeDoorReads := preload("res://tests/home_door_reads.gd")
const FrontReads := preload("res://tests/front_reads.gd")
const DrawnEvent := preload("res://tests/drawn_event.gd")
const RecordingEventDrawer := preload("res://tests/recording_event_drawer.gd")
## The seed of the run the city is handed (`RunCity.started_run()`).
const RUN_SEED := 2
## A spread of cities, built in full.
const SWEEP_SEEDS := 10
const BASE_SEED := 61_400
## The seed of the city the burning building's fronts are asked of.
const FIRE_SEED := 4242
## The seed of a city with a building in front of each kind of ground, the wall across a street running up among
## them.
const REACH_SEED := 2
## How far past the wall's end the smoke of the last window may reach, in pixels: its flame stays
## inside.
const WINDOW_SMOKE_LEANS := 5.0

func run(t: TestRunner) -> void:
	_test_a_roof_with_nothing_to_cover_lands_its_furniture_where_main_does(t)
	await _test_the_real_sweep_runs_each_roof_up_the_wall_as_far_as_its_house_is_high(t)
	await _test_a_wall_beside_the_power_station_is_covered_only_over_its_hall(t)
	await _test_a_roof_before_the_power_stations_yard_ends_with_its_lot(t)
	await _test_a_roof_reaches_over_a_sidewalk_and_over_nothing_else(t)
	await _test_the_real_sweep_marks_a_courtyard_seam_seamless_and_an_ordinary_one_not(t)
	await _test_the_real_sweep_keeps_roof_furniture_off_every_lip(t)
	await _test_a_real_sweep_of_cities_never_shows_a_ground_floor_window(t)
	_test_a_dawn_replaces_no_building_and_no_collision(t)
	_test_every_building_stands_among_the_entities_at_its_south_edge(t)
	_test_the_city_stands_a_lamp_and_a_light_for_each_the_map_holds(t)
	_test_she_walks_through_no_solid_tile_beside_her_door(t)
	await _test_the_scarred_building_shows_burnt(t)

## A dawn re-dresses the city's ground and closures and rebuilds no building: every building the
## city holds after `start_day()` is the same node with the same physics shape it had before, the
## persistent collision her route is walked against.
func _test_a_dawn_replaces_no_building_and_no_collision(t: TestRunner) -> void:
	var map := MapCache.of(4242)
	var run := RunCity.started_run(RUN_SEED)
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	RunCity.build(city, run, map)
	var before: Array[Building] = city.buildings().duplicate()
	var shapes: Dictionary = {}
	for building in before:
		shapes[building] = _collision_shape_of(building)
	t.check(not before.is_empty() and not shapes.values().has(null),
			"every building holds a collision shape before the dawn (%d buildings)" % before.size())
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), 8)
	city.start_day(state, 8, run.calendar().day_rng(8, "closures"))
	var after: Array[Building] = city.buildings()
	t.check(after == before, "a dawn leaves the city the same buildings, the same nodes")
	var replaced := 0
	for building in before:
		if not is_instance_valid(building) or _collision_shape_of(building) != shapes.get(building):
			replaced += 1
	t.check(replaced == 0, "a dawn replaces no building's collision shape (%d replaced)" % replaced)
	city.free()

## Every building of the city stands in the entity layer at the south edge of its lot, the foot that
## puts whatever stands beside or behind it under its wall and its roof and whatever stands in front
## over them (`tests/test_roofs_over.gd` holds that order on one building). Her street door, whose feet
## are on that very edge, is drawn over the wall it is set in.
func _test_every_building_stands_among_the_entities_at_its_south_edge(t: TestRunner) -> void:
	var map := MapCache.of(4242)
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	RunCity.build(city, RunCity.started_run(RUN_SEED), map)
	var entities: Node2D = city.layers().node(DrawLayer.Layer.ENTITIES)
	var elsewhere := 0
	var off_the_edge := 0
	for building: Building in city.buildings():
		var lot := map.tile_rect_to_world(building.lot_rect())
		if building.get_parent() != entities:
			elsewhere += 1
		if not building.position.is_equal_approx(Vector2(lot.get_center().x, lot.end.y)):
			off_the_edge += 1
	t.check(not city.buildings().is_empty() and entities.y_sort_enabled and elsewhere == 0,
			"every building stands in the y-sorted entity layer (%d elsewhere)" % elsewhere)
	t.check(off_the_edge == 0, "at the south edge of its lot (%d off it)" % off_the_edge)
	var door := HomeDoorReads.door(city)
	var behind := HomeDoorReads.building(city)
	t.check(door != null and behind != null and is_equal_approx(door.position.y, behind.position.y)
			and DrawnOrder.is_over(door, behind),
			"her street door stands on the edge of the building behind it and is drawn over its wall")
	city.free()

## **Every solid tile of her block has a building's body over it**, on the game's sizes, on houses of two rows and on
## blocks deep enough for houses of six. On all but the houses of two rows the two pieces beside her doorstep are too shallow for a house and the map
## calls them front yards (`CityMap.front_yard_lots()`). The map's tile stops nobody: she moves against bodies, so a
## solid tile with none is a wall she walks through beside her own door.
func _test_she_walks_through_no_solid_tile_beside_her_door(t: TestRunner) -> void:
	for asked: Dictionary in [{}, {"house-rows": "2"}, {"block": "10x14", "house-rows": "6"}]:
		var lattice := Lattices.asked_for(asked)
		var map := CityGenerator.generate(4242, lattice)
		var city: City = RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		RunCity.build(city, RunCity.started_run(RUN_SEED), map)
		var bodies: Array[Rect2] = []
		for building: Building in city.buildings():
			if building.is_on_home_block():
				bodies.append(_body_of(building))
		var solid := 0
		var open: Array[Vector2i] = []
		for tile in map.rect_tiles(lattice.block_rect(map.home_block_coordinate())):
			if map.is_walkable(tile) or map.home_tile_rect().has_point(tile):
				continue
			solid += 1
			var middle := map.tile_to_world(tile)
			if not bodies.any(func(body: Rect2) -> bool: return body.has_point(middle)):
				open.append(tile)
		var yards := map.front_yard_lots().size()
		t.check(solid > 0 and open.is_empty(), "%s: a body stands on each of the %d solid tiles round her door, none on %s"
				% [asked, solid, open])
		t.check(yards == (0 if asked.get("house-rows") == "2" else 2), "%s: %d of the pieces beside it are front yards" % [asked, yards])
		city.free()

## The ground `building`'s body covers.
func _body_of(building: Building) -> Rect2:
	for child in building.get_children():
		if child is CollisionShape2D:
			var held := child as CollisionShape2D
			return held.global_transform * held.shape.get_rect()
	return Rect2()

## One `FixtureSprite` among the y-sorted entities for each lamp the map's owner holds, at its place, and no
## other.
func _test_the_city_stands_a_lamp_and_a_light_for_each_the_map_holds(t: TestRunner) -> void:
	var map := MapCache.of(4242)
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	RunCity.build(city, RunCity.started_run(RUN_SEED), map)
	var standing: Array[Vector2] = []
	var walks: Array[Vector2] = []
	var astray := 0
	for node in city.layers().node(DrawLayer.Layer.ENTITIES).get_children():
		if node is FixtureSprite:
			standing.append((node as FixtureSprite).position)
		elif node is WalkLight:
			walks.append((node as WalkLight).position)
			astray += 0 if city.traffic_signals().has_lights((node as WalkLight).junction) else 1
	var held: Array[Vector2] = []
	for lamp in map.fixtures().of_kind(Fixture.Kind.STREET_LAMP):
		held.append(lamp.place())
	standing.sort()
	held.sort()
	t.check(not held.is_empty() and standing == held,
			"the city stands a lamp at each of the %d places the map holds one (%d)" % [held.size(), standing.size()])
	var walked: Array[Vector2] = []
	for light in map.fixtures().of_kind(Fixture.Kind.WALK_LIGHT):
		walked.append(light.place())
	walks.sort()
	walked.sort()
	t.check(not walked.is_empty() and walks == walked and astray == 0,
			"and a light for people on foot at each of its %d places, asking its own crossing (%d, %d astray)"
			% [walked.size(), walks.size(), astray])
	city.free()

## The physics shape the building keeps for its complete collision, found among its children.
func _collision_shape_of(building: Building) -> Shape2D:
	for child in building.get_children():
		if child is CollisionShape2D:
			return (child as CollisionShape2D).shape
	return null

## A roof with nothing to cover lands its units on exactly the cells `main` rolls for it: its pool
## is the interior in row-major order, the order the shuffle has always permuted, so an extension
## elsewhere in the city moves no other roof's furniture. Every unextended roof of the sweep
## stands its units only on its interior, and two roofs of seed 61400 are pinned to the layout
## the roof's rolls give them (cell, then the unit's picture, recorded from the city the generator lays
## on the game's streets, and read again whenever it lays another), which a pool built in any other
## order breaks.
func _test_a_roof_with_nothing_to_cover_lands_its_furniture_where_main_does(t: TestRunner) -> void:
	var main_layouts := {
		Vector2i(7, 6): [[Vector2i(4, 6), Building.PIPE_MANIFOLD], [Vector2i(7, 6), Building.WATER_TANK],
				[Vector2i(1, 6), Building.EXHAUST_FAN], [Vector2i(8, 4), Building.EXHAUST_FAN],
				[Vector2i(7, 2), Building.WATER_TANK], [Vector2i(1, 2), Building.VENT_HOUSING],
				[Vector2i(6, 1), Building.VENT_HOUSING], [Vector2i(2, 1), Building.SERVICE_BULKHEAD]],
		Vector2i(28, 6): [[Vector2i(4, 7), Building.EXHAUST_FAN], [Vector2i(4, 5), Building.EXHAUST_FAN],
				[Vector2i(3, 1), Building.WATER_TANK], [Vector2i(2, 1), Building.EXHAUST_FAN]],
	}
	var pinned := 0
	var ordered := 0
	var extended := 0
	for i in SWEEP_SEEDS:
		var map := MapCache.of(BASE_SEED + i * 977)
		var run := RunCity.started_run(RUN_SEED)
		var city: City = RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		var library := AtlasLibrary.new()
		RunCity.build(city, run, map, null, false, library)
		var fronts := await _watch_the_fronts(t, city, library)
		for building: Building in city.buildings():
			var extension := _front_of(fronts, building).roof_extension()
			if extension.any(func(e: int) -> bool: return e > 0):
				extended += 1
				continue
			var expected: Array[Vector2i] = []
			if building.roof_tiles() >= 3 and building.columns() >= 3:
				for row in range(1, building.roof_tiles() - 1):
					for col in range(1, building.columns() - 1):
						expected.append(Vector2i(col, row))
			building.residence().set_resident(true)
			var inside := true
			for unit: Dictionary in RoofReads.units_of(building, extension):
				for cell: Vector2i in unit["cells"]:
					inside = inside and expected.has(cell)
			t.check(inside, "seed %d: the unextended roof at %s stands its units on its interior"
					% [map.city_seed(), building.lot_rect().position])
			ordered += 1
			if map.city_seed() == BASE_SEED and main_layouts.has(building.lot_rect().position):
				var layout: Array = []
				for unit: Dictionary in RoofReads.units_of(building, extension):
					layout.append([unit["cell"], unit["texture"]])
				t.check(layout == main_layouts[building.lot_rect().position],
						"seed %d: the roof at %s carries main's layout %s (got %s)"
						% [map.city_seed(), building.lot_rect().position,
						main_layouts[building.lot_rect().position], layout])
				pinned += 1
		city.free()
	t.check(ordered > 0, "the sweep met unextended roofs to ask (%d)" % ordered)
	t.check(extended > 0, "the sweep met extended roofs to leave out (%d)" % extended)
	t.check(pinned == 2, "both pinned roofs of seed %d were found (%d)" % [BASE_SEED, pinned])

## `City.assign_roof_extensions()`'s own wiring, asked of whatever the generator actually builds:
## every covered column's own south-neighbour tile that is still on the map belongs to some
## building's lot, and that building's own drawn roof extension at the matching column is as high as its
## own wall and no higher than the covered one's (all of that one's inside one courtyard): so the roof ends
## at the covered building's own roof line or at a floor line of its wall. **No column anywhere is left
## with neither a wall nor a covering roof:** the wall is drawn from the very row the roof before it ends
## at, a column behind houses of two heights included, and a front facing the map's own edge, where no
## lot stands, keeps its facade.
func _test_the_real_sweep_runs_each_roof_up_the_wall_as_far_as_its_house_is_high(t: TestRunner) -> void:
	var checked := 0
	var higher := 0
	var edge_fronts := 0
	for i in SWEEP_SEEDS:
		var map := MapCache.of(BASE_SEED + i * 977)
		var run := RunCity.started_run(RUN_SEED)
		var city: City = RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		var library := AtlasLibrary.new()
		RunCity.build(city, run, map, null, false, library)
		var fronts := await _watch_the_fronts(t, city, library)
		var buildings := city.buildings()
		var courtyards := _courtyard_lots(map)
		var standing := _by_north_tile(city.buildings())
		var hanging := 0
		for building: Building in buildings:
			for entry in _front_of(fronts, building).painted():
				if entry.picture != Building.ROOF or building.is_power_station():
					continue
				var corner: Vector2 = building.global_position + entry.at
				for x: float in [1.0, Building.TILE - 1.0]:
					hanging += int(map.is_walkable(map.world_to_tile(corner + Vector2(x, Building.TILE * 0.5))))
		t.check(hanging == 0, "seed %d: no roof hangs over ground beside the building it covers (%d cells' ends do)"
				% [map.city_seed(), hanging])
		for building: Building in buildings:
			if building.covered_ground_cols().is_empty():
				continue
			if building.lot_rect().end.y >= map.size_in_tiles().y:
				edge_fronts += 1
				t.check(not building.covered_ground_cols().has(true),
						"seed %d: a front facing the map's edge at %s keeps its facade"
						% [map.city_seed(), building.lot_rect().position])
			for col in building.covered_ground_cols().size():
				if not building.covered_ground_cols()[col]:
					continue
				var south := _tile_south_of(map, building, col)
				t.check(map.in_bounds(south),
						"seed %d: a covered column's south tile is on the map" % map.city_seed())
				var front: Building = standing.get(south)
				t.check(front != null,
						"seed %d: a column with no ground floor has a lot south of it to cover it"
						% map.city_seed())
				if front == null:
					continue
				var local_col := _column_at(front, _middle_of(building, col))
				checked += 1
				var extension: int = _front_of(fronts, front).roof_rows_at(local_col) - front.roof_tiles()
				var expected := _rows_it_covers(courtyards, front, building)
				t.check(extension == expected,
						"seed %d: a roof runs up the wall behind it as far as its own house is high (%d rows expected, got %d)"
						% [map.city_seed(), expected, extension])
				if building.is_power_station():
					continue # It draws a front of its own, whole, and the roof before it lies over that.
				var from := _wall_covered_at(map, standing, courtyards, building, col).x
				var lowest := _front_of(fronts, building).lowest_wall_row_at(col)
				t.check(lowest == (from if from < building.wall_tiles() else -1),
						"seed %d: the wall of %s goes on at column %d from where the roof before it ends (row %d expected, got %d)"
						% [map.city_seed(), building.lot_rect(), col, from, lowest])
				higher += int(from < building.wall_tiles())
		city.free()
	t.check(checked > 0, "the sweep met at least one real covered column to check the extension's own wiring on (%d)" % checked)
	t.check(higher > 0, "and one whose upper floors show over the house before it (%d)" % higher)
	t.check(edge_fronts > 0, "the sweep met a front facing the map's edge (%d)" % edge_fronts)

## The lots of `map` a courtyard is cut from, each one building in up to four pieces.
static func _courtyard_lots(map: CityMap) -> Array[Rect2i]:
	var lots: Array[Rect2i] = []
	for block: Vector2i in map.blocks_with_layouts():
		if map.starting_purpose(block) == GameEnums.BlockPurpose.COURTYARD:
			lots.append(map.lot_rect(block))
	return lots

## Which of `courtyards` holds `building`, or -1.
static func _courtyard_of(courtyards: Array[Rect2i], building: Building) -> int:
	for index in courtyards.size():
		if courtyards[index].encloses(building.lot_rect()):
			return index
	return -1

## Which of `buildings` stands on each tile of its lot's northernmost row, where the house behind it ends.
static func _by_north_tile(buildings: Array[Building]) -> Dictionary[Vector2i, Building]:
	var on: Dictionary[Vector2i, Building] = {}
	for building in buildings:
		for x in building.lot_rect().size.x:
			on[building.lot_rect().position + Vector2i(x, 0)] = building
	return on

## How many rows of the wall of `back` the roof of `front` before it covers: as many as its own wall has,
## and no more than there are, or all of them where the two are pieces of one courtyard's building.
static func _rows_it_covers(courtyards: Array[Rect2i], front: Building, back: Building) -> int:
	var lot := _courtyard_of(courtyards, back)
	if lot >= 0 and lot == _courtyard_of(courtyards, front):
		return back.wall_tiles()
	return mini(front.wall_tiles(), back.wall_tiles())

## The rows of column `col` of `back`'s wall under the roofs before it, `x` all across the column and `y`
## somewhere in it: the least and the most of what stands before its two ends.
static func _wall_covered_at(map: CityMap, standing: Dictionary[Vector2i, Building], courtyards: Array[Rect2i],
		back: Building, col: int) -> Vector2i:
	var span := back.column_span(col)
	var least := back.wall_tiles()
	var most := 0
	for x: float in [span.x + 1.0, span.y - 1.0]:
		var front: Building = standing.get(map.world_to_tile(Vector2(x, back.position.y + 1.0)))
		var rows := 0 if front == null else _rows_it_covers(courtyards, front, back)
		least = mini(least, rows)
		most = maxi(most, rows)
	return Vector2i(least, most)

## The middle of front column `col` of `building`, in the world.
static func _middle_of(building: Building, col: int) -> float:
	var span := building.column_span(col)
	return (span.x + span.y) * 0.5

## The tile directly south of the middle of front column `col` of `building`: a front's columns are
## 32 px each, and the tiles of a street under its lot are wider.
static func _tile_south_of(map: CityMap, building: Building, col: int) -> Vector2i:
	return map.world_to_tile(Vector2(_middle_of(building, col), building.position.y + 1.0))

## The front column of `building` over world `x`, or -1 where it stands on none.
static func _column_at(building: Building, x: float) -> int:
	for col in building.columns():
		var span := building.column_span(col)
		if x >= span.x and x < span.y:
			return col
	return -1

## A cul-de-sac wall (`CityGenerator._wall_off_one_end()`, a 2-tile lot) can stand directly north
## of the power station. Over the station's yard no roof stands to extend, so the wall keeps its
## facade and the station draws no roof there; over its hall the wall is covered and the hall's roof
## runs up it as far as the hall is high. Seeds 34 (a wall over the yard) and 131
## (a wall over the hall) are cities that have each; a seed holds the case only by the city it lays,
## so each is read again whenever the generator changes what a city is.
func _test_a_wall_beside_the_power_station_is_covered_only_over_its_hall(t: TestRunner) -> void:
	var over_yard := 0
	var over_hall := 0
	for seed_value: int in [34, 131]:
		var map := CityGenerator.generate(seed_value, Lattices.game())
		var run := RunCity.started_run(RUN_SEED)
		var city: City = RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		var library := AtlasLibrary.new()
		RunCity.build(city, run, map, null, false, library)
		var fronts := await _watch_the_fronts(t, city, library)
		var station: Building = null
		for building: Building in city.buildings():
			if building.is_power_station():
				station = building
		t.check(station != null, "seed %d: the city has its power station" % seed_value)
		if station == null:
			city.free()
			continue
		var hall := station.hall_cols()
		for wall: Building in city.buildings():
			if wall.is_power_station() or wall.lot_rect().end.y != station.lot_rect().position.y:
				continue
			for col in wall.columns():
				var local := _column_at(station, _middle_of(wall, col))
				if local < 0:
					continue
				var covered: bool = col < wall.covered_ground_cols().size() and wall.covered_ground_cols()[col]
				var station_rows: int = _front_of(fronts, station).roof_rows_at(local)
				if local >= hall.x and local < hall.y:
					over_hall += 1
					t.check(covered and not _front_of(fronts, wall).ground_floor_drawn_in(col),
							"seed %d: a wall over the hall (column %d) is covered and draws no ground floor" % [seed_value, col])
					var up := mini(wall.wall_tiles(), station.wall_tiles())
					t.check(station_rows == station.roof_tiles() + up,
							"seed %d: the hall's roof is drawn %d rows taller over that wall (%d rows)"
							% [seed_value, up, station_rows])
				else:
					over_yard += 1
					t.check(not covered and _front_of(fronts, wall).facade_drawn_in(col),
							"seed %d: a wall over the yard (column %d) keeps its facade" % [seed_value, col])
					t.check(station_rows == 0,
							"seed %d: the station draws no roof over its yard (%d rows)" % [seed_value, station_rows])
		city.free()
	t.check(over_yard > 0, "the seeds have a wall over the station's yard (%d)" % over_yard)
	t.check(over_hall > 0, "the seeds have a wall over the station's hall (%d)" % over_hall)

## A building right south of the power station's yard has fenced ground behind it and no wall to run up, so
## its roof ends with its own lot, in its raised edge, and the yard is whole. Seed 131 is a city with one, a
## cul-de-sac's wall; like the seeds above it holds the case only by the city it lays.
func _test_a_roof_before_the_power_stations_yard_ends_with_its_lot(t: TestRunner) -> void:
	var map := CityGenerator.generate(131, Lattices.game())
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	var library := AtlasLibrary.new()
	RunCity.build(city, RunCity.started_run(RUN_SEED), map, null, false, library)
	var fronts := await _watch_the_fronts(t, city, library)
	var over_yard := 0
	for station: Building in city.buildings():
		if not station.is_power_station():
			continue
		var hall := station.hall_cols()
		for before: Building in city.buildings():
			if before.lot_rect().position.y != station.lot_rect().end.y:
				continue
			for col in before.columns():
				var behind := _column_at(station, _middle_of(before, col))
				if behind < 0 or (behind >= hall.x and behind < hall.y):
					continue
				over_yard += 1
				var front := _front_of(fronts, before)
				t.check(front.roof_rows_at(col) == before.roof_tiles(),
						"the roof before the yard ends with its lot (column %d, %d rows of %d)"
						% [col, front.roof_rows_at(col), before.roof_tiles()])
				t.check(front.roof_edges_at(col, before.roof_tiles() - 1) & Building.ROOF_EDGE_BIT_N != 0,
						"and has its raised edge there (column %d)" % col)
	t.check(over_yard > 0, "the city has a roof before the station's yard (%d columns)" % over_yard)
	city.free()

## `City`'s own wiring of a roof's reach (`Building.reach_over_the_sidewalk()`): asked in px of the ground
## each column's roof ends at, a roof reaches over a sidewalk, the same way everywhere, and over nothing
## else that lies behind a building. A wall across a street with the road behind it reaches nowhere, its
## sidewalks included, so its roof ends in one line. The city has a building in front of each kind of ground. How far is
## the city's own size (`CitySizes.roof_reach()`), the game's or the one a run was started on.
func _test_a_roof_reaches_over_a_sidewalk_and_over_nothing_else(t: TestRunner) -> void:
	await _check_the_roofs_reach(t, CityGenerator.generate(REACH_SEED, Lattices.game()))
	await _check_the_roofs_reach(t, CityGenerator.generate(REACH_SEED, Lattices.asked_for({"roof-reach": "8"})))

func _check_the_roofs_reach(t: TestRunner, map: CityMap) -> void:
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	var library := AtlasLibrary.new()
	RunCity.build(city, RunCity.started_run(RUN_SEED), map, null, false, library)
	var fronts := await _watch_the_fronts(t, city, library)
	var reaches := {}
	var ended_over := {}
	var wrong := PackedStringArray()
	for building: Building in city.buildings():
		var north := map.tile_rect_to_world(building.lot_rect()).position.y
		var front := _front_of(fronts, building)
		var on_a_road := false
		for col in building.columns():
			on_a_road = on_a_road or map.is_carriageway(map.world_to_tile(Vector2(_middle_of(building, col), north - 1.0)))
		var hall := building.hall_cols()
		for col in range(hall.x, hall.y):
			var span := building.column_span(col)
			var behind := {}
			for x: float in [span.x + 1.0, span.y - 1.0]:
				var tile := map.world_to_tile(Vector2(x, north - 1.0))
				behind["the map's edge" if not map.in_bounds(tile) else str(GameEnums.TileType.find_key(map.tile_at(tile)))] = true
			var over_sidewalk := behind.keys() == ["SIDEWALK"] and not on_a_road
			var reach := front.roof_reach_at(col)
			if over_sidewalk:
				reaches[reach] = true
			else:
				for kind: String in behind:
					ended_over[kind] = true
			if (reach > 0.0) != over_sidewalk:
				wrong.append("%s column %d reaches %.0f over %s" % [building.lot_rect(), col, reach, behind.keys()])
	t.check(wrong.is_empty(), "a roof reaches over a sidewalk and over nothing else (%s)" % ", ".join(wrong))
	t.check(reaches.keys() == [float(map.lattice().sizes().roof_reach())],
			"by the city's own %d px everywhere (%s)" % [map.lattice().sizes().roof_reach(), reaches.keys()])
	for kind: String in ["ALLEY", "COURTYARD", "SQUARE", "BUILDING", "ROAD", "SIDEWALK", "the map's edge"]:
		t.check(ended_over.has(kind), "the city has a roof that ends with its lot at: %s" % kind)
	city.free()

## `City.assign_roof_extensions()`'s own courtyard wiring: a covered column's extension is
## seamless exactly when the covered building and the covering building were both cut from the same
## courtyard lot — a single-block courtyard's own `map.lot_rect(block)`, or an apartment complex's
## (`_build_block()`'s shared `COURTYARD` branch cuts both the same way, `_subtract_all()` around
## the hole). Recomputes the courtyard-lot membership independently here, the same way the roof-
## extension sweep above recomputes "front" independently rather than trusting `_assign_roof_
## extensions()`'s own bookkeeping — so this only passes if the wiring is actually right, not merely
## self-consistent. Every OTHER covered column (an ordinary front and back, two genuinely
## separate buildings) must NOT be seamless, or the one line between two houses' roofs would silently vanish
## there too. Each seam is asked what it *draws* on both sides: the covering roof has no lip where it ends,
## whatever stands behind it, and the covered one's front lip is there exactly off a courtyard's seam —
## and both pieces of a courtyard seam carry the same roof tint.
func _test_the_real_sweep_marks_a_courtyard_seam_seamless_and_an_ordinary_one_not(t: TestRunner) -> void:
	var checked_courtyard := 0
	var checked_ordinary := 0
	var tints_compared := 0
	for i in SWEEP_SEEDS:
		var map := MapCache.of(BASE_SEED + i * 977)
		var tint_seen := {}
		var courtyard_lots := _courtyard_lots(map)
		var run := RunCity.started_run(RUN_SEED)
		var city: City = RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		var library := AtlasLibrary.new()
		RunCity.build(city, run, map, null, false, library)
		var fronts := await _watch_the_fronts(t, city, library)
		var buildings := city.buildings()
		var standing := _by_north_tile(buildings)
		for building: Building in buildings:
			if building.is_power_station() or building.covered_ground_cols().is_empty():
				continue
			for col in building.covered_ground_cols().size():
				if not building.covered_ground_cols()[col]:
					continue
				var front: Building = standing.get(_tile_south_of(map, building, col))
				if front == null:
					continue
				var back_lot := _courtyard_of(courtyard_lots, building)
				var same_courtyard := back_lot >= 0 and back_lot == _courtyard_of(courtyard_lots, front)
				var local_col := _column_at(front, _middle_of(building, col))
				if same_courtyard:
					var compared := _compare_courtyard_colours(tint_seen, back_lot,
							[_front_of(fronts, front), _front_of(fronts, building)])
					tints_compared += compared.x
					t.check(compared.y == 0,
							"seed %d: two pieces of one courtyard lot paint wall and roof in one colour (%d differ)"
							% [map.city_seed(), compared.y])
				var extension: int = _front_of(fronts, front).roof_rows_at(local_col) - front.roof_tiles()
				if extension <= 0 or building.roof_tiles() <= 0:
					continue
				var top := front.roof_tiles() + extension - 1
				var cap_drawn: bool = (_front_of(fronts, front).roof_edges_at(local_col, top) & Building.ROOF_EDGE_BIT_N) != 0
				var lip_drawn: bool = (_front_of(fronts, building).roof_edges_at(col, 0) & Building.ROOF_EDGE_BIT_S) != 0
				t.check(not cap_drawn,
						"seed %d: a roof that runs up a wall has no raised edge where it ends" % map.city_seed())
				t.check(lip_drawn != same_courtyard,
						"seed %d: the covered piece's first roof row draws a front lip exactly off a seamless seam"
						% map.city_seed())
				if same_courtyard:
					checked_courtyard += 1
				else:
					checked_ordinary += 1
		city.free()
	t.check(checked_ordinary > 0,
			"the sweep met at least one ordinary (non-courtyard) covered column to check (%d)" % checked_ordinary)
	t.check(checked_courtyard > 0,
			"the sweep met at least one courtyard seam to check seamlessness on (%d)" % checked_courtyard)
	t.check(tints_compared > 0,
			"the sweep compared the colours two pieces of one courtyard paint (%d)" % tints_compared)

## Records the wall and roof colours `pieces` paint under the courtyard lot `lot` in `seen` (a
## picture to colour for each lot), against what an earlier piece of that lot painted. Answers how many
## colours were compared (`x`) and how many of them differ (`y`); a piece that paints no wall, or no
## roof, gives none of that picture.
static func _compare_courtyard_colours(seen: Dictionary, lot: int, pieces: Array) -> Vector2i:
	var answer := Vector2i.ZERO
	for piece: FrontReads in pieces:
		for picture: StringName in [Building.WALL, Building.ROOF]:
			var colour := piece.colour_of(picture)
			if colour.a <= 0.0:
				continue
			var key := [lot, picture]
			if seen.has(key):
				answer.x += 1
				answer.y += 1 if seen[key] != colour else 0
			else:
				seen[key] = colour
	return answer

## No roof unit on any real building sits on a cell whose own lips are drawn, extended or not — the
## rule every roof keeps, asked of the extension too, where a taller column steps down beside a
## shorter one. The power station's hall is left out: its own yard edge is a lip the ordinary
## interior bound was never measured against.
func _test_the_real_sweep_keeps_roof_furniture_off_every_lip(t: TestRunner) -> void:
	var checked := 0
	var on_extension := 0
	var on_shallow_extension := 0
	for i in SWEEP_SEEDS:
		var map := MapCache.of(BASE_SEED + i * 977)
		var run := RunCity.started_run(RUN_SEED)
		var city: City = RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		var library := AtlasLibrary.new()
		RunCity.build(city, run, map, null, false, library)
		var fronts := await _watch_the_fronts(t, city, library)
		for building: Building in city.buildings():
			if building.is_power_station():
				continue
			for unit: Dictionary in RoofReads.units_of(building,
					_front_of(fronts, building).roof_extension()):
				var cell: Vector2i = unit["cell"]
				for step in int(unit["span"]):
					var at := cell + Vector2i(step, 0)
					t.check(_front_of(fronts, building).roof_edges_at(at.x, at.y) == 0,
							"seed %d: a roof unit at %s sits on a cell with no lip" % [map.city_seed(), at])
					checked += 1
					if at.y >= building.roof_tiles():
						on_extension += 1
						if building.roof_tiles() < 3:
							on_shallow_extension += 1
		city.free()
	t.check(checked > 0, "the sweep met roof units to check (%d)" % checked)
	t.check(on_extension > 0, "the sweep met at least one roof unit on an extension (%d)" % on_extension)
	t.check(on_shallow_extension > 0,
			"the sweep met a unit on the extension of a roof too shallow on its own (%d)"
			% on_shallow_extension)

## Full `City` scenes across a spread of seeds — the only path that exercises
## `City._spawn_buildings()`'s own wiring of `is_on_home_block()`, `mark_as_her_building()` and
## `covered_ground_cols()` off `CityMap.home_block_coordinate()`, `map.home_tile_rect()` and `map.is_walkable()`,
## rather than a fixture set directly.
func _test_a_real_sweep_of_cities_never_shows_a_ground_floor_window(t: TestRunner) -> void:
	var checked_non_home := 0
	var checked_home := 0
	var checked_home_multistory := 0
	var checked_door_columns := 0
	var checked_commercial := 0
	var checked_doors := 0
	var checked_escapes := 0
	var checked_covered_columns := 0
	var checked_upper_windows := 0
	var checked_fully_covered_fronts := 0
	var facades := {}
	for i in SWEEP_SEEDS:
		var map := MapCache.of(BASE_SEED + i * 977)
		var run := RunCity.started_run(RUN_SEED)
		var city: City = RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		var library := AtlasLibrary.new()
		RunCity.build(city, run, map, null, false, library)
		var fronts := await _watch_the_fronts(t, city, library)
		var courtyards := _courtyard_lots(map)
		var standing := _by_north_tile(city.buildings())
		for building: Building in city.buildings():
			var front := _front_of(fronts, building)
			_check_accessor_invariant(t, building, front, map.city_seed())
			_check_the_facade(t, building, front, map.city_seed(), facades)
			if GroundFloorChecks.check_fire_escape(t, front, "seed %d" % map.city_seed()):
				checked_escapes += 1
			if building.is_power_station():
				continue
			if building.is_on_home_block():
				checked_home += 1
				t.check(building.covered_ground_cols().is_empty(),
						"seed %d: her own building is never told about a covered column" % map.city_seed())
				t.check(front.escape_cols().is_empty(),
						"seed %d: her own building never carries a fire escape, wired the real way through the city's building spawn"
						% map.city_seed())
				if building.wall_tiles() >= 2:
					checked_home_multistory += 1
					var door_stands_here := false
					var windows := 0
					for col in building.columns():
						door_stands_here = door_stands_here or _under_door(building, col, map)
						if _under_door(building, col, map):
							checked_door_columns += 1
						var drawn := front.window_at(col, 0) != &""
						if drawn:
							windows += 1
						t.check(drawn != _under_door(building, col, map),
								"seed %d: her ground floor has a window in column %d exactly where her door is not"
								% [map.city_seed(), col])
					t.check(building.is_her_building() and door_stands_here,
							"seed %d: the multi-story home-block building is the one the door stands in front of"
							% map.city_seed())
					t.check(windows > 0,
							"seed %d: her building draws windows beside the door on the ground floor (%d)"
							% [map.city_seed(), windows])
				continue
			checked_non_home += 1
			if building.wall_tiles() < 2:
				continue
			var any_covered := false
			for col in building.columns():
				# Never a window, covered or not: the roof in front of a covered column covers its ground
				# floor at the least.
				t.check(front.window_at(col, 0) == &"",
						"seed %d: no ground-floor column of a building that is not her own draws a window, covered or not (district %d)"
						% [map.city_seed(), building.district()])
				if col < building.covered_ground_cols().size() and building.covered_ground_cols()[col]:
					any_covered = true
					checked_covered_columns += 1
					t.check(not front.ground_floor_drawn_in(col),
							"seed %d: a covered column (%d) draws no ground floor, no storefront and no blank-wall plinth (district %d)"
							% [map.city_seed(), col, building.district()])
					var from := _wall_covered_at(map, standing, courtyards, building, col).y
					for row in range(1, building.wall_tiles()):
						var drawn := front.window_at(col, row) != &""
						checked_upper_windows += int(drawn)
						t.check(drawn == (row >= from),
								"seed %d: a covered column (%d) has its windows on the floors over the roof before it (row %d, from %d)"
								% [map.city_seed(), col, row, from])
			var fully_covered := any_covered and building.covered_ground_cols().count(true) == building.columns()
			if fully_covered:
				checked_fully_covered_fronts += 1
				t.check(front.door_col() == -1,
						"seed %d: a fully covered front has no door (district %d)" % [map.city_seed(), building.district()])
			var door: int = front.door_col()
			var shop_col := -1
			for probe_col in building.columns():
				var picture: StringName = front.ground_floor_at(probe_col)
				if picture != Building.WALL_BASE and picture != &"":
					shop_col = probe_col
					break
			var has_other_way_in: bool = (building.district() == GameEnums.BlockPurpose.CIVIC and front.portico_drawn()) \
					or (building.district() == GameEnums.BlockPurpose.COMMERCIAL and shop_col >= 0)
			if has_other_way_in:
				t.check(door == -1, "seed %d: a front with a drawn storefront or portico has no extra door" % map.city_seed())
			elif fully_covered:
				t.check(door == -1, "seed %d: a fully covered front with no other way in still has no door" % map.city_seed())
			else:
				checked_doors += 1
				t.check(door >= 0 and door < building.columns() and not front.escape_cols().has(door)
						and not (door < building.covered_ground_cols().size() and building.covered_ground_cols()[door]),
						"seed %d: a multi-story front with no other way in has one door, off every fire escape and every covered column (district %d)"
						% [map.city_seed(), building.district()])
			if building.district() == GameEnums.BlockPurpose.COMMERCIAL and shop_col >= 0:
				checked_commercial += 1
				var texture: StringName = front.ground_floor_at(shop_col)
				t.check(Building.STOREFRONT_TEXTURES.has(texture) or Building.STOREFRONT_AWNING_TEXTURES.has(texture)
						or Building.STOREFRONT_SHUTTERED_TEXTURES.has(texture),
						"seed %d: a real commercial building's storefront is still drawn" % map.city_seed())
		city.free()
	for kind: String in ["windows", "tall", "door", "shops", "standing out", "covered", "roof units"]:
		t.check(facades.get(kind, 0) > 0, "the sweep met facades with %s (%d)" % [kind, facades.get(kind, 0)])
	t.check(checked_non_home > 0, "the sweep built non-home buildings to check (%d)" % checked_non_home)
	t.check(checked_home > 0, "the sweep built her own building at least once (%d)" % checked_home)
	t.check(checked_home_multistory > 0,
			"the sweep built a multi-story home building at least once (%d)" % checked_home_multistory)
	t.check(checked_door_columns > 0,
			"the sweep met at least one ground-floor column standing behind the door (%d)" % checked_door_columns)
	t.check(checked_commercial > 0, "the sweep built a commercial storefront at least once (%d)" % checked_commercial)
	t.check(checked_doors > 0, "the sweep built a front with an entrance door (%d)" % checked_doors)
	t.check(checked_escapes > 0, "the sweep built a front with a fire escape (%d)" % checked_escapes)
	t.check(checked_covered_columns > 0,
			"the sweep met at least one real covered ground-floor column (%d)" % checked_covered_columns)
	t.check(checked_upper_windows > 0,
			"and windows over the roof before one (%d)" % checked_upper_windows)
	t.check(checked_fully_covered_fronts > 0,
			"the sweep met at least one real fully covered front (%d)" % checked_fully_covered_fronts)

## Every accessor cell a real building offers is plain wall (the ground floor shows
## `WALL_BASE` there) and never one of the portico's own columns while the portico actually
## draws (a portico dropped for a covered column frees the other one it straddled) — the same two contracts
## `_test_the_accessor_returns_ground_floor_non_window_non_entrance_cells` pins on fixtures, asked
## again of whatever the generator actually builds.
func _check_accessor_invariant(t: TestRunner, building: Building, front: FrontReads, seed_used: int) -> void:
	var entrance_cols: Array[int] = []
	if front.portico_drawn():
		entrance_cols = front.portico_cols()
	var ground_row_y := GroundFloorChecks.ground_cell(building, 0).position.y
	for cell in building.blank_ground_floor_cells():
		var col := GroundFloorChecks.col_of(building, cell)
		t.check(is_equal_approx(cell.position.y, ground_row_y),
				"seed %d: every accessor cell sits on the ground row" % seed_used)
		t.check(front.ground_floor_at(col) == Building.WALL_BASE,
				"seed %d: every accessor cell is plain wall, not a window or a storefront" % seed_used)
		t.check(not entrance_cols.has(col),
				"seed %d: no accessor cell is a drawn civic entrance's own column" % seed_used)
		t.check(col != front.door_col() and not front.escape_cols().has(col),
				"seed %d: no accessor cell is the door's column or a fire escape's" % seed_used)
		t.check(not building.covered_ground_cols()[col] if col < building.covered_ground_cols().size() else true,
				"seed %d: no accessor cell is a covered column — those have no ground floor, never blank wall" % seed_used)

## What a real building says shows on its front (`Building.facade()`, which the fire burns on) is what
## it is drawn with: every window at its picture's own corner and of its own style, the door, each shop,
## what stands out from the wall, and the columns that are drawn at all. `met` counts what the sweep
## met. The power station says nothing, since it draws a front of its own.
func _check_the_facade(t: TestRunner, building: Building, front: FrontReads, seed_used: int,
		met: Dictionary) -> void:
	var facade := building.facade()
	if building.is_power_station():
		t.check(facade == null, "seed %d: the power station has no facade to burn" % seed_used)
		return
	var said := "seed %d: the facade at %s has" % [seed_used, building.lot_rect()]
	t.check(facade.foot() == building.global_position + Vector2(front.left_edge(), 0.0),
			"%s its foot at the wall's west end" % said)
	var foot := Vector2(front.left_edge(), 0.0)
	var windows := {}
	var tall := false
	var shops := PackedFloat32Array()
	for entry in front.painted():
		if FrontReads.window_pictures().has(entry.picture):
			windows[Vector2i(entry.col, entry.row)] = entry.at - foot
			tall = tall or entry.picture in [Building.WINDOW_TALL_DARK, Building.WINDOW_TALL_LIT]
		elif entry.picture != Building.WALL_BASE and FrontReads.ground_pictures().has(entry.picture):
			shops.append(entry.at.x - foot.x)
	t.check(facade.windows() == windows, "%s every window where it is drawn" % said)
	t.check(windows.is_empty() or facade.has_tall_windows() == tall, "%s the windows' own style" % said)
	t.check(facade.shops() == shops, "%s every shop where it is drawn" % said)
	var door := front.door_col()
	t.check(is_finite(facade.entrance()) == (door >= 0)
			and (door < 0 or facade.entrance() == door * Building.TILE), "%s its door" % said)
	var standing_out: Array[StringName] = []
	for entry in front.stood():
		if not FrontReads.door_pictures().has(entry.picture):
			standing_out.append(entry.picture)
			var overlay := facade.standing_out()[standing_out.size() - 1] \
					if standing_out.size() <= facade.standing_out().size() else null
			t.check(overlay != null and overlay.shows() == entry.picture
					and overlay.foot() == entry.foot - foot, "%s %s where it stands" % [said, entry.picture])
	t.check(standing_out.size() == facade.standing_out().size(), "%s nothing else standing out" % said)
	var drawn: Array[int] = []
	for stretch in facade.open_wall():
		drawn.append_array(range(ceili(stretch.x / Building.TILE), ceili(stretch.y / Building.TILE)))
	for col in building.columns():
		t.check(drawn.has(col) == front.facade_drawn_in(col), "%s column %d as it is drawn" % [said, col])
	for unit in RoofReads.units_of(building, front.roof_extension()):
		for cell: Vector2i in unit["cells"]:
			met["roof units"] = met.get("roof units", 0) + 1
			t.check(not facade.roof_is_free(cell.y, cell.x * Building.TILE, (cell.x + 1) * Building.TILE),
					"%s the roof unit on %s" % [said, cell])
	for kind: Array in [["windows", not windows.is_empty()], ["tall", tall], ["door", door >= 0],
			["shops", not shops.is_empty()], ["standing out", not standing_out.is_empty()],
			["covered", drawn.size() < building.columns()]]:
		met[kind[0]] = met.get(kind[0], 0) + (1 if kind[1] else 0)

## Hands every building of `city` a drawer that records, drawing from `library` (the one the
## city was built with), has it drawn, and answers each building's reads of its front once two
## frames have passed.
func _watch_the_fronts(t: TestRunner, city: City, library: AtlasLibrary) -> Dictionary:
	for building in city.buildings():
		FrontReads.watch(building, library)
	await UI.frames(t, 2)
	var fronts := {}
	for building in city.buildings():
		fronts[building] = FrontReads.look(building)
	return fronts

## What `building`'s front shows, out of `_watch_the_fronts()`'s record.
static func _front_of(fronts: Dictionary, building: Building) -> FrontReads:
	return fronts[building] as FrontReads

## Whether ground-floor column `col` of `building` stands under the door of `map`'s home, worked out
## from first principles: the door stands at the centre of the home's tile rect and covers half its
## picture's baked width either side, so the column's own world span overlaps the door's.
static func _under_door(building: Building, col: int, map: CityMap) -> bool:
	var centre_x := map.tile_rect_to_world(map.home_tile_rect()).get_center().x
	var half_width := AtlasTable.baked().native_size(City.DOOR_TEXTURE).x * 0.5
	var min_x := building.global_position.x - building.columns() * Building.TILE * 0.5 + col * Building.TILE
	return min_x < centre_x + half_width and min_x + Building.TILE > centre_x - half_width

## **The fire only catches where there is a building to burn, and burns on that building alone.**
## Every tile `burning_building`'s own placement (`AT_THE_FRONT`) offers has one of the city's
## `Building`s directly north of it — never the edge of the world, which `CityMap.tile_at()` reads
## as `BUILDING` — and what a fire sited there draws, read off the pictures its look tells its
## drawer to paint (`tests/recording_event_drawer.gd`) on real frames, burns in every window of that
## building and in no other place: one burning window over each that the building draws, none on a
## column another building's roof covers, and none farther past the wall's end than its smoke leans.
## What stands out from the wall, a fire escape or a portico, is drawn last, so it stands over the fire.
##
## **Then the dawn after it shows that building burnt** — *"the building is what needs to be burnt,
## not an object next to the building"* — through `City.start_day()`, the way a real morning
## reaches `CityFronts.mark_the_burnt_frontage()`, from a scar recorded where a real fire sites.
func _test_the_scarred_building_shows_burnt(t: TestRunner) -> void:
	var run := RunCity.started_run(FIRE_SEED)
	var city: City = RunCity.new_city(CITY_SCENE)
	run.header().set_day(4)
	t.add_child(city)
	RunCity.build(city, run, CityGenerator.generate(FIRE_SEED, Lattices.game()))

	var sites := {}
	for tile in EventScheduler.row_ground(city.map()).tiles_for(
			Shipped.rows().by_id("burning_building")):
		sites[tile] = true
	t.check(sites.size() > 100,
			"seed %d: there are fronts for the fire to catch on (%d)" % [FIRE_SEED, sites.size()])
	# Every site holds a street fire of its own on the city's map and before its fronts, as the game
	# stands one, all drawn by the same three frames.
	var def := Shipped.rows().by_id("burning_building")
	var fires := {}
	for tile: Vector2i in sites:
		if _building_at(city, tile + Vector2i.UP):
			fires[tile] = DrawnEvent.build(t, def, false, null, city.map(),
					city.map().tile_to_world(tile), Vector2.RIGHT, null, city.fronts())
	await DrawnEvent.frames(t)
	var nothing_behind: Array[Vector2i] = []
	var wrong_windows: Array[Vector2i] = []
	var spilled: Array[Vector2i] = []
	var burnt_over: Array[Vector2i] = []
	var stood_over := {}
	var at_a_lot_end := 0
	for tile: Vector2i in sites:
		var behind := _building_at(city, tile + Vector2i.UP)
		if not behind:
			nothing_behind.append(tile)
			continue
		if tile.x == behind.lot_rect().position.x or tile.x == behind.lot_rect().end.x - 1:
			at_a_lot_end += 1
		var fire: EventInstance = fires[tile]
		var facade := behind.facade()
		var wall := city.map().tile_rect_to_world(behind.lot_rect())
		# The corner of every window that burns, in the front's own space, off where its picture lies.
		var burning: Array[Vector2] = []
		var past_the_end := false
		for entry in DrawnEvent.shown(fire):
			var picture: String = entry.picture
			var loop := StringName(picture.get_file().rstrip("0123456789").trim_suffix("_"))
			if not String(loop).begins_with("window"):
				continue
			var rect := RecordingEventDrawer.rect_about(entry, fire)
			rect.position += fire.global_position
			burning.append(rect.position + BuildingFire.LOOPS[loop] - facade.foot())
			past_the_end = past_the_end or rect.position.x < wall.position.x \
					or rect.end.x > wall.end.x + WINDOW_SMOKE_LEANS
		burning.sort()
		var drawn: Array[Vector2] = facade.windows().values()
		drawn.sort()
		if burning != drawn or drawn.is_empty():
			wrong_windows.append(tile)
		if past_the_end:
			spilled.append(tile)
		# The last pictures it draws, against what stands out from that wall, each on its foot.
		var shown := DrawnEvent.shown(fire)
		var overlays := facade.standing_out()
		for i in overlays.size():
			var entry := shown[shown.size() - overlays.size() + i]
			stood_over[overlays[i].shows()] = true
			if entry.kind != &"stand" or entry.picture != String(overlays[i].shows()) \
					or not (RecordingEventDrawer.foot_about(entry, fire) + fire.global_position) \
							.is_equal_approx(facade.foot() + overlays[i].foot()):
				burnt_over.append(tile)
				break
	for fire: EventInstance in fires.values():
		fire.free()
	t.check(nothing_behind.is_empty(),
			"every front the fire can catch on has a building behind it (%d do not, first %s)"
			% [nothing_behind.size(), nothing_behind.slice(0, 3)])
	t.check(at_a_lot_end > 0,
			"and some of them stand at a lot's end, where flames could spill over (%d)" % at_a_lot_end)
	t.check(wrong_windows.is_empty(),
			"every window the building draws burns and nothing else does (%d are wrong, first %s)"
			% [wrong_windows.size(), wrong_windows.slice(0, 3)])
	t.check(burnt_over.is_empty(),
			"a fire escape and a portico are drawn last, over the fire (%d are not, first %s)"
			% [burnt_over.size(), burnt_over.slice(0, 3)])
	t.check(stood_over.has(Building.CIVIC_PORTICO) and stood_over.size() > 1,
			"and fronts with each of them burned (%s)" % [stood_over.keys()])
	t.check(spilled.is_empty(),
			"the flames stay on the burning building's own facade (%d spill over, first %s)"
			% [spilled.size(), spilled.slice(0, 3)])

	# **Never the power station's front**: its facade is drawn whole whatever its condition says,
	# and its transformer yard has no wall for day 8's arrow to end on. Guarded against vacuity by
	# the station's own fronts, which the same lane offers any row that does not burn.
	var station := Lattices.game().blocks_rect(city.map().power_station_blocks())
	t.check(city.map().has_power_station(), "seed %d has a power station" % FIRE_SEED)
	var station_fronts := 0
	var lane_of_fronts := EventScheduler.row_ground(city.map()).tiles_for(
			Shipped.rows().by_id("cafe_tables"), EventDef.Pavement.AT_THE_FRONT)
	for tile in lane_of_fronts:
		if station.has_point(tile + Vector2i.UP):
			station_fronts += 1
	t.check(station_fronts > 0,
			"seed %d: the power station has fronts on the lane (%d)" % [FIRE_SEED, station_fronts])
	var on_the_station: Array[Vector2i] = []
	for tile: Vector2i in sites:
		if station.has_point(tile + Vector2i.UP):
			on_the_station.append(tile)
	t.check(on_the_station.is_empty(),
			"the fire never catches on the power station (%d fronts do, first %s)"
			% [on_the_station.size(), on_the_station.slice(0, 3)])

	var site: Vector2i = sites.keys()[sites.size() / 2]
	var scarred := _building_at(city, site + Vector2i.UP)
	t.check(scarred != null, "the fire's site has a building behind it")
	if not scarred:
		city.free()
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = FIRE_SEED
	city.start_day(CityState.new(), 4, rng)
	t.check(_burnt_count(city) == 0, "no building is burnt before any fire has left a scar")

	run.add_scar("burnt_shell", city.map().tile_to_world(site))
	city.start_day(CityState.new(), 4, rng)
	t.check(scarred.condition() == Building.Condition.BURNT,
			"the dawn after the fire, the building behind its scar is drawn burnt")
	t.check(_burnt_count(city) == 1, "and no other building is (%d are)" % _burnt_count(city))
	city.start_day(CityState.new(), 5, rng)
	t.check(scarred.condition() == Building.Condition.BURNT and _burnt_count(city) == 1,
			"and every dawn after that, the same one")
	# Day 11's market boards its block up during the day (`present_block()`), and the burnt
	# building is never boarded up with it.
	city.fronts().present_block(
			city.map().block_at(city.map().tile_rect_to_world(scarred.lot_rect()).get_center()),
			CityState.new())
	t.check(scarred.condition() == Building.Condition.BURNT,
			"its block shown anew during the day leaves the burnt building burnt")

	city.free()

## The one `Building` whose lot holds `tile`, or null.
func _building_at(city: City, tile: Vector2i) -> Building:
	for building in city.buildings():
		if building.lot_rect().has_point(tile):
			return building
	return null

func _burnt_count(city: City) -> int:
	var burnt := 0
	for building in city.buildings():
		if building.condition() == Building.Condition.BURNT:
			burnt += 1
	return burnt
