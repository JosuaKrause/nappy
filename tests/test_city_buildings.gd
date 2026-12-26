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
## a street fire stands before, and the dawn after it shows that building burnt. So are the walls that can fall into a street.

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
	_test_a_roof_with_nothing_to_cover_keeps_its_furniture_on_its_interior(t)
	await _test_the_real_sweep_runs_each_roof_up_the_wall_as_far_as_its_house_is_high(t)
	await _test_a_wall_beside_the_power_station_is_covered_only_over_its_hall(t)
	await _test_a_roof_before_the_power_stations_yard_ends_with_its_lot(t)
	await _test_a_roof_reaches_over_a_sidewalk_and_over_nothing_else(t)
	await _test_the_real_sweep_marks_a_courtyard_seam_seamless_and_an_ordinary_one_not(t)
	await _test_the_real_sweep_keeps_roof_furniture_off_every_lip(t)
	await _test_a_real_sweep_of_cities_puts_everything_in_the_open(t)
	_test_a_dawn_replaces_no_building_and_no_collision(t)
	_test_every_building_stands_among_the_entities_at_its_south_edge(t)
	_test_the_city_stands_a_lamp_and_a_light_for_each_the_map_holds(t)
	_test_she_walks_through_no_solid_tile_beside_her_door(t)
	await _test_the_scarred_building_shows_burnt(t)
	_test_a_wall_falls_off_a_house_at_its_street(t)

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

## A roof with nothing to cover stands its units only on its interior, the cells no lip is drawn on.
func _test_a_roof_with_nothing_to_cover_keeps_its_furniture_on_its_interior(t: TestRunner) -> void:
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
		city.free()
	t.check(ordered > 0, "the sweep met unextended roofs to ask (%d)" % ordered)
	t.check(extended > 0, "the sweep met extended roofs to leave out (%d)" % extended)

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
				t.check(_shows(building, col) == (from < building.wall_tiles()),
						"seed %d: the wall of %s shows at column %d exactly where it is higher than the roof before it (from row %d)"
						% [map.city_seed(), building.lot_rect(), col, from])
				higher += int(from < building.wall_tiles())
		city.free()
	t.check(checked > 0, "the sweep met at least one real covered column to check the extension's own wiring on (%d)" % checked)
	t.check(higher > 0, "and one whose upper floors show over the house before it (%d)" % higher)
	t.check(edge_fronts > 0, "the sweep met a front facing the map's edge (%d)" % edge_fronts)

