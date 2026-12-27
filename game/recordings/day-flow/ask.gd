extends Node
## Asks the old opening shot, the old beat on a loss and the old morning fade what they do, and writes each answer by its
## bits: `ask.sh` runs it and says how. A line is a kind and then numbers, each the 8 bytes of a `float` in hex.

const STEP := 1.0 / 30.0

var _rng := RandomNumberGenerator.new()
var _lines := PackedStringArray()


func _ready() -> void:
	var words := OS.get_cmdline_user_args()
	var cases := 12 if words[1] == "small" else 600
	_rng.seed = hash("day-flow")
	for i in cases:
		_ask_a_shot()
		_ask_a_loss(i)
		_ask_a_fade(i)
	var file := FileAccess.open(words[0].path_join("day-flow.answers"), FileAccess.WRITE)
	file.store_string("\n".join(_lines) + "\n")
	file.close()
	print("ask: %d lines" % _lines.size())
	get_tree().paused = false
	get_tree().quit()


func _say(kind: String, numbers: Array) -> void:
	var bytes := PackedByteArray()
	bytes.resize(8 * numbers.size())
	for i in numbers.size():
		bytes.encode_double(8 * i, float(numbers[i]))
	_lines.append("%s %s" % [kind, bytes.hex_encode()])


func _whole(from: int, to: int) -> float:
	return float(_rng.randi_range(from, to))


func _camera_at(at: Vector2) -> Camera2D:
	var camera := Camera2D.new()
	camera.position = at
	camera.zoom = Vector2(2, 2)
	camera.ignore_rotation = false
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	add_child(camera)
	camera.make_current()
	camera.force_update_scroll()
	return camera


## A way of junctions, each leg along one axis, and the shot begun over it.
func _ask_a_shot() -> void:
	var at := Vector2(_whole(10, 80) * 32.0, _whole(10, 80) * 32.0)
	var line: Array[Vector2] = [at]
	var across := _rng.randi_range(0, 1) == 0
	for leg in _rng.randi_range(1, 6):
		# Some legs are shorter than a corner is wide, and some go straight on.
		var far := _whole(1, 30) * 16.0 * (1.0 if _rng.randi_range(0, 1) == 0 else -1.0)
		at += Vector2(far, 0.0) if across else Vector2(0.0, far)
		line.append(at)
		if _rng.randi_range(0, 3) > 0:
			across = not across
	var level := _rng.randi_range(0, 3) == 0
	var drawing := _camera_at(at + Vector2(0.0 if level else _whole(-200, 200), _whole(-120, 120) + 0.25))
	var door := DoorOpening.new()
	var walk := DoorStepOut.new()
	add_child(door)
	add_child(walk)
	door.use_the_walk(walk)
	var shot := OpeningShot.new()
	add_child(shot)
	var whole_in := 0.0 if _rng.randi_range(0, 1) == 0 else 1.2
	var her_view := drawing.get_screen_center_position()
	shot.begin(drawing, line, door, whole_in)
	shot.set_physics_process(false)
	var picture := Rect2(her_view - Vector2(320, 180), Vector2(640, 360))
	var numbers := [whole_in, her_view.x, her_view.y, line.size()]
	for point in line:
		numbers.append_array([point.x, point.y])
	_say("shot", numbers)
	var way := shot.way_past_the_cars(picture)
	_say("arrives", [way.ends_at()])
	for i in 24:
		var moment := _rng.randf_range(0.0, way.ends_at() + 1.0)
		var point := way.point_at(moment)
		_say("point", [moment, point.x, point.y])
	for i in 16:
		var from := way.point_at(_rng.randf_range(0.0, way.ends_at())) \
				+ Vector2(_whole(-900, 900), _whole(-900, 900))
		var velocity := [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN][_rng.randi_range(0, 3)] as Vector2
		velocity *= _whole(0, 260)
		var since := _rng.randf_range(0.0, way.ends_at())
		var until := since + _rng.randf_range(0.0, 6.0)
		var lets := way.lets_a_car_drive(from, velocity, since, until)
		_say("car", [from.x, from.y, velocity.x, velocity.y, since, until, 1.0 if lets else 0.0])
	for node: Node in [shot, door, walk, drawing]:
		node.free()


func _ask_a_loss(i: int) -> void:
	var her := Vector2(_whole(100, 3000) + 0.5, _whole(100, 3000))
	var drawing := _camera_at(her + Vector2(_whole(-60, 60), _whole(-60, 60)))
	var turned := PI * 0.5 if i % 4 == 3 else 0.0
	drawing.rotation = turned
	drawing.force_update_scroll()
	var view := Vector2(720, 1280) if i % 4 == 3 else Vector2(1280, 720)
	var one_thing := i % 3 != 0
	var far := 1500.0 if i % 5 == 0 else 200.0
	var cause := her + Vector2(_rng.randf_range(-far, far), _rng.randf_range(-far, far)) if one_thing else her
	if i % 7 == 1:
		cause = her
	var words_end := 0.0 if one_thing or i % 2 == 0 else _whole(100, 500)
	var from := drawing.get_screen_center_position()
	var hold := LossHold.new()
	add_child(hold)
	if one_thing:
		hold.begin(drawing, her, cause, view)
	else:
		hold.hold_on_her(drawing, her, view, null, null, words_end)
	hold.set_physics_process(false)
	var camera: Camera2D = hold.get("_camera")
	_say("loss", [from.x, from.y, drawing.zoom.x, drawing.global_rotation, view.x, view.y, her.x, her.y,
			1.0 if one_thing else 0.0, cause.x, cause.y, words_end])
	var turns_at := _rng.randi_range(1, 60) if i % 6 == 0 else -1
	var step := 0
	while hold.is_running():
		if step == turns_at:
			drawing.rotation = PI * 0.5
			drawing.force_update_scroll()
			hold.turn(drawing, Vector2(view.y, view.x))
			_say("turn", [drawing.global_rotation, view.y, view.x])
		hold._physics_process(STEP)
		step += 1
		var elapsed: float = hold.get("_elapsed")
		_say("beat", [camera.global_position.x, camera.global_position.y, camera.zoom.x,
				LossHold._flash_opacity_at(elapsed), LossHold.VIGNETTE_STRENGTH * LossHold._ease_share_at(elapsed),
				1.0 if hold.is_running() else 0.0])
	hold.hand_the_view_back()
	hold.free()
	drawing.free()


func _ask_a_fade(i: int) -> void:
	var clock := MorningFadeClock.new()
	var skips_at := _rng.randi_range(0, 40) if i % 2 == 0 else -1
	var step := 0
	_say("fade", [])
	while clock.phase() != MorningFadeClock.Phase.DONE:
		if step == skips_at:
			clock.skip()
			_say("skip", [])
		var delta := STEP if i < 3 else _rng.randf_range(0.001, 0.3)
		var black := clock.advance(delta)
		var cover := clock.cover()
		_say("frame", [delta, 1.0 if black else 0.0, cover.r, cover.g, cover.b, cover.a,
				1.0 if clock.phase() == MorningFadeClock.Phase.DONE else 0.0])
		step += 1
