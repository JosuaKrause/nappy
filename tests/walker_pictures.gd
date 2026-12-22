extends RefCounted
## **Which pictures people are drawn with** (`WalkerFigure.draw_on()`), read by drawing them onto a
## canvas through a library that answers every name with an empty picture and remembers it. A helper,
## not a suite: the runner loads only `test_*.gd`.

## The names asked for by each of `figures` at every sector and at each of the first `frames` frames, all of
## them, those of standing still included, unless told fewer: one dictionary a figure, from `Vector2i(sector, frame)` to
## the names in the order they were drawn. Waits for a drawn frame.
static func of(t: TestRunner, figures: Array[WalkerFigure],
		frames := WalkerFigure.ALL_FRAMES) -> Array[Dictionary]:
	var canvas := Node2D.new()
	var asked: Array[StringName] = []
	var picture_of := func(name: StringName) -> AtlasTexture:
		asked.append(name)
		return AtlasTexture.new()
	var drawn: Array[Dictionary] = []
	canvas.draw.connect(func() -> void:
		if not drawn.is_empty():
			return
		for figure in figures:
			var names := {}
			for sector in 8:
				for frame in frames:
					asked.clear()
					figure.draw_on(canvas, picture_of, sector, frame, Color.WHITE)
					names[Vector2i(sector, frame)] = asked.duplicate()
			drawn.append(names))
	t.add_child(canvas)
	while drawn.is_empty():
		await t.get_tree().process_frame
	canvas.free()
	return drawn
