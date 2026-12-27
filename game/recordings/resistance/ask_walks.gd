extends SceneTree
## Asks the old game what a walk with each of the resistance's tasks does and writes its answers down. `ask_walks.sh` beside it runs this and
## says how. The words after `--`: the folder the files go to, `small` or `large`, which of the two sets, and `--no-save`.


func _initialize() -> void:
	_ask.call_deferred()


func _ask() -> void:
	# In a checkout whose sheets are not baked trees and other things have no body, silently.
	if OS.execute(ProjectSettings.globalize_path("res://tools/bake-atlases.sh"), ["--check"]) != 0:
		printerr("ask_walks.gd: the sheets are not baked here, or not all of them: run tools/check.sh. Nothing was asked.")
		quit(1)
		return
	var words := OS.get_cmdline_user_args()
	if words.size() != 3 or not (words[1] in ["small", "large"]) or words[2] != "--no-save":
		printerr("ask_walks.gd: takes a folder, small or large, and --no-save")
		quit(2)
		return
	# Loaded here and not above: the game's own classes name its autoloads, which are not there before.
	var script := load("res://game/recordings/resistance/walks.gd") as GDScript
	if script == null or not script.can_instantiate():
		quit(1)
		return
	var subject: RefCounted = script.new()
	await subject.call("record", self, words[0], words[1] == "large")
	quit()
