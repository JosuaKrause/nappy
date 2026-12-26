extends Node
## Writes what every walker of the running game covers and steps in each tick, for `steps.py`: an autoload named in a
## worktree's own git-ignored `override.cfg`, and never the game's (the README has the lines). It writes `STEPS_TICKS`
## ticks into the file `STEPS_OUT`, ten numbers a walker a tick, and ends the game.

var _out := FileAccess.open(OS.get_environment("STEPS_OUT"), FileAccess.WRITE)
var _tick := 0
## A number of its own for every walker met.
var _numbers: Dictionary[CrowdAgent, int] = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# After the crowd's own tick.
	process_physics_priority = 10000

func _physics_process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null or get_tree().paused:
		return
	_tick += 1
	for node in player.get_parent().get_children():
		var walker := node as CrowdAgent
		if walker == null or walker.is_car():
			continue
		var look: Object = walker.get("_look")
		var figure: Object = look.get("_figure")
		var stepped: Variant = figure.get("_covered")
		if stepped == null:
			# The first version of this walk kept the ground asked for, as a vector.
			var moved: Vector2 = figure.get("_moved")
			stepped = moved.length()
		var picture: Vector3i = walker.get("_picture")
		_out.store_buffer(PackedFloat32Array([_tick, _numbers.get_or_add(walker, _numbers.size()), walker.position.x, walker.position.y, stepped,
				picture.x, picture.z, 1.0 if walker.visible else 0.0, walker.velocity().x, walker.velocity().y]).to_byte_array())
	if _tick >= int(OS.get_environment("STEPS_TICKS")):
		_out.close()
		get_tree().quit()
