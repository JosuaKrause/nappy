extends RefCounted
## `RatLook`, the look of the rat that crosses the escape's basement: which of its pictures it shows, and where. What the rat
## does is the mouse's of the alleys (`EventCatalogue.building_rat()`), and is asked in `tests/test_interior.gd`.
##
## The event is a fake that answers which way it runs and how far it has gone, and the look is drawn over a real frame through a
## recording drawer.

const RecordingEventDrawer := preload("res://tests/recording_event_drawer.gd")

func run(t: TestRunner) -> void:
	await _test_it_is_drawn_the_way_it_runs(t)
	await _test_its_legs_go_with_the_ground_it_covers(t)

## In each of the eight ways it has a picture of its own, once, on the ground.
func _test_it_is_drawn_the_way_it_runs(t: TestRunner) -> void:
	var wrong: Array[String] = []
	for sector in 8:
		var shown := await _drawn(t, Vector2.from_angle(deg_to_rad(sector * 45.0)), 30.0)
		if shown.size() != 1 or not String(shown[0].picture).contains("rat_run_%s_" % GroundShadow.WAYS[sector]) \
				or not (shown[0].rect as Rect2).is_equal_approx(RatLook.BOX):
			wrong.append("%s: %s" % [GroundShadow.WAYS[sector], shown])
	t.check(wrong.is_empty(), "the rat faces the way it runs, with its feet on the ground (%s)" % [wrong])

## It stands still while it waits and goes through all its pictures as it runs, each for as much ground as the next.
func _test_its_legs_go_with_the_ground_it_covers(t: TestRunner) -> void:
	var seen := {}
	for ground in 24:
		for entry in await _drawn(t, Vector2.RIGHT, ground):
			seen[entry.picture] = int(seen.get(entry.picture, 0)) + 1
	t.check(seen.size() == 6 and seen.values().all(func(count: int) -> bool: return count == 4),
			"a bound is six pictures, four pixels each (%s)" % seen)

## What the rat shows when it goes toward `heading` and has covered `ground` px, its shadow left out.
func _drawn(t: TestRunner, heading: Vector2, ground: float) -> Array[Dictionary]:
	var event := FakeEvent.new()
	event.travelled = ground
	event.heading = heading
	var drawer := RecordingEventDrawer.new(AtlasLibrary.new())
	var look := event.look_for(Shipped.rows().building_rat(), drawer)
	look.stand_as(BodyStance.new(Shipped.rows().building_rat(), Vector2.ZERO, false, false, heading))
	var canvas := Node2D.new()
	canvas.draw.connect(func() -> void: look.draw_body(canvas))
	t.add_child(canvas)
	await t.get_tree().process_frame
	var shown: Array[Dictionary] = drawer.shown_on(canvas).filter(func(drawn: Dictionary) -> bool:
			return String(drawn.picture).contains("rat"))
	canvas.free()
	look.release_nodes()
	event.free()
	return shown
