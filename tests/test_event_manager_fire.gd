extends RefCounted
## EventManager over a generated map: the fire, and a walk down the day's own routes.
##
## `tests/test_event_manager.gd` is the manager's wiring over a day; this suite is what a walking
## player adds, the fire sited on her way, the engine sent to it and the day's fire lit at dusk. They
## are two suites because the walks take a real tick each and together they outran the two minutes
## a suite is allowed.
##
## **Why these cases plan a day on a generated map.** The fire is sited from where she actually
## walks, on the tree of the day's routes, ahead on her branch and off screen, and the engine it
## calls is sent down the fire's own street: each is a guarantee spanning the dawn's plan, the
## director's siting, the manager's streaming and the street network, which a map of a few drawn
## streets or a stand-in for any of them would not hold. The manager stands on the map and the
## streets of the seed's generated city, with no city built round it. Two cases plan no day, and hand
## the manager the fire as a recipe's one row: the covered-corner case stands it on the arterial
## sidewalk the generated map has and asks only that the fire there is not sighted, and the three
## cases of where the engine is created stand it on drawn streets (`StreetMap.full()`), where the case
## chooses the streets round it: beside a plain carriageway, and beside a box a precinct crosses the
## fire's street in, and on a precinct itself.

const Rig := preload("res://tests/event_manager_rig.gd")
## The bus script, so a recording bus of the suite's own is the class a builder takes.
const _BUS := preload("res://src/autoload/event_bus.gd")

var _stage: Rig.Stage

## Moves her down the route a walking test sets it, on its own physics tick, before the city's
## (it is added to the tree first), so the manager's tick sees her where this tick put her.
var _walker_node: Rig.Walker
## Her, in a case that stands her somewhere rather than walking her (`_engine_of_a_fire_at()`).
var _her: Stroller

func run(t: TestRunner) -> void:
	await PhysicsTicks.settle(t)
	# Every test builds a stage and a run of its own, so none leans on what an earlier one left
	# behind: the scars a fire writes, the streaming radius, the day a test started.
	var tests: Array[Callable] = [
		_test_the_fire_under_a_covered_corner_is_not_sighted,
		_test_the_fire_is_sited_on_the_way_she_is_walking,
		_test_the_fire_burns_where_her_walk_put_it,
		_test_the_fire_she_meets_is_seen_coming,
		_test_a_fire_that_was_never_lit_was_not_spent,
	]
	for test in tests:
		_build_stage(t)
		await test.call(t)
		_teardown()
	# The won day's manager is handed a bus of the suite's own, as `main` hands its builder the
	# game's, so what the fire lit at dusk says is heard there and nowhere else.
	var bus: _BUS = _BUS.new()
	_build_stage(t, bus)
	_test_a_won_day_with_the_fire_unmet_still_burns(t, bus)
	_teardown()
	bus.free()
	_build_stage(t, null, StreetMap.full())
	await _test_the_engine_waits_on_its_road_to_the_fire(t)
	_teardown()
	var precincts: Array[Vector4i] = [Vector4i(1, 8, 2, 3)]
	_build_stage(t, null, StreetMap.full(StreetMap.MAIN_ROAD, precincts))
	await _test_the_engine_does_not_cross_a_precinct(t)
	_teardown()
	var along_the_street: Array[Vector4i] = [Vector4i(0, 3, 7, 9)]
	_build_stage(t, null, StreetMap.full(StreetMap.MAIN_ROAD, along_the_street))
	await _test_the_engine_parks_where_the_road_to_a_precinct_ends(t)
	_teardown()

func _build_stage(t: TestRunner, bus: _BUS = null, on: CityMap = null) -> void:
	_walker_node = Rig.Walker.new()
	t.add_child(_walker_node)
	_stage = Rig.build_stage(t, bus, on)

