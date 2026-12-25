extends RefCounted
## Evidence probe for the burst water main: the real game booted on a day, the crowd, the day's other events and the drawn street trees
## taken off, and on an ordinary street each picture `render.py` wrote, wall to wall, with her and the stroller before it.
##
## Not a suite: it draws rather than asserts. It runs from `tests/probes/`, where it is copied to and not kept. `SHOTS` is the folder
## the captures go to and `PICTURES` the one with the pictures. `THING` names one thing (`water_main_a`), `ONLY` one place, `AT` how many
## streets that would do are passed over first and `CLIP` how many pictures of 50 ms to take, `<thing>-<place>-<number>.png`.
##
##     SHOTS=<folder> PICTURES=<folder> godot --path . --resolution 1280x720 --fixed-fps 60 \
##             res://tests/tests.tscn -- probes/shots.gd

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
const SEED := 4242
const DAY := 1
const TICKS_A_PICTURE := 3
## Where she stands: how far from the middle of the thing along the street, and from the middle of the street, in px.
const STAND := {
	"across-upper": Vector2(140.0, -76.0), "across-lower": Vector2(140.0, 76.0),
	"up": Vector2(100.0, 100.0), "up-from-above": Vector2(136.0, -100.0),
	"paved-across-upper": Vector2(140.0, -76.0), "paved-across-lower": Vector2(140.0, 76.0),
	"paved-up": Vector2(100.0, 60.0), "paved-up-from-above": Vector2(136.0, -60.0),
}

var _city: City
var _her: Stroller
var _table: Dictionary
var _pictures: String
var _shots: String

func run(t: TestRunner) -> void:
	_pictures = OS.get_environment("PICTURES")
	_shots = OS.get_environment("SHOTS")
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(SEED))
	var booted: Boot.Booted = await seat.boot(t, "user://curly_walrus_the_burst_water_main.json",
			["--seed", str(SEED), "--day", str(DAY), "--player-view", "--no-focus-pause", "--invincible"])
	await Boot.press_title(t, booted.main)
	await Boot.wait_out_her_door(t, booted.main)
	_city = Boot.city(booted.main)
	_her = Boot.player(booted.main)
	_table = JSON.parse_string(FileAccess.get_file_as_string(_pictures + "/things.json"))
	for layer: CanvasLayer in booted.main.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	_her.set_physics_process(false)
	for place: String in STAND:
		for id: String in ["water_main_a", "water_main_b"]:
			if OS.get_environment("ONLY") in ["", place] and OS.get_environment("THING") in ["", id]:
				await _take(t, id, place)
	booted.free_all()
	seat.end()
	t.check(true, "ran")

func _take(t: TestRunner, id: String, place: String) -> void:
	var paved := place.begins_with("paved")
	var vertical := place.trim_prefix("paved-").begins_with("up")
	var named := "%s_%s%s" % [id, "paved_" if paved else "", "up" if vertical else "across"]
	if not _table.has(named):
		return
	var junction := _junction(vertical, GameEnums.StreetKind.PEDESTRIAN if paved else GameEnums.StreetKind.ORDINARY)
	if junction.x < 0:
		print("SHOT no such street: ", place)
		return
	var lattice := _city.map().lattice()
	var streets := lattice.streets(vertical)
	var crossing := lattice.cross_streets(vertical)
	var corridor := junction.x if vertical else junction.y
	var after := junction.y if vertical else junction.x
	var middle := (crossing.start_px(after) + crossing.width_px() + crossing.start_px(after + 1)) * 0.5
	var over := streets.start_px(corridor) + streets.width_px() * 0.5
	var side := 1.0 if place.ends_with("up") else -1.0
	var stand: Vector2 = STAND[place]
	_her.reset_at(_at(vertical, middle + side * stand.x, over + stand.y), _at(vertical, -side, 0.0))
	await _pass(t, 90)
	RunCity.crowd(_city).clear()
	var events := RunCity.events(_city)
	for other: EventInstance in events.instances().duplicate():
		events.retire(other)
	for tree in _city.props():
		tree.visible = false
	print("SHOT %s %s: middle %s of the street, %s along it" % [id, place, over, middle])
	await _pass(t, 30)
	await _save(t, "%s-%s-street" % [id, place])
	var laid := _lay(named, _at(vertical, middle, over))
	await _pass(t, 5)
	await _save(t, "%s-%s" % [id, place])
	for n in int(OS.get_environment("CLIP")):
		_show(laid[1], "%s/%s_%02d.png" % [_pictures, named, n % int((_table[named] as Dictionary)["pictures"])])
		await _pass(t, TICKS_A_PICTURE)
		await _save(t, "%s-%s-%04d" % [id, place, n])
	for one in laid:
		one.queue_free()
	await _pass(t, 5)

## Lays the shadow and the picture, sorted where `sort` says, in px below the middle of the street.
func _lay(named: String, ground: Vector2) -> Array[Sprite2D]:
	var laid: Array[Sprite2D] = []
	var numbers: Dictionary = _table[named]
	for part: String in ["shadow", "foot"]:
		var sprite := Sprite2D.new()
		sprite.centered = false
		_show(sprite, "%s/%s_%s.png" % [_pictures, named, "shadow" if part == "shadow" else "00"])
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

## A junction whose street down from it, or to the right of it, is one of that kind with houses on both sides.
func _junction(vertical: bool, kind: int) -> Vector2i:
	var count := StreetNetwork.junction_count()
	var skipped := int(OS.get_environment("AT"))
	var rim := 0 if kind == GameEnums.StreetKind.PEDESTRIAN else 2
	for x in range(rim, count.x - rim):
		for y in range(rim, count.y - rim):
			var junction := Vector2i(x, y)
			if x == _city.map().main_road_corridor() or not _is_plain(junction, vertical, kind):
				continue
			if skipped == 0:
				return junction
			skipped -= 1
	return Vector2i(-1, -1)

func _is_plain(junction: Vector2i, vertical: bool, kind: int) -> bool:
	var key := StreetNetwork.Segment.new(_city.map().lattice(), junction, not vertical).key()
	if not _city.map().has_street(key) or _city.map().held_streets().has(key) or _city.map().street_network().by_key(key) == null:
		return false
	var tiles := _city.map().street_network().by_key(key).tile_rect()
	for tile: Vector2i in [tiles.position, tiles.end - Vector2i.ONE]:
		if _city.map().street_kind_at(vertical, tile) != kind:
			return false
	var mid := tiles.position + tiles.size / 2
	var out := Vector2i(tiles.size.x / 2 + 1, 0) if vertical else Vector2i(0, tiles.size.y / 2 + 1)
	# The pedestrian street that runs across lies along the shore and has houses on its upper side alone.
	var below := _city.map().tile_at(mid + out) == GameEnums.TileType.BUILDING or kind == GameEnums.StreetKind.PEDESTRIAN
	return below and _city.map().tile_at(mid - out) == GameEnums.TileType.BUILDING

func _at(vertical: bool, along: float, across: float) -> Vector2:
	return Vector2(across, along) if vertical else Vector2(along, across)

func _pass(t: TestRunner, ticks: int) -> void:
	for tick in ticks:
		await t.get_tree().physics_frame
