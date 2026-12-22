extends RefCounted
## Evidence probe for speckled-wombat, touching a car: the real game booted on a day with its own traffic, her steered by
## the keys a player presses, in two takes. **In front**: a car stops for her at a crosswalk, she walks up against its
## nose and stands there, and it sets off once she is back on the sidewalk. **Behind**: a car stands at the light of the
## main road, she walks up against its back, and it drives off from her at the green. `CLIP` lines give each take's
## drawn frames and say whether the day would have been lost, which it must not.
##
## Not a suite: it draws rather than asserts. `CLIP_AT` is which crosswalk, counted from her door (0 the nearest),
## `CLIP_SETTLE` how many seconds the traffic runs before she comes to the curb, `CLIP_BLOCK` which of the main road's
## junctions, from the north:
##
##     CLIP_AT=2 CLIP_SETTLE=16 CLIP_BLOCK=4 godot --path . --resolution 1280x720 --write-movie <folder>/f.png \
##             --fixed-fps 30 res://tests/tests.tscn -- probes/speckled_wombat_clip.gd

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
const CURBS := preload("res://tests/probes/plush_lark_curb_clip.gd")
const SEED := 4242
## Not day 1, whose first streets are kept free of cars.
const DAY := 2
const TICK := 1.0 / 30.0
const KEYS: Array[String] = ["move_left", "move_right", "move_up", "move_down"]

var _touch := VehicleTouch.new(CarStrategy._shadow_shape())
var _crowd: Crowd
var _her: Stroller
var _t: TestRunner

func run(t: TestRunner) -> void:
	_t = t
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(SEED))
	var booted: Boot.Booted = await seat.boot(t, "user://speckled_wombat_clip.json",
			["--seed", str(SEED), "--day", str(DAY), "--player-view", "--no-focus-pause", "--invincible"])
	await Boot.press_title(t, booted.main)
	await Boot.wait_out_her_door(t, booted.main)
	var city := Boot.city(booted.main)
	_crowd = RunCity.crowd(city)
	EventBus.hard_fail_triggered.connect(_say_what_was_lost)
	_her = Boot.player(booted.main)
	t.get_tree().physics_frame.connect(_note_the_cars)
	if OS.get_environment("CLIP_TAKE") != "behind":
		await _in_front(city.map())
	if OS.get_environment("CLIP_TAKE") != "front":
		await _behind(city.map())
	t.get_tree().physics_frame.disconnect(_note_the_cars)
	EventBus.hard_fail_triggered.disconnect(_say_what_was_lost)
	booted.free_all()
	seat.end()
	t.check(true, "ran")

## Which car ended the day, and every car near her as she was touched: each in its own frame, her body and her stroller
## as (ahead, to its right, radius) from its middle.
func _say_what_was_lost(why: String) -> void:
	print("CLIP the day is lost at frame %d: %s, she at %s" % [Engine.get_frames_drawn(), why, _her.global_position])
	var striker := _crowd.car_that_struck_her()
	for agent in _crowd.agents():
		if agent.lane().kind() != CrowdAgent.Kind.CAR or agent.position.distance_to(_her.global_position) > 150.0:
			continue
		var parts := ""
		for circle in _her.ground().circles():
			var local := (Vector2(circle.x, circle.y) - agent.position).rotated(-agent.heading().angle())
			parts += " (%.1f, %.1f, %.0f)" % [local.x, local.y, circle.z]
		print("CLIP   %s at %s heading %s speed %.1f turning %s%s%s" % [agent.get_instance_id(), agent.position, agent.heading(),
				agent.speed(), agent.is_turning(), parts, "  <- struck" if agent == striker else ""])

	for line: String in _way_here.get(striker.get_instance_id(), []):
		print("CLIP   the striker before: ", line)

## What each car near her did, a line a tick, by the car: read when one strikes her.
var _way_here: Dictionary[int, Array] = {}

func _note_the_cars() -> void:
	if _her == null or not is_instance_valid(_her):
		return
	for agent in _crowd.agents():
		if agent.lane().kind() != CrowdAgent.Kind.CAR or agent.position.distance_to(_her.global_position) > 500.0:
			continue
		var lines: Array = _way_here.get_or_add(agent.get_instance_id(), [])
		lines.append("%s speed %.1f gap %.1f horn %s her %s v %s" % [agent.position, agent.speed(), _apart(agent), agent.mood().is_startled(),
				_her.global_position, _her.velocity])
		if lines.size() > 75:
			lines.pop_front()

