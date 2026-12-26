extends SceneTree
## Asks the old game how its cars drive and writes it down. `ask-cars.sh` beside it runs this and says how. The words
## after `--`: the folder the files go to; and `small` or `large`, which of the two sets.


func _initialize() -> void:
	_ask.call_deferred()


func _ask() -> void:
	# In a checkout whose sheets are not baked trees and other things have no body, silently, and every answer about
	# them is wrong.
	if OS.execute(ProjectSettings.globalize_path("res://tools/bake-atlases.sh"), ["--check"]) != 0:
		printerr("ask_cars.gd: the sheets are not baked here, or not all of them: run tools/check.sh. Nothing was asked.")
		quit(1)
		return
	# `--no-save` is for the game, whose autoloads read the words too.
	var words := Array(OS.get_cmdline_user_args()).filter(func(word: String) -> bool: return word != "--no-save")
	# Loaded here and not above: the game's own classes name its autoloads, which are not there before.
	var script := load("res://game/recordings/crowd/cars.gd") as GDScript
	if script == null or not script.can_instantiate():
		quit(1)
		return
	var cars: RefCounted = script.new()
	cars.call("record", root, words[0], words[1] == "large")
	quit()
