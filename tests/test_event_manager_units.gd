extends RefCounted
## EventManager over a generated map: the day's units, each drawn as she comes near it.
##
## `tests/test_event_manager.gd` is the manager's wiring; this suite holds that a day started twice
## and two walks draw the same units, and is the wiring between the manager, her walk and the unit draw
## (`EventsAhead`, `UnitDraw`): a unit draws before the streaming looks at its ground; a beat her walk
## lays stands in a unit before it draws, and changes no draw but that unit's and the units touching
## it; and what the resistance swaps in or takes away draws the units round it first, so it changes
## no unit's draw. A generated map and the day planned on it, because each rule is about the order of
## two parts the manager owns (the draw and the streaming, the draw and a siting, the draw and a
## take-away) over the units a generated day lays out and the routes her walk is sited on, which a
## hand-made unit and a fake siting would not show; no city is built round the manager, but for
## the beat's, whose crews stand in front of the blank walls only a city's buildings give
## (`WalkSiting` asks the poster walls for their fronts). Two cases stand on drawn streets
## (`DrawnStreetMap`: her home on a block, the day's units laid over them as the dawn lays them on any
## map), since what they ask is no matter of a city's layout: the units along a way a task will have
## confirmed, which asks which units the work ahead takes, and the beat laid in a unit whose draw is
## kept, which needs a unit of three rows far from her door, a thing only about one generated city in
## two has. It is a suite of its own because its walks take a real tick each.
##
## **Working ahead** (`EventsAhead._work_ahead()`) is held here too, since what it must not do is
## change what she meets: the same day walked under four clocks (one that never spends the budget,
## one that spends it after a step a tick, every tick a second tick of its frame, and the engine's)
## stands the same rows on the same tiles, draws the same units on the same ticks and lays its crews
## where it lays them; a unit worked out beyond the band is drawn at its turn without a draw begun
## (the run log's `ahead` line names the ones that were not); the budget decides how many steps
## fit a frame, none where the tick's own draws spent it, none on a second tick of a frame; a beat
## laid in a unit whose draw is kept is drawn round; and a day started again starts clean.
##
## **Each case reads the day drawn whole first** (`_the_day_drawn_whole()`): the same city and day
## started and every unit drawn at once, which names a unit far from her door and what it draws, so
## the case can stand her or a placement there on a second start and say what has to be true.

const Rig := preload("res://tests/event_manager_rig.gd")

## A day with poster crews for her walk to site.
const DAY := 4
## The block her home stands on in the streets the case of the units along a kept way is staged on.
const HOME_BLOCK := Vector2i(3, 3)

var _stage: Rig.Stage
## What the manager of a stage with no city wrote into the run's trace (`RecordingTrace`), as `"kind text"`.
var _lines: Array[String] = []
## Moves her down the route a walking test sets it, on its own physics tick, before the city's.
var _walker: Rig.Walker

func run(t: TestRunner) -> void:
	await PhysicsTicks.settle(t)
	var tests: Array[Callable] = [
		_test_the_start_draws_the_ground_round_her_door,
		_test_a_unit_near_her_draws_before_the_streaming_looks,
		_test_streaming_round_a_place_draws_its_units_first,
		_test_a_beat_her_walk_lays_stands_in_a_unit_before_it_draws,
		_test_an_area_cleared_of_its_rows_draws_first,
		_test_a_swap_changes_no_units_draw,
		_test_the_walks_reach_is_told_what_a_unit_draws,
		_test_a_day_started_twice_stands_the_same_rows,
		_test_two_walks_draw_the_same_day,
		_test_working_ahead_changes_nothing_she_can_meet,
		_test_a_unit_beyond_the_band_is_worked_out_before_its_turn,
		_test_the_budget_decides_how_many_steps_fit_a_frame,
		_test_a_beat_laid_in_a_kept_draws_unit_is_drawn_round,
		_test_the_units_along_a_way_a_task_will_confirm_are_worked_out_ahead,
		_test_a_day_started_again_with_a_draw_under_way_starts_clean,
	]
	for test in tests:
		_walker = Rig.Walker.new()
		t.add_child(_walker)
		# The beat's crews stand in front of blank walls, which only the city's buildings know.
		var needs_the_walls := test == _test_a_beat_her_walk_lays_stands_in_a_unit_before_it_draws \
				or test == _test_working_ahead_changes_nothing_she_can_meet
		_lines.clear()
		var on_drawn_streets := test == _test_the_units_along_a_way_a_task_will_confirm_are_worked_out_ahead \
				or test == _test_a_beat_laid_in_a_kept_draws_unit_is_drawn_round
		var on: CityMap = DrawnStreetMap.drawn(StreetMap.MAIN_ROAD, [] as Array[Vector2i],
				[] as Array[Vector4i], HOME_BLOCK) if on_drawn_streets else null
		_stage = Rig.build_city_stage(t) if needs_the_walls \
				else Rig.build_stage(t, null, on, RecordingTrace.new(_lines))
		_stage.events().stream_within(Tuning.EVENT_STREAM_RADIUS)
		await test.call(t)
		_stage.free_events()
		_walker.free()

## What one unit drew on the day drawn whole: plain values, read across starts by the unit's name.
class _Drew extends RefCounted:
	var name := ""
	var bounds := Rect2()
	## Per row it drew: its id, where it stands (`Vector2.INF` for one handed to her walk) and
	## whether it obstructs.
	var ids: Array[String] = []
	var places: Array[Vector2] = []
	var obstructs: Array[bool] = []

## Starts the day at her door, at a played day's stream radius. Answers the units the start left
## undrawn: all but the ones round her door.
func _start() -> Array[PlacementUnit]:
	Rig.start(_stage, DAY, [], _home())
	return _units().undrawn_within(Vector2.ZERO, INF)

## Starts the day as the game does: the units round her door drawn before the clock runs
## (`EventManager.draw_round_her_start()`). Answers the units the start left undrawn.
func _start_as_played() -> Array[PlacementUnit]:
	var kept := _start()
	_stage.events().draw_round_her_start(_home())
	return kept

func _home() -> Vector2:
	return _stage.map().doorstep_world_position()

func _units() -> DayUnits:
	return _stage.events().walk_events().unit_draw().units()

