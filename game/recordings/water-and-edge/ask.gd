extends SceneTree
## Asks the old game what stands at the city's edge, what it draws of it, what the water lays along the whole south
## edge and which picture a fountain's water shows. `ask.sh` beside it runs this and says how. The words after `--`:
## the folder its files go to, and `small` or `large`, which of the two sets.


func _initialize() -> void:
	_ask.call_deferred()


func _ask() -> void:
	# In a checkout whose sheets are not baked the pictures have no size, silently, and every answer is wrong.
	if OS.execute(ProjectSettings.globalize_path("res://tools/bake-atlases.sh"), ["--check"]) != 0:
		printerr("ask.gd: the sheets are not baked here, or not all of them: run tools/check.sh. Nothing was asked.")
		quit(1)
		return
	var words := OS.get_cmdline_user_args()
	# Loaded here and not above: the game's own classes name its autoloads, which are not there before.
	var script := load("res://game/recordings/water-and-edge/asking.gd") as GDScript
	if script == null or not script.can_instantiate():
		quit(1)
		return
	var questions: RefCounted = script.new()
	await questions.call("record", self, words[0], words[1] == "large")
	quit()
