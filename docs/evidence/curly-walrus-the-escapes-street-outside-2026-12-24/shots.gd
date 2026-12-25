extends RefCounted
## Captures what the war has left on the streets of the escape in the running game: the escape's city is booted on its night, its seals and
## dangers are taken off, and where the game stands one of its own the picture of `PICTURES` is laid, with her beside it, the baby in her
## arms. It is copied to `tests/probes/` for a run and is no suite; the README beside it has the command. `SHOTS` is the folder the captures
## go to, `<thing>-<place>.png`, and with `TODAY` set also `<thing>-<place>-today.png`, the same spot as the game has it. `THING` names one
## thing, `ONLY` one place, `AT` how many spots that would do are passed over first. `HER` is the folder of her pictures
## (`carrying.py` of the hallways and the stairwell); without it she is as the game draws her.

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
const SEED := 4242
const ROWS := {"lane_crater_dry": "impact_crater", "lane_crater_wet": "impact_crater", "craters": "impact_crater",
	"barricade": "barricade", "collapsed": "collapsed_frontage"}
const SEALS := ["impact_crater", "barricade", "collapsed_frontage", "burnt_out_car"]
## Where she stands: along the street from the thing's middle, and across it from the street's, in px.
const STAND := {
	"lane_crater_dry": {"across-upper": Vector2(-74, -76), "up": Vector2(60, 96)},
	"lane_crater_wet": {"across-upper": Vector2(-74, -76), "up": Vector2(60, 96)},
	"craters": {"across-upper": Vector2(-128, -76), "across-lower": Vector2(-128, 74), "up": Vector2(108, 100), "up-from-above": Vector2(-108, -100)},
	"barricade": {"across-upper": Vector2(-80, -76), "across-lower": Vector2(-80, 74), "up": Vector2(84, 100), "up-from-above": Vector2(-96, -100)},
	"collapsed": {"across-upper": Vector2(-146, -92), "across-lower": Vector2(-140, 74), "up": Vector2(106, 90), "up-from-above": Vector2(-112, 90)},
}

var _city: City
var _her: Stroller
var _table: Dictionary
var _pictures := OS.get_environment("PICTURES")
var _shots := OS.get_environment("SHOTS")
var _used: Dictionary = {}
var _fallen_at := Vector2.INF

func run(t: TestRunner) -> void:
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(SEED))
	var booted: Boot.Booted = await seat.boot(t, "user://curly_walrus_escape_outside.json",
			["--seed", str(SEED), "--start-escape", "city", "--player-view", "--no-focus-pause", "--invincible"])
	_city = Boot.city(booted.main)
	_her = Boot.player(booted.main)
	_table = JSON.parse_string(FileAccess.get_file_as_string(_pictures + "/things.json"))
	for layer: CanvasLayer in booted.main.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	_her.set_physics_process(false)
	for id: String in STAND:
		for place: String in STAND[id]:
			if OS.get_environment("ONLY") in ["", place] and OS.get_environment("THING") in ["", id]:
				await _take(t, id, place)
	booted.free_all()
	seat.end()
	t.check(true, "ran")

