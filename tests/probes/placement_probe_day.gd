class_name PlacementProbeDay
extends RefCounted
## **One day of one city planned as the game plans it, for the two placement probes**
## (`placement_rows.gd`, `placement_view_mix.gd`): the one place under `tests/probes/` that
## holds the planning block they share. A helper, not a probe: nothing here prints, and the
## runner loads only `test_*.gd`.
##
## `prepared()` makes the city `BASE + i * STEP` and plans its day's closures, holds, region
## wall and seals (`City.start_day()`, `DayPlanner._plan_a_day()`), the seals and the wall's
## bodies stood as the day's standing. `placements()` then plans the dawn with the day's
## guarded-band roadblock row through `EventCatalogue.heated()` as `DayPlanner` hands
## it, and refreshes the street trees (`City.refresh_street_trees()`) once the dawn has placed,
## where the game refreshes them (`DayDirector`, after `EventManager.start_day()`).
##
## **The dawn is planned at heat 0, a run with no resistance progress**: every baseline reading
## of the placement (`docs/evidence/minty-quail-baseline-2026-11-09/`) was taken at that heat,
## so a later reading compares with it count for count. At level 0 `heated()` returns the row
## itself. A reading at another heat is a reading of its own beside this one, as
## `downy_llama_route_roadblocks.gd` runs heats 0 and 4. The tree refresh only shows or hides
## tree pictures and cannot move a count. The dawn gets `GameDawn`'s default calm areas, where
## the game sets aside the day's narrow task spot (day 9's door, day 12's swing park, day 14's
## station door), as the baseline's probes do.

const BASE := 90210
const STEP := 31
const CITY_SCENE := preload("res://scenes/world/city.tscn")
## The seed the city's run starts from: fixed, so every machine measures the same run.
const RUN_SEED := 2
## The resistance progress, and so the heat, every placement reading is taken at.
const HEAT := 0

var map: CityMap
var city: City
var _tree: RouteTree
var _spec: DaySpec
var corridor: Corridor
var _doors := PackedVector2Array()
var _seals: Array[EventPlan] = []
var _falls: FallPlaces
var _closures: Array[RoadClosure] = []
var _standing: Array[EventPlan] = []
var _door_plans: Array[EventPlan] = []
var _sites: Array[MastSites.Site] = []
var _day := 0
var _i := 0
var _with_route := false
var _uses_parks := false
var _used: Array[Vector2i] = []
var _route: TutorialRoute = null
var _calm: CalmAreas = null

var _boundary := {}
var _wall_plans: Array[EventPlan] = []

## Day `day` of the `i`th city, planned up to the dawn. `tag` names the probe whose streams the
## closures and the seals draw from, `parent` is where the city stands while it is asked: the
## caller frees `city` when it is done with the day.
##
## **`with_route`** hands the day its tutorial route as the game does (`TutorialWalks.route_for()` of the
## day's spec, null on a day that walks none): the route tree grown with it, the seals planned with
## it, the dawn handed it and, on a day whose route remembers a park, that park settled in and spent
## first (`CityMap.set_spent_calm()`), so the lessons, the named mouth and the route's seals stand as
## they do in play. Without it the day is planned as the baseline probes plan it, with none.
##
## **`uses_parks`** has every second calm area of the day settled in and spent already (`used()`), so the spoilers and the
## units stand things in them, as they do late in an act.
static func prepared(day: int, i: int, tag: String, parent: Node,
		with_route := false, uses_parks := false) -> PlacementProbeDay:
	var the_day := PlacementProbeDay.new()
	the_day._day = day
	the_day._i = i
	the_day._with_route = with_route
	the_day._uses_parks = uses_parks
	the_day._prepare(tag, parent)
	return the_day

## The calm areas she has settled in, in the map's order (`uses_parks`).
func used() -> Array[Vector2i]:
	return _used

## The streets closed for the day.
func closures() -> Array[RoadClosure]:
	return _closures

## The walls that could fall into a street that day, and which of them did.
func falls() -> FallPlaces:
	return _falls

## The day's seals.
func seals() -> Array[EventPlan]:
	return _seals

## The route tree the day was planned on.
func tree() -> RouteTree:
	return _tree

