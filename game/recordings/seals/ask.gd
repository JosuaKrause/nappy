extends SceneTree
## Asks the old game for the seals of the last night of one city. `ask.sh` beside it says how it is run.
##
## The words after `--`: the folder the answer goes to, which has to be there, and `--no-save`, so that no save of the
## player's is read or written.


func _initialize() -> void:
	var words := OS.get_cmdline_user_args()
	if words.size() != 2 or words[1] != "--no-save" or not DirAccess.dir_exists_absolute(words[0]):
		printerr("ask.gd: takes a folder that is there and --no-save")
		quit(2)
		return
	_ask.call_deferred(words[0])


func _ask(folder: String) -> void:
	# Loaded here and not above: the game's own classes name its autoloads, which are not there before.
	var escape_script: GDScript = load("res://game/recordings/seals/escape.gd")
	if not escape_script.can_instantiate():
		quit(1)
		return
	var escape: RefCounted = escape_script.new()
	var written: bool = escape.call("write", root, folder)
	quit(0 if written else 1)
