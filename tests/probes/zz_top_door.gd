extends RefCounted
## From the top door of the right shaft (no rubble, fire on the left top flight) to the first floor's door.
const BuildingEvents := preload("res://tests/building_events.gd")
const StrollerSteer := preload("res://tests/probes/stroller_velocity_step.gd")
const Base := preload("res://tests/probes/escape_stairwell_guard_trigger.gd")
const TICK := 1.0 / 30.0
const LINES := {"right-row2": [2, ["move_right"]], "right-row3": [3, ["move_right"]], "downright-row2": [2, ["move_right", "move_down"]]}

func run(t: TestRunner) -> void:
	for within: float in [426.0, 440.0, 410.0]:
		for line: String in LINES:
			for pace: String in ["walk", "run", "walk-run"]:
				_once(t, within, line, pace)

func _once(t: TestRunner, within: float, line: String, pace: String) -> void:
	var f := InteriorMap.build()
	var scene := InteriorScene.new()
	t.add_child(scene)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var events := BuildingEvents.events_in(t, scene, rng, RunState.new())
	events.use_planner(Base._Planner.new(events.world, within))
	BuildingEvents.restart(events, scene)
	var origin: Vector2i = f.waypoint("stairwell_right") - InteriorMap.STAIRWELL_TOP_LANDING_LOCAL
	var door: Vector2i = f.door("stairwell_right:landing_first").tile
	var packed: PackedScene = load("res://scenes/player/stroller.tscn")
	var player: Stroller = packed.instantiate()
	player.use_carrying_rig()
	player.set_map(scene.map())
	scene.add_entity(player)
	events.use_player(player)
	player.set_physics_process(false)
	player.global_position = scene.map().tile_to_world(f.door("stairwell_right:landing_second").tile)
	var turned := false
	var came := -1.0
	var gap := 0.0
	var closest := INF
	var outcome := "neither"
	var at := 0.0
	while at < 15.0:
		var tile := scene.map().world_to_tile(player.global_position) - origin
		if not turned and tile.y >= int(LINES[line][0]) and player.global_position.y >= scene.map().tile_to_world(tile + origin).y:
			turned = true
		var running := pace == "run" or (pace == "walk-run" and came >= 0.0)
		if turned and tile.x >= 8:
			_hold(["move_up"], running)
		else:
			_hold(LINES[line][1] if turned else ["move_down"], running)
		StrollerSteer.velocity_step(player, TICK)
		_move(player, player.velocity * TICK)
		events._physics_process(TICK)
		at += TICK
		var man := BuildingEvents.live(events, "masked_pursuer")
		if man != null:
			var d := man.global_position.distance_to(player.global_position)
			if came < 0.0:
				came = at
				gap = d
			closest = minf(closest, d)
			if man.is_lethal_at(player.global_position):
				outcome = "CAUGHT"
				break
		if scene.map().world_to_tile(player.global_position) == door:
			outcome = "through"
			break
	_hold([], false)
	print("TOP within %.0f %s %s: %s at %.2fs, he came %.2f from %.0fpx, closest %.1f" % [within, line, pace, outcome, at, came, gap, closest])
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
