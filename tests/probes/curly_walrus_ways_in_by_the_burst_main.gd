extends RefCounted
## Measurement for where the burst water main stands (`SealPlanner`), over whole planned days of the game's cities: for each
## day how many streets have a seal and how many are shut whole, and for each main what it stands before, across or over.
## It reads nothing only this branch has, so the same file measures a checkout of main.
##
## `CITIES` is how many cities (3) and `DAYS` which days, with commas (1,5).
##
##     tools/test.sh probes/curly_walrus_ways_in_by_the_burst_main.gd

func run(t: TestRunner) -> void:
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
		if body.row_id() != "burst_water_main":
			continue
		mains += 1
		for what in _shut_by(day, street, body):
			found[what] = int(found.get(what, 0)) + 1
			if what == "door" or OS.has_environment("ALL"):
				print("MAIN city %d day %d street %s at %s: %s" % [i, number, street.key(), body.placed_at(), what])
	var whole := streets.values().filter(func(ways: Dictionary) -> bool: return ways.has("road") or ways.size() > 1).size()
	print("DAY city %d day %d: %d streets, %d whole, %d mains, %s, %s" % [i, number, streets.size(), whole, mains, found, rows])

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
