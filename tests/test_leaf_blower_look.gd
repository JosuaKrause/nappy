extends RefCounted
## The man with the leaf blower as he is drawn (`LeafBlowerLook`): the leaves that lie ahead of him, and
## the ground they need.

const DrawnEvent := preload("res://tests/drawn_event.gd")

func run(t: TestRunner) -> void:
	_test_his_leaves_lie_within_the_ground_his_row_says(t)
	await _test_his_leaves_lie_under_everybody(t)
	await _test_on_a_corner_they_lie_on_the_sidewalk_ahead(t)
	await _test_his_picture_goes_by_the_events_clock_alone(t)

## What the plan builder keeps on one kind of ground is what the pictures of the leaves cover.
func _test_his_leaves_lie_within_the_ground_his_row_says(t: TestRunner) -> void:
	var look := Shipped.rows().by_id("leaf_blower").look()
	t.check(look.has_ground_ahead(), "the row says that something lies ahead of him")
	for way: Vector2 in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]:
		var ground := look.ground_ahead(way)
		t.check(LeafBlowerLook.box().grow(2.0).encloses(ground), "%s: %s is inside what is drawn" % [way, ground])
		t.check(ground.get_center().dot(way) > 0.0, "and lies ahead of him")

## His leaves are a node of their own under whoever stands, since nobody's legs are hidden by what has no body.
func _test_his_leaves_lie_under_everybody(t: TestRunner) -> void:
	var instance := await DrawnEvent.stand(t, Shipped.rows().by_id("leaf_blower"), false)
	var heap := instance.get_node_or_null("Heap") as Node2D
	t.check(heap != null and heap.z_index < DrawLayer.Layer.ENTITIES - DrawLayer.Layer.GROUND, "his leaves lie under whoever stands")
	instance.queue_free()

## On a corner he stands on the middle of a tile and not of the sidewalk he faces along, so all of the leaves are laid as far
## aside as that is, and he is not.
func _test_on_a_corner_they_lie_on_the_sidewalk_ahead(t: TestRunner) -> void:
	var map := StreetMap.full()
	var at := map.tile_to_world(Lattices.game().box_origin(Vector2i.ONE * 2))
	var row := Shipped.rows().by_id("leaf_blower")
	var instance := await DrawnEvent.stand(t, row, false, null, map, at, Vector2.UP)
	var aside := BodyStance.of(map, row, at, Vector2.UP).aside_to_the_ground_ahead()
	t.check(aside.x > 0.0 and is_zero_approx(aside.y), "the middle of the sidewalk is beside him (%s)" % aside)
	var laid := {}
	for drawn in DrawnEvent.drawer_of(instance).draws:
		laid[str(drawn["picture"]).get_file().get_slice("_", 0)] = (drawn["rect"] as Rect2).position
	t.check(laid.get("heap") == aside - LeafBlowerLook.HEAP_AT, "the heap lies there (%s)" % [laid.get("heap")])
	t.check(laid.get("air") == aside - LeafBlowerLook.AIR_AT, "and what flies over it (%s)" % [laid.get("air")])
	t.check(laid.get("stand") == -LeafBlowerLook.MAN_AT, "and he stands on his own place (%s)" % [laid.get("stand")])
	instance.queue_free()

## A picture lasts as long as the event's clock says: frames drawn while it stands, a paused game's, show the same ones.
func _test_his_picture_goes_by_the_events_clock_alone(t: TestRunner) -> void:
	var instance := await DrawnEvent.stand(t, Shipped.rows().by_id("leaf_blower"), false)
	var draws := DrawnEvent.drawer_of(instance).draws
	var shown := func() -> String:
		var last := ""
		for drawn in draws:
			if str(drawn["picture"]).contains("/air_"):
				last = str(drawn["picture"])
		return last
	var first: String = shown.call()
	instance.queue_redraw()
	await DrawnEvent.frames(t)
	t.check(first != "" and shown.call() == first, "with the clock standing he is in the same picture (%s)" % first)
	instance.step(LeafBlowerLook.PICTURE_SECONDS * 1.01)
	instance.queue_redraw()
	await DrawnEvent.frames(t)
	t.check(shown.call() != first, "and in another once it has gone on by one (%s)" % shown.call())
	instance.queue_free()
