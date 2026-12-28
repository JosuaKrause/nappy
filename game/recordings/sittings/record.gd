extends Node
## **Plays the old game from its title as a player does and writes down what stood in each picture**, a line each: which
## screen, where the view is, she, the baby, the day, who is out, what glows and how much of the meters is there. A recorded
## walk (`game/recordings/steps`) begins on the street; what stands before and behind it is here. `record.sh` runs it. What
## it sets in the environment:
##
## - `SITTING_OUT`: the file. `SITTING_PICTURES`: how many pictures.
## - `SITTING_INPUT`: what is pressed, `PICTURE:WORD` with a space between. A word is `Tap@X@Y` or `Down@X@Y`, `Move@X@Y` and `Up@X@Y`
##   in px of the window, a key's name for a press and its release a picture later, or `+Key` and `-Key` for one of the two.
## - `SITTING_WHOLE`: the crowd and the events are written quantity by quantity instead of as a print of them, to look into
##   a picture in which the two games differ.
##
## It only reads, but for the machine's clocks, which stand still as in a recorded walk. A picture is one step here, so what
## is written is what the game has come to when it draws.

const MAIN := "res://scenes/main.tscn"
const MainScript := preload("res://src/main.gd")
const State := preload("res://game/recordings/steps/state.gd")
const NO_BUDGET_USEC := 1 << 40
const LAST := 2147483647
const KEYS: Dictionary[String, Key] = {
	"Space": KEY_SPACE, "Escape": KEY_ESCAPE, "H": KEY_H, "Left": KEY_LEFT, "Right": KEY_RIGHT, "Up": KEY_UP,
	"Down": KEY_DOWN,
}

var _main: MainScript
var _state: State
var _file: FileAccess
var _picture := 0
var _last := 0
var _input: Dictionary[int, PackedStringArray] = {}


## A run log that writes nothing on disk.
class SilentLog extends "res://tests/recording_log.gd":
	## Overrides Telemetry.note.
	func note(_kind: String, _text: String) -> void:
		pass


## Calls back once everything of a picture has run.
class AtTheEnd extends Node:
	var calls: Callable

	func _init(callback: Callable) -> void:
		calls = callback
		process_priority = LAST
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _process(_delta: float) -> void:
		calls.call()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_last = OS.get_environment("SITTING_PICTURES").to_int()
	for word in OS.get_environment("SITTING_INPUT").split(" ", false):
		var at := word.get_slice(":", 0).to_int()
		var pressed := word.get_slice(":", 1)
		if KEYS.has(pressed):
			_press_at(at, "+" + pressed)
			_press_at(at + 1, "-" + pressed)
		elif pressed.begins_with("Tap@"):
			_press_at(at, pressed.replace("Tap", "Down"))
			_press_at(at + 1, pressed.replace("Tap", "Up"))
		else:
			_press_at(at, pressed)
	_file = FileAccess.open(OS.get_environment("SITTING_OUT"), FileAccess.WRITE)
	# A headless window is a few px wide, whatever it was asked to be.
	get_window().size = Vector2i(1280, 720)
	add_child(AtTheEnd.new(_end_the_picture))
	get_tree().node_added.connect(_node_came)
	var silent := SilentLog.new()
	silent.begin_run(0)
	_main = (load(MAIN) as PackedScene).instantiate() as MainScript
	_main.use_run_log(silent)
	_state = State.new(_main)
	add_child(_main)


func _press_at(picture: int, word: String) -> void:
	var words: PackedStringArray = _input.get(picture, PackedStringArray())
	words.append(word)
	_input[picture] = words


func _node_came(node: Node) -> void:
	if node is EventManager:
		(node as EventManager).use_clock(func() -> int: return 0, Engine.get_process_frames)
	elif node is SceneryResidency:
		(node as SceneryResidency).budget_usec = NO_BUDGET_USEC
	_state.node_came(node)


func _controls() -> TouchControls:
	return _main.get("_touch_controls") as TouchControls