## **A day 3 she wins with the fire never in the world still burns.** *"I agree with the fire fix"*
## (PLAYTEST-121). The row's only day is day 3 and it is spent where it enters the world, so a day
## she wins while every siting waited would leave the run with no fire, no scar and no shell — and
## the shell is what the city remembering day 3 is made of. It is lit at the end of the day instead,
## off her path, by the same acceptance rules.
##
## Nothing walks here, which is the case: a day nobody walked far enough into for a siting to be due
## is the cheapest way to produce exactly the state this is for.
##
## **And the page hears it was lit unmet**, once, on the bus the manager was handed
## (`event_lit_unmet`, which `VisitCounter` counts as `fire-unmet`).
func _test_a_won_day_with_the_fire_unmet_still_burns(t: TestRunner, bus: _BUS) -> void:
	var lit_unmet: Array[String] = []
	bus.event_lit_unmet.connect(func(id: String) -> void: lit_unmet.append(id))
	var day := Tuning.RUN_TAUGHT_DAY
	_start(day)
	var plan := _fire_plan()
	t.check(plan != null and not plan.is_placed() and not plan.has_been_in_the_world(),
			"the day ends with the fire owed, planned and never in the world")
	if not plan:
		return
	var doorstep := _stage.map().doorstep_world_position()
	t.check(_stage.events().light_what_she_never_met(doorstep),
			"the end of a won day lights it")
	t.check(plan.is_placed() and plan.has_been_in_the_world(),
			"and it has been in the world, which is what records what a fire does to a run")
	var told: Array[String] = ["burning_building"]
	t.check(lit_unmet == told,
			"and it is told on the manager's bus as lit unmet, once, by its row (%s)" % [lit_unmet])
	t.check(plan.placed_at().distance_to(doorstep)
			>= WalkSiting.DUSK_CLEAR_OF_HER,
			("it is lit %.0fpx from where she finished, past the %.0fpx streaming band, so it is "
			% [plan.placed_at().distance_to(doorstep),
			WalkSiting.DUSK_CLEAR_OF_HER]) + "nowhere she could have seen it happen")
	var scar_here := false
	for scar in _stage.run().attempt_spend().scars():
		scar_here = scar_here or (String(scar["id"]) == "burnt_shell"
				and Vector2(scar["position"]).distance_to(plan.placed_at()) < 1.0)
	t.check(scar_here, "and the shell the run keeps is standing where it burned")
	var still_alight := false
	for instance in _stage.events().instances():
		still_alight = still_alight or instance.row_id() == "burning_building"
	t.check(not still_alight,
			"and nothing is left burning in a day that is over")

	# A second call on the same day has nothing left to light: the one-shot is spent.
	t.check(not _stage.events().light_what_she_never_met(doorstep),
			"a run gets exactly one fire, however many times the day ends")
	t.check(lit_unmet == told, "and nothing more is told of it (%s)" % [lit_unmet])

func _teardown() -> void:
	_stage.free_events()
	_walker_node.free()

func _start(day: int) -> void:
	Rig.start(_stage, day)

# ------------------------------------------- the fire is on her way (M179) ---
# *"the fire should come first and be on your way guaranteed (a dynamic event dependent on the
# route you chose that day)"* (PLAYTEST-117). Day 3's fire carries
# `EventDef.is_sited_from_her_walk()`, so the day budgets it with no position and
# `EventDirector.site_what_is_on_her_way()` puts it on a building face ahead of her once her
# heading for the day is clear.
#
# **These have to be here rather than in `tests/test_events_fire.gd`.** Everything about the
# siting is a function of where she actually walked, so it needs a real city, a real manager and
# something in the `player` group that moves — the same reason this suite exists at all.

## Long enough for a whole route out to a calm area and back again at walking pace, which is what
## the outbound and return legs of a 210s day are.
const WALK_SECONDS := 240.0

## Seconds of walking since the last `_start`, advanced by `_walk` so a test can say *when*
## something happened without threading a clock through the walking itself.
var _walk_clock := 0.0

## Lets the manager's ticks pass while she walks `route` — a chain of world points — until it runs
## out, `WALK_SECONDS` of walking have gone by, or `until` answers true after a tick. Returns the
## direction she was travelling on the last tick, which is what a caller asking "and then she turned
## round" needs.
##
## From where she already is, so a second call carries on down the same route rather than walking
## her back to its first point — which is what a test that stops at the siting and then keeps going
## needs.
func _walk(t: TestRunner, rig: Stroller, route: PackedVector2Array, until := Callable()) -> Vector2:
	_walker_node.rig = rig
	_walker_node.route = route
	_walker_node.next = Rig.nearest_on(route, rig.global_position)
	while _walker_node.next < route.size() and _walk_clock < WALK_SECONDS:
		await PhysicsTicks.pass_ticks_faster(t, 1, PhysicsTicks.FASTER, Callable(), Rig.WALK_SCALE)
		_walk_clock += Rig.WALK_STEP
		if until.is_valid() and until.call():
			break
	_walker_node.rig = null
	return _walker_node.heading

