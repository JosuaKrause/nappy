extends "res://tests/probes/golden_pelican_parked_vehicles_shots.gd"
## Evidence probe for curly-walrus, the man who shouts and the man with the leaf blower in the game: the real game booted on
## a day with its crowd and its cars, the day's other events taken off, and each man put down by the game itself on each
## sidewalk of an ordinary street with no street tree in view, she beside him.
##
## Not a suite: it draws rather than asserts. `SHOTS` is the folder the pictures go to, `PLACES` and `MEN` name some of
## `PLACED` and of the two rows (all where empty), `DAYLIGHT` is the share of the day's light left (all of it where empty)
## and `CLIP` how many seconds of each are taken, one picture every 50 ms: `<row>-<place>-<number>.png`, cut round him, and
## `<row>-<place>-empty.png`, the street with neither of them on it.
##
##     SHOTS=<folder> godot --path . --resolution 1280x720 --fixed-fps 60 \
##             res://tests/tests.tscn -- probes/curly_walrus_two_men_shots.gd

const PLACED := "upper,lower,left,right,corner"
## What of the screen round his place each cut holds, and how far along the street she stands from him.
const CUT := Rect2i(-250, -190, 500, 380)
const HER_WAY_OFF := 66.0
## How far the man who shouts goes before he turns round, so that a clip shows it.
const HIS_BEAT := 100.0
## The drawn frames from one picture to the next: 50 ms at `--fixed-fps 60`.
const FRAMES_A_PICTURE := 3

## Overrides golden_pelican_parked_vehicles_shots.run.
func run(t: TestRunner) -> void:
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(SEED))
	var args := ["--seed", str(SEED), "--day", str(DAY), "--player-view", "--no-focus-pause", "--invincible"]
	if OS.get_environment("DAYLIGHT") != "":
		args += ["--daylight", OS.get_environment("DAYLIGHT")]
	var booted: Boot.Booted = await seat.boot(t, "user://curly_walrus_two_men_shots.json", args)
	await Boot.press_title(t, booted.main)
	await Boot.wait_out_her_door(t, booted.main)
	_city = Boot.city(booted.main)
	_crowd = RunCity.crowd(_city)
	_her = Boot.player(booted.main)
	for layer: CanvasLayer in booted.main.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	_her.set_physics_process(false)
	var events := RunCity.events(_city)
	var places := OS.get_environment("PLACES")
	var men := OS.get_environment("MEN")
	for place in (places if places != "" else PLACED).split(","):
		for id in (men if men != "" else "homeless_yeller,leaf_blower").split(","):
			await _man(t, events, id, place)
	booted.free_all()
	seat.end()
	t.check(true, "ran")

func _man(t: TestRunner, events: EventManager, id: String, place: String) -> void:
	var map := _city.map()
	var vertical := place in ["left", "right", "corner"]
	var junction := _bare_junction()
	var streets := map.lattice().streets(vertical)
	var crossing := map.lattice().cross_streets(vertical)
	var corridor := junction.x if vertical else junction.y
	var after := junction.y if vertical else junction.x
	var along := (crossing.start_px(after) + crossing.width_px() + crossing.start_px(after + 1)) * 0.5
	var lane := 0 if place in ["upper", "left", "corner"] else streets.width() - 1
	var tile := map.world_to_tile(_at(vertical, along, streets.start_px(corridor) + (streets.px_of(lane) + streets.px_of(lane + 1)) * 0.5))
	if place == "corner":
		tile = map.lattice().box_origin(junction) + Vector2i(0, map.lattice().box_size().y - 1)
	var at := map.tile_to_world(tile)
	var row := Shipped.rows().by_id(id)
	var path := PackedVector2Array()
	if row.moves():
		path = PackedVector2Array([at, at + _at(vertical, HIS_BEAT, 0.0)])
	await _stand_her(t, at + _at(vertical, HER_WAY_OFF + (HIS_BEAT if row.moves() else 60.0), 0.0), _at(vertical, -1.0, 0.0))
	for other: EventInstance in events.instances().duplicate():
		events.retire(other)
	await _pass(t, 60)
	var cut := CUT
	cut.position += Vector2i(t.get_viewport().get_canvas_transform() * (at + _at(vertical, 40.0, 0.0)))
	cut = cut.intersection(Rect2i(Vector2i.ZERO, Vector2i(t.get_viewport().get_visible_rect().size)))
	for other: EventInstance in events.instances().duplicate():
		events.retire(other)
	_her.visible = false
	await _pass(t, 3)
	await RenderingServer.frame_post_draw
	t.get_viewport().get_texture().get_image().get_region(cut).save_png("%s/%s-%s-empty.png" % [OS.get_environment("SHOTS"), id, place])
	_her.visible = true
	var man := events.spawn_extra(row, at, path)
	var set_out := man.clock()
	print("SHOT %s %s at %s, tile %s, faces %s, cut %s" % [id, place, man.global_position, tile, man.facing_now(), cut])
	for n in maxi(1, int(float(OS.get_environment("CLIP")) * 60.0 / FRAMES_A_PICTURE)):
		for frame in FRAMES_A_PICTURE:
			await t.get_tree().process_frame
		for bubble: Node in t.get_tree().root.find_children("*", "ThoughtBubble", true, false):
			(bubble as CanvasItem).visible = false
		# The cat the game sends her is still an old drawing.
		for other: EventInstance in events.instances().duplicate():
			if other != man:
				events.retire(other)
		await RenderingServer.frame_post_draw
		t.get_viewport().get_texture().get_image().get_region(cut) \
				.save_png("%s/%s-%s-%04d.png" % [OS.get_environment("SHOTS"), id, place, n])
	print("TOOK %.2f s of the game, in which he covered %.1f px" % [man.clock() - set_out, man.path_travelled()])
	events.retire(man)
	await _pass(t, 5)

## The first junction with four plain streets round it (`_is_plain()`) and no street tree in the view of the two that lead
## down and right of it, after as many as `AT` says.
func _bare_junction() -> Vector2i:
	var map := _city.map()
	var skipped := int(OS.get_environment("AT"))
	for x in range(2, StreetNetwork.junction_count().x - 2):
		for y in range(2, StreetNetwork.junction_count().y - 2):
			var junction := Vector2i(x, y)
			if x == map.main_road_corridor() or not _is_plain(junction):
				continue
			var from := map.tile_to_world(map.lattice().box_origin(junction))
			var to := map.tile_to_world(map.lattice().box_origin(junction + Vector2i.ONE))
			if map.fixtures().has_a_pit_under(Rect2(from, to - from).grow(80.0)):
				continue
			if skipped == 0:
				return junction
			skipped -= 1
	return Vector2i(-1, -1)
