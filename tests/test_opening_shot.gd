extends RefCounted
## `OpeningShot`: day 1's camera on the park, then back along the tutorial route to her door, which
## opens for her to step out and shuts behind her. The route's line is pure geometry over a
## hand-laid `TutorialRoute` (no city: its questions the line asks need none); the timing, the
## door, the skip and the hand-back are watched through real physics frames on a bare `Camera2D`
## standing for hers (the viewport's current camera) and a door that records what it is told
## (`tests/fake_home_door.gd`), so the camera the shot makes current, the view it hands back, what it
## tells the door and what it says when are what the game sees.

const FakeHomeDoor := preload("res://tests/fake_home_door.gd")

func run(t: TestRunner) -> void:
	_test_the_line_runs_from_the_park_back_along_the_route(t)
	await _test_the_shot_rests_moves_opens_the_door_and_hands_back_her_own_view(t)
	await _test_the_last_frame_is_hers_where_her_camera_is_held_by_its_limits(t)
	await _test_a_press_skips_to_her_stepping_out_and_an_echo_does_not(t)

## A route of two lesson streets: the doorstep's street ends at junction (2, 2), the first lesson
## street runs down to (2, 3), the second right to (3, 3), and the park is block (3, 3).
func _route() -> TutorialRoute:
	var home := StreetNetwork.Segment.new(Vector2i(1, 2), true)
	var down := StreetNetwork.Segment.new(Vector2i(2, 2), false)
	var across := StreetNetwork.Segment.new(Vector2i(2, 3), true)
	var streets: Array[StreetNetwork.Segment] = [down, across]
	var junctions: Array[Vector2i] = [Vector2i(2, 2), Vector2i(2, 3), Vector2i(3, 3)]
	return TutorialRoute.new(null, home, streets, junctions, Vector2i(3, 3), Rect2i())

func _centre(junction: Vector2i) -> Vector2:
	return (Vector2(junction * CityMap.period()) + Vector2.ONE * (Tuning.STREET_WIDTH * 0.5)) \
			* Tuning.TILE_SIZE

func _test_the_line_runs_from_the_park_back_along_the_route(t: TestRunner) -> void:
	var line := OpeningShot.line_for(_route())
	t.check(line.size() == 4, "the park and three junctions, short of her view (%d)" % line.size())
	var park := Rect2(CityMap.block_rect(Vector2i(3, 3))).get_center() * Tuning.TILE_SIZE
	t.check(line[0] == park, "it starts on the park's block")
	t.check(line[1] == _centre(Vector2i(3, 3)) and line[2] == _centre(Vector2i(2, 3))
			and line[3] == _centre(Vector2i(2, 2)),
			"then the junctions from the route's far end back to where it leaves the doorstep's street")

## A camera standing for hers, in the tree and current, standing at `at` and looking `lead` ahead
## of it, as hers looks ahead of her once `Stroller.settle_the_view()` has put her look-ahead at
## rest, its screen centre worked out. With the look-ahead, where it stands and what it shows are two
## points, so a shot that ends on the wrong one is seen.
func _her_camera(t: TestRunner, at: Vector2,
		lead := Vector2(-Stroller.CAMERA_LOOK_AHEAD, 0.0)) -> Camera2D:
	var camera := Camera2D.new()
	camera.name = "HerCamera"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	camera.zoom = Vector2(2.0, 2.0)
	camera.offset = lead
	t.add_child(camera)
	camera.global_position = at
	camera.make_current()
	camera.reset_physics_interpolation()
	camera.force_update_scroll()
	return camera

func _shot(t: TestRunner) -> OpeningShot:
	var shot := OpeningShot.new()
	shot.name = "OpeningShot"
	t.add_child(shot)
	return shot

func _door(t: TestRunner) -> FakeHomeDoor:
	var door := FakeHomeDoor.new()
	door.name = "HomeDoor"
	t.add_child(door)
	return door

func _ticks(seconds: float) -> int:
	return int(ceil(seconds * float(Engine.physics_ticks_per_second)))

