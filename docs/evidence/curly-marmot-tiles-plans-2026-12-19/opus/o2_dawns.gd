extends RefCounted
## Dawns on the game's lattice as it stands in the tree: what each places, a hash of every placement, and for each
## standing body on a sidewalk the widest strip it leaves across that sidewalk, in px.

const DAYS := [2, 4, 6, 8, 10, 12, 14]

func run(t: TestRunner) -> void:
	var seeds := maxi(1, int(OS.get_environment("O2_SEEDS")))
	var gaps := {}
	var totals := {}
	for i in seeds:
		for day: int in DAYS:
			var started := Time.get_ticks_msec()
			var the_day := PlacementProbeDay.prepared(day, i, "o2", t)
			var map := the_day.map
			var all: Array[EventPlan] = the_day.placements()
			var placed := 0
			var prints: Array[String] = []
			var kinds := {}
			for plan in all:
				if not plan.is_placed():
					continue
				placed += 1
				prints.append(the_day.fingerprint_of(plan))
				var kind := _kind(map, map.world_to_tile(plan.placed_at()))
				kinds[kind] = int(kinds.get(kind, 0)) + 1
			totals[day] = int(totals.get(day, 0)) + placed
			var standing := the_day.standing()
			for plan in standing:
				prints.append(the_day.fingerprint_of(plan))
			print("O2 city %d day %d placed %d standing %d masts %d kinds %s hash %d %d ms" % [i, day, placed,
					standing.size(), the_day._sites.size(), kinds, hash(str(prints)),
					Time.get_ticks_msec() - started])
			for plan: EventPlan in all + standing:
				if plan.is_placed():
					_measure(map, plan, gaps, "standing" if plan in standing else "role %d" % plan.role())
			the_day.city.free()
	var keys := gaps.keys()
	keys.sort()
	for key: String in keys:
		print("O2 gap %s: widest strip %.1f to %.1f px, %d stood" % [key, gaps[key][0], gaps[key][1], gaps[key][2]])
	print("O2 placed by day %s" % [totals])
	t.check(true, "ran")

func _measure(map: CityMap, plan: EventPlan, gaps: Dictionary, what: String) -> void:
	var row := plan.row()
	if not row.has_a_body() or row.ground_shape() == null or row.moves():
		return
	var at := plan.placed_at()
	var tile := map.world_to_tile(at)
	var inward := map.pavement_inward(tile)
	if inward == Vector2i.ZERO:
		return
	var up := inward.x != 0
	var offsets := map.corridor_offsets(tile)
	var offset := offsets.x if up else offsets.y
	var street := map.lattice().streets(up)
	var origin := map.tile_rect_to_world(Rect2i(tile, Vector2i.ONE)).position
	var edge := map.tile_rect_to_world(Rect2i(tile - (Vector2i(street.into_sidewalk(offset), 0) if up else Vector2i(0, street.into_sidewalk(offset))),
			Vector2i.ONE * map.lattice().sidewalk()))
	var low := edge.position.x if up else edge.position.y
	var high := edge.end.x if up else edge.end.y
	var from := INF
	var to := -INF
	for piece in BodyStance.of_plan(map, plan).pieces():
		for probe in range(int(low) - 120, int(high) + 121):
			var along := piece.center().y if up else piece.center().x
			var point := Vector2(float(probe), along) if up else Vector2(along, float(probe))
			if piece.ground_shape().covers(point, piece.center(), piece.axis()):
				from = minf(from, float(probe))
				to = maxf(to, float(probe))
	if from == INF:
		return
	var gap := maxf(from - low, high - to)
	var key := "%s %s %s" % [row.id(), "up" if up else "across", what]
	var was: Array = gaps.get(key, [gap, gap, 0])
	gaps[key] = [minf(was[0], gap), maxf(was[1], gap), int(was[2]) + 1]

func _kind(map: CityMap, tile: Vector2i) -> String:
	if map.lattice().junction_at(tile) != Vector2i(-1, -1):
		return "box"
	return str(GameEnums.TileType.keys()[map.tile_at(tile)]).to_lower()