## **The day drawn whole**: started at her door and every unit drawn at once. Answers what each
## unit the start left undrawn drew, and leaves `_whole` reading the same as one string.
func _the_day_drawn_whole() -> Array[_Drew]:
	var kept := _start()
	_stage.events().draw_the_ground_round(Vector2.ZERO, INF)
	_whole = Rig.what_the_units_drew(_stage.map(), kept)
	var drew: Array[_Drew] = []
	for unit in kept:
		var one := _Drew.new()
		one.name = unit.name()
		one.bounds = unit.bounds()
		for plan in unit.drawn():
			one.ids.append(plan.row_id())
			one.places.append(plan.placed_at())
			one.obstructs.append(plan.obstructs())
		drew.append(one)
	return drew

## What the units the start left undrawn drew on the day drawn whole, as
## `Rig.what_the_units_drew()` reads them.
var _whole := ""

## The unit named `name` among `units`, or null.
static func _named(units: Array[PlacementUnit], name: String) -> PlacementUnit:
	for unit in units:
		if unit.name() == name:
			return unit
	return null

## A row a unit far from her door drew with a place, as `[the unit, the row's index in it]`:
## further from `from` than the stream radius and twice `UnitDraw.draw_ahead()`, so nothing a
## start at her door draws reaches it, and passing `wanted` (the unit, the index). Empty where
## none does.
func _a_far_row(drew: Array[_Drew], wanted: Callable, from: Vector2) -> Array:
	var clear := Tuning.EVENT_STREAM_RADIUS + UnitDraw.draw_ahead(Lattices.game()) * 2.0
	for one in drew:
		for k in one.ids.size():
			if one.places[k] == Vector2.INF or one.places[k].distance_to(from) < clear \
					or not wanted.call(one, k):
				continue
			return [one, k]
	return []

## Whether every row `units` drew that stands within the stream radius of `at`, and is not spent,
## is in the world; `counted[0]` gains how many such rows there are.
func _their_rows_are_in_the_world(units: Array[PlacementUnit], at: Vector2,
		counted: Array[int]) -> bool:
	var all_in := true
	for unit in units:
		for plan in unit.drawn():
			if not plan.is_placed() or plan.is_spent() \
					or plan.distance_from(at) > Tuning.EVENT_STREAM_RADIUS:
				continue
			counted[0] += 1
			all_in = all_in and plan.is_in_the_world()
	return all_in

## **The day's start draws the ground round her door before the clock runs**
## (`EventManager.draw_round_her_start()`, which `DayDirector` asks of where it puts her down): a
## day started at her door has units within the stream radius and two of `UnitDraw.draw_ahead()`
## beyond it that have not drawn; once asked, none is left, so none draws on a tick of the clock,
## the units beyond are still left to draw as she comes near them, and with the rest of the day
## drawn every unit drew what it draws on the day drawn whole: the start changes when a draw is
## paid, not what the day holds.
func _test_the_start_draws_the_ground_round_her_door(t: TestRunner) -> void:
	var events := _stage.events()
	var reach := Tuning.EVENT_STREAM_RADIUS + 2.0 * UnitDraw.draw_ahead(Lattices.game())
	_the_day_drawn_whole()
	var kept := _start()
	var before := _units().undrawn_within(_home(), reach).size()
	events.draw_round_her_start(_home())
	t.check(before > 0 and _units().undrawn_within(_home(), reach).is_empty(),
			"%d units within the stream radius and the start's reach of her door are undrawn at "
			% before + "the day's start, and none once the start has drawn round her door")
	t.check(not _units().undrawn_within(Vector2.ZERO, INF).is_empty(),
			"the units beyond that reach are left to draw as she comes near them")
	events.draw_the_ground_round(Vector2.ZERO, INF)
	t.check(Rig.what_the_units_drew(_stage.map(), kept) == _whole and _whole != "",
			"and with the rest drawn, every unit drew what it draws on the day drawn whole")

## **A unit near her draws before the streaming looks at its ground, on the same tick**
## (`EventManager._tick_the_events()`: `EventsAhead.draw_what_comes_near()`, then the streaming).
## She is put down far from her door, beside units that have not drawn; one tick later every unit
## any part of which lies within the stream radius of her has drawn, and every row those units
## drew within the radius is in the world, none of it left for a later tick.
func _test_a_unit_near_her_draws_before_the_streaming_looks(t: TestRunner) -> void:
	var events := _stage.events()
	var far_row := _a_far_row(_the_day_drawn_whole(), func(_one: _Drew, _k: int) -> bool:
		return true, _home())
	t.check(not far_row.is_empty(), "the day drawn whole holds a row far from her door")
	if far_row.is_empty():
		return
	var far: Vector2 = (far_row[0] as _Drew).places[far_row[1]]
	_start()
	var near := _units().undrawn_within(far, Tuning.EVENT_STREAM_RADIUS)
	var rig := Rig.walker(t, _stage, far)
	await PhysicsTicks.pass_ticks(t, 1)
	var counted: Array[int] = [0]
	var in_the_world := _their_rows_are_in_the_world(near, far, counted)
	t.check(not near.is_empty()
			and _units().undrawn_within(far, Tuning.EVENT_STREAM_RADIUS).is_empty(),
			"put down beside %d undrawn units, one tick draws every unit within the stream radius"
			% near.size())
	t.check(in_the_world and counted[0] > 0,
			"and every row they drew within the radius is in the world on that tick (%d rows)"
			% counted[0])
	events.use_player(null)
	rig.free()

## **Streaming round a place draws its units first** (`EventManager.stream_around()`): asked to
## stream round a place far from where the walk started, as the day's start is for a start the
## developer's `--spawn` moved (`DayDirector`), every unit within the stream radius of the place
## draws and its rows are in the world when the call returns.
func _test_streaming_round_a_place_draws_its_units_first(t: TestRunner) -> void:
	var events := _stage.events()
	var far_row := _a_far_row(_the_day_drawn_whole(), func(_one: _Drew, _k: int) -> bool:
		return true, _home())
	t.check(not far_row.is_empty(), "the day drawn whole holds a row far from her door")
	if far_row.is_empty():
		return
	var far: Vector2 = (far_row[0] as _Drew).places[far_row[1]]
	_start()
	var near := _units().undrawn_within(far, Tuning.EVENT_STREAM_RADIUS)
	events.stream_around(far)
	var counted: Array[int] = [0]
	var in_the_world := _their_rows_are_in_the_world(near, far, counted)
	t.check(not near.is_empty()
			and _units().undrawn_within(far, Tuning.EVENT_STREAM_RADIUS).is_empty(),
			"streaming round a place beside %d undrawn units draws every unit within the radius"
			% near.size())
	t.check(in_the_world and counted[0] > 0,
			"and every row they drew within the radius is in the world (%d rows)" % counted[0])