## **The engine's badge holds still for its second, and the engine is then created on its road, on
## its way to the fire, just out of sight.** *(PLAYTEST-145: "the spawn point follows her but must
## keep making sense. the firetruck needs to stay on the road traveling to the fire"; calm-kestrel,
## inbox #559: "show the warning for x seconds (never longer than 2s) without placing anything then
## place the object immediately off screen ... they jump around wildly"; busy-quail, inbox #569:
## "1s warning should be enough".)* The fire burns against a building beside a carriageway. She walks
## up the sidewalk to it and sees it, which puts the engine's warning up with no engine in the world;
## then she keeps walking on while it runs. Every frame its badge keeps the same offset from her,
## moving only with her; once its second is up the engine is created on the carriageway, in the lane
## of the fire's own street it stops in, up the road from its stop rather than past
## it, level with her or further up rather than between her and the fire, and wholly out of sight — and
## is given the route down to its stop. She comes from each end of the street in turn, so whichever end
## the day sends the engine from, one walk has it behind her and the other ahead.
func _test_the_engine_waits_on_its_road_to_the_fire(t: TestRunner) -> void:
	_stage.events().stream_within(Tuning.EVENT_STREAM_RADIUS)
	var map := _stage.map()
	var lattice := map.lattice()
	# A tile against a building's face, halfway down a block of an ordinary street.
	var tile := Vector2i(lattice.up().start_of(3), lattice.box_rect(Vector2i(3, 3)).end.y + 6)
	var at_the_front := map.tile_to_world(tile)
	var day := Tuning.RUN_TAUGHT_DAY
	for from: Vector2 in [Vector2.UP, Vector2.DOWN]:
		var walking := "walking %s" % ("down to it" if from == Vector2.UP else "up to it")
		var plans: Array[EventPlan] = [
				EventPlan.new(Shipped.rows().by_id("burning_building"), at_the_front)]
		_stage.events().start_recipe(plans, DaySpec.for_day(day), day, at_the_front)
		var plan := plans[0]
		var route := PackedVector2Array()
		for i in range(-20, 21):
			route.append(at_the_front - from * float(i * Tuning.TILE_SIZE))
		var rig := Rig.walker(t, _stage, route[0])
		_walk_clock = 0.0
		await _walk(t, rig, route, func() -> bool: return _stage.events().sees(plan.placed_at()))
		var warning: PendingWarning = null
		for pending in _stage.events().pending_warnings():
			if pending.row().id() == "fire_truck":
				warning = pending
		t.check(warning != null, "%s: she finds the fire, and the engine is warned" % walking)
		if warning:
			await _watch_the_engine_to_its_road(t, rig, route, plan, warning, walking)
		rig.free()
	_stage.events().stream_within(INF)

	# The same place on a straight road, walked a long way up it toward where the engine comes from:
	# the stretch between her and the fire goes out of view behind her long before she stops, and
	# the place stays ahead of her rather than dropping in behind her there.
	var truck := Shipped.rows().by_id("fire_truck")
	var kerb := Vector2.ZERO
	var her := Vector2(Tuning.TILE_SIZE * 1.5, 0.0)
	var behind_her := 0
	for i in int(round(8.0 / Rig.WALK_STEP)):
		her += Vector2.UP * Tuning.WALK_SPEED * Rig.WALK_STEP
		var place := PendingWarning.on_its_route(null, truck, her, RoadToAStop.straight(kerb, Vector2.DOWN, 4000.0))
		if place == Vector2.INF or place.y > her.y:
			behind_her += 1
	t.check(behind_her == 0,
			"walking a long way up its road, the place stays up the road from her (%d frames not)"
			% behind_her)

## **The engine stays on a road**: a precinct up the vertical street 8 paves the box the horizontal
## street 3 crosses it in, so of the two ways along the fire's street one runs over paving. The fire
## stands a tile short of the box, west of it and then east of it, so whichever way the day's coin sends the
## engine first, one of the two has the paving on that side.
func _test_the_engine_does_not_cross_a_precinct(t: TestRunner) -> void:
	var lattice := _stage.map().lattice()
	var sides := {"west of the box": lattice.up().start_of(8) - 2, "east of the box": lattice.up().end_of(8) + 1}
	for side: String in sides:
		var x: int = sides[side]
		var engine := await _engine_of_a_fire_at(t, Vector2i(x, lattice.across().start_of(3)))
		_check_its_way(t, engine, side)
		_her.free()

## **A fire on a pedestrian street has its engine at the end of the road beside it.** A precinct along the
## horizontal street 3; the fire in the middle of its first and of its second block. The engine is sent as near as a
## road goes, keeps off the paving and out of the junction boxes, and parks there, its field over the fire's front.
func _test_the_engine_parks_where_the_road_to_a_precinct_ends(t: TestRunner) -> void:
	var map := _stage.map()
	var lattice := map.lattice()
	for block: int in [7, 8]:
		var named := "in block %d of the precinct" % block
		var front := Vector2i(lattice.up().end_of(block) + 5, lattice.across().start_of(3))
		var engine := await _engine_of_a_fire_at(t, front)
		_check_its_way(t, engine, named)
		var patience := 60 * 12
		while patience > 0 and engine and is_instance_valid(engine) and not engine.has_parked():
			await PhysicsTicks.pass_ticks(t, 10)
			patience -= 10
		_her.free()
		t.check(is_instance_valid(engine) and engine.has_parked(), "%s: the engine parks" % named)
		if not is_instance_valid(engine):
			continue
		var in_a_box := 0
		for share: float in [-1.0, 0.0, 1.0]:
			var offsets := map.corridor_offsets(map.world_to_tile(engine.global_position
					+ engine.facing_now() * engine.row().vehicle_ground().half_length(engine.facing_now().y != 0.0) * share))
			in_a_box += int(offsets.x >= 0 and offsets.y >= 0)
		t.check(in_a_box == 0, "%s: no part of it in a junction box or on a crosswalk" % named)
		var off := engine.global_position.distance_to(map.tile_to_world(front))
		t.check(off <= engine.row().heard_within(), "%s: the fire's front is in its field (%.0fpx)" % [named, off])

