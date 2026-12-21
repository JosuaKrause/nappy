extends RefCounted
## **What the escape's seals do to the courtyards its chains go through**, printed. Not a suite: it
## prints rather than asserts, so it lives under `tests/probes/` and runs only by name:
##
##     COURT_CALM_SEEDS=140 tools/test.sh probes/escape_courts.gd
##
## Over `COURT_CALM_SEEDS` run seeds (140 when it is not set) from `COURT_CALM_FIRST` (1), each city
## is built and planned as a straight boot of the last night plans it: the city generated from the run
## seed on the game's lattice, painted as day 14 leaves it, the plan drawn from the run's own
## `finale` stream of that day (`RunCalendar.day_rng()`), the seals first (`SealPlanner.plan_day()`)
## and then the whole plan (`DayPlanner.plan_the_escape_city()`). Per seed it prints:
##
## - `COURT`: the courts the chains go through (a court is one whose archway tile lies in a cell a chain
##   carries) and how many archways each has; the courts among them where a seal's body, with hers
##   beside it, keeps her centre off an archway tile or the ground beside it (`mouths covered`); the
##   courts among the chains' calm stops that she cannot get into past the seals' bodies (`courts shut`);
##   the calm stops reached and all of them; the exits reached from the service exit past the seals'
##   bodies; how many streets stand a seal and how many of the city's streets off the walk stand none;
##   and two fingerprints, of the seals and of the whole plan (the row and the tile of each placement,
##   in order), which tell a plan that changed from one that did not;
## - `COURT_SEALS`: every seal as `street key=picture@tile`, which is how a street is sealed.
##
## `grep ^COURT` on a run before a change and a run after it, compared line by line, says every
## difference. Probes read private members of what they measure, which a suite does not.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const Rig := preload("res://tests/finale_rig.gd")

func run(t: TestRunner) -> void:
	var first := _number("COURT_CALM_FIRST", 1)
	var count := _number("COURT_CALM_SEEDS", 140)
	var totals := {"mouths": 0, "shut": 0, "cities_with_a_covered_mouth": 0,
			"cities_with_a_shut_court": 0, "exits_lost": 0, "stops_lost": 0}
	for seed_value in range(first, first + count):
		_measure(t, seed_value, totals)
	print(("COURT_TOTAL cities %d | mouths covered %d in %d cities | courts shut %d in %d cities | "
			+ "exits lost %d | calm stops not reached %d") % [count, totals["mouths"],
			totals["cities_with_a_covered_mouth"], totals["shut"],
			totals["cities_with_a_shut_court"], totals["exits_lost"], totals["stops_lost"]])
	t.check(true, "printed")

func _number(name: String, otherwise: int) -> int:
	var text := OS.get_environment(name)
	return int(text) if text != "" else otherwise

