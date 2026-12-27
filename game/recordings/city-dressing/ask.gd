extends SceneTree
## Asks the old game what the crate `city-dressing` is held to and writes its answers down. `ask.sh` beside it runs
## this and says how. The words after `--`: which set (`small` or `large`), the folder its files go to, and `--no-save`.


func _initialize() -> void:
	_ask.call_deferred()


func _ask() -> void:
	# In a checkout whose sheets are not baked trees and other things have no body, silently, and every answer about
	# them is wrong.
	if OS.execute(ProjectSettings.globalize_path("res://tools/bake-atlases.sh"), ["--check"]) != 0:
		printerr("ask.gd: the sheets are not baked here, or not all of them: run tools/check.sh. Nothing was asked.")
		quit(1)
		return
	# Loaded here and not above: the game's own classes name its autoloads, which are not there before.
	var words := OS.get_cmdline_user_args()
	var file_name: String = {"small": "dressing", "large": "large"}[words[0]]
	var script := load("res://game/recordings/city-dressing/%s.gd" % file_name) as GDScript
	if script == null or not script.can_instantiate():
		quit(1)
		return
	var subject: RefCounted = script.new()
	subject.call("record", words[1])
	quit()