func _prepare(tag: String, parent: Node) -> void:
	map = CityGenerator.generate(BASE + _i * STEP, Lattices.game())
	city = RunCity.new_city(CITY_SCENE)
	parent.add_child(city)
	RunCity.build(city, RunCity.started_run(RUN_SEED), map)
	# The run's mast sites, worked out once on the city as built, as the game does.
	_sites = MastSites.compute(Shipped.rows(), map)
	_spec = DaySpec.for_day(_day)
	var first_parks: Array[Vector2i] = []
	if _with_route:
		var walks := TutorialWalks.on(map)
		_route = walks.route_for(_spec.tutorial_walk())
		var first := walks.route_for(DaySpec.TutorialWalk.FIRST)
		if _route != null and _spec.tutorial_walk() == DaySpec.TutorialWalk.SECOND and first != null:
			first_parks.append(first.park_block())
			map.set_spent_calm(first_parks)
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), _day)
	map.repaint(state)
	if _uses_parks:
		var calm := map.calm_blocks_now()
		for number in range(0, calm.size(), 2):
			_used.append(calm[number])
		map.set_spent_calm(_used)
		map.repaint(state)
	_tree = RouteTree.for_day(map, _day, _route)
	# The day's own closures, holds, region wall and seals, planned as the game plans them
	# (`City.start_day()`, `DayPlanner._plan_a_day()`), so the seals and the wall's bodies
	# stand as the day's standing and hold their locations.
	var region_plan := RegionPlanner.plan_day(Shipped.rows(), map, _spec, _tree, city.fronts().house_doors())
	var closure_rng := RandomNumberGenerator.new()
	closure_rng.seed = hash("%s closures:%d:%d" % [tag, _i, _day])
	var closures := ClosurePlanner.plan_day(Shipped.rows(), map, _spec, closure_rng,
			_tree, region_plan)
	map.close_streets(closures, city._roads_dug_up(closures))
	_closures = closures
	map.clear_day_holds()
	for closure: RoadClosure in closures:
		map.hold_segment(closure.street_key(), HeldStreets.Why.CLOSURE)
	for segment: StreetNetwork.Segment in region_plan.wall_segments():
		map.hold_segment(segment.key(), HeldStreets.Why.WALL)
	for segment: StreetNetwork.Segment in region_plan.door_segments():
		map.hold_segment(segment.key(), HeldStreets.Why.DOOR)
	for segment: StreetNetwork.Segment in map.street_network().around_blocks(
			Rect2i(map.home_block_coordinate(), Vector2i.ONE)):
		map.hold_segment(segment.key(), HeldStreets.Why.HOME)
	var boundary := _boundary
	for segment in region_plan.wall_segments():
		boundary[segment.key()] = true
	for segment in region_plan.door_segments():
		boundary[segment.key()] = true
	for rect in region_plan.walled_alleys():
		boundary[rect.position] = true
	var seal_rng := RandomNumberGenerator.new()
	seal_rng.seed = hash("%s seals:%d:%d" % [tag, _i, _day])
	_falls = city.fronts().falls()
	_seals = SealPlanner.plan_day(Shipped.rows(), map, _spec, _tree, seal_rng,
			boundary, map.held_streets(), _route, region_plan.door_plans(), region_plan.wall_plans(),
			city.fronts().upper_windows(), city.fronts().house_doors(), null, _falls)
	if _uses_parks:
		_calm = CalmAreas.of(map, _used, _day, ResistanceDirector.target_ground(map, _day, region_plan))
	elif _route != null and not first_parks.is_empty():
		_calm = CalmAreas.of(map, first_parks, _day,
				ResistanceDirector.target_ground(map, _day, region_plan))
	for seal in _seals:
		seal.stand_as_a_seal()
	for body in region_plan.door_plans():
		_doors.append(body.placed_at())
		_door_plans.append(body)
	_standing.append_array(_seals)
	_standing.append_array(region_plan.wall_plans())
	for body in region_plan.wall_plans():
		body.stand_in_the_wall()
		_wall_plans.append(body)
	corridor = Corridor.of(_tree)

