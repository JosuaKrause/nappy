extends RefCounted
## `ThoughtBubble`: the frame, then every layer of the picture it is handed and the sign beside it, laid
## through a drawer that records what it is told (`SceneryDrawer`, the seam the game hands it
## through), and nothing once it is down. A picture alone is fitted into the middle of the cloud's paper
## and a picture with a sign beside it into a narrower box, by one scale for all its layers, never above
## 1; a picture too wide for the least scale is cut to its middle (the source rectangle the drawer is
## given), one too tall for it is laid whole. A sign is laid at its own size in a seat beside the picture, the pair centred on the paper.
## The pictures are plain textures of the sizes the cases name: which in-game picture and sign each
## hint shows is `HintPictures`' and `HintSigns`' suites; the frame and the signs are the baked `ui`
## page's (`AtlasLibrary`).

## A drawer that records the textures it is told to lay, the rects it lays them in and the part of
## each it lays.
class _Recorder extends SceneryDrawer:
	var _laid: Array[Texture2D] = []
	var _rects: Array[Rect2] = []
	var _sources: Array[Rect2] = []
	var _tints: Array[Color] = []
	var _turns: Array[int] = []

	func turns() -> Array[int]:
		return _turns

	func laid() -> Array[Texture2D]:
		return _laid

	func rects() -> Array[Rect2]:
		return _rects

	func sources() -> Array[Rect2]:
		return _sources

	func tints() -> Array[Color]:
		return _tints

	func forget() -> void:
		_laid.clear()
		_rects.clear()
		_sources.clear()
		_tints.clear()
		_turns.clear()

	## Overrides SceneryDrawer.draw.
	func draw(_canvas: CanvasItem, texture: Texture2D, rect: Rect2, source: Rect2,
			tint := Color.WHITE, quarter_turns := 0) -> void:
		_turns.append(quarter_turns)
		_tints.append(tint)
		_laid.append(texture)
		_rects.append(rect)
		_sources.append(source)

func run(t: TestRunner) -> void:
	var atlas := AtlasLibrary.new()
	var recorder := _Recorder.new()
	var bubble := ThoughtBubble.new()
	bubble.name = "ThoughtBubble"
	bubble.use_atlas(atlas)
	bubble.draw_through(recorder)
	t.add_child(bubble)
	var frame := atlas.region(ThoughtBubble.FRAME)
	await _test_the_frame_comes_first_then_every_layer_inside_the_paper(t, bubble, recorder, frame)
	await _test_one_scale_for_every_layer_never_above_one(t, bubble, recorder)
	await _test_a_picture_too_wide_is_cut_to_its_middle(t, bubble, recorder)
	await _test_a_picture_too_tall_for_the_least_scale_is_laid_whole(t, bubble, recorder)
	await _test_a_layer_is_laid_in_its_tint(t, bubble, recorder)
	await _test_a_picture_alone_stands_in_the_middle_of_the_paper(t, bubble, recorder)
	await _test_a_sign_stands_beside_the_picture_at_its_own_size(t, bubble, recorder, atlas)
	await _test_a_wide_picture_beside_a_sign_is_cut_and_the_pair_still_fits(t, bubble, recorder)
	await _test_an_arrow_is_turned_to_point_and_stands_on_the_side_it_points(t, bubble, recorder, atlas)
	await _test_a_move_is_laid_on_the_picture_at_its_middle(t, bubble, recorder, atlas)
	await _test_the_seat_is_as_wide_as_the_sign_laid_in_it_never_under_the_least(t, bubble, recorder, atlas)
	await _test_the_same_picture_and_sign_again_lays_nothing(t, bubble, recorder)
	await _test_a_bubble_taken_down_lays_nothing(t, bubble, recorder)
	await _test_a_bubble_fades_by_its_share_and_a_put_up_makes_it_whole(t, bubble, recorder)
	bubble.free()

func _texture(size: Vector2) -> Texture2D:
	var texture := PlaceholderTexture2D.new()
	texture.size = size
	return texture

