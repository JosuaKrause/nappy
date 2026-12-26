extends SceneTree
## Asks the old game what stands in a street and a park and writes its answers down (`street.gd`). `ask.sh` beside it
## runs this and says how. The words after `--`: the folder the files go to, and `small` or `large`, which of the two
## sets; `--no-save` is the game's own, so that nothing is saved while it is asked.


func _initialize() -> void:
	_ask.call_deferred()


func _ask() -> void:
	# In a checkout whose sheets are not baked trees and other things have no body, silently, and every answer about
	# them is wrong.
	if OS.execute(ProjectSettings.globalize_path("res://tools/bake-atlases.sh"), ["--check"]) != 0:
		printerr("ask.gd: the sheets are not baked here, or not all of them: run tools/check.sh. Nothing was asked.")
		quit(1)
		return
	var words := OS.get_cmdline_user_args()
	# Loaded here and not above: the game's own classes name its autoloads, which are not there before.
	var script := load("res://game/recordings/street-things/street.gd") as GDScript
	if script == null or not script.can_instantiate():
		quit(1)
		return
	var subject: RefCounted = script.new()
	var seeds: Array[int] = [4242, 4243, 4247]
	if words[1] == "small":
		seeds = [4242]
	subject.call("record", words[0], seeds, root)
	quit()
