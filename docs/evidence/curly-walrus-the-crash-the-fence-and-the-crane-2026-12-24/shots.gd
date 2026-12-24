extends RefCounted
## Captures what shuts a whole street in the running game: a day is booted, the crowd, the day's other events and the drawn street trees are
## taken off, and on a street with houses on both sides each thing of `PICTURES` is laid wall to wall with her and the stroller before it.
## It is copied to `tests/probes/` for a run and is no suite; the README beside it has the command. `SHOTS` is the folder the captures go to,
## `<thing>-<place>.png` and of a thing that moves `<thing>-<place>-<number>.png`, `THING` names one thing, `ONLY` one place, and `AT` how many
## streets that would do are passed over first.

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
const SEED := 4242
const DAY := 1
const PLACES: Array[String] = ["across-upper", "across-lower", "up", "up-from-above"]
const TICKS_A_PICTURE := 3
## How far from the middle of the street she stands in each place, and how far from the middle of each thing along the street.
const BESIDE := {"across-upper": -76.0, "across-lower": 76.0, "up": 100.0, "up-from-above": -100.0}
const STAND := {
	"crash": {"across-upper": 84.0, "across-lower": 92.0, "up": 84.0, "up-from-above": 84.0},
	"works_fence": {"across-upper": 70.0, "across-lower": 70.0, "up": 62.0, "up-from-above": 62.0},
	"crane": {"across-upper": 150.0, "across-lower": 150.0},
}

var _city: City
var _her: Stroller
var _table: Dictionary
var _pictures := OS.get_environment("PICTURES")
var _shots := OS.get_environment("SHOTS")

func run(t: TestRunner) -> void:
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(SEED))
	var booted: Boot.Booted = await seat.boot(t, "user://curly_walrus_crash_fence_crane.json",
			["--seed", str(SEED), "--day", str(DAY), "--player-view", "--no-focus-pause", "--invincible"])
	await Boot.press_title(t, booted.main)
	await Boot.wait_out_her_door(t, booted.main)
	_city = Boot.city(booted.main)
	_her = Boot.player(booted.main)
	_table = JSON.parse_string(FileAccess.get_file_as_string(_pictures + "/things.json"))
	for layer: CanvasLayer in booted.main.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	_her.set_physics_process(false)
	for id: String in STAND:
		for place in PLACES:
			var kind := "up" if place.begins_with("up") else "across"
			if OS.get_environment("ONLY") in ["", place] and OS.get_environment("THING") in ["", id] and _table.has("%s_%s" % [id, kind]) \
					and (STAND[id] as Dictionary).has(place):
				await _take(t, id, place, "%s_%s" % [id, kind])
	booted.free_all()
	seat.end()
	t.check(true, "ran")

func _take(t: TestRunner, id: String, place: String, named: String) -> void:
	var vertical := place.begins_with("up")
	var wanted := GameEnums.StreetKind.PEDESTRIAN if id == "works_fence" else GameEnums.StreetKind.ORDINARY
	var junction := _junction(vertical, wanted)
	if junction.x < 0:
		print("SHOT %s %s: no street" % [id, place])
		return
	var lattice := _city.map().lattice()
	var streets := lattice.streets(vertical)
	var crossing := lattice.cross_streets(vertical)
	var corridor := junction.x if vertical else junction.y
	var after := junction.y if vertical else junction.x
	var middle := (crossing.start_px(after) + crossing.width_px() + crossing.start_px(after + 1)) * 0.5
	var over := streets.start_px(corridor) + streets.width_px() * 0.5
	var side := 1.0 if place == "up" else -1.0
	_her.reset_at(_at(vertical, middle + side * float(STAND[id][place]), over + float(BESIDE[place])), _at(vertical, -side, 0.0))
	await _pass(t, 90)
	var events := RunCity.events(_city)
	RunCity.crowd(_city).clear()
	for other: EventInstance in events.instances().duplicate():
		events.retire(other)
	for tree in _city.props():
		tree.visible = false
	print("SHOT %s %s: junction %s, middle %s of the street, %s along it, wide %s" % [id, place, junction, over, middle, streets.width_px()])
	var laid := _lay(named, _at(vertical, middle, over))
	await _pass(t, 5)
	await _save(t, "%s-%s" % [id, place])
	var numbers: Dictionary = _table[named]
	if numbers.has("moving"):
		var loose := Sprite2D.new()
		loose.centered = false
		loose.offset = -_spot(numbers["moving"]) - Vector2(0.0, 130.0)
		loose.position = _at(vertical, middle, over) + Vector2(0.0, 130.0)
		_her.get_parent().add_child(loose)
		laid.append(loose)
		for n in int(numbers["pictures"]):
			_show(loose, "%s/%s_%s_%02d.png" % [_pictures, named, numbers["what"], n])
			await _pass(t, TICKS_A_PICTURE)
			await _save(t, "%s-%s-%02d" % [id, place, n])
	for one in laid:
		one.queue_free()
	await _pass(t, 5)

