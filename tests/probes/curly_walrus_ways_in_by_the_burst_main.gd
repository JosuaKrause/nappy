extends RefCounted
## Measurement for where the burst water main stands (`SealPlanner`), over whole planned days of the game's cities: for each
## day how many streets have a seal and how many are shut whole, and for each main what it stands before, across or over.
## `SEALS` is every body of a seal, by what it stands in: a tree's pit (but for a fallen tree, which stands on one) or a body of
## the region's wall. `ALLEYS` and `COURTS` are how many of each there are, how many no way from her door leads into, and how
## many of those the mains alone cut off: the day's ground is walked from her door past every seal and closed street, once
## with the mains and once without them. `PAVED` is what stands on each pedestrian street, by the street and where along it, and
## whether it is before a door or an alley's mouth; one with nothing on it is `open`.
## It reads nothing only this branch has, so the same file measures a checkout of main.
##
## `CITIES` is how many cities (3) and `DAYS` which days, with commas (1,5). `ROW` is the row that is meant by a main
## (`burst_water_main`): `works_fence` asks all of it of the fence round street works.
##
##     tools/test.sh probes/curly_walrus_ways_in_by_the_burst_main.gd

var _row := "burst_water_main"

func run(t: TestRunner) -> void:
	if OS.has_environment("ROW"):
		_row = OS.get_environment("ROW")
	var cities := maxi(1, int(OS.get_environment("CITIES"))) if OS.has_environment("CITIES") else 3
	var days := (OS.get_environment("DAYS") if OS.has_environment("DAYS") else "1,5").split(",")
	for i in cities:
		for named in days:
			var day := PlacementProbeDay.prepared(int(named), i, "burst", t)
			_measure(day, i, int(named))
			day.city.free()
	t.check(true, "ran")

func _measure(day: PlacementProbeDay, i: int, number: int) -> void:
	var map := day.map
	var streets: Dictionary[Vector3i, Dictionary] = {}
	var mains := 0
	var found := {}
	var rows: Dictionary[String, int] = {}
	var paved: Dictionary[String, String] = {}
	for segment in map.street_network().segments():
		if map.has_street(segment.key()) and TutorialRoute.is_a_precinct(map, segment):
			paved[str(segment.key())] = "open"
	for body in day.standing():
		if body.is_in_the_wall():
			continue
		var tile := map.world_to_tile(body.placed_at())
		var street := map.street_network().segment_containing(tile)
		if street == null:
			continue
		var into := tile - street.tile_rect().position
		var across := into.y if street.horizontal else into.x
		var ways: Dictionary = streets.get_or_add(street.key(), {})
		ways["road" if street.section().is_road(across) else ("low" if across < street.section().road_start() else "high")] = true
		rows[body.row_id()] = int(rows.get(body.row_id(), 0)) + 1
		if paved.has(str(street.key())):
			paved[str(street.key())] = "%s %s %s" % [body.row_id(), body.placed_at(), _shut_by(day, street, body)]
		if body.row_id() != _row:
			continue
		mains += 1
		for what in _shut_by(day, street, body):
			found[what] = int(found.get(what, 0)) + 1
			if what in ["tree", "body"] or OS.has_environment("ALL"):
				print("MAIN city %d day %d street %s at %s: %s" % [i, number, street.key(), body.placed_at(), what])
	var whole := streets.values().filter(func(ways: Dictionary) -> bool: return ways.has("road") or ways.size() > 1).size()
	print("DAY city %d day %d: %d streets, %d whole, %d mains, %s, %s" % [i, number, streets.size(), whole, mains, found, rows])
	print("PAVED city %d day %d: %s" % [i, number, paved])
	print("SEALS city %d day %d: %s" % [i, number, _stands_in(day)])
	var reached := _reached(day, true)
	var without_mains := _reached(day, false)
	print("ALLEYS city %d day %d: %s" % [i, number, _shut_off(map, map.alley_lots(), reached, without_mains)])
	print("COURTS city %d day %d: %s" % [i, number, _shut_off(map, map.courtyard_lots(), reached, without_mains)])

