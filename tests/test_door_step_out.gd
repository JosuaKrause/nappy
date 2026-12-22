extends RefCounted
## `DoorStepOut`: the game walking her down out of her door and turning her to the route's way. She is
## a `FakeStroller` that moves by what it is led and faces the way it was led, so the suite watches
## what the walk asks of her (the heading, the speed, the hand-back) and what it says when, through
## real physics frames, and nothing of her own body.

func run(t: TestRunner) -> void:
	await _test_she_walks_down_at_her_own_pace_then_turns_and_is_given_back(t)
	await _test_she_who_is_already_there_only_turns(t)
	await _test_a_walk_cancelled_gives_her_back_where_she_stands(t)

func _ticks(seconds: float) -> int:
	return int(ceil(seconds * float(Engine.physics_ticks_per_second)))

func _walk(t: TestRunner) -> DoorStepOut:
	var walk := DoorStepOut.new()
	walk.name = "DoorStepOut"
	t.add_child(walk)
	return walk

func _her(t: TestRunner, at: Vector2) -> FakeStroller:
	var player := FakeStroller.new()
	player.name = "Player"
	# The camera her own scene stands under her, which her script looks up as she enters the tree.
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	player.add_child(camera)
	t.add_child(player)
	player.global_position = at
	return player

func _test_she_walks_down_at_her_own_pace_then_turns_and_is_given_back(t: TestRunner) -> void:
	var player := _her(t, Vector2(100.0, 100.0))
	var walk := _walk(t)
	var down_to := 100.0 + Tuning.WALK_SPEED * 0.5
	walk.begin(player, down_to, Vector2.LEFT)
	t.check(player.is_led() and player.led_speed() == Tuning.WALK_SPEED,
			"she is taken by the hand at once, at her walking pace")
	for _tick in _ticks(0.25):
		await t.get_tree().physics_frame
	t.check(player.facing_direction() == Vector2.DOWN and is_equal_approx(player.global_position.x, 100.0)
			and player.global_position.y < down_to and player.global_position.y > 100.0,
			"she walks straight down, facing down, not yet at the sidewalk (%s)" % player.global_position)
	t.check(player.releases() == 0, "and is not given back on the way")
	for _tick in _ticks(0.5):
		await t.get_tree().physics_frame
	t.check(player.releases() == 1 and not player.is_led(), "she is given back once, a moment after the sidewalk")
	var a_step := Tuning.WALK_SPEED / float(Engine.physics_ticks_per_second)
	t.check(player.global_position.y >= down_to and player.global_position.y < down_to + a_step + 0.1,
			"standing on the sidewalk, no more than a tick's step past where it begins (%s, from %.1f)" % [player.global_position, down_to])
	t.check(player.facing_direction() == Vector2.LEFT,
			"turned to the way the route goes (%s)" % player.facing_direction())
	var after := player.global_position
	for _tick in 5:
		await t.get_tree().physics_frame
	t.check(player.global_position == after and player.releases() == 1,
			"nothing leads her any further")
	walk.free()
	player.free()

func _test_she_who_is_already_there_only_turns(t: TestRunner) -> void:
	var player := _her(t, Vector2(100.0, 300.0))
	var walk := _walk(t)
	walk.begin(player, 300.0, Vector2.DOWN)
	t.check(player.releases() == 1 and player.global_position == Vector2(100.0, 300.0),
			"on the sidewalk already and facing the way the route goes, she is given back where she stands")
	walk.free()
	player.free()

func _test_a_walk_cancelled_gives_her_back_where_she_stands(t: TestRunner) -> void:
	var player := _her(t, Vector2(100.0, 100.0))
	var walk := _walk(t)
	walk.begin(player, 400.0, Vector2.RIGHT)
	for _tick in 5:
		await t.get_tree().physics_frame
	walk.cancel()
	var stopped := player.global_position
	t.check(player.releases() == 1 and not player.is_led(),
			"a day that ends under the walk gives her back where she stands")
	for _tick in 5:
		await t.get_tree().physics_frame
	t.check(player.global_position == stopped, "and leads her no further (%s)" % player.global_position)
	walk.cancel()
	t.check(player.releases() == 1, "a second cancel gives nothing back twice")
	walk.free()
	player.free()
