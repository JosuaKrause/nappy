extends RefCounted
## Evidence probe for curly-marmot's step C, the crowd does not walk where she cannot: the real game booted on a day,
## a delivery van parked on the sidewalk south of a quiet street running across the screen as the day parks one (27px
## free up the screen of it, toward the curb, which is 20 on today's sidewalk of 64), her standing on the far sidewalk,
## and the day's crowd started again round the van and going about in real time. Each time a walker is on the van's
## sidewalk within `NEAR` px of it along the street, at most every `GAP` seconds and `FRAMES` times, a picture of `CROP`
## screen px round the van is written to the folder `STILLS_OUT` names, `frame-<n>.png`, with a `STILL` line saying when
## and where each such walker stood (px along from the van's middle, px into its sidewalk from the curb). The other
## events are hidden, so a still shows the van, the street and the crowd, and the same probe run on two checkouts shows
## the same ground.
##
## Not a suite: it draws rather than asserts, and wants a window, so it runs by name under a display:
##
##     STILLS_OUT=/tmp/out godot --path . --resolution 1280x720 res://tests/tests.tscn -- probes/curly_marmot_crowd_at_a_van_stills.gd

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
const _SCRATCH_SAVE := "user://curly_marmot_crowd_at_a_van_stills.json"
const SEED := 7132
const DAY := 2
## The picture's size in screen px, which the camera's zoom makes about half as many px of the world, and how far up the
## screen of the van's middle it is centred, in px of the world, so the curb, the strip behind the van and the road
## beside it are in the picture.
const CROP := Vector2i(640, 300)
const CROP_UP := 24.0
const NEAR := 72.0
const GAP := 1.0
const FRAMES := 8
const SETTLE := 6.0
const WATCH := 60.0
const TICKS_PER_SECOND := 60

func run(t: TestRunner) -> void:
	var out := OS.get_environment("STILLS_OUT")
	DirAccess.make_dir_recursive_absolute(out)
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(SEED))
	var booted: Boot.Booted = await seat.boot(t, _SCRATCH_SAVE, ["--seed", str(SEED), "--day", str(DAY), "--invincible"])
	var main := booted.main
	for layer: Node in main.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	var city := Boot.city(main)
	var map := city.map()
	var segment := _a_quiet_street(map)
	var rect := segment.tile_rect()
	var tile := rect.position + Vector2i(rect.size.x / 2, 4)
	var events := RunCity.events(city)
	var body := events.spawn_extra(Shipped.rows().by_id("delivery_van"), map.tile_to_world(tile))
	var van := body.position
	var her := Boot.player(main)
	her.reset_at(map.tile_to_world(rect.position + Vector2i(rect.size.x / 2, 0)), Vector2.RIGHT)
	# The day's crowd started again round the van, as it starts round her at dawn, so it is about the van from the
	# first second rather than walking in from her door.
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	RunCity.crowd(city).start_day(DAY, rng, van)
	RunCity.crowd(city).set_gates(city.streets().region_plan().gate_states())
	var across := map.lattice().across()
	var curb := across.start_px(across.index_at_px(van.y)) + across.width_px() - across.sidewalk_px()
	print("STILL street %s van at %s, %.0fpx from the curb" % [segment.key(), van, van.y - curb])
	var taken := 0
	var last := -GAP
	for tick in roundi((SETTLE + WATCH) * TICKS_PER_SECOND):
		await t.get_tree().physics_frame
		var now := float(tick) / TICKS_PER_SECOND
		if now < SETTLE or now - last < GAP or taken >= FRAMES:
			continue
		var beside: Array[String] = []
		for walker: Node in main.find_children("*", "CrowdAgent", true, false):
			var agent := walker as CrowdAgent
			if agent.is_car():
				continue
			var into := agent.position.y - curb
			if absf(agent.position.x - van.x) < NEAR and into >= 0.0 and into <= across.sidewalk_px():
				beside.append("(%.0f, %.0f)" % [agent.position.x - van.x, into])
		if beside.is_empty():
			continue
		for other in events.instances():
			other.visible = other == body
		await DrawnFrame.wait(t.get_tree())
		var image := t.get_viewport().get_texture().get_image()
		var on_screen := Vector2i(t.get_viewport().get_canvas_transform() * (van + Vector2.UP * CROP_UP))
		image.get_region(Rect2i(on_screen - CROP / 2, CROP)).save_png("%s/frame-%d.png" % [out, taken])
		print("STILL frame-%d at %.1fs: walkers beside the van at %s" % [taken, now, ", ".join(beside)])
		taken += 1
		last = now
	events.retire(body)
	booted.free_all()
	seat.end()
	t.check(taken > 0, "a walker came by the van (%d stills)" % taken)

## The first whole street running across with a road and houses, well inside the map, off the main road and away from
## her door.
func _a_quiet_street(map: CityMap) -> StreetNetwork.Segment:
	var home := map.world_to_tile(map.doorstep_world_position())
	for segment: StreetNetwork.Segment in map.street_network().segments():
		if not segment.horizontal or map.is_main_road_segment(segment) or not map.is_open(segment.tile_rect().position):
			continue
		var rect := segment.tile_rect()
		if rect.position.x < 14 or rect.position.y < 14 or (rect.position - home).length() < 16.0:
			continue
		var fits := true
		for y in range(rect.position.y, rect.end.y):
			for x in range(rect.position.x, rect.end.x):
				var tile := Vector2i(x, y)
				var wanted := GameEnums.TileType.ROAD if y - rect.position.y in [2, 3] else GameEnums.TileType.SIDEWALK
				fits = fits and map.tile_at(tile) == wanted and not map.is_obstructed(tile)
		if fits:
			return segment
	return null
