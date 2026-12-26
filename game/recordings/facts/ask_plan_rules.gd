extends SceneTree
## Asks the old game what the day's plan asks of the city's map. `ask_plan_rules.sh` says how it is run.
##
## The questions stand in a script of their own that is loaded once the game's own singletons are there, since a script
## that names one does not compile before.


func _initialize() -> void:
	_ask.call_deferred()


func _ask() -> void:
	var words := OS.get_cmdline_user_args()
	var script: GDScript = load("res://game/recordings/facts/plan_rules.gd")
	if not script.can_instantiate():
		quit(1)
		return
	var questions: RefCounted = script.new()
	questions.call("ask_of_cities", words[0], int(words[1]), int(words[2]), int(words[3]) == 1)
	quit()
