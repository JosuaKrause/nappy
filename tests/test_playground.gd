extends RefCounted
## How a playground is laid out (`Playground`): which pieces stand on a ground of a given size, and that she gets between
## them. Its ground is a plain rectangle, so there is nothing to mock.

const HER_WAY := Tuning.PLAYER_BODY_RADIUS * 2.0

func run(t: TestRunner) -> void:
	_test_a_ground_has_the_largest_set_it_has_room_for(t)
	_test_every_piece_stands_on_the_ground(t)
	_test_she_gets_between_any_two_pieces(t)
	_test_a_mat_lies_at_the_slides_end_alone(t)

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
				t.check(not one.foot().grow(HER_WAY).intersects(other.foot()),
						"she has her way between the %s and the %s" % [one.thing(), other.thing()])

## The mat lies between the slide and the swings and under neither, and a playground of swings alone has none.
func _test_a_mat_lies_at_the_slides_end_alone(t: TestRunner) -> void:
	var large := _of(Vector2(256.0, 192.0))
	var mat := large.mat()
	t.check(mat.x < large.place_of(&"slide").x and mat.x > large.place_of(&"swing").x, "the mat lies before the slide")
	for piece in large.pieces():
		t.check(not piece.foot().has_point(mat), "and not under the %s" % piece.thing())
	t.check(not _of(Vector2(96.0, 96.0)).mat().is_finite(), "the swings alone have no mat")