func _test_the_shot_rests_moves_opens_the_door_and_hands_back_her_own_view(t: TestRunner) -> void:
	var hers := _her_camera(t, Vector2(900.0, 900.0))
	var shot := _shot(t)
	var door := _door(t)
	var line: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(600.0, 0.0)]
	var her_view := hers.get_screen_center_position()
	t.check(her_view.distance_to(hers.global_position) > Stroller.CAMERA_LOOK_AHEAD - 0.5,
			"her camera looks ahead of where it stands (%s, at %s), or this checks nothing"
			% [her_view, hers.global_position])
	var ended: Array[bool] = []
	var closed: Array[bool] = []
	shot.finished.connect(func() -> void: ended.append(door.stands_open()))
	shot.closed.connect(func() -> void: closed.append(true))
	shot.begin(hers, line, door)
	var view := t.get_viewport().get_camera_2d()
	t.check(view != hers and view.global_position == line[0],
			"the view is cut to the park, on a camera of its own")
	t.check(view.zoom == hers.zoom, "at her own zoom")
	t.check(shot.focus().where() == view.get_screen_center_position(),
			"the crowd's box is handed the shot's view")
	for _tick in _ticks(OpeningShot.REST_SECONDS * 0.9):
		await t.get_tree().physics_frame
	t.check(view.global_position == line[0], "it rests on the park before it moves")
	# Halfway through the way: half of the line from the park through (600, 0) to her view.
	var whole := line[0].distance_to(line[1]) + line[1].distance_to(her_view)
	for _tick in _ticks(OpeningShot.REST_SECONDS * 0.1 + OpeningShot.TRAVEL_SECONDS * 0.5):
		await t.get_tree().physics_frame
	var halfway := view.global_position
	var expected := line[0].lerp(line[1], whole * 0.5 / line[0].distance_to(line[1])) \
			if whole * 0.5 <= line[0].distance_to(line[1]) \
			else line[1].move_toward(her_view, whole * 0.5 - line[0].distance_to(line[1]))
	t.check(halfway.distance_to(expected) < 30.0,
			"halfway through the way it is halfway along the line (%s, not %s)" % [halfway, expected])
	t.check(ended.is_empty() and shot.is_running() and door.swings().is_empty(),
			"and the shot is still running, the door untouched")
	for _tick in _ticks(OpeningShot.TRAVEL_SECONDS * 0.5 + 0.05):
		await t.get_tree().physics_frame
	t.check(door.stands_open() and ended.is_empty() and shot.is_running(),
			"at the end of the way the door opens and the view holds on it, she not yet out")
	t.check(view.get_screen_center_position() == her_view,
			"on her camera's own view (%s, hers %s)" % [view.get_screen_center_position(), her_view])
	for _tick in _ticks(OpeningShot.DOOR_OPEN_SECONDS + 0.1):
		await t.get_tree().physics_frame
	t.check(ended == [true] and not shot.is_running(),
			"after the door's beat it ends once, the door open as she steps out")
	await t.get_tree().process_frame
	t.check(t.get_viewport().get_camera_2d() == hers and hers.get_screen_center_position() == her_view,
			"and her own camera has the view back, showing what the shot showed last")
	t.check(shot.focus().where().distance_to(her_view) < 0.5,
			"the focus keeps where the view ended (%s)" % shot.focus().where())
	t.check(closed.is_empty() and door.stands_open(), "the door is still open as she steps out")
	for _tick in _ticks(OpeningShot.DOOR_CLOSE_SECONDS + 0.1):
		await t.get_tree().physics_frame
	t.check(closed.size() == 1 and door.swings() == ["open", "shut"],
			"and shuts behind her a moment later, once (%s)" % [door.swings()])
	shot.free()
	door.free()
	hers.free()