## How many crews her walk has to lay before the walking test stops.
const SITINGS := 4
## The longest the walking test walks, in seconds of walking.
const WALK_SECONDS := 170.0

## **A beat her walk lays stands in a unit before it draws, and changes no draw but its unit's
## and the touching units'** (`WalkSiting.lay_ahead()`, `Location.take_for_her_walk()`,
## `UnitDraw`). She walks the day's longest route out and back at a played day's stream radius,
## through the manager's own tick, until her walk has laid `SITINGS` poster crews, each a row a
## unit drew as she walked and handed to her walk (`EventsAhead._take_what_was_drawn()`,
## `EventDirector.owe_on_her_way()`). Each crew stands on a location of a unit; at least one in
## a unit that had not drawn when it was laid, every other on a location a drawn unit left
## empty. With the rest of the day drawn after the walk, nothing a unit drew stands within
## `EventScheduler.EVENT_SPACING_ANY` of a crew, no unit holding a crew drew a row on the crew's
## location, and every unit that drew otherwise than on the day drawn whole holds a crew,
## touches a unit that does, or is reached from such a unit along touching units that drew
## otherwise (a unit is judged among the draws of the touching units drawn before it, so a
## difference can carry, and two touching units that both differ do not excuse each other): no
## unit differs out of nowhere, and some unit far from every crew is compared.
func _test_a_beat_her_walk_lays_stands_in_a_unit_before_it_draws(t: TestRunner) -> void:
	var events := _stage.events()
	var map := _stage.map()
	_the_day_drawn_whole()
	var whole_by_unit := {}
	for line in _whole.split("\n"):
		whole_by_unit[line.get_slice(": ", 0)] = line
	var kept := _start()
	var told: Array[String] = []
	events.use_body_listener(func(tiles: Array[Vector2i]) -> void:
		told.append(str(tiles)))
	var route := Rig.longest_route_out(_stage, DAY)
	var back := route.duplicate()
	back.reverse()
	route.append_array(back)
	var rig := Rig.walker(t, _stage, route[0])
	_walker.rig = rig
	_walker.route = route
	_walker.next = 0
	var sited_at := {}
	var sitings := 0
	var before_its_unit_drew := 0
	var on_drawn_ground := 0
	var in_no_unit := 0
	var bodies_sited := 0
	var sited_and_not_told := 0
	var walked := 0.0
	while _walker.next < route.size() and walked < WALK_SECONDS and sitings < SITINGS:
		await PhysicsTicks.pass_ticks_faster(t, 1, PhysicsTicks.FASTER, Callable(), Rig.WALK_SCALE)
		walked += Rig.WALK_STEP
		for plan in events.plans():
			if not plan.row().is_handed_to_her_walk() or not plan.is_placed() \
					or sited_at.get(plan, Vector2.INF) == plan.placed_at():
				continue
			sited_at[plan] = plan.placed_at()
			sitings += 1
			var footprint := EventSpawner.footprint_of(BodyStance.of(map, plan.row(),
					plan.placed_at(), plan.faces()))
			if not footprint.is_empty():
				bodies_sited += 1
				if not told.has(str(footprint)):
					sited_and_not_told += 1
			# The manager's tick draws before it sites, so a unit still undrawn now was undrawn
			# when the crew was laid.
			var unit := _holding(plan)
			if unit == null:
				in_no_unit += 1
			elif unit.is_drawn():
				on_drawn_ground += 1
			else:
				before_its_unit_drew += 1
	_walker.rig = null
	t.check(sitings >= SITINGS,
			"her walk lays the crews the units it drew handed to her walk (%d in %.0fs)"
			% [sitings, walked])
	t.check(bodies_sited > 0 and sited_and_not_told == 0,
			"each crew with a body told the listener where it stands (%d told of %d with a body)"
			% [bodies_sited - sited_and_not_told, bodies_sited])
	events.use_body_listener(Callable())
	t.check(in_no_unit == 0 and before_its_unit_drew > 0,
			"every crew stands in a unit, and at least one in a unit that had not drawn when it "
			+ "was laid (%d before its unit drew, %d on drawn ground, %d in no unit)"
			% [before_its_unit_drew, on_drawn_ground, in_no_unit])
	events.draw_the_ground_round(Vector2.ZERO, INF)
	var nearest := INF
	var on_its_location := 0
	var beside: Dictionary = {}
	for crew: EventPlan in sited_at:
		var unit := _holding(crew)
		if unit == null:
			continue
		beside[unit.name()] = true
		for other in _units().touching(unit):
			beside[other.name()] = true
		var tile := map.world_to_tile(crew.placed_at())
		for location in unit.locations():
			if not location.tiles().has_point(tile):
				continue
			for plan in unit.drawn():
				if plan.is_placed() and location.tiles().has_point(map.world_to_tile(plan.placed_at())):
					on_its_location += 1
	for unit in kept:
		for plan in unit.drawn():
			for crew: EventPlan in sited_at:
				if plan != crew and plan.is_placed():
					nearest = minf(nearest, crew.gap_to(plan))
	t.check(nearest >= EventScheduler.EVENT_SPACING_ANY,
			"with the rest drawn after the walk, nothing a unit drew stands within %.0fpx of a crew "
			% EventScheduler.EVENT_SPACING_ANY + "(the nearest %.0fpx)" % nearest)
	t.check(on_its_location == 0,
			"no unit holding a crew drew a row on the crew's location (%d did)" % on_its_location)
	var differ := {}
	for unit in kept:
		var line := Rig.what_the_units_drew(map, [unit] as Array[PlacementUnit])
		if line != str(whole_by_unit.get(unit.name(), "")):
			differ[unit.name()] = unit
	# A difference carries from a unit beside a crew along touching units that differ, so it is
	# followed from there: a differing unit that walk never reaches differs out of nowhere, and two
	# touching units that both differ cannot excuse each other.
	var reached := {}
	var queue: Array[PlacementUnit] = []
	for name: String in differ:
		if beside.has(name):
			reached[name] = true
			queue.append(differ[name] as PlacementUnit)
	var head := 0
	while head < queue.size():
		var at := queue[head]
		head += 1
		for other in _units().touching(at):
			if differ.has(other.name()) and not reached.has(other.name()):
				reached[other.name()] = true
				queue.append(other)
	var out_of_nowhere: Array[String] = []
	for name: String in differ:
		if not reached.has(name):
			out_of_nowhere.append(name)
	t.check(kept.size() > beside.size() + differ.size() and out_of_nowhere.is_empty(),
			"every unit that drew otherwise than on the day drawn whole holds a crew, touches one, "
			+ "or is reached from one along touching units that drew otherwise (%d units, %d beside a "
			% [kept.size(), beside.size()] + "crew, %d differ; out of nowhere: %s)"
			% [differ.size(), out_of_nowhere])
	events.use_player(null)
	rig.free()

