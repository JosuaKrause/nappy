extends RefCounted
## Measurement probe for spry-sparrow, "the engine stays on a road": over generated cities, what day 3's
## fire and its engine do with a pedestrian street (a precinct). Not a suite: it prints rather than
## asserting, and runs only by name:
##
##     NAPPY_SEEDS=101-103 tools/test.sh probes/spry_sparrow_engine_road.gd
##
## `NAPPY_SEEDS` is the first and the last city; `NAPPY_ONLY=walks`, `fronts` or `dusk` makes one of the
## three measurements alone, and `NAPPY_WALKS=longest` leaves the most paved routes out. Per city:
##
## - **The walks.** On every branch of the day's routes she walks the longest route and the one with the
##   most paved cells, out to its calm area and back, which is where the fire is sited on her way; on a
##   fire she sees, its engine is warned of and created. A line each: whether the fire was sited, seen
##   and answered by an engine, whether it stands on paving, whether any part of the engine's way or of
##   the engine at its end is over paving or in a junction box, how far from the fire it stops, how many corners it turns,
##   which way it comes at its stop, whether the fire is on a street the day keeps open for it (`FireStreets`), and, with her standing where she was as it was created, how long it drives until it
##   has parked (-1: it never does).
## - **The fronts.** Every front the fire may catch on, first choice and second: how many, and, stood
##   level with, and `BESIDE` px to either side of, a sample of them and asked for the engine, how many
##   have no road for it. And how long the ground's scan for the fire takes, beside one that burns nothing.
## - **The barriers** the day shuts streets by: its closures, and its seals over the whole street and on the sidewalks alone.
## - **The dawn.** How long the city's part of it takes, and the picking of the fire's streets within it.
##
## **The day is the city's own** (`City.start_day()` on the run's own streams), so a street a closure shuts is shut here too.
## - **The dusk fire** of a day with no walk: whether it is lit, and on what.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const STEP := 1.0 / 10.0
const WALK_SECONDS := 240.0
## How long past the fire first seen she walks on for the engine to be created.
const AFTER_SEEN := 5.0
## How long she stands there for the engine to come to its stop, once it is created.
const ARRIVES_WITHIN := 60.0
## Every this many of a city's fronts is stood beside and asked for its engine.
const FRONT_STRIDE := 23
const SECOND_STRIDE := 7
## How far to either side of the fire she stands: as far off as it is still on her screen.
const BESIDE := 300.0

func run(t: TestRunner) -> void:
	var asked := OS.get_environment("NAPPY_SEEDS").split("-")
	var first := int(asked[0]) if asked[0] != "" else 101
	var last := int(asked[1]) if asked.size() > 1 else first
	var only := OS.get_environment("NAPPY_ONLY")
	for seed_value in range(first, last + 1):
		var map := CityGenerator.generate(seed_value, Lattices.game())
		var streets := _dawn(t, map, seed_value)
		_print_the_barriers(t, map, seed_value, streets)
		if only in ["", "walks"]:
			_walk_every_branch(t, map, seed_value, streets)
		if only in ["", "fronts"]:
			print("FRONTS %d %s" % [seed_value, _sweep_the_fronts(t, map, seed_value, streets)])
		if only in ["", "dusk"]:
			_light_at_dusk(t, map, seed_value, streets)
	t.check(true, "spry_sparrow_engine_road probe ran")

## Day 3's streets as the city's own dawn leaves them on `map`, which stays closed as it closed it.
func _dawn(t: TestRunner, map: CityMap, seed_value: int) -> DayStreets:
	var run := RunCity.started_run(seed_value)
	var city := RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	RunCity.build(city, run, map)
	var day := Tuning.RUN_TAUGHT_DAY
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), day)
	var before := Time.get_ticks_usec()
	city.start_day(state, day, run.calendar().day_rng(day, "closures"))
	var took := (Time.get_ticks_usec() - before) / 1000.0
	var streets := city.streets()
	before = Time.get_ticks_usec()
	FireStreets.plan_day(Shipped.rows(), map, DaySpec.for_day(day), streets.route_tree(), streets.region_plan())
	print("DAWN %d city_ms %.1f of_it_the_fires_streets_ms %.1f %s" % [seed_value, took,
			(Time.get_ticks_usec() - before) / 1000.0, streets.fire_streets().summary_words()])
	city.free()
	return streets

