extends RefCounted
## Evidence probe for the washed-out burst water main: the real game booted on a day, the crowd, the day's other events and the drawn street
## trees taken off, and on an ordinary street the hole `render.py` wrote, its water moving in it and its two rows of barricades from wall to
## wall, with her and the stroller before it.
##
## Not a suite: it draws rather than asserts. It runs from `tests/probes/`, where it is copied to and not kept. `SHOTS` is the folder
## the captures go to and `PICTURES` the one with the pictures. `ONLY` names one place, `AT` how many streets that would do are passed over
## first and `CLIP` how many pictures of 50 ms to take, `<place>-<number>.png`.
##
##     SHOTS=<folder> PICTURES=<folder> CLIP=48 godot --path . --resolution 1280x720 --fixed-fps 60 \
##             res://tests/tests.tscn -- probes/shots.gd

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
const LOOP := 48
## How far below the middle of the street either row of barricades stands on a street running up, in px.
const ROWS_UP := [77.0, -58.0]
const SEED := 4242
const DAY := 1
const TICKS_A_PICTURE := 3
## Where she stands: how far from the middle of the thing along the street, and from the middle of the street, in px.
const STAND := {
	"across-upper": Vector2(164.0, -76.0), "across-lower": Vector2(164.0, 76.0),
	"up": Vector2(122.0, 100.0), "up-from-above": Vector2(104.0, -100.0),
	"paved-across-upper": Vector2(164.0, -76.0), "paved-across-lower": Vector2(164.0, 76.0),
	"paved-up": Vector2(122.0, 60.0), "paved-up-from-above": Vector2(104.0, -60.0),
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
		if OS.get_environment("ONLY") in ["", place]:
			await _take(t, place)
	booted.free_all()
	seat.end()
	t.check(true, "ran")

func _take(t: TestRunner, place: String) -> void:
	var paved := place.begins_with("paved")
	var vertical := place.trim_prefix("paved-").begins_with("up")
	var named := "washout_%s%s" % ["paved_" if paved else "", "up" if vertical else "across"]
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
	print("SHOT %s: middle %s of the street, %s along it" % [place, over, middle])
	await _pass(t, 30)
	var laid := _lay(named, _at(vertical, middle, over), vertical)
	await _pass(t, 5)
	for n in maxi(1, int(OS.get_environment("CLIP"))):
		_show(laid[1], "%s/%s_%02d.png" % [_pictures, named, n % LOOP])
		await _pass(t, TICKS_A_PICTURE)
		await _save(t, "%s-%04d" % [place, n])
	for one in laid:
		one.queue_free()
	await _pass(t, 5)

## Lays the hole, its water and the two rows: the first two flat, sorted where the picture begins, the rows where they stand.
func _lay(named: String, ground: Vector2, vertical: bool) -> Array[Sprite2D]:
	var laid: Array[Sprite2D] = []
	var hole: Array = (_table[named + "_hole"] as Dictionary)["foot"]
	for part: Array in [["_hole", "_hole", -float(hole[1])], ["_hole", "_00", -float(hole[1]) + 0.5],
			["_row0", "_row0", ROWS_UP[0] if vertical else 0.0], ["_row1", "_row1", ROWS_UP[1] if vertical else 0.0]]:
		var foot: Array = (_table[named + str(part[0])] as Dictionary)["foot"]
		var sort: float = part[2]
		var sprite := Sprite2D.new()
		sprite.centered = false
		_show(sprite, "%s/%s%s.png" % [_pictures, named, part[1]])
		sprite.offset = -Vector2(foot[0], foot[1]) - Vector2(0.0, sort)
		sprite.position = ground + Vector2(0.0, sort)
		_her.get_parent().add_child(sprite)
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
