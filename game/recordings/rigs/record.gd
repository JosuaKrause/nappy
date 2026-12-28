extends Node
## **Plays one walk of the old route rig and writes down what it was lent and what it did**, step by step
## (`book.gd` has the lines). It boots the game from `main.tscn` under this node, with the same dev flags, read by `main`
## itself. `ask.sh` runs it and sets `RIGS_OUT`, the file, `RIGS_LAST`, after how many steps of the rig the walk ends (0:
## where the rig quits), and `RIGS_ASKS`, after how many steps the planner is asked beside the walk each time (0: never).
##
## It only reads, but for the machine's clocks, which stand still.

const Book := preload("res://game/recordings/rigs/book.gd")
const Heard := preload("res://game/recordings/rigs/heard_rig.gd")
const Notes := preload("res://game/recordings/steps/heard/notes.gd")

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
	Book.folder = OS.get_environment("RIGS_OUT").get_base_dir()
	Book.asks_every = OS.get_environment("RIGS_ASKS").to_int()
	get_tree().node_added.connect(_node_came)
	var silent := SilentLog.new()
	silent.begin_run(0)
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	_main.call("use_run_log", silent)
	add_child(_main)


func _node_came(node: Node) -> void:
	if node is EventManager:
		(node as EventManager).use_clock(func() -> int: return 0, Engine.get_process_frames)
	elif node is SceneryResidency:
		(node as SceneryResidency).budget_usec = 1 << 40
	elif node is RouteRig and not Notes.put_on(node, Heard):
		get_tree().quit(2)


func _physics_process(_delta: float) -> void:
	var lock: Object = _main.get("_rig_lock") as Object
	if lock != null:
		lock.set("_quit_deadline_msec", 0)
	var last := OS.get_environment("RIGS_LAST").to_int()
	if not _over and Book.steps > 0 and last > 0 and Book.steps >= last:
		_finish()
		get_tree().quit()


func _exit_tree() -> void:
	if not _over and Book.steps > 0:
		_finish()


func _finish() -> void:
	_over = true
	var file := FileAccess.open(OS.get_environment("RIGS_OUT"), FileAccess.WRITE)
	file.store_string("\n".join(Book.lines) + "\n")
	file.close()
	print("rigs: %d steps written" % Book.steps)
