extends Node
## Walks and runs whoever is played by a script, as `walker.gd` of this folder does, and writes down where the parent is
## drawn in every drawn frame, for `slide.py` and `hop.py`: an autoload of a measuring checkout's own, never of the game. `WALK` and
## `WAIT` are `walker.gd`'s; `FOOT_OUT` is the file written when the walk is done, after which the game is closed.
##
## Each row holds the picture of the parent that is drawn and the place of the ground it is drawn on: where the engine draws
## her body between her last two ticks, plus how far off it the picture stands (`Stroller.pose()`), and where the screen
## shows that place and her body, in px of the screen, which only a run in a window with the drawn camera answers as it is
## played.

var _steps: PackedStringArray = OS.get_environment("WALK").split(" ", false)
var _left := float(OS.get_environment("WAIT"))
var _next := 0
var _before := Vector2.ZERO
var _after := Vector2.ZERO
var _rows: Array[Dictionary] = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# After her, so that the tick and the frame written down are the ones she has just made.
	process_priority = 1000
	process_physics_priority = 1000

func _physics_process(delta: float) -> void:
	var parent := get_tree().get_first_node_in_group("player") as Stroller
	if parent != null:
		_before = _after
		_after = parent.global_position
	_left -= delta
	if _left > 0.0 or _next > _steps.size():
		return
	for action: StringName in [&"move_left", &"move_right", &"move_up", &"move_down", &"run"]:
		Input.action_release(action)
	if _next == _steps.size():
		_next += 1
		var file := FileAccess.open(OS.get_environment("FOOT_OUT"), FileAccess.WRITE)
		file.store_string(JSON.stringify(_rows))
		file.close()
		get_tree().quit()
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

func _process(_delta: float) -> void:
	var parent := get_tree().get_first_node_in_group("player") as Stroller
	if parent == null or _next == 0 or _next > _steps.size():
		return
	var drawn := parent.pose(parent.current_speed() / Tuning.WALK_SPEED)
	var at := _before.lerp(_after, DrawnStep.into_the_tick(parent))
	var ground := at + drawn.parent_foot
	var on_screen := parent.get_viewport().get_canvas_transform()
	var seen := on_screen * ground
	var seen_body := on_screen * at
	_rows.append({"step": _next - 1, "way": _steps[_next - 1], "picture": drawn.parent_source, "x": ground.x, "y": ground.y,
			"speed": parent.current_speed(), "body": [at.x, at.y], "seen": [seen.x, seen.y], "seen_body": [seen_body.x, seen_body.y]})