## A box of the paper's middle in the bubble's own coordinates, a hair wider for the arithmetic of a fit.
func _box(size: Vector2) -> Rect2:
	var centre := Vector2(0.0, -ThoughtBubble.FOOT_HEIGHT) + ThoughtBubble.PAPER_CENTRE
	return Rect2(centre - size * 0.5, size).grow(0.001)

func _paper() -> Rect2:
	return _box(ThoughtBubble.PAPER)

## The box a picture is fitted in beside a sign whose seat is `seat` wide: what the paper leaves of the gap and the seat.
func _beside(seat: float) -> Vector2:
	return Vector2(ThoughtBubble.PAPER.x - ThoughtBubble.SIGN_GAP - seat, ThoughtBubble.PAPER.y)

func _show(t: TestRunner, bubble: ThoughtBubble, recorder: _Recorder, picture: HintPicture,
		beside := HintSign.new()) -> void:
	recorder.forget()
	bubble.put_up(picture, beside)
	await t.get_tree().process_frame

func _test_the_frame_comes_first_then_every_layer_inside_the_paper(t: TestRunner,
		bubble: ThoughtBubble, recorder: _Recorder, frame: Texture2D) -> void:
	var body := _texture(Vector2(62.0, 46.0))
	var wheels := _texture(Vector2(62.0, 46.0))
	var picture := HintPicture.new(Vector2(62.0, 46.0)).with_layer(body, Rect2(Vector2.ZERO,
			Vector2(62.0, 46.0))).with_layer(wheels, Rect2(Vector2.ZERO, Vector2(62.0, 46.0)))
	await _show(t, bubble, recorder, picture)
	var wanted: Array[Texture2D] = [frame, body, wheels]
	t.check(recorder.laid() == wanted, "the frame, then each layer back to front (%s)" % [recorder.laid()])
	var frame_rect := recorder.rects()[0]
	t.check(frame_rect.encloses(recorder.rects()[1]), "the picture stands inside the cloud")
	t.check(_paper().encloses(recorder.rects()[1]) and _paper().encloses(recorder.rects()[2]),
			"and inside its paper (%s)" % [recorder.rects()[1]])
	t.check(recorder.rects()[1].get_center().is_equal_approx(Vector2(0.0, -ThoughtBubble.FOOT_HEIGHT)
			+ ThoughtBubble.PAPER_CENTRE), "centred on the paper")
	t.check(recorder.sources()[1] == Rect2(), "a picture that fits is laid whole")

func _test_one_scale_for_every_layer_never_above_one(t: TestRunner, bubble: ThoughtBubble,
		recorder: _Recorder) -> void:
	var small := _texture(Vector2(10.0, 8.0))
	await _show(t, bubble, recorder, HintPicture.new(Vector2(10.0, 8.0)).with_layer(small,
			Rect2(Vector2.ZERO, Vector2(10.0, 8.0))))
	t.check(recorder.rects()[1].size == Vector2(10.0, 8.0), "a picture smaller than the paper is not enlarged")
	# Two layers of one picture: the same scale for both, each keeping its place.
	var crosswalk := _texture(Vector2(32.0, 32.0))
	var tall := HintPicture.new(Vector2(64.0, 64.0))
	tall.with_layer(crosswalk, Rect2(Vector2.ZERO, Vector2(32.0, 32.0)))
	tall.with_layer(crosswalk, Rect2(Vector2(32.0, 32.0), Vector2(32.0, 32.0)))
	await _show(t, bubble, recorder, tall)
	var first := recorder.rects()[1]
	var second := recorder.rects()[2]
	var fit := ThoughtBubble.PAPER.y / 64.0
	t.check(is_equal_approx(first.size.x, 32.0 * fit) and first.size == second.size,
			"every layer of a picture is scaled alike (%s, %s)" % [first.size, second.size])
	t.check(is_equal_approx(second.position.x - first.position.x, 32.0 * fit)
			and is_equal_approx(second.position.y - first.position.y, 32.0 * fit),
			"and keeps its place in the picture")
	t.check(_paper().encloses(first.merge(second)), "the whole picture fits the paper (%s)" % [first.merge(second)])
	t.check(recorder.sources()[1] == Rect2(), "a tall picture is made smaller, never cut")

