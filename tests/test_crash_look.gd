extends RefCounted
## `CrashLook`: how the car crash is drawn in the world: who sorts where against her, what moves and when it is drawn
## again, and where the caret stands. Its event is a real one with a recording drawer, since what is asked is which of its
## nodes draws what; where everybody stands is `CarCrash`'s, and that the rim is behind the cars is `test_halo_behind`'s.

const EastWestStreet := preload("res://tests/east_west_street.gd")
const RecordingEventDrawer := preload("res://tests/recording_event_drawer.gd")
const FakeEvent := preload("res://tests/fake_event.gd")

func run(t: TestRunner) -> void:
	await _test_the_cars_and_everybody_stand_at_their_own_feet(t)
	_test_a_drawing_is_asked_for_only_when_somebody_moves(t)
	_test_the_caret_is_over_the_cars_and_on_nobody(t)

func _test_the_cars_and_everybody_stand_at_their_own_feet(t: TestRunner) -> void:
	var atlas := AtlasLibrary.new()
	atlas.acquire(CarCrash.PAGE)
	for runs_up: bool in [false, true]:
		var scene := CarCrash.on(runs_up)
		var instance := EventInstance.new()
		var drawer := RecordingEventDrawer.new(atlas)
		instance.setup(Shipped.rows().by_id("car_accident"), Vector2(300.0, 300.0), PackedVector2Array(), Vector2.RIGHT,
				EventSurroundings.new().reading(Shipped.rows()) \
					.on(WorldMap.open_ground() if runs_up else EastWestStreet.new()) \
					.drawn_from(atlas).drawing_through(drawer))
		t.add_child(instance)
		for i in 3:
			await t.get_tree().process_frame
		var middle := instance.body_position()
		var found := 0
		var before := -INF
		for slice in drawer.slices():
			var feet := slice.global_position - middle
			t.check(feet.y >= before, "each slice stands no further up the screen than the one before it")
			before = feet.y
			for entry in drawer.shown_on(slice):
				var picture := String(entry["picture"])
				var rect: Rect2 = entry["rect"]
				found += 1
				if picture == scene.picture():
					t.check((feet + rect.position).is_equal_approx(-scene.middle()), "the cars lie on the middle of the road")
					continue
				var who := scene.people().map(func(one: PlacePerson) -> bool: return picture in one.pictures()).find(true)
				t.check(who >= 0 and feet.is_equal_approx(scene.feet()[who]), "%s stands at his own feet" % picture)
		t.check(found == scene.people().size() + 1, "the cars and everybody are drawn once (%d)" % found)
		t.remove_child(instance)
		instance.free()
	atlas.release(CarCrash.PAGE)

func _test_a_drawing_is_asked_for_only_when_somebody_moves(t: TestRunner) -> void:
	var event := FakeEvent.new()
	var look := event.look_for(Shipped.rows().by_id("car_accident"))
	var people := CarCrash.on(not event.runs_vertically()).people()
	look.redraw_if_the_picture_changed()
	var asked := 0
	var moved := 0
	var was := people.map(func(one: PlacePerson) -> String: return one.picture(event.clock()))
	for step in int(people[0].round_seconds() / CarCrash.STEP):
		event.tick(CarCrash.STEP, 0.0)
		var now := people.map(func(one: PlacePerson) -> String: return one.picture(event.clock()))
		var asks := look.redraw_if_the_picture_changed()
		t.check(asks == (now != was), "step %d: drawn again exactly when somebody's picture is another" % step)
		asked += 1 if asks else 0
		moved += 1 if now != was else 0
		was = now
	t.check(asked == moved and moved > 10, "somebody moved %d times in a round" % moved)
	event.free()

func _test_the_caret_is_over_the_cars_and_on_nobody(t: TestRunner) -> void:
	for runs_up: bool in [false, true]:
		var scene := CarCrash.on(runs_up)
		var foot := scene.mark_foot()
		# At its largest and highest, and at its smallest and lowest.
		var width := EventPictures.MARK_WIDTH
		var mark := Rect2(foot.x - width, foot.y - EventPictures.MARK_HEIGHT - 10.0 - width * 0.8, width * 2.0, 10.0 + width * 1.3)
		for one in scene.people():
			for picture in one.pictures():
				var figure := Rect2(-one.middle(), Vector2.ZERO)
				figure = Rect2(figure.position + Vector2(8.0, 0.0), EventPictures.native_size(picture) - Vector2(16.0, 0.0))
				t.check(not mark.intersects(figure), "%s: %s is clear of the caret %s" % [picture, figure, mark])
