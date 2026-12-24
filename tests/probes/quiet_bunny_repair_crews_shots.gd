extends "res://tests/probes/golden_pelican_parked_vehicles_shots.gd"
## Evidence probe for quiet-bunny, the repair van's three crews in the game: the real game booted on a day, the crowd
## taken off, and each crew's van parked on the sidewalks of an ordinary street, at the same spot, with her beside it.
##
## Not a suite: it draws rather than asserts. `SHOTS` is the folder the pictures go to, `PLACES` the places (all four
## where it is empty), `DAYLIGHT` the share of the day's light left (all of it where empty), and a picture is
## `<vehicle>-<place>.png`.
##
## With `CLIP` a number of seconds, the two crews that are new stand at work together, one behind the other on the upper
## sidewalk and then each on a sidewalk of a street running up, and the pictures are a run of each pair, one every 50 ms,
## cut round both: `both-<place>-<number>.png`.
##
##     SHOTS=<folder> godot --path . --resolution 1280x720 --fixed-fps 60 \
##             res://tests/tests.tscn -- probes/quiet_bunny_repair_crews_shots.gd

const CREWS: Array[StringName] = [&"repair_van", &"repair_van_cable", &"repair_van_power"]
## How far the second van of a clip stands from the first along a street running across, and what of the screen round a
## van's place each cut holds.
const APART := 232.0
const ROUND_ACROSS := Rect2i(-220, -166, 440, 240)
const ROUND_UP := Rect2i(-130, -206, 260, 420)

## Overrides golden_pelican_parked_vehicles_shots.run.
func run(t: TestRunner) -> void:
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(SEED))
	var args := ["--seed", str(SEED), "--day", str(DAY), "--player-view", "--no-focus-pause", "--invincible"]
	if OS.get_environment("DAYLIGHT") != "":
		args += ["--daylight", OS.get_environment("DAYLIGHT")]
	var booted: Boot.Booted = await seat.boot(t, "user://quiet_bunny_repair_crews_shots.json", args)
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
	var places := OS.get_environment("PLACES")
	if OS.get_environment("CLIP") != "":
		for place in (places if places != "" else "across-upper,up").split(","):
			await _both_at_work(t, events, place)
	else:
		for place in (places if places != "" else "across-upper,across-lower,up,up-right").split(","):
			for vehicle in CREWS:
				await _crew(t, events, vehicle, place)
	booted.free_all()
	seat.end()
	t.check(true, "ran")

## Where a van of `place` stands: the middle of the block's side along the street, and across it the sidewalk asked for.
func _stands(place: String) -> Vector2:
	var vertical := place.begins_with("up")
	var junction := _junction()
	var streets := _city.map().lattice().streets(vertical)
	var crossing := _city.map().lattice().cross_streets(vertical)
	var corridor := junction.x if vertical else junction.y
	var after := junction.y if vertical else junction.x
	var middle := (crossing.start_px(after) + crossing.width_px() + crossing.start_px(after + 1)) * 0.5
	var lane := streets.road_end() if place == "across-lower" or place == "up-right" else streets.road_start() - 1
	var across := streets.start_px(corridor) + (streets.px_of(lane) + streets.px_of(lane + 1)) * 0.5
	return _at(vertical, middle, across)

## The row as the crew of `vehicle`, whatever the tile under it would pick.
func _as_crew(vehicle: StringName, at: Vector2) -> EventDef:
	var row := Shipped.rows().by_id("repair_van")
	for place in CREWS.size():
		var found := row.in_a_row_from(at, place)
		if found.body().vehicles()[0] == vehicle:
			return found
	return row

func _crew(t: TestRunner, events: EventManager, vehicle: StringName, place: String) -> void:
	var vertical := place.begins_with("up")
	var stands := _stands(place)
	var one := events.spawn_extra(_as_crew(vehicle, stands), stands)
	var back := _at(vertical, BESIDE.y if vertical else BESIDE.x, 0.0)
	await _stand_her(t, stands - back, _at(vertical, 1.0, 0.0))
	_crowd.clear()
	await _pass(t, 120)
	await RenderingServer.frame_post_draw
	print("SHOT %s %s at %s" % [vehicle, place, one.global_position])
	t.get_viewport().get_texture().get_image().save_png(
			"%s/%s-%s.png" % [OS.get_environment("SHOTS"), vehicle, place])
	events.retire(one)
	await _pass(t, 5)

## The cable crew and the power crew at work together, and a run of pictures of the two.
func _both_at_work(t: TestRunner, events: EventManager, place: String) -> void:
	var vertical := place.begins_with("up")
	var middle := _stands(place)
	var first := middle - _at(vertical, APART * 0.5, 0.0)
	var second := middle + _at(vertical, APART * 0.5, 0.0)
	if vertical:
		first = middle
		second = _stands("up-right")
	var cable := events.spawn_extra(_as_crew(&"repair_van_cable", first), first)
	var power := events.spawn_extra(_as_crew(&"repair_van_power", second), second)
	# Across the road from the two on a street running across, where the cut does not reach her, and on the road
	# between them on one running up, where the view holds both.
	var between := (first + second) * 0.5
	var aside := _at(vertical, 30.0 if vertical else 0.0, 0.0 if vertical else 80.0)
	await _stand_her(t, between + aside, _at(vertical, -1.0, 0.0))
	_crowd.clear()
	await _pass(t, 60)
	var to_screen := t.get_viewport().get_canvas_transform()
	var round_one := ROUND_UP if vertical else ROUND_ACROSS
	var cut := Rect2i(round_one.position + Vector2i(to_screen * first), round_one.size).merge(
			Rect2i(round_one.position + Vector2i(to_screen * second), round_one.size))
	print("CLIP %s at %s and %s, cut %s" % [place, first, second, cut])
	for n in int(float(OS.get_environment("CLIP")) * 60.0 / TICKS_A_PICTURE):
		_crowd.clear()
		await _pass(t, TICKS_A_PICTURE)
		await RenderingServer.frame_post_draw
		var picture := t.get_viewport().get_texture().get_image()
		picture.get_region(cut).save_png("%s/both-%s-%04d.png" % [OS.get_environment("SHOTS"), place, n])
	events.retire(cable)
	events.retire(power)
	await _pass(t, 5)
