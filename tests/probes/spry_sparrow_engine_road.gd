extends RefCounted
## Measurement probe for spry-sparrow, "the engine stays on a road": over `CITIES` generated cities,
## what day 3's fire and its engine do with a pedestrian street (a precinct). Not a suite: it prints
## rather than asserting, and runs only by name:
##
##     tools/test.sh probes/spry_sparrow_engine_road.gd
##
## Two measurements per city:
##
## - **The walk.** She walks the day's longest route out to its calm area and back, which is where the
##   fire is sited on her way; on a fire she sees, its engine is warned of and created. Summed: whether
##   the fire was sited on her way, how far off her line it stands, whether the engine came, and whether
##   its way to the kerb runs over paving.
## - **Every front the fire may catch on** (`RowGround.tiles_for()`): how many are on paving, and, stood
##   beside every paved one and every `FRONT_STRIDE`th other and asked for its engine, how many have no
##   road for it from there and how many of the engines sent drive over paving.

const CITIES := 40
const FIRST_SEED := 1
const STEP := 1.0 / 10.0
const WALK_SECONDS := 240.0
## How long past the fire first seen she walks on for the engine to be created.
const AFTER_SEEN := 5.0
## Every this many of a city's fronts off the paving is stood beside and asked for its engine.
const FRONT_STRIDE := 7

func run(t: TestRunner) -> void:
	var totals := {"sited": 0, "lit": 0, "seen": 0, "engine": 0, "paved_engine": 0, "paved_fire": 0,
			"fronts": 0, "paved": 0, "asked": 0, "unanswered": 0, "paved_roads": 0}
	var off_her_way: Array[float] = []
	for seed_value in range(FIRST_SEED, FIRST_SEED + CITIES):
		var map := CityGenerator.generate(seed_value, Lattices.game())
		var state := _walk_one(t, map, seed_value)
		var sweep := _sweep_the_fronts(t, map, seed_value)
		for key: String in state:
			if totals.has(key):
				totals[key] = int(totals[key]) + int(state[key])
		for key: String in sweep:
			totals[key] = int(totals[key]) + int(sweep[key])
		if float(state["off"]) >= 0.0:
			off_her_way.append(float(state["off"]))
		print("seed %d: walk sited %s seen %s engine %s paved-fire %s paved-engine %s off %.0f | %s"
				% [seed_value, state["sited"], state["seen"], state["engine"], state["paved_fire"],
				state["paved_engine"], state["off"], sweep])
	off_her_way.sort()
	print("")
	print("walks: %d cities; fire sited on her way %d, lit at dusk %d (days with a fire %d)"
			% [CITIES, totals["sited"], totals["lit"], int(totals["sited"]) + int(totals["lit"])])
	print("       she saw it %d; engine came %d; engine on paving %d; fire on paving %d"
			% [totals["seen"], totals["engine"], totals["paved_engine"], totals["paved_fire"]])
	print("       fire off her way, px: median %.0f, mean %.0f, max %.0f"
			% [_at(off_her_way, 0.5), _mean(off_her_way), _at(off_her_way, 1.0)])
	print("fronts: %d, on paving %d" % [totals["fronts"], totals["paved"]])
	print("       stood beside %d: no road for the engine %d, engine's road over paving %d"
			% [totals["asked"], totals["unanswered"], totals["paved_roads"]])
	t.check(true, "spry_sparrow_engine_road probe ran")

## A manager over `map` with day 3 planned, the way `tests/event_manager_rig.gd` starts one.
func _day_three(t: TestRunner, map: CityMap, seed_value: int, streets: DayStreets,
		radius: float) -> EventManager:
	var run := RunState.new()
	run.start_run(seed_value)
	var manager := StreetEvents.over(t, map, run, streets, radius)
	var day := Tuning.RUN_TAUGHT_DAY
	var spec := DaySpec.for_day(day)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%d" % [seed_value, day])
	RigStreets.begin(streets, map, spec)
	manager.start_day(spec, rng, [] as Array[String], Vector2.ZERO)
	return manager

