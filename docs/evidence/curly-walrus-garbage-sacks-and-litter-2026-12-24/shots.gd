extends RefCounted
## Evidence probe for the kit of trash: the real game booted on a day, the crowd, the day's events, the drawn trees, sacks and litter taken off,
## and in its streets and alleys the pictures `finish.py` wrote, with her and the stroller beside them for size.
##
## Not a suite: it draws rather than asserts. It runs from `tests/probes/`, where it is copied to and not kept. `PICTURES` is the folder with
## the pictures and `SHOTS` the one the captures go to, `<scene>-day-<day>.png`, or `<scene>-day-<day>-<number>.png` for every 50 ms of a scene
## she walks through, and beside it `<scene>-day-<day>.json`, where on the screen the scene's middle is. `DAY` is the day, `ONLY` names one of
## `SCENES`, and `AT` how many streets that would do are passed over first.
##
##     DAY=13 SHOTS=<folder> PICTURES=<folder> godot --path . --resolution 1280x720 --fixed-fps 60 \
##             res://tests/tests.tscn -- probes/shots.gd

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
const SEED := 4242
const FRAMES_A_PICTURE := 3
const PICTURES_OF_A_WALK := 60
const FIXTURES := "res://art/illustrated/street-fixtures/"
const LONG := "res://art/illustrated/long-shadows/"
const VANS := "res://art/illustrated/event-vehicles/"
## Where she stands along the street, and what lies and stands there: the picture, how far along from the middle, and how far from the wall, or
## with a `-` in front of its name from the curb, in px. An `=` in front of a name mirrors it.
const GROWS := {
	7: [["sack_a", 62, 11], ["litter_cup", 22, 8], ["litter_newspaper", 124, 42]],
	9: [["heap_small_across", 62, 14], ["litter_cup", 22, 8], ["litter_newspaper", 124, 42], ["-litter_drift_across", -8, 5], ["-litter_bag", 44, 12]],
	13: [["heap_large_across", 62, 18], ["litter_cup", 16, 8], ["litter_newspaper", 124, 42], ["-litter_drift_across", -8, 5], ["-litter_bag", 44, 12],
			["-litter_pizza_box", 84, 15], ["litter_papers", -84, 48]],
}
const HEAPS_ACROSS := [["heap_large_across", -92, 18], ["heap_boards_across", 46, 14], ["heap_small_across", 100, 14], ["litter_papers", -28, 30],
		["-litter_bottle", 56, 12], ["-litter_drift_across", -60, 5], ["-litter_bag", -4, 10]]
const HEAPS_UP := [["heap_large_up", -56, 17], ["heap_boards_up", 6, 16], ["heap_small_up", 54, 16], ["litter_papers", -16, 44], ["-litter_drift_up", 44, 5]]
const SCENES := {
	"grows": ["upper", -34.0, []],
	"upper": ["upper", 165.0, HEAPS_ACROSS],
	"lower": ["lower", 165.0, HEAPS_ACROSS],
	"left": ["left", 88.0, HEAPS_UP],
	"right": ["right", 88.0, HEAPS_UP],
	"bins": ["upper", -58.0, [["-bin_over_a", 6, 14], ["heap_boards_across", 62, 14], ["-sacks_two", 42, 14], ["-litter_newspaper", -30, 26],
			["sack_torn", -118, 11]]],
	"walk": ["upper", -150.0, [["heap_small_across", 60, 14], ["-litter_newspaper", -58, 30], ["litter_papers", 96, 46], ["-litter_bag", 24, 28],
			["-litter_can", -14, 36], ["-litter_drift_across", -90, 5], ["sack_b", -76, 11]]],
	"alley": ["alley", 62.0, [["sacks_two", -54, 14], ["sack_b", 4, 11], ["litter_bottle", -18, 30], ["litter_papers", 34, 12], ["-litter_drift_up", -30, 6]]],
}

var _city: City
var _her: Stroller
var _notes := {}
var _pictures: String
var _day: int
var _saved_at := 0
var _laid: Array[Sprite2D] = []

