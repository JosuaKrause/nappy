extends SceneTree
## Walks her through the recorded city 4242 with held keys and writes down, step by step, where she, her camera and the
## baby's meters are. `ask.sh` beside it runs this and says how. The words after `--`: the folder its file goes to.


func _initialize() -> void:
	_ask.call_deferred()


func _ask() -> void:
	if OS.execute(ProjectSettings.globalize_path("res://tools/bake-atlases.sh"), ["--check"]) != 0:
		printerr("ask.gd: the sheets are not baked here, or not all of them: run tools/check.sh. Nothing was asked.")
		quit(1)
		return
	# Loaded here and not above: the game's own classes name its autoloads, which are not there before.
	var script := load("res://game/recordings/her/walks.gd") as GDScript
	if script == null or not script.can_instantiate():
		quit(1)
		return
	var walks: Node = script.new()
	root.add_child(walks)
	await walks.call("record", OS.get_cmdline_user_args()[0])
	quit()