func _test_a_picture_too_wide_is_cut_to_its_middle(t: TestRunner, bubble: ThoughtBubble,
		recorder: _Recorder) -> void:
	var scene := _texture(Vector2(200.0, 50.0))
	await _show(t, bubble, recorder, HintPicture.new(Vector2(200.0, 50.0)).with_layer(scene,
			Rect2(Vector2.ZERO, Vector2(200.0, 50.0))))
	var kept_width := ThoughtBubble.PICTURE_ALONE.x / ThoughtBubble.LEAST_SCALE
	t.check(recorder.sources()[1] == Rect2((200.0 - kept_width) * 0.5, 0.0, kept_width, 50.0),
			"a 200x50 scene lays its middle (%s)" % [recorder.sources()[1]])
	t.check(recorder.rects()[1].size.is_equal_approx(Vector2(kept_width, 50.0) * ThoughtBubble.LEAST_SCALE)
			and _box(ThoughtBubble.PICTURE_ALONE).encloses(recorder.rects()[1]),
			"at the least scale, inside the paper (%s)" % [recorder.rects()[1]])
	# A layer wholly outside the cut is not laid.
	var wide := HintPicture.new(Vector2(200.0, 50.0))
	wide.with_layer(scene, Rect2(Vector2.ZERO, Vector2(200.0, 50.0)))
	wide.with_layer(scene, Rect2(Vector2(0.0, 0.0), Vector2(20.0, 50.0)))
	await _show(t, bubble, recorder, wide)
	t.check(recorder.laid().size() == 2, "a layer outside the middle is not laid (%d)" % recorder.laid().size())

## **A picture whose height alone takes it under the least scale is laid whole**, alone and beside a sign: a vehicle at
## real size, which a cut would leave without its ends.
func _test_a_picture_too_tall_for_the_least_scale_is_laid_whole(t: TestRunner, bubble: ThoughtBubble,
		recorder: _Recorder) -> void:
	var truck := _texture(Vector2(150.0, 98.0))
	var picture := HintPicture.new(Vector2(150.0, 98.0)).with_layer(truck, Rect2(Vector2.ZERO, Vector2(150.0, 98.0)))
	for sign: HintSign in [HintSign.new(), HintSign.new(HintSign.NOISE)]:
		await _show(t, bubble, recorder, picture, sign)
		var laid := recorder.rects()[1]
		t.check(recorder.sources()[1] == Rect2(), "a 150x98 picture is laid whole (%s)" % [recorder.sources()[1]])
		t.check(is_equal_approx(laid.size.x / laid.size.y, 150.0 / 98.0) and _paper().encloses(laid),
				"in its own proportions, inside the paper (%s)" % [laid])

## **A layer is laid in the colour its picture gives it**, the frame and an untinted layer in white: a
## chalk mark is off-white in its art and the bubble lays it in ink.
func _test_a_layer_is_laid_in_its_tint(t: TestRunner, bubble: ThoughtBubble, recorder: _Recorder) -> void:
	var coat := _texture(Vector2(18.0, 38.0))
	var trim := _texture(Vector2(18.0, 38.0))
	var picture := HintPicture.new(Vector2(18.0, 38.0))
	picture.with_layer(coat, Rect2(Vector2.ZERO, Vector2(18.0, 38.0)), Color.CRIMSON)
	picture.with_layer(trim, Rect2(Vector2.ZERO, Vector2(18.0, 38.0)))
	await _show(t, bubble, recorder, picture)
	var wanted: Array[Color] = [Color.WHITE, Color.CRIMSON, Color.WHITE]
	t.check(recorder.tints() == wanted, "the frame and the trim in white, the coat in its own colour (%s)"
			% [recorder.tints()])