func _in_front(map: CityMap) -> void:
	var ends: PackedVector2Array = CURBS.new()._crosswalks(map)[int(OS.get_environment("CLIP_AT"))]
	var over := ends[0].direction_to(ends[1])
	var curb := ends[0] - over * 16.0
	_her.reset_at(curb - over * 16.0, over)
	await _pass(float(OS.get_environment("CLIP_SETTLE")))
	print("CLIP in front begins %d" % Engine.get_frames_drawn())
	await _walk_to(curb, 60)
	var car: CrowdAgent = null
	for tick in 400:
		await _t.get_tree().physics_frame
		car = _a_car_that_stands(func(one: CrowdAgent) -> bool:
			var to_her := _her.global_position - one.position
			return absf(to_her.dot(one.heading())) < 110.0 and to_her.dot(one.heading()) > 0.0 \
					and absf(to_her.dot(one.heading().orthogonal())) < 60.0)
		if car != null:
			break
	if car == null:
		print("CLIP no car stopped for her")
		return
	await _walk_to(car.position + car.heading() * 62.0, 90)
	await _walk_against(car, -car.heading(), 60)
	print("CLIP at its nose, %.1fpx apart, its speed %.1f" % [_apart(car), car.speed()])
	await _pass(2.0)
	print("CLIP still there, its speed %.1f" % car.speed())
	await _walk_to(curb - over * 20.0, 90)
	var left := car.position
	await _pass(3.0)
	print("CLIP in front ends %d, the car has driven %.0fpx" % [Engine.get_frames_drawn(), car.position.distance_to(left)])

func _behind(map: CityMap) -> void:
	var streets := map.lattice().streets(true)
	var others := map.lattice().streets(false)
	var road := map.main_road_corridor()
	var walk := streets.start_px(road) + streets.sidewalk_px() - 24.0
	_her.reset_at(Vector2(walk, others.start_px(int(OS.get_environment("CLIP_BLOCK"))) - 90.0), Vector2.DOWN)
	var car: CrowdAgent = null
	for tick in 1800:
		await _t.get_tree().physics_frame
		car = _a_car_that_stands(func(one: CrowdAgent) -> bool:
			return one.position.distance_to(_her.global_position) < 130.0 \
					and one.heading().is_equal_approx(Vector2.DOWN) and _has_nobody_behind(one))
		if car != null:
			break
	if car == null:
		print("CLIP no car stood at the light")
		return
	print("CLIP behind begins %d" % Engine.get_frames_drawn())
	await _walk_to(Vector2(walk, car.position.y - 66.0), 90)
	await _walk_to(Vector2(car.position.x, car.position.y - 66.0), 60)
	await _walk_against(car, Vector2.DOWN, 45)
	print("CLIP at its back, %.1fpx apart, its speed %.1f" % [_apart(car), car.speed()])
	for tick in 900:
		await _t.get_tree().physics_frame
		if car.speed() > 40.0:
			break
	print("CLIP it drives off, %.1fpx apart, its speed %.1f" % [_apart(car), car.speed()])
	await _pass(0.4)
	await _walk_to(Vector2(walk, _her.global_position.y), 60)
	await _pass(1.0)
	print("CLIP behind ends %d" % Engine.get_frames_drawn())

func _a_car_that_stands(fits: Callable) -> CrowdAgent:
	for agent in _crowd.agents():
		if agent.lane().kind() == CrowdAgent.Kind.CAR and agent.speed() < 1.0 and not agent.is_turning() and fits.call(agent):
			return agent
	return null

func _has_nobody_behind(car: CrowdAgent) -> bool:
	for agent in _crowd.agents():
		var back := (car.position - agent.position).dot(car.heading())
		if agent != car and agent.lane().kind() == CrowdAgent.Kind.CAR and back > 0.0 and back < 420.0 \
				and absf((car.position - agent.position).dot(car.heading().orthogonal())) < 20.0:
			return false
	return true

func _apart(car: CrowdAgent) -> float:
	return _touch.gap(car.position, car.heading(), _her.ground())

func _pass(seconds: float) -> void:
	for tick in roundi(seconds / TICK):
		await _t.get_tree().physics_frame

## Presses the keys that lead along `way`, and lets go of the others.
func _press(way: Vector2) -> void:
	var on: Array[bool] = [way.x < -3.0, way.x > 3.0, way.y < -3.0, way.y > 3.0]
	for i in KEYS.size():
		if on[i]:
			Input.action_press(KEYS[i])
		else:
			Input.action_release(KEYS[i])

func _walk_to(at: Vector2, ticks: int) -> void:
	for tick in ticks:
		if _her.global_position.distance_to(at) < 4.0:
			break
		_press(at - _her.global_position)
		await _t.get_tree().physics_frame
	_press(Vector2.ZERO)

func _walk_against(car: CrowdAgent, way: Vector2, ticks: int) -> void:
	for tick in ticks:
		_press(way * 10.0)
		await _t.get_tree().physics_frame
		if _apart(car) <= VehicleTouch.TOUCHES_WITHIN and tick > ticks / 2:
			break
	_press(Vector2.ZERO)
