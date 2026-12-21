extends RefCounted
## `SeaWallWater`, the picture of the south water risen up the sea wall, as `SouthWaterTile` makes it for a wall's foot
## (`risen_from()`): it is drawn from the water's own cells, on its clock and while it is drawn; the record of its edge is drawn on
## each tick and reaches back far enough; it repeats where the
## tile does; and every value its shaders read is handed in. The tile is real, since what is held is that the
## two are one water. What the shaders make of it is judged by eye.

const FOOT := 168.0

func run(t: TestRunner) -> void:
	_test_it_is_the_waters_own_pattern(t)
	_test_it_follows_the_waters_clock_and_drawing(t)
	_test_its_record_is_drawn_on_a_tick(t)
	_test_its_record_reaches_back_far_enough(t)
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
## name the shader does not declare is dropped without a word.
func _test_it_is_the_waters_own_pattern(t: TestRunner) -> void:
	var tile := SouthWaterTile.new()
	tile.set_clock(3.0)
	var water := _drawings(tile)[0]
	var drawings := _drawings(tile.risen_from(FOOT))
	t.check(drawings.size() == 3, "the picture, the record of its edge and its present moment are drawn (%d)" % drawings.size())
	var shared := 0
	for drawing in drawings:
		for value in _values_of(drawing):
			if _values_of(water).has(value):
				shared += 1
				t.check(drawing.get_shader_parameter(value) == water.get_shader_parameter(value),
						"the risen water has the water's own %s" % value)
			else:
				t.check(drawing.get_shader_parameter(value) != null, "the shader is handed the %s it reads" % value)
	t.check(shared > 0, "they read the same cells (%d values)" % shared)
	tile.free()

func _test_it_follows_the_waters_clock_and_drawing(t: TestRunner) -> void:
	var tile := SouthWaterTile.new()
	tile.set_clock(7.5)
	tile.keep_drawing(true)
	var risen := tile.risen_from(FOOT)
	var record := risen.get_node("Edge") as SubViewport
	var now := risen.get_node("Now") as SubViewport
	t.check(_clocks(tile, 7.5) and _drawn_always(risen) and _drawn_always(now),
			"a picture made while the water moves starts on its clock, drawn")
	t.check(record.render_target_update_mode == SubViewport.UPDATE_ONCE, "and its record is drawn")
	tile.set_clock(9.0)
	t.check(_clocks(tile, 9.0), "the water's clock moves the picture and its edge with it")
	tile.keep_drawing(false)
	t.check(_not_drawn(risen) and _not_drawn(now) and _not_drawn(record), "and they are drawn only while the water is")
	tile.set_clock(11.0)
	t.check(_not_drawn(record), "a tick of the clock does not draw the record of water that is not drawn")
	tile.keep_drawing(true)
	t.check(record.render_target_update_mode == SubViewport.UPDATE_ONCE, "which is drawn as soon as the water is again")
	tile.free()

## The record holds the edge at the clock's ticks, so it is drawn again when one has passed and not before.
func _test_its_record_is_drawn_on_a_tick(t: TestRunner) -> void:
	var tile := SouthWaterTile.new()
	tile.keep_drawing(true)
	tile.set_clock(10.0 * SeaWallWater.STEP_BACK)
	var record := tile.risen_from(FOOT).get_node("Edge") as SubViewport
	# The engine turns a picture drawn once off by itself once it is; nothing is rendered here.
	record.render_target_update_mode = SubViewport.UPDATE_DISABLED
	tile.set_clock(10.5 * SeaWallWater.STEP_BACK)
	t.check(_not_drawn(record), "the record is left as it is between two ticks")
	tile.set_clock(11.0 * SeaWallWater.STEP_BACK)
	t.check(record.render_target_update_mode == SubViewport.UPDATE_ONCE, "and drawn again when one passes")
	tile.free()

## A splash and the wet stone are read off the record, so one that reached back less far would cut them short.
func _test_its_record_reaches_back_far_enough(t: TestRunner) -> void:
	var back := (SeaWallWater.MOMENTS - 2) * SeaWallWater.STEP_BACK
	t.check(back >= SeaWallWater.SPLASH_SECONDS + SeaWallWater.STEP_BACK, "a whole splash is in the record (%s s)" % back)
	t.check(back >= SeaWallWater.WET_SECONDS, "and the stone's drying")

func _clocks(tile: SouthWaterTile, seconds: float) -> bool:
	return _drawings(tile).all(func(drawing: ShaderMaterial) -> bool:
		return is_equal_approx(float(drawing.get_shader_parameter("elapsed")), seconds))

func _drawn_always(picture: SubViewport) -> bool:
	return picture.render_target_update_mode == SubViewport.UPDATE_ALWAYS

func _not_drawn(picture: SubViewport) -> bool:
	return picture.render_target_update_mode == SubViewport.UPDATE_DISABLED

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
		var length: Vector2 = drawing.get_shader_parameter("swell_length")
		var crests := Vector2(risen.size.x, risen.size.x) / length
		t.check(crests.is_equal_approx(crests.round()), "a whole number of each wave lies in it (%s)" % crests)
	tile.free()
