extends RefCounted
## Measurement probe for day 2's lessons (the entry merry-lark, "Day 2's lessons"): **can the authored day
## be won by walking it?** Per seed, a real city in a run of its own after she settled in the first park,
## handed day 2's route as `main` hands it and day 2 started through the real day order
## (`City.start_day()`, `EventManager.start_day()`, so the lessons, the crash at the bend and the
## director's bag are all as the game dawns them). She walks from the doorstep along the day's branch to
## the second park at `Tuning.WALK_SPEED`, `STEP` seconds at a time, with the real `Baby` on the stroller and the
## manager's tick (`step_what_is_ahead()`, `step_the_encounters()`) and the crowd running; then paces in
## the park until she is asleep or `SLEEP_CAP` seconds pass, and walks the same way home.
##
## No meter of the day's clock and no nerve: the probe says only whether the authored way gets her to the
## park, asleep there, and home, and the highest the excitement stood on the way. It is the rig's version
## of a win, the design's "the walk" measurement (section 9, 5). Not a suite: it prints `DAY_TWO_WALK` lines,
## and runs only by name:
##
##     tools/test.sh probes/mossy_plover_day_two_walk.gd

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const Rig := preload("res://tests/tutorial_walk_rig.gd")
const DAY := 2
const RUN_SEED := 2
const STEP := 0.1
## How many of the city suites' seeds (`TutorialWalkRig.seeds()`, in order) are walked.
const SEEDS := 24
## How far she paces in the park, px.
const PACE := 40.0
const SLEEP_CAP := 230.0

func run(t: TestRunner) -> void:
	var reached := 0
	var asleep_there := 0
	var home_asleep := 0
	var walked := 0
	for seed_value: int in Rig.seeds().slice(0, SEEDS):
		var line := _walk(t, seed_value)
		if line.is_empty():
			print("DAY_TWO_WALK seed %d | no route or no branch to the second park" % seed_value)
			continue
		walked += 1
		reached += int(line["reached"])
		asleep_there += int(line["asleep"])
		home_asleep += int(line["home_asleep"])
		print("DAY_TWO_WALK seed %d | reached %s | asleep in the park %s (%.0fs) | asleep at the door %s | peak excitement %.1f out, %.1f home"
				% [seed_value, line["reached"], line["asleep"], line["slept_after"], line["home_asleep"],
				line["peak_out"], line["peak_home"]])
	print("DAY_TWO_WALK seeds walked %d | reached the park %d | asleep there %d | asleep at the door %d"
			% [walked, reached, asleep_there, home_asleep])
	t.check(true, "a probe asserts nothing")

func _walk(t: TestRunner, seed_value: int) -> Dictionary:
	var run := RunCity.started_run(RUN_SEED)
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	var map := CityGenerator.generate(seed_value, Lattices.game())
	RunCity.build(city, run, map)
	var walks := TutorialWalks.on(city.map())
	var first := walks.route_for(DaySpec.TutorialWalk.FIRST)
	var route := walks.route_for(DaySpec.TutorialWalk.SECOND)
	if first == null or route == null:
		city.free()
		return {}
	GivenRun.settled(run, 1, first.park_block())
	city.use_tutorial_walks(walks)
	var state := CityState.new()
	state.begin_day(city.map().plans_by_block(), DAY)
	city.start_day(state, DAY, _rng(seed_value, "closures"))
	var consumed: Array[String] = []
	RunCity.events(city).start_day(DaySpec.for_day(DAY), _rng(seed_value, "events"), consumed)
	var path := Rig._to_the_park(city, route)
	if path.size() < 2:
		city.free()
		return {}
	var player := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	camera.enabled = false
	player.add_child(camera)
	t.add_child(player)
	player.set_physics_process(false)
	RunCity.events(city).use_player(player)
	var baby := Baby.new()
	baby.name = "Baby"
	baby.use_bus(EventBus)
	baby.set_world(city)
	player.add_child(baby)
	baby.set_physics_process(false)
	player.global_position = city.map().doorstep_world_position()
	var follow := Rig.FollowCamera.new(camera, Rig.AS_IN_PLAY, Rig._smoothing_speed())
	var peak := [0.0]
	var tick := func() -> void:
		RunCity.events(city).step_what_is_ahead(STEP)
		RunCity.events(city).step_the_encounters(STEP)
		RunCity.crowd(city).step(STEP)
		baby._physics_process(STEP)
		peak[0] = maxf(peak[0], baby.excitement_level())
	var result := {"reached": false, "asleep": false, "home_asleep": false, "slept_after": 0.0,
			"peak_out": 0.0, "peak_home": 0.0}
	Rig._along(player, path, tick, follow, Tuning.WALK_SPEED)
	result["peak_out"] = peak[0]
	result["reached"] = route.has_in_its_park(city.map().world_to_tile(player.global_position))
	# She settles by walking (`Baby._update_sleepiness()` fills the meter only while the stroller moves
	# and drains it standing still), so she paces a few tiles in the park, along the way she came in.
	var in_the_park := player.global_position
	var along := (path.back() as Vector2) - (path[path.size() - 2] as Vector2)
	var pace_to := in_the_park + along.normalized() * PACE
	var waited := 0.0
	var outward := true
	while waited < SLEEP_CAP and baby.condition() != GameEnums.BabyState.ASLEEP:
		var goal := pace_to if outward else in_the_park
		var toward := goal - player.global_position
		if toward.length() < 1.0:
			outward = not outward
			continue
		player.velocity = toward.normalized() * Tuning.WALK_SPEED
		tick.call()
		follow.carry(player, toward.normalized(), minf(toward.length(), Tuning.WALK_SPEED * STEP), STEP)
		waited += STEP
	result["asleep"] = baby.condition() == GameEnums.BabyState.ASLEEP
	result["slept_after"] = waited
	peak[0] = 0.0
	var back := path.duplicate()
	back.reverse()
	back.append(city.map().doorstep_world_position())
	Rig._along(player, back, tick, follow, Tuning.WALK_SPEED)
	result["peak_home"] = peak[0]
	result["home_asleep"] = baby.condition() == GameEnums.BabyState.ASLEEP
	player.free()
	city.free()
	return result

static func _rng(seed_value: int, stream: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("mossy-plover-day-two-walk:%d:%s" % [seed_value, stream])
	return rng
