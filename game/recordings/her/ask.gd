extends SceneTree
## Walks her with held keys through the old game's cities (`walks.gd`) and past things put up for it (`made.gd`) and writes
## down, step by step, where she, her camera and the baby's meters are. `ask.sh` beside it runs this and says how. The words
## after `--`: the folder its files go to, and `small` or `large`.


func _initialize() -> void:
	_ask.call_deferred()


func _ask() -> void:
	if OS.execute(ProjectSettings.globalize_path("res://tools/bake-atlases.sh"), ["--check"]) != 0:
		printerr("ask.gd: the sheets are not baked here, or not all of them: run tools/check.sh. Nothing was asked.")
		quit(1)
		return
	var folder := OS.get_cmdline_user_args()[0]
	var size := OS.get_cmdline_user_args()[1]
	# Loaded here and not above: the game's own classes name its autoloads, which are not there before.
	for file: String in ["walks", "made"]:
		var script := load("res://game/recordings/her/%s.gd" % file) as GDScript
		if script == null or not script.can_instantiate():
			quit(1)
			return
		var walks: Node = script.new()
		root.add_child(walks)
		if file == "walks":
			await walks.call("record", folder, size)
		elif size == "small":
			await walks.call("record", folder)
		walks.free()
	quit()
