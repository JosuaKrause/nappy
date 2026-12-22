extends Node
## What laying the ground costs, in a window: the time to prepare a region, the frame that first draws
## regions just laid, the frame of a steady view over a resident ground, and the frames of a walk that
## streams regions in. It asks the ground only for what every build of it answers (`prepare()`,
## `clear()`, `chunks()`, `keys_in()`, `configure()`), so the same file runs on a build before a change and after it.
##
## Run its scene with --no-save --no-telemetry --disable-vsync, in a window; GROUND_LAYING_OUTPUT is a
## fresh path the numbers are written to as one JSON object. A time is the minimum of runs that alternate
## between the builds: the machine is shared, so a single run says little.

const CITY: PackedScene = preload("res://scenes/world/city.tscn")
const PASSES := 6
const STEADY_FRAMES := 240
const WALK_FRAMES := 600

var _city: City
var _camera: Camera2D
var _drawn := 0

func _ready() -> void:
	if not "--no-save" in OS.get_cmdline_user_args() \
			or OS.get_environment("GROUND_LAYING_OUTPUT").is_empty():
		push_error("ground_laying requires --no-save and GROUND_LAYING_OUTPUT")
		get_tree().quit(1)
		return
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	call_deferred("_run")

func _run() -> void:
	var run := RunCity.started_run(4242)
	_city = RunCity.new_city(CITY)
	add_child(_city)
	RunCity.build(_city, run, CityGenerator.generate(4242, Lattices.game()))
	_city.scenery.set_process(false)
	var extent := Tuning.VIEW_HALF_EXTENT * 2.0
	_camera = Camera2D.new()
	_camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_camera.zoom = get_viewport().get_visible_rect().size / extent
	add_child(_camera)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var ground := _city.scenery_ground
	var center := _city.map().doorstep_world_position()
	_look_at(center)
	# Regions round the doorstep and along the shore, the two kinds the ground draws.
	var keys: Array[Vector2i] = []
	var home := ground.keys_in(Rect2(center - extent, extent * 2.0))
	keys.append_array(home)
	var shore_y := ceili(float(_city.map().size_in_tiles().y) / SceneryGround.CHUNK_TILES)
	for x in 4:
		keys.append(Vector2i(home[0].x + x, shore_y))
	var prepares: Array[int] = []
	var first_frames: Array[int] = []
	var passes: Array[int] = []
	for pass_index in PASSES + 1:
		ground.clear()
		await _frame()
		var started := Time.get_ticks_usec()
		var each: Array[int] = []
		for key in keys:
			var at := Time.get_ticks_usec()
			ground.prepare(key)
			each.append(Time.get_ticks_usec() - at)
		var laid := Time.get_ticks_usec() - started
		await _frame()
		var through := Time.get_ticks_usec() - started
		if pass_index == 0:
			continue
		prepares.append_array(each)
		passes.append(laid)
		first_frames.append(through - laid)
	var steady: Array[int] = []
	var render_cpu: Array[float] = []
	for key in keys:
		ground.prepare(key)
	for _frame_index in 30:
		await _frame()
	for _frame_index in STEADY_FRAMES:
		var at := Time.get_ticks_usec()
		await _frame()
		steady.append(Time.get_ticks_usec() - at)
		render_cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(
				get_viewport().get_viewport_rid()))
	var firsts := _first_preparations()
	var wide := await _wide(center, extent)
	var walk := await _walk(center, extent)
	var result := {"engine": Engine.get_version_info().string, "display": DisplayServer.get_name(),
		"renderer": RenderingServer.get_current_rendering_driver_name(),
		"processor": OS.get_processor_name(), "regions": keys.size(), "drawn_by_the_wait": _drawn,
		"prepare_usec": _distribution(prepares), "pass_laid_usec": _distribution(passes),
		"first_draw_frame_usec": _distribution(first_frames),
		"steady_frame_usec": _distribution(steady), "steady_render_cpu_ms": _floats(render_cpu),
		"configure_usec": firsts.configures, "first_prepare_usec": firsts.prepares, "wide": wide, "walk_frame_usec": walk.frames, "walk_update_usec": walk.updates,
		"walk_prepared": walk.prepared}
	var output := FileAccess.open(OS.get_environment("GROUND_LAYING_OUTPUT"), FileAccess.WRITE)
	output.store_string(JSON.stringify(result, "  ") + "\n")
	output.close()
	print("GROUND_LAYING " + JSON.stringify(result))
	_city.free()
	_camera.free()
	get_tree().quit(0)

