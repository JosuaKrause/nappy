extends RefCounted
## Measurement probe for the spoiled remembered park in sight of day 2's line (`DawnSpoilers`' one
## thing more, `DawnContext.seen_from()`): on each of the city suites' seeds day 2 is planned after she
## settled in the first park, the spoilers of that park stood with the sight spoiler and again without it
## (the context handed no tutorial route), and she is walked along the day's line to the second park
## with the camera as in play (`TutorialWalkRig.FollowCamera`). Per city and in all:
##
## - **the first tile at which a spoiler's picture is wholly in view** (its `EventFootprints` rectangle
##   inside the view of `Tuning.VIEW_HALF_EXTENT` about where the camera draws from), with the sight
##   spoiler and without it, and how far along the line from the middle of the park junction's box that
##   is, in tiles (negative before it);
## - **the cities where a spoiler is wholly in view from each corner square of the box**, the camera
##   centred on the square;
## - **the points netted along the line**, and walking from the box into the park's corner, by a lone
##   spoiler of each row of the spoilers' pool standing where the sight spoiler stands.
##
## **Limit**: "wholly in view" is the whole view rectangle, under the HUD's meter panel too, so a
## spoiler counted in view a few tiles before the box can be partly under the meters then (the
## seed-5165 still); the figures are an upper bound for a remembered park below and left of the box.
##
## Not a suite: it prints rather than asserts. Run by name:
##
##     tools/test.sh probes/merry_lark_park_junction_sight.gd     (prints SIGHT lines)

const TutorialWalkRig := preload("res://tests/tutorial_walk_rig.gd")

const DAY := 2
const STEP := 0.1

var _first_with: Array[float] = []
var _first_without: Array[float] = []
var _seen_with := 0
var _seen_without := 0
var _cities := 0
var _corner_views := [0, 0, 0, 0]
var _net_line := {}
var _net_corner := {}

func run(t: TestRunner) -> void:
	for seed_value in TutorialWalkRig.seeds():
		_measure(t, seed_value)
	print("SIGHT %d cities | a spoiler wholly in view along the line: with the sight spoiler %d, without %d"
			% [_cities, _seen_with, _seen_without])
	print("SIGHT along the line from the box's middle (tiles, first wholly in view) | with: %s | without: %s"
			% [_spread(_first_with), _spread(_first_without)])
	print("SIGHT cities where one is wholly in view from the box's corner squares (NW NE SW SE): %s"
			% [_corner_views])
	for id: String in _net_line:
		print("SIGHT net points by a lone %s where the sight spoiler stands | along the line %s | into the corner %s"
				% [id, _spread(_net_line[id]), _spread(_net_corner[id])])
	t.check(true, "a probe asserts nothing")

func _measure(t: TestRunner, seed_value: int) -> void:
	var map := CityGenerator.generate(seed_value, Lattices.game())
	var walks := TutorialWalks.on(map)
	var first := walks.route_for(DaySpec.TutorialWalk.FIRST)
	var route := walks.route_for(DaySpec.TutorialWalk.SECOND)
	if first == null or route == null:
		return
	_cities += 1
	var used: Array[Vector2i] = [first.park_block()]
	map.set_spent_calm(used)
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), DAY)
	map.repaint(state)
	var tree := RouteTree.for_day(map, DAY, route)
	var with_it := _spoiled(map, tree, route, used, seed_value)
	var without_it := _spoiled(map, tree, null, used, seed_value)
	var box := with_it.seen_from(first.park_block())
	var lot := with_it.calm().ground_of(first.park_block())
	var spoilers := _in(with_it, lot)
	var middle := Vector2.ZERO
	for tile in box:
		middle += map.tile_to_world(tile)
	middle /= float(box.size())
	var line := _her_line(tree, route)
	var a := _first_in_view(t, line, _in(with_it, lot), middle)
	var b := _first_in_view(t, line, _in(without_it, lot), middle)
	_seen_with += 1 if a < INF else 0
	_seen_without += 1 if b < INF else 0
	if a < INF:
		_first_with.append(a)
	if b < INF:
		_first_without.append(b)
	var corners := _box_corners(map, box)
	for i in 4:
		if _wholly_in_view(corners[i], spoilers):
			_corner_views[i] += 1
	var extra := _nearest_to(spoilers, middle)
	var pool := DawnSpoilers._things_to_put_in_a_park(Shipped.rows(), DAY, lot)
	for def in pool:
		var lone: Array[EventPlan] = [EventPlan.new(def, extra.placed_at())]
		var along := _net(line, lone)
		var lawn := map.tile_rect_to_world(route.remembered_park()).get_center()
		var corner := middle + (lawn - middle).normalized() * (middle.distance_to(lawn) - 4.0 * Tuning.TILE_SIZE)
		var into := _net([middle, corner] as Array[Vector2], lone)
		if not _net_line.has(def.id()):
			_net_line[def.id()] = [] as Array[float]
			_net_corner[def.id()] = [] as Array[float]
		(_net_line[def.id()] as Array[float]).append(along)
		(_net_corner[def.id()] as Array[float]).append(into)

