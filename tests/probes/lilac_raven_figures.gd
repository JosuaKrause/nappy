extends RefCounted
## Measurement probe for the day's plan over 20 cities and 14 days (lilac-raven, no route goes through
## an alley): routes, areas with two routes, walk home, closures, walls, alley cells on routes and
## planning time, one `R|{json}` line a city-day, to be run on two trees and compared. Not a suite:
##
##     FIG_FROM=0 FIG_COUNT=5 tools/test.sh probes/lilac_raven_figures.gd

static func _seeds() -> Array[int]:
	var found: Array[int] = []
	for i in 6:
		found.append(4400 + i * 31)
	for i in 8:
		found.append(5150 + i * 13)
	for i in 6:
		found.append(71717 + i * 91)
	return found

static func _env_int(name: String, otherwise: int) -> int:
	var text := OS.get_environment(name)
	return otherwise if text == "" else int(text)

static func _used_by(map: CityMap, day: int) -> Array[Vector2i]:
	var order: Array[Vector2i] = map.calm_blocks_now().duplicate()
	var act_start := 1
	for start: int in Tuning.ACT_START_DAYS:
		if start <= day:
			act_start = start
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("spent:%d:%d" % [map.city_seed(), act_start])
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var held := order[i]
		order[i] = order[j]
		order[j] = held
	var used: Array[Vector2i] = []
	for i in mini(day - act_start, order.size()):
		used.push_front(order[i])
	return used

static func _px(map: CityMap, cells: Array) -> float:
	var total := 0.0
	for i in range(1, cells.size()):
		total += map.route_cells().middle_of(cells[i - 1]).distance_to(map.route_cells().middle_of(cells[i]))
	if not cells.is_empty():
		total += map.route_cells().middle_of(cells[cells.size() - 1]).distance_to(map.doorstep_world_position())
	return total

## Shortest walk in px from the doorstep to every node of the grid, on the ground as it stands.
static func _from_home(map: CityMap, grid: ReachabilityGrid) -> Dictionary:
	var start := grid.node_at(map.world_to_tile(map.doorstep_world_position()))
	var cells := map.route_cells()
	var best := {start: 0.0}
	var open: Array = [[0.0, start]]
	while not open.is_empty():
		var at := 0
		for i in range(1, open.size()):
			if open[i][0] < open[at][0]:
				at = i
		var head: Array = open[at]
		open[at] = open[-1]
		open.pop_back()
		var node: int = head[1]
		if head[0] > best[node]:
			continue
		for edge: Array in grid.neighbours(node):
			var next: int = edge[0]
			var there: float = best[node] + cells.middle_of(grid.cell_of(node)).distance_to(cells.middle_of(grid.cell_of(next)))
			if not best.has(next) or there < best[next]:
				best[next] = there
				open.append([there, next])
	return best

