extends RefCounted
## The wrong-way bubble (inbox #1951 in mossy-hare) on day 1's generated cities. Printed, and asserted through the
## runner where a count can fail; not a suite, run by name:
##
##     tools/test.sh probes/wrong_way_bubble.gd     (prints WRONG_WAY lines)
##
## Each seed's day 1 is dawned the way `DayPlanner` does (closures planned and closed, the holds, the
## day's seals planned and their bodies on the obstruction table, the tutorial route handed in), and a
## real `BackToRouteWatcher` over the real `WayToRoute` and `TutorialRoute` is asked. The counts:
##
## - **doorstep**: the doorstep's tile and every tile of her front step (the notch between the doorstep
##   and her door) are on the route's ground on every seed, so the first tick of play and standing on
##   the step are not "off the route"; asserted, and the correct path stands on each.
## - **correct path** (asserted nought): every tile of the route's ground visited in `steps_along`
##   order, each facing the four ways for a second, and from every distinct step a retreat of
##   `BACK_TILES` less one.
## - **off the route** (asserted): for every pair of a route tile and a walkable tile beside it that is
##   off the route and not beside the park, step out and stand: the watcher asks at 0.6 s with a
##   direction. Printed by kind: a sidewalk, a carriageway, a junction box, a sealed tile.
## - **arrows followed** (asserted nought otherwise): from every walkable tile within two blocks of the
##   route, `toward()` followed tile by tile reaches the route in `steps_from()` steps and never steps
##   onto a closed or soft-sealed tile.
## - **walking it backwards** (asserted): from every step along the route past `BACK_TILES`, walk back:
##   the watcher asks at exactly `BACK_TILES` behind, the arrow the way on toward the park.
## - **printed, not asserted**: arrows from a sidewalk outside a junction box onto a carriageway, arrows onto a tile a dawn
##   body stands on that is neither closed nor soft-sealed (the sweep does not know such a body), and the
##   sweep's time for each seed, the first question of a walk.

const SEEDS: Array[int] = [67, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19,
		20, 24757, 71717, 4242, 16, 4400]
const FOUR: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
## How many blocks round the route the arrows are followed from.
const FOLLOW_BLOCKS := 2

class _Day:
	var map: CityMap
	var route: TutorialRoute
	var bodies := {}

func run(t: TestRunner) -> void:
	var counts := {"asks_on_route": 0, "off_pairs": 0, "off_unanswered": 0, "off_walled": 0,
			"followed": 0, "unfollowed": 0, "back_walks": 0, "back_wrong": 0, "onto_road": 0, "onto_road_round_a_seal": 0,
			"onto_body": 0, "doorstep_off": 0, "seeds": 0}
	var kinds := {}
	var sweeps: Array[float] = []
	for seed_value in SEEDS:
		var day := _dawn(seed_value)
		if day == null:
			print("WRONG_WAY seed %d: no tutorial route" % seed_value)
			continue
		counts["seeds"] += 1
		var map := day.map
		var route := day.route
		if not route.runs_over(map.world_to_tile(map.doorstep_world_position())):
			counts["doorstep_off"] += 1
		for tile in map.rect_tiles(map.home_tile_rect()):
			if not route.runs_over(tile):
				counts["doorstep_off"] += 1
		sweeps.append(_sweep_time(map, route))
		_the_correct_path(map, route, counts)
		_every_way_off(map, route, counts, kinds)
		_follow_every_arrow(day, counts)
		_walk_it_backwards(map, route, counts)
	print("WRONG_WAY seeds %d: doorstep off the route %d" % [counts["seeds"], counts["doorstep_off"]])
	print("WRONG_WAY correct path: asks %d" % counts["asks_on_route"])
	print("WRONG_WAY off the route: %d pairs, %d unanswered, %d walled in, by kind %s" % [
			counts["off_pairs"], counts["off_unanswered"], counts["off_walled"], kinds])
	print("WRONG_WAY arrows followed: %d tiles, %d not followable" % [counts["followed"], counts["unfollowed"]])
	print("WRONG_WAY walking backwards: %d walks, %d answered wrong" % [counts["back_walks"], counts["back_wrong"]])
	print("WRONG_WAY arrows from a sidewalk outside a box onto a carriageway %d (%d within three tiles of a soft seal), onto a dawn body's tile %d" % [
			counts["onto_road"], counts["onto_road_round_a_seal"], counts["onto_body"]])
	sweeps.sort()
	var total := 0.0
	for ms in sweeps:
		total += ms
	print("WRONG_WAY sweep ms over %d seeds: min %.2f median %.2f max %.2f mean %.2f" % [
			sweeps.size(), sweeps[0], sweeps[sweeps.size() / 2], sweeps[sweeps.size() - 1],
			total / float(sweeps.size())])
	t.check(counts["seeds"] > 10, "there were routes to ask (%d seeds)" % counts["seeds"])
	t.check(counts["doorstep_off"] == 0, "the doorstep is on the route's ground on every seed")
	t.check(counts["asks_on_route"] == 0, "the correct path asks nothing")
	t.check(counts["off_pairs"] > 0 and counts["off_unanswered"] == 0,
			"every way off the route is answered with a direction (%d pairs)" % counts["off_pairs"])
	t.check(counts["unfollowed"] == 0 and counts["followed"] > 0, "every arrow can be followed")
	t.check(counts["back_walks"] > 0 and counts["back_wrong"] == 0,
			"walking the route backwards is answered at BACK_TILES, toward the park")

