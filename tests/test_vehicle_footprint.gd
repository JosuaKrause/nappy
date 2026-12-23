extends RefCounted
## **A vehicle's ground is one rectangle on the ground, seen shorter up the screen** (`VehicleFootprint`): what it answers
## along a heading agrees with the box in front of it, asked point by point, at the straight headings and between them.

const AT := Vector2(500.0, 300.0)

func run(t: TestRunner) -> void:
	_test_the_box_in_front_ends_at_its_nose_and_its_sides(t)
	_test_a_vehicle_still_drawn_is_the_same_at_every_heading(t)

func _test_the_box_in_front_ends_at_its_nose_and_its_sides(t: TestRunner) -> void:
	var car := VehicleFootprint.of(VehicleFootprint.CROWD_CAR)
	for step in 16:
		var heading := Vector2.RIGHT.rotated(TAU * step / 16.0)
		var half := car.half_extents(heading)
		t.check(car.front_covers(AT, heading, AT + heading * (half.x - 0.1), 1.0)
				and not car.front_covers(AT, heading, AT + heading * (half.x + 0.1), 1.0),
				"heading %s its front ends at its nose, %.1fpx ahead" % [heading, half.x])
		t.check(not car.front_covers(AT, heading, AT - heading, 1.0), "and nothing behind its middle is in front of it")
		var side := heading.orthogonal()
		var beside_it := [half.y - 0.1, half.y + 0.1].map(func(beside: float) -> bool:
			return car.front_comes_over(AT - heading * 200.0, heading, AT + side * beside, 400.0))
		t.check(beside_it == [true, false], "and driving on it sweeps %.1fpx to its side, no further" % half.y)
	t.check(car.half_length(true) < car.half_length(false) and car.half_width(true) > car.half_width(false),
			"it is seen shorter and wider heading up the screen than across it")

func _test_a_vehicle_still_drawn_is_the_same_at_every_heading(t: TestRunner) -> void:
	var drawn := VehicleFootprint.drawn_at(GroundShape.segment(11.0, 15.0))
	for step in 8:
		var half := drawn.half_extents(Vector2.RIGHT.rotated(TAU * step / 8.0))
		t.check(half.is_equal_approx(Vector2(26.0, 15.0)), "a vehicle still drawn is as long and as wide at every heading (%s)" % half)
