extends RefCounted
## **Two runs of one day, walked on real frames, stand every event where the other does.** A day is
## a function of its seed and what she does; the frames the engine happens to draw it in are
## not an input of it. This suite walks day 8 of run seed 4 twice, in one process, through the
## rig that walks the route (`RouteRig`), one physics tick a frame at `FAST` times real time, and
## compares her place and where the events stand tick by tick.
##
## **It combines modules on purpose, and says why**: the thing that made two runs part was the
## camera's own place (`Stroller`) read by the director that sends a thing in just out of her sight
## (`EventManager`) while the rig walked her (`RouteRig`), and no one of the three can show that
## the three agree. **Her camera is the one a screen draws**, eased and physics-interpolated, so a
## drawn frame overwrites its place with one between two ticks by the frame's wall-clock timing; the
## second walk's frames are put out of step with the first's on purpose (a delay on every third frame)
## and the suite holds that the drawn cameras part while the events do not, since the decisions read
## the place her camera held on the tick (`StrollerViewFocus`).
##
## **The city is a generated one on purpose** (`MapCache`'s, built from `SEED`, as in
## `tests/test_route_rig.gd`, whose fixture shape this follows): the walk is a realistic one, the
## rig walking her from the door to the day's mark, task and calm ground and home through a whole
## booted day (the closures, the events, the resistance and the crowd's lanes), and a drawn map
## (`DrawnStreetMap`) lays no calm ground, no block plans and no day the generator plans, so the day
## has nowhere to send her. The comparison and the guard that something was sent in do not depend on
## which city it is, so a seed that stopped sending something in is the day's to investigate, not
## a seed to swap.
##
## **What is compared**: her position and the sum of the positions of every live event instance
## at each tick, over the ticks up to and past the first thing sent in while she walks. The
## guard is that something was: a walk that met nothing new would compare two runs of a still
## street and hold nothing.

const MapCache := preload("res://tests/city_map_cache.gd")
const CITY_SCENE := preload("res://scenes/world/city.tscn")
const STROLLER_SCENE := preload("res://scenes/player/stroller.tscn")
const SEED := 4243
const RUN_SEED := 4
const DAY := 8
## Ticks walked: past the first thing the director sends in on this day.
const TICKS := 200
## How much faster than real time the frames run.
const FAST := 4.0

## How long the second walk's every third frame is held, in milliseconds.
const DELAY_MSEC := 15

## What one walk of the day saw: the samples of each tick and how many ticks added an event to the
## street, the drawn camera's place at the end of each tick, and how many ticks the events' view was
## centred on the place her camera held on the tick before it (`behind`) and on the one held on
## the tick itself (`ahead`).
class Walk:
	extends RefCounted
	var ticks: Array[String] = []
	var drawn: Array[Vector2] = []
	var sent_in := 0
	var behind := 0
	var ahead := 0

func run(t: TestRunner) -> void:
	var first := await _walk_the_day(t, false)
	var second := await _walk_the_day(t, true)
	t.check(first.ticks.size() == TICKS and second.ticks.size() == TICKS,
			"both walks ran %d ticks (%d, %d)" % [TICKS, first.ticks.size(), second.ticks.size()])
	t.check(first.sent_in > 0,
			"something was sent in while she walked, so the walks compare more than a still street")
	t.check(t.get_tree().physics_interpolation, "the camera is physics-interpolated, as the game ships it")
	var drawn_apart := 0
	for at in range(SETTLE, mini(first.drawn.size(), second.drawn.size())):
		if first.drawn[at] != second.drawn[at]:
			drawn_apart += 1
	t.check(drawn_apart > 0,
			"the two walks' drawn cameras part (%d of %d ticks), so the walks were out of step" % [
			drawn_apart, TICKS - SETTLE])
	for walk: Walk in [first, second]:
		t.check(walk.behind >= TICKS - SETTLE - 2 and walk.ahead == 0,
				"the events look from the place her camera held on the tick before theirs, in the order the tick takes "
				+ "(%d ticks behind, %d on the tick itself)" % [walk.behind, walk.ahead])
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

## Ticks left out of the camera's comparison: it starts at the world's origin and travels to her.
const SETTLE := 40

## One walk of the day; `out_of_step` holds every third frame for `DELAY_MSEC`.
func _walk_the_day(t: TestRunner, out_of_step: bool) -> Walk:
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
	(stroller.get_node("Camera2D") as Camera2D).make_current()
	stroller.global_position = city.map().doorstep_world_position()
	RunCity.events(city).use_player(stroller)
	RunCity.events(city).use_view_focus(StrollerViewFocus.new(stroller))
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
		if out_of_step and walk.ticks.size() % 3 == 0:
			OS.delay_msec(DELAY_MSEC)
		await t.get_tree().physics_frame
		# The drawn camera as the frame just drawn left it, read before the tick steps it.
		walk.drawn.append((stroller.get_node("Camera2D") as Camera2D).get_screen_center_position())
		var held_before := stroller.view_place_of_the_tick()
		await t.get_tree().process_frame
		var seen := RunCity.events(city).visible_view().camera_view().get_center()
		var held_after := stroller.view_place_of_the_tick()
		if walk.ticks.size() >= SETTLE:
			if seen.is_equal_approx(held_before):
				walk.behind += 1
			elif seen.is_equal_approx(held_after):
				walk.ahead += 1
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
