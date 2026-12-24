extends RefCounted
## **A vehicle's ground is one rectangle on the ground, seen shorter up the screen** (`VehicleFootprint`): what it answers
## along a heading agrees with the box in front of it, asked point by point, at the straight headings and between them.

const AT := Vector2(500.0, 300.0)

func run(t: TestRunner) -> void:
	_test_the_box_in_front_ends_at_its_nose_and_its_sides(t)
	_test_it_says_how_far_somebody_is_from_it(t)
	_test_a_vehicle_still_drawn_is_the_same_at_every_heading(t)
	_test_the_crowds_car_is_as_big_as_its_pictures(t)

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
		var passes := AT - heading * 200.0
		t.check(car.front_comes_over(passes, heading, AT + side * (half.y - 0.1), 400.0)
				and not car.front_comes_over(passes, heading, AT + side * (half.y + 0.1), 400.0),
				"and driving on it sweeps %.1fpx to its side, no further" % half.y)
	t.check(car.half_length(true) < car.half_length(false) and car.half_width(true) > car.half_width(false),
			"it is seen shorter and wider heading up the screen than across it")

## A place of its side, its bumper and its corner, moved straight out from its middle, is that far from it or less, and
## moved in is inside it, at every heading.
func _test_it_says_how_far_somebody_is_from_it(t: TestRunner) -> void:
	var car := VehicleFootprint.of(VehicleFootprint.CROWD_CAR)
	for step in 16:
		var heading := Vector2.RIGHT.rotated(TAU * step / 16.0)
		for share: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP, Vector2.ONE, Vector2(1, -1), Vector2(-0.4, 1.0)]:
			var edge := car.place_in_it(heading, share)
			var beyond := car.distance_to(AT, heading, AT + edge + edge.normalized() * 5.0)
			t.check(absf(car.distance_to(AT, heading, AT + edge)) < 0.01 and beyond > 1.0 and beyond < 5.01
					and car.distance_to(AT, heading, AT + edge - edge.normalized()) < 0.0,
					"heading %s its edge at %s is where it ends (5 px out is %.2f off)" % [heading, share, beyond])
	t.check(is_equal_approx(car.distance_to(AT, Vector2.UP, AT + Vector2(33.2, 10.0)), 10.0), "33.2 px beside its line is 10 px off its side")

func _test_a_vehicle_still_drawn_is_the_same_at_every_heading(t: TestRunner) -> void:
	var drawn := VehicleFootprint.drawn_at(GroundShape.segment(11.0, 15.0))
	for step in 8:
		var half := drawn.half_extents(Vector2.RIGHT.rotated(TAU * step / 8.0))
		t.check(half.is_equal_approx(Vector2(26.0, 15.0)), "a vehicle still drawn is as long and as wide at every heading (%s)" % half)

## The table's length and width are the model's, so the render of it is as long seen from the side and as wide seen from
## the front, give or take the line round it and the pixels its edge falls on.
func _test_the_crowds_car_is_as_big_as_its_pictures(t: TestRunner) -> void:
	var car := VehicleFootprint.of(VehicleFootprint.CROWD_CAR)
	for row: Array in [["side", car.half_length(false)], ["front", car.half_width(true)], ["back", car.half_width(true)]]:
		var view: String = row[0]
		var stands: float = row[1]
		var picture := Image.load_from_file("res://art/illustrated/crowd-car/car_%s_body.png" % view)
		var drawn := picture.get_used_rect().size.x
		t.check(absf(drawn - 2.0 * stands) <= 3.0,
				"the car seen from the %s is drawn %d px wide and its ground is %.1f" % [view, drawn, 2.0 * stands])
