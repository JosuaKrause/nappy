extends RefCounted
## `StreetFilling`: how the pictures of what fills a whole street are cut into pieces. The pieces of a picture show all of it and no
## part twice, and on a street running across, where it goes away from the camera, each stands where its own feet are, so that whoever
## walks up to it from the side is over what stands further away and under what stands nearer (`DrawLayer`).

const FOLDER := "res://art/"
## How far a piece's lowest pixel may lie from where it stands, in px: the plates the sign's posts stand on reach that far before them.
const NEAR_ITS_FEET := 8.0
## The columns of the picture of the road dug up that lie beside the trench: what is there stands on the street.
const BEFORE_THE_TRENCH := 16.0
const BEHIND_THE_TRENCH := 100.0
## How far over the edge of the closed ground her stroller reaches where she is stopped by it, in px.
const THE_STROLLER_REACHES_IN := 24
## How much lighter or darker a pixel is than the same one of the other row where it is of another thing; two renders of one thing lie closer.
const ANOTHER_THING := 0.12

func run(t: TestRunner) -> void:
	for runs_up: bool in [true, false]:
		for shown: StreetFilling.Picture in [StreetFilling.barrier(runs_up, true), StreetFilling.barrier(runs_up, false),
				StreetFilling.roadworks(runs_up)]:
			_test_the_pieces_are_the_picture(t, shown)
	_test_the_pieces_are_the_picture(t, StreetFilling.crane())
	for at_a: bool in [true, false]:
		_test_a_row_going_away_is_no_piece_longer_than_a_tile(t, StreetFilling.barrier(false, at_a))
		for piece in StreetFilling.barrier(false, at_a).pieces():
			_test_it_stands_at_its_feet(t, StreetFilling.barrier(false, at_a), piece)
	_test_the_sign_is_whole(t, StreetFilling.barrier(false, true), StreetFilling.barrier(false, false))
	_test_the_sign_is_whole(t, StreetFilling.barrier(false, false), StreetFilling.barrier(false, true))
	_test_what_lies_beside_the_trench_stands_and_the_trench_is_under_all(t)
	_test_no_cut_goes_through_what_she_comes_up_to(t)

func _image_of(shown: StreetFilling.Picture) -> Image:
	return Image.load_from_file(FOLDER + String(shown.picture()) + ".png")

## Which piece of `shown` each pixel of its canvas is in, by its place in the list; -1 for none and -2 for more than one.
func _piece_at(shown: StreetFilling.Picture, image: Image) -> Dictionary[Vector2i, int]:
	var at: Dictionary[Vector2i, int] = {}
	var pieces := shown.pieces()
	for n in pieces.size():
		for named in pieces[n].parts():
			var part := Rect2i(named) if named.has_area() else Rect2i(Vector2i.ZERO, image.get_size())
			for y in range(part.position.y, part.end.y):
				for x in range(part.position.x, part.end.x):
					at[Vector2i(x, y)] = -2 if at.has(Vector2i(x, y)) else n
	return at

func _test_the_pieces_are_the_picture(t: TestRunner, shown: StreetFilling.Picture) -> void:
	var image := _image_of(shown)
	var pieces := shown.pieces()
	var at := _piece_at(shown, image)
	var lost := 0
	var twice := 0
	var drawn := 0
	for y in image.get_height():
		for x in image.get_width():
			if image.get_pixel(x, y).a == 0.0:
				continue
			drawn += 1
			var by: int = at.get(Vector2i(x, y), -1)
			lost += 1 if by == -1 else 0
			twice += 1 if by == -2 else 0
	t.check(drawn > 0 and lost == 0 and twice == 0,
			"%s: its %d pieces show every pixel of it once (%d of %d shown by none, %d twice)"
			% [shown.picture(), pieces.size(), lost, drawn, twice])
	var last := -INF
	var in_order := true
	for piece in pieces:
		in_order = in_order and piece.foot() >= last
		last = piece.foot()
	t.check(in_order, "%s: the furthest piece comes first" % shown.picture())

func _test_a_row_going_away_is_no_piece_longer_than_a_tile(t: TestRunner, shown: StreetFilling.Picture) -> void:
	var feet: Array[float] = []
	for piece in shown.pieces():
		feet.append(piece.foot())
	var widest := 0.0
	for n in range(1, feet.size()):
		widest = maxf(widest, feet[n] - feet[n - 1])
	t.check(feet.size() > 1 and widest <= Tuning.TILE_SIZE and feet[-1] - feet[0] > 6 * Tuning.TILE_SIZE,
			"%s: the row stands wall to wall in pieces no further apart than a tile (%d of them, %.0f px apart at most)"
			% [shown.picture(), feet.size(), widest])