func _walk_one(t: TestRunner, map: CityMap, seed_value: int) -> Dictionary:
	var out := {"sited": false, "lit": false, "seen": false, "engine": false,
			"paved_engine": false, "paved_fire": false, "off": -1.0}
	var streets := DayStreets.new()
	var manager := _day_three(t, map, seed_value, streets, Tuning.EVENT_STREAM_RADIUS)
	var plan: EventPlan = null
	for candidate in manager.plans():
		if candidate.row_id() == "burning_building":
			plan = candidate
	if not plan:
		print("seed %d: no fire planned" % seed_value)
		manager.free()
		return out
	var route := _route(streets, map)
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
	if not plan.is_placed():
		out["lit"] = manager.light_what_she_never_met(rig.global_position)
	if plan.is_placed():
		var at := plan.placed_at()
		out["paved_fire"] = _is_paved(map, at)
		if out["sited"]:
			var nearest := INF
			for i in range(1, route.size()):
				nearest = minf(nearest, at.distance_to(
						Geometry2D.get_closest_point_to_segment(at, route[i - 1], route[i])))
			out["off"] = nearest
	if engine:
		out["engine"] = true
		out["paved_engine"] = _runs_over_paving(map, engine.walks(), engine.row())
	rig.free()
	manager.free()
	return out

func _sweep_the_fronts(t: TestRunner, map: CityMap, seed_value: int) -> Dictionary:
	var out := {"fronts": 0, "paved": 0, "asked": 0, "unanswered": 0, "paved_roads": 0}
	var manager := _day_three(t, map, seed_value, DayStreets.new(), INF)
	var fire := Shipped.rows().by_id("burning_building")
	var fronts: Array[Vector2i] = []
	var found := {}
	for tile in EventScheduler.row_ground(map).tiles_for(fire):
		if not found.has(tile):
			found[tile] = true
			fronts.append(tile)
	out["fronts"] = fronts.size()
	var rig := _walker(t, Vector2.ZERO)
	manager.use_player(rig)
	for i in fronts.size():
		var at := map.tile_to_world(fronts[i])
		if _is_paved(map, at):
			out["paved"] = int(out["paved"]) + 1
		elif i % FRONT_STRIDE != 0:
			continue
		rig.global_position = at
		out["asked"] = int(out["asked"]) + 1
		if not manager._spawner._summon_the_sighted_row(fire, at):
			out["unanswered"] = int(out["unanswered"]) + 1
		else:
			# The badge's time is run out, so the engine is created on its road.
			for tick in 20:
				manager._warnings.run(STEP, at)
			var engine := _engine(manager)
			if engine:
				if _runs_over_paving(map, engine.walks(), engine.row()):
					out["paved_roads"] = int(out["paved_roads"]) + 1
				engine.end_now()
		manager._warnings.clear()
	rig.free()
	manager.free()
	return out

func _engine(manager: EventManager) -> EventInstance:
	for instance in manager.instances():
		if instance.row_id() == "fire_truck" and not instance.is_gone():
			return instance
	return null

## Whether any part of a car `row` driving `way` is over a pedestrian street's paving: the way itself,
## and half its body past each end of it.
func _runs_over_paving(map: CityMap, way: PackedVector2Array, row: EventDef) -> bool:
	var half := row.ground_shape().reach()
	var last := way.size() - 1
	var points := PackedVector2Array([way[0] + (way[0] - way[1]).normalized() * half])
	points.append_array(way)
	points.append(way[last] + (way[last] - way[last - 1]).normalized() * half)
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

func _route(streets: DayStreets, map: CityMap) -> PackedVector2Array:
	var grown := streets.route_tree()
	var tree := grown if grown else RouteTree.for_day(map, Tuning.RUN_TAUGHT_DAY, null)
	var best: Array = []
	for branch in tree.branches():
		for route: Array in branch.routes:
			if route.size() > best.size():
				best = route
	var points := PackedVector2Array()
	for i in best.size():
		points.append(tree.cell_centre(best[best.size() - 1 - i]))
	for i in best.size():
		points.append(tree.cell_centre(best[i]))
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

func _at(sorted: Array[float], share: float) -> float:
	if sorted.is_empty():
		return 0.0
	return sorted[mini(int(share * sorted.size()), sorted.size() - 1)]

func _mean(values: Array[float]) -> float:
	var total := 0.0
	for value in values:
		total += value
	return total / maxf(1.0, values.size())