func run(t: TestRunner) -> void:
	_pictures = OS.get_environment("PICTURES")
	_day = int(OS.get_environment("DAY"))
	_notes = JSON.parse_string(FileAccess.get_file_as_string(_pictures + "/trash.json"))
	var bins: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(
			"res://docs/evidence/spotted-stork-the-bin-filling-2026-12-20/renders/parts.json"))
	for part: String in bins:
		_notes[part] = {"anchor": bins[part]["foot"]}
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(SEED))
	var booted: Boot.Booted = await seat.boot(t, "user://curly_walrus_trash.json",
			["--seed", str(SEED), "--day", str(_day), "--player-view", "--no-focus-pause", "--invincible"])
	await Boot.press_title(t, booted.main)
	await Boot.wait_out_her_door(t, booted.main)
	_city = Boot.city(booted.main)
	_her = Boot.player(booted.main)
	for layer: CanvasLayer in booted.main.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	for scene: String in SCENES:
		if OS.get_environment("ONLY") in ["", scene]:
			await _take(t, scene)
	booted.free_all()
	seat.end()
	t.check(true, "ran")

func _take(t: TestRunner, scene: String) -> void:
	var told: Array = SCENES[scene]
	var place: String = told[0]
	var beside: float = told[1]
	var things: Array = GROWS[_day] if scene == "grows" else told[2]
	var vertical := place in ["left", "right"]
	var middle: float
	var wall: float
	var curb: float
	if place == "alley":
		var ground := _alley()
		vertical = ground.size.y > ground.size.x
		middle = ground.get_center().y if vertical else ground.get_center().x
		wall = ground.position.x if vertical else ground.position.y
		curb = ground.end.x if vertical else ground.end.y
	else:
		var junction := _junction(vertical)
		var lattice := _city.map().lattice()
		var streets := lattice.streets(vertical)
		var crossing := lattice.cross_streets(vertical)
		var corridor := junction.x if vertical else junction.y
		var after := junction.y if vertical else junction.x
		middle = (crossing.start_px(after) + crossing.width_px() + crossing.start_px(after + 1)) * 0.5
		var start := streets.start_px(corridor)
		var first := place in ["upper", "left"]
		wall = start if first else start + streets.width_px()
		curb = start + (streets.px_of(streets.road_start()) if first else streets.px_of(streets.road_end()))
	var walks := scene == "walk"
	var hers := (wall + curb) * 0.5 + (signf(curb - wall) * 10.0 if walks else 0.0)
	_empty()
	_her.set_physics_process(true)
	_her.reset_at(_at(vertical, middle + beside, hers), _at(vertical, -signf(beside), 0.0))
	# Whatever is near where she is put is taken away in the same tick, or its warning stays over her, who stands still.
	for tick in 90:
		await _pass(t, 1)
		_empty()
	_her.set_physics_process(false)
	for one in _city.props():
		one.visible = false
	(_city.get_node("Decals") as CityDecals).set_placed([])
	for thing: Array in things:
		var named: String = thing[0]
		var from := curb if named.begins_with("-") else wall
		var inward := signf(wall - curb) if named.begins_with("-") else signf(curb - wall)
		named = named.trim_prefix("-")
		_lay(named, _at(vertical, middle + float(thing[1]), from + inward * float(thing[2])).round())
	await _pass(t, 30)
	var screen := t.get_viewport().get_canvas_transform()
	var spot := _at(vertical, middle, (wall + curb) * 0.5)
	var there := FileAccess.open("%s/%s-day-%d.json" % [OS.get_environment("SHOTS"), scene, _day], FileAccess.WRITE)
	there.store_string(JSON.stringify({"middle": [(screen * spot).x, (screen * spot).y], "times": screen.get_scale().x,
			"vertical": vertical, "deep": absf(curb - wall)}))
	there.close()
	print("SHOT %s: %s, wall %s, curb %s, vertical %s" % [scene, spot, wall, curb, vertical])
	if walks:
		_her.set_physics_process(true)
		Input.action_press("move_right")
		for n in PICTURES_OF_A_WALK:
			await _save(t, "%s-day-%d-%04d" % [scene, _day, n])
		Input.action_release("move_right")
		_her.set_physics_process(false)
	else:
		await _save(t, "%s-day-%d" % [scene, _day])
	for one in _laid:
		one.queue_free()
	_laid.clear()
	await _pass(t, 5)

