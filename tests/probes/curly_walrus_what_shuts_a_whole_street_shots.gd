extends RefCounted
## Evidence probe for what shuts a whole street, modelled: the real game booted on a day, the crowd, the day's other events and
## the drawn street trees taken off, and on an ordinary street each thing wall to wall with her and the stroller before it, once as
## the game draws it today and once with a picture from `PICTURES` in its place.
##
## Not a suite: it draws rather than asserts. `SHOTS` is the folder the pictures go to and `PICTURES` the one the scripts of
## `docs/evidence/curly-walrus-what-shuts-a-whole-street-2026-12-23/` wrote. A picture is
## `<thing>-<across-upper|across-lower|up|up-from-above>-<today|new>.png`. `ONLY` names one place, `THING` one thing, `AT` how many streets that would
## do are passed over first, and `CLIP` how many pictures of 50 ms to take of a thing that moves, `<thing>-<place>-<number>.png`.
##
##     SHOTS=<folder> PICTURES=<folder> godot --path . --resolution 1280x720 --fixed-fps 60 \
##             res://tests/tests.tscn -- probes/curly_walrus_what_shuts_a_whole_street_shots.gd

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
const SEED := 4242
const DAY := 1
const PLACES: Array[String] = ["across-upper", "across-lower", "up", "up-from-above"]
const TICKS_A_PICTURE := 3

## A thing: the row or the closure it is today, its pictures, and where she stands: how far from the middle of the thing along the
## street in each place, and how far from the middle of the street.
class Thing:
	var row := ""
	var closure := -1
	var stand := {}
	var side := {}

	func _init(at: Dictionary, beside: Dictionary, today: String, kind := -1) -> void:
		row = today
		closure = kind
		stand = at
		side = beside

var _things := {
	"fallen_tree": Thing.new({"across-upper": 74.0, "across-lower": 174.0, "up": 78.0, "up-from-above": 100.0},
			{"across-upper": -76.0, "across-lower": 76.0, "up": 100.0, "up-from-above": -100.0}, "fallen_tree"),
	"burst_main": Thing.new({"across-upper": 120.0, "across-lower": 120.0, "up": 96.0, "up-from-above": 96.0},
			{"across-upper": -76.0, "across-lower": 76.0, "up": 100.0, "up-from-above": -100.0}, "burst_water_main"),
	"fallen_front": Thing.new({"across-upper": 110.0, "across-lower": 110.0, "up": 90.0, "up-from-above": 90.0},
			{"across-upper": -76.0, "across-lower": 76.0, "up": 100.0, "up-from-above": -100.0}, "collapsed_frontage"),
	"roadworks": Thing.new({}, {"across-upper": -76.0, "across-lower": 76.0, "up": 100.0, "up-from-above": -100.0}, "", RoadClosure.Kind.ROADWORKS),
	"fallen_wall": Thing.new({}, {"across-upper": -76.0, "across-lower": 76.0, "up": 100.0, "up-from-above": -100.0}, "", RoadClosure.Kind.RUBBLE),
}

var _city: City
var _crowd: Crowd
var _her: Stroller
var _table: Dictionary
var _pictures: String
var _shots: String

func run(t: TestRunner) -> void:
	_pictures = OS.get_environment("PICTURES")
	_shots = OS.get_environment("SHOTS")
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(SEED))
	var booted: Boot.Booted = await seat.boot(t, "user://curly_walrus_what_shuts_a_whole_street.json",
			["--seed", str(SEED), "--day", str(DAY), "--player-view", "--no-focus-pause", "--invincible"])
	await Boot.press_title(t, booted.main)
	await Boot.wait_out_her_door(t, booted.main)
	_city = Boot.city(booted.main)
	_crowd = RunCity.crowd(_city)
	_her = Boot.player(booted.main)
	_table = JSON.parse_string(FileAccess.get_file_as_string(_pictures + "/things.json"))
	for layer: CanvasLayer in booted.main.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	_her.set_physics_process(false)
	var events := RunCity.events(_city)
	for place in PLACES:
		for id: String in _things:
			if OS.get_environment("ONLY") in ["", place] and OS.get_environment("THING") in ["", id]:
				await _take(t, events, id, place)
	booted.free_all()
	seat.end()
	t.check(true, "ran")

