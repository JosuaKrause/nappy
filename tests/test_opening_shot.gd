extends RefCounted
## `OpeningShot`: day 1's camera on the park, then back along the tutorial route to her door, whose
## opening it ends in (`DoorOpening`). The route's line is pure geometry over a hand-laid
## `TutorialRoute` (no city: its questions the line asks need none); the timing, the skip and the
## hand-back are watched through real physics frames on a bare `Camera2D` standing for hers (the
## viewport's current camera) and a door opening that records what it is told and steps her out when
## the suite says (`tests/fake_door_opening.gd`; the door's own beats are `tests/test_door_opening.gd`'s),
## so the camera the shot makes current, the view it hands back, what it asks of the door opening and
## what it says when are what the game sees. One case reads a generated map, as plain data and with no city
## built: that the way of a real one ends in the corner to her door is the generator's to give.

const MapCache := preload("res://tests/city_map_cache.gd")
const FakeDoorOpening := preload("res://tests/fake_door_opening.gd")

## Counts the clicks of the emulated device, the ones the engine sends for a touch.
class EmulatedClicks extends Node:
	var count := 0

	func _input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.is_pressed() \
				and event.device == InputEvent.DEVICE_ID_EMULATION:
			count += 1

func run(t: TestRunner) -> void:
	_test_the_line_runs_from_the_park_back_along_the_route(t)
	_test_the_camera_turns_at_a_junction_and_squares_the_corner_to_her_door(t)
	_test_the_last_corner_is_square_in_a_generated_city(t)
	_test_a_way_level_with_her_door_has_no_corner_to_make(t)
	await _test_the_shot_rests_moves_begins_the_door_and_hands_back_her_own_view(t)
	_test_the_rest_is_counted_from_the_whole_picture_and_a_longer_way_takes_longer(t)
	await _test_the_last_frame_is_hers_where_her_camera_is_held_by_its_limits(t)
	await _test_a_press_skips_to_her_stepping_out_and_an_echo_does_not(t)
	await _test_one_tap_on_a_phone_is_one_press(t)
	await _test_the_car_patch_shrinks_to_the_picture_as_the_hand_over_nears(t)
	_test_a_car_suits_the_pan_when_it_comes_into_view_and_never_drives_at_the_picture(t)

## A route of two lesson streets: the doorstep's street ends at junction (2, 2), the first lesson
## street runs down to (2, 3), the second right to (3, 3), and the park is block (3, 3).
func _route() -> TutorialRoute:
	var home := StreetNetwork.Segment.new(Lattices.game(), Vector2i(1, 2), true)
	var down := StreetNetwork.Segment.new(Lattices.game(), Vector2i(2, 2), false)
	var across := StreetNetwork.Segment.new(Lattices.game(), Vector2i(2, 3), true)
	var streets: Array[StreetNetwork.Segment] = [down, across]
	var junctions: Array[Vector2i] = [Vector2i(2, 2), Vector2i(2, 3), Vector2i(3, 3)]
	return TutorialRoute.new(null, home, streets, junctions, Vector2i(3, 3), Rect2i())

func _centre(junction: Vector2i) -> Vector2:
	return Lattices.game().grid().rect_of(Lattices.game().box_rect(junction)).get_center()

func _test_the_line_runs_from_the_park_back_along_the_route(t: TestRunner) -> void:
	var line := OpeningShot.line_for(_route(), Lattices.game())
	t.check(line.size() == 5, "the park, the street beside it and three junctions, short of her view (%d)" % line.size())
	var park := Lattices.game().grid().rect_of(Lattices.game().block_rect(Vector2i(3, 3))).get_center()
	t.check(line[0] == park, "it starts on the park's block")
	t.check(line[2] == _centre(Vector2i(3, 3)) and line[3] == _centre(Vector2i(2, 3))
			and line[4] == _centre(Vector2i(2, 2)),
			"then the junctions from the route's far end back to where it leaves the doorstep's street")
	t.check(_diagonal_legs(line) == 0 and line[1].distance_to(line[2]) > 0.0,
			"and every leg of it runs along one axis, the one out of the park too (%s)" % [line])