## The unit `plan`, a beat her walk laid, stands in, or null.
func _holding(plan: EventPlan) -> PlacementUnit:
	for unit in _units().all():
		if unit.beats().has(plan):
			return unit
	return null

## **An area cleared of its rows draws its units first** (`EventManager.take_away_within()`,
## `take_away_the_unseen_within()`): asked to clear a far unit's ground of the row that unit draws,
## before the unit has drawn, each take-away draws the unit, takes the row it drew, and leaves
## none of that row standing there once the rest of the day is drawn.
func _test_an_area_cleared_of_its_rows_draws_first(t: TestRunner) -> void:
	var events := _stage.events()
	var drew := _the_day_drawn_whole()
	var not_ambient := func(one: _Drew, k: int) -> bool:
		return not Shipped.rows().by_id(one.ids[k]).is_ambient()
	var far_row := _a_far_row(drew, not_ambient, _home())
	t.check(not far_row.is_empty(), "the day drawn whole holds a row far from her door")
	if far_row.is_empty():
		return
	var one: _Drew = far_row[0]
	var id := one.ids[far_row[1]]
	for unseen: bool in [false, true]:
		var kept := _start()
		var unit := _named(kept, one.name)
		var was_undrawn := unit != null and not unit.is_drawn()
		var taken := events.take_away_the_unseen_within(one.bounds) if unseen \
				else events.take_away_within(one.bounds, [id] as Array[String])
		events.draw_the_ground_round(Vector2.ZERO, INF)
		var standing := 0
		for plan in events.walk_events().placed_and_unspent():
			if plan.row_id() == id and one.bounds.has_point(plan.placed_at()):
				standing += 1
		var how := "of what is not in the world" if unseen else "of its %s" % id
		t.check(was_undrawn and taken > 0 and unit.is_drawn(),
				"cleared %s before it drew, the unit draws first and the row is taken (%d taken)"
				% [how, taken])
		t.check(standing == 0,
				"and no %s stands there once the rest of the day is drawn (%d)" % [id, standing])

## **A swap changes no unit's draw** (`EventsAhead.swap_in_a_section()`): a roadblock put across a
## section whose unit has not drawn takes the section for the day, which a draw made afterwards
## would read (`Location.is_taken()`); so the section's unit and the units touching it draw first,
## and with the rest of the day drawn every unit drew what it draws on the day drawn whole, the
## rows the section held spent.
func _test_a_swap_changes_no_units_draw(t: TestRunner) -> void:
	var events := _stage.events()
	var map := _stage.map()
	var drew := _the_day_drawn_whole()
	var def := Shipped.rows().by_id("roadblock").for_day(DAY)
	var far := Tuning.EVENT_STREAM_RADIUS + UnitDraw.draw_ahead(Lattices.game()) * 2.0
	# The name of a unit a row of which stands in `section`, far from her door: what a swap there
	# replaces. "" where the section holds none.
	var held_in := func(section: Location) -> String:
		var rect := map.tile_rect_to_world(section.tiles())
		for one in drew:
			for k in one.ids.size():
				if one.places[k] != Vector2.INF and rect.has_point(one.places[k]) \
						and one.places[k].distance_to(_home()) > far:
					return one.name
		return ""
	var kept := _start()
	var chosen: Location = null
	var across: EventPlan = null
	var its_unit: PlacementUnit = null
	for section in events.walk_events().locations().sections_in(
			PlacementView.View.ROUTE_ADJACENT):
		var name: String = held_in.call(section)
		if name == "":
			continue
		across = EventScheduler.across_the_section(def, events.plan_builder(), map, section,
				RandomNumberGenerator.new())
		if across != null:
			chosen = section
			its_unit = _named(kept, name)
			break
	t.check(chosen != null and its_unit != null and not its_unit.is_drawn(),
			"a route-adjacent section far from her door holds a row of a unit not yet drawn")
	if chosen == null or its_unit == null:
		return
	var told: Array[String] = []
	events.use_body_listener(func(tiles: Array[Vector2i]) -> void:
		told.append(str(tiles)))
	var swapped := events.swap_in_a_section(chosen, across)
	var across_footprint := EventSpawner.footprint_of(
			BodyStance.of(map, across.row(), across.placed_at(),
			across.faces()))
	t.check(not across_footprint.is_empty() and str(across_footprint) in told,
			"the swap tells the crowd's listener the roadblock's footprint, as a drawn body is told")
	t.check(swapped != null and its_unit.is_drawn(),
			"the swap draws the section's unit before its roadblock stands")
	events.draw_the_ground_round(Vector2.ZERO, INF)
	t.check(Rig.what_the_units_drew(map, kept) == _whole and _whole != "",
			"and with the rest of the day drawn, every unit drew what it draws on the day drawn "
			+ "whole")
	var left := 0
	for plan in events.walk_events().placed_within(map.tile_rect_to_world(chosen.tiles())):
		if plan != across:
			left += 1
	t.check(left == 0, "with what the section held spent (%d left standing)" % left)