## Day 1 of `seed_value` dawned as `DayPlanner` does it; null where the city has no route.
func _dawn(seed_value: int) -> _Day:
	var map := CityGenerator.generate(seed_value, Lattices.game())
	var route := TutorialWalks.on(map).route_for(DaySpec.TutorialWalk.FIRST)
	if route == null:
		return null
	var spec := DaySpec.for_day(1)
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), 1)
	map.repaint(state)
	var tree := RouteTree.for_day(map, 1, route)
	var region := RegionPlanner.plan_day(Shipped.rows(), map, spec, tree)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("closures:%d:%d" % [map.city_seed(), 1])
	var closures := ClosurePlanner.plan_day(Shipped.rows(), map, spec, rng, tree, region)
	map.close_streets(closures)
	map.clear_day_holds()
	for closure in closures:
		map.hold_segment(closure.street_key(), HeldStreets.Why.CLOSURE)
	var boundary := {}
	for segment in region.wall_segments():
		map.hold_segment(segment.key(), HeldStreets.Why.WALL)
		boundary[segment.key()] = true
	for segment in region.door_segments():
		map.hold_segment(segment.key(), HeldStreets.Why.DOOR)
		boundary[segment.key()] = true
	for rect in region.walled_alleys():
		boundary[rect.position] = true
	for rect in region.door_alleys():
		boundary[rect.position] = true
	if spec.keeps_the_home_streets_clear():
		for segment in map.street_network().around_blocks(Rect2i(map.home_block_coordinate(), Vector2i.ONE)):
			map.hold_segment(segment.key(), HeldStreets.Why.HOME)
	rng.seed = hash("seals:%d:%d" % [map.city_seed(), 1])
	var seals := SealPlanner.plan_day(Shipped.rows(), map, spec, tree, rng, boundary, map.held_streets(),
			route)
	var day := _Day.new()
	day.map = map
	day.route = route
	for plan in seals:
		var tiles := EventSpawner.footprint_of(BodyStance.of_plan(map, plan))
		map.obstruct_tiles(plan.get_instance_id(), tiles)
		for tile in tiles:
			day.bodies[tile] = true
	return day

func _frame(map: CityMap, tile: Vector2i, seconds: float, heading: Vector2) -> HintFrame:
	return HintFrame.new(map.tile_to_world(tile), heading, seconds)

func _watcher(map: CityMap, route: TutorialRoute) -> BackToRouteWatcher:
	var watcher := BackToRouteWatcher.new(map, WayToRoute.new(map))
	watcher.begin_walk(route)
	return watcher

## One tile for each steps value of the route, the lowest first (a lane to walk along it).
func _lane(map: CityMap, route: TutorialRoute) -> Array[Vector2i]:
	var by_steps := {}
	for tile: Vector2i in route.ground():
		var steps := route.steps_along(tile)
		if not by_steps.has(steps) or tile < by_steps[steps]:
			by_steps[steps] = tile
	var keys := by_steps.keys()
	keys.sort()
	var lane: Array[Vector2i] = []
	for key: int in keys:
		lane.append(by_steps[key])
	return lane

func _sweep_time(map: CityMap, route: TutorialRoute) -> float:
	var way := WayToRoute.new(map)
	way.begin_walk(route)
	var started := Time.get_ticks_usec()
	way.steps_from(map.world_to_tile(map.doorstep_world_position()))
	return float(Time.get_ticks_usec() - started) / 1000.0