func _diagonal_legs(line: Array[Vector2]) -> int:
	var found := 0
	for i in range(1, line.size()):
		var leg := (line[i] - line[i - 1]).abs()
		found += int(minf(leg.x, leg.y) > 0.01)
	return found

## **The camera goes along her street until it is level with her door, then straight to it, round a square
## corner** (inbox #2579 in plush-magpie; the player of a rounded one: "don't smooth out the turn in the end. go
## first horizontally to the door -- then vertically"), and takes a junction's corner as a turn: read off where
## the shot says its camera is on every tick of its way.
func _test_the_camera_turns_at_a_junction_and_squares_the_corner_to_her_door(t: TestRunner) -> void:
	var line: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(0.0, 900.0)]
	var places := _places_of_the_way(t, line, Vector2(1500.0, 700.0))
	var tick := OpeningShot.TRAVEL_SPEED / float(Engine.physics_ticks_per_second)
	var in_the_turn := 0
	var sharpest := 0.0
	for i in range(1, places.size() - 1):
		if places[i + 1].x > 750.0:
			break
		in_the_turn += int(places[i].x > 0.01 and places[i].y < 899.99)
		sharpest = maxf(sharpest, absf((places[i] - places[i - 1]).angle_to(places[i + 1] - places[i])))
	t.check(in_the_turn > 2 and rad_to_deg(sharpest) < 20.0,
			"it takes the junction's corner as a turn, no two ticks of it sharp (%d ticks, %.0f degrees at most)"
			% [in_the_turn, rad_to_deg(sharpest)])
	_check_the_last_corner(t, places, Vector2(1500.0, 900.0), tick, "on a hand-laid way")

## The same corner at the end of the way of a generated city, whose streets, route and door are the ones the
## game's shot has: the one thing the hand-laid way cannot say is that a real one ends with it.
func _test_the_last_corner_is_square_in_a_generated_city(t: TestRunner) -> void:
	var map := MapCache.of(4242)
	var line := OpeningShot.line_for(TutorialWalks.on(map).route_for(DaySpec.TutorialWalk.FIRST), map.lattice())
	var door := map.stepping_out_position()
	t.check(absf(line[line.size() - 1].x - door.x) > 100.0, "the way comes along her street to her door")
	_check_the_last_corner(t, _places_of_the_way(t, line, door), Vector2(door.x, line[line.size() - 1].y),
			OpeningShot.TRAVEL_SPEED / float(Engine.physics_ticks_per_second), "in a generated city")

## A way whose last junction is level with her door already turns there, square, and makes no corner of its own.
func _test_a_way_level_with_her_door_has_no_corner_to_make(t: TestRunner) -> void:
	var line: Array[Vector2] = [Vector2(0.0, 900.0), Vector2(1500.0, 900.0)]
	var places := _places_of_the_way(t, line, Vector2(1500.0, 200.0))
	var off := places.filter(func(at: Vector2) -> bool: return at.x < 1499.99 and at.y < 899.99)
	t.check(places.size() > 10 and off.is_empty() and places[places.size() - 1].x == 1500.0,
			"it goes straight up to the door (%d places off its two legs)" % off.size())

## That `places`, a tick apart, run along her street to `corner` and straight on from there, neither cutting it
## nor stopping at it.
func _check_the_last_corner(t: TestRunner, places: Array[Vector2], corner: Vector2, tick: float, where: String) -> void:
	var after := places.filter(func(at: Vector2) -> bool: return absf(at.y - corner.y) > 0.01 and absf(at.x - corner.x) < 0.01)
	var last: Array[Vector2] = places.slice(places.size() - after.size() - 12)
	var cut := last.filter(func(at: Vector2) -> bool: return absf(at.x - corner.x) > 0.01 and absf(at.y - corner.y) > 0.01)
	t.check(after.size() > 2 and cut.is_empty(),
			"%s it runs along her street to level with her door, then straight to it (%d of the last %d places are on neither)"
			% [where, cut.size(), last.size()])
	var shortest := INF
	for i in range(1, last.size()):
		var moved := (last[i] - last[i - 1]).abs()
		shortest = minf(shortest, moved.x + moved.y)
	t.check(shortest > tick * 0.98, "%s it does not stop or slow at the corner (%.1f px a tick at least, of %.1f)" % [where, shortest, tick])

