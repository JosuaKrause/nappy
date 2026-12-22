extends RefCounted
## Where an officer stands who has stopped short of where his round has come to (`CordonTrail`).

func run(t: TestRunner) -> void:
	_test_he_goes_with_his_round_until_he_stops(t)
	_test_he_comes_on_the_way_his_round_went(t)
	_test_he_keeps_as_far_behind_as_he_is_told(t)

func _test_he_goes_with_his_round_until_he_stops(t: TestRunner) -> void:
	var trail := CordonTrail.new(Vector2.ZERO)
	trail.round_is_at(Vector2(4, 0))
	t.check(trail.stands_at() == Vector2(4, 0) and trail.heading() == Vector2.RIGHT, "he is where his round is")
	trail.stop()
	trail.round_is_at(Vector2(8, 0))
	trail.round_is_at(Vector2(8, 0))
	trail.round_is_at(Vector2(8, 5))
	t.check(trail.stands_at() == Vector2(4, 0), "stopped, he stays while it goes on")
	t.close_to(trail.left(), 9.0, "and has all it walked before him, a wait of its own counted once")

func _test_he_comes_on_the_way_his_round_went(t: TestRunner) -> void:
	var trail := CordonTrail.new(Vector2.ZERO)
	trail.stop()
	trail.round_is_at(Vector2(10, 0))
	trail.round_is_at(Vector2(10, 10))
	trail.come_on(12.0, 0.0)
	t.check(trail.stands_at().is_equal_approx(Vector2(10, 2)), "he goes round the corner, not across it (%s)"
			% trail.stands_at())
	t.check(trail.heading().is_equal_approx(Vector2.DOWN), "and faces the way he goes")
	trail.come_on(100.0, 0.0)
	t.check(trail.stands_at() == Vector2(10, 10) and not trail.has_stopped(), "come up with his round he goes with it")
	trail.round_is_at(Vector2(12, 10))
	t.check(trail.stands_at() == Vector2(12, 10), "from then on")

func _test_he_keeps_as_far_behind_as_he_is_told(t: TestRunner) -> void:
	var trail := CordonTrail.new(Vector2.ZERO)
	trail.stop()
	trail.round_is_at(Vector2(30, 0))
	trail.come_on(100.0, 18.0)
	t.check(trail.stands_at().is_equal_approx(Vector2(12, 0)) and trail.has_stopped(),
			"he comes on to 18 px behind it and no farther (%s)" % trail.stands_at())
	trail.come_on(100.0, 25.0)
	t.check(trail.stands_at().is_equal_approx(Vector2(12, 0)), "and never walks back")