func _one_day(map: CityMap, day: int, walked: TutorialRoute) -> void:
	var seed_value := map.city_seed()
	var no_closures: Array[RoadClosure] = []
	map.close_streets(no_closures)
	map.clear_day_holds()
	map.clear_day_soft_seals()
	var no_pits: Array[Vector2i] = []
	map.set_seal_tree_pits(no_pits)
	map.set_closure_tree_pits(no_pits)
	var spec := DaySpec.for_day(day)
	var network := map.street_network()

	var t0 := Time.get_ticks_usec()
	var tree := RouteTree.for_day(map, day, walked)
	var t1 := Time.get_ticks_usec()
	var region_plan := RegionPlanner.plan_day(Shipped.rows(), map, spec, tree)
	var closure_rng := RandomNumberGenerator.new()
	closure_rng.seed = hash("figures closures:%d:%d" % [seed_value, day])
	var closures := ClosurePlanner.plan_day(Shipped.rows(), map, spec, closure_rng, tree, region_plan)
	map.close_streets(closures)
	map.clear_day_holds()
	for closure: RoadClosure in closures:
		map.hold_segment(closure.street_key(), HeldStreets.Why.CLOSURE)
	for segment: StreetNetwork.Segment in region_plan.wall_segments():
		map.hold_segment(segment.key(), HeldStreets.Why.WALL)
	for segment: StreetNetwork.Segment in region_plan.door_segments():
		map.hold_segment(segment.key(), HeldStreets.Why.DOOR)
	for segment: StreetNetwork.Segment in network.around_blocks(Rect2i(map.home_block_coordinate(), Vector2i.ONE)):
		map.hold_segment(segment.key(), HeldStreets.Why.HOME)
	var boundary := {}
	for segment in region_plan.wall_segments():
		boundary[segment.key()] = true
	for segment in region_plan.door_segments():
		boundary[segment.key()] = true
	for rect in region_plan.walled_alleys():
		boundary[rect.position] = true
	var door_alleys := 0
	if region_plan.has_method("door_alleys"):
		for rect: Rect2i in region_plan.call("door_alleys"):
			boundary[rect.position] = true
			door_alleys += 1
	var seal_rng := RandomNumberGenerator.new()
	seal_rng.seed = hash("figures seals:%d:%d" % [seed_value, day])
	var seals := SealPlanner.plan_day(Shipped.rows(), map, spec, tree, seal_rng, boundary,
			map.held_streets(), walked, region_plan.door_plans())
	var t2 := Time.get_ticks_usec()

	var standing: Array[EventPlan] = []
	standing.append_array(seals)
	standing.append_array(region_plan.wall_plans())
	for plan in standing:
		map.obstruct_tiles(plan.get_instance_id(), EventSpawner.footprint_of(BodyStance.of_plan(map, plan)))

	var by_area := {}
	var routes := 0
	var cell_count := 0
	var route_px := 0.0
	for branch in tree.branches():
		by_area[branch.area] = branch
		for route: Array in branch.routes:
			routes += 1
			cell_count += route.size()
			route_px += _px(map, route)
	var grid := ReachabilityGrid.build(map, Mover.on_foot())
	var distances := _from_home(map, grid)
	var open := 0
	var with_branch := 0
	var two_routes := 0
	var walk_home: Array[float] = []
	var unreached := 0
	for area in ClosurePlanner.calm_areas(map):
		if area.block in map.shut_calm():
			continue
		open += 1
		if by_area.has(area.block):
			with_branch += 1
			if (by_area[area.block] as RouteTree.Branch).routes.size() >= 2:
				two_routes += 1
		var nearest := INF
		for tile in map.rect_tiles(area.rect):
			if Tile.is_calm(map.tile_at(tile)):
				var node := grid.node_at(tile)
				if node >= 0 and distances.has(node):
					nearest = minf(nearest, distances[node])
		if nearest < INF:
			walk_home.append(nearest)
		else:
			unreached += 1
	var alley_cells := 0
	for branch in tree.branches():
		for route: Array in branch.routes:
			for cell: Vector2i in route:
				var tile: Vector2i = map.route_cells().rect_of(cell).position
				if map.alley_at(tile).has_area() and map.tile_at(tile) == GameEnums.TileType.ALLEY:
					alley_cells += 1
	var walk_sum := 0.0
	for w in walk_home:
		walk_sum += w
	print("R|" + JSON.stringify({"s": seed_value, "d": day, "open": open, "branches": with_branch,
			"two": two_routes, "routes": routes, "cells": cell_count, "route_px": route_px,
			"walk_sum": walk_sum, "walk_n": walk_home.size(), "unreached": unreached,
			"closures": closures.size(), "walls_alley": region_plan.walled_alleys().size(),
			"door_alleys": door_alleys, "seals": seals.size(), "alley_cells": alley_cells,
			"tree_us": t1 - t0, "plan_us": t2 - t0}))
	for plan in standing:
		map.release_obstruction(plan.get_instance_id())

func run(t: TestRunner) -> void:
	var from := _env_int("FIG_FROM", 0)
	var count := _env_int("FIG_COUNT", 20)
	var made := 0
	for seed_value: int in _seeds().slice(from, from + count):
		var map := CityGenerator.generate(seed_value, Lattices.game())
		made += 1
		var walks := TutorialWalks.on(map)
		var fenced := Vector2i(-1, -1)
		var fenced_act := 0
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			var spec := DaySpec.for_day(day)
			var walked := walks.route_for(spec.tutorial_walk())
			var state := CityState.new()
			state.begin_day(map.plans_by_block(), day)
			map.set_spent_calm([] as Array[Vector2i])
			map.set_fenced_park_state(fenced, fenced_act, Tuning.act_for_day(day))
			map.repaint(state)
			var used := _used_by(map, day)
			if walked != null and spec.tutorial_walk() == DaySpec.TutorialWalk.SECOND:
				var first := walks.route_for(DaySpec.TutorialWalk.FIRST)
				used.clear()
				if first != null:
					used.append(first.park_block())
			map.set_spent_calm(used)
			map.set_fenced_park_state(fenced, fenced_act, Tuning.act_for_day(day))
			map.repaint(state)
			fenced = map.fenced_park_block()
			fenced_act = map.fenced_park_act()
			_one_day(map, day, walked)
		map.set_spent_calm([] as Array[Vector2i])
	t.check(made > 0, "cities measured (%d)" % made)
