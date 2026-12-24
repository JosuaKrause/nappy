extends RefCounted
## A rim sits behind the pictures it outlines.
##
## A burst main's visible scene is `EventScenery` layers, one behind each of its slices, and its rim
## is an `EntityHalo` behind the first slice; both draw behind their parent, and siblings that do
## are painted in tree order. A rim
## built after the scenery -- the only order a pick can produce, since the scenery is built when the
## instance is -- painted over the pictures it was meant to sit behind. The crash's cars are drawn on a slice
## itself, and its rim stands behind that one. Whether the pair *reads* is
## a screenshot's question; what is held here is the order, which nothing else would notice
## changing.

const EastWestStreet = preload("res://tests/east_west_street.gd")
const RecordingEventDrawer := preload("res://tests/recording_event_drawer.gd")

func run(t: TestRunner) -> void:
	await _test_the_rim_is_painted_before_the_scene(t)
	await _test_the_crashs_rim_is_behind_its_cars(t)
	await _test_the_rim_is_given_back_when_the_slices_go(t)

func _test_the_rim_is_painted_before_the_scene(t: TestRunner) -> void:
	var atlas := AtlasLibrary.new()
	atlas.acquire(&"events")
	for vertical: bool in [false, true]:
		# Down the screen on an east-west street, across it on open ground, as the street it
		# stands on decides.
		var ground: WorldMap = EastWestStreet.new() if vertical else WorldMap.open_ground()
		var instance := EventInstance.new()
		var drawer := RecordingEventDrawer.new(atlas)
		instance.setup(Shipped.rows().by_id("burst_water_main"), Vector2.ZERO,
				PackedVector2Array(), Vector2.RIGHT,
				EventSurroundings.new().reading(Shipped.rows()).on(ground) \
					.drawn_from(atlas) \
					.drawing_through(drawer))
		t.add_child(instance)
		# The slices are put in at the end of the first frame and their scenery drawn on the next.
		for i in 3:
			await t.get_tree().process_frame
		instance.step(instance.telegraphs_for() + 0.01)
		t.check(instance.runs_vertically() == vertical,
				"the main runs %s the screen on its street" % ("down" if vertical else "across"))
		var first := _first_slice(instance, drawer)
		var sceneries := _sceneries_on(first)
		t.check(not sceneries.is_empty(), "the main has its scenery (vertical %s)" % vertical)
		instance.source().rim().set_strength(EntityHalo.MAX_ALPHA,
				Palette.HALO_STRONG)
		var rim := instance.rim()
		t.check(rim != null, "a pick builds the main's rim (vertical %s)" % vertical)
		var scenery: EventScenery = sceneries[0]
		t.check(rim.get_parent() == scenery.get_parent(),
				"the rim and the first slice's scenery stand on the same slice")
		t.check(rim.show_behind_parent and scenery.show_behind_parent,
				"both are drawn behind the slice, so tree order is their painter order")
		t.check(rim.get_index() < scenery.get_index(),
				"the rim is painted before the pictures, so it is behind them (vertical %s)" % vertical)
		t.remove_child(instance)
		instance.free()
	atlas.release(&"events")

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

## The first slice `instance`'s picture is drawn in, as `drawer` saw it drawn: beside the instance
## in its parent (`EventInstance.add_beside_it()`).
static func _first_slice(instance: EventInstance,
		drawer: RecordingEventDrawer) -> SpreadLook.Slice:
	var slices := drawer.slices()
	if slices.is_empty() or slices[0].get_parent() != instance.get_parent():
		return null
	return slices[0]

## The visible scene's layers standing on `slice` (`EventScenery`), in tree order.
static func _sceneries_on(slice: SpreadLook.Slice) -> Array[EventScenery]:
	var found: Array[EventScenery] = []
	if slice == null:
		return found
	for child in slice.get_children():
		if child is EventScenery:
			found.append(child)
	return found