## Lays the shadow and the picture of a thing, sorted among whoever walks where `sort` says, in px below the middle of the street. What
## stands behind her or away from her is a picture of its own, `<thing>_far`, sorted at its own line.
func _lay(named: String, ground: Vector2) -> Array[Sprite2D]:
	var laid: Array[Sprite2D] = []
	var numbers: Dictionary = _table[named]
	for part: String in ["shadow", "foot"]:
		var sprite := Sprite2D.new()
		sprite.centered = false
		_show(sprite, "%s/%s%s.png" % [_pictures, named, "_shadow" if part == "shadow" else ""])
		var sort := float(numbers["sort"]) if part == "foot" else 0.0
		sprite.offset = -_spot(numbers[part]) - Vector2(0.0, sort)
		sprite.position = ground + Vector2(0.0, sort)
		_her.get_parent().add_child(sprite)
		if part == "shadow":
			DrawLayer.draw_on(sprite, DrawLayer.Layer.SHADOWS)
			sprite.modulate = Palette.SHADOW
		laid.append(sprite)
	return laid

func _spot(pair: Array) -> Vector2:
	return Vector2(pair[0], pair[1])

func _show(sprite: Sprite2D, path: String) -> void:
	sprite.texture = ImageTexture.create_from_image(Image.load_from_file(path))

func _save(t: TestRunner, named: String) -> void:
	for bubble: Node in t.get_tree().root.find_children("*", "ThoughtBubble", true, false):
		(bubble as CanvasItem).self_modulate.a = 0.0  # her thoughts would lie over what the pictures show
		(bubble as CanvasItem).visible = false
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	t.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_shots, named])

## A junction whose street down from it, or to the right of it, is one of `wanted` with houses on both sides.
func _junction(vertical: bool, wanted: GameEnums.StreetKind) -> Vector2i:
	var count := StreetNetwork.junction_count()
	var skipped := int(OS.get_environment("AT"))
	for x in range(1, count.x - 1):
		for y in range(1, count.y - 1):
			if not _will_do(Vector2i(x, y), vertical, wanted):
				continue
			if skipped == 0:
				return Vector2i(x, y)
			skipped -= 1
	return Vector2i(-1, -1)

func _will_do(junction: Vector2i, vertical: bool, wanted: GameEnums.StreetKind) -> bool:
	var key := StreetNetwork.Segment.new(_city.map().lattice(), junction, not vertical).key()
	if not _city.map().has_street(key) or _city.map().held_streets().has(key):
		return false
	var tiles := _city.map().street_network().by_key(key).tile_rect()
	for tile: Vector2i in [tiles.position, tiles.end - Vector2i.ONE]:
		if _city.map().street_kind_at(vertical, tile) != wanted:
			return false
	var mid := tiles.position + tiles.size / 2
	var out := Vector2i(tiles.size.x / 2 + 1, 0) if vertical else Vector2i(0, tiles.size.y / 2 + 1)
	return _city.map().tile_at(mid + out) == GameEnums.TileType.BUILDING and _city.map().tile_at(mid - out) == GameEnums.TileType.BUILDING

func _at(vertical: bool, along: float, across: float) -> Vector2:
	return Vector2(across, along) if vertical else Vector2(along, across)

func _pass(t: TestRunner, ticks: int) -> void:
	for tick in ticks:
		await t.get_tree().physics_frame