## **The walk's reach is told what a unit draws** (`EventsAhead._take_what_was_drawn()`,
## `DayReach.shut_more()`): the ground a far unit's body stands on is open in the walk's reach
## until the unit draws, and shut once it has, so whoever asks whether she can be sent somewhere
## is answered over the bodies drawn so far.
func _test_the_walks_reach_is_told_what_a_unit_draws(t: TestRunner) -> void:
	var events := _stage.events()
	var map := _stage.map()
	var a_body := func(one: _Drew, k: int) -> bool:
		return one.obstructs[k]
	var far_row := _a_far_row(_the_day_drawn_whole(), a_body, _home())
	t.check(not far_row.is_empty(), "the day drawn whole holds a body far from her door")
	if far_row.is_empty():
		return
	var one: _Drew = far_row[0]
	var under := map.world_to_tile(one.places[far_row[1]])
	var kept := _start()
	var unit := _named(kept, one.name)
	var reach := events.walk_events().reach()
	var open_before := unit != null and not unit.is_drawn() and not reach.is_shut(under)
	events.draw_the_ground_round(one.bounds.get_center(), 1.0)
	t.check(open_before and unit.is_drawn() and reach.is_shut(under),
			"the ground under a far unit's %s is open in the walk's reach until the unit draws, "
			% one.ids[far_row[1]] + "and shut once it has")

## **A day started twice stands the same rows on the same tiles** (PLAYTEST-119 27;
## `docs/MECHANICS.md`, "A retry is the same day"): the dawn plans before she can move, and the
## units round where she starts draw before she can either, so day 4 started a second time, after a
## walk east on the first start, plans from nothing the first start or the walk left in the manager
## or on the map. That the units the walk draws are the same whatever her path is the next test's.
func _test_a_day_started_twice_stands_the_same_rows(t: TestRunner) -> void:
	var events := _stage.events()
	events.stream_within(Tuning.EVENT_STREAM_RADIUS)
	var home := _stage.map().doorstep_world_position()
	var rig := Rig.walker(t, _stage, home)
	var started: Array[String] = []
	for start in 2:
		Rig.start(_stage, 4)
		events.use_player(rig)
		var placed: Array[EventPlan] = []
		for plan in events.plans():
			if plan.is_placed():
				placed.append(plan)
		started.append(_where_they_stand(placed))
		if start == 0:
			rig.global_position = home
			var each := func(_n: int) -> void:
				rig.velocity = Vector2.RIGHT * Tuning.WALK_SPEED
				rig.global_position += rig.velocity * Rig.WALK_STEP
			await PhysicsTicks.pass_ticks(t, 60, each, Rig.WALK_SCALE)
	t.check(started[0] == started[1] and started[0] != "",
			"started twice, day 4 stands the same rows on the same tiles")
	events.use_player(null)
	rig.free()

## **Two walks draw the same day** (`UnitDraw`, `EventsAhead.draw_what_comes_near()`): day 4
## started at her door with a played day's stream radius, walked east for 60 ticks through the
## manager's own tick, then started again and walked south, draws every unit the start left undrawn
## the same, row for row and tile for tile, once the rest of the day is drawn
## (`EventManager.draw_the_ground_round()`); and each walk drew some of those units before the
## rest, in an order of its own. A row handed to her walk reads as `row@walk`, wherever her walk
## has since sited it. A walk too short for the director to site anything, so no beat is laid and
## it does not cover a unit a beat stands in or beside, which draws by her path on purpose: one long
## enough for a crew to stand on her way is in `test_event_manager_units.gd`, with what its units
## draw held against the day drawn whole. Neither covers the moments, the rows her route's bag rigs
## and the rows a mark rigs just ahead of her, which follow her walk on purpose.
func _test_two_walks_draw_the_same_day(t: TestRunner) -> void:
	var events := _stage.events()
	events.stream_within(Tuning.EVENT_STREAM_RADIUS)
	var home := _stage.map().doorstep_world_position()
	var rig := Rig.walker(t, _stage, home)
	var readings: Array[String] = []
	var drawn_on_the_walk: Array[String] = []
	for heading: Vector2 in [Vector2.RIGHT, Vector2.DOWN]:
		Rig.start(_stage, 4, [], home)
		events.use_player(rig)
		rig.global_position = home
		var kept := events.walk_events().unit_draw().units().undrawn_within(Vector2.ZERO, INF)
		var each := func(_n: int) -> void:
			rig.velocity = heading * Tuning.WALK_SPEED
			rig.global_position += rig.velocity * Rig.WALK_STEP
		await PhysicsTicks.pass_ticks(t, 60, each, Rig.WALK_SCALE)
		var drawn: Array[String] = []
		for unit in kept:
			if unit.is_drawn():
				drawn.append(unit.name())
		drawn.sort()
		drawn_on_the_walk.append(", ".join(drawn))
		events.draw_the_ground_round(Vector2.ZERO, INF)
		readings.append(Rig.what_the_units_drew(_stage.map(), kept))
	t.check(readings[0] == readings[1] and readings[0] != "",
			"walked east and walked south, day 4's units draw the same rows on the same tiles")
	t.check(drawn_on_the_walk[0] != "" and drawn_on_the_walk[1] != ""
			and drawn_on_the_walk[0] != drawn_on_the_walk[1],
			"and each walk drew some of them on the way, not the same ones (east %s; south %s)"
					% drawn_on_the_walk)
	events.use_player(null)
	rig.free()

## Each of `plans` as its row and the place it was put, in order.
static func _where_they_stand(plans: Array[EventPlan]) -> String:
	var parts: Array[String] = []
	for plan in plans:
		parts.append("%s@%s" % [plan.row_id(), plan.placed_at()])
	return ";".join(parts)

# --------------------------------------------------------------- working ahead ---

## The clocks the manager is handed, by how they spend the budget.
enum Clock {
	## Never spent: a frame works ahead until nothing is left to work out.
	NEVER_SPENT,
	## A thousand microseconds a read: the budget is spent after the first step of a tick.
	ONE_STEP_A_TICK,
	## Spent by the tick's own reads, before any step: no work ahead.
	NO_ROOM,
	## Never spent, but every tick is a second tick of one frame: only the first works ahead.
	SECOND_TICKS,
	## None handed: the engine's clock and process frame.
	ENGINE,
}

