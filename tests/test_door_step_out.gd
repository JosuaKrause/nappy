extends RefCounted
## `DoorStepOut`: the game walking her down out of her door and turning her to the route's way. She is
## a `FakeStroller` that moves by what it is led and faces the way it was led, so the suite watches
## what the walk asks of her (the heading, the speed, the hand-back) and what it says when, through
## real physics frames, and nothing of her own body.

func run(t: TestRunner) -> void:
	await _test_she_walks_down_at_her_own_pace_then_turns_and_is_given_back(t)
	await _test_she_who_is_already_there_only_turns(t)
	await _test_a_walk_cancelled_gives_her_back_where_she_stands(t)
	await _test_she_waits_inside_and_comes_out_to_where_play_begins(t)
	await _test_arriving_now_puts_her_where_the_walk_ends(t)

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

## A doorway in a wall whose foot is at y 200, and the spot below it she comes out to.
const _DOORWAY := Rect2(90.0, 150.0, 20.0, 50.0)
const _OUTSIDE := Vector2(100.0, 280.0)

## **She waits behind the wall, sets off when told, says once that she is through, and is given back on the
## very spot** her view has been resting on: the two together are why nothing in the picture moves but her.
func _test_she_waits_inside_and_comes_out_to_where_play_begins(t: TestRunner) -> void:
	var player := _her(t, _OUTSIDE)
	var walk := _walk(t)
	var said: Array[String] = []
	walk.came_through.connect(func() -> void: said.append("through at %d" % int(player.global_position.y > _DOORWAY.end.y)))
	walk.walked_out.connect(func() -> void: said.append("there"))
	walk.wait_behind(player, _DOORWAY, _OUTSIDE, Vector2.LEFT)
	for _tick in 5:
		await t.get_tree().physics_frame
	t.check(player.global_position.y < _DOORWAY.position.y and player.global_position.x == _OUTSIDE.x and said.is_empty(),
			"she waits over the doorway's top, behind the wall, until she is told (%s)" % player.global_position)
	t.check(player.view_rests_on() == _OUTSIDE, "her view resting on the spot she will come to")
	var takes := walk.seconds_left()
	walk.set_off()
	var ticks := 0
	var view_rested := true
	while player.releases() == 0 and ticks < 300:
		await t.get_tree().physics_frame
		ticks += 1
		view_rested = view_rested and (player.releases() > 0 or player.view_rests_on() == _OUTSIDE)
	t.check(said == ["through at 1", "there"], "she says she is past the wall's foot, once, and that she is there (%s)" % [said])
	t.check(player.global_position == _OUTSIDE and player.facing_direction() == Vector2.LEFT,
			"on the spot itself, facing the way she is to go (%s, %s)" % [player.global_position, player.facing_direction()])
	t.check(view_rested and player.view_rests_on() == Vector2.INF, "her view rests there the while, and follows her from then on")
	t.check(ticks <= _ticks(takes) + 2, "in the seconds it said (%d ticks, %.2f s)" % [ticks, takes])
	t.check(walk.seconds_left() == 0.0, "of which none is left")
	walk.free()
	player.free()

func _test_arriving_now_puts_her_where_the_walk_ends(t: TestRunner) -> void:
	var player := _her(t, _OUTSIDE)
	var walk := _walk(t)
	var said: Array[String] = []
	walk.came_through.connect(func() -> void: said.append("through"))
	walk.walked_out.connect(func() -> void: said.append("there"))
	walk.arrive_now()
	t.check(said.is_empty(), "with no walk there is nowhere to arrive")
	walk.wait_behind(player, _DOORWAY, _OUTSIDE, Vector2.LEFT)
	walk.arrive_now()
	t.check(said == ["through", "there"] and player.global_position == _OUTSIDE and player.releases() == 1,
			"she is through and there in the same call, and given back (%s at %s)" % [said, player.global_position])
	walk.free()
	player.free()
