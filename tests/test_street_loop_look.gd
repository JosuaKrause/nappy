extends RefCounted
## `StreetLoopLook`: how what shuts a street from house to house is drawn, on the row that stands so. The event is one
## stood by `tests/drawn_event.gd` with a recording drawer, since what is asked is which picture its nodes lay at which
## moment of the event's own clock; the atlas is real, as the node's material is the page's.

const DrawnEvent := preload("res://tests/drawn_event.gd")
const EastWestStreet := preload("res://tests/east_west_street.gd")
const NorthSouthStreet := preload("res://tests/north_south_street.gd")
const ROW := "burst_water_main"
const FENCE := "works_fence"
const PAGES: Array[StringName] = [&"events", &"shadows", &"burst_water_main_across", &"burst_water_main_up",
	&"burst_water_main_paved_across", &"burst_water_main_paved_up", &"burst_water_main_still", &"works_fence"]

func run(t: TestRunner) -> void:
	var atlas := AtlasLibrary.new()
	for page in PAGES:
		atlas.acquire(page)
	await _test_its_pictures_follow_the_clock_of_the_event(t, atlas)
	await _test_two_are_not_in_step(t, atlas)
	await _test_she_passes_over_the_hole_and_between_the_rows_and_their_far_side(t, atlas)
	await _test_the_fence_stands_still_and_casts_its_shadow(t, atlas)
	for page in PAGES:
		atlas.release(page)

## The nodes its parts are on, in the order they are drawn where they are sorted alike.
func _nodes(event: EventInstance) -> Array[StreetLoopLook.Laid]:
	var found: Array[StreetLoopLook.Laid] = []
	for node in event.get_parent().get_children():
		if node is StreetLoopLook.Laid and not node.is_queued_for_deletion():
			found.append(node as StreetLoopLook.Laid)
	return found

func _pictures_on(event: EventInstance, node: Node2D) -> Array[String]:
	var found: Array[String] = []
	for drawn in DrawnEvent.drawer_of(event).shown_on(node):
		found.append(str(drawn.picture))
	return found

## The node of its water, the one that wears a page's colors.
func _water(event: EventInstance) -> StreetLoopLook.Laid:
	for node in _nodes(event):
		if node.material != null:
			return node
	return null

## The picture of its water that shows.
func _picture_on(event: EventInstance) -> String:
	return _pictures_on(event, _water(event))[0]

## `row_id` stood on a street that runs up the screen or across it.
func _stood_on(runs_up: bool, under: Node2D, row_id: String, atlas: AtlasLibrary) -> EventInstance:
	var street: WorldMap = NorthSouthStreet.new() if runs_up else EastWestStreet.new()
	return await DrawnEvent.stand(under, Shipped.rows().by_id(row_id), not runs_up, atlas, street)

func _frames(t: TestRunner) -> void:
	for i in 3:
		await t.get_tree().process_frame

## It turns with the event's clock and with nothing else, so a paused game holds it still, whose events are not stepped.
func _test_its_pictures_follow_the_clock_of_the_event(t: TestRunner, atlas: AtlasLibrary) -> void:
	var under := Node2D.new()
	t.add_child(under)
	var event: EventInstance = await DrawnEvent.stand(under, Shipped.rows().by_id(ROW), false, atlas)
	t.check(_water(event).material == atlas.material_of(StringName(_picture_on(event))),
			"its water wears what turns the numbers of its page into colors")
	var still: Array[Array] = []
	var pictures := {}
	for node in _nodes(event):
		if node != _water(event):
			still.append(_pictures_on(event, node))
			pictures[_pictures_on(event, node)[0]] = true
	t.check(pictures.size() == 3, "and what stands still is on nodes of its own (%s)" % [pictures.keys()])
	var round_of_it := roundi(event.stance().street_loop().lasts() / StreetLoop.SECONDS_A_PICTURE)
	var seen := {}
	var was := _picture_on(event)
	for step in round_of_it:
		await _frames(t)
		t.check(_picture_on(event) == was, "with no time passing it stands still at picture %d" % step)
		event.step(StreetLoop.SECONDS_A_PICTURE)
		await _frames(t)
		t.check(_picture_on(event) != was, "one picture's time later it shows another")
		was = _picture_on(event)
		seen[was] = true
	t.check(seen.size() == round_of_it, "a round shows each picture once (%d)" % seen.size())
	var after: Array[Array] = []
	for node in _nodes(event):
		if node != _water(event):
			after.append(_pictures_on(event, node))
	t.check(after == still, "and what stands still shows the same pictures as before")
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

## The middle of a sidewalk from the middle of its street, on a street running across.
const TO_A_SIDEWALK := 76.0