## **The view the shot ends on is the one her camera draws, wherever its limits hold it**: a camera
## near the map's left edge shows a centre off where it stands across, held by its limit, and down
## the screen it shows its look-ahead, which no limit holds; the shot's camera, which copies the
## limits, draws that centre on its last frame. Played faster than real time: only the places are
## checked.
func _test_the_last_frame_is_hers_where_her_camera_is_held_by_its_limits(t: TestRunner) -> void:
	var hers := _her_camera(t, Vector2(40.0, 900.0), Vector2(0.0, -Stroller.CAMERA_LOOK_AHEAD))
	hers.limit_left = 0
	hers.reset_physics_interpolation()
	hers.force_update_scroll()
	var her_view := hers.get_screen_center_position()
	t.check(her_view.x - hers.global_position.x > 50.0,
			"her camera is held off where it stands by its limit (%s), or this checks nothing"
			% her_view)
	t.check(absf(her_view.y - hers.global_position.y) > Stroller.CAMERA_LOOK_AHEAD - 0.5,
			"and shows its look-ahead on the axis no limit holds (%s, at %s), or this checks nothing"
			% [her_view, hers.global_position])
	var shot := _shot(t)
	var door := _door(t)
	var line: Array[Vector2] = [Vector2(2000.0, 1500.0), Vector2(800.0, 400.0)]
	var ended: Array[bool] = []
	shot.finished.connect(func() -> void: ended.append(true))
	var clock := Engine.time_scale
	Engine.time_scale = 4.0
	shot.begin(hers, line, door)
	var last := Vector2.INF
	var limit := _ticks(OpeningShot.REST_SECONDS + OpeningShot.TRAVEL_SECONDS
			+ OpeningShot.DOOR_OPEN_SECONDS + 1.0)
	while ended.is_empty() and limit > 0:
		limit -= 1
		var view := shot.camera()
		if view:
			last = view.get_screen_center_position()
		await t.get_tree().physics_frame
	Engine.time_scale = clock
	await t.get_tree().process_frame
	t.check(ended.size() == 1, "the shot ended")
	t.check(last.distance_to(hers.get_screen_center_position()) < 0.5,
			"its last frame is the frame her camera draws next (%s, hers %s)"
			% [last, hers.get_screen_center_position()])
	shot.free()
	door.free()
	hers.free()

func _press_key() -> InputEventKey:
	var key := InputEventKey.new()
	key.keycode = KEY_SPACE
	key.pressed = true
	return key

func _test_a_press_skips_to_her_stepping_out_and_an_echo_does_not(t: TestRunner) -> void:
	var hers := _her_camera(t, Vector2(900.0, 900.0))
	var her_view := hers.get_screen_center_position()
	var shot := _shot(t)
	var door := _door(t)
	var line: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(600.0, 0.0)]
	var ended: Array[bool] = []
	var closed: Array[bool] = []
	shot.finished.connect(func() -> void: ended.append(door.stands_open()))
	shot.closed.connect(func() -> void: closed.append(true))
	shot.begin(hers, line, door)
	for _tick in _ticks(OpeningShot.REST_SECONDS + OpeningShot.TRAVEL_SECONDS * 0.3):
		await t.get_tree().physics_frame
	var held := _press_key()
	held.echo = true
	t.get_viewport().push_input(held)
	t.check(ended.is_empty() and door.swings().is_empty(), "a held key's echo is not a skip")
	t.get_viewport().push_input(_press_key())
	t.check(ended == [true] and not shot.is_running(),
			"a press mid-way ends it at once, her door open as she steps out")
	await t.get_tree().process_frame
	t.check(t.get_viewport().get_camera_2d() == hers and hers.get_screen_center_position() == her_view,
			"and her camera has the view back, as it stood")
	for _tick in _ticks(OpeningShot.DOOR_CLOSE_SECONDS + 0.1):
		await t.get_tree().physics_frame
	t.check(closed.size() == 1 and door.swings() == ["open", "shut"] and not door.stands_open(),
			"and the door shuts behind her, never left open (%s)" % [door.swings()])
	shot.free()
	door.free()
	hers.free()
