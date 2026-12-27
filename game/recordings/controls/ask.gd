extends SceneTree
## Plays sessions of touches, clicks and keys to the old game's `TouchControls` and writes down what her step would read
## after each. `ask.sh` beside it says how it is run. The words of a line are the letters of `controls/tests/old_game.rs`; a
## number is its bits, 8 digits for one of 32 bits.

const THINGS := 40
const SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2400, 1080), Vector2i(1024, 768),
	Vector2i(1366, 768), Vector2i(1008, 1824), Vector2i(1170, 2532), Vector2i(1179, 2097), Vector2i(720, 1280),
	Vector2i(1536, 2048), Vector2i(333, 777), Vector2i(801, 451)]
const FOCI: Array[Vector2] = [Vector2(240, 480), Vector2(1040, 480)]
const PAUSE := Vector2(1218, 62)
const KEYS: Array[Key] = [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_A, KEY_D, KEY_W, KEY_S, KEY_SHIFT, KEY_P]


## Stands in for her: the four functions the controls ask of her, by the shipped rule of the ground.
class Rig extends Node2D:
	var travel: RefCounted
	var detained := false

	func press_for(heading: Vector2) -> Vector2:
		return travel.call(&"heading_of_seen", heading)

	func input_she_moves_by() -> Vector2:
		return travel.call(&"heading_seen", Input.get_vector("move_left", "move_right", "move_up", "move_down"))

	func is_detained() -> bool:
		return detained


## Hears what comes in as every screen does.
class Listener extends Node:
	var pauses := 0
	var last := Vector2.ZERO

	func _input(event: InputEvent) -> void:
		if event is InputEventAction and event.is_action_pressed(&"pause"):
			pauses += 1
		elif event is InputEventScreenTouch:
			last = (event as InputEventScreenTouch).position


var _draws := RandomNumberGenerator.new()
var _out: FileAccess
var _rig := Rig.new()
var _listener := Listener.new()
var _controls: Control
var _ms := 1000
var _turned := false


func _initialize() -> void:
	_play.call_deferred()


func _play() -> void:
	var words := OS.get_cmdline_user_args()
	_out = FileAccess.open(words[1], FileAccess.WRITE)
	_draws.seed = 4242
	Input.emulate_mouse_from_touch = false
	var rule: RefCounted = (load("res://src/ground_rule.gd") as GDScript).call(&"shipped")
	_rig.travel = rule.call(&"travel")
	_rig.add_to_group(&"player")
	root.add_child(_rig)
	_listener.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(_listener)
	await process_frame
	_ask_the_window()
	_ask_the_numbers()
	for session in int(words[2]):
		_begin()
		for thing in THINGS:
			var said := _happen()
			if said == "n":
				await process_frame
			_answer(said)
		_controls.free()
	_out.close()
	quit()


## Where a place on the window comes out in the box the game is laid out in.
func _ask_the_window() -> void:
	for size in SIZES:
		for turned: bool in [false, true]:
			root.content_scale_size = Vector2i(720, 1280) if turned else Vector2i(1280, 720)
			root.size = size
			for corner: Vector2 in [Vector2(0.1, 0.2), Vector2(0.5, 0.5), Vector2(0.93, 0.71)]:
				var at := (Vector2(size) * corner).round()
				_touch(3, at, true)
				_out.store_line("o %d %d %d %s %s" % [size.x, size.y, int(turned), _bits(at), _bits(_listener.last)])
	root.content_scale_size = Vector2i(1280, 720)
	root.size = Vector2i(1280, 720)


## What the buttons are drawn by: the pause's middle and radius, the ring, the run, the knob and how far it goes.
func _ask_the_numbers() -> void:
	var numbers := (load("res://src/ui/touch_controls.gd") as GDScript).get_script_constant_map()
	var middle: Vector2 = numbers["PAUSE_CENTRE"]
	var said := "v %s" % _bits(middle)
	for name: String in ["PAUSE_RADIUS", "RING_RADIUS", "RUN_RADIUS", "FOCUS_KNOB_RADIUS", "FOCUS_KNOB_OFFSET", "FOCUS_KNOB_RUNNING_SCALE"]:
		var number: float = numbers[name]
		said += " " + _bits(Vector2(number, 0)).get_slice(" ", 0)
	_out.store_line(said)


func _begin() -> void:
	for action: StringName in [&"move_left", &"move_right", &"move_up", &"move_down", &"run"]:
		Input.action_release(action)
	paused = false
	_rig.detained = false
	_controls = (load("res://scenes/ui/touch_controls.tscn") as PackedScene).instantiate() as Control
	var touch := _draws.randf() < 0.7
	_controls.call(&"use_touch", touch)
	_controls.call(&"use_clock", func() -> float: return _ms / 1000.0)
	root.add_child(_controls)
	_turned = _draws.randf() < 0.5
	_controls.call(&"use_rotated", _turned)
	_ms += 1000
	_out.store_line("s %d %d" % [int(touch), int(_turned)])
	_out.store_line(_choose())
	_out.store_line(_look())
	_controls.call(&"match_the_pause")


func _choose() -> String:
	var mode := 0 if _draws.randf() < 0.75 else 1
	var side := _draws.randi_range(0, 1)
	_controls.call(&"set_mode", mode, side)
	return "c %d %d" % [mode, side]