## What lies in the ground is sorted from where its picture begins, so she is never under it. On a street running up a row
## of barricades is sorted where it stands: she is behind the one below the hole and before the one above it. On one running
## across each trestle is: wherever she stands beside a row, what stands further away than her feet is drawn before her and what
## stands nearer after her.
func _test_she_passes_over_the_hole_and_between_the_rows_and_their_far_side(t: TestRunner, atlas: AtlasLibrary) -> void:
	for runs_up: bool in [false, true]:
		var under := Node2D.new()
		t.add_child(under)
		var event: EventInstance = await _stood_on(runs_up, under, ROW, atlas)
		var ground := event.stance().parked_ground()
		var nodes := _nodes(event)
		var pictures := {}
		for node in nodes:
			pictures[_pictures_on(event, node)[0]] = true
		t.check(pictures.size() == 4, "it is the hole, its water and two rows, each on nodes of its own (%s)" % [pictures.keys()])
		var middle := event.body_position().y
		for node in nodes:
			var laid := DrawnEvent.drawer_of(event).shown_on(node)
			var rect: Rect2 = laid[0].rect
			var box := Rect2(node.global_position + rect.position, rect.size)
			if node in nodes.slice(0, 2):
				t.check(is_equal_approx(node.global_position.y, box.position.y), "what lies in the ground is sorted at its picture's top")
				t.check(ground.encloses(box), "and lies on the ground it shuts (%s on %s)" % [box, ground])
			else:
				t.check(ground.grow(3.0).intersects(box), "a row stands at the ground's end")
		if runs_up:
			t.check(nodes[2].global_position.y < middle and nodes[2].global_position.y > ground.position.y, "one row stands above the hole")
			t.check(nodes[3].global_position.y > middle and nodes[3].global_position.y < ground.end.y, "and one below it")
		else:
			for feet: float in [middle - TO_A_SIDEWALK, middle + TO_A_SIDEWALK]:
				_the_rows_stand_round_her(t, event, nodes.slice(2), feet)
		under.remove_child(event)
		await _frames(t)
		t.check(nodes.all(func(node: Variant) -> bool: return not is_instance_valid(node)), "they leave the street with their event")
		event.free()
		under.free()

## The rows' `nodes` with her feet on the line `feet` across a street: what stands nearer than she does is drawn after her and what
## stands further away before her, by the last line each of them draws.
func _the_rows_stand_round_her(t: TestRunner, event: EventInstance, nodes: Array[StreetLoopLook.Laid], feet: float) -> void:
	var behind := 0
	var before := 0
	var wrong: Array[float] = []
	for node in nodes:
		var stands_on := -INF
		for drawn in DrawnEvent.drawer_of(event).shown_on(node):
			var band: Rect2 = drawn.band
			stands_on = maxf(stands_on, node.global_position.y + band.end.y)
		behind += int(stands_on <= feet)
		before += int(stands_on > feet)
		if (stands_on > feet) != (node.global_position.y > feet):
			wrong.append(stands_on)
	t.check(behind > 1 and before > 1, "a row stands on both sides of her at %.0f (%d further, %d nearer)" % [feet, behind, before])
	t.check(wrong.is_empty(), "and each part of it is over or under her by where it stands (%s are not)" % [wrong])

## The shadows an event casts, by the box of each picture.
func _shadows_of(event: EventInstance) -> int:
	var found := 0
	for child in event.get_children():
		if child is GroundShadow:
			found += (child as GroundShadow).outlines(event.global_position).size()
	return found

## The fence round street works has nothing that moves, so its clock draws nothing again, and it casts one shadow where the main casts none.
## On a street running across each of its posts is before or behind her by where it stands, and the works between them lie under her. On
## one running up it is one part, sorted nearer the camera than she can come from above and further from it than she can come from
## below: she is behind it on the one side and before it on the other.
func _test_the_fence_stands_still_and_casts_its_shadow(t: TestRunner, atlas: AtlasLibrary) -> void:
	for runs_up: bool in [false, true]:
		var under := Node2D.new()
		t.add_child(under)
		var main: EventInstance = await _stood_on(runs_up, under, ROW, atlas)
		t.check(_shadows_of(main) == 0, "the burst main casts no shadow")
		under.remove_child(main)
		main.free()
		await _frames(t)
		var event: EventInstance = await _stood_on(runs_up, under, FENCE, atlas)
		t.check(_shadows_of(event) == 1, "the fence casts one shadow (%d)" % _shadows_of(event))
		var nodes := _nodes(event)
		var drawn := DrawnEvent.drawer_of(event).draws.size()
		for step in 5:
			event.step(StreetLoop.SECONDS_A_PICTURE)
			await _frames(t)
		t.check(DrawnEvent.drawer_of(event).draws.size() == drawn, "a quarter second later nothing of it was drawn again")
		var middle := event.body_position().y
		t.check((nodes.size() == 1) == runs_up, "it is in pieces where it goes away from the camera and nowhere else (%d)" % nodes.size())
		if not runs_up:
			for feet: float in [middle - TO_A_SIDEWALK, middle + TO_A_SIDEWALK]:
				t.check(nodes[0].global_position.y < feet, "the works lie under her")
				_the_rows_stand_round_her(t, event, nodes.slice(1), feet)
		else:
			var stops_her := event.stance().parked_ground().grow(Tuning.PLAYER_BODY_RADIUS)
			var foot := nodes[0].global_position.y
			t.check(foot > stops_her.position.y, "she is behind it where it stops her from above (%.1f, she at %.1f)" % [foot, stops_her.position.y])
			t.check(foot < stops_her.end.y, "and before it where it stops her from below (%.1f, she at %.1f)" % [foot, stops_her.end.y])
		under.free()