## Hands the manager the clock of `kind`; `ticks[0]` is the tick a walk is at, which is a frame of its
## own where the clock gives each tick one.
func _hand_in_the_clock(kind: Clock, ticks: Array[int]) -> void:
	var events := _stage.events()
	var reads: Array[int] = [0]
	var per_tick := func() -> int: return ticks[0]
	var one_frame := func() -> int: return 7
	var never := func() -> int: return 0
	var by_the_read := func(microseconds: int) -> Callable:
		return func() -> int:
			reads[0] += 1
			return reads[0] * microseconds
	match kind:
		Clock.NEVER_SPENT:
			events.use_clock(never, per_tick)
		Clock.ONE_STEP_A_TICK:
			events.use_clock(by_the_read.call(1000), per_tick)
		Clock.NO_ROOM:
			events.use_clock(by_the_read.call(5000), per_tick)
		Clock.SECOND_TICKS:
			events.use_clock(never, one_frame)
		_:
			events.use_clock(Callable(), Callable())

## How many units a walk of `_walk_and_read()` drew at their turn from a draw worked out ahead that
## was still good (a guard that a comparison of walks is not vacuous), counted by the last walk.
var _served_by_a_kept_draw := 0

## How many crews the walks that compare days lay before they stop, and the longest they walk.
const CREWS_COMPARED := 2
const WORK_AHEAD_WALK_SECONDS := 120.0

## One walk of the day, read: she starts at the head of the day's longest route out and walks it out
## and back through the manager's own tick until her walk has laid `CREWS_COMPARED` poster crews,
## and the walk is read as the ticks at which the count of drawn units moved and to what, where the
## crews stand, and what every unit drew once the rest of the day is drawn.
func _walk_and_read(t: TestRunner, ticks: Array[int]) -> String:
	var events := _stage.events()
	var kept := _start_as_played()
	var route := Rig.longest_route_out(_stage, DAY)
	var back := route.duplicate()
	back.reverse()
	route.append_array(back)
	var rig := Rig.walker(t, _stage, route[0])
	_walker.rig = rig
	_walker.route = route
	_walker.next = 0
	ticks[0] = 0
	var crews: Array[EventPlan] = []
	var changes := ""
	var drawn_before := 0
	var walked := 0.0
	var draw := events.walk_events().unit_draw()
	_served_by_a_kept_draw = 0
	while _walker.next < route.size() and walked < WORK_AHEAD_WALK_SECONDS \
			and crews.size() < CREWS_COMPARED:
		var ready: Array[PlacementUnit] = []
		for unit in kept:
			if not unit.is_drawn() and draw.readiness(unit) == UnitDraw.Readiness.READY:
				ready.append(unit)
		await PhysicsTicks.pass_ticks_faster(t, 1, PhysicsTicks.FASTER, Callable(), Rig.WALK_SCALE)
		for unit in ready:
			if unit.is_drawn():
				_served_by_a_kept_draw += 1
		ticks[0] += 1
		walked += Rig.WALK_STEP
		var drawn := 0
		for unit in kept:
			if unit.is_drawn():
				drawn += 1
		if drawn != drawn_before:
			changes += "%d:%d;" % [ticks[0], drawn]
			drawn_before = drawn
		for plan in events.plans():
			if plan.row().is_handed_to_her_walk() and plan.is_placed() and not crews.has(plan):
				crews.append(plan)
	_walker.rig = null
	events.draw_the_ground_round(Vector2.ZERO, INF)
	var reading := "%s|%s|%s" % [changes, _where_they_stand(crews),
			Rig.what_the_units_drew(_stage.map(), kept)]
	events.use_player(null)
	rig.free()
	return reading

## **Working ahead changes nothing she can meet** (`EventsAhead._work_ahead()`, `UnitDraw`): the
## same day walked four times, under a clock that never spends the budget, one that spends it after
## a step a tick, one for which every tick is a second tick of its frame, and the engine's, draws
## the same units on the same ticks, lays its crews in the same places and stands the same rows on
## the same tiles, the units' draws being worked out ahead of their turn in one and not in another.
func _test_working_ahead_changes_nothing_she_can_meet(t: TestRunner) -> void:
	var events := _stage.events()
	var ticks: Array[int] = [0]
	var readings: Array[String] = []
	var served_when_never_spent := 0
	for kind: Clock in [Clock.NEVER_SPENT, Clock.ONE_STEP_A_TICK, Clock.SECOND_TICKS, Clock.ENGINE]:
		_hand_in_the_clock(kind, ticks)
		readings.append(await _walk_and_read(t, ticks))
		if kind == Clock.NEVER_SPENT:
			served_when_never_spent = _served_by_a_kept_draw
	events.use_clock(Callable(), Callable())
	var alike := true
	var first_difference := ""
	for i in readings.size():
		alike = alike and readings[i] == readings[0]
		if readings[i] != readings[0] and first_difference == "":
			var mine := readings[i].split("|")
			var theirs := readings[0].split("|")
			for part in mine.size():
				if mine[part] != theirs[part]:
					first_difference = "walk %d differs in %s" % [i, ["the ticks units drew on",
							"where the crews stand", "what the units drew"][part]]
					break
	t.check(alike, "the same walk under four clocks draws the same units on the same ticks, lays its "
			+ "crews in the same places and stands the same rows (%s)" % first_difference)
	var parts := readings[0].split("|")
	t.check(parts[0] != "" and parts[1] != "" and parts[2] != "",
			"and the walk drew units on its way, laid crews and drew rows to compare")
	t.check(served_when_never_spent > 0,
			"and under the clock that never spends the budget a kept draw served a unit's turn (%d)"
			% served_when_never_spent)

