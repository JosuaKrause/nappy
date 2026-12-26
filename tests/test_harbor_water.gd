extends RefCounted
## `HarborWater`, the harbor's live water and its splash: which of its pictures are drawn on which frame, for which part of the wall, and
## that nothing is drawn while the player's view does not reach the water; that its waves come round along the wall without a seam; and that
## every value its shaders read is handed in. What the water looks like is judged by eye.

const FOOT := 1000.0
## A view of the player's size whose lower edge is well past the wall's foot, and one a street further north.
const AT_THE_WALL := Rect2(200.0, 766.0, 640.0, 360.0)
const NORTH_OF_IT := Rect2(200.0, 300.0, 640.0, 360.0)
const TICK := 1.0 / 60.0

func run(t: TestRunner) -> void:
	_test_nothing_is_drawn_out_of_view(t)
	_test_a_part_is_drawn_a_frame(t)
	_test_it_is_drawn_no_wider_than_the_view(t)
	_test_a_stretch_over_the_pictures_end_is_whole(t)
	_test_the_waves_come_round(t)
	_test_the_shaders_are_handed_what_they_read(t)
	_test_the_boot_is_given_every_shader(t)

## The pictures that have been told to be drawn since the last time this was asked, in the order they are drawn.
func _drawn(water: HarborWater) -> Array[String]:
	var drawn: Array[String] = []
	for view: SubViewport in water.get_children():
		if view.render_target_update_mode != SubViewport.UPDATE_DISABLED:
			drawn.append(String(view.name))
		# What the renderer does once it has drawn a picture that is to be drawn once.
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	return drawn

func _test_nothing_is_drawn_out_of_view(t: TestRunner) -> void:
	var water := HarborWater.new(FOOT)
	water.set_clock(0.0)
	t.check(_drawn(water).is_empty(), "before anybody has looked nothing is drawn")
	water.look(NORTH_OF_IT)
	for tick in 12:
		water.set_clock(1.0 + tick * TICK)
	t.check(_drawn(water).is_empty(), "a street north of the wall nothing is drawn")
	water.look(AT_THE_WALL)
	water.set_clock(2.0)
	t.check(_drawn(water).size() == water.get_child_count(), "the frame the view comes to the water draws all of it")
	water.look(NORTH_OF_IT)
	water.set_clock(3.0)
	t.check(_drawn(water).is_empty(), "and it stops as the view leaves")
	water.free()

func _test_a_part_is_drawn_a_frame(t: TestRunner) -> void:
	var water := HarborWater.new(FOOT)
	water.look(AT_THE_WALL)
	water.set_clock(5.0)
	_drawn(water)
	var most := 0
	var times: Dictionary[String, int] = {}
	for tick in 60:
		water.set_clock(5.0 + (tick + 1) * TICK)
		var drawn := _drawn(water)
		t.check(water.pictures_drawn() == drawn.size(), "it says how many it had drawn")
		most = maxi(most, drawn.size())
		for picture in drawn:
			times[picture] = times.get(picture, 0) + 1
	t.check(most < water.get_child_count(), "no frame draws the whole water (%d pictures at most)" % most)
	t.check(times.size() == water.get_child_count() and times.values().min() >= 19 and times.values().max() <= 20,
			"and each picture is drawn 20 times in a second of 60 frames (%s)" % times)
	_drawn(water)
	for tick in 5:
		water.set_clock(6.0)
	_drawn(water)
	water.set_clock(6.0)
	t.check(_drawn(water).is_empty(), "a clock that stands draws nothing more")
	water.free()

## The px of `picture` that are drawn, along the wall and up and down.
func _parts(water: HarborWater, picture: String) -> Array[Rect2]:
	var parts: Array[Rect2] = []
	var view := water.get_node(picture) as SubViewport
	for part: ColorRect in view.get_children():
		if part.visible:
			parts.append(Rect2(part.position, part.size).intersection(Rect2(Vector2.ZERO, Vector2(view.size))))
	return parts

