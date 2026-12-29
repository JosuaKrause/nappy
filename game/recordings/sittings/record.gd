extends Node
## **Plays the old game from its title as a player does and writes down what stood in each picture**, a line each: which
## screen, where the view is, she, the baby, the day, who is out, what glows and how much of the meters is there. A recorded
## walk (`game/recordings/steps`) begins on the street; what stands before and behind it is here. `record.sh` runs it. What
## it sets in the environment:
##
## - `SITTING_OUT`: the file. `SITTING_PICTURES`: how many pictures.
## - `SITTING_INPUT`: what is pressed, `PICTURE:WORD` with a space between. A word is `Tap@X@Y` or `Down@X@Y`, `Move@X@Y` and `Up@X@Y`
##   in px of the window, a key's name for a press and its release a picture later, or `+Key` and `-Key` for one of the two.
##   `Close` closes the page and opens it again: a new game, with nothing but the save of the last one.
## - `SITTING_KEEPS`: a folder of this run's own, in which the game keeps its save, read and written as a player's is; none
##   is kept without it. What is written into it, deleted from it and counted goes to `kept` there, `PICTURE<tab>save<tab>TEXT`,
##   `PICTURE<tab>gone` and `PICTURE<tab>count<tab>NAME`.
## - `SITTING_RUN`: what the save holds before the page is opened, words with a comma between: `day=5`, every day before it won,
##   `nerves=2`, `hard`, and `under-way` for a game closed while that day was walked. `none` for no save.
## - `SITTING_WHOLE`: the crowd and the events are written quantity by quantity instead of as a print of them, to look into
##   a picture in which the two games differ.
## - `SITTING_MOMENTS`: a path beside which `game/recordings/moments/count.gd` writes which moments the sitting comes to.
##
## It only reads, but for the machine's clocks, which stand still as in a recorded walk. A picture is one step here, so what
## is written is what the game has come to when it draws.

const MAIN := "res://scenes/main.tscn"
const MainScript := preload("res://src/main.gd")
const State := preload("res://game/recordings/steps/state.gd")
const Counter := preload("res://game/recordings/moments/count.gd")
const NO_BUDGET_USEC := 1 << 40
const LAST := 2147483647
const KEYS: Dictionary[String, Key] = {
	"Space": KEY_SPACE, "Escape": KEY_ESCAPE, "H": KEY_H, "Left": KEY_LEFT, "Right": KEY_RIGHT, "Up": KEY_UP,
	"Down": KEY_DOWN, "R": KEY_R,
}

var _main: MainScript
var _state: State
var _file: FileAccess
var _picture := 0
var _last := 0
var _home: Node
var _counter: Counter
var _save: KeptSave
var _kept: FileAccess
var _is_the_first_picture := false
var _waits_for_the_title := false
var _is_loaded_anew := false
var _input: Dictionary[int, PackedStringArray] = {}


## A run log that writes nothing on disk.
class SilentLog extends "res://tests/recording_log.gd":
	var tell := Callable()

	## Overrides Telemetry.note.
	func note(kind: String, text: String) -> void:
		if tell.is_valid():
			tell.call(kind, text)


## The player's own save, at a place of this run's own and with no window asked for. Its text names no build, or the
## recording would come out otherwise at every commit.
class KeptSave extends GameSave:
	var says: Callable

	## Overrides GameSave._uses_save.
	func _uses_save() -> bool:
		return true

	## Overrides GameSave.write.
	func write(run: RunState, day_under_way: bool, settled := Callable(), section_under_way := false) -> Result:
		var result := super.write(run, day_under_way, settled, section_under_way)
		if result != Result.REFUSED:
			var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_path()))
			data["build"] = ""
			says.call("save\t" + JSON.stringify(data))
		return result

	## Overrides GameSave.clear.
	func clear(settled := Callable()) -> Result:
		var result := super.clear(settled)
		if result != Result.REFUSED:
			says.call("gone")
		return result


