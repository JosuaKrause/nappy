extends RefCounted
## Evidence probe for curly-marmot's step that says where a body stands across its sidewalk: the real game booted on a
## day, its clock all but stopped, and on one street running up the screen and one running across it every row that
## parks put on the tile beside the curb of each sidewalk, as the day puts it, with her walking up to it from behind.
## One picture of `CROP` screen pixels at the game's own size for each, named `<row>-<street>-<sidewalk>.png`, written
## to the folder `STILLS_OUT` names. The other events and the crowd are hidden, so a still shows one body, her and the
## street, and the same probe run on two checkouts shows the same ground.
##
## Not a suite: it draws rather than asserts, and wants a window, so it runs by name under a display:
##
##     STILLS_OUT=/tmp/out godot --path . --resolution 1280x720 res://tests/tests.tscn -- probes/curly_marmot_parked_stills.gd

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
const _SCRATCH_SAVE := "user://curly_marmot_parked_stills.json"
const SEED := 7132
const DAY := 2
const CROP := Vector2i(300, 300)
const ROWS: Array[String] = ["delivery_van", "repair_van", "ice_cream_van", "night_raid", "skip", "moving_van", "food_cart"]
## How far behind the middle of the body she is.
const HER_DISTANCE := 84.0

func run(t: TestRunner) -> void:
	var out := OS.get_environment("STILLS_OUT")
	DirAccess.make_dir_recursive_absolute(out)
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(SEED))
	var booted: Boot.Booted = await seat.boot(t, _SCRATCH_SAVE, ["--seed", str(SEED), "--day", str(DAY)], null, true)
	Engine.time_scale = Boot.STILL_SCALE
	var main := booted.main
	for layer: Node in main.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	var city := Boot.city(main)
	var map := city.map()
	for horizontal: bool in [false, true]:
		var segment := _a_quiet_street(map, horizontal)
		for high: bool in [false, true]:
			for row_id in ROWS:
				await _still(t, main, map, segment, high, row_id, out)
	Engine.time_scale = 1.0
	booted.free_all()
	seat.end()
	t.check(true, "the stills are written")

## The first whole street of its axis with a road and houses, well inside the map and off the main road.
func _a_quiet_street(map: CityMap, horizontal: bool) -> StreetNetwork.Segment:
	var home := map.world_to_tile(map.doorstep_world_position())
	for segment: StreetNetwork.Segment in map.street_network().segments():
		if segment.horizontal != horizontal or map.is_main_road_segment(segment) or not map.is_open(segment.tile_rect().position):
			continue
		var rect := segment.tile_rect()
		if rect.position.x < 14 or rect.position.y < 14 or (rect.position - home).length() < 16.0:
			continue
		var fits := true
		for y in range(rect.position.y, rect.end.y):
			for x in range(rect.position.x, rect.end.x):
				var tile := Vector2i(x, y)
				var across := y - rect.position.y if horizontal else x - rect.position.x
				var wanted := GameEnums.TileType.ROAD if across in [2, 3] else GameEnums.TileType.SIDEWALK
				fits = fits and map.tile_at(tile) == wanted and not map.is_obstructed(tile)
		if fits:
			return segment
	return null

func _still(t: TestRunner, main: Node, map: CityMap, segment: StreetNetwork.Segment, high: bool, row_id: String,
		out: String) -> void:
	var events := RunCity.events(Boot.city(main))
	var rect := segment.tile_rect()
	var lane := 4 if high else 1
	var tile := rect.position + (Vector2i(rect.size.x / 2, lane) if segment.horizontal else Vector2i(lane, rect.size.y / 2))
	var at := map.tile_to_world(tile)
	var along := Vector2.RIGHT if segment.horizontal else Vector2.DOWN
	var inward := Vector2(map.pavement_inward(tile))
	var body := events.spawn_extra(Shipped.rows().by_id(row_id), at)
	var her := Boot.player(main)
	her.reset_at(at + inward * Tuning.TILE_SIZE * 0.5 - along * HER_DISTANCE, along)
	for _frame in 4:
		await t.get_tree().physics_frame
	for other in events.instances():
		other.visible = other == body
	for walker: Node in main.find_children("*", "CrowdAgent", true, false):
		(walker as CanvasItem).visible = false
	var camera := her.get_node("Camera2D") as Camera2D
	camera.reset_smoothing()
	for _frame in 3:
		await DrawnFrame.wait(t.get_tree())
	var image := t.get_viewport().get_texture().get_image()
	var middle := at + inward * Tuning.TILE_SIZE * 0.5 - along * HER_DISTANCE * 0.4
	var on_screen := Vector2i(t.get_viewport().get_canvas_transform() * middle)
	var crop := Rect2i(on_screen - CROP / 2, CROP)
	image.get_region(crop).save_png("%s/%s-%s-%s.png" % [out, row_id, "across" if segment.horizontal else "up",
			"high" if high else "low"])
	if row_id == ROWS[0]:
		image.save_png("%s/whole-%s-%s.png" % [out, "across" if segment.horizontal else "up", "high" if high else "low"])
		print("STILL street %s at %s, %s" % [segment.key(), tile, "across" if segment.horizontal else "up"])
	events.retire(body)
