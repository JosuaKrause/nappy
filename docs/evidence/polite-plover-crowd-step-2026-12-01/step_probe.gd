extends RefCounted
## The agents' step cost and the SHA-256 chain over every agent's position and speed after every tick,
## per seed and day, headless (`README.md` says how it is run). Not a suite: copy it to `tests/probes/`
## of a checkout and run it by path, `PROBE_DAYS=1,3 PROBE_SEEDS=4242 tools/test.sh probes/step_probe.gd`;
## one `STEP_PROBE` line per seed and day is printed.
const CITY_SCENE := preload("res://scenes/world/city.tscn")
const STEP := 1.0 / 30.0
const WARMUP := 90
const WINDOW := 600

func run(t: TestRunner) -> void:
	var seeds: Array[int] = []
	var seed_text := OS.get_environment("PROBE_SEEDS")
	for s in seed_text.split(","):
		seeds.append(int(s))
	var days: Array[int] = []
	var day_text := OS.get_environment("PROBE_DAYS")
	for d in day_text.split(","):
		days.append(int(d))
	var rig := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	rig.add_child(camera)
	t.add_child(rig)
	rig.set_physics_process(false)
	rig.set_process(false)
	for city_seed: int in seeds:
		var run := RunCity.started_run(2)
		var city: City = RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		var builder := RunCity.new_builder()
		var drawn := DrawnView.on(t)
		builder.use_the_drawn_view(drawn)
		builder.use_the_crowds_screen(ScreenCrowdView.new(t, drawn), CrowdTiming.new())
		RunCity.build(city, run, CityGenerator.generate(city_seed), builder)
		for day: int in days:
			var report := _run_once(city, rig, city_seed, day)
			print("STEP_PROBE " + JSON.stringify(report))
		RunCity.crowd(city)._player = null
		RunCity.crowd(city).use_focus(null)
		city.free()
	rig.free()

func _run_once(city: City, rig: Stroller, city_seed: int, day: int) -> Dictionary:
	var state := CityState.new()
	state.begin_day(city.map().plans_by_block(), day)
	var closures := RandomNumberGenerator.new()
	closures.seed = hash("crowd-tick-cost-closures:%d:%d" % [city_seed, day])
	city.start_day(state, day, closures)
	var crowd := RunCity.crowd(city)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("crowd-tick-cost:%d:%d" % [city_seed, day])
	var start := city.map().doorstep_world_position()
	crowd.start_day(day, rng, start)
	crowd.set_gates(city.streets().region_plan().gate_states())
	crowd._player = rig
	crowd.use_focus(StrollerFocus.new(rig))
	crowd.use_bus(EventBus)
	var chain := PackedByteArray()
	chain.resize(32)
	var here := start
	var steps: Array[int] = []
	var marks: Array[String] = []
	for tick in WARMUP + WINDOW:
		var going := Vector2.DOWN if tick < 90 else (Vector2.RIGHT if (tick - 90) / 60 % 2 == 0 else Vector2.LEFT)
		if tick >= 150:
			going = _at_the_nearest_walker(crowd, here)
		rig.global_position = here
		rig.velocity = going * Tuning.WALK_SPEED
		here += going * Tuning.WALK_SPEED * STEP
		crowd._advance_the_world(STEP)
		crowd._follow_the_focus()
		crowd._meet_the_player()
		var began := Time.get_ticks_usec()
		crowd._step_the_agents(STEP)
		var took := Time.get_ticks_usec() - began
		chain = _chain(chain, crowd)
		if tick >= WARMUP:
			steps.append(took)
		if (tick + 1) % 150 == 0:
			marks.append(chain.hex_encode().substr(0, 12))
	steps.sort()
	var total := 0
	for s: int in steps:
		total += s
	return {"seed": city_seed, "day": day, "agents": crowd.agent_count(),
		"mean_us": total / steps.size(), "median_us": steps[steps.size() / 2],
		"p90_us": steps[steps.size() * 9 / 10], "chain": chain.hex_encode(), "marks": marks}

func _at_the_nearest_walker(crowd: Crowd, here: Vector2) -> Vector2:
	var best := INF
	var target := here
	for agent in crowd.agents():
		if agent.lane().kind() != CrowdAgent.Kind.WALKER:
			continue
		var distance := agent.global_position.distance_squared_to(here)
		if distance < best:
			best = distance
			target = agent.global_position
	if best < 4.0:
		return Vector2.ZERO
	return (target - here).normalized()

func _chain(previous: PackedByteArray, crowd: Crowd) -> PackedByteArray:
	var state := PackedFloat32Array()
	for agent in crowd.agents():
		state.append(agent.global_position.x)
		state.append(agent.global_position.y)
		state.append(agent.speed())
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(previous)
	context.update(state.to_byte_array())
	return context.finish()