## The page's counter, with what it sends written down in place of the page's own script.
class HeardOutbox extends GoatCounterOutbox:
	var says: Callable

	func _init(callback: Callable) -> void:
		super(func(_script: String) -> void: pass)
		says = callback

	## Overrides GoatCounterOutbox.send.
	func send(name: String, _present: bool) -> void:
		says.call("count\t" + name)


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
	var folder := OS.get_environment("SITTING_KEEPS")
	if not folder.is_empty():
		_kept = FileAccess.open(folder.path_join("kept"), FileAccess.WRITE)
		_begin_the_save(folder.path_join("save.json"), OS.get_environment("SITTING_RUN"))
	_open_the_page()


## The page is opened: nothing is there but what the last one saved.
func _open_the_page() -> void:
	if _main:
		_main.free()
		_home.free()
		_state = null
	get_tree().paused = false
	_home = Node.new()
	_home.name = "Home"
	add_child(_home)
	if _kept:
		var sitting := Sitting.new()
		sitting.name = Sitting.NODE_NAME
		_home.add_child(sitting)
		var counter := VisitCounter.new()
		counter.name = VisitCounter.NODE_NAME
		sitting.add_child(counter)
		counter.listen(EventBus)
		counter.send_through(HeardOutbox.new(_keep), GoatCounterPlatform.new(true, false,
				func() -> bool: return true, "release"))
	_waits_for_the_title = true
	_boot()


func _boot() -> void:
	var silent := SilentLog.new()
	silent.begin_run(0)
	_main = (load(MAIN) as PackedScene).instantiate() as MainScript
	_main.use_run_log(silent)
	_main.use_sitting_home(_home)
	_main.use_reload(func() -> void: _is_loaded_anew = true)
	if _save:
		_main.use_save(_save)
	_state = State.new(_main)
	_is_the_first_picture = true
	var moments := OS.get_environment("SITTING_MOMENTS")
	if not moments.is_empty():
		if _counter:
			_counter.free()
		_counter = Counter.new()
		_counter.look_on(_main, moments, func() -> int: return _picture)
		silent.tell = _counter.hear_the_log
		add_child(_counter)
	add_child(_main)


## The game loads its scene anew, as it does for a restart and for a run back at its checkpoint: once the picture in which
## it asked for that is over, when the engine changes a scene.
func _reload() -> void:
	_main.free()
	_boot()


func _keep(what: String) -> void:
	_kept.store_line("%d\t%s" % [_picture, what])


## The save the page finds, written by the game's own writers of a run that was played as far as `words` say.
func _begin_the_save(path: String, words: String) -> void:
	_save = KeptSave.new(path)
	_save.says = _keep
	if words == "none":
		return
	var asked := {}
	for word in words.split(","):
		asked[word.get_slice("=", 0)] = word.get_slice("=", 1).to_int()
	var run := RunState.new()
	run.start_run(4242)
	run.calendar().choose_mode(asked.has("hard"))
	for day in range(1, asked["day"] as int):
		run.calendar().begin_day()
		run.calendar().finish_day(GameEnums.DayResult.WON)
	if asked.has("nerves"):
		run.header().set_nerves(asked["nerves"] as int)
	if asked.has("under-way"):
		run.calendar().begin_day()
	_save.write(run, asked.has("under-way"))


func _press_at(picture: int, word: String) -> void:
	var words: PackedStringArray = _input.get(picture, PackedStringArray())
	words.append(word)
	_input[picture] = words


func _node_came(node: Node) -> void:
	if node is EventManager:
		(node as EventManager).use_clock(func() -> int: return 0, Engine.get_process_frames)
	elif node is SceneryResidency:
		(node as SceneryResidency).budget_usec = NO_BUDGET_USEC
	if _state:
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
	if _is_loaded_anew:
		_is_loaded_anew = false
		_reload.call_deferred()
		return
	if _state.day() == null or _state.crowd() == null or not (_main.get("_title") as TitleScreen).is_node_ready():
		return
	if _is_the_first_picture:
		if _waits_for_the_title and not (_main.get("_title") as TitleScreen).is_open():
			return
		_is_the_first_picture = false
		_waits_for_the_title = false
		# Two presses are one doubled by the pictures between them and not by how fast this machine is.
		_controls().use_clock(func() -> float: return _picture / 30.0)
	var words := _input.get(_picture, PackedStringArray()) as PackedStringArray
	_file.store_line("\t".join(PackedStringArray(_say() + [" ".join(words) if not words.is_empty() else "-"])))
	for word in words:
		if word == "Close":
			_open_the_page.call_deferred()
		else:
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
