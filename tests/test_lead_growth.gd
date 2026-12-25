extends RefCounted
## `LeadGrowth`, the part of her camera's lead that grows the longer she keeps going one way, alone:
## it is told the way she walks tick by tick and asked how much further it leads.

const TICK := 1.0 / 60.0

func run(t: TestRunner) -> void:
	_test_it_waits_then_grows_to_the_whole(t)
	_test_up_and_down_have_their_own_reach(t)
	_test_a_step_aside_or_a_tap_leaves_it(t)
	_test_a_turn_carries_it_over_without_a_jump(t)
	_test_standing_takes_it_away_and_a_reset_forgets(t)

## Walks `growth` `way` for `seconds`, and says the furthest the lead moved in one tick of it.
func _walk(growth: LeadGrowth, way: Vector2, seconds: float) -> float:
	var furthest := 0.0
	for i in roundi(seconds / TICK):
		var before := growth.offset()
		growth.step(way, TICK)
		furthest = maxf(furthest, before.distance_to(growth.offset()))
	return furthest

func _test_it_waits_then_grows_to_the_whole(t: TestRunner) -> void:
	var growth := LeadGrowth.new(80.0, 45.0, 33.0)
	_walk(growth, Vector2.RIGHT, LeadGrowth.BEGINS_AFTER - 0.1)
	t.check(growth.offset() == Vector2.ZERO, "nothing is added in the first moment of a walk")
	_walk(growth, Vector2.RIGHT, 1.0)
	var part := growth.offset().x
	t.check(part > 0.0 and part < 80.0, "it grows as she keeps going (%.1f px)" % part)
	_walk(growth, Vector2.RIGHT, LeadGrowth.WHOLE_AFTER)
	t.check(growth.offset().is_equal_approx(Vector2(80.0, 0.0)), "and comes to the whole, the way she goes")

func _test_up_and_down_have_their_own_reach(t: TestRunner) -> void:
	for way: Vector2 in [Vector2.DOWN, Vector2.UP]:
		var growth := LeadGrowth.new(80.0, 45.0, 33.0)
		_walk(growth, way, LeadGrowth.WHOLE_AFTER + 0.5)
		var expected := 45.0 if way == Vector2.DOWN else 33.0
		t.check(growth.offset().is_equal_approx(way * expected), "%s reaches %.0f px" % [way, expected])

func _test_a_step_aside_or_a_tap_leaves_it(t: TestRunner) -> void:
	var growth := LeadGrowth.new(80.0, 45.0, 33.0)
	_walk(growth, Vector2.RIGHT, LeadGrowth.WHOLE_AFTER + 0.5)
	var whole := growth.offset()
	var short := LeadGrowth.HOLD_SECONDS - 0.1
	for way: Vector2 in [Vector2.UP, Vector2.ZERO, Vector2(1.0, 1.0).normalized()]:
		_walk(growth, way, short)
		t.check(growth.offset() == whole, "%.1f s of %s does not move it" % [short, way])
		_walk(growth, Vector2.RIGHT, 0.2)

func _test_a_turn_carries_it_over_without_a_jump(t: TestRunner) -> void:
	for way: Vector2 in [Vector2.UP, Vector2.LEFT, Vector2.DOWN]:
		var growth := LeadGrowth.new(80.0, 45.0, 33.0)
		_walk(growth, Vector2.RIGHT, LeadGrowth.WHOLE_AFTER + 0.5)
		var furthest := _walk(growth, way, LeadGrowth.LETS_GO_IN + LeadGrowth.WHOLE_AFTER + 1.0)
		t.check(furthest < 2.5, "turning %s it never moves more than %.1f px in a tick" % [way, furthest])
		var expected := Vector2(way.x * 80.0, way.y * (45.0 if way.y > 0.0 else 33.0))
		t.check(growth.offset().is_equal_approx(expected), "and ends whole the new way (%s)" % growth.offset())

func _test_standing_takes_it_away_and_a_reset_forgets(t: TestRunner) -> void:
	var growth := LeadGrowth.new(80.0, 45.0, 33.0)
	_walk(growth, Vector2.RIGHT, LeadGrowth.WHOLE_AFTER + 0.5)
	var furthest := _walk(growth, Vector2.ZERO, LeadGrowth.HOLD_SECONDS + LeadGrowth.LETS_GO_IN)
	t.check(furthest < 2.5, "standing takes it away softly (%.1f px a tick at most)" % furthest)
	t.check(growth.offset() == Vector2.ZERO, "and all of it")
	_walk(growth, Vector2.RIGHT, LeadGrowth.WHOLE_AFTER + 0.5)
	growth.reset()
	t.check(growth.offset() == Vector2.ZERO, "a reset forgets the way she was going")
