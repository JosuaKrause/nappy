extends SceneTree
## Asks the old game every value and every answer of what stands and burns in the street, and writes them down for
## `game/crates/rows/tests/old_game_street.rs` to give the same. `street.sh` beside it runs this and says how.


func _initialize() -> void:
	_ask.call_deferred()


## Deferred and loaded by its path, so that the autoloads the old scripts name are there when they are compiled.
func _ask() -> void:
	var asking := load("res://game/recordings/rows/street_asking.gd") as GDScript
	var questions: RefCounted = asking.call("new")
	questions.call("write", OS.get_cmdline_user_args()[0])
	quit()
