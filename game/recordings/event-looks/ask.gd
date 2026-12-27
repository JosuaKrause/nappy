extends SceneTree
## Asks the old game about the looks of one kind of event and writes its answers down. `ask.sh` beside it runs this for each
## subject and says how. The words after `--`: `--no-save`; the subject, a script of its name here with `record()`;
## the folder its files go to; and `small` or `large`, which of the two sets.


func _initialize() -> void:
	_ask.call_deferred()


func _ask() -> void:
	# In a checkout whose sheets are not baked there are no pictures to name, and every answer about them is wrong.
	if OS.execute(ProjectSettings.globalize_path("res://tools/bake-atlases.sh"), ["--check"]) != 0:
		printerr("ask.gd: the sheets are not baked here, or not all of them: run tools/check.sh. Nothing was asked.")
		quit(1)
		return
	var words := OS.get_cmdline_user_args()
	words.remove_at(words.find("--no-save"))
	# Loaded here and not above: the game's own classes name its autoloads, which are not there before.
	var script := load("res://game/recordings/event-looks/%s.gd" % words[0]) as GDScript
	if script == null or not script.can_instantiate():
		quit(1)
		return
	# A physics frame, so that a body moved by hand moves by the game's own tick.
	await physics_frame
	await physics_frame
	var subject: RefCounted = script.new()
	@warning_ignore("redundant_await")
	await subject.call("record", self, words[1], words[2] == "large")
	quit()