func _take(t: TestRunner, id: String, place: String) -> void:
	var vertical := place.begins_with("up")
	var house: Building = null
	var spot := Vector2.INF
	if id == "collapsed":  # a red house two floors high that has the room, on any street of the escape's city
		house = _house_to_fall(vertical)
		if house != null:
			spot = _fallen_at
	else:
		spot = _spot_of([ROWS[id]], vertical, id)
	if id != "collapsed" and spot == Vector2.INF:  # any street the escape shuts, then
		spot = _spot_of(SEALS, vertical, id)
	if spot == Vector2.INF:
		print("SHOT %s %s: no spot" % [id, place])
		return
	var streets := _city.map().lattice().streets(vertical)
	var over := _middle_of_the_street(streets, spot.x if vertical else spot.y)
	var along := spot.y if vertical else spot.x
	var stand: Vector2 = STAND[id][place]
	var side := signf(stand.x)
	_her.reset_at(_at(vertical, along + stand.x, over + stand.y), _at(vertical, -side, 0.0))
	RunCity.events(_city).stream_around(_her.global_position)
	await _pass(t, 60)
	print("SHOT %s %s: %s, street's middle %s" % [id, place, spot, over])
	if id.begins_with("lane"):  # in the lane on her side of the road
		spot = _at(vertical, along, over + signf(stand.y) * (32.0 if vertical else 24.0))
	var hers := _her_picture(_at(vertical, along + stand.x, over + stand.y), "back" if vertical and side > 0 else "front" if vertical else "side", side > 0)
	if OS.get_environment("TODAY") != "":
		await _save(t, "%s-%s-today" % [id, place])
	var events := RunCity.events(_city)
	for plan: EventPlan in events.plans():
		if plan.is_placed() and plan.placed_at().distance_to(_at(vertical, along, over)) < 900.0:
			plan.spend()
	for other: EventInstance in events.instances().duplicate():
		if other.global_position.distance_to(_at(vertical, along, over)) < 700.0:
			events.retire(other)
	await _pass(t, 30)
	for other: EventInstance in events.instances():
		other.visible = false
	for part: Node in t.get_tree().root.find_children("*", "Node2D", true, false):
		if part is SpreadLook.Slice:  # a row drawn piece by piece has its pieces beside it
			(part as Node2D).visible = false
	for unit: Node in _city.find_children("*", "", true, false):
		if unit is Building.RoofObject or unit is Building.StationStack:  # what stands on the roofs has no model here
			(unit as CanvasItem).visible = false
	for one: Building in _city._buildings:
		one._roof_shade = ShadeArea.new()
		one.queue_redraw()
	for prop in _city.props():
		prop.visible = false
	var named := id if id.begins_with("lane") else "%s_%s" % [id, "up" if vertical else "across"]
	var laid := _lay(named, spot if id.begins_with("lane") else _at(vertical, along, over))
	if house != null and (_table[named] as Dictionary).has("roof"):
		var over_roof := Sprite2D.new()
		over_roof.centered = false
		_show(over_roof, "%s/%s_roof.png" % [_pictures, named])
		var from_middle: Array = _table[named]["roof"]
		house.add_child(over_roof)
		over_roof.global_position = spot - Vector2(from_middle[0], from_middle[1])
		laid.append(over_roof)
	await _pass(t, 5)
	await _save(t, "%s-%s" % [id, place])
	for one: Node in laid + hers:
		one.queue_free()
	_her.visible = true
	await _pass(t, 3)

## Where the game stands a thing of `row` on a street that runs that way with houses on both sides, away from a spot already shown.
func _spot_of(rows: Array, vertical: bool, id: String) -> Vector2:
	var skipped := int(OS.get_environment("AT"))
	var map := _city.map()
	for plan: EventPlan in RunCity.events(_city).plans():
		if plan.row_id() not in rows or not plan.is_placed():
			continue
		var at := plan.placed_at()
		var streets := map.lattice().streets(vertical)
		var over := _middle_of_the_street(streets, at.x if vertical else at.y)
		var along := at.y if vertical else at.x
		if absf(over - (at.x if vertical else at.y)) > 40.0:
			continue
		if minf(along, over) < 600.0 or maxf(along, over) > 6000.0:  # beyond the rim the map answers houses
			continue
		var tile := map.world_to_tile(_at(vertical, along, over))
		if map.street_kind_at(vertical, tile) != GameEnums.StreetKind.ORDINARY or _used.has("%s%s" % [id, Vector2i(at / 64.0)]):
			continue
		var out := 170.0 if vertical else 146.0
		var houses := true
		for step: float in [-110.0, 0.0, 110.0]:
			for way: float in [-out, out]:
				houses = houses and map.tile_at(map.world_to_tile(_at(vertical, along + step, over + way))) == GameEnums.TileType.BUILDING
		if not houses:
			if OS.get_environment("WHY") != "":
				print("SHOT no ", plan.row_id(), at, _tiles_beside(vertical, along, over))
			continue
		if skipped > 0:
			skipped -= 1
			continue
		_used["%s%s" % [id, Vector2i(at / 64.0)]] = true
		return at
	return Vector2.INF

func _tiles_beside(vertical: bool, along: float, over: float) -> Array:
	var found: Array = []
	for way: float in [-170.0, 170.0]:
		found.append(_city.map().tile_at(_city.map().world_to_tile(_at(vertical, along, over + way))))
	return found