## **A picture alone is fitted in the paper's middle 34x20**, centred, so the pictures of a bubble with
## no sign keep their size when the paper is wider.
func _test_a_picture_alone_stands_in_the_middle_of_the_paper(t: TestRunner, bubble: ThoughtBubble,
		recorder: _Recorder) -> void:
	var scene := _texture(Vector2(80.0, 20.0))
	await _show(t, bubble, recorder, HintPicture.new(Vector2(80.0, 20.0)).with_layer(scene,
			Rect2(Vector2.ZERO, Vector2(80.0, 20.0))))
	var laid := recorder.rects()[1]
	t.check(_box(ThoughtBubble.PICTURE_ALONE).encloses(laid) and is_equal_approx(laid.size.x, 34.0),
			"an 80x20 picture is laid 34 wide, in the middle of the paper (%s)" % [laid])
	t.check(laid.get_center().is_equal_approx(_paper().get_center()), "centred on the paper")
	t.check(recorder.laid().size() == 2, "and nothing else is laid: the frame and the picture")

## **A sign is laid at its own size beside the picture**: the picture inside the narrower box, the sign
## in a seat two pixels from it, the pair centred on the paper and every part inside it.
func _test_a_sign_stands_beside_the_picture_at_its_own_size(t: TestRunner, bubble: ThoughtBubble,
		recorder: _Recorder, atlas: AtlasLibrary) -> void:
	var skip := _texture(Vector2(44.0, 28.0))
	var picture := HintPicture.new(Vector2(44.0, 28.0)).with_layer(skip, Rect2(Vector2.ZERO,
			Vector2(44.0, 28.0)))
	var sound := HintSign.new(HintSign.NOISE)
	await _show(t, bubble, recorder, picture, sound)
	var wanted: Array[Texture2D] = [atlas.region(ThoughtBubble.FRAME), skip, atlas.region(HintSign.NOISE)]
	t.check(recorder.laid() == wanted, "the frame, the picture, then the sign (%s)" % [recorder.laid()])
	var laid := recorder.rects()[1]
	var seen := recorder.rects()[2]
	t.check(laid.size.x <= _beside(ThoughtBubble.SIGN_SEAT).x + 0.001 and is_equal_approx(laid.size.x, 28.0)
			and laid.size.y <= _beside(ThoughtBubble.SIGN_SEAT).y,
			"a 44-wide picture is fitted 28 wide in the box beside a sign (%s)" % [laid])
	t.check(seen.size == atlas.region(HintSign.NOISE).get_size(),
			"the sign is laid at its own size, never scaled (%s)" % [seen.size])
	var seat_left := laid.end.x + ThoughtBubble.SIGN_GAP
	t.check(absf(seen.get_center().x - (seat_left + ThoughtBubble.SIGN_SEAT * 0.5)) <= 0.5,
			"in a seat two pixels from the picture, the sign in the seat's middle (%s)" % [seen])
	var pair := laid.merge(Rect2(Vector2(seat_left, laid.position.y),
			Vector2(ThoughtBubble.SIGN_SEAT, laid.size.y)))
	t.check(is_equal_approx(pair.get_center().x, _paper().get_center().x),
			"the picture and its seat are centred on the paper as a pair (%s)" % [pair])
	t.check(is_equal_approx(seen.get_center().y, _paper().get_center().y),
			"the sign stands at the paper's middle height")
	t.check(_paper().encloses(laid) and _paper().encloses(seen),
			"the picture and the sign are inside the paper")
	for region: StringName in [HintSign.QUESTION, HintSign.NOISE, HintSign.TURN]:
		var baked := atlas.region(region)
		t.check(baked != null and baked.get_size().x <= ThoughtBubble.SIGN_SEAT
				and baked.get_size().y <= ThoughtBubble.PAPER.y,
				"%s is a baked picture that fits the sign's seat at its own size" % region)
	var question := HintSign.new(HintSign.QUESTION)
	await _show(t, bubble, recorder, picture, question)
	t.check(recorder.laid()[2] == atlas.region(HintSign.QUESTION) and recorder.rects()[2].size
			== atlas.region(HintSign.QUESTION).get_size(), "another sign is its own picture at its own size")
	t.check(_paper().encloses(recorder.rects()[2]), "and inside the paper too")

