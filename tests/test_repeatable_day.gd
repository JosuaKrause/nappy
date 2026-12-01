extends RefCounted
## **Two runs of one day, walked on real frames, stand every event where the other does.** A day is
## a function of its seed and what she does; the frames the engine happens to draw it in are
## not an input of it. This suite walks day 8 of run seed 777 twice, in one process, through the
## rig that walks the route (`RouteRig`), one physics tick a frame at `FAST` times real time, and
## compares her place and where the events stand tick by tick.
##
## **It combines modules on purpose, and says why**: the thing that made two runs part was the
## camera's own place (`Stroller`) read by the director that sends a thing in just out of her sight
## (`EventManager`) while the rig walked her (`RouteRig`), and no one of the three can show that
## the three agree. A real city (`MapCache`'s, built from the seed) is the day's ground, as in
## `tests/test_route_rig.gd`, whose fixture shape this follows.
##
## **What is compared**: her position and the sum of the positions of every live event instance
## at each tick, over the ticks up to and past the first thing sent in while she walks. The
## guard is that something was: a walk that met nothing new would compare two runs of a still
## street and hold nothing.

const MapCache := preload("res://tests/city_map_cache.gd")
const CITY_SCENE := preload("res://scenes/world/city.tscn")
const STROLLER_SCENE := preload("res://scenes/player/stroller.tscn")
const SEED := 4242
const RUN_SEED := 777
const DAY := 8
## Ticks walked: past the first thing the director sends in on this day.
const TICKS := 200
## How much faster than real time the frames run.
const FAST := 4.0

## What one walk of the day saw: the samples of each tick and how many ticks added an event to the
## street.
class Walk:
	extends RefCounted
	var ticks: Array[String] = []
	var sent_in := 0

func run(t: TestRunner) -> void:
	var first := await _walk_the_day(t)
	var second := await _walk_the_day(t)
	t.check(first.ticks.size() == TICKS and second.ticks.size() == TICKS,
			"both walks ran %d ticks (%d, %d)" % [TICKS, first.ticks.size(), second.ticks.size()])
	t.check(first.sent_in > 0,
			"something was sent in while she walked, so the walks compare more than a still street")
	var part := _first_tick_apart(first.ticks, second.ticks)
	t.check(part < 0, "two runs of day %d stand her and every event in the same place on every tick%s"
			% [DAY, "" if part < 0 else " (they part at tick %d: %s against %s)"
			% [part, first.ticks[part], second.ticks[part]]])

## The first tick at which the two walks' samples differ, or -1.
func _first_tick_apart(one: Array[String], other: Array[String]) -> int:
	for at in mini(one.size(), other.size()):
		if one[at] != other[at]:
			return at
	return -1

## One walk of the day.
func _walk_the_day(t: TestRunner) -> Walk:
	# The engine's pace is set before anything is built, and the frame already under way is let go
	# by: that frame was begun under the old pace and catches up with as many ticks as the wall
	# clock says it is late, and the two walks would not start on the same tick.
	var clock := Engine.time_scale
	var steps := Engine.max_physics_steps_per_frame
	Engine.time_scale = FAST
	Engine.max_physics_steps_per_frame = 1
	await t.get_tree().process_frame
	var run_state := RunState.new()
	run_state.start_run(RUN_SEED)
	var city: City = CITY_SCENE.instantiate()
	t.add_child(city)
	RunCity.build(city, run_state, MapCache.of(SEED))
	RunCity.events(city).stream_within(INF)
	var state := CityState.new()
	state.begin_day(city.map().plans_by_block(), DAY)
	city.start_day(state, DAY, _rng("closures"))
	var consumed: Array[String] = []
	RunCity.events(city).start_day(DaySpec.for_day(DAY), _rng("events"), consumed)
	var stroller: Stroller = STROLLER_SCENE.instantiate()
	(stroller.get_node("Baby") as Baby).use_bus(EventBus)
	t.add_child(stroller)
	stroller.use_a_steady_camera(true)
	stroller.global_position = city.map().doorstep_world_position()
	RunCity.events(city).use_player(stroller)
	RunCity.show_her_to_the_walls_and_the_blackout(city, stroller)
	var resistance := ResistanceDirector.new()
	t.add_child(resistance)
	resistance.set_process(false)
	resistance.setup(Shipped.rows(), city.map(), run_state, RunCity.events(city),
			city.streets(), city.fronts(), city, null, RunCity.spawn_siting(city))
	resistance.use_player(stroller)
	resistance.start_day(DAY, _rng("resistance"), Tuning.day_length(DAY))
	var day := DayController.new()
	t.add_child(day)
	day.setup(run_state)
	day.use_the_walk(city.map(), stroller)
	day.set_process(false)
	day.start(600.0)
	var lines: Array[String] = []
	var trace := RecordingTrace.new(lines)
	RunCity.events(city).world.surroundings().tracing_to(trace)
	var rig := RouteRigNoQuit.new()
	t.add_child(rig)
	var targets: Array[String] = ["mark", "task", "calm", "home"]
	rig.use_trace(trace)
	rig.setup(city.map(), RunCity.events(city), func(_name: String) -> Vector2: return Vector2.INF,
			stroller, stroller.get_node("Baby"), resistance, day, targets, run_state)
	rig.start_day(day.spec())

	var walk := Walk.new()
	var known := RunCity.events(city).instances().size()
	while walk.ticks.size() < TICKS:
		await t.get_tree().physics_frame
		await t.get_tree().process_frame
		var total := Vector2.ZERO
		var instances := RunCity.events(city).instances()
		for instance: EventInstance in instances:
			total += instance.global_position
		if instances.size() > known:
			walk.sent_in += 1
		known = instances.size()
		walk.ticks.append("%s %s %d" % [stroller.global_position, total, instances.size()])
	Engine.max_physics_steps_per_frame = steps
	Engine.time_scale = clock

	TouchControls.set_axis(&"move_left", &"move_right", 0.0)
	TouchControls.set_axis(&"move_up", &"move_down", 0.0)
	rig.free()
	day.free()
	stroller.free()
	resistance.free()
	city.free()
	return walk

func _rng(stream: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%d:%s" % [SEED, DAY, stream])
	return rng
