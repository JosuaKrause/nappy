extends SceneTree
## Asks the old game what `day_spec`, `run_config`, `dev_flags`, `tutorial_lessons`, `resistance_steps` and `texts` of
## the crate `rows` answer. `days.sh` beside it runs this and says how. The questions are in `asking.gd`, loaded once
## the autoloads stand: this script is compiled before they do, so it names no class of the game.


func _initialize() -> void:
	var words: PackedStringArray = OS.get_cmdline_user_args()
	var script: GDScript = load("res://game/recordings/rows/asking.gd")
	var asking: RefCounted = script.new()
	asking.call("write", words[0])
	quit()
