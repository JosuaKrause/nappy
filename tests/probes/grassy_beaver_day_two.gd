extends RefCounted
## Measurement probe for day 2 planned with its own route (the second walk, handed in as `City` and
## `DayPlanner` hand it): on each city, after she settled in the first park (the park handed to
## `CityMap.set_spent_calm()` and the map repainted), the tree grown with the route, the closures, the
## holds and the seals planned with it, then the dawn's rows on what stands, every unit drawn
## (`GameDawn`), and per city:
##
## - **the first park off the tree**: whether the day's tree no longer grows a branch to it
##   (`CityMap.shut_calm()`);
## - **the route's branch**: whether the tree carries every lesson street of the route, the leg
##   included;
## - **seals and closures on the route or on either street it leaves open**: none should stand;
## - **the rows on the route**: the dawn's rows standing on a lesson street of the route and on the
##   two left-open streets, by row (day 2's table has two, each of which should stand on its street),
##   and the lesson streets whose both sidewalks the day's bodies shut (none should be);
## - **the slots**: how many slots the route's layout has, how many of them have their row standing on
##   their street, and which do not;
## - **the crash at the bend**: the mouths the route names a picture for, and how many of them the
##   day's seals stand it on, the rest taking a rolled soft pair (`SealPlanner.named_mouth_notes()`);
##   and every arm at the far junctions of the streets the route leaves open sealed at its mouth.
##
## Not a suite: it prints rather than asserts. Run by name:
##
##     tools/test.sh probes/grassy_beaver_day_two.gd      (prints DAY_TWO lines)

const FIRST_SEED := 1
const LAST_SEED := 30
const DAY := 2

var _cities := 0
var _no_route := 0
var _first_park_off_the_tree := 0
var _walk_off_the_tree := 0
var _on_the_walk := 0
var _rows_on_the_walk := {}
var _shut_lesson_streets := 0
var _slots := 0
var _slots_stood := 0
var _slots_missing: Array[String] = []
var _named := 0
var _named_stood := 0
var _named_refused: Array[String] = []

func run(t: TestRunner) -> void:
	var spec := DaySpec.for_day(DAY)
	for seed_value in range(FIRST_SEED, LAST_SEED + 1):
		_measure(seed_value, spec)
	print("DAY_TWO seeds %d-%d | cities with a route %d, none %d | first park off the tree %d"
			% [FIRST_SEED, LAST_SEED, _cities, _no_route, _first_park_off_the_tree])
	print("DAY_TWO lesson streets off the tree %d | seals or closures on the route or the open streets %d"
			% [_walk_off_the_tree, _on_the_walk])
	print("DAY_TWO rows on the route and the open streets %s | lesson streets shut %d | slots %d, stood %d"
			% [_rows_on_the_walk, _shut_lesson_streets, _slots, _slots_stood])
	print("DAY_TWO named mouths %d, the crash stands on %d" % [_named, _named_stood])
	for line in _slots_missing:
		print("DAY_TWO slot not stood ", line)
	for line in _named_refused:
		print("DAY_TWO named mouth refused ", line)
	t.check(true, "a probe asserts nothing")

