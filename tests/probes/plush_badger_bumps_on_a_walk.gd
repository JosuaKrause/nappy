extends RefCounted
## **How often she bumps into the events' people** on a minute's walk along a sidewalk, and whether anybody
## stands on her as a day begins. Not a suite, it prints rather than asserts:
##
##     tools/test.sh probes/plush_badger_bumps_on_a_walk.gd > out.txt
##     grep -E '^(BUMPS|SUM) ' out.txt
##
## `SEEDS` generated cities on each of `DAYS`, each day begun as the game begins it, with the events' whole
## tick and no crowd, whose bumps are its own. She stands `STANDS` seconds on her doorstep, then walks
## `WALKS` seconds along the sidewalk's middle from it at her walking pace, turning back where the ground
## ends. `BUMPS seed day at_dawn on_the_walk rows`, and `SUM day at_dawn on_the_walk walks`.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const SEEDS := 20
const DAYS: Array[int] = [1, 4, 8, 13]
const STEP := 1.0 / 30.0
const STANDS := 5.0
const WALKS := 60.0

var _bumps := 0

func run(t: TestRunner) -> void:
	var bumped := func(_at: Vector2) -> void: _bumps += 1
	EventBus.crowd_bumped.connect(bumped)
	var sums := {}
	for seed_value in range(1, SEEDS + 1):
		var run := RunCity.started_run(2)
		var library := AtlasLibrary.new()
		var city: City = RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		var builder := RunCity.new_builder()
		var drawn := DrawnView.on(t)
		builder.use_the_drawn_view(drawn)
		builder.use_the_crowds_screen(ScreenCrowdView.new(t, drawn), CrowdTiming.new())
		RunCity.build(city, run, CityGenerator.generate(seed_value, Lattices.game()), builder, false, library)
		RunCity.events(city).use_bus(EventBus)
		for day in DAYS:
			var found := _a_day(t, city, run, seed_value, day)
			var sum: Array = sums.get(day, [0, 0])
			sums[day] = [sum[0] + found[0], sum[1] + found[1]]
		city.free()
	EventBus.crowd_bumped.disconnect(bumped)
	for day in DAYS:
		var sum: Array = sums[day]
		print("SUM %d %d %d %d" % [day, sum[0], sum[1], SEEDS])
	t.check(true, "printed")

func _a_day(t: TestRunner, city: City, run: RunState, seed_value: int, day: int) -> Array[int]:
	run.header().set_day(day)
	var state := run.attempt_spend().block_arcs()
	state.reset()
	state.begin_day(city.map().plans_by_block(), day)
	city.start_day(state, day, _rng(seed_value, day, "closures"))
	var events := RunCity.events(city)
	events.start_day(DaySpec.for_day(day), _rng(seed_value, day, "events"), [],
			city.map().doorstep_world_position())
	var her := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	her.add_child(camera)
	t.add_child(her)
	her.set_physics_process(false)
	her.add_to_group("player")
	her.global_position = city.map().doorstep_world_position()
	events.use_player(her)
	_bumps = 0
	for i in int(STANDS / STEP):
		_tick(events, her)
	var at_dawn := _bumps
	_bumps = 0
	var way := Vector2.RIGHT
	var rows := {}
	for i in int(WALKS / STEP):
		var before := _bumps
		var next := her.global_position + way * Tuning.WALK_SPEED * STEP
		if not city.map().is_walkable(city.map().world_to_tile(next + way * 16.0)):
			way = -way
			next = her.global_position
		her.velocity = way * Tuning.WALK_SPEED
		her.global_position = next
		_tick(events, her)
		if _bumps > before:
			var who := _nearest(events, her.global_position)
			rows[who] = int(rows.get(who, 0)) + _bumps - before
	print("BUMPS %d %d %d %d %s" % [seed_value, day, at_dawn, _bumps, rows])
	events.use_player(null)
	her.free()
	return [at_dawn, _bumps]

func _tick(events: EventManager, her: Stroller) -> void:
	events.visible_view().look(Rect2(her.global_position - Tuning.VIEW_HALF_EXTENT,
			Tuning.VIEW_HALF_EXTENT * 2.0), null)
	events.stream_around(her.global_position)
	events._tick_the_events(STEP)

func _nearest(events: EventManager, her: Vector2) -> String:
	var best: EventInstance = null
	for instance: EventInstance in events.instances():
		if instance.row().is_bumped_into() and (best == null
				or instance.global_position.distance_to(her) < best.global_position.distance_to(her)):
			best = instance
	return best.row_id() if best != null else "-"

func _rng(seed_value: int, day: int, stream: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%d:%s" % [seed_value, day, stream])
	return rng
