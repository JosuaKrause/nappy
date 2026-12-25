extends RefCounted
## **How she covers the ground** (`Stroller`, asking her map's `GroundRule.travel()`): she is steered on the screen, and
## speeds up, goes, slows and steps by the ground she covers, so a walk up the screen is the walk across it seen
## shorter, and with the share of speeds at 1 her walk is plain px.
##
## Every walk is a real `Stroller` on open ground under a rule (`tests/ground_rules.gd`), steered through the real input
## actions on real physics ticks.

const KEYS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]
## The pace whose picture goes with the ticks alone, whatever she does: the walk's is picked anew in every drawn frame.
const RUNNING := Tuning.RUN_SPEED / Tuning.WALK_SPEED

var _library := AtlasLibrary.new()

func run(t: TestRunner) -> void:
	await PhysicsTicks.settle(t)
	await _test_with_both_shares_at_one_she_walks_in_plain_px(t)
	await _test_a_walk_down_the_screen_is_the_walk_across_it_seen_shorter(t)
	_test_a_walk_is_no_run_at_any_share_whichever_way_she_goes(t)
	await _test_led_down_the_screen_she_covers_as_much_as_across_it(t)
	await _test_two_keys_head_her_evenly_on_the_ground_and_a_finger_where_it_points(t)
	_test_a_stop_a_turn_and_a_step_aside_take_little_ground(t)
	_test_a_tap_goes_no_farther_than_the_city_is_bigger(t)

## **From a walk she goes on for no more ground than she did at 92 px a second**, letting go, turning back into a run or
## stepping aside: a thing that comes at her closes at a multiple of her speeds, so a turn that takes more ground is a
## late answer that is caught. The px are what her step took at that pace, on the game's own ticks (coral-rabbit's record).
func _test_a_stop_a_turn_and_a_step_aside_take_little_ground(t: TestRunner) -> void:
	var stops := _goes_on_for(Vector2.ZERO, 0.0)
	t.check(stops <= 3.21, "letting go she stops within 3.2 px (%.2f)" % stops)
	var turns := _goes_on_for(Vector2.LEFT, Tuning.RUN_SPEED)
	t.check(turns <= 4.51, "turning back into a run she goes on for 4.5 px at most (%.2f)" % turns)
	var aside := _goes_on_for(Vector2.DOWN, Tuning.WALK_SPEED)
	t.check(aside <= 7.11, "stepping aside she goes on for 7.1 px at most (%.2f)" % aside)

## How far she still goes the way she walked, in px, once she is steered `heading` at `speed`.
func _goes_on_for(heading: Vector2, speed: float) -> float:
	var velocity := Vector2.RIGHT * Tuning.WALK_SPEED
	var went := 0.0
	while true:
		velocity = Stroller.eased(UnshortenedGround.new(1.0), velocity, heading, speed, 1.0 / Engine.physics_ticks_per_second)
		if velocity.x <= 0.01:
			return went
		went += velocity.x / Engine.physics_ticks_per_second
	return went

## **A tap of a key moves her no farther than the city is bigger**: 1.35 times what it did at 92 px a second, for taps of
## one to six of the game's ticks.
func _test_a_tap_goes_no_farther_than_the_city_is_bigger(t: TestRunner) -> void:
	var before: Dictionary[int, float] = {1: 0.78, 2: 2.89, 3: 6.33, 4: 10.93, 6: 17.07}
	for ticks: int in before:
		var velocity := Vector2.ZERO
		var went := 0.0
		for tick in ticks + 30:
			var heading := Vector2.RIGHT if tick < ticks else Vector2.ZERO
			velocity = Stroller.eased(UnshortenedGround.new(1.0), velocity, heading, Tuning.WALK_SPEED,
					1.0 / Engine.physics_ticks_per_second)
			went += velocity.x / Engine.physics_ticks_per_second
		t.check(went > 0.0 and went <= before[ticks] * 1.36,
				"a tap of %d ticks moves her %.2f px, where it was %.2f" % [ticks, went, before[ticks]])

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
## pressed way and to a stand as quickly as `Tuning.quickness()` says, with no ground asked. The same place, the same velocity and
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
			velocity = velocity.move_toward(pressed * speed, Tuning.quickness(velocity, pressed * speed) * tick)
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
							"excess": rig.run_excess_ratio(), "picture": rig.gait_frame(RUNNING)})
				await PhysicsTicks.pass_ticks(t, 55, after_a_tick)
				walks.append(walk)
				rig.free()
			var alike := 0
			for tick in walks[0].size():
				var across: Dictionary = walks[0][tick]
				var down: Dictionary = walks[1][tick]
				if absf(rule.travel().length(down.at) - (across.at as Vector2).x) < 0.01 \
						and absf(down.speed - across.speed) < 0.01 and down.idle == across.idle \
						and is_equal_approx(down.excess, across.excess) \
						and (down.excess > 0.0) == (across.excess > 0.0) and down.picture == across.picture:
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

## **A walk is exactly no run at every share of speeds in every direction, and a run the whole of one.** Her velocity as
## seen is two rounded numbers, and the ground it covers is worked back out of it, so at one share in ten a walk straight
## down comes out a hair over her walking speed; the baby asks whether there is any excess at all. Every share from the
## least to 1 by thousandths, with a finger every five degrees and the eight headings of the keys, her velocity as the
## tick that reaches her full speed leaves it (`Stroller.eased()`).
func _test_a_walk_is_no_run_at_any_share_whichever_way_she_goes(t: TestRunner) -> void:
	var map := GroundRules.open_ground(GroundRules.plain())
	var rig := _rig(t, GroundRules.plain())
	rig.set_map(map)
	var asked := 0
	var slow := 0
	var read_as_runs: Array[String] = []
	var short_runs: Array[String] = []
	for thousandths in range(roundi(GroundRule.LEAST * 1000.0), 1001):
		var rule := GroundRule.new(thousandths / 1000.0, 1.0)
		map.use_ground_rule(rule)
		for way in 80:
			var fingers := way < 72
			var toward := Vector2.from_angle(TAU * way / 72.0 if fingers else TAU * way / 8.0)
			var press := rig.press_for(toward) if fingers else toward
			TouchControls.set_axis(&"move_left", &"move_right", press.x)
			TouchControls.set_axis(&"move_up", &"move_down", press.y)
			var heading := rig.input_she_moves_by()
			var said := "%.3f %s" % [thousandths / 1000.0, heading]
			asked += 1
			rig.velocity = Stroller.eased(rule.travel(), Vector2.ZERO, heading, Tuning.WALK_SPEED, 1.0)
			slow += int(rig.current_speed() < Tuning.WALK_SPEED - 0.01)
			if rig.run_excess_ratio() != 0.0:
				read_as_runs.append(said)
			rig.velocity = Stroller.eased(rule.travel(), Vector2.ZERO, heading, Tuning.RUN_SPEED, 1.0)
			if not is_equal_approx(rig.run_excess_ratio(), 1.0):
				short_runs.append(said)
	_hold([])
	rig.free()
	t.check(asked > 0 and slow == 0, "each of %d walks is at her full walking speed (%d slower)" % [asked, slow])
	t.check(read_as_runs.is_empty(), "and none reads as a run (%d do: %s)" % [read_as_runs.size(), read_as_runs.slice(0, 5)])
	t.check(short_runs.is_empty(), "and each run is the whole of one (%d are not: %s)" % [short_runs.size(), short_runs.slice(0, 5)])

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
