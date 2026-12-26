extends Node
## Stills of the ground, to hold a change to how it is drawn the same pixel for pixel: for each of several
## days a fresh city is built and started, and for every kind of ground the city lays (each source of
## `GroundTiles`, the shore's wall and water, the land outside) a view of the world is drawn centred on
## two tiles of it and written as a PNG, with its SHA-256 on one line of the log. A run on a build before the
## change and one after it, on the same seed and days, are compared by those lines and, where one differs, by
## the two pictures.
##
## It asks the city only what every build of it answers (`scenery_ground_source()`, `prepare_scenery_in()`),
## so the same file runs on both. Run its scene in a window with --no-save --no-telemetry;
## GROUND_STILLS_OUTPUT is a fresh folder the pictures and `stills.tsv` are written to.

const CITY: PackedScene = preload("res://scenes/world/city.tscn")
const MapCache := preload("res://tests/city_map_cache.gd")
const SEED := 4242
const DAYS: Array[int] = [1, 12]
## How many tiles of each kind of ground are photographed.
const SAMPLES := 2

var _city: City
var _camera: Camera2D
var _lines: Array[String] = []

func _ready() -> void:
	if not "--no-save" in OS.get_cmdline_user_args() \
			or OS.get_environment("GROUND_STILLS_OUTPUT").is_empty():
		push_error("ground_stills requires --no-save and GROUND_STILLS_OUTPUT")
		get_tree().quit(1)
		return
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	call_deferred("_run")

func _run() -> void:
	var folder := OS.get_environment("GROUND_STILLS_OUTPUT")
	DirAccess.make_dir_recursive_absolute(folder)
	for day in DAYS:
		await _day(day, folder)
	_lines.append("debug-layers-field-outlines\t" + _field_outlines(MapCache.of(SEED)))
	var file := FileAccess.open(folder.path_join("stills.tsv"), FileAccess.WRITE)
	file.store_string("\n".join(_lines) + "\n")
	file.close()
	print("GROUND_STILLS %d stills" % _lines.size())
	get_tree().quit(0)

func _day(day: int, folder: String) -> void:
	var map := MapCache.of(SEED)
	var run := RunCity.started_run(SEED)
	_city = RunCity.new_city(CITY)
	add_child(_city)
	RunCity.build(_city, run, map)
	_city.scenery.set_process(false)
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), day)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("ground-stills:%d" % day)
	_city.start_day(state, day, rng)
	_city.scenery_ground.set_process(false)
	var extent := Tuning.VIEW_HALF_EXTENT * 2.0
	_camera = Camera2D.new()
	_camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_camera.zoom = get_viewport().get_visible_rect().size / extent
	add_child(_camera)
	for site: Dictionary in _sites(map):
		var at: Vector2 = site.at
		_camera.position = at
		_camera.force_update_scroll()
		_city.prepare_scenery_in(Rect2(at - extent / 2.0, extent))
		for _frame in 3:
			await DrawnFrame.wait(get_tree())
		var image := get_viewport().get_texture().get_image()
		var name := "day%d-source%02d-%s.png" % [day, site.source, site.tile_name]
		image.save_png(folder.path_join(name))
		var context := HashingContext.new()
		context.start(HashingContext.HASH_SHA256)
		context.update(image.get_data())
		_lines.append("%s\t%s" % [name, context.finish().hex_encode()])
	_camera.free()
	_city.free()
	await get_tree().process_frame

## The SHA-256 of what the developer's field layer keeps of a circle round every seventh walkable tile of
## `map` (`DebugLayers.open_runs()`, which asks where the walls of the ground are): the layer's one reader of
## the ground's tiles, which a picture of the ground does not show.
func _field_outlines(map: CityMap) -> String:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	var size := map.size_in_tiles()
	var count := 0
	for y in size.y:
		for x in size.x:
			var tile := Vector2i(x, y)
			count += 1
			if count % 7 != 0 or not map.is_walkable(tile):
				continue
			var at := map.tile_to_world(tile)
			var outline := PackedVector2Array()
			for corner in 32:
				outline.append(at + Vector2.from_angle(TAU * corner / 32.0) * 150.0)
			context.update(var_to_bytes(DebugLayers.open_runs(outline, at, map)))
	return context.finish().hex_encode()

## The photographed places: for every source the map or the land round it lays, `SAMPLES` tiles spread along
## the order the tiles are read in, each with the world place of its middle.
func _sites(map: CityMap) -> Array[Dictionary]:
	var by_source := {}
	var size := map.size_in_tiles()
	var reach := map.outside_depth() + 2
	for y in range(-reach, size.y + reach):
		for x in range(-reach, size.x + reach):
			var tile := Vector2i(x, y)
			var source := _city.scenery_ground_source(tile)
			if source < 0:
				continue
			if not by_source.has(source):
				by_source[source] = [] as Array[Vector2i]
			(by_source[source] as Array[Vector2i]).append(tile)
	var sites: Array[Dictionary] = []
	var sources: Array = by_source.keys()
	sources.sort()
	for source: int in sources:
		var tiles: Array[Vector2i] = by_source[source]
		for index in SAMPLES:
			var tile := tiles[(tiles.size() * (index * 2 + 1)) / (SAMPLES * 2)]
			sites.append({"source": source, "tile_name": "%d_%d" % [tile.x, tile.y],
				"at": map.tile_to_world(tile)})
	return sites
