extends Node
## Steers her as a player does, for the clips of a turn: by the keys east, then north (90 degrees), then south (180), then
## round once on a stick, a slow circle of `CIRCLE_SECONDS`. An autoload named in a worktree's own git-ignored `override.cfg`, and never the
## game's: the README has the lines. The game ends itself when the last step is done.

const KEYS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]
const LEGS: Array[Array] = [[0.7, Vector2.RIGHT], [0.7, Vector2.UP], [0.9, Vector2.DOWN], [0.7, Vector2.LEFT], [0.9, Vector2.RIGHT]]
const CIRCLE_SECONDS := 6.0
const STARTS_AFTER := 2.0

var _gone := 0.0

func _ready() -> void:
	process_physics_priority = -100

func _physics_process(delta: float) -> void:
	if get_tree().get_first_node_in_group("player") == null:
		return
	_gone += delta
	var at := _gone - STARTS_AFTER
	if at < 0.0:
		return
	for leg in LEGS:
		var seconds: float = leg[0]
		if at < seconds:
			_press(leg[1] as Vector2)
			return
		at -= seconds
	_press(Vector2.from_angle(TAU * at / CIRCLE_SECONDS))
	if at > CIRCLE_SECONDS:
		get_tree().quit()

func _press(way: Vector2) -> void:
	for key in KEYS:
		Input.action_release(key)
	if absf(way.x) > 0.01:
		Input.action_press(&"move_right" if way.x > 0.0 else &"move_left", absf(way.x))
	if absf(way.y) > 0.01:
		Input.action_press(&"move_down" if way.y > 0.0 else &"move_up", absf(way.y))
