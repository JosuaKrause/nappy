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
	await _test_what_stands_is_sorted_by_where_it_ends_and_flat_water_lies_under_all(t, atlas)
	for page in PAGES:
		atlas.release(page)

## The nodes the water is on, from the top of the screen down: the flat water, and what stands.
func _nodes(event: EventInstance) -> Array[StreetLoopLook.Moving]:
	var found: Array[StreetLoopLook.Moving] = []
	for node in event.get_parent().get_children():
		if node is StreetLoopLook.Moving and not node.is_queued_for_deletion():
			found.append(node as StreetLoopLook.Moving)
	found.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.global_position.y < b.global_position.y)
	return found

## The one picture all its nodes show, or an empty text where they show none or not the same.
func _picture_on(event: EventInstance) -> String:
	var pictures := {}
	for node in _nodes(event):
		for drawn in DrawnEvent.drawer_of(event).shown_on(node):
			pictures[drawn.picture] = true
	return str(pictures.keys()[0]) if pictures.size() == 1 else ""

func _frames(t: TestRunner) -> void:
	for i in 3:
		await t.get_tree().process_frame

## It turns with the event's clock and with nothing else, so a paused game holds it still, whose events are not stepped.
func _test_its_pictures_follow_the_clock_of_the_event(t: TestRunner, atlas: AtlasLibrary) -> void:
	var under := Node2D.new()
	t.add_child(under)
	var event: EventInstance = await DrawnEvent.stand(under, Shipped.rows().by_id(ROW), false, atlas)
	var colors := atlas.material_of(StringName(_picture_on(event)))
	t.check(colors != null and _nodes(event).all(func(node: Node2D) -> bool: return node.material == colors),
			"its nodes wear what turns the numbers of its page into colors")
	var seen := {}
	var was := _picture_on(event)
	var round_of := event.stance().street_loop().pictures().size()
	for step in round_of:
		await _frames(t)
		t.check(_picture_on(event) == was, "with no time passing it stands still at picture %d" % step)
		event.step(StreetLoop.SECONDS_A_PICTURE)
		await _frames(t)
		t.check(_picture_on(event) != was, "one picture's time later it shows another")
		was = _picture_on(event)
		seen[was] = true
	t.check(seen.size() == round_of, "a round shows each picture once (%d of %d)" % [seen.size(), round_of])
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
	var round_of := here.stance().street_loop().pictures().size()
	for step in round_of:
		here.step(StreetLoop.SECONDS_A_PICTURE)
		there.step(StreetLoop.SECONDS_A_PICTURE)
		await _frames(t)
		apart += int(_picture_on(here) != _picture_on(there))
	t.check(apart == round_of, "two that began together never show the same picture (%d of %d)" % [apart, round_of])
	under.free()
	other.free()

## The ground it shuts is sorted by where it ends, and the flat water on either side of it from where the picture begins, so
## that she and a pole that stand in that water are drawn over it. The parts make up the whole picture, each px once.
func _test_what_stands_is_sorted_by_where_it_ends_and_flat_water_lies_under_all(t: TestRunner, atlas: AtlasLibrary) -> void:
	for vertical: bool in [false, true]:
		var under := Node2D.new()
		t.add_child(under)
		var event: EventInstance = await DrawnEvent.stand(under, Shipped.rows().by_id(ROW), vertical, atlas)
		var ground := event.stance().parked_ground()
		var nodes := _nodes(event)
		t.check(nodes.size() == 2, "it is on two nodes (%d)" % nodes.size())
		var flat := DrawnEvent.drawer_of(event).shown_on(nodes[0])
		var standing := DrawnEvent.drawer_of(event).shown_on(nodes[1])
		var whole := Rect2(nodes[0].global_position + (flat[0].rect as Rect2).position, (flat[0].rect as Rect2).size)
		t.check(is_equal_approx(nodes[0].global_position.y, whole.position.y), "the flat water is sorted at the top of the picture")
		t.check(nodes[1].global_position.y > event.body_position().y, "what stands is sorted below the middle of its ground")
		t.check(standing.size() == 1 and flat.size() == 2, "one part stands, and one lies flat on either side of it")
		var covered := 0.0
		for entry: Dictionary in standing + flat:
			var node: Node2D = entry.canvas
			var part := Rect2(node.global_position + (entry.band as Rect2).position, (entry.band as Rect2).size)
			covered += part.get_area()
			t.check(whole.encloses(part), "%s is a part of the picture" % part)
			var over := part.intersection(ground).get_area()
			t.check(over > 0.0 if node == nodes[1] else is_zero_approx(over),
					"only what stands is over the ground it shuts (%s on %s)" % [part, ground])
		t.check(is_equal_approx(covered, whole.get_area()), "the parts make up the whole picture")
		under.remove_child(event)
		await _frames(t)
		t.check(nodes.all(func(node: Variant) -> bool: return not is_instance_valid(node)), "they leave the street with their event")
		event.free()
		under.free()
