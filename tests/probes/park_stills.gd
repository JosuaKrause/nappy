extends Node
## Stills of whole parks as the generator makes them, with their trees, their swings and their people, one screen px to a px
## of the city: the first park of each size (one block, two, four) of three cities on the game's streets, and one of each of a
## city whose blocks are 10 by 10 tiles. It asks the city only what every build of it answers, so the same file runs on a build before
## a change and one after it.
##
## Run its scene in a window of 1100 by 1000 with --no-save --no-telemetry; PARK_STILLS_OUTPUT is a fresh folder.

const CITY: PackedScene = preload("res://scenes/world/city.tscn")
const SEEDS: Array[int] = [4242, 102, 117]
const MARGIN := 48.0

var _done := {}

func _ready() -> void:
	if not "--no-save" in OS.get_cmdline_user_args() or OS.get_environment("PARK_STILLS_OUTPUT").is_empty():
		push_error("park_stills requires --no-save and PARK_STILLS_OUTPUT")
		get_tree().quit(1)
		return
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	call_deferred("_run")

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OS.get_environment("PARK_STILLS_OUTPUT"))
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	for city_seed in SEEDS:
		await _parks_of(city_seed, {}, "")
	await _parks_of(SEEDS[0], {"block": "10x10"}, "-10x10")
	get_tree().quit(0)

func _parks_of(city_seed: int, sizes: Dictionary, named: String) -> void:
	var map := CityGenerator.generate(city_seed, StreetLattice.new(CitySizes.read(sizes)))
	var city := RunCity.new_city(CITY)
	add_child(city)
	RunCity.build(city, RunCity.started_run(city_seed), map)
	city.scenery.set_process(false)
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), 1)
	var rng := RandomNumberGenerator.new()
	rng.seed = city_seed
	city.start_day(state, 1, rng)
	city.people_the_parks([] as Array[Rect2i])
	var camera := Camera2D.new()
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(camera)
	camera.make_current()
	for block: Vector2i in map.blocks_with_plans():
		var layout := map.layout_of(block)
		if map.starting_purpose(block) != GameEnums.BlockPurpose.PARK:
			continue
		var lawn := map.tile_rect_to_world(layout.open_ground())
		var kind := "%dx%d%s" % [int(lawn.size.x), int(lawn.size.y), named]
		if _done.has([kind, city_seed]):
			continue
		_done[[kind, city_seed]] = true
		var view := lawn.grow(MARGIN)
		camera.position = lawn.get_center()
		camera.force_update_scroll()
		city.scenery.update(view, true)
		for _frame in 5:
			await DrawnFrame.wait(get_tree())
		var image := get_viewport().get_texture().get_image()
		var middle := Vector2i(image.get_size() / 2)
		var half := Vector2i(view.size / 2.0)
		image.get_region(Rect2i(middle - half, half * 2).intersection(Rect2i(Vector2i.ZERO, image.get_size()))).save_png(
				OS.get_environment("PARK_STILLS_OUTPUT").path_join("%s-seed%d.png" % [kind, city_seed]))
		print("PARK_STILLS ", kind, " ", city_seed, " ", block)
	camera.free()
	city.free()
	await get_tree().process_frame
