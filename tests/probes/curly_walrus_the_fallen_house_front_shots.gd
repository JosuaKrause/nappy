extends RefCounted
## Evidence probe for the fallen house front and the fallen wall, modelled for every side a house can lose: the real game booted on
## a day, the crowd, the day's other events and the drawn street trees taken off, and on ordinary streets the heap laid on the
## ground, what is left of its house laid over that house, and her with the stroller beside it.
##
## Not a suite: it draws rather than asserts. `PICTURES` is the folder `make.py` of
## `docs/evidence/curly-walrus-the-fallen-house-front-2026-12-25/` wrote and `SHOTS` the one the captures go to, two for each picture,
## `<name>-<upper|lower>.png`, the lower `STEP` px of the world further down. `TAKE` lists what to take, each
## `<front|wall>:<north|south|west|east>[:torn|:before]:<number>`, the number saying which of the places that would do. With no `TAKE` it
## prints, for each side, the places that would do, the floors of their house and the number of its bricks' color.
##
##     TAKE="front:south:0" SHOTS=<folder> PICTURES=<folder> godot --path . --resolution 1280x720 --fixed-fps 60 \
##             res://tests/tests.tscn -- probes/curly_walrus_the_fallen_house_front_shots.gd

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
const SEED := 4242
const DAY := 1
const STEP := 180.0
const SIDES: Array[String] = ["north", "south", "west", "east"]
const FRONTS := "res://art/illustrated/house-fronts/"
const HALF := 58.0
const TAIL := 96.0

## A place a fall would do: the house it comes off, the middle of the heap on the ground, and the middle line of its street.
class Place:
	var house: Building
	var middle: Vector2

	func _init(off: Building, at: Vector2) -> void:
		house = off
		middle = at

var _city: City
var _her: Stroller
var _table: Dictionary
var _pictures: String
var _shots: String
## The places on each side, all found before the first is taken.
var _found: Dictionary[String, Array] = {}

func run(t: TestRunner) -> void:
	_pictures = OS.get_environment("PICTURES")
	_shots = OS.get_environment("SHOTS")
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(SEED))
	var booted: Boot.Booted = await seat.boot(t, "user://curly_walrus_the_fallen_house_front.json",
			["--seed", str(SEED), "--day", str(DAY), "--player-view", "--no-focus-pause", "--invincible"])
	await Boot.press_title(t, booted.main)
	await Boot.wait_out_her_door(t, booted.main)
	_city = Boot.city(booted.main)
	_her = Boot.player(booted.main)
	for layer: CanvasLayer in booted.main.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	_her.set_physics_process(false)
	for side in SIDES:
		_found[side] = _places(side)
	if OS.get_environment("TAKE") == "":
		for side in SIDES:
			var places: Array[Place] = _found[side]
			for n in places.size():
				var house := places[n].house
				print("PLACE %s %d: %s, %d floors, brick %d, lot %s, %s" % [side, n, places[n].middle, _floors(house), _brick(house),
						house.lot_rect(), GameEnums.BlockPurpose.keys()[house.district()]])
	else:
		_table = JSON.parse_string(FileAccess.get_file_as_string(_pictures + "/things.json"))
		for take in OS.get_environment("TAKE").split(" ", false):
			await _take(t, booted.main, take)
	booted.free_all()
	seat.end()
	t.check(true, "ran")

func _floors(house: Building) -> int:
	return roundi(house.wall_tiles() * 32.0 / CityKit.FLOOR)

func _brick(house: Building) -> int:
	return posmod(house._variant if house._tint_variant < 0 else house._tint_variant, 6)

## Where a point `high` px up a house is drawn: `drawn.py`'s rule.
func _row(ground: float, high: float) -> float:
	return ground - high

