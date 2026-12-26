extends "res://tests/resistance_rig.gd"
## M188: a relocated mark is never placed in an alley she cannot reach, and day 11 puts up a mast near the mark when none is near.
##
## **A real city, for a stated reason**: the case that a relocated mark is never placed in an
## alley she cannot reach reads which alleys a day's real plan, its closures and the bodies its
## events stand leave her; a fake would have to answer that, and the answer is what the case
## checks. The day-11 case checks a chain that runs through a day's real plan on two real cities:
## the director sends the task to a mast the manager has just generated (`EventManager.queue_a_mast()`)
## where no planned mast stands near the mark, reaching it silences it and records its scar, and the
## dawns of the next day and of the last night plan their masts from that scar. What the manager's
## acceptance refuses is `tests/test_masts.gd`'s, and the case asks only that the chain holds over
## the day's real plan. The case of a scarred mast planned again only where the day leaves it room stands the
## city on a drawn map (`DrawnStreetMap`) with her home on a block and two scars written through the
## run (`GivenRun.scars()`), since what it asks of the dawn is exact on any city.

const ResistanceReads := preload("res://tests/resistance_reads.gd")

func run(t: TestRunner) -> void:
	_test_day_eleven_puts_up_a_mast_near_the_mark_when_none_is_near(t)
	_test_a_scarred_mast_is_planned_again_only_where_the_day_leaves_it_room(t)
	_test_a_relocated_mark_is_never_placed_in_an_alley_she_cannot_reach(t)
	_free_city()

## feathery-marmot, day 11 — *"Now just add a new mast close by"* (the player, 2026-10-03, quiet-yak, inbox #486, on a
## mark with no live mast near it). On two cities, day 11 is planned the way a played day is and
## its mark read standing on it: where no planned mast stands where her paths reach in the circle,
## the task goes to a mast the scheduler has just generated near her (`EventManager.queue_a_mast()`)
## — a `loudspeaker` plan under `DawnMasts.added_mast_id()`, on the edge of the circle and out
## of her view — or, where the scheduler's acceptance refused all of it, the nearest live mast.
## Reaching it silences it and records its scar; day 14's sabotage (`silence_all_masts()`) puts
## out a mast queued afresh and lit; and the next day's and the last night's masts, planned
## from the scars, stand it again at its own foot, silenced, on a day that leaves it room.

