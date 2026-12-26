extends RefCounted
## `SeaWallSplash`, the water risen up the sea wall's face: over each of its cells it lays the wetted stone and over that the water, each in
## a strip that ends at the wall's foot, from the place in the harbor's picture that the strip has in the world, on a grid whose rows are
## not 32 px high and do not start on a whole number of them. Which cells a region stands a splash over is
## `tests/test_city_ground_water.gd`'s, the pictures are `tests/test_harbor_water.gd`'s, and what it looks like is judged by eye.

const RecordingSceneryDrawer := preload("res://tests/recording_scenery_drawer.gd")

func run(t: TestRunner) -> void:
	await _test_the_strips_lie_at_the_walls_foot(t)

func _test_the_strips_lie_at_the_walls_foot(t: TestRunner) -> void:
	var grid := TileGrid.new(TileAxis.new([40, 44] as Array[int]), TileAxis.new([36, 48] as Array[int]))
	# Row 3 is 48 px high and starts at 36 + 48 + 36 = 120, so the water begins at 168.
	var cells: Array[Vector2i] = [Vector2i(0, 3), Vector2i(1, 3)]
	var water := HarborWater.new(168.0)
	t.add_child(water)
	var drawer := RecordingSceneryDrawer.new()
	var splash := SeaWallSplash.new()
	splash.use_water(water)
	splash.draw_through(drawer)
	splash.configure(cells, grid)
	t.add_child(splash)
	await t.get_tree().process_frame
	var up := float(HarborWater.UP)
	var strips: Array[Rect2] = [Rect2(0.0, 168.0 - up, 40.0, up), Rect2(40.0, 168.0 - up, 44.0, up)]
	var shown := drawer.shown_on(splash)
	t.check(shown.size() == 4, "each cell has its stone and its water (%d)" % shown.size())
	for n in shown.size():
		var strip := strips[n / 2]
		t.check(shown[n].rect == strip, "a strip is as wide as its cell and ends at the wall's foot (%s)" % shown[n].rect)
		var row := float(HarborWater.STONE_ROW) if n % 2 == 0 else 0.0
		t.check(shown[n].source == Rect2(strip.position.x, row, strip.size.x, up),
				"it shows its own place in the picture, the water over the stone it wetted (%s)" % shown[n].source)
		t.check(shown[n].texture == water.picture(), "of the harbor's one picture")
	t.check(splash.material == water.laying(), "laid the way the pictures' colors are kept")
	splash.free()
	water.free()
