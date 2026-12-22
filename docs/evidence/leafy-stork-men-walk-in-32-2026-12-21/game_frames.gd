extends Node
## Keeps the pictures a running game draws, `FRAMES_RATE` for every second of the game, those between two ticks among
## them, as `frame%08d.png`: a recording (`tools/record.sh`) draws nothing between two ticks. An autoload named in a
## worktree's own git-ignored `override.cfg`, and never the game's: the README has the lines. It begins `FRAMES_FROM`
## ticks after the player is there, keeps `FRAMES_COUNT` pictures of the part `FRAMES_BOX` (left,top,wide,high) of the
## screen in the folder `FRAMES_OUT`, and quits. From then on the game makes `FRAMES_TICKS` ticks a second and not its 30,
## each as long for the game as ever, so that it draws more often than is kept: the picture kept is the first one drawn
## once its moment has come. `frames.json`
## holds the moment each was drawn at, in ticks.

var _taken: Array[Image] = []
var _at: Array[float] = []
var _last := -1
var _count := int(OS.get_environment("FRAMES_COUNT"))
var _a_tick := float(OS.get_environment("FRAMES_RATE")) / Engine.physics_ticks_per_second

func _ready() -> void:
	if OS.get_environment("FRAMES_OUT").is_empty():
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	var ticks := 0
	while ticks < int(OS.get_environment("FRAMES_FROM")):
		await get_tree().physics_frame
		if get_tree().get_first_node_in_group("player") != null and not get_tree().paused:
			ticks += 1
	# The ticks fewer and the time slower by as much: slower time alone would make every tick a shorter one.
	var ticks_a_second := int(OS.get_environment("FRAMES_TICKS"))
	Engine.time_scale = float(ticks_a_second) / Engine.physics_ticks_per_second
	Engine.physics_ticks_per_second = ticks_a_second
	RenderingServer.frame_post_draw.connect(_take)

func _take() -> void:
	var now := Engine.get_physics_frames() + Engine.get_physics_interpolation_fraction()
	var moment := floori(now * _a_tick)
	if moment == _last or _taken.size() >= _count:
		return
	_last = moment
	var box := OS.get_environment("FRAMES_BOX").split_floats(",")
	var image := get_viewport().get_texture().get_image().get_region(Rect2i(roundi(box[0]), roundi(box[1]),
			roundi(box[2]), roundi(box[3])))
	image.convert(Image.FORMAT_RGB8)
	_taken.append(image)
	_at.append(now)
	if _taken.size() == _count:
		_write.call_deferred()

func _write() -> void:
	var folder := OS.get_environment("FRAMES_OUT")
	for n in _taken.size():
		_taken[n].save_png("%s/frame%08d.png" % [folder, n])
	var file := FileAccess.open(folder + "/frames.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(_at))
	file.close()
	get_tree().quit()
