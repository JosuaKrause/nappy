extends Node
## **Plays one walk of the old game and writes down what its hints were lent and what they said**, step by step.
## It boots the game from `main.tscn` under this node, with the same dev flags, read by `main` itself. `ask.sh` runs it
## and sets `HINTS_OUT`, the file, and `HINTS_LAST`, after how many steps of the hints the walk ends.
##
## It only reads, but for the machine's clocks, which stand still.

const Rec := preload("res://game/recordings/hints/rec.gd")
const Notes := preload("res://game/recordings/steps/heard/notes.gd")
const Watch := preload("res://game/recordings/hints/heard_watch.gd")
const Event := preload("res://game/recordings/hints/heard_event.gd")

var _main: Node
var _over := false


## A run log that writes nothing on disk.
class SilentLog extends "res://tests/recording_log.gd":
	## Overrides Telemetry.note.
	func note(_kind: String, _text: String) -> void:
		pass


func _ready() -> void:
	name = "Record"
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = 2147483647
	Rec.folder = OS.get_environment("HINTS_OUT").get_base_dir()
	get_tree().node_added.connect(_node_came)
	EventBus.thought_put_up.connect(func(hint: StringName, arrow: Vector2i, about: StringName, thing: int,
			called: StringName) -> void:
		Rec.say("told", ["up", hint, arrow.x, arrow.y, Rec.word(about),
				Rec.ids.get(thing, 0), Rec.word(called)]))
	EventBus.thought_taken_down.connect(func() -> void: Rec.say("told", ["down"]))
	EventBus.thought_leaving.connect(func(seconds: float) -> void: Rec.say("told", ["leaving", Rec.num(seconds)]))
	var silent := SilentLog.new()
	silent.begin_run(0)
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	_main.call("use_run_log", silent)
	add_child(_main)


func _node_came(node: Node) -> void:
	if node is EventManager:
		Rec.manager = node as EventManager
		(node as EventManager).use_clock(func() -> int: return 0, Engine.get_process_frames)
	elif node is SceneryResidency:
		(node as SceneryResidency).budget_usec = 1 << 40
	elif node is HintWatch and not Notes.put_on(node, Watch):
		get_tree().quit(2)
	elif node is EventInstance and not Notes.put_on(node, Event):
		get_tree().quit(2)


func _physics_process(_delta: float) -> void:
	var lock: Object = _main.get("_rig_lock") as Object
	if lock != null:
		lock.set("_quit_deadline_msec", 0)
	if not _over and Rec.steps >= OS.get_environment("HINTS_LAST").to_int():
		_finish()
		get_tree().quit()


func _exit_tree() -> void:
	if not _over and Rec.steps > 0:
		_finish()


func _finish() -> void:
	_over = true
	if is_instance_valid(Rec.watch):
		Rec.ask_sizes()
	var file := FileAccess.open(OS.get_environment("HINTS_OUT"), FileAccess.WRITE)
	file.store_string("\n".join(Rec.lines) + "\n")
	file.close()
	print("hints: %d steps written" % Rec.steps)