## The engine of a fire burning at the front `tile`, with her (`_her`, the caller's to free) standing at it, once
## its badge has run; null where none came.
func _engine_of_a_fire_at(t: TestRunner, tile: Vector2i) -> EventInstance:
	var at_the_front := _stage.map().tile_to_world(tile)
	var day := Tuning.RUN_TAUGHT_DAY
	var plans: Array[EventPlan] = [EventPlan.new(Shipped.rows().by_id("burning_building"), at_the_front)]
	_stage.events().start_recipe(plans, DaySpec.for_day(day), day, at_the_front)
	_her = Rig.walker(t, _stage, at_the_front)
	# A second of badge and a little more, at sixty ticks a second.
	await PhysicsTicks.pass_ticks(t, 90)
	var found: EventInstance = null
	for instance in _stage.events().instances():
		if instance.row_id() == "fire_truck" and not instance.is_gone():
			found = instance
	return found

## `engine` came, and no part of it is over paving anywhere on its way.
func _check_its_way(t: TestRunner, engine: EventInstance, named: String) -> void:
	t.check(engine != null, "%s: she sees the fire and the engine comes" % named)
	if not engine:
		return
	var map := _stage.map()
	var way := engine.walks()
	var paved := 0
	for i in range(1, way.size()):
		var leg := way[i] - way[i - 1]
		# Its nose and its tail lie on the line of a straight leg alone.
		var half := engine.row().vehicle_ground().half_length(leg.y != 0.0) if leg.x == 0.0 or leg.y == 0.0 else 0.0
		var along := -half
		while along <= leg.length() + half:
			var at := way[i - 1] + leg.normalized() * along
			paved += int(not map.is_driveable_at(false, map.world_to_tile(at)))
			along += 4.0
	t.check(paved == 0, "%s: and no part of it drives over paving (%s, %d)" % [named, way, paved])

## Walks her on under `warning`'s badge and checks the badge, and the engine it ends in, against
## what `_test_the_engine_waits_on_its_road_to_the_fire` states. `walking` names the walk in each line.
func _watch_the_engine_to_its_road(t: TestRunner, rig: Stroller, route: PackedVector2Array,
		plan: EventPlan, warning: PendingWarning, walking: String) -> void:
	t.check(warning.seconds_left() <= Tuning.WARNING_ALONE_MAX,
			"%s: its badge is up alone for at most a second" % walking)
	var offset := warning.points_at() - rig.global_position
	var looked := [0]
	var jumped := [0]
	var her_at := [rig.global_position]
	var watch := func() -> bool:
		her_at[0] = rig.global_position
		if not _stage.events().pending_warnings().has(warning):
			return true
		looked[0] += 1
		if not (warning.points_at() - rig.global_position).is_equal_approx(offset):
			jumped[0] += 1
		return false
	_walk_clock = 0.0
	await _walk(t, rig, route, watch)
	t.check(looked[0] > 0 and jumped[0] == 0,
			"%s: its badge keeps its offset from her for all %d frames it is up (%d not)"
			% [walking, looked[0], jumped[0]])
	t.check(not warning.was_withdrawn(), "%s: and it is not withdrawn" % walking)
	var engine: EventInstance = null
	for instance in _stage.events().instances():
		if instance.row_id() == "fire_truck":
			engine = instance
	t.check(engine != null, "%s: and the engine is created once its second is over" % walking)
	if engine:
		var at := engine.walks()[0]
		var comes_from := at - engine.walks()[-1]
		var stop := EngineStop.beside(_stage.map(), plan.placed_at(), comes_from.x + comes_from.y > 0.0, _seen_burning(plan))
		var up_the_road := (at - stop).normalized()
		var across := Vector2(-up_the_road.y, up_the_road.x)
		var from_its_stop := at - stop
		var wrong: Array[String] = []
		if absf(from_its_stop.dot(across)) > 0.5:
			wrong.append("off the line of its street")
		if from_its_stop.dot(up_the_road) <= 0.0:
			wrong.append("past its stop")
		if from_its_stop.dot(up_the_road) < ((her_at[0] as Vector2) - stop).dot(up_the_road) - 0.5:
			wrong.append("between her and the fire")
		if not Tile.is_road(_stage.map().tile_type_at_world(at)):
			wrong.append("off the carriageway")
		if not SpawnSiting.is_out_of_sight(VisibleView.around(her_at[0], null),
				EventFootprints.footprint_of(engine.row()), her_at[0], at):
			wrong.append("in sight")
		t.check(wrong.is_empty(), "%s: created at %v with her at %v: on its road, on its way to the fire, "
				% [walking, at, her_at[0]] + "just out of sight%s"
				% ("" if wrong.is_empty() else " — " + ", ".join(wrong)))
		t.close_to(engine.walks()[engine.walks().size() - 1].distance_to(stop), 0.0,
				"%s: and it drives to its stop before the fire" % walking, 1.0)

