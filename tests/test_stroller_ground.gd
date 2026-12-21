extends RefCounted
## **How she covers the ground** (`Stroller`, asking her map's `GroundRule.travel()`): she is steered on the screen, and
## speeds up, goes, slows and steps by the ground she covers, so a walk up the screen is the walk across it seen
## shorter, and with the share of speeds at 1 her walk is plain px.
##
## Every walk is a real `Stroller` on open ground under a rule (`tests/ground_rules.gd`), steered through the real input
## actions on real physics ticks.

const KEYS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]

var _library := AtlasLibrary.new()

func run(t: TestRunner) -> void:
	await PhysicsTicks.settle(t)
	await _test_with_both_shares_at_one_she_walks_in_plain_px(t)
	await _test_a_walk_down_the_screen_is_the_walk_across_it_seen_shorter(t)
	await _test_led_down_the_screen_she_covers_as_much_as_across_it(t)
	await _test_two_keys_head_her_evenly_on_the_ground_and_a_finger_where_it_points(t)

func _rig(t: TestRunner, rule: GroundRule) -> Stroller:
	var rig := Stroller.new()
	rig.use_atlas(_library)
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	rig.add_child(camera)
	rig.set_map(GroundRules.open_ground(rule))
	t.add_child(rig)
	return rig

func _hold(keys: Array) -> void:
	for key: StringName in KEYS + [&"run"] as Array[StringName]:
		if key in keys:
			Input.action_press(key)
		else:
			Input.action_release(key)

## **The same walk on both**: hers under a rule of 1 and 1, and the walk in plain px, her velocity moved toward the
## pressed way at `Tuning.ACCELERATION` and to a stand at `Tuning.FRICTION` with no ground asked. The same place, the same velocity and
## the same speed, to the bit, on every tick of a walk with turns, diagonals, a run and stands in it.
func _test_with_both_shares_at_one_she_walks_in_plain_px(t: TestRunner) -> void:
	var rig := _rig(t, GroundRules.plain())
	var legs: Array[Array] = [[&"move_up"], [&"move_up", &"move_right"], [&"move_right", &"run"],
			[&"move_down", &"move_left", &"run"], [], [&"move_down"], [&"move_down", &"move_right"], []]
	var tick := 1.0 / Engine.physics_ticks_per_second
	var plain := {"velocity": Vector2.ZERO, "at": rig.global_position, "same": 0, "ticks": 0}
	for leg: Array in legs:
		_hold(leg)
		var pressed := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
		var speed := Tuning.RUN_SPEED if &"run" in leg else Tuning.WALK_SPEED
		var after_a_tick := func(_ran: int) -> void:
			var velocity: Vector2 = plain.velocity
			velocity = velocity.move_toward(pressed * speed, Tuning.ACCELERATION * tick) if pressed != Vector2.ZERO \
					else velocity.move_toward(Vector2.ZERO, Tuning.FRICTION * tick)
			plain.velocity = velocity
			plain.at += velocity * tick
			plain.ticks += 1
			if rig.velocity == velocity and rig.current_speed() == velocity.length() \
					and rig.global_position.distance_to(plain.at) < 0.001:
				plain.same += 1
		await PhysicsTicks.pass_ticks(t, 25, after_a_tick)
	_hold([])
	t.check(plain.ticks == 25 * legs.size() and plain.same == plain.ticks,
			"at 1 and 1 every tick of her walk is the walk in plain px (%d of %d)" % [plain.same, plain.ticks])
	rig.free()

