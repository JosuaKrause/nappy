extends RefCounted
## What fills a sidewalk as it is drawn (`SidewalkFillingLook`): who is there is laid on it, and moves by the event's own
## clock, which a paused game does not move.

const DrawnEvent := preload("res://tests/drawn_event.gd")
const PEOPLE := "/people/"
const CREW := "/crew/"

func run(t: TestRunner) -> void:
	await _test_the_empty_place_is_drawn_first_and_everybody_on_it(t)
	await _test_everybody_holds_still_while_the_clock_stands(t)
	await _test_two_restaurants_are_not_in_step(t)
	await _test_a_dug_up_sidewalk_has_its_two_or_nobody(t)

func _row(filled_with: EventDef.Look) -> EventDef:
	for row: EventDef in Shipped.rows().all():
		if row.picture() == filled_with:
			return row
	return null

## The pictures it shows now, in the order they are laid.
func _shown(instance: EventInstance) -> Array[String]:
	var found: Array[String] = []
	for drawn in DrawnEvent.drawer_of(instance).shown_on(instance):
		if drawn["kind"] == &"paint":
			found.append(str(drawn["picture"]))
	return found

func _test_the_empty_place_is_drawn_first_and_everybody_on_it(t: TestRunner) -> void:
	for look: EventDef.Look in [EventDef.Look.CAFE, EventDef.Look.STALL]:
		var instance := await DrawnEvent.stand(t, _row(look), false)
		var shown := _shown(instance)
		var filling := SidewalkFilling.drawn_as(look)
		t.check(shown.size() > 1 and shown[0] in filling.pictures() and shown[0] != filling.icon(), "the place without them comes first (%s)" % [shown[0]])
		for after: String in shown.slice(1):
			t.check(after.contains(PEOPLE), "%s is laid on it" % after)
		instance.queue_free()

func _test_everybody_holds_still_while_the_clock_stands(t: TestRunner) -> void:
	for look: EventDef.Look in [EventDef.Look.CAFE, EventDef.Look.STALL]:
		var instance := await DrawnEvent.stand(t, _row(look), false)
		var first := _shown(instance)
		instance.queue_redraw()
		await DrawnEvent.frames(t)
		t.check(_shown(instance) == first, "with the clock standing everybody is in the same picture")
		var moved := {}
		for step in 80:
			instance.step(0.1)
			await t.get_tree().process_frame
			await t.get_tree().process_frame
			var now := _shown(instance)
			for n in first.size():
				if now[n] != first[n]:
					moved[n] = true
		t.check(moved.size() == first.size() - 1 and not moved.has(0), "and as it goes on everybody moves and the place does not (%d of %d)"
				% [moved.size(), first.size()])
		instance.queue_free()

func _test_two_restaurants_are_not_in_step(t: TestRunner) -> void:
	var row := _row(EventDef.Look.CAFE)
	var one := await DrawnEvent.stand(t, row, false)
	var other := await DrawnEvent.stand(t, row, false, null, null, DrawnEvent.AT + Vector2(0.0, 640.0))
	t.check(_shown(one) != _shown(other), "each is on a clock of its own")
	one.queue_free()
	other.queue_free()

func _test_a_dug_up_sidewalk_has_its_two_or_nobody(t: TestRunner) -> void:
	var row := _row(EventDef.Look.ROADWORKS)
	var with := {}
	for n in 12:
		var instance := await DrawnEvent.stand(t, row, false, null, null, DrawnEvent.AT + Vector2(64.0 * n, 0.0))
		var working := _shown(instance).filter(func(named: String) -> bool: return named.contains(CREW)).size()
		t.check(working == (2 if instance.picture_variant() == 1 else 0), "both work there or nobody (%d)" % working)
		with[working] = true
		instance.queue_free()
	t.check(with.size() == 2, "and both kinds of site were looked at")
