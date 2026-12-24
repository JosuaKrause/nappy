extends RefCounted
## Evidence probe for what shuts a whole street, modelled: the real game booted on a day, the crowd, the day's other events and
## the drawn street trees taken off, and on an ordinary street each thing wall to wall with her and the stroller before it, once as
## the game draws it today and once with a picture from `PICTURES` in its place.
##
## Not a suite: it draws rather than asserts. `SHOTS` is the folder the pictures go to and `PICTURES` the one the scripts of
## `docs/evidence/curly-walrus-what-shuts-a-whole-street-2026-12-23/` wrote. A picture is
## `<thing>-<across-upper|across-lower|across-right|up|up-from-above>-<today|new>.png`. A fallen front and a fallen wall are taken new alone, where a house
## can carry the break in its roof. `ONLY` names one place, `THING` one thing, `AT` how many streets that would
## do are passed over first, and `CLIP` how many pictures of 50 ms to take of a thing that moves, `<thing>-<place>-<number>.png`.
##
##     SHOTS=<folder> PICTURES=<folder> godot --path . --resolution 1280x720 --fixed-fps 60 \
##             res://tests/tests.tscn -- probes/curly_walrus_what_shuts_a_whole_street_shots.gd

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
const SEED := 4242
const DAY := 1
const PLACES: Array[String] = ["across-upper", "across-lower", "across-right", "up", "up-from-above"]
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
	"fallen_tree": Thing.new({"across-upper": 146.0, "across-lower": 100.0, "up": 78.0, "up-from-above": 100.0},
			{"across-upper": -76.0, "across-lower": 76.0, "up": 100.0, "up-from-above": -100.0}, "fallen_tree"),
	"burst_main": Thing.new({"across-upper": 120.0, "across-lower": 120.0, "up": 96.0, "up-from-above": 96.0},
			{"across-upper": -76.0, "across-lower": 76.0, "up": 100.0, "up-from-above": -100.0}, "burst_water_main"),
	"fallen_front": Thing.new({"across-upper": 128.0, "across-lower": 118.0, "up": 90.0, "up-from-above": 90.0},
			{"across-upper": -76.0, "across-lower": 76.0, "up": 100.0, "up-from-above": -100.0}, "collapsed_frontage"),
	"roadworks": Thing.new({}, {"across-right": -76.0, "across-upper": -76.0, "across-lower": 76.0, "up": 100.0, "up-from-above": -100.0}, "", RoadClosure.Kind.ROADWORKS),
	"fallen_wall": Thing.new({}, {"across-upper": -76.0, "across-lower": 76.0, "up": 100.0, "up-from-above": -100.0}, "", RoadClosure.Kind.RUBBLE),
}

var _city: City
var _crowd: Crowd
var _her: Stroller
var _table: Dictionary
var _pictures: String
var _shots: String
## How many places that would do for a broken house are passed over (`AT`).
var _skip := 0

func run(t: TestRunner) -> void:
	_pictures = OS.get_environment("PICTURES")
	_shots = OS.get_environment("SHOTS")
	_skip = int(OS.get_environment("AT"))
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
	if OS.get_environment("THING") in ["", "old_tree"]:
		await _take_the_old_tree(t, events)
	booted.free_all()
	seat.end()
	t.check(true, "ran")