func _test_a_walk_down_the_screen_is_the_walk_across_it_seen_shorter(t: TestRunner) -> void:
	for rule in GroundRules.of_every_kind():
		for running: bool in [false, true]:
			var walks: Array[Array] = []
			for key: StringName in [&"move_right", &"move_down"]:
				var rig := _rig(t, rule)
				_hold([key, &"run"] if running else [key])
				var walk := []
				var after_a_tick := func(ran: int) -> void:
					if ran == 40:
						_hold([])
					walk.append({"at": rig.global_position, "speed": rig.current_speed(), "idle": rig.is_idle(),
							"excess": rig.run_excess_ratio(), "picture": rig.gait_frame(1.0)})
				await PhysicsTicks.pass_ticks(t, 55, after_a_tick)
				walks.append(walk)
				rig.free()
			var alike := 0
			for tick in walks[0].size():
				var across: Dictionary = walks[0][tick]
				var down: Dictionary = walks[1][tick]
				if absf(rule.travel().length(down.at) - (across.at as Vector2).x) < 0.01 \
						and absf(down.speed - across.speed) < 0.01 and down.idle == across.idle \
						and absf(down.excess - across.excess) < 0.001 and down.picture == across.picture:
					alike += 1
			t.check(alike == walks[0].size(), "under %s a %s down the screen covers, costs and shows what one across it does (%d of %d ticks)"
					% [rule.words(), "run" if running else "walk", alike, walks[0].size()])
	var share := GroundRule.new(0.643, 1.0)
	var rig := _rig(t, share)
	_hold([&"move_down"])
	await PhysicsTicks.pass_ticks(t, 30)
	_hold([])
	t.check(absf(rig.velocity.y - Tuning.WALK_SPEED * 0.643) < 0.01, "and is seen at the share of her speed (%.2f px a second)" % rig.velocity.y)
	rig.free()

## **What is pressed is a heading on the ground.** Two arrow keys held together walk her as far down as across on the
## ground, so at a share of 0.643 she heads 32.7 degrees down the screen at 77 px a second of it. A finger that points 45
## degrees down, which presses `Stroller.press_for()`, walks her 45 degrees down. Either way she covers her walk.
func _test_two_keys_head_her_evenly_on_the_ground_and_a_finger_where_it_points(t: TestRunner) -> void:
	for rule in GroundRules.of_every_kind():
		var share := rule.travel().pace(Vector2.DOWN)
		var rig := _rig(t, rule)
		_hold([&"move_right", &"move_down"])
		await PhysicsTicks.pass_ticks(t, 25)
		var keyed := rig.velocity
		_hold([])
		t.check(absf(keyed.x - Tuning.WALK_SPEED * sqrt(0.5)) < 0.01 and absf(keyed.y - keyed.x * share) < 0.01
				and absf(rig.current_speed() - Tuning.WALK_SPEED) < 0.01,
				"under %s two keys walk her as far down as across on the ground (%s px a second as seen)" % [rule.words(), keyed])
		t.check(rig.input_she_moves_by() == Vector2.ZERO, "and nothing held is no heading")
		var press := rig.press_for(Vector2(1.0, 1.0).normalized())
		TouchControls.set_axis(&"move_left", &"move_right", press.x)
		TouchControls.set_axis(&"move_up", &"move_down", press.y)
		await PhysicsTicks.pass_ticks(t, 25)
		t.check(absf(rig.velocity.x - rig.velocity.y) < 0.01 and absf(rig.current_speed() - Tuning.WALK_SPEED) < 0.01
				and absf(rig.input_she_moves_by().angle_to(Vector2(1.0, 1.0))) < 0.0001,
				"and a finger 45 degrees down walks her there (%s)" % rig.velocity)
		_hold([])
		rig.free()

func _test_led_down_the_screen_she_covers_as_much_as_across_it(t: TestRunner) -> void:
	for rule in GroundRules.of_every_kind():
		for heading: Vector2 in [Vector2.RIGHT, Vector2.DOWN, Vector2(1.0, 1.0)]:
			var rig := _rig(t, rule)
			rig.lead(heading, Tuning.WALK_SPEED)
			await PhysicsTicks.pass_ticks(t, 20)
			t.check(absf(rig.current_speed() - Tuning.WALK_SPEED) < 0.01 and absf(rig.velocity.angle_to(heading)) < 0.0001,
					"under %s, led %s she goes that way on the screen at her walk (%.2f px of ground a second)"
							% [rule.words(), heading, rig.current_speed()])
			rig.free()
