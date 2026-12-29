extends Node2D
## Bounded runtime fixture: production drawing nodes, enlarged for review, with real draw counters.

const RecordingRoofDrawer := preload("res://tests/recording_roof_drawer.gd")
const EastWestStreet := preload("res://tests/east_west_street.gd")

## The seconds after the start from which drawings are counted: past the street musicians' warning, at whose end each draws itself once more.
const COUNTED_FROM := 4.0

var _started := 0
var _frames: Array = []
var _counts := {}
var _capturing := false
var _finishing := true
var _recording := false
var _fixtures: Node2D
var _building: Building
## What the fixture's roof was told to stand: the drawer is handed to the building as the city hands
## its own, and stands each unit for real.
var _roof := RecordingRoofDrawer.new()
var _water: SceneryWater
## The harbor's water the fixture's surface draws from, on a clock that pauses with the fixtures.
var _harbor: HarborWater
var _events: Array[EventInstance] = []
## What each event's drawer saw built, by event.
var _seen: Dictionary[EventInstance, SeeingDrawer] = {}
var _output := OS.get_environment("SCENERY_CAPTURE_OUTPUT")
## The library the fixture's events draw from, holding their page as a manager would.
var _atlas := AtlasLibrary.new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	assert(not _output.is_empty() and "--no-save" in OS.get_cmdline_user_args())
	assert(DirAccess.make_dir_recursive_absolute(_output) == OK)
	_atlas.acquire(&"events")
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, true)
	_fixtures = Node2D.new()
	_fixtures.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_fixtures)
	_roof.real = RoofDrawer.new(_atlas)
	_building = Building.new(FrontGrid.new())
	_building.equip(_atlas, _roof, FrontDrawer.new(_atlas))
	_building.stand_on(Rect2i(), Vector2(192, 192), _building.look_variant(),
			GameEnums.BlockPurpose.INDUSTRIAL, 64)
	_building.position = Vector2(205, 438)
	_building.scale = Vector2.ONE * 1.7
	_fixtures.add_child(_building)
	# Equipped as the city equips it, the building waits for the residency, which stands a building
	# in view up.
	_building.residence().set_resident(true)
	for variant in 200:
		if not _rotors().is_empty():
			break
		_building.draw_as(_building.district(), variant + 1, _building.height())
	assert(not _rotors().is_empty())
	_watch(_building, "building_static")
	for entry in _roof.standing():
		_watch(entry.object, "roof_static")
	for layer in _rotors():
		_watch(layer, "roof_rotor")
	_event("busker", false, Vector2(670, 400), 2.0)
	_event("busker", true, Vector2(1100, 400), 2.0)
	var steps := EventSteps.new()
	steps.events = _events
	_fixtures.add_child(steps)
	_watch_the_events()
	_water = SceneryWater.new()
	_water.position = Vector2(40, 495)
	_water.scale = Vector2.ONE * 1.3
	_fixtures.add_child(_water)
	var cells: Array[Vector2i] = []
	for y in 4:
		for x in 8:
			cells.append(Vector2i(x, y))
	_harbor = HarborWater.new(0.0)
	_fixtures.add_child(_harbor)
	var clock := WaterClock.new()
	clock.name = "WaterClock"
	clock.water = _harbor
	_fixtures.add_child(clock)
	_water.use_water(_harbor)
	_water.configure(cells, TileGrid.even())
	_watch(_water, "water_surface")
	if DisplayServer.get_name() == "headless":
		print("Fixture construction passed; drawing requires a display")
		get_tree().quit()
		return
	_started = Time.get_ticks_usec()
	_finishing = false

func _exit_tree() -> void:
	if _fixtures != null:
		_atlas.release(&"events")

## The water's clock as the ground keeps it: advanced on its own process frames, which pause with
## the fixtures, and handed to the water.
class WaterClock extends Node:
	## The view of the player's that the fixture's cells lie in.
	const VIEW := Rect2(0.0, -192.0, 640.0, 360.0)
	var water: HarborWater
	var elapsed := 0.0

	func _process(delta: float) -> void:
		elapsed += delta
		water.show_to(VIEW, elapsed)

## Steps the events on the physics tick, as their manager does, which pauses with the fixtures.
class EventSteps extends Node:
	var events: Array[EventInstance]

	func _physics_process(delta: float) -> void:
		for event in events:
			event.step(delta)

## The turning rotor of every vent the building was told to stand.
func _rotors() -> Array[SceneryLayer]:
	var rotors: Array[SceneryLayer] = []
	for entry in _roof.standing():
		var object: Building.RoofObject = entry.object
		if object.rotor != null:
			rotors.append(object.rotor)
	return rotors

## The event's own drawer, which paints as the real one does and keeps the scenery it was asked to
## build, so the probe finds the layers a figure stands as without asking the event.
class SeeingDrawer extends EventDrawer:
	var sceneries: Array[EventScenery] = []

	## Overrides EventDrawer.scenery.
	func scenery(picture: String, mirrored := false) -> EventScenery:
		var built := super(picture, mirrored)
		sceneries.append(built)
		return built

func _event(id: String, vertical: bool, at: Vector2, factor: float) -> void:
	var event := EventInstance.new()
	var drawer := SeeingDrawer.new(_atlas)
	event.setup(Shipped.rows().by_id(id), at, PackedVector2Array(), Vector2.RIGHT,
			EventSurroundings.new().reading(Shipped.rows()) \
			.on(EastWestStreet.new() if vertical else WorldMap.open_ground()) \
				.drawn_from(_atlas) \
				.drawing_through(drawer))
	event.scale = Vector2.ONE * factor
	_fixtures.add_child(event)
	_events.append(event)
	_seen[event] = drawer
	_watch(event, id + "_owner")

