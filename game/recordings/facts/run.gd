extends SceneTree
## Asks the old game what a run does over long random sequences of the calls a part makes on it, and what it
## writes down after each, for `facts`'s test `run_old_game.rs`. `run.sh` beside this runs it and says how.
##
## Every number with a point is written by its bits, so that a comparison is to the bit. A save of the run
## (`run_data()`) and its checkpoint are written again only when they changed. Nothing here touches a file of
## the player's: a `RunState` reads and writes nothing.

func _initialize() -> void:
	_ask.call_deferred()

func _ask() -> void:
	var words := OS.get_cmdline_user_args()
	var script: GDScript = load("res://game/recordings/facts/asking.gd")
	var asking: RefCounted = script.new()
	asking.call("ask", root, words[0], int(words[1]), int(words[2]))
	quit()
