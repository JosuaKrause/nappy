extends RefCounted
## `HarborWater`, the harbor's live water and its splash: that what the player's view shows of it is always drawn, at whatever pace the
## pictures come and however she moves; which of its pictures are drawn on which frame, and that none is while her view does not reach the
## water; that its waves come round along the wall without a seam; and that every value its shaders read is handed in. What the water looks
## like is judged by eye.

const FOOT := 1000.0
## A view of the player's size whose lower edge is well past the wall's foot, and one a street further north.
const AT_THE_WALL := Rect2(200.0, 766.0, 640.0, 360.0)
const NORTH_OF_IT := Rect2(200.0, 300.0, 640.0, 360.0)
const TICK := 1.0 / 60.0

func run(t: TestRunner) -> void:
	_test_no_water_is_missing_as_she_runs(t)
	_test_a_jump_and_a_pause_leave_none_missing(t)
	_test_nothing_is_drawn_out_of_view(t)
	_test_a_part_is_drawn_a_frame(t)
	_test_it_moves_on_a_slow_page(t)
	_test_it_is_drawn_little_wider_than_the_view(t)
	_test_a_stretch_over_the_pictures_end_is_whole(t)
	_test_the_waves_come_round(t)
	_test_the_shaders_are_handed_what_they_read(t)
	_test_the_boot_is_given_every_material(t)

## The pictures that have been told to be drawn since the last time this was asked, in the order they are drawn.
func _drawn(water: HarborWater) -> Array[String]:
	var drawn: Array[String] = []
	for view: SubViewport in water.get_children():
		if view.render_target_update_mode != SubViewport.UPDATE_DISABLED:
			drawn.append(String(view.name))
		# What the renderer does once it has drawn a picture that is to be drawn once.
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	return drawn

## The px of `picture` that the shader `named` is drawn on, along the wall and up and down.
func _parts(water: HarborWater, picture: String, named: String) -> Array[Rect2]:
	var parts: Array[Rect2] = []
	var view := water.get_node(picture) as SubViewport
	for part: ColorRect in view.get_children():
		if part.visible and part.name.begins_with(named):
			parts.append(Rect2(part.position, part.size).intersection(Rect2(Vector2.ZERO, Vector2(view.size))))
	return parts

## Whether every column and row of the water that `view` shows lies in `laid`, parts of the picture.
func _is_whole(water: HarborWater, laid: Array[Rect2], view: Rect2) -> bool:
	var deep := minf(view.end.y - FOOT, HarborWater.DEEP)
	if deep <= 0.0:
		return true
	for x: float in range(floori(view.position.x), ceili(view.end.x)):
		var seen := water.region_for(Rect2(x, FOOT, 1.0, deep))
		if not laid.any(func(part: Rect2) -> bool:
				return part.position.x <= seen.position.x and part.end.x >= seen.end.x and part.end.y >= seen.end.y):
			return false
	return true

## A frame's view moves on by what her run covers in the ticks the frame takes, of which the engine lets two pass at the most. What is laid
## is what the water's picture was last drawn over.
func _test_no_water_is_missing_as_she_runs(t: TestRunner) -> void:
	var ways: Dictionary[String, Array] = {
		"east": [AT_THE_WALL, Vector2.RIGHT], "west": [AT_THE_WALL, Vector2.LEFT],
		"south to the rail": [Rect2(200.0, 560.0, 640.0, 360.0), Vector2.DOWN],
	}
	for pictures: int in [10, 12, 15, 22, 30, 60]:
		for way: String in ways:
			var water := HarborWater.new(FOOT)
			var view: Rect2 = ways[way][0]
			var along: Vector2 = ways[way][1]
			var laid: Array[Rect2] = []
			var missing := 0
			var all_at_once := 0
			var frames := pictures * 2
			for frame in frames:
				# She stands, runs, and half way along a wall turns about.
				var turned := -1.0 if along.y == 0.0 and frame > frames / 2 else 1.0
				if frame > 2 and view.end.y < FOOT + 126.0 + along.x * along.x * 100.0:
					view.position += along * turned * Tuning.RUN_SPEED * minf(1.0 / pictures, 2.0 / Engine.physics_ticks_per_second)
				water.show_to(view, 1.0 + float(frame) / pictures)
				var drawn := _drawn(water)
				if drawn.has("Picture"):
					laid = _parts(water, "Picture", "Picture")
				all_at_once += int(drawn.size() == water.get_child_count())
				missing += int(not _is_whole(water, laid, view))
			t.check(missing == 0, "at %d pictures a second she runs %s and no sea is missing (in %d of %d)" % [pictures, way, missing, frames])
			t.check(all_at_once <= 3, "and it is ahead of her but as she sets out and turns (%d drawn whole)" % all_at_once)
			water.free()

func _test_a_jump_and_a_pause_leave_none_missing(t: TestRunner) -> void:
	var water := HarborWater.new(FOOT)
	water.show_to(AT_THE_WALL, 4.0)
	_drawn(water)
	var away := Rect2(AT_THE_WALL.position + Vector2(700.0, 40.0), AT_THE_WALL.size)
	water.show_to(away, 4.0)
	t.check(_drawn(water).size() == water.get_child_count() and _is_whole(water, _parts(water, "Picture", "Picture"), away),
			"a view that jumps while the clock stands has its water drawn at once")
	water.show_to(away, 4.0)
	t.check(_drawn(water).is_empty(), "and a view and a clock that stand draw nothing more")
	water.free()