func _measure(seed_value: int, spec: DaySpec) -> void:
	var map := CityGenerator.generate(seed_value, Lattices.game())
	var first := TutorialWalks.on(map).route_for(DaySpec.TutorialWalk.FIRST)
	var route := TutorialWalks.on(map).route_for(DaySpec.TutorialWalk.SECOND)
	if first == null or route == null:
		_no_route += 1
		return
	_cities += 1
	var spent: Array[Vector2i] = [first.park_block()]
	map.set_spent_calm(spent)
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), DAY)
	map.repaint(state)
	if map.shut_calm().has(first.park_block()):
		_first_park_off_the_tree += 1
	var tree := RouteTree.for_day(map, DAY, route)
	var kept := {}
	for segment in route.lesson_streets():
		kept[segment.key()] = true
		if not tree.is_on_the_tree(segment.key()):
			_walk_off_the_tree += 1
	for segment in map.street_network().segments():
		if route.leaves_open(segment):
			kept[segment.key()] = true
	_slots += route.lesson_slots().size()
	var region_plan := RegionPlanner.plan_day(Shipped.rows(), map, spec, tree)
	var closures := ClosurePlanner.plan_day(Shipped.rows(), map, spec, _rng(map, "closures"), tree,
			region_plan)
	for closure in closures:
		if kept.has(closure.street_key()):
			_on_the_walk += 1
	map.close_streets(closures)
	map.clear_day_holds()
	for closure in closures:
		map.hold_segment(closure.street_key(), HeldStreets.Why.CLOSURE)
	if spec.keeps_the_home_streets_clear():
		for segment in map.street_network().around_blocks(
				Rect2i(map.home_block_coordinate(), Vector2i.ONE)):
			map.hold_segment(segment.key(), HeldStreets.Why.HOME)
	var seals := SealPlanner.plan_day(Shipped.rows(), map, spec, tree, _rng(map, "seals"), {},
			map.held_streets(), route)
	for seal in seals:
		seal.stand_as_a_seal()
	for segment_key: Vector3i in _streets_of(map, seals):
		if kept.has(segment_key):
			_on_the_walk += 1
	var settled: Array[Vector2i] = [first.park_block()]
	var target := ResistanceDirector.target_ground(map, DAY, region_plan)
	var rows := GameDawn.of(spec, _rng(map, "dawn"), map).on(tree).standing(seals) \
			.calm(CalmAreas.of(map, settled, DAY, target)).tutorial(route).plan().placements()
	for plan in rows:
		if not plan.is_placed():
			continue
		var segment := map.street_network().segment_containing(map.world_to_tile(plan.placed_at()))
		if segment != null and kept.has(segment.key()):
			_rows_on_the_walk[plan.row_id()] = int(_rows_on_the_walk.get(plan.row_id(), 0)) + 1
	_measure_the_lessons(map, route, seals, rows, seed_value)
	var everything: Array[EventPlan] = []
	everything.append_array(seals)
	everything.append_array(rows)
	var ground := WalkGround.new(map)
	var shut := 0
	for segment in route.lesson_streets():
		if _both_sidewalks_shut(map, ground, segment, everything):
			shut += 1
	_shut_lesson_streets += shut
	print("DAY_TWO seed %d | off the tree %d | rows on the route %d | lesson streets shut %d"
			% [seed_value, _walk_off_the_tree, _rows_on_the_walk.size(), shut])

## Whether each slot's row stands on its street and the named mouths carry their picture.
func _measure_the_lessons(map: CityMap, route: TutorialRoute, seals: Array[EventPlan],
		rows: Array[EventPlan], seed_value: int) -> void:
	var streets := route.lesson_streets()
	for slot in route.lesson_slots():
		var stood := false
		for plan in rows:
			if not plan.is_placed() or plan.row_id() != slot.row_id():
				continue
			if streets[slot.street()].tile_rect().has_point(map.world_to_tile(plan.placed_at())):
				stood = true
		if stood:
			_slots_stood += 1
		else:
			_slots_missing.append("seed %d: %s on street %d" % [seed_value, slot.row_id(), slot.street()])
	var refused := SealPlanner.named_mouth_notes(map, seals, route, DAY)
	_named += route.named_mouths().size()
	_named_stood += route.named_mouths().size() - refused.size()
	for line in refused:
		_named_refused.append("seed %d: %s" % [seed_value, line])

## Whether neither sidewalk of `street` can be walked junction to junction past the bodies of
## `plans` and the closed ground (`RouteSidewalkRule.closes_a_walked_sidewalk_band()`).
static func _both_sidewalks_shut(map: CityMap, ground: WalkGround, street: StreetNetwork.Segment,
		plans: Array[EventPlan]) -> bool:
	var rect := street.tile_rect()
	var bodies: Array[ShutGround] = []
	var near := map.tile_rect_to_world(rect).grow(Tuning.PLAYER_BODY_RADIUS)
	for plan in plans:
		if not plan.is_placed() or plan.row().moves():
			continue
		for solid in ground.held_by(plan):
			if not solid.reaches(near, 0.0):
				continue
			bodies.append(ShutGround.discs(solid.discs()))
	for band in Lattices.game().sidewalk_bands(rect, street.horizontal):
		if not RouteSidewalkRule.closes_a_walked_sidewalk_band(map, band, street.horizontal,
				bodies):
			return false
	return true

static func _rng(map: CityMap, stream: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s:%d:%d" % [stream, map.city_seed(), DAY])
	return rng

## The streets the plans stand on, by segment key; an alley mouth stands on none.
static func _streets_of(map: CityMap, plans: Array[EventPlan]) -> Dictionary:
	var found := {}
	for plan in plans:
		var segment := map.street_network().segment_containing(map.world_to_tile(plan.placed_at()))
		if segment:
			found[segment.key()] = true
	return found
