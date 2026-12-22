extends RefCounted
const BuildingEvents := preload("res://tests/building_events.gd")
const StrollerSteer := preload("res://tests/probes/stroller_velocity_step.gd")
const TICK := 1.0 / 30.0

func run(t: TestRunner) -> void:
	# mode, delay: "down" at once and never back; "back" down at once, turn back R s after arriving;
	# "wait" stand on the door until he is past, then D s more, then down.
	for pace: String in ["walk", "run"]:
		_once(t, "down", 0.0, pace)
	for pace: String in ["walk", "run", "walk-run"]:
		for i in 14:
			_once(t, "back", i * 0.25, pace)
	for pace: String in ["walk", "run"]:
		for i in 12:
			_once(t, "wait", i * 1.0, pace)

func _once(t: TestRunner, mode: String, delay: float, pace: String) -> void:
	var f := InteriorMap.build()
	var scene := InteriorScene.new()
	t.add_child(scene)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var events := BuildingEvents.events_in(t, scene, rng, RunState.new())
	var origin: Vector2i = f.waypoint("stairwell_right") - InteriorMap.STAIRWELL_TOP_LANDING_LOCAL
	var door: Vector2i = f.door("stairwell_right:landing_first").tile
	var bottom: Vector2i = f.door("stairwell_right:landing_lobby").tile
	var packed: PackedScene = load("res://scenes/player/stroller.tscn")
	var player: Stroller = packed.instantiate()
	player.use_carrying_rig()
	player.set_map(scene.map())
	scene.add_entity(player)
	events.use_player(player)
	player.set_physics_process(false)
	player.global_position = scene.map().tile_to_world(door)
	var man: EventInstance = null
	var came := -1.0
	var passed_at := -1.0
	var outcome := "neither"
	var closest := INF
	var at := 0.0
	var men := 0
	var went := -1.0
	var left_door := false
	while at < 40.0:
		var her := player.global_position
		var tile := scene.map().world_to_tile(her)
		var slope := scene.map().slope_dir_at(her)
		var local := tile - origin
		if tile != door: left_door = true
		var going := true
		var back := false
		if mode == "wait":
			going = passed_at >= 0.0 and at >= passed_at + delay
			if going and went < 0.0: went = at
		if mode == "back" and at >= delay: back = true
		var running := pace == "run" or (pace == "walk-run" and back)
		if not going:
			_hold([], false)
		elif not back:
			if slope != 0: _hold(["move_left"], running)
			elif local.x >= 7: _hold(["move_down"] if local.y < 10 else ["move_left"], running)
			else: _hold(["move_up"], running)
		else:
			if slope != 0: _hold(["move_right"], running)
			elif local.x >= 7: _hold(["move_up"], running)
			else: _hold(["move_right"], running)
		StrollerSteer.velocity_step(player, TICK)
		_move(player, player.velocity * TICK)
		events._physics_process(TICK)
		at += TICK
		her = player.global_position
		var live := BuildingEvents.live(events, "masked_pursuer")
		if live != null and live != man:
			men += 1
			if came < 0.0: came = at
			man = live
		if live == null: man = null
		if man != null and is_instance_valid(man):
			closest = minf(closest, man.global_position.distance_to(her))
			if passed_at < 0.0 and man.global_position.y < scene.map().tile_to_world(door).y - 32.0:
				passed_at = at
			if man.is_lethal_at(her):
				outcome = "CAUGHT"
				break
		tile = scene.map().world_to_tile(her)
		if tile == bottom:
			outcome = "down"
			break
		if mode == "back" and at > delay and tile == door and (left_door or at > 8.0):
			outcome = "back at the door"
			break
	_hold([], false)
	print("TWO %s %s %.2f: %s at %.2fs, he came %.2f passed %.2f, went %.2f, men %d, closest %.1f" % [mode, pace, delay, outcome, at, came, passed_at, went, men, closest])
	player.free()
	events.free()
	scene.free()

func _hold(actions: Array, running: bool) -> void:
	for a: String in ["move_left", "move_right", "move_up", "move_down", "run"]:
		Input.action_release(a)
	for a: String in actions:
		Input.action_press(a)
	if running:
		Input.action_press("run")

func _move(player: CharacterBody2D, motion: Vector2) -> void:
	var collision := player.move_and_collide(motion)
	var slides := 0
	while collision != null and slides < player.max_slides:
		motion = collision.get_remainder().slide(collision.get_normal())
		if motion.is_zero_approx():
			return
		collision = player.move_and_collide(motion)
		slides += 1
