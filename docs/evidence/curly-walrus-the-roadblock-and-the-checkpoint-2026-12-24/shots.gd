extends RefCounted
## Captures the roadblocks and the checkpoint in the running game: a day is booted, the crowd, the day's other events and the drawn street
## trees are taken off, and on a street with houses on both sides the pieces of `PICTURES` are laid where the game stands its own, with her and
## the stroller before them. It is copied to `tests/probes/` for a run and is no suite; the README beside it has the command. `SHOTS` is the
## folder the captures go to, `<thing>-<place>.png`, and with `CLIP` set `<thing>-<place>-<number>.png` of what moves. `THING` names one thing,
## `ONLY` one place, `AT` how many streets that would do are passed over first.

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
var _seed := int(OS.get_environment("SEED")) if OS.get_environment("SEED") != "" else 4242
const DAY := 1
const PLACES: Array[String] = ["across-upper", "across-lower", "up", "up-from-above"]
const TICKS_A_PICTURE := 3
## How far from the middle of the street she stands in each place, and how far from the thing along the street.
const BESIDE := {"across-upper": -76.0, "across-lower": 76.0, "up": 100.0, "up-from-above": -100.0}
const STAND := {
	"police": {"across-upper": 92.0, "across-lower": 92.0, "up": 84.0, "up-from-above": 74.0},
	"army": {"across-upper": 98.0, "across-lower": 98.0, "up": 92.0, "up-from-above": 78.0},
	"police_open": {"across-upper": 92.0, "up": 84.0},
	"army_open": {"across-upper": 98.0, "up": 92.0},
	"checkpoint": {"across-upper": 92.0, "across-lower": 92.0, "up": 84.0, "up-from-above": 74.0},
}
## The middles of the two sidewalks from the middle of the road, by the street running up or across.
const SIDEWALK := {true: 104.0, false: 84.0}
## The pictures of the boom from down to up, and how long the clips' parts are, in pictures of 50 ms.
const STEPS := 6
const CLIP_BOOM := {"down": 16, "up": 24}

var _city: City
var _her: Stroller
var _table: Dictionary
var _pictures := OS.get_environment("PICTURES")
var _shots := OS.get_environment("SHOTS")

func run(t: TestRunner) -> void:
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(_seed))
	var booted: Boot.Booted = await seat.boot(t, "user://curly_walrus_roadblock_checkpoint.json",
			["--seed", str(_seed), "--day", str(DAY), "--player-view", "--no-focus-pause", "--invincible"])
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
			if OS.get_environment("ONLY") in ["", place] and OS.get_environment("THING") in ["", id] \
					and (STAND[id] as Dictionary).has(place):
				await _take(t, id, place)
	booted.free_all()
	seat.end()
	t.check(true, "ran")

func _take(t: TestRunner, id: String, place: String) -> void:
	var vertical := place.begins_with("up")
	var junction := _junction(vertical, GameEnums.StreetKind.ORDINARY)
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
	var ground := _at(vertical, middle, over)
	var laid: Array[Sprite2D] = []
	var way := "up" if vertical else "across"
	var aside: float = SIDEWALK[vertical]
	var booth: Array[Sprite2D] = []
	var boom: Array[Sprite2D] = []
	if id == "checkpoint":
		booth = _lay("hut_left" if vertical else "hut_upper", ground + _at(vertical, 0.0, -aside))
		laid.append_array(booth)
		boom = _lay("boom_%s_0" % way, ground)
		laid.append_array(boom)
		laid.append_array(_lay("hut_right" if vertical else "hut_lower", ground + _at(vertical, 0.0, aside)))
		for hut: float in [-aside, aside]:
			laid.append_array(_man("guard", "south", ground + _at(vertical, 0.0, hut) + (Vector2(0.0, 22.0) if vertical else Vector2(22.0, 1.0))))
	else:
		var kind := id.trim_suffix("_open")
		var man := "policeman" if kind == "police" else "guard"
		laid.append_array(_lay("%s_sidewalk_%s" % [kind, way], ground + _at(vertical, 0.0, -aside)))
		laid.append_array(_lay("%s_road_%s" % [kind, way], ground))
		if not id.ends_with("_open"):
			var beyond := "sidewalk_beyond" if kind == "police" else "sidewalk"
			laid.append_array(_lay("%s_%s_%s" % [kind, beyond, way], ground + _at(vertical, 0.0, aside)))
		if vertical:
			laid.append_array(_man(man, "south", ground + Vector2(-34.0, 46.0)))
			laid.append_array(_man(man, "north", ground + Vector2(34.0, -34.0)))
		else:
			laid.append_array(_man(man, "west", ground + Vector2(-46.0, 4.0)))
			laid.append_array(_man(man, "east", ground + Vector2(46.0, 4.0)))
	await _pass(t, 5)
	await _save(t, "%s-%s" % [id, place])
	if id == "checkpoint" and OS.get_environment("CLIP") == "boom":
		await _boom_clip(t, "boom-" + place, way, boom)
	if id == "checkpoint" and OS.get_environment("CLIP") == "door" and vertical:
		laid.append_array(await _door_clip(t, "door-" + place, ground + _at(vertical, 0.0, -aside), booth))
	for one in laid:
		one.queue_free()
	await _pass(t, 5)