## A house to fall, the middle of the street before it in `_fallen_at`: above a street running across, or to the right of one running up.
func _house_to_fall(vertical: bool) -> Building:
	var skipped := int(OS.get_environment("AT"))
	var map := _city.map()
	var streets := map.lattice().streets(vertical)
	for house: Building in _city._buildings:
		if house.is_power_station() or house.is_a_front_yard() or posmod(house.look_variant(), 6) not in [1, 4] or house.wall_tiles() != 4:
			continue
		var lot := Rect2(house.global_position - Vector2(house._footprint.x * 0.5, house._footprint.y), house._footprint)
		var at := Vector2(lot.position.x - 144.0, lot.position.y + (lot.size.y - 128.0) * 0.5) if vertical \
				else Vector2(lot.position.x + 64.0 * 2.5, lot.end.y + 120.0)
		var across := at.x if vertical else at.y
		if absf(_middle_of_the_street(streets, across) - across) > 2.0 or (lot.size.y < 380.0 if vertical else lot.size.x < 316.0):
			continue
		var opposite := at + (Vector2(-170.0, 0.0) if vertical else Vector2(0.0, 146.0))
		if map.street_kind_at(vertical, map.world_to_tile(at)) != GameEnums.StreetKind.ORDINARY \
				or map.tile_at(map.world_to_tile(opposite)) != GameEnums.TileType.BUILDING:
			continue
		if skipped > 0:
			skipped -= 1
			continue
		_fallen_at = at
		return house
	return null

func _middle_of_the_street(streets: StreetSection, across: float) -> float:
	var best := INF
	for corridor in 40:
		var middle: float = streets.start_px(corridor) + streets.width_px() * 0.5
		if absf(middle - across) < absf(best - across):
			best = middle
	return best

## Her as her model has her, the baby in her arms, in the place of the game's drawing.
func _her_picture(feet: Vector2, view: String, mirrored: bool) -> Array[Sprite2D]:
	var folder := OS.get_environment("HER")
	if folder == "":
		return []
	_her.visible = false
	var sprite := Sprite2D.new()
	sprite.centered = false
	_show(sprite, "%s/her_%s.png" % [folder, view])
	var size := sprite.texture.get_size()
	sprite.offset = Vector2(-size.x * 0.5, -size.y + 2.0)
	sprite.flip_h = mirrored
	sprite.position = feet
	_her.get_parent().add_child(sprite)
	return [sprite]

## Lays the shadow and the picture, sorted where `sort` says, in px below the middle of the street.
func _lay(named: String, ground: Vector2) -> Array[Sprite2D]:
	var laid: Array[Sprite2D] = []
	var numbers: Dictionary = _table[named]
	for part: String in ["shadow", "foot"]:
		var sprite := Sprite2D.new()
		sprite.centered = false
		_show(sprite, "%s/%s%s.png" % [_pictures, named, "_shadow" if part == "shadow" else ""])
		var foot: Array = numbers[part]
		var sort: float = numbers["sort"] if part == "foot" else 0.0
		sprite.offset = -Vector2(foot[0], foot[1]) - Vector2(0.0, sort)
		sprite.position = ground + Vector2(0.0, sort)
		_her.get_parent().add_child(sprite)
		if part == "shadow" or named.contains("crater"):  # a hole in the ground lies under whoever walks beside it
			DrawLayer.draw_on(sprite, DrawLayer.Layer.SHADOWS)
		if part == "shadow":
			sprite.modulate = Palette.SHADOW
		laid.append(sprite)
	return laid

func _show(sprite: Sprite2D, path: String) -> void:
	sprite.texture = ImageTexture.create_from_image(Image.load_from_file(path))

func _save(t: TestRunner, named: String) -> void:
	for bubble: Node in t.get_tree().root.find_children("*", "ThoughtBubble", true, false):
		(bubble as CanvasItem).self_modulate.a = 0.0  # her thoughts would lie over what the pictures show
		(bubble as CanvasItem).visible = false
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	t.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_shots, named])

func _at(vertical: bool, along: float, across: float) -> Vector2:
	return Vector2(across, along) if vertical else Vector2(along, across)

func _pass(t: TestRunner, ticks: int) -> void:
	for tick in ticks:
		await t.get_tree().physics_frame
