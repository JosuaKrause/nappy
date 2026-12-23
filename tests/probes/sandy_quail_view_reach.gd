extends RefCounted
## Measurement probe for how far her picture reaches ahead of her (the entry sandy-quail): how far
## her camera sees ahead of her walking up, down and across, how fast the view moves at a turn, and
## how far the drawing of something coming at her stands above and below its feet. Not a suite; it
## asserts nothing and runs only by name:
##
##     tools/test.sh probes/sandy_quail_view_reach.gd
##
## A `REACH` line is one walk or run of the real `Stroller` and its camera: the distance from her
## feet to the picture's edge ahead of her once the camera has settled, and the lag the smoothing
## holds behind her. A `TURN` line is the fastest the view's look-ahead moves and speeds up over one
## change of heading. A `BOX` line is one row of the catalogue coming toward her down or up the
## screen: the top and bottom of what it draws, from its feet.

const STROLLER_SCENE := preload("res://scenes/player/stroller.tscn")
const ROWS: Array[String] = ["dog_walker", "cyclist", "loose_dog", "charging_dog",
		"policeman_giving_chase", "robber_giving_chase", "street_chase", "schoolchildren"]
const TICKS := 150
## Drawn frames watched after a change of heading.
const TURN_TICKS := 75

func run(t: TestRunner) -> void:
	await PhysicsTicks.settle(t)
	for running: bool in [false, true]:
		for way: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.RIGHT]:
			await _walk(t, way, running)
	for turn: Array in [[Vector2.RIGHT, Vector2.UP], [Vector2.DOWN, Vector2.UP],
			[Vector2.UP, Vector2.RIGHT], [Vector2.UP, Vector2.DOWN], [Vector2.RIGHT, Vector2.DOWN],
			[Vector2.RIGHT, Vector2.LEFT]]:
		var from: Vector2 = turn[0]
		var to: Vector2 = turn[1]
		await _turn(t, from, to)
	for running: bool in [false, true]:
		await _corner(t, running)
	for id in ROWS:
		for way: Vector2 in [Vector2.DOWN, Vector2.UP]:
			_box(id, way)
	t.check(true, "a probe asserts nothing")

func _rig(t: TestRunner) -> Stroller:
	var stroller: Stroller = STROLLER_SCENE.instantiate()
	(stroller.get_node("Baby") as Baby).use_bus(EventBus)
	t.add_child(stroller)
	stroller.camera().make_current()
	stroller.global_position = Vector2(4000.0, 4000.0)
	stroller.camera().reset_smoothing()
	stroller.reset_at(Vector2(4000.0, 4000.0), Vector2.RIGHT)
	return stroller

func _press(way: Vector2, running: bool) -> void:
	TouchControls.set_axis(&"move_left", &"move_right", way.x)
	TouchControls.set_axis(&"move_up", &"move_down", way.y)
	if running:
		Input.action_press("run")
	else:
		Input.action_release("run")

func _walk(t: TestRunner, way: Vector2, running: bool) -> void:
	var stroller := _rig(t)
	_press(way, running)
	for i in TICKS:
		await t.get_tree().physics_frame
	# The mean over drawn frames, each against where she is drawn on it: between her places on the
	# last two ticks, as physics interpolation draws her.
	var before := stroller.global_position
	await t.get_tree().physics_frame
	var after := stroller.global_position
	var from_her := Vector2.ZERO
	var frames := 0
	for i in TICKS:
		await t.get_tree().process_frame
		if stroller.global_position != after:
			before = after
			after = stroller.global_position
		var drawn := before.lerp(after, Engine.get_physics_interpolation_fraction())
		from_her += stroller.camera().get_screen_center_position() - drawn
		frames += 1
	from_her /= float(frames)
	var half := Tuning.VIEW_HALF_EXTENT
	var edge := (half.x if way.x != 0.0 else half.y) + from_her.dot(way)
	var lead := stroller.camera().offset.dot(way)
	print("REACH %s %s | edge ahead %.1f px | lead %.1f, lag %.1f" % [_word(way),
			"run" if running else "walk", edge, lead, lead - from_her.dot(way)])
	_press(Vector2.ZERO, false)
	stroller.free()

