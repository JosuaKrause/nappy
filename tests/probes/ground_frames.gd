extends Node
## Real-process-frame residency coverage of the ground.
## Run its scene with --no-save --no-telemetry; GROUND_FRAMES_OUTPUT is a fresh JSON path.
## Coverage runs in the ground mode --ground-mode names (2 when absent): mode 2 fails on any frame
## that prepares a second region outside the guard, and mode 3 on stepping that never spans frames.

const CITY: PackedScene = preload("res://scenes/world/city.tscn")
## The world rectangle the camera shows, read off the viewport rather than asked of the residency.
const CameraWorldView := preload("res://tests/probes/camera_world_view.gd")
var _city: City
var _failures: Array[String] = []
var _started := 0
var _rendered := false
var _forced_draws := 0

func _ready() -> void:
	_started = Time.get_ticks_msec()
	_rendered = DisplayServer.get_name() != "headless"
	if not "--no-save" in OS.get_cmdline_user_args() \
			or OS.get_environment("GROUND_FRAMES_OUTPUT").is_empty():
		push_error("ground_frames requires --no-save and GROUND_FRAMES_OUTPUT")
		get_tree().quit(1)
		return
	if _rendered:
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	call_deferred("_run")

func _process(_delta: float) -> void:
	if Time.get_ticks_msec() - _started > 120000:
		push_error("ground_frames exceeded its two-minute deadline")
		get_tree().quit(1)

func _run() -> void:
	var run := RunCity.started_run(4242)
	_city = RunCity.new_city(CITY)
	add_child(_city)
	RunCity.build(_city, run, CityGenerator.generate(4242, Lattices.game()))
	_city.scenery.set_process(false)
	_city.hide()
	var facing_only := OS.get_environment("GROUND_FRAMES_FACING_ONLY") == "1"
	_city.show()
	var coverage: Array[Dictionary] = []
	if facing_only:
		coverage.append(await _coverage(60, Vector2.RIGHT, true))
	else:
		for rate: int in [15, 30, 60]:
			for direction: Vector2 in [Vector2.DOWN, Vector2.RIGHT, Vector2.ONE.normalized()]:
				coverage.append(await _coverage(rate, direction))
	var result := {"engine": Engine.get_version_info(), "processor": OS.get_processor_name(),
		"display": DisplayServer.get_name(), "renderer": RenderingServer.get_current_rendering_driver_name(),
		"viewport_size": str(get_viewport().get_visible_rect().size), "forced_draws": _forced_draws,
		"coverage": coverage, "failures": _failures,
		"source_sha256": _hashes(), "elapsed_ms": Time.get_ticks_msec() - _started}
	var output := FileAccess.open(OS.get_environment("GROUND_FRAMES_OUTPUT"), FileAccess.WRITE)
	output.store_string(JSON.stringify(result, "  ") + "\n")
	output.close()
	_city.free()
	print("GROUND_FRAMES " + JSON.stringify(result))
	get_tree().quit(int(not _failures.is_empty()))

