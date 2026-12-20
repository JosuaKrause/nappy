extends RefCounted
## **What the horn does on a played street**: two crowds, each walked three ways for a minute on the physics
## tick, printed as one `HORN_WALK_JSON` line a walk. It asks nothing a branch could have renamed (her position
## in, the crowd's tick, the cars' moods and the sources' sum out), so the same file runs on main and on a
## branch and the two outputs are compared line by line:
##
## - `places`: a hash of where every walker and car stood on every tick, so two runs whose crowds moved alike
##   print the same one;
## - `horns`: every horn as `[tick, car, px/s]`, the car named by its place in the crowd's list, with how fast
##   it drove;
## - `sounding`: how many ticks a car in front of her was sounding, in seconds over all cars;
## - `points`: what the crowd charges where she stands, in points of the meter, summed over the walk;
## - `strikes`: how many times a car struck her.
##
## Run it with `tools/test.sh probes/golden_pelican_horn_walks.gd`.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const STEP := 1.0 / 30.0
const WARMUP := 300
const WINDOW := 1800
## A city's seed, the day of the crowd.
const CROWDS: Array[Vector2i] = [Vector2i(4242, 1), Vector2i(90210, 9)]
## Over the main road and back, waiting on each curb; down the middle line of the main road; and down the middle
## line of an ordinary street, between its two lanes, where both lanes' horns reach her and no car's nose does.
const WALKS: Array[String] = ["over the main road", "down the main road", "down an ordinary street"]
const RUN_SEED := 2

var _horns := 0
var _strikes := 0

func run(t: TestRunner) -> void:
	var on_horn := func(_at: Vector2) -> void: _horns += 1
	var on_strike := func(_why: String) -> void: _strikes += 1
	EventBus.car_near_miss.connect(on_horn)
	EventBus.hard_fail_triggered.connect(on_strike)
	var her := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	her.add_child(camera)
	t.add_child(her)
	her.set_physics_process(false)
	her.set_process(false)
	for which in CROWDS:
		var city: City = RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		RunCity.build(city, RunCity.started_run(RUN_SEED),
				CityGenerator.generate(which.x, Lattices.game()))
		for walk in WALKS:
			print("HORN_WALK_JSON " + JSON.stringify(_walk(city, her, which, walk)))
		RunCity.crowd(city).use_player(null)
		RunCity.crowd(city).use_focus(null)
		city.free()
	her.free()
	EventBus.car_near_miss.disconnect(on_horn)
	EventBus.hard_fail_triggered.disconnect(on_strike)
	t.check(true, "ran")

func _walk(city: City, her: Stroller, which: Vector2i, walk: String) -> Dictionary:
	var ends := _ends_of(city.map(), walk)
	var crowd := RunCity.crowd(city)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("horn-walks:%d:%d" % [which.x, which.y])
	crowd.start_day(which.y, rng, ends[0])
	crowd.use_player(her)
	crowd.use_focus(StrollerFocus.new(her))
	crowd.use_bus(EventBus)
	_strikes = 0
	var here := ends[0]
	var toward := 1
	var waits := 0
	var places := 0
	var horns: Array[Array] = []
	var sounding := 0
	var points := 0.0
	var was := {}
	for tick in WARMUP + WINDOW:
		var left := ends[toward] - here
		var stride := Tuning.WALK_SPEED * STEP
		var going := Vector2.ZERO
		if waits > 0:
			waits -= 1
		elif left.length() <= stride:
			here = ends[toward]
			toward = 1 - toward
			waits = 30 if walk == WALKS[0] else 0
		else:
			going = left.normalized()
			here += going * stride
		her.global_position = here
		her.velocity = going * Tuning.WALK_SPEED
		_horns = 0
		crowd._physics_process(STEP)
		var agents := crowd.agents()
		var told := _horns
		for index in agents.size():
			var agent := agents[index]
			places = hash([places, agent.position])
			if agent.lane().kind() != CrowdAgent.Kind.CAR:
				continue
			var loud := agent.mood().is_startled()
			if tick >= WARMUP and loud:
				sounding += 1
			if told > 0 and loud and not was.get(agent, false):
				told -= 1
				if tick >= WARMUP:
					horns.append([tick - WARMUP, index, roundi(agent.speed())])
			was[agent] = loud
		if tick >= WARMUP:
			points += crowd.sources().total_at(here) * STEP
	return {"seed": which.x, "day": which.y, "walk": walk, "places": places, "horn_count": horns.size(),
			"sounding": snappedf(sounding * STEP, 0.01), "points": snappedf(points, 0.1),
			"strikes": _strikes, "horns": horns}

## The two ends of a walk: the curbs of the main road in mid-block by the middle of the city, or a stretch of two
## blocks and the street between them of a street's middle line.
func _ends_of(map: CityMap, walk: String) -> Array[Vector2]:
	var up := map.lattice().up()
	var across := map.lattice().across()
	var row := Tuning.CITY_BLOCKS.y / 2
	if walk == WALKS[0]:
		var street := map.main_road_corridor()
		var y := across.end_px(row) + 4.0 * Tuning.TILE_SIZE
		return [Vector2(up.start_px(street) + up.sidewalk_px() - 8.0, y),
				Vector2(up.end_px(street) - up.sidewalk_px() + 8.0, y)]
	var street := map.main_road_corridor() if walk == WALKS[1] else _an_ordinary_street(map, row)
	var x := up.middle_px(street)
	return [Vector2(x, across.end_px(row)), Vector2(x, across.start_px(row + 2))]

func _an_ordinary_street(map: CityMap, row: int) -> int:
	var up := map.lattice().up()
	var across := map.lattice().across()
	for street in range(1, Tuning.CITY_BLOCKS.x):
		var open := true
		for along in range(across.end_of(row), across.start_of(row + 2)):
			open = open and map.street_kind(true, street, along) == GameEnums.StreetKind.ORDINARY \
					and Tile.is_road(map.tile_at(Vector2i(up.start_of(street) + up.road_start(), along)))
		if open:
			return street
	return 1