func _measure(t: TestRunner, seed_value: int, totals: Dictionary) -> void:
	var run_state := RunCity.started_run(seed_value)
	var city: City = RunCity.new_city(CITY_SCENE)
	var day := Tuning.RUN_LENGTH_DAYS
	t.add_child(city)
	RunCity.build(city, run_state, CityGenerator.generate(run_state.header().run_seed(),
			Lattices.game()))
	run_state.attempt_spend().block_arcs().begin_day(city.map().plans_by_block(), day)
	var spec := DaySpec.for_section(DaySpec.Section.CITY, RunConfig.FINALE_LENGTH_SECONDS, "",
			DaySpec.DEFAULT_ESCAPE_BAG)
	city.start_day(run_state.attempt_spend().block_arcs(), day,
			run_state.calendar().day_rng(day, "closures"), spec)
	var map := city.map()
	var walk := FinalePlanner.route(map)
	var seals := SealPlanner.plan_day(Shipped.rows(), map, spec, walk,
			run_state.calendar().day_rng(day, "finale"))
	for seal in seals:
		seal.stand_as_a_seal()
	map.clear_day_holds()
	var everything := DayPlanner.plan_the_escape_city(Shipped.rows(), map, walk,
			run_state.calendar().day_rng(day, "finale"), spec, GamePlanBuilder.over(map))
	map.clear_day_holds()

	# The archways of the courts a chain goes through.
	var archway_tiles := {}
	var courts := 0
	var by_archways := {}
	for block: Vector2i in map.blocks_with_layouts():
		var passages := map.layout_of(block).passage_rects()
		var walked := false
		for passage in passages:
			for tile in map.rect_tiles(passage):
				if walk.open_cells.has(map.route_cells().cell_of(tile)):
					archway_tiles[tile] = true
					walked = true
		if walked:
			courts += 1
			by_archways[passages.size()] = int(by_archways.get(passages.size(), 0)) + 1

	# What she can reach past the seals' bodies.
	var blocked := {}
	Rig._block_every_body(t, map, seals, blocked)
	var reached := Rig._flood_past_the_bodies(map, blocked,
			FinalePlanner.service_exit_world_position(map))
	# The courts where a seal's body keeps her centre off the ground of an archway tile or of the
	# ground a half tile round it.
	var mouths := 0
	for block: Vector2i in map.blocks_with_layouts():
		var covered := false
		for passage in map.layout_of(block).passage_rects():
			for tile in map.rect_tiles(passage):
				if not archway_tiles.has(tile):
					continue
				var world := map.tile_to_world(tile)
				var at := Vector2i(roundi(world.x / Rig.BODY_FLOOD_STEP),
						roundi(world.y / Rig.BODY_FLOOD_STEP))
				for dy in range(-2, 3):
					for dx in range(-2, 3):
						if blocked.has(at + Vector2i(dx, dy)):
							covered = true
		if covered:
			mouths += 1
	var stops := 0
	var stops_reached := 0
	var shut := 0
	var seen_stops := {}
	for chain in walk.chains:
		for stop in chain.stops:
			if seen_stops.has(stop):
				continue
			seen_stops[stop] = true
			stops += 1
			var in_reach := false
			for tile in stop.tiles:
				if _reached_at(map, reached, tile):
					in_reach = true
					break
			if in_reach:
				stops_reached += 1
			elif map.tile_at(stop.tiles[0]) == GameEnums.TileType.COURTYARD:
				shut += 1
	var exits := 0
	for kind: CityExit.Kind in [CityExit.Kind.TUNNEL, CityExit.Kind.BRIDGE]:
		if _reached_at(map, reached, FinalePlanner.exit_tile(map, kind)):
			exits += 1

	# How each street is sealed.
	var sealed_on := {}
	var lines: Array[String] = []
	for seal in seals:
		var tile := map.world_to_tile(seal.placed_at())
		var segment := map.street_network().segment_containing(tile)
		var key: String = str(segment.key()) if segment != null else "none@%s" % tile
		sealed_on[key] = true
		lines.append("%s=%s@%d,%d" % [key, seal.row_id(), tile.x, tile.y])
	lines.sort()
	var unsealed := 0
	for segment in map.street_network().segments():
		if map.has_street(segment.key()) and not walk.walks_the_street(segment) \
				and not sealed_on.has(str(segment.key())):
			unsealed += 1

	print(("COURT seed %d | courts through %d (%s) | mouths covered %d | courts shut %d | "
			+ "calm stops reached %d of %d | exits reached %d of 2 | streets sealed %d, "
			+ "off the walk and not sealed %d | seals fp %d | plan fp %d") % [seed_value, courts,
			_counts(by_archways), mouths, shut, stops_reached, stops, exits, sealed_on.size(),
			unsealed, _fingerprint(seals), _fingerprint(everything)])
	print("COURT_SEALS seed %d | %s" % [seed_value, "; ".join(lines)])
	totals["mouths"] = int(totals["mouths"]) + mouths
	totals["shut"] = int(totals["shut"]) + shut
	totals["cities_with_a_covered_mouth"] = int(totals["cities_with_a_covered_mouth"]) \
			+ (1 if mouths > 0 else 0)
	totals["cities_with_a_shut_court"] = int(totals["cities_with_a_shut_court"]) \
			+ (1 if shut > 0 else 0)
	totals["exits_lost"] = int(totals["exits_lost"]) + 2 - exits
	totals["stops_lost"] = int(totals["stops_lost"]) + stops - stops_reached
	city.free()

## Whether the grid point of `tile`'s centre, or one beside it, was reached.
func _reached_at(map: CityMap, reached: Dictionary, tile: Vector2i) -> bool:
	var world := map.tile_to_world(tile)
	var at := Vector2i(roundi(world.x / Rig.BODY_FLOOD_STEP), roundi(world.y / Rig.BODY_FLOOD_STEP))
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			if reached.has(at + Vector2i(dx, dy)):
				return true
	return false

func _counts(by_archways: Dictionary) -> String:
	var parts: Array[String] = []
	var keys := by_archways.keys()
	keys.sort()
	for key: int in keys:
		parts.append("%d with %d" % [by_archways[key], key])
	return ", ".join(parts)

## A number for the plan in the order it was made: the row and the tile of each placement.
func _fingerprint(plans: Array[EventPlan]) -> int:
	var text := ""
	for plan in plans:
		var at := plan.placed_at()
		text += "%s|%d,%d|" % [plan.row_id(), roundi(at.x), roundi(at.y)]
	return hash(text)
