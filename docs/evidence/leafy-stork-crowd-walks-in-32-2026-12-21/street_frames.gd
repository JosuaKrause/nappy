extends Node
## Keeps every picture the running game draws of a street she stands in, as `frame%08d.png`, for `drift.py`: a
## recording (`tools/record.sh`) draws nothing between two ticks. An autoload named in a worktree's own git-ignored
## `override.cfg`, and never the game's: the README has the lines. It begins `FOOT_TICK` ticks after she is there
## and keeps `FOOT_COUNT` pictures in the folder `FOOT_OUT`. From then on the game runs at `FOOT_SPEED` of its own
## speed, since reading a picture back takes longer than a tick: more pictures of the same motion, each between two
## ticks as at full speed. `frames.json` holds how far into its tick each was drawn.

var _taken: Array[Image] = []
var _into: Array[float] = []
var _count := int(OS.get_environment("FOOT_COUNT"))

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var ticks := 0
	while ticks < int(OS.get_environment("FOOT_TICK")):
		await get_tree().physics_frame
		if get_tree().get_first_node_in_group("player") != null and not get_tree().paused:
			ticks += 1
	Engine.time_scale = float(OS.get_environment("FOOT_SPEED"))
	RenderingServer.frame_post_draw.connect(_take)

func _take() -> void:
	if _taken.size() >= _count:
		return
	var image := get_viewport().get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	_taken.append(image)
	_into.append(Engine.get_physics_interpolation_fraction())
	if _taken.size() == _count:
		_write.call_deferred()

func _write() -> void:
	var folder := OS.get_environment("FOOT_OUT")
	for n in _taken.size():
		_taken[n].save_png("%s/frame%08d.png" % [folder, n])
	var file := FileAccess.open(folder + "/frames.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(_into))
	file.close()
	get_tree().quit()
