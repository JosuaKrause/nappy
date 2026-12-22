extends Node
## Counts, in a running game, the walkers on the screen who stand and how often their picture changes: an autoload named
## in a worktree's own git-ignored `override.cfg`, and never the game's. From tick `FROM_TICK` to `TO_TICK` it adds up, once
## a tick, then prints one `STANDING_REDRAWS` line. On the screen is within 640x360 px round the camera.

const REACH := Vector2(320.0, 180.0)
const FROM_TICK := 510
const TO_TICK := 1110

var _tick := 0
var _last: Dictionary[CrowdAgent, Vector3i] = {}
var _standing_ticks := 0
var _changes := 0
var _same_picture := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = 10000

func _physics_process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	var camera := get_viewport().get_camera_2d()
	if player == null or camera == null or get_tree().paused:
		return
	_tick += 1
	var middle := camera.get_screen_center_position()
	for node in player.get_parent().get_children():
		var walker := node as CrowdAgent
		if walker == null or walker.is_car() or not walker.visible:
			continue
		var picture: Vector3i = walker.get("_picture")
		var was: Vector3i = _last.get(walker, Vector3i.ZERO)
		_last[walker] = picture
		var away := (walker.position - middle).abs()
		if _tick < FROM_TICK or _tick >= TO_TICK or away.x >= REACH.x or away.y >= REACH.y or picture.z < 32:
			continue
		_standing_ticks += 1
		if was.z >= 32 and was != picture:
			_changes += 1
			# From the side the three weights are one picture.
			var side := WalkerFigure.VIEW_BY_SECTOR[picture.x] == "side"
			if side and picture.x == was.x and (picture.z - 32) % 6 == (was.z - 32) % 6:
				_same_picture += 1
	if _tick == TO_TICK:
		var seconds := float(TO_TICK - FROM_TICK) / Engine.physics_ticks_per_second
		print("STANDING_REDRAWS %.2f standing in view, %.2f changes of their picture a second, %d of %d to the same picture"
				% [float(_standing_ticks) / (TO_TICK - FROM_TICK), _changes / seconds, _same_picture, _changes])
