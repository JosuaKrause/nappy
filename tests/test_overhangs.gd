extends RefCounted
## **What hangs over the street** (`Overhangs`): where a mark lies under it, and when a thing is so far into the dark
## in there that nothing of it can be seen, asked of cars of two lengths driving out and in.

## The dark's near end, and a car's middle that far from it along the road.
const DARK_ENDS := -64.0

func run(t: TestRunner) -> void:
	_test_a_mark_is_under_it_where_it_was_added(t)
	_test_a_car_is_hidden_until_its_near_end_is_out_of_the_dark(t)
	_test_nothing_is_hidden_where_no_dark_is(t)

func _the_front() -> Overhangs:
	var overhangs := Overhangs.new()
	overhangs.add(Rect2(-320.0, -384.0, 640.0, 384.0), Rect2(-320.0, -384.0, 640.0, 384.0 + DARK_ENDS))
	return overhangs

func _test_a_mark_is_under_it_where_it_was_added(t: TestRunner) -> void:
	var overhangs := _the_front()
	t.check(overhangs.near(Vector2(0.0, 15.0)) and overhangs.covers(Rect2(-10.0, -60.0, 20.0, 20.0)),
			"a mark over somebody at the wall is under the front")
	t.check(not overhangs.near(Vector2(0.0, 400.0)) and not overhangs.covers(Rect2(-10.0, 340.0, 20.0, 20.0)),
			"and one a block down the street is not")

## The crowd's car and the fire truck, more than twice as long, each on either lane: heading out of the tunnel it is seen
## from its nose on, and heading in until its tail is gone.
func _test_a_car_is_hidden_until_its_near_end_is_out_of_the_dark(t: TestRunner) -> void:
	var overhangs := _the_front()
	for vehicle: StringName in [VehicleFootprint.CROWD_CAR, &"fire_truck"]:
		var ground := VehicleFootprint.of(vehicle)
		for heading: Vector2 in [Vector2.DOWN, Vector2.UP]:
			var lane := 32.0 * heading.y
			var hidden_at := func(near_end: float) -> bool: return overhangs.hides(ground.shape_along(heading),
					Vector2(lane, DARK_ENDS + near_end - ground.half_length(true)), heading)
			var named := "the %s heading %s" % [vehicle, "out" if heading == Vector2.DOWN else "in"]
			t.check(hidden_at.call(-1.0) and hidden_at.call(-150.0), "%s is hidden with all of it in the dark" % named)
			t.check(not hidden_at.call(1.0) and not hidden_at.call(60.0), "%s is not once its near end is out" % named)

func _test_nothing_is_hidden_where_no_dark_is(t: TestRunner) -> void:
	var overhangs := Overhangs.new()
	overhangs.add(Rect2(-320.0, -384.0, 640.0, 384.0))
	t.check(not overhangs.hides(null, Vector2(0.0, -200.0), Vector2.DOWN), "under a bridge's beams a car is seen")
	t.check(_the_front().hides(null, Vector2(0.0, -200.0), Vector2.DOWN), "and in the dark a thing of no shape is not")