## How many bodies the day's seals have, and how many of each row stand in a tree's pit or in a body of the region's wall.
func _stands_in(day: PlacementProbeDay) -> Dictionary[String, int]:
	var seals := day.seals()
	var wall := day.standing().filter(func(body: EventPlan) -> bool: return not body in seals)
	var found: Dictionary[String, int] = {"bodies": seals.size()}
	for body in seals:
		var ground := body.body_ground()
		var stands_in: Array[String] = []
		if body.row_id() != "fallen_tree" and day.map.fixtures().has_a_pit_under(ground.box()):
			stands_in.append("tree")
		if wall.any(func(other: EventPlan) -> bool: return other.body_ground().overlaps(ground)):
			stands_in.append("wall")
		for what in stands_in:
			var name := "%s in a %s" % [body.row_id(), what]
			found[name] = int(found.get(name, 0)) + 1
	return found

## The tiles whose middle she can stand on by a walk from her door past the day's seals and closed streets; past the mains too
## where they are left out.
func _reached(day: PlacementProbeDay, with_mains: bool) -> Dictionary[Vector2i, bool]:
	var map := day.map
	var shut := map.closed_tile_set().duplicate()
	for body in day.seals():
		if with_mains or body.row_id() != _row:
			for tile in body.body_ground().tiles_within(map.grid(), Tuning.PLAYER_BODY_RADIUS):
				shut[tile] = true
	var reached: Dictionary[Vector2i, bool] = {}
	var next: Array[Vector2i] = map.doorstep_tiles().duplicate()
	while not next.is_empty():
		var tile: Vector2i = next.pop_back()
		if reached.has(tile) or shut.has(tile) or not map.is_walkable(tile):
			continue
		reached[tile] = true
		for way: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			next.append(tile + way)
	return reached

func _shut_off(map: CityMap, lots: Array[Rect2i], reached: Dictionary[Vector2i, bool],
		without_mains: Dictionary[Vector2i, bool]) -> Dictionary[String, int]:
	var found: Dictionary[String, int] = {"all": lots.size(), "shut": 0, "by the mains": 0}
	for lot in lots:
		var tiles := map.rect_tiles(lot)
		if tiles.any(func(tile: Vector2i) -> bool: return reached.has(tile)):
			continue
		found["shut"] += 1
		found["by the mains"] += int(tiles.any(func(tile: Vector2i) -> bool: return without_mains.has(tile)))
	return found

## What its body leaves no room for her at, one word each.
func _shut_by(day: PlacementProbeDay, street: StreetNetwork.Segment, body: EventPlan) -> Array[String]:
	var map := day.map
	var ground := body.body_ground()
	var box := ground.box()
	var rect := map.tile_rect_to_world(street.tile_rect())
	var words: Array[String] = []
	if street.horizontal:
		for building: Building in day.city.find_children("*", "Building", true, false):
			if building._is_a_yard or absf(building.global_position.y - rect.position.y) > 3.0:
				continue
			if building._drawn_door_bay() >= 0 and ground.is_within(Vector2(building.bay_centre_x(building._drawn_door_bay()),
					rect.position.y + Tuning.PLAYER_BODY_RADIUS + 1.0), Tuning.PLAYER_BODY_RADIUS):
				words.append("door")
	for far: bool in [false, true]:
		var mouth: Array[Vector2i] = []
		var tiles := street.tile_rect()
		var long := tiles.size.x if street.horizontal else tiles.size.y
		for n in long + 1:
			var at := tiles.position + (Vector2i(n, tiles.size.y - 1 if far else 0) if street.horizontal
					else Vector2i(tiles.size.x - 1 if far else 0, n))
			var out := (Vector2i.DOWN if street.horizontal else Vector2i.RIGHT) * (1 if far else -1)
			if n < long and map.tile_at(at + out) == GameEnums.TileType.ALLEY:
				mouth.append(at)
			elif not mouth.is_empty():
				if mouth.all(func(tile: Vector2i) -> bool: return ground.is_within(map.tile_to_world(tile), Tuning.PLAYER_BODY_RADIUS)):
					words.append("alley")
				mouth = [] as Array[Vector2i]
	var over := [rect.position.x - box.position.x, box.end.x - rect.end.x] if street.horizontal \
			else [rect.position.y - box.position.y, box.end.y - rect.end.y]
	if over.max() > 0.0:
		words.append("corner")
	if map.fixtures().has_a_pit_under(box):
		words.append("tree")
	var region := day.standing().filter(func(other: EventPlan) -> bool:
		return other != body and other.body_ground().overlaps(ground))
	if not region.is_empty():
		words.append("body")
	return words
