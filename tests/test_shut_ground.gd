extends RefCounted
## `ShutGround`, the ground a planned body keeps her off, as a value: how wide a way it leaves through a strip. How far a
## point is from it is asked through the plans that answer one (`tests/test_events_placement.gd`).

const STRIP := Rect2(100.0, 40.0, 64.0, 32.0)

func run(t: TestRunner) -> void:
	_test_a_strip_with_nothing_on_it_is_free_whole(t)
	_test_what_lies_on_it_leaves_the_wider_side(t)
	_test_several_leave_the_widest_gap_between_them(t)

func _test_a_strip_with_nothing_on_it_is_free_whole(t: TestRunner) -> void:
	t.close_to(ShutGround.nothing().widest_way_through(STRIP, Vector2.RIGHT), 64.0, "nothing: the whole strip")
	t.close_to(ShutGround.disc(Vector2(130.0, 90.0), 8.0).widest_way_through(STRIP, Vector2.RIGHT), 64.0,
			"somebody beside the strip takes none of it")
	t.close_to(ShutGround.disc(Vector2(132.0, 80.0), 8.0).widest_way_through(STRIP, Vector2.RIGHT), 64.0,
			"nor somebody who only touches it")

func _test_what_lies_on_it_leaves_the_wider_side(t: TestRunner) -> void:
	var somebody := ShutGround.disc(Vector2(122.0, 60.0), 8.0)
	t.close_to(somebody.widest_way_through(STRIP, Vector2.RIGHT), 34.0, "the right of him is wider than the left")
	t.close_to(somebody.widest_way_through(STRIP, Vector2.DOWN), 12.0, "read the other way, what is above him")
	t.close_to(ShutGround.rect(Rect2(90.0, 30.0, 40.0, 60.0)).widest_way_through(STRIP, Vector2.RIGHT), 34.0,
			"what reaches past an end takes only what lies on it")
	t.close_to(ShutGround.rect(STRIP.grow(5.0)).widest_way_through(STRIP, Vector2.RIGHT), 0.0, "and what covers it leaves none")

func _test_several_leave_the_widest_gap_between_them(t: TestRunner) -> void:
	var two := ShutGround.new([Vector3(152.0, 60.0, 4.0)], [Rect2(104.0, 40.0, 8.0, 10.0)])
	t.close_to(two.widest_way_through(STRIP, Vector2.RIGHT), 36.0, "the gap between a disc and a rectangle")
	var over_each_other := ShutGround.new([], [Rect2(100.0, 40.0, 40.0, 8.0), Rect2(108.0, 40.0, 8.0, 8.0)])
	t.close_to(over_each_other.widest_way_through(STRIP, Vector2.RIGHT), 24.0, "one inside another opens no gap")
