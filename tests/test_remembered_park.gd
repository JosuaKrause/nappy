extends RefCounted
## **The remembered park, spoiled in sight, on day 2's real planning**: after she settled in the first park
## the day's dawn spoils it (`DawnSpoilers`), a thing stands in sight of the junction box her line
## crosses at its corner (`DawnContext.seen_from()`), none of them on the day's route ground, and
## walking the line through that junction at `Tuning.WALK_SPEED`, awake, nets the meter nothing.
##
## **A combined suite, for a stated reason**: the guarantee spans the generated city's second tutorial
## walk (the route and the line the tree grows on it), the dawn's spoilers standing on that route's
## ground and the field each row charges (`EventDef.emission_at()`, what the meter is charged by), so
## the real cities of the city suites' seeds are planned. What the phase stands for the tiles it is
## handed is `tests/test_dawn_spoilers.gd`'s, on a hand-laid map.
##
## **The model's limits**: the line may pass a spoiler inside the reach of the widest rows (182 px of
## 190 px in some cities), so the zero net rests on the model, not on geometry. It subtracts the flat
## `Tuning.EXCITEMENT_DECAY_WALKING`, not the ground's own rate (`City.decay_multiplier()`), and reads
## `emission_at()` with no clock, so the busker's pulse is not in it; at the edge of a field the
## margin is wide.

const TutorialWalkRig := preload("res://tests/tutorial_walk_rig.gd")

## How many of the city suites' seeds (`TutorialWalkRig.seeds()`) are planned.
const SEEDS := 12
const DAY := 2
## How far along her line she is stepped between two readings of the meter, in pixels.
const STEP := 8.0

func run(t: TestRunner) -> void:
	var seeds := TutorialWalkRig.seeds()
	var asked := 0
	var in_sight := 0
	for i in mini(SEEDS, seeds.size()):
		var planned := _day_two_after_the_first_park(seeds[i])
		if planned.is_empty():
			continue
		asked += 1
		in_sight += _check_one_city(t, seeds[i], planned)
	t.check(asked == mini(SEEDS, seeds.size()),
			"every city has a second walk and a line to the second park (%d planned)" % asked)
	t.check(in_sight == asked, "in every city a thing stands in sight of the park junction (%d of %d)"
			% [in_sight, asked])

## Day 2 planned the way the game plans it up to the park's spoilers, after she settled in the first
## park: `[map, route, tree, dawn]`, or empty for a city with no second walk.
func _day_two_after_the_first_park(seed_value: int) -> Array:
	var map := CityGenerator.generate(seed_value, Lattices.game())
	var walks := TutorialWalks.on(map)
	var first := walks.route_for(DaySpec.TutorialWalk.FIRST)
	var route := walks.route_for(DaySpec.TutorialWalk.SECOND)
	if first == null or route == null:
		return []
	var used: Array[Vector2i] = [first.park_block()]
	map.set_spent_calm(used)
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), DAY)
	map.repaint(state)
	var tree := RouteTree.for_day(map, DAY, route)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("remembered-park:%d" % seed_value)
	var dawn := GameDawn.of(DaySpec.for_day(DAY), rng, map).on(tree).calm(CalmAreas.of(map, used, DAY)) \
			.tutorial(route).context()
	DawnSpoilers.new().run(dawn)
	return [map, route, tree, dawn, first]

