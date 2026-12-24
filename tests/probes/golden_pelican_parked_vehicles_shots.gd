extends RefCounted
## Evidence probe for golden-pelican, the parked vehicles at real size: the real game booted on a day, the crowd taken
## off, and each vehicle that parks put on the sidewalks of an ordinary street with her beside it, the same ones at the
## same places on every revision this file runs on.
##
## Not a suite: it draws rather than asserts. `SHOTS` is the folder the pictures go to, `ROWS` the rows (all of them
## where it is empty), and a picture is `<row>-<across-upper|across-lower|up>.png`.
##
## With `CLIP` a number of seconds, each picture is a run of them instead, one every 50 ms, cut round the vehicle:
## `<row>-<place>-<number>.png`.
##
##     SHOTS=<folder> godot --path . --resolution 1280x720 --fixed-fps 60 \
##             res://tests/tests.tscn -- probes/golden_pelican_parked_vehicles_shots.gd

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
const SEED := 4242
const DAY := 2
const ROWS := "delivery_van,ice_cream_van,repair_van,moving_van,night_raid"
## How far along the sidewalk before the vehicle's middle she stands, in px, on a street running across and on one
## running up.
const BESIDE := Vector2(145.0, 105.0)

var _city: City
var _crowd: Crowd
var _her: Stroller

func run(t: TestRunner) -> void:
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(SEED))
	var booted: Boot.Booted = await seat.boot(t, "user://golden_pelican_parked_vehicles_shots.json",
			["--seed", str(SEED), "--day", str(DAY), "--player-view", "--no-focus-pause", "--invincible"])
	await Boot.press_title(t, booted.main)
	await Boot.wait_out_her_door(t, booted.main)
	_city = Boot.city(booted.main)
	_crowd = RunCity.crowd(_city)
	_her = Boot.player(booted.main)
	# Her words would lie over what the pictures show.
	for layer: CanvasLayer in booted.main.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	# Stood still, or the walk out of her door goes on wherever she is put.
	_her.set_physics_process(false)
	var events := RunCity.events(_city)
	var asked := OS.get_environment("ROWS")
	var places := OS.get_environment("PLACES")
	for place in (places if places != "" else "across-upper,across-lower,up").split(","):
		for id in (asked if asked != "" else ROWS).split(","):
			await _picture(t, events, id, place)
	booted.free_all()
	seat.end()
	t.check(true, "ran")

func _picture(t: TestRunner, events: EventManager, id: String, place: String) -> void:
	var vertical := place == "up"
	var junction := _junction()
	var streets := _city.map().lattice().streets(vertical)
	var crossing := _city.map().lattice().cross_streets(vertical)
	var corridor := junction.x if vertical else junction.y
	var after := junction.y if vertical else junction.x
	var middle := (crossing.start_px(after) + crossing.width_px() + crossing.start_px(after + 1)) * 0.5
	var lane := streets.road_start() - 1 if place != "across-lower" else streets.road_end()
	var across := streets.start_px(corridor) + (streets.px_of(lane) + streets.px_of(lane + 1)) * 0.5
	var row := Shipped.rows().by_id(id)
	if row.sidewalk_lane() == EventDef.Pavement.AGAINST_THE_BUILDING:
		across = streets.start_px(corridor) + (streets.px_of(0) + streets.px_of(1)) * 0.5
	var stands := _at(vertical, middle, across)
	var stood: Array[EventInstance] = []
	if row.id() == "burnt_out_car":
		# A hard seal's row of them, from house to house.
		var run := Rect2(_at(vertical, middle, streets.start_px(corridor)), _at(vertical, 1.0, streets.width_px()))
		var sealed := SealPlanner.sealed_variant(row, true)
		var positions := StreetSpread.of_a_row(run, not vertical, sealed.body())
		for n in positions.size():
			stood.append(events.spawn_extra(sealed.in_a_row_from(positions[0], n), positions[n]))
	else:
		stood.append(events.spawn_extra(row, stands))
	await _stand_her(t, _at(vertical, middle - (BESIDE.y if vertical else BESIDE.x), across), _at(vertical, 1.0, 0.0))
	_crowd.clear()
	await _pass(t, 120)
	print("SHOT %s %s at %s, asked for %s" % [id, place, stood[0].global_position, stands])
	if OS.get_environment("CLIP") != "":
		await _clip(t, "%s/%s-%s" % [OS.get_environment("SHOTS"), id, place], stood[0])
		events.retire(stood[0])
		return
	await RenderingServer.frame_post_draw
	t.get_viewport().get_texture().get_image().save_png("%s/%s-%s.png" % [OS.get_environment("SHOTS"), id, place])
	for one in stood:
		events.retire(one)
	await _pass(t, 5)

## The pictures a clip is made of, `CLIP_CUT` px round where `around` stands on the screen.
const CLIP_CUT := Rect2i(-210, -230, 420, 330)
const TICKS_A_PICTURE := 3

func _clip(t: TestRunner, named: String, around: EventInstance) -> void:
	var middle := Vector2i(t.get_viewport().get_canvas_transform() * around.global_position)
	for n in int(float(OS.get_environment("CLIP")) * 60.0 / TICKS_A_PICTURE):
		await _pass(t, TICKS_A_PICTURE)
		await RenderingServer.frame_post_draw
		var picture := t.get_viewport().get_texture().get_image()
		picture.get_region(Rect2i(CLIP_CUT.position + middle, CLIP_CUT.size)).save_png("%s-%04d.png" % [named, n])

func _stand_her(t: TestRunner, at: Vector2, facing: Vector2) -> void:
	_her.reset_at(at, facing)
	await _pass(t, 90)

func _junction() -> Vector2i:
	var count := StreetNetwork.junction_count()
	var skipped := int(OS.get_environment("AT"))
	for x in range(2, count.x - 2):
		for y in range(2, count.y - 2):
			var junction := Vector2i(x, y)
			if x == _city.map().main_road_corridor() or not _is_plain(junction):
				continue
			if skipped == 0:
				return junction
			skipped -= 1
	return Vector2i(-1, -1)

func _is_plain(junction: Vector2i) -> bool:
	for vertical: bool in [true, false]:
		for direction: float in [1.0, -1.0]:
			var key := _street(junction, vertical, direction)
			if not _city.map().has_street(key) or _city.map().held_streets().has(key):
				return false
			var tiles := _city.map().street_network().by_key(key).tile_rect()
			for tile: Vector2i in [tiles.position, tiles.end - Vector2i.ONE]:
				if _city.map().street_kind_at(vertical, tile) != GameEnums.StreetKind.ORDINARY:
					return false
	return true

func _at(vertical: bool, along: float, across: float) -> Vector2:
	return Vector2(across, along) if vertical else Vector2(along, across)

func _pass(t: TestRunner, ticks: int) -> void:
	for tick in ticks:
		await t.get_tree().physics_frame

func _street(junction: Vector2i, vertical: bool, direction: float) -> Vector3i:
	var from := junction if direction > 0.0 else junction - (Vector2i.DOWN if vertical else Vector2i.RIGHT)
	return StreetNetwork.Segment.new(_city.map().lattice(), from, not vertical).key()