func _print_the_barriers(t: TestRunner, map: CityMap, seed_value: int, streets: DayStreets) -> void:
	var manager := _day_three(t, map, seed_value, streets, Tuning.EVENT_STREAM_RADIUS)
	var over_the_street := 0
	for segment in map.street_network().segments():
		over_the_street += int(map.held_streets().is_for(segment.key(), HeldStreets.Why.SEAL))
	var bodies := 0
	for plan in manager.plans():
		bodies += int(plan.is_a_fixed_part())
	print("BARRIERS %d closures %d seals_over_the_street %d bodies_of_seals %d plans %d" % [seed_value,
			streets.closures().size(), over_the_street, bodies, manager.plans().size()])
	manager.free()

func _walk_every_branch(t: TestRunner, map: CityMap, seed_value: int, streets: DayStreets) -> void:
	var tree := streets.route_tree()
	var walks: Array[Array] = []
	for branch in tree.branches():
		var longest: Array = []
		var most_paved: Array = []
		for route: Array in branch.routes:
			if route.size() > longest.size():
				longest = route
			if _paved_cells(map, tree, route) > _paved_cells(map, tree, most_paved):
				most_paved = route
		walks.append(longest)
		if not most_paved.is_empty() and most_paved != longest and OS.get_environment("NAPPY_WALKS") != "longest":
			walks.append(most_paved)
	for i in walks.size():
		var out := _walk_one(t, map, seed_value, walks[i], streets)
		print("WALK %d.%d cells %d paved %d %s" % [seed_value, i, walks[i].size(),
				_paved_cells(map, tree, walks[i]), out])

static func _paved_cells(map: CityMap, tree: RouteTree, route: Array) -> int:
	var paved := 0
	for cell: Vector2i in route:
		paved += int(not map.is_driveable_at(false, map.world_to_tile(tree.cell_centre(cell))))
	return paved

func _light_at_dusk(t: TestRunner, map: CityMap, seed_value: int, streets: DayStreets) -> void:
	var manager := _day_three(t, map, seed_value, streets, Tuning.EVENT_STREAM_RADIUS)
	var rig := _walker(t, map.home_world_position())
	manager.use_player(rig)
	var lit := manager.light_what_she_never_met(rig.global_position)
	var paved := false
	for plan in manager.plans():
		if plan.row_id() == "burning_building" and plan.is_placed():
			paved = _is_paved(map, plan.placed_at())
	print("DUSK %d lit %s paved %s" % [seed_value, lit, paved])
	rig.free()
	manager.free()

## A manager over `map` with day 3 planned on `streets`, on the stream the game plans it on.
func _day_three(t: TestRunner, map: CityMap, seed_value: int, streets: DayStreets,
		radius: float) -> EventManager:
	var run := RunState.new()
	run.start_run(seed_value)
	var manager := StreetEvents.over(t, map, run, streets, radius)
	var day := Tuning.RUN_TAUGHT_DAY
	var spec := DaySpec.for_day(day)
	manager.start_day(spec, run.calendar().day_rng(day, spec.events_stream()), [] as Array[String], map.home_world_position())
	return manager

