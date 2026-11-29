extends RefCounted
## `ThoughtBubble`: the frame and the hint's icon are laid, in that order and nothing else (no
## arrow), through a drawer that records what it is told (`SceneryDrawer`, the seam the game hands
## it through), the icon inside the cloud's paper, and nothing once it is down. The pictures are the
## baked `ui` page's (`AtlasLibrary`), read by their regions.

## A drawer that records the textures it is told to lay and the rects it lays them in.
class _Recorder extends SceneryDrawer:
	var _laid: Array[Texture2D] = []
	var _rects: Array[Rect2] = []

	func laid() -> Array[Texture2D]:
		return _laid

	func rects() -> Array[Rect2]:
		return _rects

	func forget() -> void:
		_laid.clear()
		_rects.clear()

	## Overrides SceneryDrawer.draw.
	func draw(_canvas: CanvasItem, texture: Texture2D, rect: Rect2, _source: Rect2) -> void:
		_laid.append(texture)
		_rects.append(rect)

func run(t: TestRunner) -> void:
	var atlas := AtlasLibrary.new()
	var recorder := _Recorder.new()
	var bubble := ThoughtBubble.new()
	bubble.name = "ThoughtBubble"
	bubble.use_atlas(atlas)
	bubble.draw_through(recorder)
	t.add_child(bubble)
	var frame := atlas.region(ThoughtBubble.FRAME)
	for kind: HintKind.Kind in HintKind.Kind.values():
		recorder.forget()
		bubble.put_up(kind)
		await t.get_tree().process_frame
		var icon := atlas.region(HintKind.region_of(kind))
		var wanted: Array[Texture2D] = [frame, icon]
		t.check(recorder.laid() == wanted, "%s lays the frame and its icon, no arrow (%s)" % [
				HintKind.id_of(kind), recorder.laid()])
		var frame_rect := recorder.rects()[0]
		var icon_rect := recorder.rects()[1]
		t.check(frame_rect.encloses(icon_rect) and icon_rect.get_center().x == frame_rect.get_center().x,
				"%s's icon stands at the middle of the cloud" % HintKind.id_of(kind))
		bubble.take_down()
	recorder.forget()
	bubble.take_down()
	await t.get_tree().process_frame
	t.check(recorder.laid().is_empty(), "a bubble taken down lays nothing")
	bubble.free()