func _the_correct_path(map: CityMap, route: TutorialRoute, counts: Dictionary) -> void:
	var ordered: Array[Vector2i] = []
	for tile: Vector2i in route.ground():
		ordered.append(tile)
	ordered.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return route.steps_along(a) < route.steps_along(b))
	var watcher := _watcher(map, route)
	for tile in ordered:
		for heading in FOUR:
			var frame := _frame(map, tile, 1.0, Vector2(heading))
			if watcher.asks(frame):
				counts["asks_on_route"] += 1
			watcher.is_over(frame)
	var lane := _lane(map, route)
	for i in range(BackToRouteWatcher.BACK_TILES - 1, lane.size()):
		var retreat := _watcher(map, route)
		for k in i + 1:
			retreat.asks(_frame(map, lane[k], 0.1, Vector2.RIGHT))
		var back := lane[i - (BackToRouteWatcher.BACK_TILES - 1)]
		if retreat.asks(_frame(map, back, 1.0, Vector2.LEFT)):
			counts["asks_on_route"] += 1

func _kind(map: CityMap, route: TutorialRoute, tile: Vector2i) -> String:
	if map.soft_sealed_tiles().has(tile):
		return "sealed"
	if map.is_carriageway(tile):
		return "carriageway"
	if map.junction_box_at(tile) != WayBack.NO_BOX:
		return "box"
	return "sidewalk"

func _every_way_off(map: CityMap, route: TutorialRoute, counts: Dictionary, kinds: Dictionary) -> void:
	var way := WayToRoute.new(map)
	way.begin_walk(route)
	for tile: Vector2i in route.ground():
		for step in FOUR:
			var out := tile + step
			if route.runs_over(out) or not map.is_walkable(out) or route.is_beside_its_park(out) \
					or map.is_closed(out):
				continue
			counts["off_pairs"] += 1
			var kind := _kind(map, route, out)
			kinds[kind] = int(kinds.get(kind, 0)) + 1
			if way.steps_from(out) < 0:
				counts["off_walled"] += 1
				continue
			var watcher := _watcher(map, route)
			watcher.asks(_frame(map, tile, 0.1, Vector2(step)))
			watcher.asks(_frame(map, out, 0.3, Vector2(step)))
			if not watcher.asks(_frame(map, out, 0.4, Vector2(step))) or watcher.direction() == Vector2i.ZERO:
				counts["off_unanswered"] += 1

func _follow_every_arrow(day: _Day, counts: Dictionary) -> void:
	var map := day.map
	var route := day.route
	var way := WayToRoute.new(map)
	way.begin_walk(route)
	var soft := map.soft_sealed_tiles()
	var from := Rect2i(Vector2i.ZERO, map.size_in_tiles())
	var reach := FOLLOW_BLOCKS * roundi(Lattices.game().longest_period_px() / Tuning.TILE_SIZE)
	for tile in map.rect_tiles(from):
		var steps := way.steps_from(tile)
		if steps <= 0 or steps > reach or not map.is_walkable(tile) or soft.has(tile) or map.is_closed(tile):
			continue
		counts["followed"] += 1
		var here := tile
		var walked := 0
		var failed := false
		while walked <= steps and not route.runs_over(here):
			var step := way.toward(here, Vector2.ZERO)
			if step == Vector2i.ZERO or soft.has(here + step) or map.is_closed(here + step):
				failed = true
				break
			if walked == 0:
				if map.is_carriageway(here + step) and map.tile_at(here) == GameEnums.TileType.SIDEWALK \
						and map.junction_box_at(here) == WayBack.NO_BOX:
					counts["onto_road"] += 1
					if _near_a_seal(soft, here):
						counts["onto_road_round_a_seal"] += 1
				if day.bodies.has(here + step) and not soft.has(here + step):
					counts["onto_body"] += 1
			here += step
			walked += 1
		if failed or walked != steps:
			counts["unfollowed"] += 1

func _near_a_seal(soft: Dictionary, tile: Vector2i) -> bool:
	for dx in range(-3, 4):
		for dy in range(-3, 4):
			if soft.has(tile + Vector2i(dx, dy)):
				return true
	return false

func _walk_it_backwards(map: CityMap, route: TutorialRoute, counts: Dictionary) -> void:
	var lane := _lane(map, route)
	for i in range(BackToRouteWatcher.BACK_TILES, lane.size()):
		var watcher := _watcher(map, route)
		for k in i + 1:
			watcher.asks(_frame(map, lane[k], 0.1, Vector2.RIGHT))
		counts["back_walks"] += 1
		var asked_at := -1
		for j in range(i - 1, -1, -1):
			if watcher.asks(_frame(map, lane[j], 0.1, -Vector2(route.way_on(lane[j])))):
				asked_at = j
				break
		var behind := route.steps_along(lane[i]) - route.steps_along(lane[maxi(asked_at, 0)])
		if asked_at < 0 or behind != BackToRouteWatcher.BACK_TILES \
				or watcher.direction() != route.way_on(lane[asked_at]):
			counts["back_wrong"] += 1
