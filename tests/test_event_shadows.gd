extends RefCounted
## What an event's shadow is, as its look puts it down: the level ovals of what it draws on its own
## canvas are cast to a shadow node (`GroundShadow`) built through the drawer, one per figure of a
## row's body and per wheel pair of a vehicle, and a shape no oval is (a barrier's capsule or
## rectangle) stays a polygon its look fills. Which pictures a look draws is
## `tests/test_event_views.gd`'s, and how the node draws its ovals is `tests/test_ground_shadow.gd`'s;
## this suite hands each event a recording drawer, which builds a node that remembers what it was
## cast (`tests/recording_ground_shadow.gd`), lets real frames draw it and reads that.

const DrawnEvent := preload("res://tests/drawn_event.gd")
const RecordingGroundShadow := preload("res://tests/recording_ground_shadow.gd")

func run(t: TestRunner) -> void:
	await _test_a_figure_casts_the_oval_its_outline_traces(t)
	await _test_a_walker_and_the_dog_he_leads_cast_an_oval_each(t)
	await _test_a_police_car_casts_one_oval_per_wheel_pair(t)
	await _test_a_barrier_casts_no_oval_and_keeps_its_polygon(t)
	await _test_polygon_shadows_and_no_atlas_leave_an_event_no_node(t)

## An atlas with the pages an event is drawn from held, or null while one is not wanted.
func _atlas() -> AtlasLibrary:
	var atlas := AtlasLibrary.new()
	atlas.acquire(&"events")
	return atlas

func _shadow_of(instance: EventInstance) -> RecordingGroundShadow:
	return DrawnEvent.drawer_of(instance).shadow_of(instance) as RecordingGroundShadow

## The box round every outline.
func _bounds(outlines: Array[PackedVector2Array]) -> Rect2:
	var box := Rect2()
	var first := true
	for outline in outlines:
		for point in outline:
			box = Rect2(point, Vector2.ZERO) if first else box.expand(point)
			first = false
	return box

## **A figure's shadow is the one oval the debug view traces for it**: cast once per draw to its
## node, as large and where the polygon it replaces was, and cast again each time it is drawn.
func _test_a_figure_casts_the_oval_its_outline_traces(t: TestRunner) -> void:
	var atlas := _atlas()
	var instance := await DrawnEvent.stand(t, Shipped.rows().by_id("cat_dash"), false, atlas)
	var shadow := _shadow_of(instance)
	t.check(shadow != null, "a figure on its own canvas has a shadow node")
	if shadow != null:
		var traced := _bounds(instance.shadow_outlines(Vector2.ZERO))
		t.check(shadow.shown().size() == 1, "it casts one oval (%d)" % shadow.shown().size())
		if shadow.shown().size() == 1:
			var oval := shadow.shown()[0]
			t.check(oval.position.distance_to(traced.position) < 0.5
					and oval.size.distance_to(traced.size) < 0.5,
					"as large and where the polygon it replaces was (%s against %s)" % [oval, traced])
		t.check(shadow.casts() >= 1, "cast in the draw (%d)" % shadow.casts())
	instance.free()
	atlas.release(&"events")

## The dog walker draws two bodies, himself and the dog he leads, and so two shadows: the row's body
## shadow and a point shadow the look puts down for the dog. One draw casts both.
func _test_a_walker_and_the_dog_he_leads_cast_an_oval_each(t: TestRunner) -> void:
	var atlas := _atlas()
	var instance := await DrawnEvent.stand(t, Shipped.rows().by_id("dog_walker"), false, atlas)
	var shadow := _shadow_of(instance)
	t.check(shadow != null and shadow.shown().size() == 2,
			"he casts his own oval and the dog's (%d)" % [0 if shadow == null else shadow.shown().size()])
	instance.free()
	atlas.release(&"events")

## A vehicle's shadow lies under its wheels: two ovals, one per wheel pair, which are the two
## outlines the debug view traces.
func _test_a_police_car_casts_one_oval_per_wheel_pair(t: TestRunner) -> void:
	var atlas := _atlas()
	var instance := await DrawnEvent.stand(t, Shipped.rows().by_id("police_patrol"), false, atlas)
	var shadow := _shadow_of(instance)
	t.check(shadow != null and shadow.shown().size() == 2,
			"a car casts an oval per wheel pair (%d)" % [0 if shadow == null else shadow.shown().size()])
	t.check(shadow != null and shadow.shown().size() == instance.shadow_outlines(Vector2.ZERO).size(),
			"the ones the debug view traces")
	instance.free()
	atlas.release(&"events")

## A barrier's shadow is a capsule or a rectangle, which no picture on the page is: it casts no oval
## and its look fills the polygon, which the debug view traces.
func _test_a_barrier_casts_no_oval_and_keeps_its_polygon(t: TestRunner) -> void:
	var atlas := _atlas()
	var instance := await DrawnEvent.stand(t, Shipped.rows().by_id("barricade"), false, atlas)
	var shadow := _shadow_of(instance)
	t.check(shadow == null or shadow.shown().is_empty(), "a barricade casts no oval")
	t.check(not instance.shadow_outlines(Vector2.ZERO).is_empty(), "but has a shadow: a polygon")
	instance.free()
	atlas.release(&"events")

## `--polygon-shadows` and a drawer with no atlas give an event no shadow node: it fills its own.
func _test_polygon_shadows_and_no_atlas_leave_an_event_no_node(t: TestRunner) -> void:
	var atlas := _atlas()
	atlas.use_polygon_shadows(true)
	var polygons := await DrawnEvent.stand(t, Shipped.rows().by_id("cat_dash"), false, atlas)
	t.check(_shadow_of(polygons) == null, "drawn as polygons an event has no shadow node")
	polygons.free()
	atlas.release(&"events")
	var bare := await DrawnEvent.stand(t, Shipped.rows().by_id("cat_dash"), false, null)
	t.check(_shadow_of(bare) == null, "and so has one drawn through a drawer with no atlas")
	bare.free()