## Where the camera is on every tick of its way along `line` to her camera's view at `door`.
func _places_of_the_way(t: TestRunner, line: Array[Vector2], door: Vector2) -> Array[Vector2]:
	var hers := _her_camera(t, door, Vector2.ZERO)
	var shot := _shot(t)
	var opening := _door(t)
	shot.begin(hers, line, opening)
	var step := 1.0 / float(Engine.physics_ticks_per_second)
	var places: Array[Vector2] = []
	var at := OpeningShot.REST_SECONDS
	var arrives := _arrives(shot)
	while at < arrives - step:
		places.append(shot.camera_point_in(at))
		at += step
	shot.free()
	opening.free()
	hers.free()
	return places

## A camera standing for hers, in the tree and current, standing at `at` and looking `lead` ahead
## of it, as hers looks ahead of her once she has walked on, its screen centre worked out. With the look-ahead, where it stands and what it shows are two
## points, so a shot that ends on the wrong one is seen.
func _her_camera(t: TestRunner, at: Vector2,
		lead := Vector2(-Tuning.CAMERA_LOOK_AHEAD, 0.0)) -> Camera2D:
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

func _door(t: TestRunner) -> FakeDoorOpening:
	var door := FakeDoorOpening.new()
	door.name = "DoorOpening"
	t.add_child(door)
	return door

## The seconds from now until the camera of `shot`, just begun, stands where its way ends, by the shot's own
## answer to where it will be (`OpeningShot.camera_point_in()`).
func _arrives(shot: OpeningShot) -> float:
	var there := 1000.0
	var end := shot.camera_point_in(there)
	var short := 0.0
	for _halving in 40:
		var between := (short + there) * 0.5
		if shot.camera_point_in(between) == end:
			there = between
		else:
			short = between
	return there

func _ticks(seconds: float) -> int:
	return int(ceil(seconds * float(Engine.physics_ticks_per_second)))

func _test_the_shot_rests_moves_begins_the_door_and_hands_back_her_own_view(t: TestRunner) -> void:
	var hers := _her_camera(t, Vector2(900.0, 900.0))
	var shot := _shot(t)
	var door := _door(t)
	var line: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(600.0, 0.0)]
	var her_view := hers.get_screen_center_position()
	t.check(her_view.distance_to(hers.global_position) > Tuning.CAMERA_LOOK_AHEAD - 0.5,
			"her camera looks ahead of where it stands (%s, at %s), or this checks nothing"
			% [her_view, hers.global_position])
	var ended: Array[bool] = []
	shot.finished.connect(func() -> void: ended.append(door.times_begun() == 1))
	shot.begin(hers, line, door)
	var way_seconds := _arrives(shot) - OpeningShot.REST_SECONDS
	var view := t.get_viewport().get_camera_2d()
	t.check(view != hers and view.global_position == line[0],
			"the view is cut to the park, on a camera of its own")
	t.check(view.zoom == hers.zoom, "at her own zoom")
	t.check(shot.focus().where() == view.get_screen_center_position(),
			"the crowd's box is handed the shot's view")
	for _tick in _ticks(OpeningShot.REST_SECONDS * 0.9):
		await t.get_tree().physics_frame
	t.check(view.global_position == line[0], "it rests on the park before it moves")
	# Halfway through the way: along the street to level with her view, then down to it.
	var level := Vector2(her_view.x, line[0].y)
	var whole := line[0].distance_to(level) + level.distance_to(her_view)
	for _tick in _ticks(OpeningShot.REST_SECONDS * 0.1 + way_seconds * 0.5):
		await t.get_tree().physics_frame
	var halfway := view.global_position
	var expected := line[0].move_toward(level, whole * 0.5) if whole * 0.5 <= line[0].distance_to(level) \
			else level.move_toward(her_view, whole * 0.5 - line[0].distance_to(level))
	# The corner is cut by its arc, so it is a little further on than the line says.
	t.check(halfway.distance_to(expected) < 60.0,
			"halfway through the way it is halfway along the line (%s, not %s)" % [halfway, expected])
	t.check(ended.is_empty() and shot.is_running() and door.times_begun() == 0,
			"and the shot is still running, the door untouched")
	for _tick in _ticks(way_seconds * 0.5 + 0.05):
		await t.get_tree().physics_frame
	t.check(door.times_begun() == 1 and door.is_holding() and ended.is_empty() and shot.is_running(),
			"at the end of the way the door's opening begins, once, and the view holds on it, she not yet out")
	t.check(view.get_screen_center_position() == her_view,
			"on her camera's own view (%s, hers %s)" % [view.get_screen_center_position(), her_view])
	door.step_out_now()
	t.check(ended == [true] and not shot.is_running(),
			"when the door opening says she steps out the shot ends once, the door begun")
	await t.get_tree().process_frame
	t.check(t.get_viewport().get_camera_2d() == hers and hers.get_screen_center_position() == her_view,
			"and her own camera has the view back, showing what the shot showed last")
	t.check(hers.is_physics_processing_internal(), "and it processes again, so it follows her")
	t.check(shot.focus().where().distance_to(her_view) < 0.5,
			"the focus keeps where the view ended (%s)" % shot.focus().where())
	shot.free()
	door.free()
	hers.free()