func _press(word: String) -> void:
	if word.begins_with("Move@"):
		var motion := InputEventMouseMotion.new()
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		motion.position = Vector2(word.get_slice("@", 1).to_float(), word.get_slice("@", 2).to_float())
		motion.global_position = motion.position
		Input.parse_input_event(motion)
		return
	if word.begins_with("Down@") or word.begins_with("Up@"):
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = word.begins_with("Down@")
		press.position = Vector2(word.get_slice("@", 1).to_float(), word.get_slice("@", 2).to_float())
		press.global_position = press.position
		Input.parse_input_event(press)
		return
	var key := InputEventKey.new()
	key.keycode = KEYS[word.substr(1)]
	key.physical_keycode = key.keycode
	key.pressed = word.begins_with("+")
	Input.parse_input_event(key)


## The end of a picture: what stands is written, and what is pressed is heard at the beginning of the next.
func _end_the_picture() -> void:
	if _state.day() == null or _state.crowd() == null or not (_main.get("_title") as TitleScreen).is_node_ready():
		return
	if _picture == 0:
		if not (_main.get("_title") as TitleScreen).is_open():
			return
		# Two presses are one doubled by the pictures between them and not by how fast this machine is.
		_controls().use_clock(func() -> float: return _picture / 30.0)
	var words := _input.get(_picture, PackedStringArray()) as PackedStringArray
	_file.store_line("\t".join(PackedStringArray(_say() + [" ".join(words) if not words.is_empty() else "-"])))
	for word in words:
		_press(word)
	_picture += 1
	if _picture > _last:
		_file.close()
		print("sittings: %d pictures of a window of %s" % [_picture, get_window().size])
		get_tree().quit()


func _screen() -> String:
	if (_main.get("_pause") as PauseScreen).is_open():
		return "pause"
	if (_main.get("_title") as TitleScreen).is_open():
		return "title"
	return "summary" if (_main.get("_summary") as Node).call("is_showing") else "nothing"


static func _bits(values: Array) -> String:
	var bytes := StreamPeerBuffer.new()
	for value: Variant in values:
		if value is String:
			bytes.put_data((value as String).to_utf8_buffer())
		elif value is int:
			bytes.put_double(value as int)
		else:
			bytes.put_double(value as float)
	return bytes.data_array.hex_encode()


## How many there are, and a print of the quantities `of` each.
static func _many(all: Array, each: int, of: Array[int]) -> String:
	var values := []
	if not OS.get_environment("SITTING_WHOLE").is_empty():
		var things := PackedStringArray()
		for thing in range(0, all.size(), each):
			things.append(" ".join(of.map(func(quantity: int) -> String: return str(all[thing + quantity]))))
		return ";".join(things)
	for thing in range(0, all.size(), each):
		for quantity in of:
			values.append(all[thing + quantity])
	return "%d:%d" % [floori(float(all.size()) / each), _bits(values).hash()]


## What she is steered by.
func _steers() -> String:
	if _controls().controls_mode() == ControlsMode.Mode.TAP:
		return "tap"
	return "left" if _controls().get("_steering_focus") == TouchControls.FOCUS_LEFT else "right"


func _say() -> Array:
	var run := _state.run()
	var her := _state.her()
	var flow: RunFlow = _main.get("_flow") as RunFlow
	var onto := get_viewport().canvas_transform
	var middle := onto.affine_inverse() * (get_viewport().get_visible_rect().size * 0.5)
	# The matrix follows a shot's camera a picture behind.
	var shot: OpeningShot = _main.get("_opening_shot") as OpeningShot
	if is_instance_valid(shot):
		middle = shot.camera().global_position
	var glowing := 0
	for holder: Variant in ((_main.get("_halo") as Node).get("_holders") as Dictionary).values():
		glowing += int(holder != null)
	var edge: CanvasLayer = _main.get("_edge_layer") as CanvasLayer
	var facing := her.facing_direction()
	return [_screen(), str(flow.mode()), str(run.header().day()), str(run.header().nerves()),
			str(int(run.calendar().in_hard_mode())),
			_bits([her.global_position.x, her.global_position.y, facing.x, facing.y]), str(int(her.visible)),
			"%.2f,%.2f,%.4f" % [middle.x, middle.y, onto.get_scale().x],
			_bits([_state.day().seconds_left()]), _bits(_state.say_baby().slice(0, 2)),
			_many(_state.say_walkers(), 7, [0, 1, 2, 3]), _many(_state.say_cars(), 10, [0, 1, 2, 3, 4]), _many(_state.say_events(), 12, [0, 1, 2, 6]),
			str(int(edge.visible)), str(glowing),
			"%.4f" % ((_main.get("_hud") as Node).call("whole") as CanvasItem).modulate.a, _steers()]
