extends RefCounted
## Evidence probe for the man who shouts and the man with the leaf blower: the real game booted on a day, the crowd, the day's other events
## and the drawn street trees taken off, and on a sidewalk of an ordinary street the pictures `render.py` wrote, moving as the game would
## have them move, with her and the stroller beside them for size.
##
## Not a suite: it draws rather than asserts. It runs from `tests/probes/`, where it is copied to and not kept. `PICTURES` is the folder
## with the pictures and `SHOTS` the one the captures go to, `<who>-<place>-<number>.png`, one for every 50 ms of the clip, and
## `<who>-<place>.json`, where on the screen he and she stand. `ONLY` names
## one of `SCENES`, `FEW` takes every so many-th picture alone, and `AT` how many streets that would do are passed over first.
##
##     SHOTS=<folder> PICTURES=<folder> godot --path . --resolution 1280x720 --fixed-fps 60 \
##             res://tests/tests.tscn -- probes/shots.gd

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
const SEED := 4242
const DAY := 1
const TICKS_A_PICTURE := 3
## Who is shown where: the sidewalk, the way he faces, or the first way he walks, and how far along the street from him she stands, in px.
const SCENES := {
	"shouter-upper": ["shouter", "upper", "east", 120.0], "shouter-lower": ["shouter", "lower", "west", -120.0],
	"shouter-left": ["shouter", "left", "south", 95.0], "shouter-right": ["shouter", "right", "north", 95.0],
	"sweeper-upper": ["sweeper", "upper", "east", 118.0], "sweeper-lower": ["sweeper", "lower", "west", -118.0],
	"sweeper-left": ["sweeper", "left", "south", 105.0], "sweeper-right": ["sweeper", "right", "north", 75.0],
}
const WAYS := {"east": Vector2.RIGHT, "west": Vector2.LEFT, "south": Vector2.DOWN, "north": Vector2.UP}
const TURNED := {"east": "west", "west": "east", "south": "north", "north": "south"}
## The ground of one picture of a walk, and the pictures of the shouting man's round. In a clip he walks one round one way and one back.
const GROUND_A_PICTURE := PI / 0.09 / 32.0
const ROUND := 64
const TICKS_A_WAY := 47
const SWEEP := 40

var _city: City
var _her: Stroller
var _notes := {}
var _textures := {}
var _pictures: String

func run(t: TestRunner) -> void:
	_pictures = OS.get_environment("PICTURES")
	for who: String in ["shouter", "sweeper", "leaves"]:
		_notes[who] = JSON.parse_string(FileAccess.get_file_as_string("%s/%s.json" % [_pictures, who]))
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(SEED))
	var booted: Boot.Booted = await seat.boot(t, "user://curly_walrus_the_shouting_man.json",
			["--seed", str(SEED), "--day", str(DAY), "--player-view", "--no-focus-pause", "--invincible"])
	await Boot.press_title(t, booted.main)
	await Boot.wait_out_her_door(t, booted.main)
	_city = Boot.city(booted.main)
	_her = Boot.player(booted.main)
	for layer: CanvasLayer in booted.main.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	_her.set_physics_process(false)
	for scene: String in SCENES:
		if OS.get_environment("ONLY") in ["", scene]:
			await _take(t, scene)
	booted.free_all()
	seat.end()
	t.check(true, "ran")

func _take(t: TestRunner, scene: String) -> void:
	var told: Array = SCENES[scene]
	var place: String = told[1]
	var way: String = told[2]
	var beside: float = told[3]
	var vertical := place in ["left", "right"]
	var junction := _junction(vertical)
	var lattice := _city.map().lattice()
	var streets := lattice.streets(vertical)
	var crossing := lattice.cross_streets(vertical)
	var corridor := junction.x if vertical else junction.y
	var after := junction.y if vertical else junction.x
	var middle := (crossing.start_px(after) + crossing.width_px() + crossing.start_px(after + 1)) * 0.5
	var first := place in ["upper", "left"]
	var low := streets.start_px(corridor) + (0.0 if first else streets.px_of(streets.road_end()))
	var high := streets.start_px(corridor) + (streets.px_of(streets.road_start()) if first else streets.width_px())
	var spot := _at(vertical, middle, (low + high) * 0.5).round()
	_her.reset_at(_at(vertical, middle + beside, (low + high) * 0.5), _at(vertical, -signf(beside), 0.0))
	await _pass(t, 90)
	RunCity.crowd(_city).clear()
	var events := RunCity.events(_city)
	for other: EventInstance in events.instances().duplicate():
		events.retire(other)
	for tree in _city.props():
		tree.visible = false
	await _pass(t, 30)
	var screen := t.get_viewport().get_canvas_transform()
	var there := FileAccess.open("%s/%s.json" % [OS.get_environment("SHOTS"), scene], FileAccess.WRITE)
	there.store_string(JSON.stringify({"him": [(screen * spot).x, (screen * spot).y],
			"her": [(screen * _her.global_position).x, (screen * _her.global_position).y], "times": screen.get_scale().x}))
	there.close()
	print("SHOT %s: %s, sidewalk %s to %s" % [scene, spot, low, high])
	if told[0] == "shouter":
		await _walks(t, scene, spot, way)
	else:
		await _sweeps(t, scene, spot, way)
	await _pass(t, 5)

