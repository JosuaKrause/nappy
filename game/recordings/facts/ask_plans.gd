extends SceneTree
## Asks the old game what a plan of an event, the ground of its body and the rules of placing answer, on generated
## cities. The folder's README says how it is run.
##
## The questions stand in a script of their own that is loaded once the game's own singletons are there, since a script
## that names one does not compile before.


func _initialize() -> void:
	_ask.call_deferred()


func _ask() -> void:
	var words := OS.get_cmdline_user_args()
	var script: GDScript = load("res://game/recordings/facts/plans.gd")
	var questions: RefCounted = script.new()
	questions.call("ask", words[0], int(words[1]), int(words[2]))
	quit()
