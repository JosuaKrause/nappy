class_name BusyOwlPanCars
extends RefCounted
## The opening shot's cars on the pan, by game seed and by how long the title waits before its press, and the
## longest frame between the press and the shot's first frames (the seating of the pan's cars is made in one
## frame, under the morning fade's black): per seed and wait, the share of the pan's ticks (after its rest) with a
## car in the shot camera's view, the longest frame in milliseconds, what the shot promises never happens (the
## cars that appear or vanish in view, and the car-ticks in the picture it ends on, from when that comes into
## view to the hand-over and for the first seconds of play after it), what a tick of the game costs over the
## shot's last `LAST_TICKS`, while the view closes on her home (the mean and the worst, in milliseconds, to be
## read with the machine's load), and the pan tick by tick as the number of cars in view. The booted day-1 shot of `tests/test_main.gd` played on real physics frames.
##
## Not a suite: it prints rather than asserts, so it lives under `tests/probes/`, and runs only by name, one
## Godot at a time:
##
##     PAN_SEEDS=4242,1:52 PAN_WAITS=0:29 tools/test.sh probes/busy_owl_pan_cars.gd
##
## `PAN_SEEDS` is a comma list of seeds and ranges ("a:b", both ends in); the default is 4242. `PAN_WAITS` is
## the same kind of list of the physics ticks the city runs under the title before the press; the default is 0.
## The engine's `--fixed-fps 30` plays it as fast as the machine can, a tick a frame, so a wait is the same
## wait on every machine.

const MapCache := preload("res://tests/city_map_cache.gd")
const Boot := preload("res://tests/booted_main.gd")
const Seat := preload("res://tests/seat.gd")
## How long her first picture is watched after the hand-over, in seconds.
const FIRST_SECONDS := 4.0
## How many of the shot's ticks, the last before the hand-over, are timed.
const LAST_TICKS := 45
const _SCRATCH_SAVE := "user://busy_owl_pan_cars.json"

## The longest gap between two rendered frames, in milliseconds.
class LongestFrame extends RefCounted:
	var _last := Time.get_ticks_usec()
	var _longest := 0.0

	func tick() -> void:
		var now := Time.get_ticks_usec()
		_longest = maxf(_longest, float(now - _last) / 1000.0)
		_last = now

	func longest_ms() -> float:
		return _longest

## How long each physics tick of every node in the tree takes, in milliseconds: a node that ticks before all the
## others, and a child that ticks after them.
class TickTimes extends Node:
	var _begun := 0
	var _times: Array[float] = []

	class Last extends Node:
		signal ticked
		func _physics_process(_delta: float) -> void:
			ticked.emit()

	func _init() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		process_physics_priority = -1000000
		var last := Last.new()
		last.process_physics_priority = 1000000
		last.ticked.connect(func() -> void: _times.append(float(Time.get_ticks_usec() - _begun) / 1000.0))
		add_child(last)

	func _physics_process(_delta: float) -> void:
		_begun = Time.get_ticks_usec()

	## The last `count` ticks' times.
	func last_ones(count: int) -> Array[float]:
		return _times.slice(maxi(_times.size() - count, 0))

func run(t: TestRunner) -> void:
	var waits := _numbers(OS.get_environment("PAN_WAITS"), 0)
	print("PAN seed wait share longest_frame_ms popped in_home_picture in_her_first_picture last_ticks_mean_ms last_ticks_worst_ms cars_in_view_by_tick")
	for seed_value in _numbers(OS.get_environment("PAN_SEEDS"), 4242):
		for wait in waits:
			await _measure(t, seed_value, wait)

## The numbers of a comma list of numbers and ranges ("a:b", both ends in), or `otherwise` alone for none.
func _numbers(spec: String, otherwise: int) -> Array[int]:
	var found: Array[int] = []
	for part: String in (spec if spec != "" else str(otherwise)).split(","):
		var bounds := part.split(":")
		for value in range(int(bounds[0]), int(bounds[bounds.size() - 1]) + 1):
			found.append(value)
	return found