## She and the camera are elsewhere.
func _look() -> String:
	_rig.position = Vector2(_draws.randf_range(0, 5000), _draws.randf_range(0, 5000))
	var middle := _rig.position + Vector2(_draws.randf_range(-90, 90), _draws.randf_range(-60, 60))
	var zoom := 2.0 if _draws.randf() < 0.8 else _draws.randf_range(1.5, 3.0)
	var lies := Transform2D(PI / 2.0 if _turned else 0.0, Vector2.ZERO).scaled(Vector2(zoom, zoom))
	lies.origin = (Vector2(360, 640) if _turned else Vector2(640, 360)) - lies.basis_xform(middle)
	root.canvas_transform = lies
	return "g %s %s %s %s" % [_bits(_rig.position), _bits(lies.x), _bits(lies.y), _bits(lies.origin)]


func _place() -> Vector2:
	var at := Vector2(_draws.randf_range(0, 1280), _draws.randf_range(0, 720))
	var kind := _draws.randf()
	if kind < 0.35:
		at = FOCI[_draws.randi_range(0, 1)] + Vector2.from_angle(_draws.randf_range(0, TAU)) * _draws.randf_range(0, 40)
	elif kind < 0.5:
		at = PAUSE + Vector2.from_angle(_draws.randf_range(0, TAU)) * _draws.randf_range(0, 60)
	elif kind < 0.65:
		at.x = (773.333 if _draws.randf() < 0.5 else 506.667) + _draws.randf_range(-60, 60)
	at = (load("res://src/ui/screen_orientation.gd") as GDScript).call(&"to_presented_space", at, _turned)
	if kind > 0.85:
		at = root.canvas_transform * (_rig.position - Vector2(0, 23) + Vector2.from_angle(kind * 90) * _draws.randf_range(0, 14))
	return at.round() if _draws.randf() < 0.5 else at


var _last := Vector2.ZERO

func _happen() -> String:
	_ms += _draws.randi_range(1, 300)
	_out.store_line("t %d" % _ms)
	var kind := _draws.randf()
	var who := _draws.randi_range(0, 2)
	if kind < 0.68:
		var at := _place() if _draws.randf() < 0.8 else _last + Vector2(_draws.randf_range(-30, 30), 3)
		_last = at
		if _draws.randf() < 0.12:
			who = -2
		if kind < 0.28:
			_press(who, at, true)
			return "d %d %s" % [who, _bits(at)]
		if kind < 0.5:
			_drag(who, at)
			return "m %d %s" % [who, _bits(at)]
		_press(who, at, false)
		return "u %d %s" % [who, _bits(at)]
	if kind < 0.84:
		var event := InputEventKey.new()
		event.physical_keycode = KEYS[_draws.randi_range(0, KEYS.size() - 1)]
		event.pressed = _draws.randf() < 0.6
		event.echo = event.pressed and _draws.randf() < 0.2
		event.shift_pressed = _draws.randf() < 0.2
		_send(event)
		return "k %d %d %d %d" % [event.physical_keycode, int(event.pressed), int(event.echo), int(event.shift_pressed)]
	if kind < 0.87:
		Input.call(&"release_pressed_events") if Input.has_method(&"release_pressed_events") else _let_go_of_the_keys()
		return "l"
	if kind < 0.91:
		if not paused and _draws.randf() < 0.7:
			_controls.call(&"remember_before_pause")
			_out.store_line("r")
		paused = not paused
		_controls.call(&"match_the_pause")
		return "p %d" % int(paused)
	if kind < 0.93:
		_controls.call(&"resume_after_pause")
		return "b"
	if kind < 0.95:
		if paused:
			_controls.call(&"wait_at_her_door")
			return "w"
		_controls.call(&"walk_with_the_held_finger")
		return "h"
	if kind < 0.96:
		_controls.call(&"stand_still_after_hold")
		return "e"
	if kind < 0.97:
		_rig.detained = not _rig.detained
		return "i %d" % int(_rig.detained)
	if kind < 0.98:
		return _choose()
	if kind < 0.99:
		return "n"
	return _look()


## What the engine does when the page loses the keyboard, which no script can ask of it: every held action is let go of.
func _let_go_of_the_keys() -> void:
	for action: StringName in [&"move_left", &"move_right", &"move_up", &"move_down", &"run"]:
		if Input.is_action_pressed(action):
			Input.action_release(action)


func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	Input.flush_buffered_events()


func _touch(who: int, at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = who
	event.position = at
	event.pressed = down
	_send(event)


func _press(who: int, at: Vector2, down: bool) -> void:
	if who >= 0:
		_touch(who, at, down)
		return
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = at
	event.pressed = down
	_send(event)


func _drag(who: int, at: Vector2) -> void:
	if who >= 0:
		var event := InputEventScreenDrag.new()
		event.index = who
		event.position = at
		_send(event)
		return
	var motion := InputEventMouseMotion.new()
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	motion.position = at
	_send(motion)


## The way her step reads and whether it runs, the way the knob shows, and how often the pause was asked for since.
func _answer(said: String) -> void:
	_out.store_line(said)
	var knob: Vector2 = (_controls.get_script() as GDScript).call(&"current_heading", _rig)
	_out.store_line("= %s %d %s %d" % [_bits(_rig.input_she_moves_by()), int(Input.is_action_pressed(&"run")),
			_bits(knob), _listener.pauses])
	_listener.pauses = 0


func _bits(place: Vector2) -> String:
	var bytes := PackedFloat32Array([place.x, place.y]).to_byte_array()
	return "%08x %08x" % [bytes.decode_u32(0), bytes.decode_u32(4)]