## The middle of what burns on the front `plan`'s fire stands at, or the fire's own place where no building is behind it.
func _seen_burning(plan: EventPlan) -> Vector2:
	var facade := _stage.events().event_of(plan).facade_behind()
	var at := plan.placed_at()
	return Vector2(facade.foot().x + BuildingFire.new(facade).middle(), at.y) if facade else at

## The tree the manager planned this day against, chosen the way `EventManager.start_day` chooses
## it: the city's own if a `City.start_day` has ever grown one, and a fresh `RouteTree.for_day`
## otherwise. **Asking for a fresh one unconditionally is the trap**, because this suite drives the
## manager without the city on most of its days and with it on one — so after that one the city
## holds a tree grown for a different day, and a rig walking a route out of a tree the fire was
## never sited against measures nothing.
func _days_tree(day: int) -> RouteTree:
	var tree := _stage.streets().route_tree()
	return tree if tree else RouteTree.for_day(_stage.map(), day, null)

## The longest route of the day's own tree as the line she walks: out from the doorstep to the calm
## area it reaches when `outward`, back down the same ground when not.
##
## A route runs from the area to the doorstep, which is why the walk out is the array reversed.
func _a_route_out(day: int, outward := true) -> PackedVector2Array:
	var tree := _days_tree(day)
	var best: Array = []
	for branch in tree.branches():
		for route: Array in branch.routes:
			if route.size() > best.size():
				best = route
	var points := PackedVector2Array()
	for i in best.size():
		var cell: Vector2i = best[best.size() - 1 - i] if outward else best[i]
		points.append(tree.cell_centre(cell))
	return points

## Which cells of the day's routes carry `position`, as the branch colours `RouteTree` records —
## empty for a point off the tree. What "on the path" means, asked of a placement.
func _branches_on(day: int, position: Vector2) -> Array[int]:
	return _days_tree(day).branches_on(_stage.map().world_to_tile(position))

## **The fire under a corner the joystick's controls cover is not sighted** (dappled-swan's
## the-sightings): with the burning building standing only under the left corner, the day's own
## visible area in the joystick scheme sends no `seen-fire` and summons no engine; in the tap scheme,
## the same view and the same fire, it does both.
func _test_the_fire_under_a_covered_corner_is_not_sighted(t: TestRunner) -> void:
	var events := _stage.events()
	var def := Shipped.rows().by_id("burning_building")
	var at := CrowdLanes.arterial_pavement(_stage.map())
	var sighted: Array[String] = []
	var on_sighted := func(id: String) -> void: sighted.append(id)
	EventBus.event_sighted.connect(on_sighted)
	# The view whose left corner holds the fire's point: the corner's middle is (-224, 108) world px
	# off the view's centre at zoom 2. The manager takes the view from where she stands, a body
	# with no camera, so she is stood at its centre.
	var corner := TouchCover.joystick().left_corner().get_center() - ScreenOrientation.DESIGN_SIZE * 0.5
	var her := CharacterBody2D.new()
	t.add_child(her)
	her.global_position = at - corner * 0.5
	events.use_player(her)
	var day := Tuning.RUN_TAUGHT_DAY
	for joystick: bool in [true, false]:
		# A walk holding the fire alone, started again for each scheme, which clears what the
		# one before put up.
		var plans: Array[EventPlan] = [EventPlan.new(def, at)]
		events.start_recipe(plans, DaySpec.for_day(day), day, at)
		events.use_controls(TouchCover.joystick() if joystick else null)
		sighted.clear()
		var warnings_before := events.pending_warnings().size()
		await PhysicsTicks.pass_ticks(t, 1)
		var summoned := events.pending_warnings().size() > warnings_before
		t.check(sighted.has("burning_building") != joystick and summoned != joystick,
				"%s scheme: the fire under the left corner is %s" % ["joystick" if joystick else "tap",
				"neither sighted nor sends for the engine" if joystick else "sighted, and sends for the engine"])
	events.use_player(null)
	her.free()
	EventBus.event_sighted.disconnect(on_sighted)

func _fire_plan() -> EventPlan:
	for plan in _stage.events().plans():
		if plan.row_id() == "burning_building":
			return plan
	return null