## **A unit beyond the band is worked out before its turn, and its turn begins no draw**: she walks
## east under a clock that never spends the budget; some unit that has not drawn is worked out on
## the way, and the run log names no unit drawn on a tick with its draw not worked out. Under a clock
## the tick's own reads spend, nothing is worked out and every unit drawn beyond the stream radius
## is named.
func _test_a_unit_beyond_the_band_is_worked_out_before_its_turn(t: TestRunner) -> void:
	var events := _stage.events()
	var named := {}
	var worked_out := {}
	var first_named := ""
	for kind: Clock in [Clock.NEVER_SPENT, Clock.NO_ROOM]:
		_lines.clear()
		var kept := _start_as_played()
		var ticks: Array[int] = [0]
		_hand_in_the_clock(kind, ticks)
		var draw := events.walk_events().unit_draw()
		var rig := Rig.walker(t, _stage, _home())
		var worked: Array[int] = [0]
		var each := func(n: int) -> void:
			ticks[0] = n
			rig.velocity = Vector2.RIGHT * Tuning.WALK_SPEED
			rig.global_position += rig.velocity * Rig.WALK_STEP
			for unit in kept:
				if not unit.is_drawn() and draw.is_worked_out(unit):
					worked[0] += 1
		await PhysicsTicks.pass_ticks(t, 150, each, Rig.WALK_SCALE)
		var lines := 0
		for line in _lines:
			if line.begins_with("ahead ") and line.contains(" is drawn on a tick with its draw "):
				lines += 1
				first_named = line
		named[kind] = lines
		worked_out[kind] = worked[0]
		events.use_player(null)
		rig.free()
	events.use_clock(Callable(), Callable())
	t.check(int(worked_out[Clock.NEVER_SPENT]) > 0,
			"under a clock that never spends the budget, units that have not drawn are worked out "
			+ "on the way (%d reads of one)" % int(worked_out[Clock.NEVER_SPENT]))
	t.check(int(named[Clock.NEVER_SPENT]) == 0,
			"and no unit is drawn on a tick with its draw not worked out (%d named, the last: %s)"
			% [int(named[Clock.NEVER_SPENT]), first_named])
	t.check(int(worked_out[Clock.NO_ROOM]) == 0 and int(named[Clock.NO_ROOM]) > 0,
			"under a clock the tick's own reads spend, nothing is worked out and the run log names "
			+ "the units drawn at their turn (%d worked out, %d named)"
			% [int(worked_out[Clock.NO_ROOM]), int(named[Clock.NO_ROOM])])

## **The budget decides how many steps fit a frame** (`EventsAhead._work_ahead()`): put down far from
## her door beside units that have not drawn, with a clock that advances a set amount a read (the
## tick's start, the check that anything is left of the budget, and one read after each step), a tick
## takes the step that ends past the budget and no further, none where the tick's own reads spent
## it, and none on a second tick of its frame.
func _test_the_budget_decides_how_many_steps_fit_a_frame(t: TestRunner) -> void:
	var events := _stage.events()
	var far_row := _a_far_row(_the_day_drawn_whole(), func(_one: _Drew, _k: int) -> bool:
		return true, _home())
	t.check(not far_row.is_empty(), "the day drawn whole holds a row far from her door")
	if far_row.is_empty():
		return
	var far: Vector2 = (far_row[0] as _Drew).places[far_row[1]]
	var asked := {}
	for microseconds: int in [5000, 1000, 700]:
		_start()
		var reads: Array[int] = [0]
		var frames: Array[int] = [1000 + microseconds]
		events.use_clock(func() -> int:
			reads[0] += 1
			return reads[0] * microseconds, func() -> int: return frames[0])
		var rig := Rig.walker(t, _stage, far)
		await PhysicsTicks.pass_ticks(t, 1)
		asked[microseconds] = reads[0]
		var worked := 0
		for unit in _units().undrawn_within(far, INF):
			if events.walk_events().unit_draw().is_worked_out(unit) \
					or events.walk_events().unit_draw().readiness(unit) == UnitDraw.Readiness.UNDER_WAY:
				worked += 1
		asked["worked %d" % microseconds] = worked
		if microseconds == 1000:
			var before_the_second := reads[0]
			await PhysicsTicks.pass_ticks(t, 1)
			asked["second tick"] = reads[0] - before_the_second
		events.use_player(null)
		rig.free()
	events.use_clock(Callable(), Callable())
	t.check(asked[5000] == 2 and asked["worked 5000"] == 0,
			"a tick whose own reads spent the budget reads the clock to begin and to check, and "
			+ "works on nothing (%d reads, %d units)" % [asked[5000], asked["worked 5000"]])
	t.check(asked[1000] == 3 and int(asked["worked 1000"]) > 0,
			"a budget spent after one step takes that step and no more: three reads (%d), and "
			% asked[1000] + "a draw is under way or worked out (%d)" % int(asked["worked 1000"]))
	t.check(asked[700] == 4,
			"a step that ends within the budget is followed by another: four reads (%d)" % asked[700])
	t.check(asked["second tick"] == 1,
			"a second tick of the same frame reads the clock once, to begin, and works on nothing "
			+ "(%d reads)" % asked["second tick"])

## **A beat laid in a unit whose draw is kept is drawn round** (`UnitDraw`): a crew laid on a
## location of a far unit after its draw was worked out ahead makes the draw stale, which is
## dropped, and the unit draws round the crew as it does when the crew stood there first: the same
## rows on the same tiles, each at the day's spacing from the crew.
func _test_a_beat_laid_in_a_kept_draws_unit_is_drawn_round(t: TestRunner) -> void:
	var events := _stage.events()
	var map := _stage.map()
	var drew := _the_day_drawn_whole()
	var far_row := _a_far_row(drew, func(one: _Drew, _k: int) -> bool: return one.ids.size() >= 3, _home())
	t.check(not far_row.is_empty(), "the day drawn whole holds a unit of three rows or more far from her door")
	if far_row.is_empty():
		return
	var name: String = (far_row[0] as _Drew).name
	var readings: Array[String] = []
	var nearest := INF
	var dropped := false
	var stale := false
	var rows := 0
	for ahead: bool in [true, false]:
		var kept := _start()
		var unit := _named(kept, name)
		var draw := events.walk_events().unit_draw()
		if ahead:
			while not draw.is_worked_out(unit):
				draw.work_ahead_towards(unit, func() -> bool: return false)
		var location := unit.locations()[0]
		var beat := EventPlan.new(Shipped.rows().by_id("poster_crew"), location.centre())
		events.walk_events().locations().take_for_her_walk(location, beat)
		if ahead:
			stale = draw.readiness(unit) == UnitDraw.Readiness.STALE
			for _i in 40:
				dropped = dropped or draw.read_one_again()
		events.draw_the_ground_round(unit.bounds().get_center(), 1.0)
		readings.append(Rig.what_the_units_drew(map, [unit] as Array[PlacementUnit]))
		for plan in unit.drawn():
			if plan.is_placed():
				rows += 1
				nearest = minf(nearest, plan.gap_to(beat))
	t.check(stale, "the draw worked out before the crew was laid is named stale at the unit's turn")
	t.check(dropped, "the draw worked out before the crew was laid is dropped when it is read again")
	t.check(readings[0] == readings[1] and readings[0] != "",
			"and the unit draws what it draws with the crew standing there first")
	t.check(rows > 0 and nearest >= EventScheduler.EVENT_SPACING_ANY,
			"each row at the day's spacing from the crew (%d rows, the nearest %.0fpx)"
			% [rows, nearest])

