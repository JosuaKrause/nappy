extends Node
## What every walk of her is written down with. Each is one line `walk`, a line `solid` for each body within reach of it,
## then a line `step` for each step of the tick, what was held and what stood after it, and before a step a line `order`
## for what was done to her there.

const STEP := 1.0 / 30.0

var _out: PackedStringArray = []


## Asks and writes `<file>.answers` into `folder`.
func write(folder: String, file: String) -> void:
	var to := FileAccess.open(folder.path_join(file + ".answers"), FileAccess.WRITE)
	to.store_string("\n".join(_out) + "\n")
	to.close()
	_out.clear()


## Her, not in the tree yet, on `map`.
func _made(map: CityMap) -> Stroller:
	var her: Stroller = (load("res://scenes/player/stroller.tscn") as PackedScene).instantiate()
	her.use_lead_growth(Vector2(Tuning.CAMERA_LEAD_GROWS_ACROSS_MOST, Tuning.CAMERA_LEAD_GROWS_DOWN))
	her.set_map(map)
	return her


## Holds `[seconds, right, down, run]` for that long and has `note` write down each step: her, the keys, whether she runs.
func _keep_holding(her: Stroller, held: Array, note: Callable) -> void:
	for _step in roundi(float(held[0]) / STEP):
		_hold("move_right", held[1])
		_hold("move_left", -float(held[1]))
		_hold("move_down", held[2])
		_hold("move_up", -float(held[2]))
		_hold("run", held[3])
		var keys := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		# The signal comes before the step of a tick, so the second one sees what the first's made.
		await get_tree().physics_frame
		note.call(her, keys, float(held[3]) > 0.0)


func _let_go() -> void:
	for action: String in ["move_right", "move_left", "move_down", "move_up", "run"]:
		Input.action_release(action)


func _hold(action: String, by: float) -> void:
	if by > 0.0:
		Input.action_press(action, by)
	else:
		Input.action_release(action)


## What stands of her after a step.
func _step_of(her: Stroller, keys: Vector2, runs: bool) -> String:
	return "step %s %d %s %s %s %s %s" % [_place(keys), int(runs), _place(her.global_position), _place(her.velocity),
			_place(her.facing_direction()), _place(her.view_place_of_the_tick()), _number(her.view_margin_of_the_tick())]


func _solid(node: Node2D) -> void:
	var shape := (node as CollisionShape2D).shape
	# As the engine reckons with it, and not made one long again.
	var along := node.global_transform.x
	if shape is RectangleShape2D:
		_out.append("solid box %s %s %s" % [_place(node.global_position), _place(along),
				_place((shape as RectangleShape2D).size * 0.5)])
	elif shape is CircleShape2D:
		_out.append("solid disc %s %s" % [_place(node.global_position), _number((shape as CircleShape2D).radius)])
	elif shape is CapsuleShape2D:
		var pole := shape as CapsuleShape2D
		_out.append("solid pole %s %s %s %s" % [_place(node.global_position), _place(node.global_transform.y),
				_number(pole.height * 0.5 - pole.radius), _number(pole.radius)])
	elif shape is ConvexPolygonShape2D:
		var corners: PackedStringArray = []
		for corner in (shape as ConvexPolygonShape2D).points:
			corners.append(_place(corner))
		_out.append("solid outline %s %s %s" % [_place(node.global_position), _place(along), " ".join(corners)])
	else:
		printerr("asking.gd: a shape these scripts do not write down: %s" % shape)


## A number and a place by their bits: 8 bytes, and 4 for each part.
func _number(value: float) -> String:
	return PackedFloat64Array([value]).to_byte_array().hex_encode()


func _place(at: Vector2) -> String:
	return PackedFloat32Array([at.x, at.y]).to_byte_array().hex_encode()