## Watches every scenery layer of the events, by kind, a frame and a drawn frame after they are made.
func _watch_the_events() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	for event in _events:
		var id := event.row_id()
		for scenery in _seen[event].sceneries:
			var split: Array = await _split_by_animation(event, scenery)
			for layer: SceneryLayer in split[1]:
				_watch(layer, id + "_static")
			for layer: SceneryLayer in split[0]:
				_watch(layer, id + "_motion")

## The layers `scenery` holds as `[moving, still]`: the moving ones are the layers its
## `set_frame()` draws again when it turns them, counted off each layer's `draw` signal; the still
## ones the rest. `event`'s own process frame, which shows its clock's frame, is held meanwhile, and
## its next one puts its frame back.
func _split_by_animation(event: EventInstance, scenery: EventScenery) -> Array:
	var layers: Array[SceneryLayer] = []
	for child in scenery.get_children():
		if child is SceneryLayer:
			layers.append(child)
	event.set_process(false)
	scenery.set_frame(true)
	await get_tree().process_frame
	var drawn := {}
	var counters := {}
	for layer in layers:
		drawn[layer] = 0
		counters[layer] = func() -> void: drawn[layer] += 1
		layer.draw.connect(counters[layer])
	scenery.set_frame(false)
	await get_tree().process_frame
	for layer in layers:
		layer.draw.disconnect(counters[layer])
	event.set_process(true)
	var moving: Array[SceneryLayer] = []
	moving.assign(layers.filter(func(l: SceneryLayer) -> bool: return drawn[l] > 0))
	var still: Array[SceneryLayer] = []
	still.assign(layers.filter(func(l: SceneryLayer) -> bool: return not moving.has(l)))
	return [moving, still]

func _watch(item: CanvasItem, key: String) -> void:
	_counts[key] = 0
	item.draw.connect(func() -> void:
		if _recording:
			_counts[key] += 1)

func _process(_delta: float) -> void:
	if _finishing:
		return
	var elapsed := float(Time.get_ticks_usec() - _started) / 1000000.0
	if elapsed > 12.0:
		push_error("runtime capture exceeded its deadline")
		get_tree().quit(1)
		return
	if elapsed < COUNTED_FROM or _capturing:
		return
	_recording = true
	if _frames.size() >= 36:
		_finishing = true
		_finish(elapsed - COUNTED_FROM)
	elif elapsed - COUNTED_FROM >= float(_frames.size()) / 12.0:
		_capture()

func _capture() -> void:
	_capturing = true
	await DrawnFrame.wait(get_tree())
	var elapsed := float(Time.get_ticks_usec() - _started) / 1000000.0 - COUNTED_FROM
	var filename := "frame-%03d.png" % _frames.size()
	assert(get_viewport().get_texture().get_image().save_png(_output.path_join(filename)) == OK)
	_frames.append({"file": filename, "elapsed_seconds": elapsed})
	_capturing = false

func _finish(duration: float) -> void:
	_recording = false
	var before := [_building._vent_timer, _ripple_clock(), _events[0].clock()]
	get_tree().paused = true
	await get_tree().create_timer(0.25, true).timeout
	var paused := [_building._vent_timer, _ripple_clock(), _events[0].clock()]
	get_tree().paused = false
	await get_tree().create_timer(0.15, true).timeout
	var resumed := [_building._vent_timer, _ripple_clock(), _events[0].clock()]
	var static_held := true
	for key: String in _counts:
		if key.ends_with("static") or key.ends_with("owner") or key == "water_surface":
			static_held = static_held and _counts[key] == 0
	var animated: bool = _counts.roof_rotor > 0 and _counts.busker_motion > 0
	var metadata := {"schema_version": 1, "frames": _frames, "duration_seconds": duration,
		"target_fps": 12, "status": "complete", "reason": "frame_cap",
		"context": "Synthetic layout of production nodes; roof 1.7x, figures 2x, water 1.3x",
		"draw_counts": _counts, "static_held": static_held, "animated": animated,
		"paused_clocks_held": before == paused, "resumed_clocks": resumed,
		"engine": Engine.get_version_info(), "arguments": Array(OS.get_cmdline_args())}
	var file := FileAccess.open(_output.path_join("burst.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(metadata, "  ") + "\n")
	file.close()
	print("SCENERY_RUNTIME " + JSON.stringify(metadata.duplicate().merged({"frames": _frames.size()}, true)))
	get_tree().quit(0 if static_held and animated and before == paused and resumed != paused else 1)

## Where the water is in its animation: the clock the shader of its picture is drawing with.
func _ripple_clock() -> float:
	var picture := (_harbor.get_node("Picture/Picture0") as CanvasItem).material as ShaderMaterial
	return float(picture.get_shader_parameter("now"))

func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color("292f35"))
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(30, 35), "SCENERY ANIMATION — production-node fixture (enlarged)",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 25)
	for label: Array in [[Vector2(40, 80), "Roof vent · 1.7x"],
			[Vector2(475, 110), "Street musician, on both kinds of street · 2x"],
			[Vector2(40, 478), "The harbor's live water · 1.3x"],
			[Vector2(475, 610), "Only small details change their drawing."],
			[Vector2(475, 642), "Source artwork, timing and body geometry retained."]]:
		draw_string(font, label[0], label[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 19)
