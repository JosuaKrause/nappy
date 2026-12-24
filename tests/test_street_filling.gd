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

func run(t: TestRunner) -> void:
	for runs_up: bool in [true, false]:
		for shown: StreetFilling.Picture in [StreetFilling.barrier(runs_up, true), StreetFilling.barrier(runs_up, false),
				StreetFilling.roadworks(runs_up)]:
			_test_the_pieces_are_the_picture(t, shown)
	for at_a: bool in [true, false]:
		_test_a_row_going_away_is_no_piece_longer_than_a_tile(t, StreetFilling.barrier(false, at_a))
		for piece in StreetFilling.barrier(false, at_a).pieces():
			_test_it_stands_at_its_feet(t, StreetFilling.barrier(false, at_a), piece)
	_test_what_lies_beside_the_trench_stands_and_the_trench_is_under_all(t)

func _image_of(shown: StreetFilling.Picture) -> Image:
	return Image.load_from_file(FOLDER + String(shown.picture()) + ".png")

## The ground of the canvas `piece` shows, the whole of `image` where it names no part.
func _part_of(piece: StreetFilling.Piece, image: Image) -> Rect2i:
	return Rect2i(piece.part()) if piece.part().has_area() else Rect2i(Vector2i.ZERO, image.get_size())

func _test_the_pieces_are_the_picture(t: TestRunner, shown: StreetFilling.Picture) -> void:
	var image := _image_of(shown)
	var pieces := shown.pieces()
	var lost := 0
	var twice := 0
	var drawn := 0
	for y in image.get_height():
		for x in image.get_width():
			if image.get_pixel(x, y).a == 0.0:
				continue
			drawn += 1
			var by := pieces.filter(func(piece: StreetFilling.Piece) -> bool:
				return _part_of(piece, image).has_point(Vector2i(x, y))).size()
			lost += 1 if by == 0 else 0
			twice += 1 if by > 1 else 0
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
	var part := _part_of(piece, image).intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	var used := image.get_region(part).get_used_rect()
	var lowest := part.position.y + used.end.y - shown.middle().y
	t.check(used.has_area() and absf(lowest - piece.foot()) <= NEAR_ITS_FEET,
			"%s: what is drawn at %s stands on its lowest pixel (%.0f, stands at %.0f)" % [shown.picture(), part, lowest, piece.foot()])

func _test_what_lies_beside_the_trench_stands_and_the_trench_is_under_all(t: TestRunner) -> void:
	var shown := StreetFilling.roadworks(false)
	var far_wall := shown.ground().position.y
	var standing := 0
	var lying := 0
	for piece in shown.pieces():
		if piece.part().end.x <= BEFORE_THE_TRENCH or piece.part().position.x >= BEHIND_THE_TRENCH:
			standing += 1
			_test_it_stands_at_its_feet(t, shown, piece)
		elif piece.foot() <= far_wall:
			lying += 1
	t.check(standing > 2 and lying > 0,
			"the cones and the heaps stand (%d pieces), the trench lies under whoever leans over it (%d)" % [standing, lying])
