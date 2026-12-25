extends RefCounted
## The man with the leaf blower as he is drawn (`LeafBlowerLook`): himself and his machine, and nothing beside them.

const DrawnEvent := preload("res://tests/drawn_event.gd")

func run(t: TestRunner) -> void:
	await _test_he_and_his_machine_are_all_that_is_drawn(t)
	await _test_his_picture_goes_by_the_events_clock_alone(t)

## *(inbox #2809: "I think just remove the leaves and then it looks good".)* Whichever way he faces and wherever his sweep is.
func _test_he_and_his_machine_are_all_that_is_drawn(t: TestRunner) -> void:
	for way: Vector2 in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]:
		var instance := await DrawnEvent.stand(t, Shipped.rows().by_id("leaf_blower"), false, null, null, DrawnEvent.AT, way)
		var others := {}
		var his := 0
		for drawn in DrawnEvent.drawer_of(instance).draws:
			if str(drawn["picture"]).begins_with("illustrated/sweeper/stand_"):
				his += 1
				t.check((drawn["rect"] as Rect2).position == -LeafBlowerLook.MAN_AT, "%s: he stands on his own place" % way)
			else:
				others[drawn["picture"]] = true
		t.check(his > 0 and others.is_empty(), "%s: he is drawn, and nothing besides (%s)" % [way, others.keys()])
		instance.queue_free()

## A picture lasts as long as the event's clock says: frames drawn while it stands, a paused game's, show the same ones.
func _test_his_picture_goes_by_the_events_clock_alone(t: TestRunner) -> void:
	var instance := await DrawnEvent.stand(t, Shipped.rows().by_id("leaf_blower"), false)
	var draws := DrawnEvent.drawer_of(instance).draws
	var shown := func() -> String: return str(draws[-1]["picture"]) if not draws.is_empty() else ""
	var first: String = shown.call()
	instance.queue_redraw()
	await DrawnEvent.frames(t)
	t.check(first != "" and shown.call() == first, "with the clock standing he is in the same picture (%s)" % first)
	instance.step(LeafBlowerLook.PICTURE_SECONDS * 1.01)
	instance.queue_redraw()
	await DrawnEvent.frames(t)
	t.check(shown.call() != first, "and in another once it has gone on by one (%s)" % shown.call())
	instance.queue_free()
