extends SceneTree
## Runs `kits_body.gd` on the first frame, when the autoloads it reaches are there.

func _process(_delta: float) -> bool:
	var body: GDScript = load("res://game/recordings/rows/kits_body.gd")
	var made: RefCounted = body.new()
	made.call("write")
	return true