## **A picture too wide for the least scale is cut to its middle in the narrower box too**, and the
## pair, at its widest, still lies inside the paper.
func _test_a_wide_picture_beside_a_sign_is_cut_and_the_pair_still_fits(t: TestRunner,
		bubble: ThoughtBubble, recorder: _Recorder) -> void:
	var scene := _texture(Vector2(200.0, 50.0))
	var picture := HintPicture.new(Vector2(200.0, 50.0)).with_layer(scene, Rect2(Vector2.ZERO,
			Vector2(200.0, 50.0)))
	await _show(t, bubble, recorder, picture, HintSign.new(HintSign.NOISE))
	var kept_width := _beside(ThoughtBubble.SIGN_SEAT).x / ThoughtBubble.LEAST_SCALE
	t.check(recorder.sources()[1] == Rect2((200.0 - kept_width) * 0.5, 0.0, kept_width, 50.0),
			"a 200x50 scene lays its middle, 70 wide (%s)" % [recorder.sources()[1]])
	t.check(_paper().encloses(recorder.rects()[1].merge(recorder.rects()[2])),
			"and the pair is inside the paper (%s, %s)" % [recorder.rects()[1], recorder.rects()[2]])
	t.check(recorder.rects()[2].position.x >= recorder.rects()[1].end.x + ThoughtBubble.SIGN_GAP - 0.5,
			"with the sign clear of the picture")

## **An arrow is one picture laid in quarter turns** (the drawer is told the turn), filling its seat
## turned as it fills it at rest, and an arrow that points left stands to the left of the picture, any
## other to its right, the pair centred on the paper either way.
func _test_an_arrow_is_turned_to_point_and_stands_on_the_side_it_points(t: TestRunner,
		bubble: ThoughtBubble, recorder: _Recorder, atlas: AtlasLibrary) -> void:
	var skip := _texture(Vector2(44.0, 28.0))
	var picture := HintPicture.new(Vector2(44.0, 28.0)).with_layer(skip, Rect2(Vector2.ZERO,
			Vector2(44.0, 28.0)))
	var seat := atlas.region(HintSign.TURN).get_size()
	await _show(t, bubble, recorder, picture, HintSign.new(HintSign.TURN, Vector2i.LEFT))
	t.check(recorder.laid()[2] == atlas.region(HintSign.TURN) and recorder.turns() == ([0, 0, 0] as Array[int]),
			"a U-turn arrow pointing left, as it is drawn, is laid unturned (%s)" % [recorder.turns()])
	t.check(recorder.rects()[2].get_center().x < recorder.rects()[1].get_center().x
			and recorder.rects()[2].end.x <= recorder.rects()[1].position.x - ThoughtBubble.SIGN_GAP + 0.5,
			"and stands to the left of the picture, a gap clear of it (%s, %s)" % [recorder.rects()[2], recorder.rects()[1]])
	var pair := recorder.rects()[1].merge(recorder.rects()[2])
	t.check(_paper().encloses(pair) and absf(pair.get_center().x - _paper().get_center().x)
			<= ThoughtBubble.SIGN_SEAT * 0.5, "the pair lies inside the paper, about its middle (%s)" % [pair])
	await _show(t, bubble, recorder, picture, HintSign.new(HintSign.TURN, Vector2i.RIGHT))
	t.check(recorder.turns()[2] == 2 and recorder.rects()[2].get_center().x > recorder.rects()[1].get_center().x,
			"pointing right it is turned a half turn and stands to the right of the picture")
	await _show(t, bubble, recorder, picture, HintSign.new(HintSign.TURN, Vector2i.UP))
	t.check(recorder.turns()[2] == 1 and recorder.rects()[2].get_center().x > recorder.rects()[1].get_center().x,
			"a U-turn arrow pointing up is turned one quarter turn and stands to the right")
	t.check(recorder.rects()[2].size == Vector2(seat.y, seat.x) and _paper().encloses(recorder.rects()[2]),
			"and fills its seat turned (%s), inside the paper" % [recorder.rects()[2]])
	await _show(t, bubble, recorder, picture, HintSign.new(HintSign.TURN, Vector2i.DOWN))
	t.check(recorder.turns()[2] == 3 and recorder.rects()[2].get_center().x > recorder.rects()[1].get_center().x,
			"a U-turn arrow pointing down is turned three quarter turns and stands to the right")

