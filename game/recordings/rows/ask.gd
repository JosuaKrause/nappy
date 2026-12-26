extends SceneTree
## Starts the old game without a scene and lets it write its answers: `ask.sh` runs it.
##
## The questions stand in a script of their own that is loaded once the game's own singletons are there, since a script
## that names one does not compile before.


func _initialize() -> void:
	_ask.call_deferred()


func _ask() -> void:
	var asked := OS.get_cmdline_user_args()
	var script: GDScript = load("res://game/recordings/rows/%s.gd" % asked[0])
	var questions: RefCounted = script.new()
	questions.call("ask", asked[1])
	quit()
