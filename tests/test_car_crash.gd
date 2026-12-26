extends RefCounted
## `CarCrash`: where the two cars and everybody round them stand on each kind of street, and what each shows. Data, so
## nothing is mocked; how wide a street is, is the game's own lattice.

func run(t: TestRunner) -> void:
	_test_the_cars_shut_the_road_and_no_sidewalk(t)
	_test_nobody_stands_in_a_car_or_in_another(t)
	_test_each_sidewalk_keeps_a_way_past_whoever_looks_on(t)
	_test_everybody_stands_on_ground_the_crash_closes(t)
	_test_the_drivers_argue_on_the_road(t)
	_test_every_picture_and_shadow_is_on_the_page(t)
	_test_everybody_goes_round_in_the_same_time(t)

func _test_the_cars_shut_the_road_and_no_sidewalk(t: TestRunner) -> void:
	for runs_up: bool in [false, true]:
		var road := Lattices.game().streets(runs_up).road_px()
		var low := INF
		var high := -INF
		for car in CarCrash.cars():
			var box := _across(car, runs_up)
			low = minf(low, box.x)
			high = maxf(high, box.y)
		t.check(low >= -road * 0.5 and high <= road * 0.5, "the cars are on the road (%s to %s of %s)" % [low, high, road])
		t.check(low + road * 0.5 < 2.0 * Tuning.PLAYER_BODY_RADIUS and road * 0.5 - high < 2.0 * Tuning.PLAYER_BODY_RADIUS,
				"and leave no way past on it")

func _test_nobody_stands_in_a_car_or_in_another(t: TestRunner) -> void:
	for runs_up: bool in [false, true]:
		var people := CarCrash.people()
		for one in people:
			var at := one.middle_on(runs_up)
			for car in CarCrash.cars():
				var to_the_car := car.shape_on(runs_up).nearest_to(at, car.middle_on(runs_up)).distance_to(at)
				t.check(to_the_car > one.shape_on(runs_up).reach(), "somebody at %s stands clear of the cars (%s)" % [at, to_the_car])
			for other in people:
				t.check(other == one or other.middle_on(runs_up).distance_to(at) > 2.0 * one.shape_on(runs_up).reach(),
						"and of everybody else")

func _test_each_sidewalk_keeps_a_way_past_whoever_looks_on(t: TestRunner) -> void:
	for runs_up: bool in [false, true]:
		var street := Lattices.game().streets(runs_up)
		var curb := street.road_px() * 0.5
		var looking_on := [0, 0]
		for one in CarCrash.people():
			var box := _across(one, runs_up)
			if box.x < curb and box.y > -curb:
				continue
			var side := 0 if box.y < 0.0 else 1
			looking_on[side] += 1
			var beside: float = maxf(-box.y, box.x) - curb
			t.check(beside >= 2.0 * Tuning.PLAYER_BODY_RADIUS, "%.0f px are left beside him on the curb's side" % beside)
			t.check(maxf(-box.x, box.y) <= street.width_px() * 0.5, "he is in no house")
			# Whoever stands takes the tile under his feet, so the crowd needs the other lane of the sidewalk.
			var stands := one.middle_on(runs_up)
			var lane := street.offset_at(street.coordinate_at(street.middle_px(0) + (stands.x if runs_up else stands.y)))
			t.check(lane == 0 or lane == street.width() - 1, "he takes the lane along the houses (%d)" % lane)
		t.check(looking_on == [1, 1], "somebody looks on from each sidewalk (%s)" % [looking_on])

## Every planner clears the disc the crash closes and knows nothing of who stands in it.
func _test_everybody_stands_on_ground_the_crash_closes(t: TestRunner) -> void:
	for runs_up: bool in [false, true]:
		var closed := Shipped.rows().by_id("car_accident").body().on_a_street_of(Lattices.game().streets(runs_up)).obstructs_within()
		for one in CarCrash.people():
			var reach := one.middle_on(runs_up).length() + one.shape_on(runs_up).reach()
			t.check(reach <= closed, "he stands %.0f px out, inside the %.0f the crash closes" % [reach, closed])

func _test_the_drivers_argue_on_the_road(t: TestRunner) -> void:
	for runs_up: bool in [false, true]:
		var scene := CarCrash.on(runs_up)
		var apart := scene.feet()[0] - scene.feet()[1]
		t.check(apart.x > 20.0 and absf(apart.y) < 4.0, "the red car's driver is face to face with the blue one's (%s)" % apart)

func _test_every_picture_and_shadow_is_on_the_page(t: TestRunner) -> void:
	for runs_up: bool in [false, true]:
		var scene := CarCrash.on(runs_up)
		var names: Array[String] = scene.pictures()
		names.append(String(scene.shadow()))
		for one in scene.people():
			t.check(one.has_shadows(), "everybody has a shadow of their own")
			for picture in one.pictures():
				names.append(picture + "_shadow")
		for name in names:
			t.check(AtlasTable.baked().group_of(StringName(name)) == CarCrash.PAGE, "'%s' is on the crash's page" % name)

func _test_everybody_goes_round_in_the_same_time(t: TestRunner) -> void:
	for runs_up: bool in [false, true]:
		var scene := CarCrash.on(runs_up)
		var long := scene.people()[0].round_seconds()
		for one in scene.people():
			t.check(is_equal_approx(one.round_seconds(), long), "a round is as long for everybody (%s)" % one.round_seconds())
			t.check(one.pictures().size() > 1, "and nobody stands still through it")

## From where to where `piece` reaches across its street, from the middle of the road.
func _across(piece: BodyPiece, runs_up: bool) -> Vector2:
	var shape := piece.shape_on(runs_up)
	var half := shape.rect_half_extents() if shape.is_rect() else Vector2.ONE * shape.reach()
	var middle := piece.middle_on(runs_up)
	return Vector2(middle.x - half.x, middle.x + half.x) if runs_up else Vector2(middle.y - half.y, middle.y + half.y)