func _coverage(rate: int, direction: Vector2, reverse_look_ahead := false) -> Dictionary:
	var ground := _city.scenery_ground
	var at := _city.map().doorstep_world_position()
	var initial := at
	var extent := Tuning.VIEW_HALF_EXTENT * 2
	ground.clear()
	var camera := Camera2D.new()
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	# This fixture moves the camera directly in process frames; interpolation would render
	# an older physics transform rather than the bounds whose coverage it is asserting.
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera.zoom = get_viewport().get_visible_rect().size / extent
	add_child(camera)
	camera.position = at
	camera.force_update_scroll()
	_city.scenery.update(Rect2(at - extent / 2, extent), true)
	ground.worst_step_usec = 0
	var prepared_regions := 0
	var catchups := _city.scenery.ordinary_guard_preparations
	var misses := 0
	var pending_frames := 0
	var updates: Array[int] = []
	var frames: Array[int] = []
	var pending_owners := {}
	var completed_across_frames := 0
	var most_ordinary_in_a_frame := 0
	var ordinary_beside_guard := 0
	# Two running-speed legs with a facing reversal. This is a camera stress itinerary, not
	# a playable/survival route. Engine frames really advance, unlike synchronous test models.
	var total_frames := rate * 30
	for frame in total_frames:
		await get_tree().process_frame
		at += direction * (168.0 / rate) * (1 if frame < total_frames / 2 else -1)
		var view := Rect2(at - extent / 2, extent)
		if reverse_look_ahead and frame >= total_frames / 2:
			view.position -= direction * 92
		# Taken outside the timed span, like the classification after the draw below.
		var resident_before := ground.chunks().duplicate()
		var relocating := _city.scenery.view().get_center().distance_to(view.get_center()) \
				> SceneryResidency.GUARD_MARGIN
		var tick := Time.get_ticks_usec()
		camera.position = view.get_center()
		camera.force_update_scroll()
		var actual := CameraWorldView.of(_city.get_viewport())
		if not actual.is_equal_approx(view):
			_failures.append("rendered viewport and checked camera view differ")
			break
		if _city.scenery._pending or view.size != _city.scenery.view().size \
				or view.get_center().distance_to(_city.scenery.view().get_center()) >= 16:
			_city.scenery.update(view)
		updates.append(Time.get_ticks_usec() - tick)
		for key: Vector2i in ground.pending():
			if not pending_owners.has(key):
				pending_owners[key] = frame
			pending_frames += 1
		for key: Vector2i in pending_owners.keys():
			if ground.chunks().has(key):
				completed_across_frames += int(frame > pending_owners[key])
				pending_owners.erase(key)
		for key in ground.keys_in(view):
			misses += int(not ground.chunks().has(key))
		await _draw_frame()
		frames.append(Time.get_ticks_usec() - tick)
		# The guard's own regions are the new ones its rectangle reaches; the guard counter
		# also counts buildings and decals, so it cannot tell ground apart. A relocation
		# prepares its whole destination at once in every mode, so it is not counted.
		var guarded := 0
		var ordinary := 0
		var guard := _city.scenery.view().grow(SceneryResidency.GUARD_MARGIN)
		for key: Vector2i in ground.chunks():
			prepared_regions += int(not resident_before.has(key))
			if not relocating and not resident_before.has(key):
				if guard.intersects(SceneryGround.bounds(key, _city.map().grid())):
					guarded += 1
				else:
					ordinary += 1
		most_ordinary_in_a_frame = maxi(most_ordinary_in_a_frame, ordinary)
		ordinary_beside_guard += int(guarded > 0 and ordinary > 0)
	if misses:
		_failures.append("coverage gaps")
	if ground.mode() == SceneryGround.Mode.STEPPED and completed_across_frames == 0:
		_failures.append("no real-frame stepped completions")
	if ground.mode() == SceneryGround.Mode.ONE \
			and (most_ordinary_in_a_frame > 1 or ordinary_beside_guard > 0):
		_failures.append("mode 2 prepared a second region in one frame outside the guard")
	camera.free()
	return {"ground_mode": ground.mode(), "modeled_hz": rate, "direction": str(direction),
		"look_ahead_reversal_px": 92 if reverse_look_ahead else 0,
		"frames": frames.size(), "missing_regions": misses,
		"pending_frame_observations": pending_frames, "completed_across_frames": completed_across_frames,
		"prepared_regions": prepared_regions,
		"guard_catchups": _city.scenery.ordinary_guard_preparations - catchups,
		"most_ordinary_regions_in_a_frame": most_ordinary_in_a_frame,
		"frames_with_ordinary_beside_guard": ordinary_beside_guard,
		"end_distance_from_start": at.distance_to(initial),
		"update_usec": _distribution(updates), "through_draw_usec": _distribution(frames),
		"worst_ground_step_usec": ground.worst_step_usec}

func _draw_frame() -> void:
	if _rendered:
		_forced_draws += int(await DrawnFrame.wait(get_tree()))
	else:
		await get_tree().process_frame

func _distribution(values: Array[int]) -> Dictionary:
	if values.is_empty():
		return {"count": 0}
	values.sort()
	var sum := 0
	for value in values:
		sum += value
	return {"count": values.size(), "sum": sum, "median": values[values.size() / 2],
		"p95": values[mini(values.size() - 1, ceili(values.size() * 0.95) - 1)],
		"max": values[-1]}

func _hashes() -> Dictionary:
	var hashes := {}
	for path: String in ["src/city/scenery_ground.gd", "src/city/scenery_residency.gd",
			"src/city/city.gd", "src/city/scenery_water.gd", "src/city/south_water_tile.gd",
			"src/city/scenery_region.gd", "tests/probes/ground_frames.gd"]:
		hashes[path] = FileAccess.get_sha256("res://" + path)
	return hashes
