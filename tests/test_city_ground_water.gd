extends RefCounted
## The water a city paints off its map's southern edge, and which ground surface owns it: the shore
## the ground keeps resident is water on every cell south of the bulkhead row and clear of the
## bridge's columns, each open-water cell drawn by one animated surface and none by the static tile
## layer, each cell of the bulkhead row by the static layer's sea wall alone, with no water under
## it, since the water begins at the wall's foot, and a repaint (the escape's route tint) keeps the shoreline and the bridge gap.
##
## **This is a direct test of the city's painting** (`City.scenery_ground_source()` decides each
## cell, the ground lays what it says): the real city is built, from a cached map
## (`tests/city_map_cache.gd`). Where in the water's tile a surface draws each cell from is
## `tests/test_south_water_tile.gd`'s.

const MapCache := preload("res://tests/city_map_cache.gd")
const GroundCells := preload("res://tests/ground_cells.gd")
const CITY_SCENE := preload("res://scenes/world/city.tscn")
const WATER_SEED := 4242

func run(t: TestRunner) -> void:
	_test_water_ownership(t)

func _test_water_ownership(t: TestRunner) -> void:
	var run := RunCity.started_run(WATER_SEED)
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	RunCity.build(city, run, MapCache.of(WATER_SEED))
	var shore_reach := float(CityMap.OUTSIDE_DEPTH_TILES * Tuning.TILE_SIZE)
	# Inspect the complete shore explicitly, corners under the forest bands included; an ordinary
	# home boot retains none of this water.
	city.prepare_scenery_in(Rect2(Vector2(-shore_reach, city.map().world_size().y),
			Vector2(city.map().world_size().x + 2.0 * shore_reach,
					CityMap.OUTSIDE_DEPTH_TILES * Tuning.TILE_SIZE)))
	# Out of view, the city keeps the residency it was given: its own process frame would otherwise
	# follow the camera home and release the shore this inspects.
	city.visible = false
	var surfaces: Array[SceneryWater] = []
	for chunk: TileMapLayer in city.scenery_ground.chunks().values():
		for child in chunk.get_children():
			if child is SceneryWater:
				surfaces.append(child)
	t.check(not surfaces.is_empty(), "the resident shoreline supplies water surfaces")
	var water := surfaces[0]
	t.check(not water.cells.is_empty(), "the actual city supplies water cells")
	var expected: Dictionary[Vector2i, bool] = {}
	var bridge_left := city.map().main_road_corridor() * Lattices.up().period() + Lattices.game().sidewalk()
	var bridge_right := bridge_left + Lattices.up().width() - 2 * Lattices.game().sidewalk()
	# Residency prepares whole chunks, including water beyond the requested shore. The bridge
	# carries its road on for as far as any view asks, so its columns are never water. The
	# bulkhead row, the first row past the map, is the sea wall, and the water begins below it.
	var bulkhead_row := city.map().size_in_tiles().y
	var sea_wall: Array[Vector2i] = []
	for key: Vector2i in city.scenery_ground.chunks():
		var start := key * SceneryGround.CHUNK_TILES
		if bulkhead_row >= start.y and bulkhead_row < start.y + SceneryGround.CHUNK_TILES:
			for x in range(start.x, start.x + SceneryGround.CHUNK_TILES):
				if x < bridge_left or x >= bridge_right:
					sea_wall.append(Vector2i(x, bulkhead_row))
		for y in range(maxi(start.y, bulkhead_row + 1), start.y + SceneryGround.CHUNK_TILES):
			for x in range(start.x, start.x + SceneryGround.CHUNK_TILES):
				if x < bridge_left or x >= bridge_right:
					expected[Vector2i(x, y)] = true
	var actual: Dictionary[Vector2i, bool] = {}
	var count := 0
	for surface in surfaces:
		for tile in surface.cells:
			actual[tile] = true
			count += 1
			t.check(GroundCells.source_id(city.scenery_ground, tile) == -1,
					"open water has no duplicate pixel owner in the static TileMap")
	t.check(not sea_wall.is_empty(), "the resident shore holds bulkhead cells (%d)" % sea_wall.size())
	for tile in sea_wall:
		t.check(GroundCells.source_id(city.scenery_ground, tile) == GroundTiles.BULKHEAD
				and not actual.has(tile),
				"the bulkhead row is the static layer's sea wall, with no water drawn under it (%s)"
				% tile)
	t.check(actual == expected and actual.size() == count,
			"resident water has one owner per cell, from the sea wall's foot south, and excludes the "
			+ "bridge columns at every depth")
	var size := city.map().size_in_tiles()
	for y in range(size.y + 1, size.y + CityMap.OUTSIDE_DEPTH_TILES):
		for x in range(-CityMap.OUTSIDE_DEPTH_TILES, size.x + CityMap.OUTSIDE_DEPTH_TILES):
			if x < bridge_left or x >= bridge_right:
				t.check(actual.has(Vector2i(x, y)),
						"water fills the complete requested shore, south-west and south-east corners included")
	# The splash stands over exactly the wall cells that have water south of them, none at the
	# bridge's columns.
	var splashed: Dictionary[Vector2i, bool] = {}
	for chunk: TileMapLayer in city.scenery_ground.chunks().values():
		for child in chunk.get_children():
			if child is SeaWallSplash:
				for tile: Vector2i in (child as SeaWallSplash).wall_cells():
					splashed[tile] = true
					t.check(not actual.has(tile) and actual.has(tile + Vector2i.DOWN),
							"the splash stands on a wall cell with open water directly south (%s)"
							% tile)
	var wall_set: Dictionary[Vector2i, bool] = {}
	for tile in sea_wall:
		wall_set[tile] = true
	t.check(splashed == wall_set,
			"the splash stands over every sea-wall cell and none at the bridge's columns")
	# The escape's route tint repaints every resident chunk, shore included, as the game does.
	city.tint_the_route(null)
	t.check(not is_instance_valid(water), "repaint releases the prior water surfaces")
	for tile: Vector2i in expected:
		t.check(GroundWater.at(city.scenery_ground, tile), "repaint preserves the shoreline and bridge gap")
	city.free()