func _walk_one(t: TestRunner, map: CityMap, seed_value: int, cells: Array, streets: DayStreets) -> Dictionary:
	var out := {"sited": false, "seen": false, "engine": false, "paved_fire": false, "off_the_road": false,
			"in_a_box": false, "stops": -1, "off": -1}
	var manager := _day_three(t, map, seed_value, streets, Tuning.EVENT_STREAM_RADIUS)
	var plan: EventPlan = null
	for candidate in manager.plans():
		if candidate.row_id() == "burning_building":
			plan = candidate
	if not plan:
		manager.free()
		return out
	var route := _there_and_back(streets.route_tree(), cells)
	var rig := _walker(t, route[0])
	manager.use_player(rig)
	var clock := 0.0
	var seen_at := -1.0
	var next := 1
	var engine: EventInstance = null
	while clock < WALK_SECONDS and engine == null:
		var step := Tuning.WALK_SPEED * STEP
		while next < route.size() and route[next].distance_to(rig.global_position) <= step:
			next += 1
		if next < route.size():
			var heading := (route[next] - rig.global_position).normalized()
			rig.velocity = heading * Tuning.WALK_SPEED
			rig.global_position += heading * step
		else:
			rig.velocity = Vector2.ZERO
		manager._physics_process(STEP)
		clock += STEP
		if seen_at < 0.0 and plan.is_placed() and manager.sees(plan.placed_at()):
			seen_at = clock
		engine = _engine(manager)
		if seen_at >= 0.0 and clock > seen_at + AFTER_SEEN:
			break
		if seen_at < 0.0 and next >= route.size():
			break
	out["sited"] = plan.is_placed()
	out["seen"] = seen_at >= 0.0
	if plan.is_placed():
		var at := plan.placed_at()
		out["paved_fire"] = _is_paved(map, at)
		var nearest := INF
		for i in range(1, route.size()):
			nearest = minf(nearest, at.distance_to(
					Geometry2D.get_closest_point_to_segment(at, route[i - 1], route[i])))
		out["off"] = int(nearest)
		if engine:
			out["engine"] = true
			var way := engine.walks()
			out["off_the_road"] = _runs_over_paving(map, way, engine.row())
			out["in_a_box"] = _ends_in_a_box(map, way, engine.row())
			out["stops"] = int(way[way.size() - 1].distance_to(at))
			out["fire"] = map.world_to_tile(at)
			out["corners"] = way.size() - 2
			var street := map.street_network().segment_containing(map.world_to_tile(at))
			out["kept"] = street != null and streets.fire_streets().may_burn_on(street.key())
			out["comes"] = (way[way.size() - 1] - way[way.size() - 2]).normalized()
			rig.velocity = Vector2.ZERO
			var drove := 0.0
			while drove < ARRIVES_WITHIN and is_instance_valid(engine) and not engine.has_parked():
				manager._physics_process(STEP)
				drove += STEP
			out["parks_after"] = snappedf(drove, 0.1) if is_instance_valid(engine) and engine.has_parked() else -1.0
	rig.free()
	manager.free()
	return out

func _sweep_the_fronts(t: TestRunner, map: CityMap, seed_value: int, streets: DayStreets) -> Dictionary:
	var out := {"first": 0, "first_paved": 0, "second": 0, "second_near_a_road": 0, "asked": 0, "unanswered": 0,
			"asked_second": 0, "unanswered_second": 0, "over_paving": 0, "scan_ms": INF, "same_lane_scan_ms": INF}
	var manager := _day_three(t, map, seed_value, streets, INF)
	var fire := Shipped.rows().by_id("burning_building")
	var ground := EventScheduler.row_ground(map)
	var first := _once_each(ground.tiles_for(fire))
	# The fire's scan beside the same lane's scan for a row that burns nothing, each on a ground of its own.
	var crew := Shipped.rows().by_id("poster_crew")
	for turn in 3:
		for row: EventDef in [crew, fire]:
			var fresh := EventScheduler.row_ground(map)
			var before := Time.get_ticks_usec()
			fresh.tiles_for(row, EventDef.Pavement.AT_THE_FRONT)
			var key := "scan_ms" if row == fire else "same_lane_scan_ms"
			out[key] = minf(float(out[key]), (Time.get_ticks_usec() - before) / 1000.0)
	var sited := SitedGround.new(Shipped.rows(), map, ground, {})
	var second: Array[Vector2i] = []
	out["second"] = ground.fronts_short_of_road(fire).size()
	for tile in ground.fronts_short_of_road(fire):
		if sited.takes(fire, tile):
			second.append(tile)
	out["first"] = first.size()
	out["second_near_a_road"] = second.size()
	for tile in first:
		out["first_paved"] = int(out["first_paved"]) + int(_is_paved(map, map.tile_to_world(tile)))
	var rig := _walker(t, Vector2.ZERO)
	manager.use_player(rig)
	_ask_beside(map, manager, rig, fire, first, FRONT_STRIDE, out, "")
	_ask_beside(map, manager, rig, fire, second, SECOND_STRIDE, out, "_second")
	rig.free()
	manager.free()
	return out

