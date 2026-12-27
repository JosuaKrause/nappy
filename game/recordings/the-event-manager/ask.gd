extends SceneTree
## Asks the old game what the crate `the-event-manager` is held to where no recorded walk comes, and writes its answers
## down. `ask.sh` beside it runs this and says how. The words after `--`: the folder the answers go to, the folder for
## what is made on the way, and the subject, `street` (the events on a drawn street) or `walls` (the posters and the
## tags' tiles of real cities). The file `done-<subject>` in the second folder says that everything was answered.


func _initialize() -> void:
	_ask.call_deferred()


func _ask() -> void:
	# In a checkout whose sheets are not baked trees have no body, silently, and the city made here is another one.
	if OS.execute(ProjectSettings.globalize_path("res://tools/bake-atlases.sh"), ["--check"]) != 0:
		printerr("ask.gd: the sheets are not baked here, or not all of them: run tools/check.sh. Nothing was asked.")
		quit(1)
		return
	var words: PackedStringArray = OS.get_cmdline_user_args()
	# Loaded here and not above: the game's own classes name its autoloads, which are not there before.
	var script := load("res://game/recordings/the-event-manager/%s.gd" % words[2]) as GDScript
	if script == null or not script.can_instantiate():
		quit(1)
		return
	var subject: RefCounted = script.new()
	var answered: bool = await subject.call("record", self, words[0], words[1])
	if answered:
		FileAccess.open(words[1].path_join("done-" + words[2]), FileAccess.WRITE).store_line("done")
	quit()