func _take(t: TestRunner, events: EventManager, id: String, place: String) -> void:
	var thing: Thing = _things[id]
	var kind := "up" if place.begins_with("up") else "across"
	if not _table.has("%s_%s" % [id, kind]) or place == "across-right" and id != "roadworks":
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
	var broken := (_table["%s_%s" % [id, kind]] as Dictionary).has("roof")
	var house: Building = null
	if broken:
		# Where the house on its side can carry the break in its roof (`_house_for()`).
		for x in range(1, StreetNetwork.junction_count().x - 1):
			for y in range(1, StreetNetwork.junction_count().y - 1):
				if house != null or not _is_plain(Vector2i(x, y), vertical):
					continue
				var from := crossing.start_px(y if vertical else x) + crossing.width_px()
				var to := crossing.start_px((y if vertical else x) + 1)
				var first := 70 if thing.closure < 0 else 94 if vertical else 114
				var line := streets.start_px(x if vertical else y) + streets.width_px() * 0.5
				for step: float in range(int(from) + first, mini(int(to) - 70, int(from) + first + 64), 8):
					var found := _house_for(vertical, step, line)
					if house == null and found != null and _skip == 0:
						house = found
						junction = Vector2i(x, y)
						middle = step
						over = line
					elif found != null and _skip > 0:
						_skip -= 1
						break
		_skip = int(OS.get_environment("AT"))
	var shut := RoadClosure.new(thing.closure, StreetNetwork.Segment.new(lattice, junction, not vertical)) if thing.closure >= 0 else null
	# Behind its barrier a wall lies too far from the lower end of a street running up to be seen from there, since the house's front
	# takes that end; so she comes to it from above twice, once on either sidewalk.
	var from_below := place == "up" and id != "fallen_wall"
	var side := 1.0 if from_below or place == "across-right" else -1.0
	var before: float = thing.stand.get(place, 0.0)
	if shut != null:
		# Before the barrier at the mouth she comes to.
		var mouths := shut.mouth_centres(_city.map())
		var mouth: Vector2 = mouths[1 if side > 0.0 else 0]
		var far := absf((mouth.y if vertical else mouth.x) - middle)
		before = far + (48.0 if from_below else 64.0)
	_her.reset_at(_at(vertical, middle + side * before, over + float(thing.side[place])), _at(vertical, -side, 0.0))
	await _pass(t, 90)
	_crowd.clear()
	for other: EventInstance in events.instances().duplicate():
		events.retire(other)
	for tree in _city.props():
		tree.visible = false
	print("SHOT %s %s: middle %s of the street, %s along it" % [id, place, over, middle])
	if shut == null and broken:
		pass
	elif shut == null:
		var today := events.spawn_extra(Shipped.rows().by_id(thing.row), _at(vertical, middle, over))
		await _pass(t, 30)
		await _save(t, "%s-%s-today" % [id, place])
		events.retire(today)
	else:
		var there := _city.get_children() + _her.get_parent().get_children()
		if not broken:
			_city._spawn_closure(shut)
		# What is drawn is settled as her view moves, and she stands still.
		_city.scenery.update(_city.scenery.view().grow(8.0), true)
		await _pass(t, 30)
		if not broken:
			await _save(t, "%s-%s-today" % [id, place])
		for node: Node in _city.get_children() + _her.get_parent().get_children():
			if not there.has(node) and node is CanvasItem:
				(node as CanvasItem).visible = false
	var laid: Array[Sprite2D] = []
	var where := _at(vertical, middle, over)
	if id == "roadworks" and vertical:  # nearer to her barrier than the middle of the street, where she would not see them
		where.y = shut.mouth_centres(_city.map())[1 if from_below else 0].y + (-70.0 if from_below else 95.0)
	elif id == "roadworks":  # the trench clear of the door, which is in the middle of the block
		where.x -= 54.0
	laid.append_array(_lay("%s_%s" % [id, kind], where))
	if broken:
		laid.append(_lay_on_the_roof(house, "%s_%s" % [id, kind], where))
	if shut != null:
		for n in 2:
			var end := shut.mouth_centres(_city.map())[n]
			laid.append_array(_lay("barrier_%s_%s" % [kind, "near" if n else "far"], end))
	await _pass(t, 5)
	await _save(t, "%s-%s-%s" % [id, place, "new"])
	for n in int(OS.get_environment("CLIP")):
		_move("%s_%s" % [id, kind], laid, n)
		await _pass(t, TICKS_A_PICTURE)
		await _save(t, "%s-%s-%04d" % [id, place, n])
	for one in laid:
		one.queue_free()
	await _pass(t, 5)