func _walks(t: TestRunner, scene: String, spot: Vector2, way: String) -> void:
	var shadow := _sprite(DrawLayer.Layer.SHADOWS)
	var man := _sprite(DrawLayer.Layer.ENTITIES)
	var start := spot - (WAYS[way] as Vector2) * GROUND_A_PICTURE * ROUND * 0.5
	for n: int in _each(2 * TICKS_A_WAY):
		var gone := fposmod(float(n), TICKS_A_WAY) / TICKS_A_WAY * ROUND
		var back: bool = n >= TICKS_A_WAY
		var facing: String = TURNED[way] if back else way
		var picture := roundi(gone) % ROUND
		var ground := (ROUND - gone if back else gone) * GROUND_A_PICTURE
		# He is drawn where the picture shown belongs, so that a foot stays where it is put down.
		var off := (roundf(gone) - gone) * GROUND_A_PICTURE
		var at := start + (WAYS[way] as Vector2) * ground + (WAYS[facing] as Vector2) * off
		# Mirrored he goes on where he was, with his other arm and his other leg: what he does with his arms never jumps when he turns.
		var mirrored: bool = facing == "west"
		_show(man, "shouter/walk_%s_%d.png" % ["east" if mirrored else facing, picture], _notes["shouter"]["anchor"], at, 0.0, mirrored)
		_show(shadow, "long-shadows/shouter_walk_%s_%d.png" % [facing, picture / 2],
				_notes["shouter"]["shadow"]["anchor"], at)
		await _save(t, "%s-%04d" % [scene, n])
	shadow.queue_free()
	man.queue_free()

func _sweeps(t: TestRunner, scene: String, spot: Vector2, way: String) -> void:
	var laid: Array[Sprite2D] = []
	for layer: DrawLayer.Layer in [DrawLayer.Layer.SHADOWS, DrawLayer.Layer.SHADOWS, DrawLayer.Layer.ENTITIES,
			DrawLayer.Layer.ENTITIES, DrawLayer.Layer.ENTITIES]:
		laid.append(_sprite(layer))
	# The heap lies ahead of him: before him where he faces down the screen, and else he is before it.
	var sorts: float = {"south": 24.0, "north": -40.0}.get(way, -1.0)
	_show(laid[0], "long-shadows/leaves_heap_%s.png" % way, _notes["leaves"]["shadow"]["anchor"], spot)
	_show(laid[2], "leaves/heap_%s.png" % way, _notes["leaves"]["heap"]["anchor"], spot, sorts)
	for n: int in _each(SWEEP):
		var quarter: int = n / 10
		var along: int = n % 10
		var man: int = 10 + [along, 10 - along, -along, along - 10][quarter]
		_show(laid[1], "long-shadows/sweeper_stand_%s_%d.png" % [way, man / 2], _notes["sweeper"]["shadow"]["anchor"], spot)
		_show(laid[3], "sweeper/stand_%s_%d.png" % [way, man], _notes["sweeper"]["anchor"], spot)
		_show(laid[4], "leaves/air_%s_%d.png" % [way, n], _notes["leaves"]["air"]["anchor"], spot, sorts + 2.0)
		await _save(t, "%s-%04d" % [scene, n])
	for one in laid:
		one.queue_free()

func _each(count: int) -> Array:
	return range(0, count, maxi(1, int(OS.get_environment("FEW"))))

func _sprite(layer: DrawLayer.Layer) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.centered = false
	_her.get_parent().add_child(sprite)
	DrawLayer.draw_on(sprite, layer)
	if layer == DrawLayer.Layer.SHADOWS:
		sprite.modulate = Palette.SHADOW
	return sprite

## Shows a picture with the ground it stands on at `at`, sorted `sort` px below that.
func _show(sprite: Sprite2D, path: String, anchor: Array, at: Vector2, sort := 0.0, mirrored := false) -> void:
	if not _textures.has(path):
		_textures[path] = ImageTexture.create_from_image(Image.load_from_file(_pictures + "/" + path))
	sprite.texture = _textures[path]
	sprite.flip_h = mirrored
	var foot := Vector2(anchor[0], anchor[1])
	if mirrored:
		foot.x = sprite.texture.get_width() - foot.x
	sprite.offset = -foot - Vector2(0.0, sort)
	sprite.position = at + Vector2(0.0, sort)
	sprite.reset_physics_interpolation()

func _save(t: TestRunner, named: String) -> void:
	await _pass(t, TICKS_A_PICTURE)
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