## **A move is laid on the picture, not beside it**: the picture is fitted as it is alone, and the sign
## is laid at its own size, turned as told, at the picture's middle.
func _test_a_move_is_laid_on_the_picture_at_its_middle(t: TestRunner, bubble: ThoughtBubble,
		recorder: _Recorder, atlas: AtlasLibrary) -> void:
	var street := _texture(Vector2(96.0, 80.0))
	var picture := HintPicture.new(Vector2(96.0, 80.0)).with_layer(street, Rect2(Vector2.ZERO,
			Vector2(96.0, 80.0)))
	var move := atlas.region(HintSign.MOVE)
	await _show(t, bubble, recorder, picture)
	var alone := recorder.rects()[1]
	await _show(t, bubble, recorder, picture, HintSign.new(HintSign.MOVE, Vector2i.RIGHT, true))
	t.check(recorder.laid()[2] == move and recorder.turns() == ([0, 0, 0] as Array[int]),
			"the slim arrow pointing right, as it is drawn, is laid unturned (%s)" % [recorder.turns()])
	t.check(recorder.rects()[1] == alone, "the picture is the size it is alone: the sign takes no seat")
	t.check(recorder.rects()[2].size == move.get_size()
			and recorder.rects()[2].get_center().distance_to(alone.get_center()) <= 0.5,
			"the sign is at its own size, at the picture's middle (%s on %s)" % [recorder.rects()[2], alone])
	t.check(alone.encloses(recorder.rects()[2]), "inside the picture")
	await _show(t, bubble, recorder, picture, HintSign.new(HintSign.MOVE, Vector2i.DOWN, true))
	t.check(recorder.turns()[2] == 1 and recorder.rects()[2].size == Vector2(move.get_size().y, move.get_size().x)
			and _paper().encloses(recorder.rects()[2]),
			"pointing down it is turned a quarter turn and fills its rectangle turned (%s)" % [recorder.rects()[2]])
	await _show(t, bubble, recorder, picture, HintSign.new(HintSign.MOVE, Vector2i.LEFT, true))
	t.check(recorder.turns()[2] == 2 and recorder.rects()[2].get_center().distance_to(alone.get_center()) <= 0.5,
			"pointing left it is turned a half turn and still lies at the middle, not to the left")

func _test_the_same_picture_and_sign_again_lays_nothing(t: TestRunner, bubble: ThoughtBubble,
		recorder: _Recorder) -> void:
	var texture := _texture(Vector2(10.0, 10.0))
	var picture := HintPicture.new(Vector2(10.0, 10.0)).with_layer(texture, Rect2(Vector2.ZERO,
			Vector2(10.0, 10.0)))
	var sound := HintSign.new(HintSign.NOISE)
	await _show(t, bubble, recorder, picture, sound)
	await _show(t, bubble, recorder, picture, sound)
	t.check(recorder.laid().is_empty(), "the same picture and sign again lays nothing")
	await _show(t, bubble, recorder, picture, HintSign.new(HintSign.QUESTION))
	t.check(recorder.laid().size() == 3, "a different sign over the same picture is laid again")

func _test_a_bubble_taken_down_lays_nothing(t: TestRunner, bubble: ThoughtBubble,
		recorder: _Recorder) -> void:
	recorder.forget()
	bubble.take_down()
	await t.get_tree().process_frame
	t.check(recorder.laid().is_empty(), "a bubble taken down lays nothing")