## **The rest begins when the picture is whole, and the way back has one speed** (inbox #2355 in woolly-elk,
## inbox #2493 in mossy-lark): a shot put up under a fade holds still for the fade and the whole rest after
## it, and of two ways the one twice as long takes twice as long.
func _test_the_rest_is_counted_from_the_whole_picture_and_a_longer_way_takes_longer(t: TestRunner) -> void:
	var fade := 1.2
	var hers := _her_camera(t, Vector2(4000.0, 0.0), Vector2.ZERO)
	var door := _door(t)
	var seconds: Array[float] = []
	for from: float in [2000.0, 0.0]:
		var shot := _shot(t)
		var line: Array[Vector2] = [Vector2(from, 0.0)]
		shot.begin(hers, line, door, fade)
		t.check(shot.camera_point_in(fade + OpeningShot.REST_SECONDS) == line[0]
				and shot.camera_point_in(fade + OpeningShot.REST_SECONDS + 0.1) != line[0],
				"the camera holds still through the fade and the rest after it, then moves")
		seconds.append(_arrives(shot) - fade - OpeningShot.REST_SECONDS)
		shot.free()
		hers.make_current()
	t.check(absf(seconds[1] - 2.0 * seconds[0]) < 0.01,
			"a way twice as long takes twice as long (%.2f s and %.2f s)" % [seconds[0], seconds[1]])
	door.free()
	hers.free()