func _empty() -> void:
	RunCity.crowd(_city).clear()
	var events := RunCity.events(_city)
	for other: EventInstance in events.instances().duplicate():
		events.retire(other)

## Lays one thing with its ground point at `at`: litter with the ground, and what stands with its long shadow, sorted at its foot.
func _lay(named: String, at: Vector2) -> void:
	var mirrored := named.begins_with("=")
	named = named.trim_prefix("=")
	if named.begins_with("bin_"):
		_show(DrawLayer.Layer.GROUND_MARKS, FIXTURES + named.replace("over", "trash") + ".png", _notes[named.replace("over", "trash")]["anchor"], at)
		_show(DrawLayer.Layer.SHADOWS, LONG + named + ".png", [24, 5], at)
		_show(DrawLayer.Layer.ENTITIES, FIXTURES + named + ".png", _notes[named]["anchor"], at)
		return
	var note: Dictionary = _notes[named]
	if named.begins_with("litter_"):
		_show(DrawLayer.Layer.GROUND_MARKS, "%s/trash/%s.png" % [_pictures, named], note["anchor"], at, mirrored)
		return
	_show(DrawLayer.Layer.SHADOWS, "%s/long-shadows/%s.png" % [_pictures, named], note["shadow"]["anchor"], at)
	_show(DrawLayer.Layer.ENTITIES, "%s/trash/%s.png" % [_pictures, named], note["anchor"], at, mirrored)

func _show(layer: DrawLayer.Layer, path: String, anchor: Array, at: Vector2, mirrored := false) -> void:
	var sprite := Sprite2D.new()
	sprite.centered = false
	_her.get_parent().add_child(sprite)
	DrawLayer.draw_on(sprite, layer)
	if layer == DrawLayer.Layer.SHADOWS:
		sprite.modulate = Palette.SHADOW
	sprite.texture = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(path)))
	sprite.flip_h = mirrored
	var foot := Vector2(anchor[0], anchor[1])
	if mirrored:
		foot.x = sprite.texture.get_width() - foot.x
	sprite.offset = -foot
	sprite.position = at
	sprite.reset_physics_interpolation()
	_laid.append(sprite)

func _save(t: TestRunner, named: String) -> void:
	while Engine.get_process_frames() < _saved_at + FRAMES_A_PICTURE:
		await t.get_tree().process_frame
	_saved_at = Engine.get_process_frames()
	# Her thoughts would lie over what the pictures show.
	for bubble: Node in t.get_tree().root.find_children("*", "ThoughtBubble", true, false):
		(bubble as CanvasItem).visible = false
		(bubble as CanvasItem).self_modulate.a = 0.0
	await RenderingServer.frame_post_draw
	t.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("SHOTS"), named])

## The ground of an alley two tiles wide that runs straight between houses.
func _alley() -> Rect2:
	var map := _city.map()
	var skipped := int(OS.get_environment("AT"))
	for y in map.size_in_tiles().y:
		for x in map.size_in_tiles().x:
			var tile := Vector2i(x, y)
			if not _is_alley(tile) or _is_alley(tile - Vector2i(1, 0)) or _is_alley(tile - Vector2i(0, 1)):
				continue
			var size := Vector2i.ONE
			while _is_alley(tile + Vector2i(size.x, 0)):
				size.x += 1
			while _is_alley(tile + Vector2i(0, size.y)):
				size.y += 1
			if mini(size.x, size.y) != 2 or maxi(size.x, size.y) < 6:
				continue
			if skipped == 0:
				var first := map.tile_to_world(tile)
				var last := map.tile_to_world(tile + size - Vector2i.ONE)
				return Rect2(first, last - first).grow(Tuning.TILE_SIZE * 0.5)
			skipped -= 1
	return Rect2()

func _is_alley(tile: Vector2i) -> bool:
	return _city.map().tile_at(tile) == GameEnums.TileType.ALLEY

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
	if not _city.map().has_street(key) or _city.map().held_streets().has(key) or _city.map().street_network().by_key(key) == null:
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
