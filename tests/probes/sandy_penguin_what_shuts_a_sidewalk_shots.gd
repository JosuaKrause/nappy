extends RefCounted
## Evidence probe for the dumpster and the scaffolding of a closed street, modelled: the real game booted on a day, the crowd and
## the day's other events taken off, and on an ordinary street each of the two on the sidewalk with her and the stroller before it,
## once as the game draws it today and once with a picture from `PICTURES` in its place.
##
## Not a suite: it draws rather than asserts. `SHOTS` is the folder the pictures go to and `PICTURES` the one
## `docs/evidence/sandy-penguin-the-dumpster-and-the-scaffolding-2026-12-23/render.py` wrote. A picture is
## `<row>-<across-upper|across-lower|up|up-from-above>-<today|new>.png`. `ONLY` names one place, `NEW` other pictures for the new one.
##
##     SHOTS=<folder> PICTURES=<folder> godot --path . --resolution 1280x720 --fixed-fps 60 \
##             res://tests/tests.tscn -- probes/sandy_penguin_what_shuts_a_sidewalk_shots.gd

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
const SEED := 4242
const DAY := 1
const PLACES: Array[String] = ["across-upper", "across-lower", "up", "up-from-above"]
## The new picture of each row in each place.
const NEW := {
	"skip": {"across-upper": "dumpster_across_chute", "across-lower": "dumpster_across_lower", "up": "dumpster_up", "up-from-above": "dumpster_up"},
	"scaffolding": {"across-upper": "scaffold_across_upper", "across-lower": "scaffold_across_lower", "up": "scaffold_up", "up-from-above": "scaffold_up"},
}
## How far before the middle of the thing she stands, in px, on a street running across and on one running up.
const BEFORE := {"skip": Vector2(126.0, 80.0), "scaffolding": Vector2(100.0, 74.0)}
## The same for her coming from above, behind its picture's upper edge.
const ABOVE := {"skip": 98.0, "scaffolding": 160.0}
const TICKS_A_PICTURE := 3

var _city: City
var _crowd: Crowd
var _her: Stroller
var _table: Dictionary

func run(t: TestRunner) -> void:
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(SEED))
	var booted: Boot.Booted = await seat.boot(t, "user://sandy_penguin_what_shuts_a_sidewalk.json",
			["--seed", str(SEED), "--day", str(DAY), "--player-view", "--no-focus-pause", "--invincible"])
	await Boot.press_title(t, booted.main)
	await Boot.wait_out_her_door(t, booted.main)
	_city = Boot.city(booted.main)
	_crowd = RunCity.crowd(_city)
	_her = Boot.player(booted.main)
	_table = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("PICTURES") + "/things.json"))
	for layer: CanvasLayer in booted.main.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	_her.set_physics_process(false)
	var events := RunCity.events(_city)
	for place in PLACES:
		if OS.get_environment("ONLY") in ["", place]:
			for id: String in NEW:
				await _pictures(t, events, id, place)
	booted.free_all()
	seat.end()
	t.check(true, "ran")

func _pictures(t: TestRunner, events: EventManager, id: String, place: String) -> void:
	var vertical := place.begins_with("up")
	var junction := _junction(vertical)
	var streets := _city.map().lattice().streets(vertical)
	var crossing := _city.map().lattice().cross_streets(vertical)
	var corridor := junction.x if vertical else junction.y
	var after := junction.y if vertical else junction.x
	var middle := (crossing.start_px(after) + crossing.width_px() + crossing.start_px(after + 1)) * 0.5
	if not vertical:
		# The middle of a bay, where a front's windows are.
		middle = roundf(middle / 64.0) * 64.0 + float(OS.get_environment("SLIDE"))
	var first := streets.road_end() if place == "across-lower" else 0
	var last := streets.road_start() if place != "across-lower" else 0
	var low := streets.start_px(corridor) + streets.px_of(first)
	var high := streets.start_px(corridor) + (streets.px_of(last) if place != "across-lower" else streets.width_px())
	var before: float = BEFORE[id].y if vertical else BEFORE[id].x
	var side := 1.0 if place == "up" else -1.0
	if place == "up-from-above":
		before = ABOVE[id]
	_her.reset_at(_at(vertical, middle + side * before, (low + high) * 0.5), _at(vertical, -side, 0.0))
	await _pass(t, 90)
	_crowd.clear()
	for other: EventInstance in events.instances().duplicate():
		events.retire(other)
	var row := Shipped.rows().by_id(id)
	var today := events.spawn_extra(row, _at(vertical, middle, (low + high) * 0.5))
	await _pass(t, 30)
	print("SHOT %s %s: sidewalk %s to %s, middle %s, row at %s" % [id, place, low, high, middle, today.global_position])
	await _save(t, "%s-%s-today" % [id, place])
	var world := today.get_parent()
	events.retire(today)
	var ground := Vector2((low + high) * 0.5, middle) if vertical else Vector2(middle, high)
	var laid := _lay(world, NEW[id][place], ground)
	await _pass(t, 5)
	await _save(t, "%s-%s-new" % [id, place])
	var frames := int(OS.get_environment("FRAMES"))
	for n in frames:
		_show(laid[1], "%s/%s_%03d.png" % [OS.get_environment("PICTURES"), NEW[id][place], n])
		await _pass(t, 2)
		await _save(t, "%s-%s-%04d" % [id, place, n])
	for one in laid:
		one.queue_free()
	await _pass(t, 5)

## Lays the shadow and the picture, the picture sorted at the front edge of its ground.
func _lay(world: Node, named: String, ground: Vector2) -> Array[Sprite2D]:
	var numbers: Dictionary = _table[named]
	var laid: Array[Sprite2D] = []
	for part: String in ["_shadow", ""]:
		var sprite := Sprite2D.new()
		sprite.centered = false
		_show(sprite, "%s/%s%s.png" % [OS.get_environment("PICTURES"), named, part])
		var foot: Array = numbers["shadow" if part != "" else "foot"]
		sprite.offset = -Vector2(foot[0], foot[1])
		sprite.position = ground
		world.add_child(sprite)
		if part != "":
			DrawLayer.draw_on(sprite, DrawLayer.Layer.SHADOWS)
			sprite.modulate = Palette.SHADOW
		laid.append(sprite)
	return laid

func _show(sprite: Sprite2D, path: String) -> void:
	sprite.texture = ImageTexture.create_from_image(Image.load_from_file(path))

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
