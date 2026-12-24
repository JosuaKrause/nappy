extends RefCounted
## Evidence probe for the dogs and the dog walker: the real game booted on a day, its crowd, its cars, its events and the drawn
## street trees taken off, and on an ordinary street the timelines `scenes.py` wrote, with her and the stroller beside them.
##
## Not a suite: it draws rather than asserts. It runs from `tests/probes/`, where it is copied to and not kept. `SHOTS` is the folder
## the captures go to, `<scene>-<number>.png`, `TIMELINES` the one with the timelines, `ONLY` the scenes to take, by commas, `AT` how
## many streets that would do are passed over first.
##
##     SHOTS=<folder> TIMELINES=<folder> godot --path . --resolution 1280x720 --fixed-fps 60 \
##             res://tests/tests.tscn -- probes/street.gd

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
const SEED := 4242
const DAY := 1
const TICKS_A_PICTURE := 3
## Where she stands, from the middle of the street, on one running across and on the two sidewalks of one running up.
const STAND_ACROSS := Vector2(-52.0, -92.0)
const STAND_DOWN := Vector2(82.0, 30.0)
const STAND_UP := Vector2(-130.0, 30.0)

var _city: City
var _her: Stroller
var _shots: String
var _textures: Dictionary[String, Texture2D] = {}

func run(t: TestRunner) -> void:
	_shots = OS.get_environment("SHOTS")
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(SEED))
	var booted: Boot.Booted = await seat.boot(t, "user://curly_walrus_the_dogs.json",
			["--seed", str(SEED), "--day", str(DAY), "--player-view", "--no-focus-pause", "--invincible"])
	await Boot.press_title(t, booted.main)
	await Boot.wait_out_her_door(t, booted.main)
	_city = Boot.city(booted.main)
	_her = Boot.player(booted.main)
	for layer: CanvasLayer in booted.main.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	_her.set_physics_process(false)
	var folder := OS.get_environment("TIMELINES")
	for file in DirAccess.get_files_at(folder):
		var scene := file.trim_suffix(".json")
		var only := OS.get_environment("ONLY")
		if only.is_empty() or scene in only.split(","):
			await _take(t, scene, JSON.parse_string(FileAccess.get_file_as_string(folder + "/" + file)) as Dictionary)
	booted.free_all()
	seat.end()
	t.check(true, "ran")

func _take(t: TestRunner, scene: String, told: Dictionary) -> void:
	var vertical: bool = told["up"]
	var middle := _middle(vertical)
	if middle == Vector2.INF:
		print("SHOT no such street: ", scene)
		return
	var stand := STAND_ACROSS
	if vertical:
		stand = STAND_UP if scene.ends_with("-up") else STAND_DOWN
	_her.reset_at(middle + stand, Vector2.UP if vertical else Vector2.RIGHT)
	await _pass(t, 90)
	RunCity.crowd(_city).clear()
	var events := RunCity.events(_city)
	for other: EventInstance in events.instances().duplicate():
		events.retire(other)
	for tree in _city.props():
		tree.visible = false
	await _pass(t, 30)
	print("SHOT ", scene, " at ", middle)
	var foot := Vector2((told["foot"] as Array)[0] as float, (told["foot"] as Array)[1] as float)
	var laid: Array[Node2D] = []
	var number := 0
	for frame: Array in told["frames"]:
		for old in laid:
			old.queue_free()
		laid.clear()
		for thing: Dictionary in frame:
			laid.append(_lay(thing, middle, foot))
		await _pass(t, TICKS_A_PICTURE)
		await _save(t, "%s-%04d" % [scene, number])
		number += 1
	for old in laid:
		old.queue_free()
	await _pass(t, 5)

## One picture, shadow or stretch of a leash, standing on its own place of the ground.
func _lay(thing: Dictionary, middle: Vector2, foot: Vector2) -> Node2D:
	var at := Vector2((thing["at"] as Array)[0] as float, (thing["at"] as Array)[1] as float)
	var made: Node2D
	if thing.has("line"):
		var line := Line2D.new()
		for point: Array in thing["line"]:
			line.add_point(Vector2(point[0] as float, point[1] as float) - at)
		line.width = thing["wide"]
		line.default_color = Color(thing["color"] as String)
		line.joint_mode = Line2D.LINE_JOINT_ROUND
		if thing["ground"]:
			DrawLayer.draw_on(line, DrawLayer.Layer.SHADOWS)
		made = line
	else:
		var sprite := Sprite2D.new()
		sprite.centered = false
		sprite.texture = _texture(thing["file"] as String)
		sprite.offset = -foot
		sprite.flip_h = thing.get("mirrored", false)
		if sprite.flip_h:
			sprite.offset.x = foot.x - sprite.texture.get_width()
		if thing.get("shadow", false):
			DrawLayer.draw_on(sprite, DrawLayer.Layer.SHADOWS)
			sprite.modulate = Palette.SHADOW
		made = sprite
	made.position = middle + at
	_her.get_parent().add_child(made)
	return made

func _texture(path: String) -> Texture2D:
	if not _textures.has(path):
		_textures[path] = ImageTexture.create_from_image(Image.load_from_file(path))
	return _textures[path]

func _save(t: TestRunner, named: String) -> void:
	# Her thoughts would lie over what the pictures show.
	for bubble: Node in t.get_tree().root.find_children("*", "ThoughtBubble", true, false):
		(bubble as CanvasItem).visible = false
		(bubble as CanvasItem).self_modulate.a = 0.0
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	t.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_shots, named])

## The middle of an ordinary street with houses on both sides, running up or across.
func _middle(vertical: bool) -> Vector2:
	var count := StreetNetwork.junction_count()
	var skipped := int(OS.get_environment("AT"))
	var lattice := _city.map().lattice()
	for x in range(2, count.x - 2):
		for y in range(2, count.y - 2):
			var junction := Vector2i(x, y)
			if x == _city.map().main_road_corridor() or not _is_plain(junction, vertical):
				continue
			if skipped > 0:
				skipped -= 1
				continue
			var streets := lattice.streets(vertical)
			var crossing := lattice.cross_streets(vertical)
			var corridor := junction.x if vertical else junction.y
			var after := junction.y if vertical else junction.x
			var along := (crossing.start_px(after) + crossing.width_px() + crossing.start_px(after + 1)) * 0.5
			var over := streets.start_px(corridor) + streets.width_px() * 0.5
			return Vector2(over, along) if vertical else Vector2(along, over)
	return Vector2.INF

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

func _pass(t: TestRunner, ticks: int) -> void:
	for tick in ticks:
		await t.get_tree().physics_frame