func _turn(t: TestRunner, from: Vector2, to: Vector2) -> void:
	var stroller := _rig(t)
	_press(from, false)
	for i in TICKS:
		await t.get_tree().physics_frame
	_press(to, false)
	var last := stroller.camera().offset
	var speed := 0.0
	var top_speed := 0.0
	var top_change := 0.0
	var tick := 1.0 / float(Engine.physics_ticks_per_second)
	for i in TICKS:
		await t.get_tree().physics_frame
		var now := stroller.camera().offset
		var next := now.distance_to(last) / tick
		top_speed = maxf(top_speed, next)
		top_change = maxf(top_change, (next - speed) / tick)
		speed = next
		last = now
	print("TURN %s to %s | look-ahead moves %.0f px/s at most, speeds up %.0f px/s2 at most" % [
			_word(from), _word(to), top_speed, top_change])
	_press(Vector2.ZERO, false)
	stroller.free()

## The furthest any point of her view gets from where she is drawn, over every change from a heading
## with some of up in it to any of the eight, settled in the first: what `Tuning.OUT_OF_SIGHT` has to stay
## beyond.
func _corner(t: TestRunner, running: bool) -> void:
	var ways: Array[Vector2] = []
	for i in 8:
		ways.append(Vector2.RIGHT.rotated(TAU * i / 8.0))
	var worst := 0.0
	var worst_said := ""
	var worst_offset := 0.0
	for from: int in [5, 6, 7]:
		for to in 8:
			var stroller := _rig(t)
			_press(ways[from], running)
			for i in TICKS:
				await t.get_tree().physics_frame
			_press(ways[to], running)
			var before := stroller.global_position
			var after := before
			var turned_at := Engine.get_physics_frames()
			var i := 0
			while Engine.get_physics_frames() - turned_at < TURN_TICKS:
				i += 1
				await t.get_tree().process_frame
				if stroller.global_position != after:
					before = after
					after = stroller.global_position
				var drawn := before.lerp(after, Engine.get_physics_interpolation_fraction())
				var off := stroller.camera().get_screen_center_position() - drawn
				var corner := (off.abs() + Tuning.VIEW_HALF_EXTENT).length()
				if i > 2 and corner > worst:
					worst = corner
					worst_said = "%d to %d degrees, frame %d, centre %.1f, %.1f from her" % [from * 45,
							to * 45, i, off.x, off.y]
				worst_offset = maxf(worst_offset, (stroller.camera().offset.abs()
						+ Tuning.VIEW_HALF_EXTENT).length())
			_press(Vector2.ZERO, false)
			stroller.free()
	print("CORNER %s | drawn %.1f px (%s) | by the lead alone %.1f px" % ["run" if running else "walk",
			worst, worst_said, worst_offset])

func _box(id: String, way: Vector2) -> void:
	var row := Shipped.rows().by_id(id)
	if id == "dog_walker":
		row = row.as_sent_ahead()
	var where := WhereSheIs.nowhere()
	var instance := EventInstance.new()
	var at := Vector2(4000.0, 4000.0)
	var path := PackedVector2Array([at, at + way * 2000.0]) if row.moves() and not row.pursues() \
			else PackedVector2Array()
	instance.setup(row, at, path, way,
			EventSurroundings.new().reading(Shipped.rows()).hearing(where))
	where.tell(at + way * 400.0)
	var fake := FakeEvent.answering_as(instance)
	var rect := fake.look_for(instance.row()).drawn_rect_now()
	fake.free()
	print("BOX %s coming %s | top %.0f, bottom %.0f, width %.0f" % [id, _word(way),
			rect.position.y, rect.end.y, rect.size.x])
	var box := EventFootprints.drawn_box_of(row, way.x == 0.0)
	print("JUDGED %s walking %s | top %.0f, bottom %.0f" % [id, _word(way), box.position.y,
			box.end.y])
	instance.free()

static func _word(way: Vector2) -> String:
	if way == Vector2.UP:
		return "up"
	if way == Vector2.DOWN:
		return "down"
	return "right" if way == Vector2.RIGHT else "left"