## The old linden before a front on the upper sidewalk of a street running across: a stretch of two blocks with it standing among
## the street's small trees, the same on the day it has fallen, and people and her behind it and before it. The small trees stand
## where the game's drawn ones do. A stretch is taken in pieces, `old_tree-<state>-<number>.png`, and `old_tree.json` says where in
## the world each has its upper left corner. `SLIDE` moves the old one along its street.
func _take_the_old_tree(t: TestRunner, events: EventManager) -> void:
	var trees: Array[Vector2] = []
	for tree: Node2D in _city._street_trees:
		trees.append(tree.global_position)
	var lattice := _city.map().lattice()
	var rows := lattice.streets(false)
	var columns := lattice.cross_streets(false)
	var best := Vector2i(-1, -1)
	var most := -1
	var count := StreetNetwork.junction_count()
	for x in range(1, count.x - 2):
		for y in range(1, count.y - 1):
			if not _is_plain(Vector2i(x, y), false) or not _is_plain(Vector2i(x + 1, y), false):
				continue
			var ground := Rect2(columns.start_px(x), rows.start_px(y), columns.start_px(x + 2) - columns.start_px(x), rows.width_px())
			var on_it := trees.filter(func(spot: Vector2) -> bool: return ground.has_point(spot)).size()
			if on_it > most:
				most = on_it
				best = Vector2i(x, y)
	var west := columns.start_px(best.x)
	var east := columns.start_px(best.x + 2) + columns.width_px()
	var over := rows.start_px(best.y) + rows.width_px() * 0.5
	var middle := Vector2(columns.start_px(best.x + 1) + columns.width_px() + float(OS.get_environment("SLIDE")), over)
	var foot := middle + Vector2(-45.0, -67.0)
	print("OLD street %s, %d trees, from %s to %s, its middle %s, the foot %s" % [best, most, west, east, over, foot])
	var table := {}
	# The game's own trees stand 128 px apart in a run; this street has only a few, so more of them are set out by that rule.
	for more: Vector2 in [Vector2(320.0, -59.0), Vector2(576.0, -59.0), Vector2(256.0, 61.0), Vector2(384.0, 61.0), Vector2(512.0, 61.0),
			Vector2(1072.0, 61.0)]:
		trees.append(Vector2(west, over) + more)
	var pieces: Array[Vector2] = []
	for x: float in [west + 320.0, west + 860.0, east - 320.0]:
		for y: float in [over - 190.0, over]:
			pieces.append(Vector2(x, y))
	var views := {"standing": pieces, "fallen": pieces, "behind": [], "before": []}
	for state: String in ["behind", "before"]:
		for n in 6:
			(views[state] as Array).append(Vector2(foot.x + (8.0 if state == "behind" else 24.0) , over - (104.0 if state == "behind" else 52.0)))
	for state: String in views:
		var laid: Array[Sprite2D] = []
		for n in (views[state] as Array).size():
			var alone := state in ["standing", "fallen"]
			_her.reset_at(views[state][n], Vector2.RIGHT)
			_her.visible = not alone
			await _pass(t, 30 if alone else 420 if n == 0 else 70)
			for other: EventInstance in events.instances().duplicate():
				events.retire(other)
			for tree in _city.props():
				tree.visible = false
			for agent: Node in t.get_tree().root.find_children("*", "CrowdAgent", true, false):
				(agent as CanvasItem).visible = not alone and agent.get("_kind") == CrowdAgent.Kind.WALKER
			if laid.is_empty():
				for spot in trees:
					if absf(spot.y - over) > 130.0 or spot.x < west - 300.0 or spot.x > east + 300.0 or absf(spot.x - foot.x) < 100.0 and spot.y < over:
						continue
					if state == "fallen" and spot.y > over and spot.x > foot.x and spot.x < foot.x + 170.0:
						continue
					var bed := Sprite2D.new()
					_show(bed, "art/illustrated/park-things/pit.png")
					bed.position = spot
					_her.get_parent().add_child(bed)
					DrawLayer.draw_on(bed, DrawLayer.Layer.SHADOWS)
					laid.append(bed)
					laid.append_array(_lay("small_tree", spot))
				if state == "fallen":
					laid.append_array(_lay("fallen_tree_across", middle))
				else:
					laid.append_array(_lay("old_tree_across", foot))
			await _pass(t, 5)
			var named := "old_tree-%s-%d" % [state, n]
			var corner := _her.get_viewport().get_canvas_transform().affine_inverse() * Vector2.ZERO
			table[named] = [corner.x, corner.y, foot.x, foot.y, west, east]
			await _save(t, named)
		for one in laid:
			one.queue_free()
		await _pass(t, 5)
	_her.visible = true
	FileAccess.open(_shots + "/old_tree.json", FileAccess.WRITE).store_string(JSON.stringify(table))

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

## Lays the bite out of a roof's edge over `house`, under whatever stands on its roof.
func _lay_on_the_roof(house: Building, named: String, ground: Vector2) -> Sprite2D:
	var foot: Array = _table[named]["roof"]
	var sprite := Sprite2D.new()
	sprite.centered = false
	_show(sprite, "%s/%s_roof.png" % [_pictures, named])
	sprite.offset = -Vector2(foot[0], foot[1])
	house.add_child(sprite)
	house.move_child(sprite, 0)
	sprite.global_position = ground
	return sprite

## The house whose roof can carry a bite beside a fall at `along` on the street whose middle line is `over`, or null: the one below a
## street running across, with no unit standing in the bite or right before it and no door across the street from it, or the one
## right of a street running up, whose roof and not its front lies beside the fall and whose bricks are red, as those of the fall are.
func _house_for(vertical: bool, along: float, over: float) -> Building:
	var edge := Vector2(over + 144.0, along) if vertical else Vector2(along, over + 104.0)
	var found: Building = null
	var opposite := vertical
	for house: Building in _city._buildings:
		if house.is_power_station() or house.is_a_front_yard():
			continue
		var lot := Rect2(house.global_position - Vector2(house._footprint.x * 0.5, house._footprint.y), house._footprint)
		var roof := Rect2(lot.position - Vector2(0.0, 16.0), Vector2(lot.size.x, lot.size.y + 16.0 - house.wall_tiles() * 32.0))
		if vertical:
			if absf(lot.position.x - edge.x) < 2.0 and roof.position.y < along - 78.0 and roof.end.y > along + 74.0:
				found = house
			continue
		if absf(lot.position.y - 16.0 - edge.y) < 2.0 and lot.position.x < along - 74.0 and lot.end.x > along + 74.0:
			found = house
		if absf(house.global_position.y - (over - 120.0)) < 2.0 and lot.has_point(Vector2(along, over - 125.0)):
			opposite = true
			if absf(house.to_global(house.way_in_local_point(0.0)).x - along) < 60.0:
				return null
	if found == null or not opposite or vertical and posmod(found.look_variant(), 6) not in [1, 4]:
		return null
	for unit in found._roof_objects:
		var foot := unit.global_position - edge
		if vertical and foot.x < 80.0 and absf(foot.y - 30.0) < 95.0 or not vertical and absf(foot.x) < 88.0 and foot.y < 112.0:
			return null
	return found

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