func _take(t: TestRunner, main: Node, take: String) -> void:
	var words := take.split(":")
	var kind := words[0]
	var side := words[1]
	var torn := words[2] == "torn"
	var place: Place = _found[side][int(words[-1])]
	var house := place.house
	var vertical := side in ["west", "east"]
	var stand := Vector2({"north": -122.0, "south": -122.0, "west": 100.0, "east": -100.0}[side] as float, {"north": 76.0, "south": -60.0}.get(side, 92.0) as float)
	_her.reset_at(place.middle + stand, Vector2.UP if vertical else Vector2.RIGHT)
	await _pass(t, 60)
	RunCity.crowd(_city).clear()
	var events := RunCity.events(_city)
	for other: EventInstance in events.instances().duplicate():
		events.retire(other)
	for tree in _city.props():
		tree.visible = false
	var laid: Array[Node] = []
	# As the first model of a west or an east wall had it: the heap on the gap's own row of the screen.
	var lies := place.middle - Vector2(0.0, house.wall_tiles() * 32.0 if words[2] == "before" else 0.0)
	_lay_the_heap("heap_%s_%s_%d" % [kind, side, _brick(house)], lies, 24.0 if vertical else 118.0, laid)
	if side == "south":
		var foot := Vector2(place.middle.x, house.global_position.y)
		_lay_the_windows(house, place.middle.x, laid)
		_lay_on(house, "open_%s_%d_%d" % [kind, _floors(house), _brick(house)], foot, laid)
	elif side == "north":
		_lay_on(house, "gap_%s_north_%d" % [kind, _brick(house)], place.middle + Vector2(0.0, 104.0), laid)
	else:
		var edge := house.global_position.x + house._footprint.x * (0.5 if side == "east" else -0.5)
		var row := _row(place.middle.y, house.wall_tiles() * 32.0)
		_lay_on(house, "gap_%s_%s_%d%s" % [kind, side, _brick(house), "_torn" if torn else ""], Vector2(edge, row), laid)
	var camera := main.get_viewport().get_camera_2d()
	var middle := {"south": -150.0, "north": 30.0}.get(side, -90.0) as float
	for n in 2:
		camera.offset = place.middle + Vector2(0.0, middle + (n - 0.5) * STEP) - _her.global_position
		camera.reset_smoothing()
		await _pass(t, 45)
		for piece in house.get_children():  # nothing moves behind the windows of a house with its front gone
			if side == "south" and piece is RoomRunner.MovingWindow:
				(piece as RoomRunner.MovingWindow).visible = false
		await _save(t, "%s-%s" % [take.replace(":", "-"), "lower" if n else "upper"])
	camera.offset = Vector2.ZERO
	print("SHOT %s: %s, %d floors, brick %d" % [take, place.middle, _floors(house), _brick(house)])
	for one in laid:
		one.queue_free()
	await _pass(t, 5)

# ---------------------------------------------------------------- where a fall would do ---

func _places(side: String) -> Array[Place]:
	var found: Array[Place] = []
	var vertical := side in ["west", "east"]
	var lattice := _city.map().lattice()
	var streets := lattice.streets(vertical)
	var crossing := lattice.cross_streets(vertical)
	var count := StreetNetwork.junction_count()
	for x in range(1, count.x - 1):
		for y in range(1, count.y - 1):
			if not _is_plain(Vector2i(x, y), vertical):
				continue
			var from := crossing.start_px(y if vertical else x) + crossing.width_px()
			var to := crossing.start_px((y if vertical else x) + 1)
			var over := streets.start_px(x if vertical else y) + streets.width_px() * 0.5
			for house: Building in _city._buildings:
				if house.is_power_station() or house.is_a_front_yard() or house.is_her_building() or house._stone != null:
					continue
				var lot := Rect2(house.global_position - Vector2(house._footprint.x * 0.5, house._footprint.y), house._footprint)
				var spots: Array[float] = []
				if vertical:
					if absf((lot.position.x if side == "west" else lot.end.x) - (over + (144.0 if side == "west" else -144.0))) > 2.0:
						continue
					var high := house.wall_tiles() * 32.0
					var ground := minf(lot.end.y - HALF, to - 80.0)
					while ground > from + 90.0:
						if _row(ground, high) - HALF >= lot.position.y - 16.0 and ground + HALF <= lot.end.y and _is_free(house, side, ground, high):
							spots.append(ground)
							break
						ground -= 8.0
				elif side == "south":
					if absf(lot.end.y - (over - 120.0)) > 2.0 or _floors(house) < 2:
						continue
					for bay in range(2, house.bays() - 1):
						var at := lot.position.x + bay * CityKit.BAY
						if at > from + 80.0 and at < to - 80.0 and _is_bare(house, bay):
							spots.append(at)
							break
				else:
					if absf(lot.position.y - (over + 120.0)) > 2.0:
						continue
					var at := clampf(lot.get_center().x, from + 80.0, to - 80.0)
					if at > lot.position.x + 74.0 and at < lot.end.x - 74.0 and _is_free(house, side, at, 0.0) and _door_across(at, over) > 60.0:
						spots.append(at)
				for spot in spots:
					found.append(Place.new(house, Vector2(over, spot) if vertical else Vector2(spot, over)))
	return found