## **A day started again with a draw under way starts clean**: a draw begun and stopped after a
## step is gone with the day it was begun on (`WalkEvents.take()`), the new day holds none, and
## drawn whole it draws what the day drawn whole does.
func _test_a_day_started_again_with_a_draw_under_way_starts_clean(t: TestRunner) -> void:
	var events := _stage.events()
	_the_day_drawn_whole()
	var kept := _start()
	var draw := events.walk_events().unit_draw()
	var under_way := false
	for unit in kept:
		draw.work_ahead_towards(unit, func() -> bool: return true)
		under_way = under_way or draw.readiness(unit) == UnitDraw.Readiness.UNDER_WAY
		if under_way:
			break
	t.check(under_way, "a draw is under way after a step")
	var again := _start()
	var fresh := events.walk_events().unit_draw()
	var held := 0
	for unit in again:
		if fresh.is_worked_out(unit) or fresh.readiness(unit) == UnitDraw.Readiness.UNDER_WAY:
			held += 1
	t.check(fresh != draw and held == 0, "the day started again holds no draw, worked out or "
			+ "under way (%d)" % held)
	events.draw_the_ground_round(Vector2.ZERO, INF)
	t.check(Rig.what_the_units_drew(_stage.map(), again) == _whole and _whole != "",
			"and drawn whole it draws what the day drawn whole does")

## **The units along the way a task will have confirmed are worked out ahead** (`EventsAhead`, the
## way `DayReach.keep_a_way_ahead_to()` is told of): put down at her door under a clock that never
## spends the budget, a unit far beyond what her own place asks for (and what the units it waits for
## ask) is not worked out where no way is kept, and is where a way to a reached tile beside one of its
## rows is kept; and the day drawn after, whole, is the day drawn whole without it, the kept draws
## used only where their units read the same. The unit is not picked by where the day happens to lay
## it: it is the first of the day's far units that the day with no way kept leaves neither drawn nor
## worked out, which says the work ahead stops short of the far units of the day at all (a check says
## that some far unit is left). One drawn there is none to pick: a draw near her door first draws every
## touching unit of lower rank, and such a chain can run to the map's far corner.
func _test_the_units_along_a_way_a_task_will_confirm_are_worked_out_ahead(t: TestRunner) -> void:
	var well_beyond := Tuning.EVENT_STREAM_RADIUS + UnitDraw.draw_ahead(Lattices.game()) * 2.0 + 1000.0
	var far_tiles := {}
	for one in _the_day_drawn_whole():
		for k in one.ids.size():
			if one.places[k] != Vector2.INF and one.places[k].distance_to(_home()) > well_beyond:
				far_tiles[one.name] = _stage.map().world_to_tile(one.places[k])
				break
	var far_units: Array[String] = []
	far_units.assign(far_tiles.keys())
	t.check(not far_units.is_empty(), "the day drawn whole holds a unit with a row far from her door")
	if far_units.is_empty():
		return
	var without := await _work_ahead_with_a_way_kept_to(t, Vector2i(-1, -1), far_units)
	var left_without: Dictionary = without["left"]
	var far_unit := ""
	for name in far_units:
		if bool(left_without[name]):
			far_unit = name
			break
	t.check(far_unit != "", "with no way kept, some unit far from her door is neither drawn nor worked out (%d far units)"
			% far_units.size())
	if far_unit == "":
		return
	var kept := await _work_ahead_with_a_way_kept_to(t, far_tiles[far_unit], far_units)
	var worked: Dictionary = kept["worked"]
	var place: Vector2i = kept["place"]
	t.check(place != Vector2i(-1, -1), "a tile is reached near the far row (%s)" % place)
	t.check(bool(worked[far_unit]),
			"with a way kept to a tile beside the far row, its unit is worked out ahead")
	t.check(without["day"] == _whole and kept["day"] == _whole,
			"and the day drawn after is the day drawn whole, with the way kept or not")

## The day started at her door under a clock that never spends the budget and walked for 120 ticks,
## with a way kept ahead to the reached tile nearest `toward` (a tile, `Vector2i(-1, -1)` for none).
## Answers `"worked"`, whether each of the units named `names` has its draw worked out and is not
## drawn; `"left"`, whether each has neither; `"place"`, the tile the way is kept to; and `"day"`, what every unit drew once the rest of
## the day is drawn.
func _work_ahead_with_a_way_kept_to(t: TestRunner, toward: Vector2i, names: Array[String]) -> Dictionary:
	var events := _stage.events()
	var kept := _start()
	var ticks: Array[int] = [0]
	_hand_in_the_clock(Clock.NEVER_SPENT, ticks)
	var reach := events.walk_events().reach()
	var place := Vector2i(-1, -1)
	if toward != Vector2i(-1, -1):
		var nearest := 1000000
		for dx in range(-20, 21):
			for dy in range(-20, 21):
				var at := toward + Vector2i(dx, dy)
				if absi(dx) + absi(dy) < nearest and reach.reaches(at):
					nearest = absi(dx) + absi(dy)
					place = at
		reach.keep_flooded_ahead()
		reach.keep_a_way_ahead_to(place)
	var draw := events.walk_events().unit_draw()
	var rig := Rig.walker(t, _stage, _home())
	var each := func(n: int) -> void:
		ticks[0] = n
	await PhysicsTicks.pass_ticks(t, 120, each)
	var worked := {}
	var left := {}
	for unit in kept:
		if names.has(unit.name()):
			left[unit.name()] = not unit.is_drawn() and not draw.is_worked_out(unit)
			worked[unit.name()] = not unit.is_drawn() and draw.is_worked_out(unit)
	events.draw_the_ground_round(Vector2.ZERO, INF)
	var day := Rig.what_the_units_drew(_stage.map(), kept)
	events.use_player(null)
	rig.free()
	events.use_clock(Callable(), Callable())
	return {"worked": worked, "left": left, "place": place, "day": day}
