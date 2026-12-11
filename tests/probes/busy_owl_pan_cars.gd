class_name BusyOwlPanCars
extends RefCounted
## The opening shot's cars on the pan, by game seed, and the longest frame between the title's press and the
## shot's first frames (the seating of the pan's cars is made in one frame, under the morning fade's black):
## per seed, the share of the pan's frames (after its rest) with a car in the shot camera's view, and the
## longest frame in milliseconds. The booted day-1 shot of `tests/test_main.gd` played on real physics frames.
##
## Not a suite: it prints rather than asserts, so it lives under `tests/probes/`, and runs only by name, one
## Godot at a time:
##
##     PAN_SEEDS=4242,1:52 tools/test.sh probes/busy_owl_pan_cars.gd
##
## `PAN_SEEDS` is a comma list of seeds and ranges ("a:b", both ends in); the default is 4242.

const MapCache := preload("res://tests/city_map_cache.gd")
const Boot := preload("res://tests/booted_main.gd")
const Seat := preload("res://tests/seat.gd")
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

func run(t: TestRunner) -> void:
	var spec := OS.get_environment("PAN_SEEDS")
	var seeds: Array[int] = []
	for part: String in (spec if spec != "" else "4242").split(","):
		var bounds := part.split(":")
		if bounds.size() == 2:
			for value in range(int(bounds[0]), int(bounds[1]) + 1):
				seeds.append(value)
		else:
			seeds.append(int(part))
	print("PAN seed share longest_frame_ms")
	for seed_value in seeds:
		await _measure(t, seed_value)

func _measure(t: TestRunner, seed_value: int) -> void:
	var seat := Seat.new(t)
	var booted: Boot.Booted = await seat.boot(t, _SCRATCH_SAVE, ["--seed", str(seed_value)], null, false,
			MapCache.source())
	var main := booted.main
	var timing := LongestFrame.new()
	t.get_tree().process_frame.connect(timing.tick)
	# Frames are timed from the press until the shot has run to its end.
	var shot: OpeningShot = null
	var frames := 0
	var with_a_car := 0
	var rest_frames := ceili(OpeningShot.REST_SECONDS * float(Engine.physics_ticks_per_second))
	var crowd := main.find_children("*", "Crowd", true, false)[0] as Crowd
	var limit := 30 * 14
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
		frames += 1
		if frames > rest_frames:
			for agent in crowd.agents():
				if agent.lane().kind() == CrowdAgent.Kind.CAR and view.has_point(agent.position):
					with_a_car += 1
					break
	var share := float(with_a_car) / float(maxi(frames - rest_frames, 1))
	t.get_tree().process_frame.disconnect(timing.tick)
	print("PAN %d %.3f %.0f" % [seed_value, share, timing.longest_ms()])
	booted.free_all()
	seat.end()
