extends RefCounted
## `SeaWallWater`, the picture of the south water risen up the sea wall, as `SouthWaterTile` makes it for a wall's foot
## (`risen_from()`): it is drawn from the water's own cells, on its clock and while it is drawn; its records keep what they hold
## from frame to frame, and the stone's is told when the picture it reads was drawn; it repeats where the
## tile does; and every value its shaders read is handed in. The tile is real, since what is held is that the
## two are one water. What the shaders make of it is judged by eye.

const FOOT := 168.0

func run(t: TestRunner) -> void:
	_test_it_is_the_waters_own_pattern(t)
	_test_it_follows_the_waters_clock_and_drawing(t)
	_test_its_records_are_kept(t)
	_test_the_stone_is_told_when_water_was_drawn(t)
	_test_one_picture_for_feet_a_tile_apart(t)
	_test_its_swell_repeats_with_the_tile(t)

## Every drawing under `node`, a picture's or the tile's, by its material.
func _drawings(node: Node) -> Array[ShaderMaterial]:
	var found: Array[ShaderMaterial] = []
	for child in node.get_children():
		if child is ColorRect:
			found.append((child as ColorRect).material as ShaderMaterial)
		found.append_array(_drawings(child))
	return found

## The names of the values `drawing`'s shader reads.
func _values_of(drawing: ShaderMaterial) -> Array[String]:
	var names: Array[String] = []
	for uniform: Dictionary in drawing.shader.get_shader_uniform_list():
		var uniform_name: String = uniform["name"]
		names.append(uniform_name)
	return names

## A value the risen water's shaders share with the water's has to be the same in both, or the cells part at the
## waterline; one set for the water alone and left to a default here would be such a difference. A value under a
## name the shader does not declare is dropped without a word. The record of when no line lay at the edge is not handed
## itself, which its shader reads only for the other record it draws.
func _test_it_is_the_waters_own_pattern(t: TestRunner) -> void:
	var tile := SouthWaterTile.new()
	tile.set_clock(3.0)
	var water := _drawings(tile)[0]
	var drawings := _drawings(tile.risen_from(FOOT))
	t.check(drawings.size() > 1, "the picture and its records are drawn (%d)" % drawings.size())
	var shared := 0
	for drawing in drawings:
		for value in _values_of(drawing):
			if _values_of(water).has(value):
				shared += 1
				t.check(drawing.get_shader_parameter(value) == water.get_shader_parameter(value),
						"the risen water has the water's own %s" % value)
			elif value != "clear_record" or drawing.get_shader_parameter("coming"):
				t.check(drawing.get_shader_parameter(value) != null, "the shader is handed the %s it reads" % value)
	t.check(shared > 0, "they read the same cells (%d values)" % shared)
	tile.free()

func _test_it_follows_the_waters_clock_and_drawing(t: TestRunner) -> void:
	var tile := SouthWaterTile.new()
	tile.set_clock(7.5)
	tile.keep_drawing(true)
	var risen := tile.risen_from(FOOT)
	t.check(_records(risen).size() > 0 and _clocks(tile, 7.5) and _all_drawn(risen, SubViewport.UPDATE_ALWAYS),
			"a picture made while the water moves starts on its clock, drawn with its records")
	tile.set_clock(9.0)
	t.check(_clocks(tile, 9.0), "the water's clock moves the picture and its records with it")
	tile.keep_drawing(false)
	t.check(_all_drawn(risen, SubViewport.UPDATE_DISABLED), "and they are drawn only while the water is")
	tile.free()

## A moment a record holds has to outlast the frames in which nothing is written over it: cleared on every frame, no splash would
## last and no stone be wet. The present moment is written whole on every frame and keeps nothing.
func _test_its_records_are_kept(t: TestRunner) -> void:
	var tile := SouthWaterTile.new()
	var risen := tile.risen_from(FOOT)
	for record: String in ["Clear", "Touch", "Mark"]:
		var kept := risen.get_node(record) as SubViewport
		t.check(kept.render_target_clear_mode != SubViewport.CLEAR_MODE_ALWAYS, "%s is not cleared on every frame" % record)
	tile.free()

## The stone's record reads the picture of the frame before. After the water has not been drawn for a while that is an old
## picture, and stone it shows as covered must not count as covered now.
func _test_the_stone_is_told_when_water_was_drawn(t: TestRunner) -> void:
	var tile := SouthWaterTile.new()
	var risen := tile.risen_from(FOOT)
	var mark := _drawings(risen.get_node("Mark"))[0]
	tile.keep_drawing(true)
	tile.set_clock(1.0)
	tile.set_clock(1.25)
	t.check(is_equal_approx(float(mark.get_shader_parameter("drawn_at")), 1.0), "it is told the clock of the frame before")
	tile.keep_drawing(false)
	tile.set_clock(60.0)
	tile.keep_drawing(true)
	tile.set_clock(61.0)
	t.check(is_equal_approx(float(mark.get_shader_parameter("drawn_at")), 1.0), "after a stop, that of the last frame drawn")
	tile.set_clock(61.25)
	t.check(is_equal_approx(float(mark.get_shader_parameter("drawn_at")), 61.0), "till another is")
	tile.free()

## Every drawing that follows a clock is told `seconds`.
func _clocks(tile: SouthWaterTile, seconds: float) -> bool:
	return _drawings(tile).all(func(drawing: ShaderMaterial) -> bool:
		return not _values_of(drawing).has("elapsed") or is_equal_approx(float(drawing.get_shader_parameter("elapsed")), seconds))

func _records(risen: SeaWallWater) -> Array[Node]:
	return risen.find_children("*", "SubViewport", true, false)

func _all_drawn(risen: SeaWallWater, mode: SubViewport.UpdateMode) -> bool:
	return risen.render_target_update_mode == mode and _records(risen).all(func(record: SubViewport) -> bool:
		return record.render_target_update_mode == mode)

func _test_one_picture_for_feet_a_tile_apart(t: TestRunner) -> void:
	var tile := SouthWaterTile.new()
	var side := float(SouthWaterTile.side())
	t.check(tile.risen_from(FOOT) == tile.risen_from(FOOT + 3.0 * side),
			"walls whose feet cross the pattern at one place share a picture")
	t.check(tile.risen_from(FOOT) != tile.risen_from(FOOT + 32.0), "and any other foot has its own")
	tile.free()

## The picture is laid along the wall over and over, so whatever runs along it has to end where it began: a swell
## that did not would break the edge at every repeat.
func _test_its_swell_repeats_with_the_tile(t: TestRunner) -> void:
	var tile := SouthWaterTile.new()
	var risen := tile.risen_from(FOOT)
	t.check(risen.size.x == tile.size.x, "the picture is a repeat of the water wide")
	for drawing in _drawings(risen):
		if not _values_of(drawing).has("swell_length"):
			continue
		var length: Vector2 = drawing.get_shader_parameter("swell_length")
		var crests := Vector2(risen.size.x, risen.size.x) / length
		t.check(crests.is_equal_approx(crests.round()), "a whole number of each wave lies in it (%s)" % crests)
	tile.free()
