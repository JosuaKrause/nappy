extends RefCounted
## `StreetLoopLook`: how what shuts a street from house to house is drawn, on the row that stands so. The event is one
## stood by `tests/drawn_event.gd` with a recording drawer, since what is asked is which picture its node lays at which
## moment of the event's own clock; the atlas is real, as the node's material is the page's.

const DrawnEvent := preload("res://tests/drawn_event.gd")
const ROW := "burst_water_main"
const PAGES: Array[StringName] = [&"events", &"shadows", &"burst_water_main_across", &"burst_water_main_up",
	&"burst_water_main_paved_across", &"burst_water_main_paved_up", &"burst_water_main_shadow"]

func run(t: TestRunner) -> void:
	var atlas := AtlasLibrary.new()
	for page in PAGES:
		atlas.acquire(page)
	await _test_its_pictures_follow_the_clock_of_the_event(t, atlas)
	await _test_two_are_not_in_step(t, atlas)
	await _test_it_is_sorted_by_where_it_ends_and_leaves_with_the_event(t, atlas)
	for page in PAGES:
		atlas.release(page)

## The node the water is on.
func _moving(event: EventInstance) -> StreetLoopLook.Moving:
	for node in event.get_parent().get_children():
		if node is StreetLoopLook.Moving and not node.is_queued_for_deletion():
			return node as StreetLoopLook.Moving
	return null

func _picture_on(event: EventInstance) -> String:
	var shown := DrawnEvent.drawer_of(event).shown_on(_moving(event))
	return str(shown[0].picture) if shown.size() == 1 else ""

func _frames(t: TestRunner) -> void:
	for i in 3:
		await t.get_tree().process_frame

## It turns with the event's clock and with nothing else, so a paused game holds it still, whose events are not stepped.
func _test_its_pictures_follow_the_clock_of_the_event(t: TestRunner, atlas: AtlasLibrary) -> void:
	var under := Node2D.new()
	t.add_child(under)
	var event: EventInstance = await DrawnEvent.stand(under, Shipped.rows().by_id(ROW), false, atlas)
	t.check(_moving(event).material == atlas.material_of(StringName(_picture_on(event))) and _moving(event).material != null,
			"its node wears what turns the numbers of its page into colors")
	var seen := {}
	var was := _picture_on(event)
	for step in 24:
		await _frames(t)
		t.check(_picture_on(event) == was, "with no time passing it stands still at picture %d" % step)
		event.step(StreetLoop.SECONDS_A_PICTURE)
		await _frames(t)
		t.check(_picture_on(event) != was, "one picture's time later it shows another")
		was = _picture_on(event)
		seen[was] = true
	t.check(seen.size() == 24, "a round shows each picture once (%d)" % seen.size())
	under.free()

func _test_two_are_not_in_step(t: TestRunner, atlas: AtlasLibrary) -> void:
	var under := Node2D.new()
	t.add_child(under)
	var other := Node2D.new()
	t.add_child(other)
	var row := Shipped.rows().by_id(ROW)
	var here: EventInstance = await DrawnEvent.stand(under, row, false, atlas)
	var there: EventInstance = await DrawnEvent.stand(other, row, false, atlas, null, DrawnEvent.AT + Vector2(624.0, 0.0))
	var apart := 0
	for step in 24:
		here.step(StreetLoop.SECONDS_A_PICTURE)
		there.step(StreetLoop.SECONDS_A_PICTURE)
		await _frames(t)
		apart += int(_picture_on(here) != _picture_on(there))
	t.check(apart == 24, "two that began together never show the same picture (%d of 24)" % apart)
	under.free()
	other.free()

func _test_it_is_sorted_by_where_it_ends_and_leaves_with_the_event(t: TestRunner, atlas: AtlasLibrary) -> void:
	for vertical: bool in [false, true]:
		var under := Node2D.new()
		t.add_child(under)
		var event: EventInstance = await DrawnEvent.stand(under, Shipped.rows().by_id(ROW), vertical, atlas)
		var node := _moving(event)
		var rect: Rect2 = DrawnEvent.drawer_of(event).shown_on(node)[0].rect
		t.check(node.global_position.y > event.body_position().y, "it is sorted below the middle of its ground")
		t.check(Rect2(node.global_position + rect.position, rect.size).has_point(event.body_position()),
				"and its picture lies over the middle")
		under.remove_child(event)
		await _frames(t)
		t.check(not is_instance_valid(node), "it leaves the street with its event")
		event.free()
		under.free()
