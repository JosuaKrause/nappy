extends SceneTree
## Asks the old game what `houses` and `shadows` are held to and writes its answers down. `ask.sh` beside it runs this and
## says how. The words after `--`: the folder the files go to, and `small` or `large`, which of the two sets.


func _initialize() -> void:
	_ask.call_deferred()


func _ask() -> void:
	# In a checkout whose sheets are not baked a picture has no size and a roof thing no outline, silently.
	if OS.execute(ProjectSettings.globalize_path("res://tools/bake-atlases.sh"), ["--check"]) != 0:
		printerr("ask.gd: the sheets are not baked here, or not all of them: run tools/check.sh. Nothing was asked.")
		quit(1)
		return
	var words := OS.get_cmdline_user_args()
	# Loaded here and not above: the game's own classes name its autoloads, which are not there before.
	for subject: String in ["houses", "scenes", "outlines", "falls"]:
		var script := load("res://game/recordings/houses/%s.gd" % subject) as GDScript
		if script == null or not script.can_instantiate():
			quit(1)
			return
		var asking: RefCounted = script.new()
		asking.call("record", words[0], words[1] == "large", root)
	quit()