## The streets and alleys of the region's boundary, which carry no seal.
func boundary() -> Dictionary:
	return _boundary

## The region wall's bodies.
func wall_plans() -> Array[EventPlan]:
	return _wall_plans

## The region wall's doors: each door's huts and booms, which the day stands beside its dawn.
func door_plans() -> Array[EventPlan]:
	return _door_plans

## Where the bodies of the region wall's doors stand.
func doors() -> PackedVector2Array:
	return _doors

## The tutorial route the day was planned with, or null.
func tutorial_route() -> TutorialRoute:
	return _route

## What stands for the day before the dawn places anything: the seals and the region wall's bodies.
func standing() -> Array[EventPlan]:
	return _standing.duplicate()

## The dawn's placements, planned on the stream both probes use (`placement_view_mix:i:day`),
## the street trees refreshed once it has placed.
func placements() -> Array[EventPlan]:
	var dawn := _planned(false)
	city.refresh_street_trees()
	return dawn.events().placements()

## **The same placements, every unit's draw worked out ahead a step a call and then taken**: the
## dawn left undrawn as the game leaves it, the units' draws begun in an order of `order_seed` and
## each worked on one step per call of `UnitDraw.work_ahead_towards()` (`spent` answers true after
## every step and calls `after_a_step`, where valid, with the count of steps taken so far), then
## the units taken in another order of the seed, each drawn (`UnitDraw.draw()`) so its kept draw is
## used where it still reads what it read. Answers the placements as the dawn then holds them, and
## leaves `steps` (how many were taken) and `worked_ahead` (how many draws were worked out when
## their turn came).
func placements_worked_ahead(order_seed: int, after_a_step := Callable()) -> Array[EventPlan]:
	var dawn := _planned(true)
	var draw := dawn.unit_draw()
	steps = 0
	worked_ahead = 0
	if draw:
		var units := draw.units().undrawn_within(Vector2.ZERO, INF)
		var rng := RandomNumberGenerator.new()
		rng.seed = order_seed
		var one_step := func() -> bool:
			steps += 1
			if after_a_step.is_valid():
				after_a_step.call(steps)
			return true
		for unit in _in_another_order(units, rng):
			while draw.work_ahead_towards(unit, one_step):
				pass
		for unit in _in_another_order(units, rng):
			if draw.is_worked_out(unit):
				worked_ahead += 1
			dawn.events().add_all(draw.draw(unit))
	city.refresh_street_trees()
	return dawn.events().placements()

## The steps `placements_worked_ahead()` took and the draws it found worked out at their turn.
var steps := 0
var worked_ahead := 0

## `units` shuffled on `rng`.
static func _in_another_order(units: Array[PlacementUnit],
		rng: RandomNumberGenerator) -> Array[PlacementUnit]:
	var shuffled: Array[PlacementUnit] = units.duplicate()
	for i in range(shuffled.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var kept: PlacementUnit = shuffled[i]
		shuffled[i] = shuffled[j]
		shuffled[j] = kept
	return shuffled

func _planned(undrawn: bool) -> DawnContext:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("placement_view_mix:%d:%d" % [_i, _day])
	var guarded := ResistanceSteps.guarded_row_on(_day)
	var beside: EventDef = Shipped.rows().heated(Shipped.rows()
			.by_id(guarded), HEAT) \
			if guarded != "" else null
	var consumed: Array[String] = []
	var dawn := GameDawn.of(_spec, rng, map).masts(_sites).spent(consumed).heat(HEAT).on(_tree) \
			.doors(_doors).standing(_standing).roadblock(beside)
	if _route != null:
		dawn.tutorial(_route)
	if _calm != null:
		dawn.calm(_calm)
	if undrawn:
		dawn.undrawn()
	return dawn.planned()

## What a placement is by, as the fingerprint prints it: its row, tile, point, facing, role and
## route.
func fingerprint_of(plan: EventPlan) -> String:
	var tile := map.world_to_tile(plan.placed_at()) if plan.is_placed() else Vector2i(-1, -1)
	return "%s | tile %s | at %s | facing %s | role %d | path %s" % [plan.row_id(), tile,
			plan.placed_at(), plan.faces(), plan.role(), plan.walks()]
