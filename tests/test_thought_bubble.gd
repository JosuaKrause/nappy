extends RefCounted
## `ThoughtBubble`: the frame, then every layer of the picture it is handed, laid through a drawer
## that records what it is told (`SceneryDrawer`, the seam the game hands it through), and nothing
## once it is down. A picture is fitted into the cloud's paper by one scale for all its layers, never
## above 1, and a picture too wide for the least scale is cut to its middle (the source rectangle
## the drawer is given). The pictures are plain textures of the sizes the cases name: which in-game
## picture each hint shows is `HintPictures`'s suite; the frame is the baked `ui` page's
## (`AtlasLibrary`).

## A drawer that records the textures it is told to lay, the rects it lays them in and the part of
## each it lays.
class _Recorder extends SceneryDrawer:
	var _laid: Array[Texture2D] = []
	var _rects: Array[Rect2] = []
	var _sources: Array[Rect2] = []
	var _tints: Array[Color] = []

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

	## Overrides SceneryDrawer.draw.
	func draw(_canvas: CanvasItem, texture: Texture2D, rect: Rect2, source: Rect2,
			tint := Color.WHITE) -> void:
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
	await _test_a_layer_is_laid_in_its_tint(t, bubble, recorder)
	await _test_a_bubble_taken_down_lays_nothing(t, bubble, recorder)
	bubble.free()

func _texture(size: Vector2) -> Texture2D:
	var texture := PlaceholderTexture2D.new()
	texture.size = size
	return texture

## The paper box in the bubble's own coordinates, a hair wider for the arithmetic of a fit.
func _paper() -> Rect2:
	var centre := Vector2(0.0, -ThoughtBubble.FOOT_HEIGHT) + ThoughtBubble.PAPER_CENTRE
	return Rect2(centre - ThoughtBubble.PAPER * 0.5, ThoughtBubble.PAPER).grow(0.001)

func _show(t: TestRunner, bubble: ThoughtBubble, recorder: _Recorder, picture: HintPicture) -> void:
	recorder.forget()
	bubble.put_up(picture)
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
	var kept_width := ThoughtBubble.PAPER.x / ThoughtBubble.LEAST_SCALE
	t.check(recorder.sources()[1] == Rect2((200.0 - kept_width) * 0.5, 0.0, kept_width, 50.0),
			"a 200x50 scene lays its middle (%s)" % [recorder.sources()[1]])
	t.check(recorder.rects()[1].size.is_equal_approx(Vector2(kept_width, 50.0) * ThoughtBubble.LEAST_SCALE)
			and _paper().encloses(recorder.rects()[1]),
			"at the least scale, inside the paper (%s)" % [recorder.rects()[1]])
	# A layer wholly outside the cut is not laid.
	var wide := HintPicture.new(Vector2(200.0, 50.0))
	wide.with_layer(scene, Rect2(Vector2.ZERO, Vector2(200.0, 50.0)))
	wide.with_layer(scene, Rect2(Vector2(0.0, 0.0), Vector2(20.0, 50.0)))
	await _show(t, bubble, recorder, wide)
	t.check(recorder.laid().size() == 2, "a layer outside the middle is not laid (%d)" % recorder.laid().size())

## **A layer is laid in the colour its picture gives it**, the frame and an untinted layer in white: a
## crowd body's coat is white in its art and the street draws it in the walker's own colour.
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

func _test_a_bubble_taken_down_lays_nothing(t: TestRunner, bubble: ThoughtBubble,
		recorder: _Recorder) -> void:
	recorder.forget()
	bubble.take_down()
	await t.get_tree().process_frame
	t.check(recorder.laid().is_empty(), "a bubble taken down lays nothing")
