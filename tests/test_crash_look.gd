extends RefCounted
## `CrashLook`: how the car crash is drawn in the world: who sorts where against her, what moves and when it is drawn
## again, and where the caret stands. Its event is a real one with a recording drawer, since what is asked is which of its
## nodes draws what; where everybody stands is `CarCrash`'s, and that the rim is behind the cars is `test_halo_behind`'s.

const EastWestStreet := preload("res://tests/east_west_street.gd")
const RecordingEventDrawer := preload("res://tests/recording_event_drawer.gd")

func run(t: TestRunner) -> void:
	await _test_the_cars_and_everybody_stand_at_their_own_feet(t)
	await _test_each_is_drawn_again_only_when_he_moves(t)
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

## Everybody is drawn again when his own picture is another one and at no other time, and the cars never.
func _test_each_is_drawn_again_only_when_he_moves(t: TestRunner) -> void:
	var atlas := AtlasLibrary.new()
	atlas.acquire(CarCrash.PAGE)
	var scene := CarCrash.on(true)
	var instance := EventInstance.new()
	var drawer := RecordingEventDrawer.new(atlas)
	instance.setup(Shipped.rows().by_id("car_accident"), Vector2(300.0, 300.0), PackedVector2Array(), Vector2.RIGHT,
			EventSurroundings.new().reading(Shipped.rows()).on(WorldMap.open_ground()).drawn_from(atlas).drawing_through(drawer))
	t.add_child(instance)
	# Past its warning, whose end changes the caret and draws the whole scene again.
	for i in 100:
		instance.step(CarCrash.STEP)
	for i in 3:
		await t.get_tree().process_frame
	var drawn := {}
	for slice in drawer.slices():
		slice.draw.connect(func() -> void: drawn[slice] = int(drawn.get(slice, 0)) + 1)
	var shows := func(one: PlacePerson) -> String:
		return one.picture(instance.clock() + instance.idle_offset() * one.round_seconds())
	var was := scene.people().map(shows)
	var turned := [0, 0, 0, 0]
	for step in 120:
		instance.step(CarCrash.STEP)
		var now := scene.people().map(shows)
		for who in now.size():
			turned[who] += int(now[who] != was[who])
		was = now
		await t.get_tree().process_frame
	await t.get_tree().process_frame
	var moved := 0
	for slice in drawer.slices():
		var who := -1
		for n in scene.feet().size():
			if scene.feet()[n].is_equal_approx(slice.global_position - instance.body_position()):
				who = n
		var times := int(drawn.get(slice, 0))
		if who < 0:
			t.check(times == 0, "the cars are drawn once (%d times more)" % times)
			continue
		t.check(times == turned[who], "%d is drawn again when he moves: %d times for %d" % [who, times, turned[who]])
		moved += times
	t.check(moved > 10, "somebody moved %d times" % moved)
	t.remove_child(instance)
	instance.free()
	atlas.release(CarCrash.PAGE)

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
