extends Node
## Closes the park of day 12 in the running game, and keeps the pictures it draws. An autoload named in a worktree's own
## git-ignored `override.cfg`, and never the game's: the README has the lines. It puts her at `CLOSE_AT` (across,down:
## shares of the park's ground from its north-west corner) `CLOSE_FROM` ticks after the player is there, has the park
## taken as reading the swing takes it, and holds down the ways of `CLOSE_WALK` (`ticks:way,...`, a way being left,
## right, up, down or a dash for none) one after the other. The keeping is `game_frames.gd`'s of
## `leafy-stork-men-walk-in-32-2026-12-21`: `FRAMES_FROM` ticks later it slows the game to `FRAMES_TICKS` ticks a second
## and keeps `FRAMES_COUNT` pictures, `FRAMES_RATE` to a second of the game, of the part `FRAMES_BOX` of the screen.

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
			if ticks == int(OS.get_environment("CLOSE_FROM")):
				_close_the_park()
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

func _close_the_park() -> void:
	var director: ResistanceDirector = get_tree().current_scene.get("_resistance")
	var happenings: ResistanceHappenings = director.get("_happenings")
	var map: CityMap = happenings.get("_map")
	var ground := map.tile_rect_to_world(ClosurePlanner.calm_area_rect(map, CityGenerator.swing_park(map)))
	var share := OS.get_environment("CLOSE_AT").split_floats(",")
	var her: Node2D = get_tree().get_first_node_in_group("player")
	her.global_position = ground.position + ground.size * Vector2(share[0], share[1])
	her.reset_physics_interpolation()
	print("[close] the park is ", ground, ", she is at ", her.global_position)
	# The day's clock starts with her first step.
	Input.action_press("move_down")
	for _tick in 6:
		await get_tree().physics_frame
	Input.action_release("move_down")
	happenings.take_the_park()
	for leg in OS.get_environment("CLOSE_WALK").split(",", false):
		var way := leg.get_slice(":", 1)
		if way != "-":
			Input.action_press("move_" + way)
		for _tick in int(leg.get_slice(":", 0)):
			await get_tree().physics_frame
		if way != "-":
			Input.action_release("move_" + way)
