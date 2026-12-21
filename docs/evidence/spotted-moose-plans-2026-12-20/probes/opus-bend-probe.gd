extends RefCounted
## Contacts of a walk down one sidewalk with a thing at the curb of every block: as main, walkers one lane over, walkers bent.
const STEP := 1.0 / 30.0
const CITY_SCENE := preload("res://scenes/world/city.tscn")
const PERIOD := 14
const THING_TILE := 2
var _bumps := 0

func run(t: TestRunner) -> void:
	EventBus.crowd_bumped.connect(func(_at: Vector2) -> void: _bumps += 1)
	var totals := {}
	var seconds := {}
	for city_seed: int in [11, 23, 37, 41, 59, 73]:
		var run := RunCity.started_run(4242)
		var city: City = RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		RunCity.build(city, run, CityGenerator.generate(city_seed, Lattices.game()))
		var map := city.map()
		var runs := _runs(map)
		for i in mini(runs.size(), 2):
			_walks(city, map, runs[i], city_seed, totals, seconds)
		city.free()
	var keys := totals.keys()
	keys.sort()
	for key: String in keys:
		print("OB %s contacts %d in %.0f s = %.2f per 40 s" % [key, totals[key], seconds[key],
				40.0 * float(totals[key]) / float(seconds[key])])
	t.check(true, "ran")

func _runs(map: CityMap) -> Array[Vector3i]:
	var found: Array[Vector3i] = []
	for corridor in range(1, CrowdLanes.corridor_count(Tuning.CITY_BLOCKS.x) - 1):
		if corridor == map.main_road_corridor():
			continue
		var from := -1
		for along in range(4, map.size_in_tiles().y - 3):
			var good := along < map.size_in_tiles().y - 4 and \
					map.street_kind(true, corridor, along) == GameEnums.StreetKind.ORDINARY \
					and map.is_street(Vector2i(corridor * PERIOD + 4, along)) \
					and map.is_street(Vector2i(corridor * PERIOD + 5, along))
			if good and from < 0:
				from = along
			elif not good and from >= 0:
				if along - from >= PERIOD * 4:
					found.append(Vector3i(corridor, from, along))
				from = -1
	found.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return a.z - a.y > b.z - b.y)
	return found

func _walks(city: City, map: CityMap, way: Vector3i, city_seed: int, totals: Dictionary, seconds: Dictionary) -> void:
	var curb_tile := -1
	for offset in range(3, PERIOD):
		if Lattices.up().sidewalk_lanes().has(offset) and offset >= 4:
			curb_tile = way.x * PERIOD + offset
			break
	var curb := float(curb_tile * Tuning.TILE_SIZE)
	var tiles: Array[Vector2i] = []
	var things: Array[Vector2] = []
	for along in range(way.y, way.z):
		if posmod(along, PERIOD) == 6 + THING_TILE:
			tiles.append(Vector2i(curb_tile, along))
			things.append(Vector2(curb, (along + 0.5) * Tuning.TILE_SIZE))
	if city_seed == 11:
		print("OB way %s curb tile %d things %d" % [way, curb_tile, things.size()])
	for mode: String in ["0 main", "1 lane", "2 bend24", "3 bend30"]:
		for line: float in [32.0, 36.0, 40.0, 42.0]:
			map.clear_day_obstructions()
			LaneMover.probe_at = things
			LaneMover.probe_reach = 0.0
			if mode == "1 lane":
				map.obstruct_tiles(987654, tiles)
			elif mode == "2 bend24":
				LaneMover.probe_reach = 24.0
			elif mode == "3 bend30":
				LaneMover.probe_reach = 30.0
			var key := "%s line %d" % [mode, int(line)]
			var walk := _walk(city, way, curb + line, city_seed)
			totals[key] = int(totals.get(key, 0)) + walk.x
			seconds[key] = float(seconds.get(key, 0.0)) + float(walk.y) * STEP
	map.clear_day_obstructions()
	LaneMover.probe_reach = 0.0

func _walk(city: City, way: Vector3i, x: float, city_seed: int) -> Vector2i:
	var rig := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	rig.add_child(camera)
	city.add_child(rig)
	rig.set_physics_process(false)
	var y := float((way.y + 1) * Tuning.TILE_SIZE)
	rig.global_position = Vector2(x, y)
	var crowd := RunCity.crowd(city)
	RunCity.simulation(city).meet_her(rig)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("placement-opus:%d" % city_seed)
	crowd.start_day(1, rng, rig.global_position)
	crowd.use_bus(EventBus)
	_bumps = 0
	var steps := 0
	while y < float((way.z - 1) * Tuning.TILE_SIZE):
		y += Tuning.WALK_SPEED * STEP
		rig.global_position = Vector2(x, y)
		rig.velocity = Vector2(0.0, Tuning.WALK_SPEED)
		crowd._physics_process(STEP)
		steps += 1
	RunCity.simulation(city).meet_her(null)
	rig.free()
	return Vector2i(_bumps, steps)