## **A bubble leaves by fading, not by a cut**: it is shown at the share it is told, whole cloud and what it
## holds together, laying nothing again for it; putting a bubble up makes it whole again.
func _test_a_bubble_fades_by_its_share_and_a_put_up_makes_it_whole(t: TestRunner, bubble: ThoughtBubble,
		recorder: _Recorder) -> void:
	var picture := HintPicture.new(Vector2(20.0, 20.0)).with_layer(_texture(Vector2(20.0, 20.0)),
			Rect2(Vector2.ZERO, Vector2(20.0, 20.0)))
	await _show(t, bubble, recorder, picture)
	t.check(is_equal_approx(bubble.modulate.a, 1.0), "a bubble put up is at its full strength")
	recorder.forget()
	bubble.fade_to(0.25)
	await t.get_tree().process_frame
	t.check(is_equal_approx(bubble.modulate.a, 0.25) and recorder.laid().is_empty(),
			"told to fade to a quarter it is shown at a quarter, and redraws nothing")
	bubble.fade_to(-1.0)
	t.check(is_equal_approx(bubble.modulate.a, 0.0), "a share below nothing is nothing")
	bubble.fade_to(0.5)
	await _show(t, bubble, recorder, picture)
	t.check(is_equal_approx(bubble.modulate.a, 1.0), "put up again, the same picture and sign, it is whole")
	bubble.take_down()

## **The seat is as wide as the sign laid in it, never under 14**: the slim arrow pointing sideways is 18 wide, so beside it
## the picture's box is the 24 the paper leaves, and a picture wider than six to five of that shrinks (a dog of 26 by 20 to 24
## by 18.5); stood up it is 8 wide and the seat stays 14, the box 28. The pair is centred on the paper and inside it either way
## round.
func _test_the_seat_is_as_wide_as_the_sign_laid_in_it_never_under_the_least(t: TestRunner, bubble: ThoughtBubble,
		recorder: _Recorder, atlas: AtlasLibrary) -> void:
	var dog := _texture(Vector2(26.0, 20.0))
	var picture := HintPicture.new(Vector2(26.0, 20.0)).with_layer(dog, Rect2(Vector2.ZERO, Vector2(26.0, 20.0)))
	var slim := atlas.region(HintSign.MOVE).get_size()
	t.check(slim.x > ThoughtBubble.SIGN_SEAT, "the slim arrow is wider than the least seat (%s)" % [slim])
	for direction: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT]:
		await _show(t, bubble, recorder, picture, HintSign.new(HintSign.MOVE, direction))
		var laid := recorder.rects()[1]
		var seen := recorder.rects()[2]
		t.check(seen.size == slim, "pointing %s the arrow is laid at its own size, never scaled (%s)" % [direction, seen.size])
		t.close_to(laid.size.x, _beside(slim.x).x, "beside it the dog is fitted into the 24 the paper leaves")
		t.close_to(laid.size.y, 20.0 * _beside(slim.x).x / 26.0, "and shrinks, aspect kept (%s)" % [laid.size])
		var pair := laid.merge(seen)
		t.check(_paper().encloses(pair) and is_equal_approx(pair.get_center().x, _paper().get_center().x),
				"the pair is inside the paper and centred on it (%s)" % [pair])
		t.close_to(absf(seen.get_center().x - laid.get_center().x), (laid.size.x + slim.x) * 0.5 + ThoughtBubble.SIGN_GAP,
				"a gap apart, on the side it points (%s)" % [direction])
		t.check((seen.get_center().x < laid.get_center().x) == (direction == Vector2i.LEFT), "to the left for left, to the right otherwise")
	for direction: Vector2i in [Vector2i.UP, Vector2i.DOWN]:
		await _show(t, bubble, recorder, picture, HintSign.new(HintSign.MOVE, direction))
		var laid := recorder.rects()[1]
		t.check(recorder.rects()[2].size == Vector2(slim.y, slim.x), "stood up (%s) it is 8 wide" % [direction])
		t.close_to(laid.size.x, 26.0, "and the seat stays the least, the dog laid whole in the 28 it leaves")
		t.check(_paper().encloses(laid.merge(recorder.rects()[2])), "the pair inside the paper")