## **The fire is on the path she is walking, and nowhere else.** *(PLAYTEST-119: "the fire needs to
## spawn on the current path the player is on — moving it around works but valid spawn locations are
## only on the path".)* The day plans it with no position at all; walking the day's own route out of
## the doorstep has it sited on that route ahead of her, off screen, and brought into view by
## continuing to walk. Walking the same route home again is the same rule, which is the whole of
## PLAYTEST-120: a fire she has dodged is still ahead of her on the way back.
##
## The three properties checked on the siting itself are the ones the design is stated in. It is
## **on the tree** — the day's own `RouteTree` carries the tile it stands on. It is **ahead on the
## branch she is walking**, which is `RouteTree.is_ahead()`'s own question asked from where
## she was standing. And it is **off screen**: outside the streaming band, so nothing about it is
## visible and nothing about it is real yet.
func _test_the_fire_is_sited_on_the_way_she_is_walking(t: TestRunner) -> void:
	_stage.events().stream_within(Tuning.EVENT_STREAM_RADIUS)
	var day := Tuning.RUN_TAUGHT_DAY
	for leg: String in ["out", "home again"]:
		_start(day)
		var plan := _fire_plan()
		t.check(plan != null and not plan.is_placed(),
				"walking %s: day 3 budgets a fire and leaves it for her walk to site" % leg)
		if not plan:
			continue
		var route := _a_route_out(day)
		var rig := Rig.walker(t, _stage, route[0])
		_walk_clock = 0.0
		if leg == "home again":
			# Stood at the calm area with nothing sited, which is the state a walk out that dodged
			# the fire ends in: the director's clock only runs while she is walking, so putting her
			# at the far end of the route is a walk out during which no siting was ever due. What
			# is then measured is entirely the return leg's.
			rig.global_position = route[route.size() - 1]
			route = _a_route_out(day, false)
		# `_walk` stops on the frame the fire is sited, so where she is standing when it returns is
		# where she was standing when it happened, to within one step. A lambda cannot carry that
		# out of the walk instead: GDScript captures a local by value, so a closure assigning to one
		# writes to its own copy and the caller reads the value it started with.
		var heading := await _walk(t, rig, route, func() -> bool: return plan.is_placed())
		t.check(plan.is_placed(), "walking %s: the fire is sited at all" % leg)
		if not plan.is_placed():
			rig.free()
			continue
		var sited_from := rig.global_position
		var sited_at := _walk_clock
		t.check(not _branches_on(day, plan.placed_at()).is_empty(),
				"walking %s: and it stands on the day's own route tree, never off it" % leg)
		var tile := _stage.map().world_to_tile(plan.placed_at())
		var location := _stage.events().walk_events().locations().holding(tile,
				_stage.map().tile_at(tile))
		t.check(location != null and location.is_taken(),
				"walking %s: and the location under it is taken for the day, so no draw fills it" % leg)
		t.check(plan.placed_at().distance_to(sited_from) > Tuning.EVENT_STREAM_RADIUS,
				("walking %s: %.0fpx out, past the %.0fpx streaming band, so it is neither visible "
				% [leg, plan.placed_at().distance_to(sited_from), Tuning.EVENT_STREAM_RADIUS])
				+ "nor real when it is placed")
		t.check(_days_tree(day).is_ahead(sited_from, heading, plan.placed_at()),
				"walking %s: and it is ahead of her along the branch she is walking" % leg)
		var seen_at := -1.0
		await _walk(t, rig, route, func() -> bool: return _stage.events().sees(plan.placed_at()))
		if _stage.events().sees(plan.placed_at()):
			seen_at = _walk_clock
		t.check(seen_at >= 0.0,
				"walking %s: and continuing along the route brings it into view (%.1fs in)"
				% [leg, seen_at])
		if seen_at >= 0.0:
			print("      fire %s: sited %.1fs in, %.0fpx ahead, first seen %.1fs later"
					% [leg, sited_at, plan.placed_at().distance_to(sited_from), seen_at - sited_at])
			# The engine is what the sight of it summons, and its warning goes up on that same frame.
			var engine := false
			for warning in _stage.events().pending_warnings():
				engine = engine or warning.row().id() == "fire_truck"
			t.check(engine, "walking %s: and seeing it calls the engine in" % leg)
		rig.free()
	_stage.events().stream_within(INF)

## **The scar the run keeps is where it actually burned.** The whole point of siting the fire from
## her walk is that where it stands is not known at dawn, and a scar is the city's memory of a day —
## so this is the one property that would go wrong silently: a burnt-out shell standing for the rest
## of the run somewhere no fire ever was.
##
## The rule that keeps it true is that a plan stops being movable the moment it is *real*, which is
## the first time it streams in — `EventStreaming.stream_in` records the scar there. The rule itself
## is checked in `tests/test_events_fire.gd`, against a director with the geometry written
## rather than walked; what is checked here is the wiring, against a real streaming manager and
## a real walk.
func _test_the_fire_burns_where_her_walk_put_it(t: TestRunner) -> void:
	_stage.events().stream_within(Tuning.EVENT_STREAM_RADIUS)
	_start(Tuning.RUN_TAUGHT_DAY)
	var plan := _fire_plan()
	t.check(plan != null, "day 3 has a fire to walk into")
	if not plan:
		_stage.events().stream_within(INF)
		return
	var route := _a_route_out(Tuning.RUN_TAUGHT_DAY)
	var rig := Rig.walker(t, _stage, route[0])
	_walk_clock = 0.0
	await _walk(t, rig, route, func() -> bool: return plan.is_placed())
	t.check(plan.is_placed(), "walking the day's route sites it")
	if not plan.is_placed():
		rig.free()
		_stage.events().stream_within(INF)
		return

	await _walk(t, rig, route, func() -> bool: return plan.has_been_in_the_world())
	t.check(plan.has_been_in_the_world(), "and walking on puts it in the world")
	if plan.has_been_in_the_world():
		var burning_at := plan.placed_at()
		var scar_here := false
		for scar in _stage.run().attempt_spend().scars():
			scar_here = scar_here or (String(scar["id"]) == "burnt_shell"
					and Vector2(scar["position"]).distance_to(burning_at) < 1.0)
		t.check(scar_here, "and the scar the run keeps is where it actually burned")
		# Back down the route she came up, which is the walk home: it is real now, so nothing about
		# turning round may move it.
		await _walk(t, rig, _a_route_out(Tuning.RUN_TAUGHT_DAY, false))
		t.check(plan.placed_at() == burning_at,
				"and turning round after it is real leaves it exactly where it burned")
	rig.free()
	_stage.events().stream_within(INF)

