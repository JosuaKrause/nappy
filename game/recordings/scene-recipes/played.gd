extends Node
## Plays one scene as the old game plays it, `main` reading the same flags itself, and writes down her place on every tick,
## each observation and what the game ends with. `ask_played.sh` runs it and says how. PLAYED_TO names the file; the words
## after `--` are the game's own, `--recipe FILE --recipe-mode scripted --recipe-manifest FILE` among them.

const MainScript := preload("res://src/main.gd")
const MAIN := "res://scenes/main.tscn"

var _main: Node
var _runtime: SceneRecipeRuntime
var _lines := PackedStringArray()
var _told := -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Behind the scene's own part of the tick, which runs at 100.
	process_physics_priority = 200
	_main = (load(MAIN) as PackedScene).instantiate()
	(_main as MainScript).use_quit(_ended)
	add_child(_main)
	_note()


func _physics_process(_delta: float) -> void:
	_note()


func _note() -> void:
	if _runtime == null:
		for child in _main.get_children():
			if child is SceneRecipeRuntime:
				_runtime = child
	if _runtime == null:
		return
	var tick := roundi(_runtime.elapsed() * Engine.physics_ticks_per_second)
	var her := get_tree().get_first_node_in_group("player") as Node2D
	if her == null or tick == _told:
		return
	_told = tick
	_lines.append("%d %s" % [tick, _place(her.global_position)])


## The two numbers' bits.
static func _place(at: Vector2) -> String:
	var bytes := PackedFloat32Array([at.x, at.y]).to_byte_array()
	return "%08x %08x" % [bytes.decode_u32(0), bytes.decode_u32(4)]


func _ended() -> void:
	_note()
	var words := OS.get_cmdline_user_args()
	var manifest := JSON.parse_string(FileAccess.get_file_as_string(words[words.find("--recipe-manifest") + 1])) as Dictionary
	for seen: Dictionary in manifest.get("observations", []):
		_lines.append("%s %d %s %s" % ["met" if seen.passed else "missed", int(seen.get("tick", _told)), seen.subject, seen.condition])
	_lines.append("exit %d" % (0 if manifest.get("playback_complete", false) else 1))
	var file := FileAccess.open(OS.get_environment("PLAYED_TO"), FileAccess.WRITE)
	file.store_string("\n".join(_lines) + "\n")
	file.close()
	get_tree().quit()
