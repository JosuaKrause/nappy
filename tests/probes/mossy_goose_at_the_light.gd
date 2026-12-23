extends RefCounted
## Evidence probe for mossy-goose, some of the crowd wait at the main road's red light: the real game booted on a day, her
## at a crossing of the main road with a light for people on foot. Not a suite: it draws or prints.
##
## `LIGHT_DOES=clip`: she stands by the wall north of the crossing from the middle of a red into the green after it. The
## `LIGHT_SKIPS` is how many reds go by first; with `LIGHT_CLIPS` it goes on to as many reds after. `LIGHT` lines give the drawn frames where the clip begins, the light turns green and the clip ends.
## `LIGHT_DOES=walk`: she walks along the main road's sidewalk past every corner of five junctions, by the wall, in the middle
## and by the curb, `LIGHT_WALKS` times each, down and up in turn (`LIGHT_LINE` names one of the three and ends there), and then up to the curb of a red light and along the other way; it prints whom she walked into and how long it
## took. She holds her line. `LIGHT_SEED`, `LIGHT_DAY` and `LIGHT_STREET` (which crossing street) choose the place.
##
##     LIGHT_DOES=walk LIGHT_SEED=4242 tools/test.sh probes/mossy_goose_at_the_light.gd

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
const TICK := 1.0 / 30.0
const FASTER := 6
## How far she may be off the line she walks before she steers back to it, in px.
const OFF_HER_LINE := 3.0

var _her: Stroller
var _bumps := 0

func run(t: TestRunner) -> void:
	var seed_value := _number("LIGHT_SEED", 4242)
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(seed_value))
	var booted: Boot.Booted = await seat.boot(t, "user://mossy_goose_at_the_light.json",
			["--seed", str(seed_value), "--day", str(_number("LIGHT_DAY", 2)), "--player-view", "--no-focus-pause", "--invincible"])
	await Boot.press_title(t, booted.main)
	await Boot.wait_out_her_door(t, booted.main)
	var city := Boot.city(booted.main)
	_her = Boot.player(booted.main)
	var counts := func(_at: Vector2) -> void: _bumps += 1
	EventBus.crowd_bumped.connect(counts)
	var map := city.map()
	var at := Vector2i(map.main_road_corridor(), _number("LIGHT_STREET", 5))
	if OS.get_environment("LIGHT_DOES") == "clip":
		for red in _number("LIGHT_CLIPS", 1):
			await _clip(t, city, map, at)
	else:
		# As many ticks as the machine makes, each as long as the game's.
		Engine.physics_ticks_per_second *= FASTER
		Engine.time_scale *= FASTER
		await _walk(t, city, map, at)
		Engine.physics_ticks_per_second /= FASTER
		Engine.time_scale /= FASTER
	EventBus.crowd_bumped.disconnect(counts)
	booted.free_all()
	seat.end()
	t.check(true, "ran")

func _box(map: CityMap, at: Vector2i) -> Rect2:
	return map.grid().rect_of(map.lattice().box_rect(at))

func _clip(t: TestRunner, city: City, map: CityMap, at: Vector2i) -> void:
	var box := _box(map, at)
	_her.reset_at(Vector2(box.position.x + 16.0, box.position.y - 50.0), Vector2.DOWN)
	var signals := city.traffic_signals()
	# A whole cycle first, so that the crowd has come to where she stands.
	await _pass(t, 12.0)
	for reds in _number("LIGHT_SKIPS", 1):
		while signals.walk_is_open(at):
			await t.get_tree().physics_frame
		while not signals.walk_is_open(at):
			await t.get_tree().physics_frame
	while signals.walk_is_open(at):
		await t.get_tree().physics_frame
	while signals.seconds_until_green(at, false) > float(_number("LIGHT_BEFORE", 9)):
		await t.get_tree().physics_frame
	print("LIGHT clip begins %d, box %s, camera %s" % [Engine.get_frames_drawn(), box,
			t.get_viewport().get_camera_2d().get_screen_center_position()])
	# Who is seen at the northern crosswalk: the ones who stand as it turns green, and the ones over on red before that.
	var road := Rect2(box.position.x + 80.0, box.position.y, box.size.x - 160.0, 80.0)
	var over := {}
	var stand := 0
	while not signals.walk_is_open(at):
		await t.get_tree().physics_frame
		if signals.walk_is_open(at):
			break
		stand = 0
		for agent in RunCity.crowd(city).agents():
			if agent.is_car() or agent.travelling_vertically():
				continue
			if road.grow(-20.0).has_point(agent.position):
				over[agent.get_instance_id()] = true
			elif road.grow_individual(80.0, 0.0, 80.0, 0.0).has_point(agent.position) and agent.velocity() == Vector2.ZERO:
				stand += 1
	print("LIGHT green %d: %d stand at the northern crosswalk, %d went over on red" % [Engine.get_frames_drawn(), stand, over.size()])
	await _pass(t, 4.0)
	print("LIGHT clip ends %d" % Engine.get_frames_drawn())