func _spoiled(map: CityMap, tree: RouteTree, route: TutorialRoute, used: Array[Vector2i],
		seed_value: int) -> DawnContext:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("sight:%d" % seed_value)
	var dawn := GameDawn.of(DaySpec.for_day(DAY), rng, map).on(tree) \
			.calm(CalmAreas.of(map, used, DAY)).tutorial(route).context()
	DawnSpoilers.new().run(dawn)
	return dawn

func _in(dawn: DawnContext, lot: Rect2) -> Array[EventPlan]:
	var found: Array[EventPlan] = []
	for plan in dawn.events().placements():
		if plan.spoils(lot):
			found.append(plan)
	return found

## The spoiler of `plans` standing nearest `at`.
func _nearest_to(plans: Array[EventPlan], at: Vector2) -> EventPlan:
	var best: EventPlan = null
	for plan in plans:
		if best == null or plan.placed_at().distance_to(at) < best.placed_at().distance_to(at):
			best = plan
	return best

## The four corner squares of the box, as world points: NW, NE, SW, SE.
func _box_corners(map: CityMap, box: Array[Vector2i]) -> Array[Vector2]:
	var low := box[0]
	var high := box[0]
	for tile in box:
		low = Vector2i(mini(low.x, tile.x), mini(low.y, tile.y))
		high = Vector2i(maxi(high.x, tile.x), maxi(high.y, tile.y))
	return [map.tile_to_world(low), map.tile_to_world(Vector2i(high.x, low.y)),
			map.tile_to_world(Vector2i(low.x, high.y)), map.tile_to_world(high)]

## Whether a picture of `plans` lies wholly inside the view drawn from `centre`.
func _wholly_in_view(centre: Vector2, plans: Array[EventPlan]) -> bool:
	var view := Rect2(centre - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0)
	for plan in plans:
		var picture := EventFootprints.footprint_of(plan.row())
		picture.position += plan.placed_at()
		if view.encloses(picture):
			return true
	return false

## How far along the line from the box's `middle`, in tiles, she is when a picture of `plans` is first
## wholly in view of the camera as in play; INF where none is on the whole way.
func _first_in_view(t: TestRunner, line: Array[Vector2], plans: Array[EventPlan], middle: Vector2) -> float:
	if line.size() < 2 or plans.is_empty():
		return INF
	var player := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	camera.enabled = false
	player.add_child(camera)
	var follow := TutorialWalkRig.FollowCamera.new(camera, TutorialWalkRig.AS_IN_PLAY,
			TutorialWalkRig._smoothing_speed())
	t.add_child(player)
	player.set_physics_process(false)
	player.global_position = line[0]
	var found := INF
	var walked := 0.0
	for i in range(1, line.size()):
		while found == INF and player.global_position.distance_to(line[i]) > 1.0:
			var toward := line[i] - player.global_position
			var stride := minf(toward.length(), Tuning.WALK_SPEED * STEP)
			follow.carry(player, toward.normalized(), stride, STEP)
			walked += stride
			if _wholly_in_view(Stroller.view_centre_of(player), plans):
				var behind := player.global_position.distance_to(middle) / float(Tuning.TILE_SIZE)
				found = behind * (-1.0 if _before_the_middle(line, i, middle) else 1.0)
		if found != INF:
			break
	player.free()
	return found

## Whether the line has not yet reached `middle` at its cell `index`: the nearest cell of the line to
## the middle is after it.
func _before_the_middle(line: Array[Vector2], index: int, middle: Vector2) -> bool:
	var nearest := 0
	for i in line.size():
		if line[i].distance_to(middle) < line[nearest].distance_to(middle):
			nearest = i
	return index <= nearest

## What walking `points` at `Tuning.WALK_SPEED` nets the meter from `plans`: the rate each charges where
## she stands (`EventDef.emission_at()`) less the walking decay, over the stretch within any one's reach.
func _net(points: Array[Vector2], plans: Array[EventPlan]) -> float:
	var net := 0.0
	for i in range(1, points.size()):
		var from := points[i - 1]
		var steps := maxi(1, ceili(from.distance_to(points[i]) / 8.0))
		for s in steps:
			var where := from.lerp(points[i], (float(s) + 0.5) / float(steps))
			var rate := 0.0
			var exposed := false
			for plan in plans:
				rate += plan.row().emission_at(where - plan.placed_at())
				exposed = exposed or where.distance_to(plan.placed_at()) <= plan.row().heard_within()
			if exposed:
				net += (rate - Tuning.EXCITEMENT_DECAY_WALKING) \
						* from.distance_to(points[i]) / float(steps) / Tuning.WALK_SPEED
	return net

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

## min / median / max of `values`, and how many there are.
func _spread(values: Array[float]) -> String:
	if values.is_empty():
		return "none"
	var sorted := values.duplicate()
	sorted.sort()
	return "n %d | min %.1f | median %.1f | max %.1f" % [sorted.size(), sorted[0],
			sorted[sorted.size() / 2], sorted[sorted.size() - 1]]
