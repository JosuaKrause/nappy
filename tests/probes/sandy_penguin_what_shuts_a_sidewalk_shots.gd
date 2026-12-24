extends RefCounted
## Evidence probe for the dumpster, the scaffolding and the dug-up sidewalk, modelled: the real game booted on a day, the crowd
## and the day's other events taken off, and on an ordinary street each of them on the sidewalk with her and the stroller before
## it, once as the game draws it today and once with a picture from `PICTURES` in its place.
##
## Not a suite: it draws rather than asserts. `SHOTS` is the folder the pictures go to and `PICTURES` the one the scripts of
## `docs/evidence/sandy-penguin-the-dumpster-and-the-scaffolding-2026-12-23/` wrote. A picture is
## `<row>-<across-upper|across-lower|up|up-from-above>-<today|new|crew>.png`, the last with the two who work at a dug-up
## sidewalk. `ONLY` names one place and `ROW` one row, `SLIDE` moves the thing along the street, and `CLIP` is how many
## pictures of 50 ms to take of the two at work, `<row>-<place>-<number>.png`.
##
##     SHOTS=<folder> PICTURES=<folder> godot --path . --resolution 1280x720 --fixed-fps 60 \
##             res://tests/tests.tscn -- probes/sandy_penguin_what_shuts_a_sidewalk_shots.gd

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
const SEED := 4242
const DAY := 1
const PLACES: Array[String] = ["across-upper", "across-lower", "up", "up-from-above"]
## The new picture of each row in each place. A thing is as deep on the lower sidewalk of a street running across as on the
## upper one, and the building's roof covers its near part.
const NEW := {
	"skip": {"across-upper": "dumpster_across_chute", "across-lower": "dumpster_across", "up": "dumpster_up", "up-from-above": "dumpster_up"},
	"scaffolding": {"across-upper": "scaffold_across_upper", "up": "scaffold_up", "up-from-above": "scaffold_up"},
	"construction": {"across-upper": "dug_up_across", "across-lower": "dug_up_across", "up": "dug_up_up",
			"up-from-above": "dug_up_up"},
}
## How far before the middle of the thing she stands, in px, on a street running across and on one running up.
const BEFORE := {"skip": Vector2(126.0, 80.0), "scaffolding": Vector2(100.0, 74.0), "construction": Vector2(117.0, 80.0)}
## The same for her coming from above, behind its picture's upper edge.
const ABOVE := {"skip": 98.0, "scaffolding": 160.0, "construction": 92.0}
## Who may work at a site, and how long each of their pictures shows: 50 ms.
const CREW: Array[String] = ["looks", "digs"]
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
				# The scaffolding has no picture for the lower sidewalk, where no front is seen.
				if OS.get_environment("ROW") in ["", id] and (NEW[id] as Dictionary).has(place):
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
	var laid := _lay(world, NEW[id][place], ground, _table[NEW[id][place]])
	await _pass(t, 5)
	await _save(t, "%s-%s-new" % [id, place])
	if id == "construction":
		var numbers: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("PICTURES") + "/crew/crew.json"))
		var workers: Dictionary = {}
		for who in CREW:
			var named := "%s_%s" % [NEW[id][place], who]
			var his := _lay(world, "crew/%s" % named, ground, numbers[named])
			workers[named] = his
			laid.append_array(his)
		_at_work(workers, numbers, 0)
		await _pass(t, 5)
		await _save(t, "%s-%s-crew" % [id, place])
		for n in int(OS.get_environment("CLIP")):
			_at_work(workers, numbers, n)
			await _pass(t, TICKS_A_PICTURE)
			await _save(t, "%s-%s-%04d" % [id, place, n])
	for one in laid:
		one.queue_free()
	await _pass(t, 5)

## Lays the shadow and the picture, the picture sorted at the front edge of its ground.
func _lay(world: Node, named: String, ground: Vector2, numbers: Dictionary) -> Array[Sprite2D]:
	var laid: Array[Sprite2D] = []
	for part: String in ["shadow", "foot"]:
		var sprite := Sprite2D.new()
		sprite.centered = false
		if not named.begins_with("crew/"):
			_show(sprite, "%s/%s%s.png" % [OS.get_environment("PICTURES"), named, "_shadow" if part == "shadow" else ""])
		var foot: Array = numbers[part]
		sprite.offset = -Vector2(foot[0], foot[1])
		sprite.position = ground
		world.add_child(sprite)
		if part == "shadow":
			DrawLayer.draw_on(sprite, DrawLayer.Layer.SHADOWS)
			sprite.modulate = Palette.SHADOW
		laid.append(sprite)
	return laid

## Shows each worker as he is `n` times 50 ms into his round.
func _at_work(workers: Dictionary, numbers: Dictionary, n: int) -> void:
	for named: String in workers:
		var shown: Array = numbers[named]["shown"]
		var picture := "%s/crew/%s_%02d" % [OS.get_environment("PICTURES"), named, int(shown[n % shown.size()])]
		var his: Array[Sprite2D] = workers[named]
		_show(his[0], picture + "_shadow.png")
		_show(his[1], picture + ".png")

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
