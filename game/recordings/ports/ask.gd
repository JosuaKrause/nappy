extends SceneTree
## Asks the old game about one subject of `ports`' rules and writes its answers down. `ask.sh` beside it runs this for
## each subject and says how. The words after `--`: the subject, a script of its name here with `record()`, and the
## folder its file goes to.


func _initialize() -> void:
	_ask.call_deferred()


func _ask() -> void:
	# In a checkout whose sheets are not baked trees and other things have no body, silently, and an answer about a
	# city is wrong.
	if OS.execute(ProjectSettings.globalize_path("res://tools/bake-atlases.sh"), ["--check"]) != 0:
		printerr("ask.gd: the sheets are not baked here, or not all of them: run tools/check.sh. Nothing was asked.")
		quit(1)
		return
	var words := OS.get_cmdline_user_args()
	# Loaded here and not above: the game's own classes name its autoloads, which are not there before.
	var script := load("res://game/recordings/ports/%s.gd" % words[0]) as GDScript
	if script == null or not script.can_instantiate():
		quit(1)
		return
	var subject: RefCounted = script.new()
	var lines: PackedStringArray = subject.call("record")
	var file := FileAccess.open("%s/%s.txt" % [words[1], words[0]], FileAccess.WRITE)
	file.store_string("\n".join(lines) + "\n")
	file.close()
	quit()