func _walk(t: TestRunner, city: City, map: CityMap, at: Vector2i) -> void:
	var sidewalk := map.lattice().streets(true).sidewalk_px()
	var from := _box(map, at - Vector2i(0, 2))
	var to := _box(map, at + Vector2i(0, 2))
	var lines := {"wall": 14.0, "middle": sidewalk * 0.5, "curb": sidewalk - 16.0}
	var only := OS.get_environment("LIGHT_LINE")
	for line: String in lines:
		if not only.is_empty() and line != only:
			continue
		var off: float = lines[line]
		var all: Array[int] = []
		var took := 0
		for walk in _number("LIGHT_WALKS", 1):
			var down := walk % 2 == 0
			_her.reset_at(Vector2(from.position.x + off, from.position.y - 40.0 if down else to.end.y + 40.0),
					Vector2.DOWN if down else Vector2.UP)
			await _pass(t, 6.0)
			# Whoever walked into her as she stood there pushed her off her line.
			_her.reset_at(Vector2(from.position.x + off, _her.global_position.y), Vector2.DOWN if down else Vector2.UP)
			_bumps = 0
			var ticks := 0
			var press := "move_down" if down else "move_up"
			Input.action_press(press)
			while ticks < 2400 and (_her.global_position.y < to.end.y + 40.0 if down else _her.global_position.y > from.position.y - 40.0):
				await t.get_tree().physics_frame
				ticks += 1
				_steer_to(from.position.x + off)
			Input.action_release(press)
			_steer_to(_her.global_position.x)
			all.append(_bumps)
			took += ticks
		print("LIGHT along the main road by the %s: walked into %d, each walk %s, %.1f s in all" % [line,
				all.reduce(func(sum: int, one: int) -> int: return sum + one, 0), all, took * TICK])
	if not only.is_empty():
		return
	var signals := city.traffic_signals()
	var box := _box(map, at)
	var curb := box.position.x + sidewalk
	for line: float in [sidewalk * 0.5, 14.0, sidewalk - 14.0]:
		for try in 3:
			_her.reset_at(Vector2(box.position.x - 170.0, box.position.y + line), Vector2.RIGHT)
			while not (signals.seconds_until_green(at, false) < 6.0 and signals.seconds_until_green(at, false) > 5.5):
				await t.get_tree().physics_frame
			_bumps = 0
			var ticks := 0
			Input.action_press("move_right")
			while _her.global_position.x < curb - 16.0 and ticks < 300:
				await t.get_tree().physics_frame
				ticks += 1
			Input.action_release("move_right")
			var there := _bumps
			await _pass(t, 2.0)
			print("LIGHT to the curb at red, %.0f px down its sidewalk: walked into %d on the way and %d standing, %.1f s" % [
					line, there, _bumps - there, ticks * TICK])

## She holds her line: everybody she walks into pushes her off it, and somebody pushed clear of a lane meets nobody in it.
func _steer_to(line: float) -> void:
	var off := line - _her.global_position.x
	for side: Array in [["move_left", off < -OFF_HER_LINE], ["move_right", off > OFF_HER_LINE]]:
		var action: String = side[0]
		if side[1]:
			Input.action_press(action)
		elif Input.is_action_pressed(action):
			Input.action_release(action)

func _pass(t: TestRunner, seconds: float) -> void:
	for tick in roundi(seconds / TICK):
		await t.get_tree().physics_frame

func _number(named: String, otherwise: int) -> int:
	return OS.get_environment(named).to_int() if OS.has_environment(named) else otherwise