## What one city holds; the number of cities whose remembered park has a thing in sight (0 or 1).
func _check_one_city(t: TestRunner, seed_value: int, planned: Array) -> int:
	var map: CityMap = planned[0]
	var route: TutorialRoute = planned[1]
	var tree: RouteTree = planned[2]
	var dawn: DawnContext = planned[3]
	var first: TutorialRoute = planned[4]
	var lot := dawn.calm().ground_of(first.park_block())
	var box := dawn.seen_from(first.park_block())
	var spoilers: Array[EventPlan] = []
	for plan in dawn.events().placements():
		if plan.spoils(lot):
			spoilers.append(plan)
	t.check(not box.is_empty() and not spoilers.is_empty(),
			"seed %d: the remembered park is seen from a box and spoiled (%d things)"
			% [seed_value, spoilers.size()])
	var into := _net_into_the_corner(map, route, box, spoilers)
	t.check(into > 0.0, ("seed %d: walking into the park's corner from the junction costs the meter "
			+ "points (%.2f), so the spoiling is real where she is not meant to go") % [seed_value, into])
	var near := INF
	for plan in spoilers:
		t.check(dawn.keeps_the_routes(plan), "seed %d: %s stands off the day's route ground"
				% [seed_value, plan.row_id()])
		var at := map.world_to_tile(plan.placed_at())
		for from in box:
			near = minf(near, Vector2(at - from).length())
	var nearest_tile := INF
	for tile in map.rect_tiles(route.remembered_park()):
		for from in box:
			nearest_tile = minf(nearest_tile, Vector2(tile - from).length())
	t.check(near <= nearest_tile + DawnSpoilers.SIGHT_STRIP,
			"seed %d: a thing stands within the strip of the park's tile nearest the box (%.1f, nearest %.1f)"
			% [seed_value, near, nearest_tile])
	t.check(not _her_line(tree, route).is_empty(), "seed %d: the tree grows a branch to the second park" % seed_value)
	var walked := _net_along_her_line(tree, route, spoilers)
	var net: float = walked[0]
	t.check(net <= 0.0, ("seed %d: walking her line past the spoiled park ends with the meter no higher "
			+ "than it began (net %.2f points)") % [seed_value, net])
	return 1 if near <= nearest_tile + DawnSpoilers.SIGHT_STRIP else 0

## What walking the day's line to the second park nets the meter from `spoilers` alone: `[points of a
## hundred, seconds within a field's reach]`. The line is the cells of the tree's first route to the
## second park; the net is counted over the stretch within the reach of any spoiler.
func _net_along_her_line(tree: RouteTree, route: TutorialRoute,
		spoilers: Array[EventPlan]) -> Array[float]:
	return _net_along(_her_line(tree, route), spoilers)

## What walking `points` in turn at `Tuning.WALK_SPEED` nets the meter from `spoilers`: `[points, seconds
## within a field's reach]`.
func _net_along(points: Array[Vector2], spoilers: Array[EventPlan]) -> Array[float]:
	var net := 0.0
	var seconds := 0.0
	for i in range(1, points.size()):
		var from := points[i - 1]
		var steps := maxi(1, ceili(from.distance_to(points[i]) / STEP))
		for s in steps:
			var where := from.lerp(points[i], (float(s) + 0.5) / float(steps))
			var rate := 0.0
			var exposed := false
			for plan in spoilers:
				var emitted := plan.row().emission_at(where - plan.placed_at())
				rate += emitted
				exposed = exposed or where.distance_to(plan.placed_at()) <= plan.row().heard_within()
			if exposed:
				var dt := from.distance_to(points[i]) / float(steps) / Tuning.WALK_SPEED
				net += (rate - Tuning.EXCITEMENT_DECAY_WALKING) * dt
				seconds += dt
	return [net, seconds]

## What walking from the middle of the park junction's box straight into the park's corner and four tiles
## into its lawn nets the meter from `spoilers` alone, in points, counted as the line's is
## (`_net_along`): what the line does not ask of her.
func _net_into_the_corner(map: CityMap, route: TutorialRoute, box: Array[Vector2i],
		spoilers: Array[EventPlan]) -> float:
	var middle := Vector2.ZERO
	for tile in box:
		middle += map.tile_to_world(tile)
	middle /= float(box.size())
	var lawn := map.tile_rect_to_world(route.remembered_park()).get_center()
	var corner := middle + (lawn - middle).normalized() * (middle.distance_to(lawn) - 4.0 * Tuning.TILE_SIZE)
	var points: Array[Vector2] = [middle, corner]
	return _net_along(points, spoilers)[0]

## The centres of the cells of the tree's first route to `route`'s park, from the doorstep out.
func _her_line(tree: RouteTree, route: TutorialRoute) -> Array[Vector2]:
	var points: Array[Vector2] = []
	for branch in tree.branches():
		if branch.area != route.park_block() or branch.routes.is_empty():
			continue
		var cells: Array = branch.routes[0]
		for i in range(cells.size() - 1, -1, -1):
			points.append(tree.cell_centre(cells[i]))
		break
	return points