## The boom rises, stays up and comes down again, a step of it to a picture.
func _boom_clip(t: TestRunner, named: String, way: String, boom: Array[Sprite2D]) -> void:
	var shown: Array[int] = []
	for n in int(CLIP_BOOM["down"]):
		shown.append(0)
	for step in range(1, STEPS):
		shown.append(step)
	for n in int(CLIP_BOOM["up"]):
		shown.append(STEPS - 1)
	for step in range(1, STEPS):
		shown.append(STEPS - 1 - step)
	for n in shown.size():
		_dress(boom, "boom_%s_%d" % [way, shown[n]])
		await _pass(t, TICKS_A_PICTURE)
		await _save(t, "%s-%03d" % [named, n])

## The door of the hut at `hut` opens, a guard steps out of it and runs after her across the road, and it shuts behind him.
func _door_clip(t: TestRunner, named: String, hut: Vector2, booth: Array[Sprite2D]) -> Array[Sprite2D]:
	var his := _man("guard", "south", hut)
	var door := hut + Vector2(-14.0, 7.0)
	var corner := door + Vector2(0.0, 46.0)
	var after_her := (_her.global_position - corner).normalized()
	var guard := ModelledFigure.guard()
	for n in 46:
		var out := n - 12
		_dress(booth, "hut_left_open" if n >= 10 and n < 24 else "hut_left")
		var gone := maxf(0.0, (out - 3) * 0.05 * 130.0)
		var down := minf(gone, 46.0)
		var facing := EightDirection.nearest(Vector2.DOWN if gone <= 46.0 else after_her)
		for sprite in his:
			sprite.visible = out >= 0
			sprite.position = door + Vector2(0.0, down) + after_her * (gone - down)
		if gone > 0.0:
			var shown := guard.picture(ModelledFigure.Pose.RUNNING, facing, gone)
			_show(his[1], "res://art/%s.png" % shown)
			_show(his[0], "res://art/%s.png" % shown.replace("guard/", "long-shadows/guard_"))
		await _pass(t, TICKS_A_PICTURE)
		await _save(t, "%s-%03d" % [named, n])
	return his

## One man standing with his feet at `feet`, his long shadow first.
func _man(who: String, toward: String, feet: Vector2) -> Array[Sprite2D]:
	var laid: Array[Sprite2D] = []
	var on_shadow := Vector2(35.0, 6.0) if who == "policeman" else Vector2(37.0, 6.0)
	var drawn := toward
	if who == "guard" and toward == "west":
		drawn = "east"
	for part: String in ["shadow", "man"]:
		var sprite := Sprite2D.new()
		sprite.centered = false
		_show(sprite, "res://art/illustrated/long-shadows/%s_stand_%s.png" % [who, toward] if part == "shadow" \
				else "res://art/illustrated/%s/stand_%s.png" % [who, drawn])
		sprite.offset = -on_shadow if part == "shadow" else -Vector2(22.0, 43.0)
		sprite.flip_h = part == "man" and drawn != toward
		sprite.position = feet
		_her.get_parent().add_child(sprite)
		if part == "shadow":
			DrawLayer.draw_on(sprite, DrawLayer.Layer.SHADOWS)
			sprite.modulate = Palette.SHADOW
		laid.append(sprite)
	return laid

## Lays the shadow and the picture of a thing, sorted among whoever walks where its ground point is.
func _lay(named: String, ground: Vector2) -> Array[Sprite2D]:
	var laid: Array[Sprite2D] = []
	for part: String in ["shadow", "foot"]:
		var sprite := Sprite2D.new()
		sprite.centered = false
		sprite.position = ground
		_her.get_parent().add_child(sprite)
		if part == "shadow":
			DrawLayer.draw_on(sprite, DrawLayer.Layer.SHADOWS)
			sprite.modulate = Palette.SHADOW
		laid.append(sprite)
	_dress(laid, named)
	return laid

## Shows the thing `named` on a pair of sprites `_lay()` made.
func _dress(pair: Array[Sprite2D], named: String) -> void:
	var numbers: Dictionary = _table[named]
	_show(pair[0], "%s/%s_shadow.png" % [_pictures, named])
	pair[0].offset = -_spot(numbers["shadow"])
	_show(pair[1], "%s/%s.png" % [_pictures, named])
	pair[1].offset = -_spot(numbers["foot"])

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
		for y in range(1, count.y):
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
	for house: Building in _city._buildings:
		if (house.is_power_station() or house.is_a_front_yard()) and house.global_position.distance_to(Vector2(mid) * 32.0) < 900.0:
			return false
	var out := Vector2i(tiles.size.x / 2 + 1, 0) if vertical else Vector2i(0, tiles.size.y / 2 + 1)
	# The one street for people on foot that runs across lies along the southern shore, with houses above it alone.
	var shore := wanted == GameEnums.StreetKind.PEDESTRIAN and not vertical
	return (shore or _city.map().tile_at(mid + out) == GameEnums.TileType.BUILDING) and _city.map().tile_at(mid - out) == GameEnums.TileType.BUILDING

func _at(vertical: bool, along: float, across: float) -> Vector2:
	return Vector2(across, along) if vertical else Vector2(along, across)

func _pass(t: TestRunner, ticks: int) -> void:
	for tick in ticks:
		await t.get_tree().physics_frame