func _measure(t: TestRunner, seed_value: int, wait: int) -> void:
	var seat := Seat.new(t)
	var booted: Boot.Booted = await seat.boot(t, _SCRATCH_SAVE, ["--seed", str(seed_value)], null, false,
			MapCache.source())
	var main := booted.main
	var timing := LongestFrame.new()
	t.get_tree().process_frame.connect(timing.tick)
	var ticks := TickTimes.new()
	t.add_child(ticks)
	# Frames are timed from the press until the shot has run to its end.
	var shot: OpeningShot = null
	var frames := 0
	var with_a_car := 0
	var rest_frames := ceili((MorningFadeClock.IN_SECONDS + OpeningShot.REST_SECONDS) * float(Engine.physics_ticks_per_second))
	var crowd := main.find_children("*", "Crowd", true, false)[0] as Crowd
	var limit := 30 * 40
	var by_tick := ""
	var home := Rect2()
	var home_in_view := false
	var in_home := 0
	var popped := 0
	var before: Dictionary[int, Vector2] = {}
	for _tick in wait:
		await t.get_tree().physics_frame
	await Boot.press_title_button(t, main)
	while limit > 0:
		limit -= 1
		await t.get_tree().physics_frame
		if shot == null:
			var found := main.find_children("*", "OpeningShot", false, false)
			if not found.is_empty() and (found[0] as OpeningShot).is_running():
				shot = found[0] as OpeningShot
			continue
		if not is_instance_valid(shot) or not shot.is_running() or shot.camera() == null:
			break
		var view := Rect2(shot.camera().get_screen_center_position() - Tuning.VIEW_HALF_EXTENT,
				Tuning.VIEW_HALF_EXTENT * 2.0).grow(20.0)
		if not home.has_area():
			home = Rect2(Boot.player(main).camera().get_screen_center_position() - Tuning.VIEW_HALF_EXTENT,
					Tuning.VIEW_HALF_EXTENT * 2.0).grow(20.0)
		home_in_view = home_in_view or view.intersects(home)
		var now := _cars_of(crowd)
		var in_view := 0
		for id: int in now:
			if not view.has_point(now[id]):
				continue
			in_view += 1
			in_home += int(home_in_view and home.has_point(now[id]))
			popped += int(not before.is_empty() and (not before.has(id) or before[id].distance_to(now[id]) > 60.0))
		for id: int in before:
			popped += int(view.has_point(before[id]) and not now.has(id))
		before = now
		frames += 1
		if frames > rest_frames:
			by_tick += str(mini(in_view, 9))
			with_a_car += int(in_view > 0)
	var last_ticks := ticks.last_ones(LAST_TICKS)
	ticks.free()
	var in_her_picture := 0
	for _tick in ceili(FIRST_SECONDS * float(Engine.physics_ticks_per_second)):
		await t.get_tree().physics_frame
		var driving := _cars_of(crowd)
		for id: int in driving:
			in_her_picture += int(home.has_point(driving[id]))
	var share := float(with_a_car) / float(maxi(frames - rest_frames, 1))
	t.get_tree().process_frame.disconnect(timing.tick)
	print("PAN %d %d %.3f %.0f %d %d %d %.1f %.1f %s" % [seed_value, wait, share, timing.longest_ms(), popped,
			in_home, in_her_picture,
			last_ticks.reduce(func(sum: float, ms: float) -> float: return sum + ms, 0.0) / float(LAST_TICKS),
			last_ticks.max(), by_tick])
	booted.free_all()
	seat.end()

## Where every car of `crowd` stands, by the car's instance id.
func _cars_of(crowd: Crowd) -> Dictionary[int, Vector2]:
	var cars: Dictionary[int, Vector2] = {}
	for agent in crowd.agents():
		if agent.lane().kind() == CrowdAgent.Kind.CAR:
			cars[agent.get_instance_id()] = agent.position
	return cars
