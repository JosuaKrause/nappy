extends "res://tests/test_seals.gd"
## Measurement for what shuts a street among the houses' doors, beside another checkout: each hard seal of a day planned
## with a door in every house (`_doors_on()`), as a line `SEAL city day street row place`, and at the end `BEFORE a b of c`:
## how many crashes stand before a door or across an alley's mouth where they were drawn first (a) and where they took a burst
## water main's place (b), of how many crashes there are (c). Then `WAYS`: at how many crashes one of the two who look on
## stands where she has to go in or out, so that less than her width is left free there in one piece: before an alley's mouth,
## a courtyard's archway, the power station's door, her own doorstep; and at how many he stands before a mouth and leaves her
## that much. Then `KEPT`: how many stand on a street kept open for the fire's engine (`FireStreets`), and how many reach over a
## tile the day's walk takes. Not a suite.
##
## `FROM` and `TO` are the cities, over days 1 to 14.
##
##     FROM=1 TO=30 tools/test.sh probes/sunny_trout_seals_and_doors.gd

## Overrides test_seals.run.
func run(t: TestRunner) -> void:
	var before := [0, 0]
	var crashes := 0
	var kept := 0
	var walked := 0
	var ways := {"alley": 0, "archway": 0, "station": 0, "doorstep": 0, "before a mouth and she gets by": 0}
	var rows := Shipped.rows()
	var none: Array[EventPlan] = []
	for number in range(int(OS.get_environment("FROM")), int(OS.get_environment("TO")) + 1):
		var map := CityGenerator.generate(number, Lattices.game())
		_mast_sites[number] = MastSites.compute(rows, map)
		var doors := _doors_on(map)
		for day in range(1, 15):
			var tree := _tree_for(map, day)
			_repaint_for(map, day)
			var spec := DaySpec.for_day(day)
			var fires := FireStreets.plan_day(rows, map, spec, tree, RegionPlanner.plan_day(rows, map, spec, tree))
			var plain := _pictures_by_street(map, SealPlanner.plan_day(rows, map, DaySpec.for_day(day), tree, _seal_rng(map, day),
					{}, null, _tutorial_for(map, day), none, none, null, null, fires))
			var seals := SealPlanner.plan_day(rows, map, DaySpec.for_day(day), tree, _seal_rng(map, day),
					{}, null, _tutorial_for(map, day), none, none, null, doors, fires)
			var said: Array[String] = []
			for body in seals:
				var segment := map.street_network().segment_containing(map.world_to_tile(body.placed_at()))
				if segment == null:
					continue
				said.append("SEAL %d %d %s %s %s" % [number, day, segment.key(), body.row_id(), body.placed_at()])
				if body.row_id() == "car_accident":
					crashes += 1
					kept += int(fires.keeps_open(segment.key()))
					walked += int(SealPlanner._reaches_a_tile(map, [body], tree.carries_a_route))
					_count_the_ways(map, segment, body, ways, "%d %d %s" % [number, day, segment.key()])
					if SealPlanner._shuts_a_way_in(map, segment, body, doors, SealPlanner._mouths_onto(map, segment)):
						before[int(plain.get(segment.key(), "") == "burst_water_main")] += 1
			said.sort()
			for line in said:
				print(line)
	print("BEFORE %d %d of %d" % [before[0], before[1], crashes])
	print("WAYS %s of %d" % [ways, crashes])
	print("KEPT %d on a street kept for the fire's engine, %d over a tile the walk takes, of %d" % [kept, walked, crashes])
	t.check(true, "ran")

## Counts in `ways` what the two who look on at the crash `body` leave free of the ways in on `segment`.
func _count_the_ways(map: CityMap, segment: StreetNetwork.Segment, body: EventPlan, ways: Dictionary, name: String) -> void:
	var pieces := BodyStance.of_plan(map, body).pieces()
	var lookers := pieces.slice(pieces.size() - 2)
	var strips: Array[Array] = []
	for mouth: Array in SealPlanner._mouths_onto(map, segment):
		var first: Vector2i = mouth[0]
		var last: Vector2i = mouth[-1]
		var beside := first
		for step: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			if Tile.is_alley(map.tile_at(first + step)):
				beside = first + step
		strips.append(["alley" if map.alley_at(beside).has_area() else "archway", Rect2i(first, last - first + Vector2i.ONE)])
	if SealPlanner._is_the_station_doors_street(map, segment):
		strips.append(["station", map.power_station_door_tiles()])
	for tile in map.doorstep_tiles():
		strips.append(["doorstep", Rect2i(tile, Vector2i.ONE)])
	for strip: Array in strips:
		var tiles: Rect2i = strip[1]
		var ground := map.tile_rect_to_world(tiles)
		var from := ground.position.x if segment.horizontal else ground.position.y
		var to := ground.end.x if segment.horizontal else ground.end.y
		for looker: StandingPiece in lookers:
			var radius := looker.ground_shape().reach()
			var feet := looker.center()
			if feet.distance_to(feet.clamp(ground.position, ground.end)) >= radius:
				continue
			var at := feet.x if segment.horizontal else feet.y
			var free := maxf(at - radius - from, to - at - radius)
			var kind: String = strip[0] if free < Tuning.PLAYER_BODY_RADIUS * 2.0 else "before a mouth and she gets by"
			ways[kind] = int(ways[kind]) + 1
			print("WAY %s %s, %.0f px free of %.0f" % [name, strip[0], free, to - from])
