extends Node
## Walks and runs whoever is played by a script, for the clips of this folder: an autoload of a capture's own checkout, never of the game.
## `WALK` holds the steps, "seconds:way" apart by spaces, a way being one or two of `n`, `e`, `s`, `w`, with `r` before it to run,
## or `-` to stand; `WAIT` is how many seconds of the game go by before the first.

var _steps: PackedStringArray = OS.get_environment("WALK").split(" ", false)
var _left := float(OS.get_environment("WAIT"))
var _next := 0

func _physics_process(delta: float) -> void:
	_left -= delta
	if _left > 0.0 or _next > _steps.size():
		return
	for action: StringName in [&"move_left", &"move_right", &"move_up", &"move_down", &"run"]:
		Input.action_release(action)
	if _next == _steps.size():
		_next += 1
		return
	var step := _steps[_next].split(":")
	_next += 1
	_left += float(step[0])
	var way := Vector2.ZERO
	for letter in step[1]:
		match letter:
			"n": way.y -= 1.0
			"s": way.y += 1.0
			"w": way.x -= 1.0
			"e": way.x += 1.0
			"r": Input.action_press(&"run")
	way = way.normalized()
	if way.x != 0.0:
		Input.action_press(&"move_right" if way.x > 0.0 else &"move_left", absf(way.x))
	if way.y != 0.0:
		Input.action_press(&"move_down" if way.y > 0.0 else &"move_up", absf(way.y))
