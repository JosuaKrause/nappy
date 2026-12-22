extends Node
## Keeps every picture the running game draws for a while, as `frame%08d.png`, for `drift.py`: a burst
## (`--press snapshot_burst`) writes as it goes and takes too few, and a recording (`tools/record.sh`) draws
## once a tick. An autoload named in a worktree's own git-ignored `override.cfg`, and never the game's: the
## README has the lines. It begins once she walks `FOOT_WAY` (`east`, `north`) at her whole speed. `FOOT_COUNT`
## says how many pictures to take and `FOOT_OUT` the folder they go to. From then on the game runs at `FOOT_SPEED` of its own speed, since
## reading a picture back takes longer than a tick: more pictures of the same motion, each between two ticks as
## at full speed. `frames.json` holds the time of each and how far into its tick
## it was drawn.

var _taken: Array[Image] = []
var _told: Array[Dictionary] = []
var _count := int(OS.get_environment("FOOT_COUNT"))

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var way := Vector2.RIGHT if OS.get_environment("FOOT_WAY") == "east" else Vector2.UP
	while true:
		await get_tree().physics_frame
		var parent := get_tree().get_first_node_in_group("player") as CharacterBody2D
		if parent != null and parent.velocity.dot(way) > 91.0:
			break
	Engine.time_scale = float(OS.get_environment("FOOT_SPEED"))
	RenderingServer.frame_post_draw.connect(_take)

func _take() -> void:
	if _taken.size() >= _count:
		return
	var image := get_viewport().get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	_taken.append(image)
	_told.append({"usec": Time.get_ticks_usec(), "into_the_tick": Engine.get_physics_interpolation_fraction()})
	if _taken.size() == _count:
		_write.call_deferred()

func _write() -> void:
	var folder := OS.get_environment("FOOT_OUT")
	for n in _taken.size():
		_taken[n].save_png("%s/frame%08d.png" % [folder, n])
	var file := FileAccess.open(folder + "/frames.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(_told))
	file.close()
	get_tree().quit()
