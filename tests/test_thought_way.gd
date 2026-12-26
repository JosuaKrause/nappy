extends RefCounted
## `ThoughtWay`: the way a thought names as one value, a screen step and the manner she goes it. A way is
## true or it is not there: one of the four screen steps, and anything else is none.

const FOUR: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
const NOT_A_STEP: Array[Vector2i] = [Vector2i.ZERO, Vector2i(1, 1), Vector2i(-1, 1), Vector2i(2, 0), Vector2i(0, -3)]

func run(t: TestRunner) -> void:
	_test_a_way_holds_the_step_and_the_manner_it_was_made_with(t)
	_test_a_direction_that_is_not_a_screen_step_is_no_way(t)
	_test_none_names_nothing(t)
	_test_a_way_behind_her_is_a_way_back(t)
	_test_a_standing_way_holds_past_the_line(t)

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

## A step ahead of her or to her side is one she walks on, whichever way it points; one behind her, a diagonal
## included, is a way back. The step is the one asked for either way.
func _test_a_way_behind_her_is_a_way_back(t: TestRunner) -> void:
	for step in FOUR:
		var ahead := Vector2(step)
		for heading: Vector2 in [ahead, ahead.orthogonal(), -ahead.orthogonal(), ahead.rotated(deg_to_rad(120.0)), Vector2.ZERO]:
			var walked := ThoughtWay.going(step, heading)
			t.check(walked.manner() == ThoughtWay.Manner.WALK and walked.direction() == step,
					"%s is a way she walks on, headed %s" % [step, heading])
		for heading: Vector2 in [-ahead, ahead.rotated(deg_to_rad(135.0)), ahead.rotated(deg_to_rad(-160.0))]:
			var back := ThoughtWay.going(step, heading)
			t.check(back.manner() == ThoughtWay.Manner.BACK and back.direction() == step,
					"%s is a way back, headed %s" % [step, heading])
	for step in NOT_A_STEP:
		t.check(ThoughtWay.going(step, Vector2.DOWN).is_none(), "%s is no way" % step)

## An arrow that stands keeps its manner a few degrees past the line between the two, from either side, and only
## for its own step.
func _test_a_standing_way_holds_past_the_line(t: TestRunner) -> void:
	var step := Vector2i.LEFT
	var walking := ThoughtWay.walk(step)
	var turning := ThoughtWay.back(step)
	var hold := EightDirection.HYSTERESIS_DEGREES
	for side: float in [1.0, -1.0]:
		var short := Vector2(step).rotated(deg_to_rad(side * (135.0 - hold / 2.0)))
		var past := Vector2(step).rotated(deg_to_rad(side * (135.0 + hold / 2.0)))
		t.check(ThoughtWay.going(step, past, walking).manner() == ThoughtWay.Manner.WALK,
				"a slim arrow stays just past the line (%s)" % past)
		t.check(ThoughtWay.going(step, short, turning).manner() == ThoughtWay.Manner.BACK,
				"a turn-around stays just short of it (%s)" % short)
		var well_past := Vector2(step).rotated(deg_to_rad(side * (135.0 + hold * 2.0)))
		var well_short := Vector2(step).rotated(deg_to_rad(side * (135.0 - hold * 2.0)))
		t.check(ThoughtWay.going(step, well_past, walking).manner() == ThoughtWay.Manner.BACK
				and ThoughtWay.going(step, well_short, turning).manner() == ThoughtWay.Manner.WALK,
				"and each gives way well beyond it")
		t.check(ThoughtWay.going(step, past, ThoughtWay.walk(Vector2i.UP)).manner() == ThoughtWay.Manner.BACK,
				"an arrow of another step holds nothing")
