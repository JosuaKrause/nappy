extends RefCounted
## **Whether a change of the crowd's drawing moved anybody, and how often the walkers and the cars in
## view are redrawn**: the crowd of a few fixed cities and days, stepped for a fixed time, with
##
## - `walked`, a SHA-256 chained tick by tick over every agent's position, speed, heading, coat and the
##   sector and mirror it is drawn at. Two revisions whose digests agree stood and walked the same crowd
##   in the same coats and turned every body at the same tick;
## - `in_view`, the walkers whose picture the screen can show, averaged over the ticks, and `redraws`,
##   how many of them a tick redraws because the picture they show changed (the sector, the mirror or the
##   frame of the walk: the crowd's own redraw gate);
## - `cars_in_view` and `car_redraws`, the same two for the cars, whose picture also changes with their
##   wheels and their bob, and `longest_car_wait`, the most ticks a car in view at a lane's
##   speed kept one picture;
## - `tick_us`, the median time of the whole crowd tick on this machine, which moves with its load.
##
## Not a suite. Run in each revision's checkout and compare the `CROWD_REDRAWS_JSON` lines run for run:
## `tools/test.sh probes/teal_osprey_crowd_and_redraws.gd`. It reads only names both revisions have.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const RUN_SEED := 2
const STEP := 1.0 / 30.0
const SEEDS: Array[int] = [478156010, 4242, 77]
## A day of the densest crowd, the first with the region wall, and the last.
const DAYS: Array[int] = [1, 9, 14]
const WARMUP := 150
const WINDOW := 900

func run(t: TestRunner) -> void:
	var rig := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	rig.add_child(camera)
	t.add_child(rig)
	rig.set_physics_process(false)
	rig.set_process(false)
	for city_seed in SEEDS:
		var started := RunCity.started_run(RUN_SEED)
		var city: City = RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		var builder := RunCity.new_builder()
		var drawn := DrawnView.on(t)
		builder.use_the_drawn_view(drawn)
		builder.use_the_crowds_screen(ScreenCrowdView.new(t, drawn), CrowdTiming.new())
		RunCity.build(city, started, CityGenerator.generate(city_seed, Lattices.game()), builder)
		for day in DAYS:
			print("CROWD_REDRAWS_JSON " + JSON.stringify(_day(city, rig, city_seed, day)))
		RunCity.crowd(city)._player = null
		RunCity.crowd(city).use_focus(null)
		city.free()
	rig.free()
	t.check(true, "ran")

func _day(city: City, rig: Stroller, city_seed: int, day: int) -> Dictionary:
	var state := CityState.new()
	state.begin_day(city.map().plans_by_block(), day)
	var closures := RandomNumberGenerator.new()
	closures.seed = hash("crowd-redraws-closures:%d:%d" % [city_seed, day])
	city.start_day(state, day, closures)
	var crowd := RunCity.crowd(city)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("crowd-redraws:%d:%d" % [city_seed, day])
	var here := city.map().doorstep_world_position()
	crowd.start_day(day, rng, here)
	crowd.set_gates(city.streets().region_plan().gate_states())
	crowd._player = rig
	crowd.use_focus(StrollerFocus.new(rig))
	crowd.use_bus(EventBus)
	var chain := PackedByteArray()
	chain.resize(32)
	var last := {}
	var seen := 0
	var redrawn := 0
	var cars := 0
	var cars_redrawn := 0
	var kept := {}
	var longest := 0
	var times: Array[int] = []
	for tick in WARMUP + WINDOW:
		var going := _heading(tick)
		rig.global_position = here
		rig.velocity = going * Tuning.WALK_SPEED
		here += going * Tuning.WALK_SPEED * STEP
		var screen := Rect2(here - Vector2(320.0, 180.0), Vector2(640.0, 360.0))
		var began := Time.get_ticks_usec()
		crowd._physics_process(STEP)
		var took := Time.get_ticks_usec() - began
		if tick >= WARMUP:
			times.append(took)
		var state_now := PackedFloat32Array()
		for agent in crowd.agents():
			var picture: Vector3i = agent.get("_picture")
			var coat := agent.clothing_colour()
			var heading := agent.heading()
			state_now.append_array([agent.global_position.x, agent.global_position.y, agent.speed(),
					heading.x, heading.y, coat.r, coat.g, coat.b, picture.x, picture.y])
			var changed: bool = last.get(agent) != picture
			last[agent] = picture
			if tick < WARMUP or not screen.has_point(agent.global_position):
				kept.erase(agent)
			elif agent.lane().kind() == CrowdAgent.Kind.WALKER:
				seen += 1
				redrawn += 1 if changed else 0
			else:
				cars += 1
				cars_redrawn += 1 if changed else 0
				kept[agent] = 0 if changed or agent.speed() < Tuning.CAR_SPEED.x \
						else int(kept.get(agent, 0)) + 1
				longest = maxi(longest, int(kept[agent]))
		chain = _chained(chain, state_now)
	times.sort()
	return {"seed": city_seed, "day": day, "agents": crowd.agent_count(), "walked": chain.hex_encode(),
		"in_view": snappedf(float(seen) / WINDOW, 0.01),
		"redraws": snappedf(float(redrawn) / WINDOW, 0.01),
		"cars_in_view": snappedf(float(cars) / WINDOW, 0.01),
		"car_redraws": snappedf(float(cars_redrawn) / WINDOW, 0.01), "longest_car_wait": longest,
		"tick_us": times[times.size() / 2]}

## Down from the doorstep for three seconds, then ten seconds each way along the street.
func _heading(tick: int) -> Vector2:
	if tick < 90:
		return Vector2.DOWN
	return Vector2.RIGHT if (tick - 90) / 300 % 2 == 0 else Vector2.LEFT

func _chained(previous: PackedByteArray, state: PackedFloat32Array) -> PackedByteArray:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(previous)
	context.update(state.to_byte_array())
	return context.finish()
