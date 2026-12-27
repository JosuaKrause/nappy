extends SceneTree
## Asks the old game how its events live, by `lives.gd` or `drives.gd` beside this, and writes the answers down. `ask.sh` says how. The
## words after `--`: `small`, `large`, `drives` or `drives-large`, and the file.


func _initialize() -> void:
	_ask.call_deferred()


func _ask() -> void:
	# In a checkout whose sheets are not baked trees and other things have no body, silently.
	if OS.execute(ProjectSettings.globalize_path("res://tools/bake-atlases.sh"), ["--check"]) != 0:
		printerr("ask.gd: the sheets are not baked here, or not all of them: run tools/check.sh. Nothing was asked.")
		quit(1)
		return
	var words := OS.get_cmdline_user_args()
	# Loaded here and not above: the game's own classes name its autoloads, which are not there before.
	var script := load("res://game/recordings/an-event/%s.gd" % ("drives" if words[0].begins_with("drives") else "lives")) as GDScript
	if script == null or not script.can_instantiate():
		quit(1)
		return
	var subject: RefCounted = script.new()
	var lines: PackedStringArray = subject.call("record_drives" if words[0].begins_with("drives") else "record", words[0])
	var file := FileAccess.open(words[1], FileAccess.WRITE)
	file.store_string("\n".join(lines) + "\n")
	file.close()
	quit()