## Whether no unit on the roof stands in the gap or right before it.
func _is_free(house: Building, side: String, along: float, high: float) -> bool:
	for unit in house._roof_layout():
		var foot := house.global_position + house._foot_of(unit)
		if side == "north":
			if absf(foot.x - along) < 88.0 and foot.y < house.global_position.y - house._footprint.y + 96.0:
				return false
			continue
		var inward := absf(foot.x - (house.global_position.x + house._footprint.x * (0.5 if side == "east" else -0.5)))
		if inward < 80.0 and foot.y > _row(along, high) - HALF and foot.y < _row(along, high) + HALF + 70.0:
			return false
	return true

## Whether the two bays beside the pier right of bay `bay` - 1 hold windows alone, with no door in them or beside them, and no shop or
## fire escape on them.
func _is_bare(house: Building, bay: int) -> bool:
	for level in _floors(house):
		for one: int in [bay - 1, bay]:
			if not house._draws_window_at(level, one):
				return false
	for first: int in house._fire_escape_parts():
		if first + 1 >= bay - 1 and first <= bay:
			return false
	return house._drawn_door_bay() < bay - 2 or house._drawn_door_bay() > bay + 1

func _door_across(at: float, over: float) -> float:
	var nearest := 9999.0
	for house: Building in _city._buildings:
		if absf(house.global_position.y - (over - 120.0)) < 2.0:
			nearest = minf(nearest, absf(house.to_global(house.way_in_local_point(0.0)).x - at))
	return nearest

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

# ---------------------------------------------------------------- what is laid ---

func _lay_the_heap(named: String, ground: Vector2, sort: float, laid: Array[Node]) -> void:
	var numbers: Dictionary = _table[named]
	for part: String in ["shadow", "foot"]:
		var sprite := _sprite("%s/%s%s.png" % [_pictures, named, "_shadow" if part == "shadow" else ""])
		var foot: Array = numbers[part]
		var down := sort if part == "foot" else 0.0
		sprite.offset = -Vector2(foot[0], foot[1]) - Vector2(0.0, down)
		sprite.position = ground + Vector2(0.0, down)
		_her.get_parent().add_child(sprite)
		if part == "shadow":
			DrawLayer.draw_on(sprite, DrawLayer.Layer.SHADOWS)
			sprite.modulate = Palette.SHADOW
		laid.append(sprite)

func _lay_on(house: Building, named: String, at: Vector2, laid: Array[Node]) -> void:
	var foot: Array = (_table[named] as Dictionary)["foot"]
	var sprite := _sprite("%s/%s.png" % [_pictures, named])
	sprite.offset = -Vector2(foot[0], foot[1])
	house.add_child(sprite)
	if not named.begins_with("open"):
		house.move_child(sprite, 0)
	sprite.global_position = at
	laid.append(sprite)

## The windows of the bays beside the open front: nothing left in the upper ones, boards before the lowest.
func _lay_the_windows(house: Building, middle: float, laid: Array[Node]) -> void:
	var west := house.global_position.x - house._footprint.x * 0.5
	var first := roundi((middle - west) / CityKit.BAY)
	for bay: int in [first - 2, first + 1]:
		for level in _floors(house):
			if bay < 0 or bay >= house.bays() or not house._draws_window_at(level, bay):
				continue
			var corner := Vector2(west + bay * CityKit.BAY, house.global_position.y - (level + 1) * CityKit.FLOOR)
			var wall := _sprite(FRONTS + "bricks.png")
			wall.region_enabled = true
			wall.region_rect = Rect2(posmod(bay, 4) * 64.0 + 11.0, 128.0 - posmod(level, 3) * 64.0 + 6.0, 42.0, 54.0)
			wall.modulate = Palette.building_wall(_brick(house))
			var pictures: Array[Sprite2D] = [wall]
			if level == 0:
				pictures.append(_sprite(FRONTS + "window_boarded.png"))
			else:
				pictures.append(_sprite(FRONTS + "window_broken.png"))
				pictures.append(_sprite("%s/window_%s.png" % [_pictures, "abc"[posmod(bay + level, 3)]]))
			for one in pictures:
				house.add_child(one)
				one.global_position = corner + (Vector2(11.0, 6.0) if one == wall else Vector2.ZERO)
				laid.append(one)

func _sprite(path: String) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.centered = false
	sprite.texture = ImageTexture.create_from_image(Image.load_from_file(path))
	return sprite

func _save(t: TestRunner, named: String) -> void:
	for bubble: Node in t.get_tree().root.find_children("*", "ThoughtBubble", true, false):
		(bubble as CanvasItem).self_modulate.a = 0.0
		(bubble as CanvasItem).visible = false
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	t.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_shots, named])

func _pass(t: TestRunner, ticks: int) -> void:
	for tick in ticks:
		await t.get_tree().physics_frame