## **The fire she meets on her way is seen coming, and so is the engine it calls.** She walks up
## to this fire because the day put it in front of her rather than because she picked the street:
## the first sight of it is outside its full-strength ground with the walk out of its field inside
## its telegraph, and the engine it calls is warned first, just out of sight, and reaches her no
## sooner than its own minimum after its badge. Nothing about the site is a reachability question
## (inbox #1173): the fire has no body and the engine parks on the carriageway.
func _test_the_fire_she_meets_is_seen_coming(t: TestRunner) -> void:
	_stage.events().stream_within(Tuning.EVENT_STREAM_RADIUS)
	_start(Tuning.RUN_TAUGHT_DAY)
	var plan := _fire_plan()
	if not plan:
		t.check(false, "day 3 has a fire to walk up to")
		_stage.events().stream_within(INF)
		return
	var route := _a_route_out(Tuning.RUN_TAUGHT_DAY)
	var rig := Rig.walker(t, _stage, route[0])
	_walk_clock = 0.0
	await _walk(t, rig, route,
			func() -> bool: return plan.is_placed() and _stage.events().sees(plan.placed_at()))
	t.check(plan.is_placed() and _stage.events().sees(plan.placed_at()),
			"she walks out and finds the fire")
	if not plan.is_placed():
		rig.free()
		_stage.events().stream_within(INF)
		return

	var fire: EventInstance = _stage.events().event_of(plan)
	t.check(fire != null, "the fire is in the world by the time it is on screen")
	if fire:
		# **What the first sight owes is the walk out of it, not a clear screen.** The fire is on the
		# route she is walking, so it can come into view from any direction — and the view is
		# `Tuning.VIEW_HALF_EXTENT` (320 x 180), narrower on its short axis than the fire's own
		# 260px outer radius, so an approach up or down the screen puts it in sight with the outer
		# edge of the field already on her. That is the telegraph contract's own worst case rather
		# than a hole in it: what it promises is that a player who turns round the instant she sees
		# a thing gets clear before it is at full strength, which is exactly this measurement.
		var range_to_it := rig.global_position.distance_to(fire.global_position)
		t.check(range_to_it > plan.row().core_within(),
				("she first sees it %.0fpx off, outside the %.0fpx where its field is at full "
				% [range_to_it, plan.row().core_within()]) + "strength")
		t.check((plan.heard_within() - range_to_it) / Tuning.WALK_SPEED
				<= plan.telegraphs_for(),
				("and walking away from it clears the field in %.2fs, inside the %.2fs its "
				% [maxf(plan.heard_within() - range_to_it, 0.0) / Tuning.WALK_SPEED,
				plan.telegraphs_for()]) + "telegraph buys her")
	var engines := 0
	var engine_in_the_world := false
	for instance in _stage.events().instances():
		engine_in_the_world = engine_in_the_world or instance.row_id() == "fire_truck"
	t.check(not engine_in_the_world,
			"and the engine it calls in is not in the world yet: its warning comes first")
	for warning in _stage.events().pending_warnings():
		if warning.row().id() != "fire_truck":
			continue
		engines += 1
		t.check(SpawnSiting.is_out_of_sight(VisibleView.around(rig.global_position, null),
				EventFootprints.footprint_of(warning.row()), rig.global_position, warning.points_at()),
				"and its badge points just out of sight, where it will come from")
		# **It is aimed at where the fire actually is**, which is the half a runtime siting could
		# break: the route is built from the live instance's position when it is first seen, and a
		# plan stops being movable at its first stream-in, so the two can never be a fire that moved
		# after the engine was sent to where it used to be. The end of the route is a place the engine
		# may stop at for the frontage it is burning against (`RoadsToAFront.stops_for()`): the road before
		# it, or, for a fire on a pedestrian street, the end of a road beside it.
		var stops := RoadsToAFront.new(_stage.map()).stops_for(plan.placed_at(), warning.row().heard_within(),
				_seen_burning(plan))
		# She stands where she first saw the fire while the warning runs on the manager's own ticks.
		var her_at := rig.global_position
		while _stage.events().pending_warnings().has(warning) \
				and warning.shown_for() < Tuning.WARNING_ALONE_MAX + 5.0:
			await PhysicsTicks.pass_ticks_faster(t, 1, PhysicsTicks.FASTER, Callable(), Rig.WALK_SCALE)
		# To the tick: `put_up()` adds nothing to `shown`, only `tick()` does, so the badge is over on
		# the first tick that takes it to a second, at most one tick past it.
		t.check(warning.shown_for() <= Tuning.WARNING_ALONE_MAX + Rig.WALK_STEP + 0.001,
				"its badge is up alone for %.2fs, at most a second (to the tick)" % warning.shown_for())
		# Counted by row, not by how many things are in the world: the day goes on round her while
		# she stands, and a dog walker sent ahead of her can finish its leg and go in that second.
		var arrived: EventInstance = null
		var trucks := 0
		for instance in _stage.events().instances():
			if instance.row_id() == "fire_truck":
				arrived = instance
				trucks += 1
		t.check(arrived != null and trucks == 1, "and it is created once its warning is over")
		if arrived:
			# **Where it is created and how long after its badge it can reach her, on the real
			# siting.** Its forward reach (548px) is deeper than the view is from her, so standing on
			# its street she is inside its field from its first frame: what she is owed is the
			# warning before it existed, and that is what is held — at least the row's own minimum
			# (`EventDef.minimum_telegraph()`), from the badge to the first frame its field reaches
			# her (or, for a lethal row, its lethal reach does).
			t.check(SpawnSiting.is_out_of_sight(VisibleView.around(her_at, null),
					EventFootprints.footprint_of(arrived.row()), her_at, arrived.walks()[0]),
					"and it is created just out of sight (%.0fpx from her)"
					% arrived.walks()[0].distance_to(her_at))
			# Counted from its creation: the tick that made it took its first step too.
			var to_reach := arrived.age()
			var reaches := func() -> bool:
				return arrived.is_lethal_at(her_at) if arrived.ends_the_day() \
						else arrived.source().contribution_at(her_at) > 0.0
			var on_her_at_once: bool = reaches.call()
			while not reaches.call() and to_reach < 10.0:
				_stage.events().world.where_she_is().tell(her_at)
				arrived.step(Rig.WALK_STEP)
				to_reach += Rig.WALK_STEP
			print("      the engine is created %.0fpx from her after %.2fs of badge, its field %s"
					% [arrived.walks()[0].distance_to(her_at), warning.shown_for(),
					"already on her" if on_her_at_once else "reaching her %.2fs later" % to_reach])
			t.check(warning.shown_for() + to_reach + 0.001 >= arrived.row().minimum_telegraph(),
					("and from its badge to the earliest it reaches her is %.2fs, at least the "
					% (warning.shown_for() + to_reach))
					+ "%.2fs it is owed" % arrived.row().minimum_telegraph())
			t.check(arrived.walks().size() >= 2, "and it is given a route to the fire")
			t.close_to(arrived.walks()[0].distance_to(warning.points_at()), 0.0,
					"starting where its badge pointed", 1.0)
			if arrived.walks().size() >= 2:
				var ends_at: Vector2 = arrived.walks()[-1]
				t.check(stops.any(func(stop: RoadsToAFront.Stop) -> bool:
						return stop.ways_out().any(func(way: Vector2) -> bool: return stop.at(way).distance_to(ends_at) < 1.0)),
						"ending where a road comes nearest to where the fire is actually burning (%s for %s)"
						% [ends_at, plan.placed_at()])
	t.check(engines == 1, "seeing the fire calls in exactly one engine (%d)" % engines)

	rig.free()
	_stage.events().stream_within(INF)

