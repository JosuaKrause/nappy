extends RefCounted
## A rim sits behind the pictures it outlines.
##
## The crash's cars are drawn on a slice of its picture (`SpreadLook.Slice`), and its rim is an
## `EntityHalo` behind that slice. Whether the pair *reads* is a screenshot's question; what is held
## here is the order, which nothing else would notice changing.

const EastWestStreet = preload("res://tests/east_west_street.gd")
const RecordingEventDrawer := preload("res://tests/recording_event_drawer.gd")

func run(t: TestRunner) -> void:
	await _test_the_crashs_rim_is_behind_its_cars(t)
	await _test_the_rim_is_given_back_when_the_slices_go(t)

## The rim of the crash traces its cars, from behind the slice they are drawn on.
func _test_the_crashs_rim_is_behind_its_cars(t: TestRunner) -> void:
	var atlas := AtlasLibrary.new()
	atlas.acquire(CarCrash.PAGE)
	for vertical: bool in [false, true]:
		var instance := EventInstance.new()
		var drawer := RecordingEventDrawer.new(atlas)
		instance.setup(Shipped.rows().by_id("car_accident"), Vector2.ZERO, PackedVector2Array(), Vector2.RIGHT,
				EventSurroundings.new().reading(Shipped.rows()) \
					.on(EastWestStreet.new() if vertical else WorldMap.open_ground()) \
					.drawn_from(atlas).drawing_through(drawer))
		t.add_child(instance)
		for i in 3:
			await t.get_tree().process_frame
		instance.step(instance.telegraphs_for() + 0.01)
		instance.source().rim().set_strength(EntityHalo.MAX_ALPHA, Palette.HALO_STRONG)
		for i in 6:
			await t.get_tree().process_frame
		var rim := instance.rim()
		var cars := CarCrash.on(not vertical).picture()
		var holder := rim.get_parent() as SpreadLook.Slice
		t.check(holder != null and rim.show_behind_parent and _pictures_on(drawer, holder) == [cars],
				"the rim is behind the slice the cars are on (vertical %s)" % vertical)
		# The rim draws on its own `draw` signal, before the drawer counts the pass, so every time it was drawn is asked.
		var traced: Array[String] = []
		for entry in drawer.draws:
			if entry["canvas"] == rim:
				traced.append(String(entry["picture"]))
		t.check(not traced.is_empty() and traced.all(func(picture: String) -> bool: return picture == cars),
				"and traces the cars alone (%s)" % [traced])
		t.remove_child(instance)
		instance.free()
	atlas.release(CarCrash.PAGE)

func _pictures_on(drawer: RecordingEventDrawer, canvas: CanvasItem) -> Array[String]:
	var found: Array[String] = []
	for entry in drawer.shown_on(canvas):
		found.append(String(entry["picture"]))
	return found

## The rim stands behind a slice, so when the look lets go of its slices the instance gives
## the rim back on the spot (`SpreadLook.letting_go_of_the_slices`) rather than leaving it to be
## freed with its slice while the instance still holds it.
func _test_the_rim_is_given_back_when_the_slices_go(t: TestRunner) -> void:
	var atlas := AtlasLibrary.new()
	atlas.acquire(CarCrash.PAGE)
	var instance := EventInstance.new()
	instance.setup(Shipped.rows().by_id("car_accident"), Vector2.ZERO,
			PackedVector2Array(), Vector2.RIGHT,
			EventSurroundings.new().reading(Shipped.rows()).drawn_from(atlas) \
				.drawing_through(RecordingEventDrawer.new(atlas)))
	t.add_child(instance)
	await t.get_tree().process_frame
	instance.step(instance.telegraphs_for() + 0.01)
	instance.source().rim().set_strength(EntityHalo.MAX_ALPHA, Palette.HALO_STRONG)
	var rim := instance.rim()
	t.check(rim != null and rim.get_parent() is SpreadLook.Slice,
			"a pick builds the crash's rim behind a slice of it")
	t.remove_child(instance)
	t.check(instance.rim() == null and not is_instance_valid(rim),
			"leaving the tree lets go of the slices and gives the rim back; none is held")
	instance.free()
	atlas.release(CarCrash.PAGE)