func _test_it_stands_at_its_feet(t: TestRunner, shown: StreetFilling.Picture, piece: StreetFilling.Piece) -> void:
	var image := _image_of(shown)
	var lowest := -INF
	for named in piece.parts():
		var part := Rect2i(named).intersection(Rect2i(Vector2i.ZERO, image.get_size()))
		var used := image.get_region(part).get_used_rect()
		if used.has_area():
			lowest = maxf(lowest, part.position.y + used.end.y - shown.middle().y)
	t.check(absf(lowest - piece.foot()) <= NEAR_ITS_FEET,
			"%s: what is drawn at %s stands on its lowest pixel (%.0f, stands at %.0f)" % [shown.picture(), piece.parts(), lowest, piece.foot()])

func _test_what_lies_beside_the_trench_stands_and_the_trench_is_under_all(t: TestRunner) -> void:
	var shown := StreetFilling.roadworks(false)
	var far_wall := shown.ground().position.y
	var standing := 0
	var lying := 0
	for piece in shown.pieces():
		if piece.parts().all(func(part: Rect2) -> bool:
				return part.end.x <= BEFORE_THE_TRENCH or part.position.x >= BEHIND_THE_TRENCH):
			standing += 1
			_test_it_stands_at_its_feet(t, shown, piece)
		elif piece.foot() <= far_wall:
			lying += 1
	t.check(standing > 2 and lying > 0,
			"the cones and the heaps stand (%d pieces), the trench lies under whoever leans over it (%d)" % [standing, lying])

## **The sign is in one piece whole**, and so no trestle's piece has a pixel of it. The two rows are the same trestles with the sign on the other side,
## so what a trestle's piece shows is on the other row too, at the same place from the middle of the street, or under the sign there.
func _test_the_sign_is_whole(t: TestRunner, shown: StreetFilling.Picture, other: StreetFilling.Picture) -> void:
	var image := _image_of(shown)
	var beside := _image_of(other)
	var at := _piece_at(shown, image)
	var at_beside := _piece_at(other, beside)
	var sign_here := _the_sign_of(shown)
	var sign_beside := _the_sign_of(other)
	var strangers := 0
	var of_the_sign := 0
	for y in image.get_height():
		for x in image.get_width():
			var pixel := image.get_pixel(x, y)
			if pixel.a < 0.5:
				continue
			if at.get(Vector2i(x, y), -1) == sign_here:
				of_the_sign += 1
				continue
			var there := Vector2i(Vector2(x, y) - shown.middle() + other.middle())
			if at_beside.get(there, -1) == sign_beside:
				continue
			var same := beside.get_pixelv(there) if Rect2i(Vector2i.ZERO, beside.get_size()).has_point(there) else Color.TRANSPARENT
			strangers += 1 if same.a < 0.5 or absf(same.get_luminance() - pixel.get_luminance()) > ANOTHER_THING else 0
	t.check(of_the_sign > 500 and strangers == 0,
			"%s: no trestle has a pixel of the sign (%d), which has %d of its own" % [shown.picture(), strangers, of_the_sign])

## Which piece of a row is the sign's: the one that reaches over the feet of several trestles.
func _the_sign_of(shown: StreetFilling.Picture) -> int:
	var pieces := shown.pieces()
	var tallest := 0
	for n in pieces.size():
		if pieces[n].parts()[0].size.y > pieces[tallest].parts()[0].size.y:
			tallest = n
	return tallest

## **No cut goes through a thing she can come up to**: in the columns her stroller reaches over the edge of the closed ground, what is on one
## side of a cut does not go on on the other.
func _test_no_cut_goes_through_what_she_comes_up_to(t: TestRunner) -> void:
	var shown := StreetFilling.roadworks(false)
	var image := _image_of(shown)
	var at := _piece_at(shown, image)
	var ground := shown.ground()
	var from := int(shown.middle().x + ground.end.x) - THE_STROLLER_REACHES_IN
	var through: Array[Vector2i] = []
	var looked_at := 0
	for y in image.get_height() - 1:
		for x: int in range(0, int(BEFORE_THE_TRENCH)) + range(from, image.get_width()):
			var here := Vector2i(x, y)
			if image.get_pixelv(here).a < 0.5:
				continue
			looked_at += 1
			if image.get_pixelv(here + Vector2i.DOWN).a >= 0.5 and at.get(here) != at.get(here + Vector2i.DOWN):
				through.append(here)
	t.check(looked_at > 0 and through.is_empty(), "the cones, the bag, the heap and the pieces of the road are whole where she comes up to them (%s)" % [through])