## **A fire that was never lit was not spent.** *"What the run has spent stays spent ... a fire that
## burnt a block down did happen"* (`RunCalendar.finish_day`) — so a set piece the day owed her walk is
## consumed where it becomes real rather than where it is planned, and a day 3 lost before she ever
## got near it is offered it again. A day on which it burned is not: the city remembers that one, and
## the shell is standing in it.
func _test_a_fire_that_was_never_lit_was_not_spent(t: TestRunner) -> void:
	var consumed: Array[String] = []
	_stage.events().stream_within(Tuning.EVENT_STREAM_RADIUS)
	var day := Tuning.RUN_TAUGHT_DAY
	Rig.start(_stage, day, consumed)
	t.check(not "burning_building" in consumed and _fire_plan() != null,
			"day 3 budgets the fire without spending it, because a plan with no position promises "
			+ "nothing yet")

	# Lost without her ever walking out to it. The same day, again, still owes her one.
	Rig.start(_stage, day, consumed)
	t.check(_fire_plan() != null, "a day 3 lost before she reached it is offered it again")

	# Now she walks into it. That is the fire the run remembers, and there is not a second one.
	var plan := _fire_plan()
	var route := _a_route_out(day)
	var rig := Rig.walker(t, _stage, route[0])
	_walk_clock = 0.0
	await _walk(t, rig, route, func() -> bool: return plan.has_been_in_the_world())
	t.check(plan.has_been_in_the_world() and "burning_building" in consumed,
			"walking into it is what spends it")
	Rig.start(_stage, day, consumed)
	t.check(_fire_plan() == null, "and no later day plans a second one")
	rig.free()
	_stage.events().stream_within(INF)