## **The view the shot ends on is the one her camera draws, wherever its limits hold it**: a camera
## near the map's left edge shows a centre off where it stands across, held by its limit, and down
## the screen it shows its look-ahead, which no limit holds; the shot's camera, which copies the
## limits, draws that centre on its last frame. Played faster than real time: only the places are
## checked.
func _test_the_last_frame_is_hers_where_her_camera_is_held_by_its_limits(t: TestRunner) -> void:
	var hers := _her_camera(t, Vector2(40.0, 900.0), Vector2(0.0, -Tuning.CAMERA_LOOK_AHEAD))
	hers.limit_left = 0
	hers.reset_physics_interpolation()
	hers.force_update_scroll()
	var her_view := hers.get_screen_center_position()
	t.check(her_view.x - hers.global_position.x > 50.0,
			"her camera is held off where it stands by its limit (%s), or this checks nothing"
			% her_view)
	t.check(absf(her_view.y - hers.global_position.y) > Tuning.CAMERA_LOOK_AHEAD - 0.5,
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
	var held_ticks := 0
	var limit := _ticks(_arrives(shot) + DoorOpening.OPEN_SECONDS + 1.0)
	while ended.is_empty() and limit > 0:
		limit -= 1
		var view := shot.camera()
		if view:
			last = view.get_screen_center_position()
		# The door's beat is a few ticks here: the view holds on its last point while it runs, and
		# physics interpolation settles on it.
		if door.is_holding():
			held_ticks += 1
			if held_ticks > 3:
				door.step_out_now()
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

## The patch the crowd holds new cars in, as the shot says it each tick (`car_patch_changed`): the
## picture grown by the way the fastest car covers in the time left and a margin, so each patch
## encloses the next, the first is wider than the last by the shot's length at the fastest car's
## speed, and the last is the picture and little more.
func _test_the_car_patch_shrinks_to_the_picture_as_the_hand_over_nears(t: TestRunner) -> void:
	var hers := _her_camera(t, Vector2(900.0, 900.0))
	var shot := _shot(t)
	var door := _door(t)
	var line: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(600.0, 0.0)]
	var picture := Rect2(1000.0, 2000.0, 640.0, 360.0)
	var patches: Array[HeldGround] = []
	shot.car_patch_changed.connect(func(patch: HeldGround) -> void: patches.append(patch))
	shot.begin(hers, line, door)
	shot.keep_cars_off(picture)
	var first_ticks := patches.size()
	var arrives := _arrives(shot)
	for _tick in _ticks(arrives) + 2:
		await t.get_tree().physics_frame
	door.say_seconds_left(0.0)
	await t.get_tree().physics_frame
	t.check(first_ticks == 1 and patches.size() > 100,
			"the patch is said as the picture is given and on every tick of the way (%d patches)" % patches.size())
	# Read along the street running out of the picture's side, as how far out a car is still held.
	var reaches: Array[float] = []
	for patch in patches:
		reaches.append(_held_out_to(patch, picture))
	var shrinking := true
	for i in range(1, reaches.size()):
		shrinking = shrinking and reaches[i] <= reaches[i - 1]
	t.check(shrinking, "no patch reaches further than the one before it")
	var span := arrives + DoorOpening.OPEN_SECONDS
	t.check(absf(reaches[0] - (Tuning.CAR_SPEED.y * span + OpeningShot.CAR_PATCH_ROOM)) <= 1.0,
			"the first reaches the fastest car's whole way and the margin from the picture (%.0f px)" % reaches[0])
	var last := reaches[reaches.size() - 1]
	t.check(last >= OpeningShot.CAR_PATCH_ROOM - 1.0
			and last < OpeningShot.CAR_PATCH_ROOM + Tuning.CAR_SPEED.y * 0.1,
			"and the last, once the door opening says she steps out, only the margin (%.0f px)" % last)
	t.check(patches[patches.size() - 1].covers(picture.get_center()), "the picture itself being held to the end")
	shot.queue_free()
	door.queue_free()
	hers.queue_free()

## How far to the side of `picture` a car is still on `patch`, to the px.
func _held_out_to(patch: HeldGround, picture: Rect2) -> float:
	var out := 0.0
	while patch.covers(Vector2(picture.end.x + out, picture.get_center().y)):
		out += 1.0
	return out - 1.0

## On a line running right from the park, at the start of the shot: a car that drives into the view
## well ahead of its edge suits, one that is in view now does not when asked for an unseen one, one
## that never reaches the view does not, and one whose road runs into the picture does not.
func _test_a_car_suits_the_pan_when_it_comes_into_view_and_never_drives_at_the_picture(
		t: TestRunner) -> void:
	var hers := _her_camera(t, Vector2(4000.0, 900.0))
	var shot := _shot(t)
	var door := _door(t)
	var line: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(2000.0, 0.0)]
	shot.begin(hers, line, door)
	var picture := Rect2(-320.0, 200.0, 640.0, 360.0)
	var lead := 0.5
	var there := shot.camera_point_in(lead)
	t.check(shot.camera_point_in(0.0) == line[0] and there == line[0],
			"the camera is on the park through the rest, wherever it is asked for within it")
	var ahead := shot.camera_point_in(4.0)
	t.check(shot.suits_a_car(there + Vector2(0.0, 75.0), Vector2(0.0, -150.0), lead, picture, false),
			"a car that drives into the view's middle at that second, away from the picture, suits")
	t.check(not shot.suits_a_car(there + Vector2(0.0, -3000.0), Vector2(0.0, 150.0), lead, picture, false),
			"one that is nowhere near the view then does not")
	t.check(not shot.suits_a_car(there + Vector2(0.0, 75.0), Vector2(0.0, -150.0), lead, picture, true),
			"one standing in the view now does not when it is to be unseen")
	t.check(not shot.suits_a_car(there + Vector2(0.0, -75.0), Vector2(0.0, 150.0), lead, picture, false),
			"and one in the same place whose road runs down into the picture does not")
	t.check(ahead.x > there.x, "the camera moves on after its rest (%s then %s)" % [there, ahead])
	shot.queue_free()
	hers.queue_free()
	door.queue_free()

