extends SceneTree
## Asks the old game in what order a day hands her what it owes, and how long it waits between two. `ask.sh` beside it runs
## this and says how. No map, no picture and no ground is asked: the queue and its bag know of none.


func _initialize() -> void:
	process_frame.connect(_ask, CONNECT_ONE_SHOT)


func _ask() -> void:
	var words := OS.get_cmdline_user_args()
	# Loaded here and not above: the game's own classes name its autoloads, which are not there before.
	var script := load("res://game/recordings/sent-to-her/queue.gd") as GDScript
	if script == null or not script.can_instantiate():
		quit(1)
		return
	var subject: RefCounted = script.new()
	subject.call("record", words[0], int(words[1]))
	quit()