## The time to make the ground ready for a day's city, and then to prepare every region of the city for the first time, as
## she meets them in play: `configure()` drops all that was worked out before. A region's time is the least of three.
func _first_preparations() -> Dictionary:
	var ground := _city.scenery_ground
	var configures: Array[int] = []
	var least := {}
	for _pass in 3:
		var started := Time.get_ticks_usec()
		ground.configure(_city.map(), _city.scenery_ground_source, ground.tile_set())
		configures.append(Time.get_ticks_usec() - started)
		var last := SceneryGround.key_for(_city.map().size_in_tiles() - Vector2i.ONE)
		for y in last.y + 1:
			for x in last.x + 1:
				var key := Vector2i(x, y)
				var at := Time.get_ticks_usec()
				ground.prepare(key)
				least[key] = mini(least.get(key, 1 << 30) as int, Time.get_ticks_usec() - at)
				ground.release(key)
	var prepares: Array[int] = []
	prepares.assign(least.values())
	return {"configures": _distribution(configures), "prepares": _distribution(prepares)}

func _wide(center: Vector2, extent: Vector2) -> Dictionary:
	var rid := get_viewport().get_viewport_rid()
	var found := {}
	for widening: float in [1.0, 2.0]:
		_camera.zoom = get_viewport().get_visible_rect().size / (extent * widening)
		_look_at(center)
		var view := Rect2(center - extent * widening / 2.0, extent * widening)
		for key in _city.scenery_ground.keys_in(view):
			_city.scenery_ground.prepare(key)
		_city.scenery.update(view, true)
		for _i in 30:
			await _frame()
		var frames: Array[int] = []
		var gpu: Array[float] = []
		for _i in STEADY_FRAMES:
			var at := Time.get_ticks_usec()
			await _frame()
			frames.append(Time.get_ticks_usec() - at)
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		found["x%d" % int(widening)] = {"frame_usec": _distribution(frames), "gpu_ms": _floats(gpu),
			"draw_calls": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			"objects": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
			"texture_mb": snappedf(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0, 0.1),
			"video_mb": snappedf(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0, 0.1)}
	_camera.zoom = get_viewport().get_visible_rect().size / extent
	return found

func _walk(from: Vector2, extent: Vector2) -> Dictionary:
	var ground := _city.scenery_ground
	ground.clear()
	var at := from
	_city.scenery.update(Rect2(at - extent / 2.0, extent), true)
	var frames: Array[int] = []
	var updates: Array[int] = []
	var prepared := 0
	for frame in WALK_FRAMES:
		await get_tree().process_frame
		at += Vector2.RIGHT * (168.0 / 60.0) * (1 if frame < WALK_FRAMES / 2 else -1)
		var before := ground.chunks().size()
		var tick := Time.get_ticks_usec()
		_look_at(at)
		var view := Rect2(at - extent / 2.0, extent)
		_city.scenery.update(view)
		updates.append(Time.get_ticks_usec() - tick)
		await _frame()
		frames.append(Time.get_ticks_usec() - tick)
		prepared += maxi(0, ground.chunks().size() - before)
	return {"frames": _distribution(frames), "updates": _distribution(updates), "prepared": prepared}

func _look_at(place: Vector2) -> void:
	_camera.position = place
	_camera.force_update_scroll()

func _frame() -> void:
	_drawn += int(await DrawnFrame.wait(get_tree()))

func _floats(values: Array[float]) -> Dictionary:
	values.sort()
	return {"median": snappedf(values[values.size() / 2], 0.001), "min": snappedf(values[0], 0.001),
		"max": snappedf(values[-1], 0.001)}

func _distribution(values: Array[int]) -> Dictionary:
	values.sort()
	var sum := 0
	for value in values:
		sum += value
	return {"count": values.size(), "sum": sum, "min": values[0], "median": values[values.size() / 2],
		"p95": values[mini(values.size() - 1, ceili(values.size() * 0.95) - 1)], "max": values[-1]}
