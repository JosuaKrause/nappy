extends RefCounted
## The lamps a vehicle on a call is drawn with (`EventVehicleLook`): none while it is on no call, the ones of its own
## clock (`VehicleLamps.shining_at()`) while it is, each laid over its body in the picture of the way it heads; it is
## drawn again as they change and not between, nor while its clock stands. Which shine when is
## `tests/test_vehicle_lamps.gd`'s; that a live event is on a call is `tests/test_pursuer_on_foot.gd`'s.
##
## Asked of every row whose look has lamps, round a fake event (`FakeEvent`).

const RecordingEventDrawer := preload("res://tests/recording_event_drawer.gd")

## A canvas in the tree that the look's body is drawn on, since a fake event is never put there.
class BodyCanvas extends Node2D:
	var look: EventLook = null

	func _draw() -> void:
		look.draw_body(self)

func run(t: TestRunner) -> void:
	var asked := {}
	for def in CatalogueRows.every():
		if VehicleLamps.of(def.picture()) == null or asked.has(def.picture()):
			continue
		asked[def.picture()] = true
		await _test_it_lays_its_lamps_over_itself(t, def)
		_test_it_is_drawn_again_as_its_lamps_change(t, def)
	t.check(asked.size() == 2, "the police car and the fire engine have lamps (%d looks)" % asked.size())

static func _on_the_road(def: EventDef, sector: int) -> FakeEvent:
	var event := FakeEvent.new()
	event.heading = Vector2.from_angle(deg_to_rad(sector * 45.0))
	event.is_a_car = true
	event.travels = true
	event.shape = def.ground_shape()
	return event

## Heading each way: no more pictures than its own on no call; on one, a picture for each lamp that way shows, as
## bright as it shines, and each of them drawn over the body, on its foot.
func _test_it_lays_its_lamps_over_itself(t: TestRunner, def: EventDef) -> void:
	var lamps := VehicleLamps.of(def.picture())
	var modelled := EventPictures.modelled_vehicle(def.picture())
	var laid := {}
	for sector in 8:
		var way := "'%s' heading %s" % [def.id(), GroundShadow.WAYS[sector]]
		var event := _on_the_road(def, sector)
		var drawer := RecordingEventDrawer.new()
		var canvas := BodyCanvas.new()
		canvas.look = event.look_for(def, drawer)
		t.add_child(canvas)
		await t.get_tree().process_frame
		var plain := drawer.shown_on(canvas)
		event.on_a_call = true
		var wrong := 0
		for tenth in 20:
			event.ticked = (tenth + 0.5) * 0.1
			canvas.queue_redraw()
			await t.get_tree().process_frame
			var shining := lamps.shining_at(event.clock())
			var expected: Array[float] = []
			for lamp in shining:
				if _shows(modelled, sector, lamp):
					expected.append(shining[lamp])
			var stood := drawer.shown_on(canvas)
			var brightness: Array[float] = []
			for entry: Dictionary in stood.slice(plain.size()):
				var colour: Color = entry.colour
				brightness.append(colour.a)
				laid[entry.picture] = true
				wrong += 0 if entry.foot == plain[0].foot and entry.mirrored == plain[0].mirrored else 1
			wrong += 0 if _alike(brightness, expected) else 1
		t.check(wrong == 0, "%s lays the lamps that shine over its body (%d wrong)" % [way, wrong])
		canvas.queue_free()
		event.free()
	var sources := EventPictures.family_sources(def.picture())
	t.check(not laid.is_empty() and laid.keys().all(func(picture: String) -> bool: return picture in sources),
			"'%s': every lamp's picture is one of its family (%d)" % [def.id(), laid.size()])

func _shows(modelled: ModelledVehicle, sector: int, lamp: StringName) -> bool:
	if modelled != null:
		return modelled.shows_lamp(sector, lamp)
	return not EventPictures.fire_engine_lamp(lamp, EventPictures.EIGHT_VIEW_BY_SECTOR[sector]).is_empty()

func _alike(some: Array[float], others: Array[float]) -> bool:
	if some.size() != others.size():
		return false
	for i in some.size():
		if not is_equal_approx(some[i], others[i]):
			return false
	return true

## Standing on a call it asks for a drawing whenever the set of its lamps is another, and for none between; with its
## clock standing, as in a paused game, or off the call, for none.
func _test_it_is_drawn_again_as_its_lamps_change(t: TestRunner, def: EventDef) -> void:
	var lamps := VehicleLamps.of(def.picture())
	var event := _on_the_road(def, 0)
	var look := event.look_for(def)
	look.redraw_if_the_picture_changed()
	event.on_a_call = true
	t.check(look.redraw_if_the_picture_changed(), "'%s' is drawn again as its call comes" % def.id())
	var wrong := 0
	var changes := 0
	var was := lamps.shining_at(event.clock())
	for i in 180:
		event.tick(1.0 / 60.0, 0.0)
		var now := lamps.shining_at(event.clock())
		var drawn := look.redraw_if_the_picture_changed()
		wrong += 0 if drawn == (now != was) else 1
		changes += 1 if now != was else 0
		was = now
	t.check(wrong == 0 and changes > 0, "'%s' is drawn again as its lamps change and not between (%d wrong of %d changes)"
			% [def.id(), wrong, changes])
	var standing := 0
	for i in 60:
		standing += 1 if look.redraw_if_the_picture_changed() else 0
	t.check(standing == 0, "'%s' is not drawn again while its clock stands (%d)" % [def.id(), standing])
	event.on_a_call = false
	t.check(look.redraw_if_the_picture_changed(), "'%s' is drawn again as its call ends" % def.id())
	event.free()