func _test_nothing_is_drawn_out_of_view(t: TestRunner) -> void:
	var water := HarborWater.new(FOOT)
	for tick in 12:
		water.show_to(NORTH_OF_IT, 1.0 + tick * TICK)
	t.check(_drawn(water).is_empty(), "a street north of the wall nothing is drawn")
	water.show_to(AT_THE_WALL, 2.0)
	t.check(_drawn(water).size() == water.get_child_count(), "the frame the view comes to the water draws all of it")
	water.show_to(NORTH_OF_IT, 3.0)
	t.check(_drawn(water).is_empty() and water.pictures_drawn() == 0, "and it stops as the view leaves")
	water.free()

func _test_a_part_is_drawn_a_frame(t: TestRunner) -> void:
	var water := HarborWater.new(FOOT)
	water.show_to(AT_THE_WALL, 5.0)
	_drawn(water)
	var most := 0
	var times: Dictionary[String, int] = {}
	for tick in 60:
		water.show_to(AT_THE_WALL, 5.0 + (tick + 1) * TICK)
		var drawn := _drawn(water)
		t.check(water.pictures_drawn() == drawn.size(), "it says how many it had drawn")
		most = maxi(most, drawn.size())
		for picture in drawn:
			times[picture] = times.get(picture, 0) + 1
	t.check(most <= water.get_child_count() / 2, "no frame draws more than half the water (%d pictures at most)" % most)
	t.check(times.size() == water.get_child_count() and times.values().min() >= 19 and times.values().max() <= 20,
			"and each picture is drawn 20 times in a second of 60 frames (%s)" % times)
	water.free()

## A phone draws 22 to 33 pictures a second with cars about, and there the water has to move and not jerk.
func _test_it_moves_on_a_slow_page(t: TestRunner) -> void:
	for pictures: int in [22, 33]:
		var water := HarborWater.new(FOOT)
		var moments := 0
		for frame in pictures:
			water.show_to(AT_THE_WALL, 5.0 + float(frame) / pictures)
			moments += int(_drawn(water).has("Picture"))
		t.check(moments >= 10, "at %d pictures a second it shows 10 moments a second or more (%d)" % [pictures, moments])
		water.free()

func _test_it_is_drawn_little_wider_than_the_view(t: TestRunner) -> void:
	var water := HarborWater.new(FOOT)
	water.show_to(AT_THE_WALL, 0.0)
	var parts := _parts(water, "Picture", "Picture")
	t.check(parts.size() == 1 and _is_whole(water, parts, AT_THE_WALL), "what the view shows is drawn (%s)" % [parts])
	t.check(parts[0].size.x < HarborWater.AROUND * 0.6 and parts[0].size.y < HarborWater.UP + HarborWater.DEEP,
			"and little more (%s)" % parts[0].size)
	water.show_to(Rect2(-5000.0, -5000.0, 10000.0, 10000.0), 1.0)
	t.check(_is_whole(water, _parts(water, "Picture", "Picture"), Rect2(0.0, 0.0, HarborWater.AROUND, FOOT + HarborWater.DEEP)),
			"a view wider than the picture draws it whole")
	water.free()

func _test_a_stretch_over_the_pictures_end_is_whole(t: TestRunner) -> void:
	var water := HarborWater.new(FOOT)
	water.show_to(Rect2(HarborWater.AROUND - 100.0, AT_THE_WALL.position.y, 640.0, 360.0), 0.0)
	for named: String in HarborWater.SHADERS:
		var picture := HarborWater.DRAWN_IN[named].capitalize()
		var share := float((water.get_node(picture) as SubViewport).size.x) / HarborWater.AROUND
		var parts := _parts(water, picture, named.capitalize())
		t.check(parts.size() == 2 and parts.any(func(part: Rect2) -> bool: return part.end.x == HarborWater.AROUND * share)
				and parts.any(func(part: Rect2) -> bool: return part.position.x == 0.0 and part.end.x >= 540.0 * share),
				"%s is drawn up to its picture's end and on from its start (%s)" % [named, parts])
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
	water.show_to(AT_THE_WALL, 1.0)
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

## What is left out would be compiled as she comes to the shore, and stop the game there.
func _test_the_boot_is_given_every_material(t: TestRunner) -> void:
	var water := HarborWater.new(FOOT)
	var warmed: Array[Shader] = []
	var laid := false
	for warm in HarborWater.warm_materials():
		if warm is ShaderMaterial:
			warmed.append((warm as ShaderMaterial).shader)
		elif warm is CanvasItemMaterial:
			laid = laid or (warm as CanvasItemMaterial).blend_mode == (water.laying() as CanvasItemMaterial).blend_mode
	t.check(laid, "the boot warms what lays the pictures")
	for canvas: ColorRect in water.find_children("*", "ColorRect", true, false):
		var shader := (canvas.material as ShaderMaterial).shader
		t.check(warmed.has(shader), "the boot warms %s" % shader.resource_path.get_file())
	water.free()
