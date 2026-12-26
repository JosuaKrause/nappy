extends RefCounted
## `EscapeWalkIn`: the game walking her into the tunnel's dark or across the bridge once the section
## is won. She is a `FakeStroller` that records how she is led and carries herself on each tick she
## is asked to; the way outs' geometry is `CityEdge`'s own constants.

func run(t: TestRunner) -> void:
	await _test_she_is_led_on_until_she_is_in_and_only_then_it_arrives(t)

func _walk_in(t: TestRunner) -> EscapeWalkIn:
	var walk := EscapeWalkIn.new()
	walk.name = "WalkIn"
	t.add_child(walk)
	return walk

## She is walked from the map's edge, which is half the threshold's row past its middle, whatever that row's depth:
## 32 px, and 54, near the deepest a street's tile may be, so that the walk ends 11 px further on.
func _test_she_is_led_on_until_she_is_in_and_only_then_it_arrives(t: TestRunner) -> void:
	for row_px: float in [32.0, 54.0]:
		await _check_the_walk_in(t, CityExit.Kind.TUNNEL, row_px)
		await _check_the_walk_in(t, CityExit.Kind.BRIDGE, row_px)

func _check_the_walk_in(t: TestRunner, exit_kind: int, row_px: float) -> void:
	var tunnel := exit_kind == CityExit.Kind.TUNNEL
	var name := "tunnel" if tunnel else "bridge"
	var walk := _walk_in(t)
	var her := FakeStroller.new()
	var threshold := Vector2(300.0, 16.0 if tunnel else 5000.0)
	her.global_position = threshold + Vector2(10.0, 0.0)
	var arrivals := [0]
	walk.arrived.connect(func() -> void: arrivals[0] += 1)
	walk.begin(her, exit_kind, threshold, row_px)
	# Walked from the map's edge, half a row past the threshold: the tunnel's opening's depth
	# north, the bridge deck's whole length south, as `CityEdge` draws them.
	var edge_y := threshold.y + (-1.0 if tunnel else 1.0) * row_px * 0.5
	var target := Vector2(threshold.x, edge_y - CityEdge.TUNNEL_DEPTH_TILES * float(Tuning.TILE_SIZE)
			if tunnel else edge_y + CityEdge.BRIDGE_DECK_PX)
	t.check(walk.is_walking() and her.is_led(), "the %s walk takes her by the hand" % name)
	for _frame in 10:
		await t.get_tree().physics_frame
	t.check(arrivals[0] == 0 and her.is_led(), "ten ticks in, the %s walk is still going" % name)
	var inside := clampf((edge_y - her.global_position.y) / CityEdge.DARK_FROM_PX, 0.0, 1.0) if tunnel else 0.0
	var a_tick := Tuning.WALK_SPEED / float(Engine.physics_ticks_per_second) / CityEdge.DARK_FROM_PX
	t.check(absf(her.dark_share() - inside) <= a_tick + 0.001,
			"what hangs over her is as dark as she is far in (%.2f of %.2f)" % [her.dark_share(), inside])
	var speed := Tuning.WALK_SPEED if tunnel else Tuning.RUN_SPEED
	t.check(is_equal_approx(her.led_speed(), speed),
			"and she is led at %s (%s)" % ["a walk" if tunnel else "a run", her.led_speed()])
	var frames := 0
	while arrivals[0] == 0 and frames < 3000:
		await t.get_tree().physics_frame
		frames += 1
	t.check(arrivals[0] == 1, "the %s walk arrives, once (%d)" % [name, arrivals[0]])
	t.check(is_equal_approx(her.dark_share(), 1.0 if tunnel else 0.0),
			"and nothing over her is lit in the tunnel, and all of it on the bridge")
	var step := speed / float(Engine.physics_ticks_per_second)
	t.check(absf(her.global_position.y - target.y) <= step * 2.0,
			"and only when she is %s (%s, wanted %s)"
			% ["inside" if tunnel else "across", her.global_position, target])
	var past := (target.y - her.global_position.y) * (1.0 if tunnel else -1.0)
	t.check(past >= -0.1, "and not short of it (%.2f px past)" % past)
	t.check(not her.is_led() and her.releases() == 1 and not walk.is_walking(),
			"she is handed back at the end")
	for _frame in 5:
		await t.get_tree().physics_frame
	t.check(arrivals[0] == 1, "and a finished walk says nothing more")
	her.free()
	walk.free()