func _test_day_eleven_puts_up_a_mast_near_the_mark_when_none_is_near(t: TestRunner) -> void:
	var added := [0]
	var room_days := [0]
	for seed_value: int in [SEED, 90210]:
		# A city and a run of its own for every seed: the scar the task leaves is this run's.
		_build_city_in_a_new_run(t, seed_value)
		var read := _read_the_mark_on(t, 11, seed_value)
		var director: ResistanceDirector = read[0]
		var mark: Vector2 = read[1]
		var player: Stroller = read[2]
		var circle := _edge_of_her_circle(director, mark)
		var edge: Dictionary = circle[0]
		var inside: Dictionary = circle[1]
		var site_near := false
		var reach := ResistanceReads.day_reachability(_city)
		# The task's mast, by the public link: the contact stands on its foot.
		var added_plan: EventPlan = null
		for plan in RunCity.events(_city).plans():
			if plan.row_id() == "loudspeaker" and plan.mast_id().begins_with("added-") \
					and RunCity.events(_city).mast_foot(plan.mast_id()).distance_to(
					director.contact_position()) < 0.5:
				added_plan = plan
		for plan in RunCity.events(_city).plans():
			if plan.row_id() != "loudspeaker" or plan.mast_id().begins_with("added-") or plan.is_silenced():
				continue
			var foot_tile := _city.map().world_to_tile(plan.placed_at())
			# The tile she touches it from: the first beside the foot she can stand on, the
			# order `_place_at_a_mast()` asks them in.
			for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var next := foot_tile + side
				if not SpawnSiting.is_legal_ground(_city.map(), next,
						_walled_alleys()) or _city.map().is_obstructed(next) \
						or not ResistanceReads.reaches_home(reach, next):
					continue
				if edge.has(next) or inside.has(next):
					site_near = true
				break
		if not site_near and added_plan != null:
			added[0] += 1
			var mast_id := added_plan.mast_id()
			var foot := RunCity.events(_city).mast_foot(mast_id)
			t.check(foot != Vector2.INF and edge.has(_city.map().world_to_tile(foot)),
					"seed %d: the mast put up for the task stands where her path reaches the circle's edge"
					% seed_value)
			t.check(not _would_show(ResistanceDirector.TASK_BOX, foot),
					"seed %d: and out of her view" % seed_value)
			# Her touch on the task's contact, which silences the mast it stands at.
			director.contact().complete_now()
			var scarred := false
			for scar: Dictionary in _run.attempt_spend().scars():
				if String(scar["id"]) == DawnMasts.SILENCED_MAST \
						and (scar["position"] as Vector2).distance_to(foot) < 1.0:
					scarred = true
			t.check(scarred and added_plan.is_silenced(),
					"seed %d: reaching it silences it and records its scar" % seed_value)
			t.check(RunCity.events(_city).plans().has(added_plan),
					"seed %d: the task went to the mast put up for it, one of the day's plans"
					% seed_value)
			# Day 14's sabotage: a mast queued afresh and lit (the call the task makes) is put out
			# by `silence_all_masts()`.
			var offered: Array[Vector2i] = []
			for tile: Vector2i in edge:
				offered.append(tile)
			for tile: Vector2i in inside:
				offered.append(tile)
			var fresh := RunCity.events(_city).queue_a_mast(offered)
			t.check(fresh != null and not fresh.is_silenced(),
					"seed %d: a mast queued afresh is lit" % seed_value)
			RunCity.events(_city).silence_all_masts()
			t.check(fresh != null and fresh.is_silenced(),
					"seed %d: day 14's sabotage puts out the queued mast too" % seed_value)
			# The same night as the game plans it: the mast is there unless that night's
			# closures, holds or district doors leave it no room, and then it is absent.
			_plan_the_day(14, seed_value)
			var on_day_14 := false
			for plan in RunCity.events(_city).plans():
				if plan.mast_id() == mast_id and plan.is_silenced():
					on_day_14 = true
			var no_room := _the_day_leaves_no_room_for(foot)
			if not no_room:
				room_days[0] += 1
			t.check(on_day_14 == not no_room,
					"seed %d: and on the real last night it stands exactly where the night leaves room (%s)"
					% [seed_value, "room" if not no_room else "no room"])
			# Day 12, planned the same way: the scarred mast stands again at its own foot,
			# silenced, unless that day leaves it no room. Absent on such a day is the rule
			# (`DawnMasts` plans a scar under the refusals a site is planned under), not a miss.
			_plan_the_day(12, seed_value)
			var stands_again := false
			for plan in RunCity.events(_city).plans():
				if plan.mast_id() == mast_id and plan.is_silenced() \
						and plan.placed_at().distance_to(foot) < 1.0:
					stands_again = true
			var no_room_on_12 := _the_day_leaves_no_room_for(foot)
			t.check(stands_again == not no_room_on_12,
					"seed %d: and the next day stands it again, silenced, exactly where it leaves room (%s)"
					% [seed_value, "room" if not no_room_on_12 else "no room"])
		elif not site_near:
			# The scheduler may refuse every tile it was offered — its acceptance, not the
			# director's — and then the nearest live mast is the task's, which the director says.
			var generated := 0
			for plan in RunCity.events(_city).plans():
				if plan.row_id() == "loudspeaker" and plan.mast_id().begins_with("added-"):
					generated += 1
			var stands_on := ResistanceReads.mast_at(director, RunCity.events(_city))
			t.check(generated == 0 and stands_on != "" and not stands_on.begins_with("added-"),
					"seed %d: no mast near the mark, none generated (%d), and the nearest stands in"
					% [seed_value, generated])
		player.free()
		director.free()
	_free_city()
	t.check(added[0] > 0, "some city had no mast near its day-11 mark, so one was put up (%d)"
			% added[0])
	t.check(room_days[0] > 0, "some seed's last night left the mast room, so it was planned (%d)"
			% room_days[0])

