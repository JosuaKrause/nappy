extends RefCounted
## Evidence probe for what fills a sidewalk (`SidewalkFilling`), in the running game: a day is booted, the crowd and the day's
## other events are taken off, and each row is put down by the game itself on an ordinary street, on each of its four
## sidewalks, with her and the stroller before it.
##
## Not a suite: it draws rather than asserts. `SHOTS` is the folder the pictures go to: `<row>-<place>.png`. `ROW` and `ONLY`
## name one row and one place, `DAY` the day (1), `CLIP` how many pictures of 50 ms to take of it, `<row>-<place>-<number>.png`,
## and `FROM=behind` has her come from the other side. `DAYLIGHT` is the share of the day's light that is left (`--daylight`).
##
##     SHOTS=<folder> godot --path . --resolution 1280x720 --fixed-fps 60 \
##             res://tests/tests.tscn -- probes/curly_walrus_what_shuts_a_sidewalk.gd

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
const SEED := 4242
const PLACES: Array[String] = ["upper", "lower", "left", "right"]
const ROWS: Array[String] = ["cafe_tables", "skip", "scaffolding", "construction", "market_stall"]
## How far her middle is from the end of its ground, in px.
const BEFORE_IT := 34.0
const SECONDS_A_PICTURE := 0.05
## How long it stands before a clip begins, so that the rim round what she hears has come up.
const TICKS_BEFORE_A_CLIP := 180

var _city: City
var _crowd: Crowd
var _her: Stroller

func run(t: TestRunner) -> void:
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(SEED))
	var day := maxi(1, int(OS.get_environment("DAY")))
	var flags: Array[String] = ["--seed", str(SEED), "--day", str(day), "--player-view", "--no-focus-pause", "--invincible"]
	if OS.get_environment("DAYLIGHT") != "":
		flags.append_array(["--daylight", OS.get_environment("DAYLIGHT")])
	var booted: Boot.Booted = await seat.boot(t, "user://curly_walrus_what_shuts_a_sidewalk.json", flags)
	await Boot.press_title(t, booted.main)
	await Boot.wait_out_her_door(t, booted.main)
	_city = Boot.city(booted.main)
	_crowd = RunCity.crowd(_city)
	_her = Boot.player(booted.main)
	for layer: CanvasLayer in booted.main.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	_her.set_physics_process(false)
	for row in ROWS:
		for place in PLACES:
			if OS.get_environment("ROW") in ["", row] and OS.get_environment("ONLY") in ["", place]:
				await _picture(t, RunCity.events(_city), row, place)
	booted.free_all()
	seat.end()
	t.check(true, "ran")

func _picture(t: TestRunner, events: EventManager, id: String, place: String) -> void:
	var vertical := place in ["left", "right"]
	var low := place in ["left", "upper"]
	var row := Shipped.rows().by_id(id)
	var filling := SidewalkFilling.of(row.body().fills_as())
	if not filling.stands_at(SidewalkFilling.Place[place.to_upper()]):
		return
	var junction := _junction(vertical)
	var streets := _city.map().lattice().streets(vertical)
	var crossing := _city.map().lattice().cross_streets(vertical)
	var corridor := junction.x if vertical else junction.y
	var after := junction.y if vertical else junction.x
	var middle := (crossing.end_px(after) + crossing.start_px(after + 1)) * 0.5 + float(OS.get_environment("SLIDE"))
	if not vertical:
		middle = roundf((middle - 32.0) / 64.0) * 64.0 + 32.0
	var curbs := streets.curb_lanes()
	var across := streets.start_px(corridor) + streets.sidewalk_middle_px(curbs[0 if low else 1])
	var half := filling.half_extents(vertical, streets.sidewalk_px()).x
	var side := -1.0 if OS.get_environment("FROM") == "behind" else 1.0
	_her.reset_at(_at(vertical, middle + side * (half + BEFORE_IT), across), _at(vertical, -side, 0.0))
	await _pass(t, 90)
	_crowd.clear()
	for other: EventInstance in events.instances().duplicate():
		events.retire(other)
	var stood := events.spawn_extra(row, _at(vertical, middle, across))
	await _pass(t, 30)
	print("SHOT %s %s: middle %s, sidewalk's %s, stood at %s, variant %d" % [id, place, middle, across, stood.global_position,
			stood.picture_variant()])
	await _save(t, "%s-%s" % [id, place])
	if OS.get_environment("CLIP") != "":
		await _pass(t, TICKS_BEFORE_A_CLIP)
	var began := stood.clock()
	for n in int(OS.get_environment("CLIP")):
		# By the event's own clock, since saving a picture takes ticks too.
		while stood.clock() < began + n * SECONDS_A_PICTURE - 0.001:
			await _pass(t, 1)
		await _save(t, "%s-%s-%04d" % [id, place, n])
	print("CLIP %s %s: %.2f s of the event's clock" % [id, place, stood.clock() - began])
	events.retire(stood)
	await _pass(t, 5)

func _save(t: TestRunner, named: String) -> void:
	# Her thoughts would lie over what the pictures show.
	for bubble: Node in t.get_tree().root.find_children("*", "ThoughtBubble", true, false):
		(bubble as CanvasItem).visible = false
		(bubble as CanvasItem).self_modulate.a = 0.0
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	t.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("SHOTS"), named])

## A junction whose street down from it, or to the right of it, is an ordinary one with houses on both sides.
func _junction(vertical: bool) -> Vector2i:
	var count := StreetNetwork.junction_count()
	var skipped := int(OS.get_environment("AT"))
	for x in range(2, count.x - 2):
		for y in range(2, count.y - 2):
			var junction := Vector2i(x, y)
			if x == _city.map().main_road_corridor() or not _is_plain(junction, vertical):
				continue
			if skipped == 0:
				return junction
			skipped -= 1
	return Vector2i(-1, -1)

func _is_plain(junction: Vector2i, vertical: bool) -> bool:
	var key := StreetNetwork.Segment.new(_city.map().lattice(), junction, not vertical).key()
	if not _city.map().has_street(key) or _city.map().held_streets().has(key):
		return false
	var tiles := _city.map().street_network().by_key(key).tile_rect()
	for tile: Vector2i in [tiles.position, tiles.end - Vector2i.ONE]:
		if _city.map().street_kind_at(vertical, tile) != GameEnums.StreetKind.ORDINARY:
			return false
	var mid := tiles.position + tiles.size / 2
	var out := Vector2i(tiles.size.x / 2 + 1, 0) if vertical else Vector2i(0, tiles.size.y / 2 + 1)
	return _city.map().tile_at(mid + out) == GameEnums.TileType.BUILDING and _city.map().tile_at(mid - out) == GameEnums.TileType.BUILDING

func _at(vertical: bool, along: float, across: float) -> Vector2:
	return Vector2(across, along) if vertical else Vector2(along, across)

func _pass(t: TestRunner, ticks: int) -> void:
	for tick in ticks:
		await t.get_tree().physics_frame
