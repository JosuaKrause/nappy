extends RefCounted
## The man with the leaf blower as he is drawn (`LeafBlowerLook`): himself with his machine and the air out of it, and nothing beside them.

const DrawnEvent := preload("res://tests/drawn_event.gd")
const MAN := "illustrated/sweeper/stand_"
const AIR := "illustrated/sweeper/air_"

func run(t: TestRunner) -> void:
	await _test_he_and_the_air_out_of_his_tube_are_all_that_is_drawn(t)
	await _test_the_air_goes_on_where_he_sweeps_back(t)
	await _test_his_picture_goes_by_the_events_clock_alone(t)

## *(inbox #2809: "I think just remove the leaves and then it looks good"; inbox #2825: "leaf blower we could add the air(?) coming out
## of the blower from before".)* Whichever way he faces, at every step of his sweep.
func _test_he_and_the_air_out_of_his_tube_are_all_that_is_drawn(t: TestRunner) -> void:
	for way: Vector2 in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]:
		var instance := await DrawnEvent.stand(t, Shipped.rows().by_id("leaf_blower"), false, null, null, DrawnEvent.AT, way)
		var others := {}
		var steps := {}
		var in_order := true
		var at_his_place := true
		for step in LeafBlowerLook.SWEEP:
			var man := -1
			var air := -1
			var shown := DrawnEvent.shown(instance)
			for n in shown.size():
				var picture := str(shown[n]["picture"])
				var at := (shown[n]["rect"] as Rect2).position
				if picture.begins_with(MAN):
					man = n
					at_his_place = at_his_place and at == -LeafBlowerLook.MAN_AT
				elif picture.begins_with(AIR):
					air = n
					steps[picture] = true
					at_his_place = at_his_place and at == -LeafBlowerLook.AIR_AT
				else:
					others[picture] = true
			in_order = in_order and man >= 0 and air >= 0 and (air < man) == (way == Vector2.UP)
			await _go_on(t, instance)
		t.check(others.is_empty(), "%s: he and the air are drawn, and nothing besides (%s)" % [way, others.keys()])
		t.check(at_his_place, "%s: both on his own place" % way)
		t.check(in_order, "%s: the air is behind him where he faces up the screen, and before him otherwise" % way)
		t.check(steps.size() == LeafBlowerLook.SWEEP, "%s: and has a picture for every step of a sweep (%d)" % [way, steps.size()])
		instance.queue_free()

## On the way back he is in the pictures of the way there, and the air is not, or it would go back into the tube.
func _test_the_air_goes_on_where_he_sweeps_back(t: TestRunner) -> void:
	var instance := await DrawnEvent.stand(t, Shipped.rows().by_id("leaf_blower"), false)
	var airs_of := {}
	for step in LeafBlowerLook.SWEEP:
		var man := ""
		var air := ""
		for drawn in DrawnEvent.shown(instance):
			var picture := str(drawn["picture"])
			man = picture if picture.begins_with(MAN) else man
			air = picture if picture.begins_with(AIR) else air
		airs_of.get_or_add(man, {})[air] = true
		await _go_on(t, instance)
	var twice := airs_of.values().filter(func(airs: Dictionary) -> bool: return airs.size() == 2)
	t.check(airs_of.size() == LeafBlowerLook.SWEEP / 2 + 1 and twice.size() == airs_of.size() - 2,
			"each of his pictures but the two at the ends of the sweep shows with two of the air (%d of %d)" % [twice.size(), airs_of.size()])
	instance.queue_free()

## One step of the sweep further, and drawn.
func _go_on(t: TestRunner, instance: EventInstance) -> void:
	instance.step(LeafBlowerLook.PICTURE_SECONDS)
	instance.queue_redraw()
	await DrawnEvent.frames(t)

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