## **A scarred mast is planned again where the day leaves it room and not where it leaves none**
## (`DawnMasts`): on a city drawn with her home on block `_MAST_HOME`, two masts she silenced on day 11
## stand in the run's scars, one on a street tile and one on the home block's ground, where nothing is
## placed (`CityMap.is_on_home_block()`). Day 12, planned in the day's real order, stands the first
## again at its own foot, silenced, and leaves the second absent.
func _test_a_scarred_mast_is_planned_again_only_where_the_day_leaves_it_room(t: TestRunner) -> void:
	var map := DrawnStreetMap.drawn(_MAST_MAIN_ROAD, [], [], _MAST_HOME)
	var run := _build_city_on_a_map_in_a_new_run(t, map)
	var with_room := _city.map().tile_to_world(_mast_room_tile())
	var crowded := _city.map().tile_to_world(_mast_home_tile())
	var scars: Array[Dictionary] = []
	for foot: Vector2 in [with_room, crowded]:
		scars.append({"id": DawnMasts.SILENCED_MAST, "position": foot, "since_day": 11})
	GivenRun.scars(run, scars)
	_plan_the_day(12, SEED)
	t.check(not _the_day_leaves_no_room_for(with_room) and _the_day_leaves_no_room_for(crowded),
			"the case is real: day 12 leaves the street tile room and the home block's tile none")
	t.check(_silenced_mast_stands_at(with_room),
			"day 12 stands the scarred mast again at its foot, silenced, where the day leaves it room")
	t.check(not _silenced_mast_stands_at(crowded),
			"and leaves the one scarred on the home block absent")
	_free_city()

## Whether the day just planned has a silenced mast of the scar's making standing at `foot`.
func _silenced_mast_stands_at(foot: Vector2) -> bool:
	for plan in RunCity.events(_city).plans():
		if plan.mast_id() == DawnMasts.added_mast_id(foot) and plan.is_silenced() \
				and plan.placed_at().distance_to(foot) < 1.0:
			return true
	return false

## The drawn city of the case above: the main road on corridor 8, her home on block `_MAST_HOME`, a street
## tile far from it and from the main road's masts, and a tile of the home block's own ground.
const _MAST_MAIN_ROAD := 8
const _MAST_HOME := Vector2i(3, 5)

## The street tile: the second row of the street running east-west at row 6, at the first column of the blocks after
## the street running north-south at column 1.
static func _mast_room_tile() -> Vector2i:
	return Vector2i(Lattices.up().end_of(1), Lattices.across().start_of(6) + 1)

## The home block's tile: three columns and four rows into it.
static func _mast_home_tile() -> Vector2i:
	return Lattices.game().block_rect(_MAST_HOME).position + Vector2i(3, 4)

## Whether the day just planned on the test city refuses a mast at `foot`: its tile closed, held or
## on the home block, or a district door's checkpoint within the gap and a mast's field of it
## (`DoorClearanceRule.clear_of_the_doors()`, the check the planning makes of every mast).
func _the_day_leaves_no_room_for(foot: Vector2) -> bool:
	var tile := _city.map().world_to_tile(foot)
	if _city.map().is_closed(tile) or _city.map().is_held_at(tile) or _city.map().is_on_home_block(tile):
		return true
	var doors := PackedVector2Array()
	var region_plan: RegionPlan = _city.streets().region_plan()
	if region_plan:
		for body in region_plan.door_plans():
			doors.append(body.placed_at())
	return not DoorClearanceRule.clear_of_the_doors(foot, PackedVector2Array(), doors,
			Shipped.rows().mast().field_reach())

## Plans `day` on the test city in the real day order (closures, then events), from the run's own
## scars: what the game does at that day's dawn.
func _plan_the_day(day: int, seed_value: int) -> void:
	var state := _run.attempt_spend().block_arcs()
	state.reset()
	state.begin_day(_city.map().plans_by_block(), day)
	_city.start_day(state, day, _rng(day, "closures", seed_value))
	RunCity.events(_city).start_day(DaySpec.for_day(day), _rng(day, "events", seed_value), [],
			_city.map().doorstep_world_position())

