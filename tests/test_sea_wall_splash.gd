extends RefCounted
## `SeaWallSplash`, the water risen up the sea wall's face: its strips lie at the foot of the wall's cells, where
## the water begins, and its shader reads the water risen from that foot, on a grid whose rows are not 32 px high and
## do not start on a whole number of them, and is handed every value it reads; and the materials it gives the boot to
## warm hold every shader the wall is drawn with. Which cells a region stands a splash
## over is `tests/test_city_ground_water.gd`'s, the picture of the risen water is
## `tests/test_sea_wall_water.gd`'s, and what it looks like is judged by eye.

const RecordingSceneryDrawer := preload("res://tests/recording_scenery_drawer.gd")

func run(t: TestRunner) -> void:
	await _test_the_strips_lie_at_the_walls_foot(t)
	_test_the_boot_is_given_every_shader_of_the_wall(t)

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
	var reach := SeaWallWater.REACH + SeaWallWater.SPLASH_MOST
	t.check(strips == ([Rect2(0.0, 168.0 - reach, 40.0, reach), Rect2(40.0, 168.0 - reach, 44.0, reach)] as Array[Rect2]),
			"each cell's strip is as wide as the cell and ends at the wall's foot (%s)" % [strips])
	var shader := splash.material as ShaderMaterial
	t.check(is_equal_approx(float(shader.get_shader_parameter("foot")), 168.0),
			"and the shader is told where the wall's foot is, which the risen water is laid from")
	t.check(shader.get_shader_parameter("wall_water") == tile.risen_from(168.0).get_texture(),
			"and reads the water risen from that foot")
	t.check(shader.get_shader_parameter("water") == tile.get_texture(), "drawn with the water's own tile")
	# A shader's value set under a name the shader does not declare is dropped without a word, and one never set
	# is nothing, so the water would be missing or in the wrong place and only a picture would show it.
	var declared: Array[String] = []
	for uniform: Dictionary in shader.shader.get_shader_uniform_list():
		var uniform_name: String = uniform["name"]
		declared.append(uniform_name)
	t.check(not declared.is_empty(), "the shader's values can be listed")
	for uniform_name in declared:
		t.check(shader.get_shader_parameter(uniform_name) != null,
				"the shader is handed the %s it reads" % uniform_name)
	splash.free()
	tile.free()

## A shader left out would be compiled where the wall is first stood, as she walks toward the shore, and stop the game there.
func _test_the_boot_is_given_every_shader_of_the_wall(t: TestRunner) -> void:
	var tile := SouthWaterTile.new()
	var splash := SeaWallSplash.new()
	var drawn: Array[Shader] = [(splash.material as ShaderMaterial).shader]
	for canvas: ColorRect in tile.risen_from(168.0).find_children("*", "ColorRect", true, false):
		drawn.append((canvas.material as ShaderMaterial).shader)
	var warmed: Array[Shader] = []
	for warm in SeaWallSplash.warm_materials():
		warmed.append(warm.shader)
	t.check(drawn.size() > 1, "the wall's pictures are drawn with shaders too (%d)" % drawn.size())
	for shader in drawn:
		t.check(warmed.has(shader), "the boot warms %s" % shader.resource_path.get_file())
	splash.free()
	tile.free()
