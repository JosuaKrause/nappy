extends RefCounted
## **What the crowd's tick costs while she walks on a road**, where every car within the horn's watch is asked about
## her, and beside it on the sidewalk, where none is: two crowds, each walked up and down the middle line of the main
## road and its sidewalk, one `PULL_OFF_TICK_JSON` line a crowd and walk with the mean of the tick
## (`Crowd._physics_process()`) over a window, in µs, and a hash of where its agents stand at the end, which says
## whether the two sides' crowds did the same. It asks nothing a branch could have renamed, so
## the same file runs on main and on a branch; the two are run in turn, one process each, and the least mean of each
## side is what is compared, since a machine's load only ever adds to a run.
##
## Run it with `tools/test.sh probes/golden_pelican_pull_off_tick_cost.gd`.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const STEP := 1.0 / 30.0
const WARMUP := 150
const WINDOW := 900
## A city's seed, the day of the crowd.
const CROWDS: Array[Vector2i] = [Vector2i(4242, 1), Vector2i(478156010, 13)]
const RUN_SEED := 2
## How far off the main road's middle line she walks: on it, and on the sidewalk by its curb.
const WALKS := {"on the road": 0.0, "on the sidewalk": 44.0}

func run(t: TestRunner) -> void:
	var her := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	her.add_child(camera)
	t.add_child(her)
	her.set_physics_process(false)
	her.set_process(false)
	for which in CROWDS:
		for walk: String in WALKS:
			_walk(t, her, which, walk)
	her.free()
	t.check(true, "ran")

## One crowd, `which`, walked along the main road `walk` for a warmup and a window, with the window's mean tick printed.
func _walk(t: TestRunner, her: Stroller, which: Vector2i, walk: String) -> void:
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	RunCity.build(city, RunCity.started_run(RUN_SEED),
			CityGenerator.generate(which.x, Lattices.game()))
	var map := city.map()
	var up := map.lattice().up()
	var across := map.lattice().across()
	var row := Tuning.CITY_BLOCKS.y / 2
	var x := up.middle_px(map.main_road_corridor()) - float(WALKS[walk])
	var ends: Array[Vector2] = [Vector2(x, across.end_px(row)), Vector2(x, across.start_px(row + 2))]
	var crowd := RunCity.crowd(city)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("pull-off-tick:%d:%d" % [which.x, which.y])
	crowd.start_day(which.y, rng, ends[0])
	crowd.use_player(her)
	crowd.use_focus(StrollerFocus.new(her))
	var here := ends[0]
	var toward := 1
	var spent := 0
	for tick in WARMUP + WINDOW:
		var left := ends[toward] - here
		var stride := Tuning.WALK_SPEED * STEP
		var going := Vector2.ZERO
		if left.length() <= stride:
			here = ends[toward]
			toward = 1 - toward
		else:
			going = left.normalized()
			here += going * stride
		her.global_position = here
		her.velocity = going * Tuning.WALK_SPEED
		var began := Time.get_ticks_usec()
		crowd._physics_process(STEP)
		if tick >= WARMUP:
			spent += Time.get_ticks_usec() - began
	var places := []
	for agent in crowd.agents():
		places.append(agent.global_position.snapped(Vector2(0.01, 0.01)))
	print("PULL_OFF_TICK_JSON " + JSON.stringify({"seed": which.x, "day": which.y, "walk": walk,
			"mean_us": snappedf(float(spent) / WINDOW, 0.1), "places": hash(str(places))}))
	crowd.use_player(null)
	crowd.use_focus(null)
	city.free()