func _press_key() -> InputEventKey:
	var key := InputEventKey.new()
	key.keycode = KEY_SPACE
	key.pressed = true
	return key

## **A press cuts the way back short and she still comes out of her door**; a second one starts play.
func _test_a_press_skips_to_her_stepping_out_and_an_echo_does_not(t: TestRunner) -> void:
	var hers := _her_camera(t, Vector2(900.0, 900.0))
	var her_view := hers.get_screen_center_position()
	var shot := _shot(t)
	var door := _door(t)
	var line: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(600.0, 0.0)]
	var ended: Array[bool] = []
	shot.finished.connect(func() -> void: ended.append(door.times_begun() == 1))
	shot.begin(hers, line, door)
	for _tick in _ticks(_arrives(shot) * 0.6):
		await t.get_tree().physics_frame
	var held := _press_key()
	held.echo = true
	t.get_viewport().push_input(held)
	t.check(ended.is_empty() and door.times_begun() == 0, "a held key's echo is not a skip")
	var cuts: Array[Vector2] = []
	shot.cut_short.connect(func() -> void: cuts.append(shot.camera().get_screen_center_position()))
	t.get_viewport().push_input(_press_key())
	t.check(cuts == [her_view] and door.times_begun() == 1 and door.is_holding() and ended.is_empty() and shot.is_running(),
			"a press mid-way cuts the view to where it ends and opens her door, and the shot holds on it (%s)" % [cuts])
	t.get_viewport().push_input(_press_key())
	t.check(ended == [true] and not shot.is_running() and cuts.size() == 1,
			"and a second, with the view on her door, ends it at once")
	await t.get_tree().process_frame
	t.check(t.get_viewport().get_camera_2d() == hers and hers.get_screen_center_position() == her_view,
			"and her camera has the view back, as it stood")
	shot.free()
	door.free()
	hers.free()

## **One tap on a phone is one press**: the engine sends a mouse click of its own beside the touch
## (`Input.parse_input_event()`, the way a phone's arrives), which is no second press, so the tap cuts to her door
## and she still comes out of it. A mouse's own left button presses; a notch of its wheel does not.
func _test_one_tap_on_a_phone_is_one_press(t: TestRunner) -> void:
	var hers := _her_camera(t, Vector2(900.0, 900.0))
	var shot := _shot(t)
	var door := _door(t)
	var line: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(600.0, 0.0)]
	var ended: Array[bool] = []
	shot.finished.connect(func() -> void: ended.append(true))
	shot.begin(hers, line, door)
	for _tick in _ticks(_arrives(shot) * 0.6):
		await t.get_tree().physics_frame
	var notch := InputEventMouseButton.new()
	notch.button_index = MOUSE_BUTTON_WHEEL_DOWN
	notch.pressed = true
	t.get_viewport().push_input(notch)
	t.check(door.times_begun() == 0 and ended.is_empty(), "a notch of the wheel is no press")
	var probe := EmulatedClicks.new()
	t.add_child(probe)
	var tap := InputEventScreenTouch.new()
	tap.pressed = true
	tap.position = Vector2(200.0, 200.0)
	Input.parse_input_event(tap)
	Input.flush_buffered_events()
	await t.get_tree().process_frame
	t.check(probe.count == 1, "the engine sends a click of its own beside the touch, or this checks nothing (%d)"
			% probe.count)
	t.check(door.times_begun() == 1 and door.is_holding() and ended.is_empty() and shot.is_running(),
			"one tap cuts to her door and does not start play")
	var lift := InputEventScreenTouch.new()
	lift.position = tap.position
	Input.parse_input_event(lift)
	Input.flush_buffered_events()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	t.get_viewport().push_input(click)
	t.check(ended == [true] and not shot.is_running(), "a mouse's own left button is a press")
	probe.free()
	shot.free()
	door.free()
	hers.free()
