extends SceneTree
## Asks the old game about its events' pictures and writes the answers down. `ask.sh` beside it runs this and says how.
## The words after `--`: the folder the files go to, and `small` or `large`, which of the two sets.


func _initialize() -> void:
	_ask.call_deferred()


func _ask() -> void:
	# In a checkout whose sheets are not baked, pictures have no size, silently, and the boxes made here are others.
	if OS.execute(ProjectSettings.globalize_path("res://tools/bake-atlases.sh"), ["--check"]) != 0:
		printerr("ask.gd: the sheets are not baked here, or not all of them: run tools/check.sh. Nothing was asked.")
		quit(1)
		return
	var words := OS.get_cmdline_user_args()
	var is_large := words[1] == "large"
	# Loaded here and not above: the game's own classes name its autoloads, which are not there before.
	for part: String in ["tables", "places"]:
		var script := load("res://game/recordings/picture-tables/%s.gd" % part) as GDScript
		if script == null or not script.can_instantiate():
			quit(1)
			return
		var subject: RefCounted = script.new()
		subject.call("record", words[0], is_large, root)
	var done := FileAccess.open(words[0].path_join("done"), FileAccess.WRITE)
	done.store_line("done")
	done.close()
	quit()
