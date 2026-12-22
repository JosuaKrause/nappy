extends Node
## Puts the camera of a running game at `LOOK_AT` (x,y), so that a recording shows that place while she stays where she is.
var _camera: Camera2D
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 10000
func _process(_d: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	if _camera == null:
		var at := OS.get_environment("LOOK_AT").split(",")
		_camera = Camera2D.new()
		_camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
		_camera.zoom = get_viewport().get_camera_2d().zoom
		_camera.position = Vector2(float(at[0]), float(at[1]))
		player.get_parent().add_child(_camera)
	_camera.make_current()