func _test_it_is_drawn_no_wider_than_the_view(t: TestRunner) -> void:
	var water := HarborWater.new(FOOT)
	water.look(AT_THE_WALL)
	water.set_clock(0.0)
	var seen := water.region_for(Rect2(AT_THE_WALL.position.x, FOOT, AT_THE_WALL.size.x, AT_THE_WALL.end.y - FOOT))
	var parts := _parts(water, "Picture")
	t.check(parts.size() == 1 and parts[0].encloses(seen), "what the view shows is drawn (%s in %s)" % [seen, parts])
	t.check(parts[0].size.x < HarborWater.AROUND * 0.75 and parts[0].size.y < HarborWater.UP + HarborWater.DEEP,
			"and little more (%s)" % parts[0].size)
	water.look(Rect2(-5000.0, -5000.0, 10000.0, 10000.0))
	water.set_clock(1.0)
	t.check(not _parts(water, "Picture").is_empty(), "a view wider than the picture draws it whole")
	water.free()

func _test_a_stretch_over_the_pictures_end_is_whole(t: TestRunner) -> void:
	var water := HarborWater.new(FOOT)
	water.look(Rect2(HarborWater.AROUND - 100.0, AT_THE_WALL.position.y, 640.0, 360.0))
	water.set_clock(0.0)
	for picture: String in ["Picture", "Field", "Wall", "Foam", "Mark", "Stone"]:
		var share := float((water.get_node(picture) as SubViewport).size.x) / HarborWater.AROUND
		var parts := _parts(water, picture)
		t.check(parts.size() == 2 and parts.any(func(part: Rect2) -> bool: return part.end.x == HarborWater.AROUND * share)
				and parts.any(func(part: Rect2) -> bool: return part.position.x == 0.0 and part.end.x >= 540.0 * share),
				"%s is drawn up to its end and on from its start (%s)" % [picture, parts])
	water.free()

func _test_the_waves_come_round(t: TestRunner) -> void:
	t.check(HarborWaves.SHAPES.size() == HarborWaves.TURNS.size() and HarborWaves.SHAPES.size() == HarborWaves.PHASES.size()
			and not HarborWaves.SHAPES.is_empty(), "every wave has its shape, its pace and its start")
	for shape in HarborWaves.SHAPES:
		var times := shape.x * HarborWater.AROUND / TAU
		t.check(absf(times - roundf(times)) < 0.0001, "a whole number of each wave lies along the picture (%f)" % times)

## A value a shader does not declare is dropped without a word, and one never set is nothing, so that only a picture would show it.
func _test_the_shaders_are_handed_what_they_read(t: TestRunner) -> void:
	var water := HarborWater.new(FOOT)
	water.look(AT_THE_WALL)
	water.set_clock(1.0)
	var asked := 0
	for canvas: ColorRect in water.find_children("*", "ColorRect", true, false):
		var drawing := canvas.material as ShaderMaterial
		for uniform: Dictionary in drawing.shader.get_shader_uniform_list():
			var named: String = uniform["name"]
			asked += 1
			t.check(drawing.get_shader_parameter(named) != null,
					"%s is handed the %s it reads" % [drawing.shader.resource_path.get_file(), named])
	t.check(asked > 0, "the shaders' values can be listed (%d)" % asked)
	water.free()

## A shader left out would be compiled as she comes to the shore, and stop the game there.
func _test_the_boot_is_given_every_shader(t: TestRunner) -> void:
	var water := HarborWater.new(FOOT)
	var warmed: Array[Shader] = []
	for warm in HarborWater.warm_materials():
		warmed.append(warm.shader)
	for canvas: ColorRect in water.find_children("*", "ColorRect", true, false):
		var shader := (canvas.material as ShaderMaterial).shader
		t.check(warmed.has(shader), "the boot warms %s" % shader.resource_path.get_file())
	water.free()