## downy-otter, "a mark is never placed in an alley she cannot reach" (*"also a mark should never
## be placed in an alley that is not reachable (ie sealed off)"*, olive-koala statement 9), on the
## relocation path: the relocation asks `_reachable_from_home()` over the day's reach
## (`DayReach`), worked out once as the walk starts. Asked here from every tenth
## sidewalk tile of two cities, over every mark day, the way a mark relocating mid-walk is placed —
## her stroller set down there and one tick (`_relocate_round()`), the mark read off the street —
## and every answer is checked two ways: against `_day_reachability()`, the same rule the director
## keeps (every obstructing or lethal plan's disc and the day's closures), built afresh; and against
## a plain walk from the doorstep over walkable ground minus `CityMap.closed_tile_set()`,
## `soft_sealed_tiles` and `obstructed_tiles` — the per-tile record of where a body stands, a
## second source the director's discs do not read. Two seeds and a tenth of the sidewalks keep the
## cost down: a relocation is linear in the alley count per tick.
##
## **A region door counts as a way through**, for the director and for the tile walk alike, so a
## mark reachable only by crossing a district door passes here. The player's rule is that
## *"the alley must be next to a path. if there is no path to it it shouldn't appear"* (crisp-moose,
## statement 2), and that *"a district door counts as path"* (busy-ibis, statement 10): a door
## always lets her through after its hold, so it is a path.
func _test_a_relocated_mark_is_never_placed_in_an_alley_she_cannot_reach(t: TestRunner) -> void:
	var seeds: Array[int] = [4242, 2295276695]
	var checked := 0
	for seed_value in seeds:
		_build_city_in_a_new_run(t, seed_value)
		var city := _city
		for day: int in REACHABILITY_SWEEP_DAYS:
			var closure_state := CityState.new()
			closure_state.begin_day(city.map().plans_by_block(), day)
			city.start_day(closure_state, day, _production_rng(seed_value, day, "closures"))
			RunCity.events(city).start_day(DaySpec.for_day(day), _production_rng(seed_value, day, "events"), [],
					city.map().doorstep_world_position())

			var director := _director(t)
			director.start_day(day, _production_rng(seed_value, day, "resistance"),
					Tuning.day_length(day))
			var mark_step := director.current_step()
			if mark_step == null or not mark_step.is_pickup:
				director.free()
				continue

			var region_plan: RegionPlan = city.streets().region_plan()
			var walled_alleys: Array[Rect2i] = \
					region_plan.walled_alleys() if region_plan else []
			var reachability := _day_reachability(city)
			var grid: ReachabilityGrid = reachability[0]
			var blocked: Dictionary = reachability[1]
			var reached: Dictionary = reachability[2]

			var by_tiles := {}
			for tiles: Dictionary in [city.map().closed_tile_set(),
					city.map().soft_sealed_tiles(), city.map().obstructed_tiles()]:
				for tile: Vector2i in tiles:
					by_tiles[tile] = true
			var walk := city.map().walk_field(
					city.map().world_to_tile(city.map().doorstep_world_position()), by_tiles)

			var player := _rig_player(t, director.contact_position())
			director.use_player(player)
			var away: Array[Vector2] = []
			for tile in _mark_tiles():
				away.append(city.map().tile_to_world(tile))
			var sidewalks := city.map().tiles_of_type(GameEnums.TileType.SIDEWALK)
			for i in sidewalks.size():
				if i % 10 != 0:
					continue
				var here := city.map().tile_to_world(sidewalks[i])
				var nearest := _relocate_round(director, player, here, away)
				if nearest == Vector2.INF:
					continue
				checked += 1
				var nearest_tile := city.map().world_to_tile(nearest)
				t.check(_stands_on_legal_ground(city.map(), nearest_tile, walled_alleys, false,
						grid, blocked, reached),
						("seed %d day %d: the alley a relocation from %s answers with is " +
						"walkable, unobstructed and reachable from home, never sealed off")
						% [seed_value, day, sidewalks[i]])
				t.check(city.map().distance_at(walk, nearest_tile) >= 0,
						("seed %d day %d: and a walk from the doorstep around every closure, seal " +
						"and body reaches it (%s, from %s)")
						% [seed_value, day, nearest_tile, sidewalks[i]])
			player.free()
			director.free()
	_free_city()
	t.check(checked > 0, "some relocation target was actually checked (%d)" % checked)
