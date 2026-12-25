extends RefCounted
## How a playground is laid out (`Playground`): which pieces stand on a ground of a given size, and that she gets between
## them, that the floor is open where a way in leads, and where the children are. Its ground is a plain rectangle, so there is
## nothing to mock.

func run(t: TestRunner) -> void:
	_test_a_ground_has_the_largest_set_it_has_room_for(t)
	_test_every_piece_stands_on_the_ground(t)
	_test_she_gets_between_any_two_pieces(t)
	_test_a_mat_lies_at_the_slides_end_alone(t)
	_test_the_floor_is_open_where_a_way_in_leads(t)
	_test_the_children_are_in_the_sand(t)
	_test_one_is_on_a_seat_and_one_behind_it(t)

func _of(size: Vector2) -> Playground:
	return Playground.new(Rect2(Vector2(1000.0, 2000.0), size))

## All four on the ground of a large park, and on one some px larger where its tiles were a street's; the swings alone on the
## ground of a small one, and on one that is large one way only.
func _test_a_ground_has_the_largest_set_it_has_room_for(t: TestRunner) -> void:
	for size: Vector2 in [Vector2(256.0, 192.0), Vector2(272.0, 204.0)]:
		t.check(_of(size).pieces().size() == 4, "four pieces stand on %s" % size)
	for size: Vector2 in [Vector2(96.0, 96.0), Vector2(96.0, 320.0), Vector2(256.0, 160.0)]:
		var there := _of(size).pieces()
		t.check(there.size() == 1 and there[0].thing() == &"swing", "the swings alone stand on %s" % size)

func _test_every_piece_stands_on_the_ground(t: TestRunner) -> void:
	for size: Vector2 in [Vector2(256.0, 192.0), Vector2(96.0, 96.0)]:
		var ground := Rect2(Vector2(1000.0, 2000.0), size)
		for piece in _of(size).pieces():
			t.check(ground.encloses(piece.foot()), "the %s stands on its ground of %s" % [piece.thing(), size])

func _test_she_gets_between_any_two_pieces(t: TestRunner) -> void:
	var there := _of(Vector2(256.0, 192.0)).pieces()
	for one in there:
		for other in there:
			if one != other:
				t.check(not one.foot().grow(ParkLayout.HER_WAY).intersects(other.foot()),
						"she has her way between the %s and the %s" % [one.thing(), other.thing()])

## The mat lies between the slide and the swings and under neither, and a playground of swings alone has none.
func _test_a_mat_lies_at_the_slides_end_alone(t: TestRunner) -> void:
	var large := _of(Vector2(256.0, 192.0))
	var mat := large.mat()
	t.check(mat.x < large.place_of(&"slide").x and mat.x > large.place_of(&"swing").x, "the mat lies before the slide")
	for piece in large.pieces():
		t.check(not piece.foot().has_point(mat), "and not under the %s" % piece.thing())
	t.check(not _of(Vector2(96.0, 96.0)).mat().is_finite(), "the swings alone have no mat")

## From the middle of a way in she walks straight on to the other side of the floor, or as far as a piece of a small one stands
## from its edge, past every piece.
func _test_the_floor_is_open_where_a_way_in_leads(t: TestRunner) -> void:
	for size: Vector2 in [Vector2(256.0, 192.0), Vector2(272.0, 204.0), Vector2(96.0, 96.0)]:
		var ground := Rect2(Vector2(1000.0, 2000.0), size)
		var there := _of(size)
		for side: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var at := there.open_at(side)
			var up := side.x == 0
			var walked := Rect2(Vector2(at, ground.position.y) if up else Vector2(ground.position.x, at), Vector2.ZERO).grow(ParkLayout.HER_WAY * 0.5)
			var across := there.pieces().size() > 1 and not up
			walked = walked.merge(Rect2(walked.position + (Vector2(ground.size.x, 0.0) if across else Vector2.ZERO), walked.size))
			if up and side == Vector2i.DOWN:
				walked.position.y = ground.end.y - ParkLayout.HER_WAY * 0.5
			for piece in there.pieces():
				t.check(not piece.foot().intersects(walked), "a way in from %s on %s leads past the %s" % [side, size, piece.thing()])

## Every pixel of what a kneeling child digs, whichever way it plays, is on the sand of the sandbox inside its planks; and where
## there is no sandbox nobody kneels.
func _test_the_children_are_in_the_sand(t: TestRunner) -> void:
	var planks := 3.0
	t.check(_of(Vector2(96.0, 96.0)).children().is_empty(), "nobody kneels where there is no sand")
	var there := _of(Vector2(256.0, 192.0))
	var sandbox := there.pieces()[-1]
	t.check(there.children().size() >= 2, "two children or more have a place in the sand")
	for spot in there.children():
		t.check(spot.play() == Playground.Play.IN_THE_SAND, "who is in the sandbox plays in the sand")
		for play in ParkPersonClock.PLAYS:
			var picture := Image.load_from_file(ProjectSettings.globalize_path(
					"res://art/illustrated/park-people/child_%s_%s_left.png" % [spot.way(), play]))
			var digs := Rect2(picture.get_used_rect())
			digs.position += spot.at() - (ParkPersonLook.GROUND[ParkPeople.Pose.CHILD] as Vector2)
			t.check(digs.has_area() and sandbox.foot().grow(-planks).encloses(digs), "what it digs %s to the %s is sand" % [play, spot.way()])

## **At every playground's swings one swings and one pushes** (inbox #2847 in gentle-sparrow: "the kids in the playground are just
## staying."): who swings is on the ground the swings cover, and who pushes on the floor right behind the same seat, off it.
func _test_one_is_on_a_seat_and_one_behind_it(t: TestRunner) -> void:
	for size: Vector2 in [Vector2(256.0, 192.0), Vector2(96.0, 96.0)]:
		var there := _of(size)
		var foot := there.pieces()[0].foot()
		var two := there.at_the_swings()
		t.check(two.map(func(spot: Playground.Spot) -> Playground.Play: return spot.play())
				== [Playground.Play.SWINGS, Playground.Play.PUSHES], "one swings and one pushes on %s" % size)
		t.check(foot.has_point(two[0].at()) and two[0].at() == Playground.seat_at(there.place_of(&"swing")), "one is at the seat")
		t.check(Rect2(Vector2(1000.0, 2000.0), size).has_point(two[1].at()) and not foot.has_point(two[1].at())
				and two[1].at().x == two[0].at().x and two[1].at().y < foot.position.y, "and one behind it, on the floor")