func _ask_beside(map: CityMap, manager: EventManager, rig: Stroller, fire: EventDef, fronts: Array[Vector2i],
		stride: int, out: Dictionary, tier: String) -> void:
	for i in range(0, fronts.size(), stride):
		for beside: float in [-BESIDE, 0.0, BESIDE]:
			var at := map.tile_to_world(fronts[i])
			rig.global_position = at + Vector2(beside, 0.0)
			if not map.is_walkable(map.world_to_tile(rig.global_position)):
				continue
			out["asked" + tier] = int(out["asked" + tier]) + 1
			if not manager._spawner._summon_the_sighted_row(fire, at):
				out["unanswered" + tier] = int(out["unanswered" + tier]) + 1
			else:
				# The badge's time is run out, so the engine is created on its road.
				for tick in 20:
					manager._warnings.run(STEP, rig.global_position)
				var engine := _engine(manager)
				if engine:
					out["over_paving"] = int(out["over_paving"]) \
							+ int(_runs_over_paving(map, engine.walks(), engine.row()))
					engine.end_now()
			manager._warnings.clear()

static func _once_each(tiles: Array[Vector2i]) -> Array[Vector2i]:
	var found := {}
	var once: Array[Vector2i] = []
	for tile in tiles:
		if not found.has(tile):
			found[tile] = true
			once.append(tile)
	return once

func _engine(manager: EventManager) -> EventInstance:
	for instance in manager.instances():
		if instance.row_id() == "fire_truck" and not instance.is_gone():
			return instance
	return null

## Whether any part of a car `row` driving `way` is over a pedestrian street's paving: the way itself,
## and half its body past each end of it.
func _runs_over_paving(map: CityMap, way: PackedVector2Array, row: EventDef) -> bool:
	var last := way.size() - 1
	var back := (way[0] - way[1]).normalized()
	var on := (way[last] - way[last - 1]).normalized()
	var points := PackedVector2Array([way[0] + back * row.vehicle_ground().half_extents(back).x])
	points.append_array(way)
	points.append(way[last] + on * row.vehicle_ground().half_extents(on).x)
	for i in range(1, points.size()):
		var length := points[i - 1].distance_to(points[i])
		var along := 0.0
		while along <= length:
			if _is_paved(map, points[i - 1].move_toward(points[i], along)):
				return true
			along += 4.0
	return false

func _is_paved(map: CityMap, at: Vector2) -> bool:
	return not map.is_driveable_at(false, map.world_to_tile(at))

## Whether a car `row` parked at the end of `way` has any part of it in a junction box.
func _ends_in_a_box(map: CityMap, way: PackedVector2Array, row: EventDef) -> bool:
	var last := way.size() - 1
	var heading := (way[last] - way[last - 1]).normalized()
	for share: float in [-1.0, 0.0, 1.0]:
		var offsets := map.corridor_offsets(map.world_to_tile(
				way[last] + heading * row.vehicle_ground().half_extents(heading).x * share))
		if offsets.x >= 0 and offsets.y >= 0:
			return true
	return false

func _there_and_back(tree: RouteTree, cells: Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in cells.size():
		var cell: Vector2i = cells[cells.size() - 1 - i]
		points.append(tree.cell_centre(cell))
	for i in cells.size():
		var cell: Vector2i = cells[i]
		points.append(tree.cell_centre(cell))
	return points

func _walker(t: TestRunner, at: Vector2) -> Stroller:
	var rig := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	camera.enabled = false
	rig.add_child(camera)
	t.add_child(rig)
	rig.set_physics_process(false)
	rig.global_position = at
	return rig
