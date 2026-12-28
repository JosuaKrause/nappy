extends SceneTree
## Asks the old game where the loudspeaker masts of its cities stand. `ask.sh` beside it runs this and says how. The word
## after `--` is the file the answer goes to.


func _initialize() -> void:
	_ask.call_deferred()


func _ask() -> void:
	# In a checkout whose sheets are not baked trees and other things have no body, silently, and a mast keeps off the
	# tiles a tree and a lamp refuse.
	if OS.execute(ProjectSettings.globalize_path("res://tools/bake-atlases.sh"), ["--check"]) != 0:
		printerr("ask.gd: the sheets are not baked here, or not all of them: run tools/check.sh. Nothing was asked.")
		quit(1)
		return
	# Loaded here and not above: the game's own classes name its autoloads, which are not there before.
	var script := load("res://game/recordings/mast-sites/sites.gd") as GDScript
	if script == null or not script.can_instantiate():
		quit(1)
		return
	var subject: RefCounted = script.new()
	subject.call("record", OS.get_cmdline_user_args()[0])
	quit()