func _take(t: TestRunner, events: EventManager, id: String, place: String) -> void:
	var thing: Thing = _things[id]
	var kind := "up" if place.begins_with("up") else "across"
	if not _table.has("%s_%s" % [id, kind]):
		return
	var vertical := kind == "up"
	var junction := _junction(vertical)
	var lattice := _city.map().lattice()
	var streets := lattice.streets(vertical)
	var crossing := lattice.cross_streets(vertical)
	var corridor := junction.x if vertical else junction.y
	var after := junction.y if vertical else junction.x
	var middle := (crossing.start_px(after) + crossing.width_px() + crossing.start_px(after + 1)) * 0.5
	var over := streets.start_px(corridor) + streets.width_px() * 0.5
	var shut := RoadClosure.new(thing.closure, StreetNetwork.Segment.new(lattice, junction, not vertical)) if thing.closure >= 0 else null
	var side := 1.0 if place == "up" else -1.0
	var before: float = thing.stand.get(place, 0.0)
	if shut != null:
		# Before the barrier at the mouth she comes to.
		var mouths := shut.mouth_centres(_city.map())
		var far := absf((mouths[0].y if vertical else mouths[0].x) - middle)
		before = far + (34.0 if vertical else 40.0)
	_her.reset_at(_at(vertical, middle + side * before, over + float(thing.side[place])), _at(vertical, -side, 0.0))
	await _pass(t, 90)
	_crowd.clear()
	for other: EventInstance in events.instances().duplicate():
		events.retire(other)
	for tree in _city.props():
		tree.visible = false
	print("SHOT %s %s: middle %s of the street, %s along it" % [id, place, over, middle])
	if shut == null:
		var today := events.spawn_extra(Shipped.rows().by_id(thing.row), _at(vertical, middle, over))
		await _pass(t, 30)
		await _save(t, "%s-%s-today" % [id, place])
		events.retire(today)
	else:
		var there := _city.get_children() + _her.get_parent().get_children()
		_city._spawn_closure(shut)
		await _pass(t, 30)
		await _save(t, "%s-%s-today" % [id, place])
		for node: Node in _city.get_children() + _her.get_parent().get_children():
			if not there.has(node) and node is CanvasItem:
				(node as CanvasItem).visible = false
	var laid: Array[Sprite2D] = []
	var where := _at(vertical, middle, over)
	laid.append_array(_lay("%s_%s" % [id, kind], where))
	if shut != null:
		for n in 2:
			var end := shut.mouth_centres(_city.map())[n]
			laid.append_array(_lay("barrier_%s_%s" % [kind, "near" if n else "far"], end))
	await _pass(t, 5)
	await _save(t, "%s-%s-new" % [id, place])
	for n in int(OS.get_environment("CLIP")):
		_move("%s_%s" % [id, kind], laid, n)
		await _pass(t, TICKS_A_PICTURE)
		await _save(t, "%s-%s-%04d" % [id, place, n])
	for one in laid:
		one.queue_free()
	await _pass(t, 5)

## Lays the shadow and the parts of a picture, each part sorted where `sort` says, in px below the middle of the street.
func _lay(named: String, ground: Vector2) -> Array[Sprite2D]:
	var laid: Array[Sprite2D] = []
	if not _table.has(named):
		return laid
	var numbers: Dictionary = _table[named]
	for part: String in ["shadow", "foot"]:
		if not numbers.has(part):
			continue
		var sprite := Sprite2D.new()
		sprite.centered = false
		_show(sprite, "%s/%s%s.png" % [_pictures, named, "_shadow" if part == "shadow" else ""])
		var foot: Array = numbers[part]
		var sort: float = numbers["sort"] if part == "foot" else 0.0
		sprite.offset = -Vector2(foot[0], foot[1]) - Vector2(0.0, sort)
		sprite.position = ground + Vector2(0.0, sort)
		_her.get_parent().add_child(sprite)
		if part == "shadow":
			DrawLayer.draw_on(sprite, DrawLayer.Layer.SHADOWS)
			sprite.modulate = Palette.SHADOW
		laid.append(sprite)
	return laid

## Shows a thing that moves as it is `n` times 50 ms on.
func _move(named: String, laid: Array[Sprite2D], n: int) -> void:
	var count := int((_table[named] as Dictionary).get("pictures", 0))
	if count > 0:
		_show(laid[1], "%s/%s_%02d.png" % [_pictures, named, n % count])

func _show(sprite: Sprite2D, path: String) -> void:
	sprite.texture = ImageTexture.create_from_image(Image.load_from_file(path))

func _save(t: TestRunner, named: String) -> void:
	# Her thoughts would lie over what the pictures show.
	for bubble: Node in t.get_tree().root.find_children("*", "ThoughtBubble", true, false):
		(bubble as CanvasItem).visible = false
		(bubble as CanvasItem).self_modulate.a = 0.0
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	t.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_shots, named])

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
