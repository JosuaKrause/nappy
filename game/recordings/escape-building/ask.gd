extends SceneTree
## Asks the old game for the escape: its building, and its way through the cities. `ask.sh` beside it runs this and says
## how. The words after `--`: the folder the files go to, and `small` or `large`, which of the two sets.


func _initialize() -> void:
	_ask.call_deferred()


func _ask() -> void:
	# In a checkout whose sheets are not baked trees have no body, silently, and the city made here is another one.
	if OS.execute(ProjectSettings.globalize_path("res://tools/bake-atlases.sh"), ["--check"]) != 0:
		printerr("ask.gd: the sheets are not baked here, or not all of them: run tools/check.sh. Nothing was asked.")
		quit(1)
		return
	var words := OS.get_cmdline_user_args()
	# Loaded here and not above: the game's own classes name its autoloads, which are not there before.
	for name: String in ["building", "doors", "ways"]:
		var script := load("res://game/recordings/escape-building/%s.gd" % name) as GDScript
		if script == null or not script.can_instantiate():
			quit(1)
			return
		var subject: RefCounted = script.new()
		subject.call("record", words[0], words[1] == "large", root)
	FileAccess.open(words[0].path_join("done"), FileAccess.WRITE).store_string("done")
	quit()