## Whether anything of `building`'s wall shows at tile column `col`, as its facade says.
static func _shows(building: Building, col: int) -> bool:
	var middle := (col + 0.5) * Building.TILE
	return building.facade().open_wall().any(
			func(stretch: Vector2) -> bool: return stretch.x < middle and middle < stretch.y)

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
					t.check(covered and _things_in(_front_of(fronts, wall), col / FrontGrid.BAY_TILES) == 0,
							"seed %d: a wall over the hall (column %d) is covered and has nothing on its ground floor" % [seed_value, col])
					var up := mini(wall.wall_tiles(), station.wall_tiles())
					t.check(station_rows == station.roof_tiles() + up,
							"seed %d: the hall's roof is drawn %d rows taller over that wall (%d rows)"
							% [seed_value, up, station_rows])
				else:
					over_yard += 1
					t.check(not covered and _shows(wall, col),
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
			# The teeth of a notched edge stand over the roof, and end where another roof would.
			var teeth := CityKit.NOTCHES_OVER_THE_ROOF if not front.parts_named(["notched_"]).is_empty() else 0.0
			var reach := front.roof_reach_at(col) + (teeth if over_sidewalk else 0.0)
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
				var lip_drawn: bool = _front_of(fronts, building).has_a_ledge_over(col)
				t.check(not cap_drawn,
						"seed %d: a roof that runs up a wall has no raised edge where it ends" % map.city_seed())
				t.check(lip_drawn != same_courtyard,
						"seed %d: the covered piece's wall ends in a ledge exactly off a seamless seam"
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
		var bricks := piece.parts_named(["bricks"])
		for picture: StringName in [CityKit.bricks().picture(), Building.ROOF]:
			var colour := piece.colour_of(picture)
			if picture != Building.ROOF:
				colour = bricks[0].colour if not bricks.is_empty() else Color.TRANSPARENT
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

## How many things stand on the ground floor in `bay`: a window, a door, a shop, a public building's way in.
static func _things_in(front: FrontReads, bay: int) -> int:
	var here := int(front.windows().has(Vector2i(bay, 0))) + int(front.doors().has(bay))
	for first: int in front.shops().keys() + front.public_ways_in().keys():
		here += int(bay == first or bay == first + 1)
	return here

## Full `City` scenes across a spread of seeds, the only path that exercises
## `City._spawn_buildings()`'s own wiring of `is_on_home_block()`, `mark_as_her_building()` and
## `covered_ground_cols()` off `CityMap.home_block_coordinate()`, `map.home_tile_rect()` and `map.is_walkable()`,
## rather than a fixture set directly: a covered bay has nothing on its ground floor and its windows on the floors
## over the roof before it, a wall at an alley has nothing on its ground floor either and plain windows over it, a house of
## any height with any other bay in the open has a way in, no two public buildings of a city wear the same front, and her building has a window in every bay her door is not in.
func _test_a_real_sweep_of_cities_puts_everything_in_the_open(t: TestRunner) -> void:
	var met := {}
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
		var wrong: Array[String] = []
		var looks: Array[String] = []
		for building: Building in city.buildings():
			var front := _front_of(fronts, building)
			if building.is_a_front_yard():
				continue
			if not front.public_ways_in().is_empty():
				looks.append(_over_the_way_in(front))
			_check_the_facade(t, building, front, map.city_seed(), met)
			wrong.append_array(_faults_of_what_hangs(building, front, map, met))
			if building.is_power_station():
				continue
			wrong.append_array(_faults_at_an_alley(building, front, map, met))
			if building.is_on_home_block():
				wrong.append_array(_faults_of_the_home_block(building, front, map, met))
			else:
				wrong.append_array(_faults_of_a_front(building, front, map, standing, courtyards, met))
		t.check(wrong.is_empty(), "seed %d: every front has its things in the open (%d faults, first %s)"
				% [map.city_seed(), wrong.size(), wrong.slice(0, 3)])
		for look in looks:
			_count(met, "public")
			_count(met, "in stone" if look.begins_with("entrance_") else "with a portico")
			t.check(looks.count(look) == 1,
					"seed %d: no two public buildings are alike (%s)" % [map.city_seed(), looks])
		city.free()
	for kind: String in ["public", "in stone", "with a portico", "windows", "tall", "door", "shops", "standing out", "covered", "roof units", "her door",
			"low way in", "high way in",
			"covered bays", "windows over a roof", "wholly covered",
			"bays at an alley", "windows over an alley", "windows to hang from", "one over a way in", "one behind an escape"]:
		t.check(met.get(kind, 0) > 0, "the sweep met %s (%d)" % [kind, met.get(kind, 0)])

## The windows a chute may hang from (`Building.windows_to_hang_from()`) against what is drawn: each bay with a window drawn
## on the first floor over the ground, no way in drawn below it and no fire escape before it, and no other bay. None on the
## power station.
func _faults_of_what_hangs(building: Building, front: FrontReads, map: CityMap, met: Dictionary) -> Array[String]:
	var wrong: Array[String] = []
	var told := building.windows_to_hang_from()
	if building.is_power_station():
		return ["the power station has a window to hang from"] as Array[String] if not told.is_empty() else wrong
	for bay in building.bays():
		var over_a_way_in := front.doors().has(bay)
		for first: int in front.public_ways_in():
			over_a_way_in = over_a_way_in or bay == first or bay == first + 1
		for col in range(bay * FrontGrid.BAY_TILES, (bay + 1) * FrontGrid.BAY_TILES):
			over_a_way_in = over_a_way_in or building.is_her_building() and _under_door(building, col, map)
		var behind_an_escape := false
		for first: int in front.escapes():
			behind_an_escape = behind_an_escape or bay == first or bay == first + 1
		var drawn := front.windows().has(Vector2i(bay, 1))
		if drawn and over_a_way_in:
			_count(met, "one over a way in")
		if drawn and behind_an_escape:
			_count(met, "one behind an escape")
		var expected := drawn and not over_a_way_in and not behind_an_escape
		if expected:
			_count(met, "windows to hang from")
		if told.has(building.bay_centre_x(bay)) != expected:
			wrong.append("%s bay %d %s a window to hang from" % [building.lot_rect(), bay, "is not" if expected else "is"])
	return wrong

## What whoever stands before a public building tells it from another by: its entrance, or the relief over its portico; on
## one floor, which has no relief, what stands on its ledge.
static func _over_the_way_in(front: FrontReads) -> String:
	for sign_of: String in ["entrance_", "over_portico_", "gargoyle", "head_", "lion"]:
		var found := front.parts_named([sign_of])
		if not found.is_empty():
			return String(found[0].name)
	return "portico"

static func _count(met: Dictionary, kind: String) -> void:
	met[kind] = met.get(kind, 0) + 1

## Whether an alley or a courtyard's passage lies right before any of `bay` of `building`.
static func _is_at_an_alley(building: Building, bay: int, map: CityMap) -> bool:
	for col in range(bay * FrontGrid.BAY_TILES, (bay + 1) * FrontGrid.BAY_TILES):
		if map.tile_at(_tile_south_of(map, building, col)) == GameEnums.TileType.ALLEY:
			return true
	return false

## **A wall at an alley is no front** (inbox #2699: "alleyways wouldn't have doors... or windows?"): no window, door,
## shop, portico or sheet on its ground floor, and over it neither flowers nor a balcony. Asked of every bay by the
## ground the map has before it; a wall partly at an alley, which no city here has, is `tests/test_ground_floor.gd`'s.
func _faults_at_an_alley(building: Building, front: FrontReads, map: CityMap, met: Dictionary) -> Array[String]:
	var wrong: Array[String] = []
	for bay in building.bays():
		if not _is_at_an_alley(building, bay, map):
			continue
		_count(met, "bays at an alley")
		if _things_in(front, bay) > 0:
			wrong.append("%s has something at an alley in bay %d" % [building.lot_rect(), bay])
		for level in range(1, building.wall_tiles() / FrontGrid.FLOOR_TILES):
			var window: String = front.windows().get(Vector2i(bay, level), "")
			if window == "":
				continue
			_count(met, "windows over an alley")
			var look := FrontReads.look_of(window)
			if not CityKit.stands_behind_an_escape(look) and not CityKit.has_a_machine(look):
				wrong.append("%s has %s over an alley" % [building.lot_rect(), window])
	for place in building.sheet_places():
		if map.tile_at(_tile_south_of(map, building, place.column())) == GameEnums.TileType.ALLEY:
			wrong.append("%s has a sheet at an alley in column %d" % [building.lot_rect(), place.column()])
	return wrong

func _faults_of_the_home_block(building: Building, front: FrontReads, map: CityMap, met: Dictionary) -> Array[String]:
	var wrong: Array[String] = []
	if not building.covered_ground_cols().is_empty():
		wrong.append("a house of her block is told of a covered column")
	if not front.escapes().is_empty():
		wrong.append("a house of her block has a fire escape")
	if building.is_her_building():
		for bay in building.bays():
			var hers := false
			for col in range(bay * FrontGrid.BAY_TILES, (bay + 1) * FrontGrid.BAY_TILES):
				hers = hers or _under_door(building, col, map)
			if hers:
				_count(met, "her door")
			if front.windows().has(Vector2i(bay, 0)) == hers:
				wrong.append("her ground floor's bay %d" % bay)
	return wrong

func _faults_of_a_front(building: Building, front: FrontReads, map: CityMap, standing: Dictionary,
		courtyards: Array[Rect2i], met: Dictionary) -> Array[String]:
	var wrong: Array[String] = []
	var open := 0
	var cover := building.covered_ground_cols()
	for bay in building.bays():
		var from := 0
		var touched := false
		for col in range(bay * FrontGrid.BAY_TILES, (bay + 1) * FrontGrid.BAY_TILES):
			from = maxi(from, _wall_covered_at(map, standing, courtyards, building, col).y)
			touched = touched or col < cover.size() and cover[col]
		if not touched:
			open += int(from == 0 and not _is_at_an_alley(building, bay, map))
			continue
		_count(met, "covered bays")
		if _things_in(front, bay) > 0 or front.escapes().has(bay):
			wrong.append("%s has something in covered bay %d" % [building.lot_rect(), bay])
		for level in range(1, building.wall_tiles() / FrontGrid.FLOOR_TILES):
			var shows := front.windows().has(Vector2i(bay, level))
			if shows:
				_count(met, "windows over a roof")
			if shows != (level * FrontGrid.FLOOR_TILES >= from):
				wrong.append("%s bay %d floor %d behind a roof up to row %d" % [building.lot_rect(), bay, level, from])
	var ways_in := front.doors().size() + front.shops().size() + front.public_ways_in().size()
	if open == 0:
		_count(met, "wholly covered" if cover.has(true) else "none before it")
		if ways_in > 0:
			wrong.append("%s has a way in nobody can stand before" % building.lot_rect())
	else:
		_count(met, "low way in" if building.wall_tiles() == FrontGrid.FLOOR_TILES else "high way in")
		if ways_in == 0:
			wrong.append("%s has no way in" % building.lot_rect())
	return wrong

## What a real building says shows on its front (`Building.facade()`, which the fire burns on) is what
## it is drawn with: every window, the tall ones among them, the door, each shop, what stands out from the wall, and the
## roof units. `met` counts what the sweep met. The power station says nothing, since it draws a front of its own.
func _check_the_facade(t: TestRunner, building: Building, front: FrontReads, seed_used: int,
		met: Dictionary) -> void:
	var facade := building.facade()
	if building.is_power_station():
		t.check(facade == null, "seed %d: the power station has no facade to burn" % seed_used)
		return
	var said := "seed %d: the facade at %s has" % [seed_used, building.lot_rect()]
	t.check(facade.foot() == building.global_position + Vector2(front.left_edge(), 0.0),
			"%s its foot at the wall's west end" % said)
	var drawn := front.windows()
	var told: Array[Vector2i] = facade.windows().keys()
	var tall := false
	for cell in told:
		var is_tall := drawn.has(cell) and drawn[cell].begins_with("tall_")
		tall = tall or is_tall
		t.check(drawn.has(cell) and facade.has_a_tall_window(cell) == is_tall, "%s the window at %s as it is drawn" % [said, cell])
	t.check(told.size() == drawn.size(), "%s every window (%d of %d)" % [said, told.size(), drawn.size()])
	t.check(facade.shops().size() == front.shops().size(), "%s every shop" % said)
	t.check((facade.entrance() == Vector2.INF) == front.doors().is_empty(), "%s its door" % said)
	var pieces := 0
	for first in front.escapes():
		pieces += front.escapes()[first].size()
	t.check(facade.standing_out().size() == pieces, "%s its fire escapes, and nothing else standing out" % said)
	for unit in RoofReads.units_of(building, front.roof_extension()):
		for cell: Vector2i in unit["cells"]:
			_count(met, "roof units")
			t.check(not facade.roof_is_free(cell.y, cell.x * Building.TILE, (cell.x + 1) * Building.TILE),
					"%s the roof unit on %s" % [said, cell])
	for kind: Array in [["windows", not told.is_empty()], ["tall", tall], ["door", not front.doors().is_empty()],
			["shops", not front.shops().is_empty()], ["standing out", pieces > 0],
			["covered", facade.open_wall().size() != 1 or facade.open_wall()[0].y < building.columns() * Building.TILE]]:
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
		# How many windows burn, each over the middle of one of the openings a fire burns in. A house of one floor may have
		# none beside its door or its shops, which burn themselves.
		var middle := CityKit.window(CityKit.WindowLook.BURNT, false).openings()[0].get_center()
		var to_burn: Array[Vector2i] = facade.windows().keys().filter(func(cell: Vector2i) -> bool:
				return not facade.leaves_out_of_a_fire(cell))
		var burning := 0
		var past_the_end := false
		for entry in DrawnEvent.shown(fire):
			var picture: String = entry.picture
			if not picture.get_file().begins_with("window"):
				continue
			var rect := RecordingEventDrawer.rect_about(entry, fire)
			rect.position += fire.global_position
			var on_the_front := Rect2(rect.position - facade.foot(), rect.size)
			burning += int(to_burn.any(func(cell: Vector2i) -> bool:
					return on_the_front.has_point(facade.windows()[cell] + middle)))
			past_the_end = past_the_end or rect.position.x < wall.position.x \
					or rect.end.x > wall.end.x + WINDOW_SMOKE_LEANS
		if burning != to_burn.size() or burning == 0 and facade.shops().is_empty() and facade.entrance() == Vector2.INF:
			wrong_windows.append(tile)
		if past_the_end:
			spilled.append(tile)
		# The last pictures it draws, against what stands out from that wall, each at its place.
		var shown := DrawnEvent.shown(fire)
		var overlays := facade.standing_out()
		for i in overlays.size():
			var entry := shown[shown.size() - overlays.size() + i]
			stood_over[overlays[i].part().picture()] = true
			if entry.kind != &"lay" or entry.picture != String(overlays[i].part().picture()) \
					or not (RecordingEventDrawer.foot_about(entry, fire) + fire.global_position) \
							.is_equal_approx(facade.foot() + overlays[i].at()):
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
			"a fire escape is drawn last, over the fire (%d are not, first %s)"
			% [burnt_over.size(), burnt_over.slice(0, 3)])
	t.check(stood_over.size() > 1, "and fronts with one burned (%s)" % [stood_over.keys()])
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

## **Which walls can fall into a street** (`CityFronts.falls()`): each is one of a house that stands on that street, on its side of it and
## with the heap before the house, all four sides come up, and only the houses told that theirs lie in a street
## (`show_the_fallen()`) show what is left of one, each until the next dawn says otherwise.
func _test_a_wall_falls_off_a_house_at_its_street(t: TestRunner) -> void:
	var run := RunCity.started_run(FIRE_SEED)
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	RunCity.build(city, run, MapCache.of(FIRE_SEED))
	var falls := city.fronts().falls()
	var one_a_side: Dictionary[WallFall.Wall, WallFall] = {}
	for segment in city.map().street_network().segments():
		var street := city.map().tile_rect_to_world(segment.tile_rect())
		for fall in falls.on(segment.key(), 0):
			one_a_side[fall.side()] = fall
			var lot := city.map().tile_rect_to_world(fall.lot_of_the_house())
			var stands_there := false
			match fall.side():
				WallFall.Wall.NORTH: stands_there = is_equal_approx(lot.position.y, street.end.y)
				WallFall.Wall.SOUTH: stands_there = is_equal_approx(lot.end.y, street.position.y)
				WallFall.Wall.WEST: stands_there = is_equal_approx(lot.position.x, street.end.x)
				WallFall.Wall.EAST: stands_there = is_equal_approx(lot.end.x, street.position.x)
			var along := Vector2(fall.middle().x, lot.get_center().y) if segment.horizontal else Vector2(lot.get_center().x, fall.middle().y)
			t.check(stands_there and lot.has_point(along) and street.has_point(fall.middle()),
					"the %s wall of %s falls into %s before its house" % [WallFall.word_for(fall.side()), fall.lot_of_the_house(), segment.key()])
	t.check(one_a_side.size() == 4, "walls of all four sides can fall (%s)" % [one_a_side.keys()])
	for fall: WallFall in one_a_side.values():
		_building_at(city, fall.lot_of_the_house().position).residence().set_resident(true)
		city.fronts().show_the_fallen([fall] as Array[WallFall])
		var broken := city.buildings().filter(func(house: Building) -> bool:
			return house.get_children().any(func(child: Node) -> bool: return child is FallenWall))
		t.check(broken.size() == 1 and (broken[0] as Building).lot_rect() == fall.lot_of_the_house(),
				"of a fallen %s wall its own house alone shows what is left (%d)" % [WallFall.word_for(fall.side()), broken.size()])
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
