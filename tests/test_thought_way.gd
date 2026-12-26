extends RefCounted
## `ThoughtWay`: the way a thought names as one value, a screen step and the manner she goes it. A way is
## true or it is not there: one of the four screen steps, and anything else is none.

const FOUR: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
const NOT_A_STEP: Array[Vector2i] = [Vector2i.ZERO, Vector2i(1, 1), Vector2i(-1, 1), Vector2i(2, 0), Vector2i(0, -3)]

func run(t: TestRunner) -> void:
	_test_a_way_holds_the_step_and_the_manner_it_was_made_with(t)
	_test_a_direction_that_is_not_a_screen_step_is_no_way(t)
	_test_none_names_nothing(t)

func _test_a_way_holds_the_step_and_the_manner_it_was_made_with(t: TestRunner) -> void:
	for step in FOUR:
		var walked := ThoughtWay.walk(step)
		t.check(not walked.is_none() and walked.manner() == ThoughtWay.Manner.WALK and walked.direction() == step,
				"a way walked on holds %s" % step)
		var back := ThoughtWay.back(step)
		t.check(not back.is_none() and back.manner() == ThoughtWay.Manner.BACK and back.direction() == step,
				"a way back holds %s" % step)

func _test_a_direction_that_is_not_a_screen_step_is_no_way(t: TestRunner) -> void:
	for step in NOT_A_STEP:
		t.check(ThoughtWay.walk(step).is_none() and ThoughtWay.walk(step).direction() == Vector2i.ZERO,
				"%s is no way walked on" % step)
		t.check(ThoughtWay.back(step).is_none() and ThoughtWay.back(step).manner() == ThoughtWay.Manner.NONE,
				"%s is no way back" % step)

func _test_none_names_nothing(t: TestRunner) -> void:
	var none := ThoughtWay.none()
	t.check(none.is_none() and none.manner() == ThoughtWay.Manner.NONE and none.direction() == Vector2i.ZERO,
			"none has no manner and no step")
