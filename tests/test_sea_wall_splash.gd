extends RefCounted
## `SeaWallSplash`, the water's white on the sea wall's face: its strips lie at the foot of the wall's cells, where
## the water begins, and its shader is told where the wall's row lies, on a grid whose rows are not 32 px high and do
## not start on a whole number of them. Which cells a region stands a splash over is
## `tests/test_city_ground_water.gd`'s, and what the shader makes of the water is judged by eye.

const RecordingSceneryDrawer := preload("res://tests/recording_scenery_drawer.gd")

func run(t: TestRunner) -> void:
	await _test_the_strips_lie_at_the_walls_foot(t)

func _test_the_strips_lie_at_the_walls_foot(t: TestRunner) -> void:
	var grid := TileGrid.new(TileAxis.new([40, 44] as Array[int]), TileAxis.new([36, 48] as Array[int]))
	# Row 3 is 48 px high and starts at 36 + 48 + 36 = 120, so the water begins at 168.
	var cells: Array[Vector2i] = [Vector2i(0, 3), Vector2i(1, 3)]
	var tile := SouthWaterTile.new()
	t.add_child(tile)
	var drawer := RecordingSceneryDrawer.new()
	var splash := SeaWallSplash.new()
	splash.use_tile(tile)
	splash.draw_through(drawer)
	splash.configure(cells, grid)
	t.add_child(splash)
	await t.get_tree().process_frame
	var strips: Array[Rect2] = []
	for draw in drawer.shown_on(splash):
		strips.append(draw.rect)
	var reach := SeaWallSplash.REACH
	t.check(strips == ([Rect2(0.0, 168.0 - reach, 40.0, reach), Rect2(40.0, 168.0 - reach, 44.0, reach)] as Array[Rect2]),
			"each cell's strip is as wide as the cell and ends at the wall's foot (%s)" % [strips])
	var shader := splash.material as ShaderMaterial
	t.check(is_equal_approx(float(shader.get_shader_parameter("row_top")), 120.0)
			and is_equal_approx(float(shader.get_shader_parameter("row_height")), 48.0),
			"and the shader is told the wall's row, whose foot the water is read at")
	splash.free()
	tile.free()
