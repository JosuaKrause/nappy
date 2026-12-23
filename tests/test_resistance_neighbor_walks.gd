extends "res://tests/resistance_rig.gd"
## The resistance's two figures that walk a laid route, over the ground the day's start draws.
##
## **A real city, for a stated reason**: whether a walk is clear of a body is a question about what
## the units of a generated city drew round the doorstep and along the walk, which a drawn map and a
## fake manager do not hold. The one case that needs none of it, a body put across the morning neighbor's
## way, stands the city on a drawn map with a power station recorded on it (`_map_with_a_station()`).
## **What a drawn map (`DrawnStreetMap`) lacks** is what every other case here needs:
## the power station and its door (`CityMap.power_station_door_tiles()`, which the morning neighbor walks
## to), the day the generator plans and the units the day's start draws round her door and along the
## walk (`EventManager.draw_round_her_start()`), and the day-9 region plan with its checkpoint doors, so
## each case runs the director's own dawn on a generated city.
##
## **Each case asks an exact rule, not a share**: it fails on any city that breaks it (every list a case
## collects must be empty: a walk stopped by a body, a neighbor never sent, a walk that ends short, a tile
## of carriageway where sidewalks reach the door), and none counts a share, a density or a spread, so none
## leaves for a probe. **What is and is not shown about the cities.** The counts of cities (`CITIES`,
## `MORNING_CITIES`, the cities of a case) are sample sizes: `CITIES` is 40 because about a fifth of
## generated cities draw a body across a straight way (a figure read once, not checked here), but no check
## shows that any of the 40 does, so a city that draws none passes its case vacuously. The one count floor
## over generated cities is `held_at_a_corridor_hut > 0` of the hut case, which says the day-9 seeds
## still lay a hut that holds him.
##
## **Lists of cities that stay pinned, and why**: `ROAD_CASES`, the seeds `[1, 2, 4]` of the hut case and
## `[15, 19, 25, 28, 30]` of the day-9 case are cities the generator lays a body on a door tile, a hut on the
## way or an alley mouth's guard beside it. `DrawnStreetMap.drawn()` does draw through-alleys, so an alley
## mouth is not what keeps these off it: what it lacks is the power station, the day the generator plans and
## the units its start draws round the door, which every case needs. A seed of these that fails is
## investigated and never swapped.
## Every case builds one city per seed in a run of its own
## (`_build_city_in_a_new_run()`) and starts the day the way `DayDirector` does: the day planned, the
## resistance's dawn (`ResistanceDirector.start_day()`, which sets the morning neighbor out), then the
## units round her door drawn before the clock runs (`EventManager.draw_round_her_start()`) and the
## ground streamed, then the mark touched (a real contact's `complete_now()`), as
## `DayDirector._put_her_down()` orders them. The figures are walked by their own steps, as the manager steps them each tick.

## How many cities each case walks. A body drawn on a walk is a matter of the city, and about a
## fifth of cities draw one across a straight way, so a count a few cities short of it finds none.
const CITIES := 40
## The cities the morning neighbor is walked on, each on one of `MORNING_DAYS`.
const MORNING_CITIES := 9
## The mornings before day 10 the neighbor is walked on: an early one, a middle one, and day 9's,
## whose region walls close the city into districts with checkpoint doors.
const MORNING_DAYS: Array[int] = [3, 5, 9]
## The longest a morning neighbor is walked to the door, in seconds of his own walk: a city's
## width at his pace and then some, so a walk that never arrives is told from a slow one.
const LONGEST_WALK := 900.0
## The owner the ground a case shuts before the dawn is put down under.
const SHUT_OWNER := 903
## The cities and mornings the carriageway cases walk: sidewalks reach the door in some, a body on
## one of the door's two tiles took the sidewalks' way in others.
const ROAD_CASES := [[13, 5], [33, 7], [36, 1], [12, 3], [2, 4]]

func run(t: TestRunner) -> void:
	_test_day_tens_neighbor_walks_home_unobstructed(t)
	_test_the_morning_neighbor_goes_in_at_the_station_door(t)
	_test_a_way_shut_on_the_morning_neighbor_is_laid_again(t)
	_test_a_station_door_no_way_reaches_has_him_leave_as_a_route_that_ran_out(t)
	_test_he_keeps_off_the_carriageway_where_a_way_of_sidewalks_reaches_the_door(t)
	_test_where_only_the_carriageway_joins_his_way_costs_the_least(t)
	_test_he_waits_his_turn_at_a_checkpoint_hut_as_a_walker_does(t)
	_test_a_real_day_nines_huts_hold_him_only_where_they_hold_a_walker(t)
	_test_he_steps_into_the_doorway_and_is_gone(t)
	_free_city()

## Plans `day` on the city as a played day's start does (the closures, the events) and hands the
## manager back; the resistance's dawn and the door's draw follow in the game's order.
func _plan_the_day(day: int, seed_value: int) -> EventManager:
	var state := CityState.new()
	state.begin_day(_city.map().plans_by_block(), day)
	_city.start_day(state, day, _rng(day, "closures", seed_value))
	var door := _city.map().doorstep_world_position()
	var events := RunCity.events(_city)
	events.start_day(DaySpec.for_day(day), _rng(day, "events", seed_value), [], door)
	return events

## What follows the resistance's dawn in `DayDirector._put_her_down()`: the units round her door
## drawn, then the ground streamed.
func _draw_round_her_door(events: EventManager) -> void:
	var door := _city.map().doorstep_world_position()
	events.draw_round_her_start(door)
	events.stream_around(door)

## **Day 10's neighbor reaches her door** on every city: the walk home is laid over every body
## standing when it is chosen, the ones that leave a way round them included, so no body stops
## the figure short (`ResistanceDirector._send_the_neighbor_home()`). Asked of the figure's own
## steps, which a body a walk is laid across ends where it stands.
func _test_day_tens_neighbor_walks_home_unobstructed(t: TestRunner) -> void:
	var stopped: Array[int] = []
	var without: Array[int] = []
	for seed_value in range(1, CITIES + 1):
		var run_state := _build_city_in_a_new_run(t, seed_value)
		run_state.header().set_day(ResistanceSteps.NEIGHBOR_DAY)
		var events := _plan_the_day(ResistanceSteps.NEIGHBOR_DAY, seed_value)
		var director := _director(t)
		director.start_day(ResistanceSteps.NEIGHBOR_DAY,
				_rng(ResistanceSteps.NEIGHBOR_DAY, "resistance", seed_value), 300.0)
		_draw_round_her_door(events)
		_read_the_mark(director)
		var walker := director.rider()
		if walker == null:
			without.append(seed_value)
		elif not (_walk_the_neighbor_home(walker) and _stands_at_her_door(walker)):
			stopped.append(seed_value)
		director.free()
	t.check(without.is_empty(), "a neighbor is out walking home in every one of %d cities (not in %s)"
			% [CITIES, without])
	t.check(stopped.is_empty(), "and reaches her door in each, stopped by no body (stopped in %s)"
			% [stopped])

## Starts `day`'s morning on city `seed_value` and hands back the neighbor it sets out, or null.
func _morning_neighbor(t: TestRunner, day: int, seed_value: int,
		shut: Array[Vector2i] = []) -> EventInstance:
	_build_city_in_a_new_run(t, seed_value)
	var events := _plan_the_day(day, seed_value)
	if not shut.is_empty():
		_city.map().obstruct_tiles(SHUT_OWNER, shut)
	var director := _director(t)
	var before := _live("neighbor")
	director.start_day(day, _rng(day, "resistance", seed_value), 300.0)
	_draw_round_her_door(events)
	_directors.append(director)
	return _new_one("neighbor", before)

## Frees the directors the case made, each in its own city.
func _free_the_directors() -> void:
	for director in _directors:
		director.free()
	_directors.clear()

## The directors a case has made and not yet freed.
var _directors: Array[ResistanceDirector] = []

## Steps `walker` as the manager does, 0.1 s a tick, until it is gone or it is leaving or `LONGEST_WALK`
## has gone by, and answers where it stood when that was so (`Vector2.INF` for neither).
func _walk_until_it_is_over(walker: EventInstance) -> Vector2:
	var time := 0.0
	while time < LONGEST_WALK:
		var before := walker.global_position
		walker.step(0.1)
		time += 0.1
		if walker.is_gone() or walker.is_on_its_way_out():
			return walker.global_position if walker.is_gone() else before
	return Vector2.INF

## Whether `at` is on the pavement in front of the power station's door or in its doorway, the tile
## of the building beside it.
func _is_at_the_station_door(at: Vector2) -> bool:
	return _city.map().power_station_door_tiles().grow(1).has_point(_city.map().world_to_tile(at))

## Whether a walk that ended at `at` ended as it may: in at the station's door, or, where he left short of it,
## with no way left from there to the door over the ground as it stands. No way to the station is
## guaranteed him (`ResistanceHappenings._send_the_neighbor_to_work()`): the units round her door are
## drawn after his way is laid, and one of them may shut the only street to it. A way that stands and
## was not found is a fault.
func _ended_as_it_may(walker: EventInstance, at: Vector2) -> bool:
	if walker.is_gone():
		return _is_at_the_station_door(at)
	return _fewest_road_tiles(at, EventInstance.mover_for(walker.row())) == -1

## How many carriageway tiles the way `walks` runs over, counting each tile of every straight run.
func _road_tiles_on(walks: PackedVector2Array) -> int:
	var map := _city.map()
	var count := 0
	for k in range(1, walks.size()):
		var from := map.world_to_tile(walks[k - 1])
		var to := map.world_to_tile(walks[k])
		var heading := Vector2i(signi(to.x - from.x), signi(to.y - from.y))
		var tile := from
		while tile != to:
			tile += heading
			if map.tile_at(tile) == GameEnums.TileType.ROAD:
				count += 1
	return count

## How many tiles `walks` steps onto.
func _tiles_on(walks: PackedVector2Array) -> int:
	var map := _city.map()
	var count := 0
	for k in range(1, walks.size()):
		var legs := map.world_to_tile(walks[k]) - map.world_to_tile(walks[k - 1])
		count += absi(legs.x) + absi(legs.y)
	return count

## The fewest carriageway tiles any way from `from` to the door's pavement runs over, over the
## ground the figure may stand on now, or -1 where no way reaches it.
func _fewest_road_tiles(from: Vector2, mover: Mover) -> int:
	return _least_of(from, mover, 1, 0)

## The length in tiles of the shortest way from `from` to the door's pavement that steps on no
## carriageway tile, asked only where one reaches it.
func _way_round(from: Vector2, mover: Mover) -> int:
	# Priced past any way's length, so that the least cost takes the fewest carriageway tiles first.
	const PAST_ANY_WAY := 1000000
	return _least_of(from, mover, PAST_ANY_WAY, 1) % PAST_ANY_WAY

## The least any way from `from` to the door's pavement costs, over the ground the figure may stand on
## now, where a carriageway tile costs `on_the_road` and any other `elsewhere`, or -1 where no way
## reaches it.
func _least_of(from: Vector2, mover: Mover, on_the_road: int, elsewhere: int) -> int:
	var map := _city.map()
	var door := map.power_station_door_tiles()
	var best := {map.world_to_tile(from): 0}
	var queue: Array[Vector2i] = [map.world_to_tile(from)]
	var head := 0
	var least := -1
	while head < queue.size():
		var tile := queue[head]
		head += 1
		var here: int = best[tile]
		if door.has_point(tile) and (least == -1 or here < least):
			least = here
		for step: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:
			var next := tile + step
			if not map.in_bounds(next) or not map.passable(next, mover):
				continue
			var cost := here + (on_the_road if map.tile_at(next) == GameEnums.TileType.ROAD else elsewhere)
			if not best.has(next) or cost < int(best[next]):
				best[next] = cost
				queue.append(next)
	return least

## **The neighbor walks to the power station's door and is gone only there**, on every city and
## morning: he is sent, is still in the world on every tick of the walk, and the tick that ends it has
## him on a tile of the pavement in front of the station's door, going in rather than leaving. He leaves
## short of it only where no way to it is left (`_ended_as_it_may()`). The days include day 9's, with
## its checkpoint doors.
func _test_the_morning_neighbor_goes_in_at_the_station_door(t: TestRunner) -> void:
	var without: Array[int] = []
	var short: Array[int] = []
	var left: Array[int] = []
	var went_in := 0
	for seed_value in range(1, MORNING_CITIES + 1):
		var day: int = MORNING_DAYS[seed_value % MORNING_DAYS.size()]
		var walker := _morning_neighbor(t, day, seed_value)
		if walker == null:
			without.append(seed_value)
		else:
			var gone_at := _walk_until_it_is_over(walker)
			if gone_at == Vector2.INF:
				left.append(seed_value)
			elif not _ended_as_it_may(walker, gone_at):
				short.append(seed_value)
			elif walker.is_gone():
				went_in += 1
		_free_the_directors()
	t.check(without.is_empty(), "a neighbor is sent to work in every one of the %d cities (not in %s)"
			% [MORNING_CITIES, without])
	t.check(left.is_empty(), "and none walks all the way without going in (still walking in %s)" % [left])
	t.check(short.is_empty(), "and goes in only at the station's door, never gone short of it nor leaving while a way to it is left (in %s)"
			% [short])
	t.check(went_in > 0, "and does go in (in %d of the cities)" % went_in)

## The drawn city of the case below: the main road on corridor 8, her home on block `_SHUT_HOME`, and the
## power station over the two blocks of `_SHUT_STATION`, its door on the south street of the first.
const _SHUT_MAIN_ROAD := 8
const _SHUT_HOME := Vector2i(3, 5)
const _SHUT_STATION := Rect2i(5, 6, 2, 1)

## The map of the case below: nothing but its streets, her home and the station, which stands as the
## generator leaves one (`CityMap.record_power_station()`): the street between its two blocks built over and
## its door's pavement on the first row south of the block the door is in.
func _map_with_a_station() -> CityMap:
	var map := DrawnStreetMap.drawn(_SHUT_MAIN_ROAD, [], [], _SHUT_HOME)
	var between := map.street_network().beside_block(_SHUT_STATION.position, StreetNetwork.Side.EAST)
	map.mark_street_absent(between.key())
	map.fill_rect(between.tile_rect(), GameEnums.TileType.BUILDING)
	var lot := map.lattice().block_rect(_SHUT_STATION.position)
	var door := Rect2i(lot.position.x + (lot.size.x - CityMap.POWER_STATION_DOOR_TILES) / 2, lot.end.y,
			CityMap.POWER_STATION_DOOR_TILES, 1)
	map.record_power_station(_SHUT_STATION,
			map.street_network().beside_block(_SHUT_STATION.position, StreetNetwork.Side.SOUTH).key(), door)
	map.keep_dawn_ground()
	map.lay_fixtures()
	return map

## **A way shut on him is laid again from where he stands**: a body put down across the middle of the
## way he was given, on the tile of its longest leg, is walked round, and he still goes in at the door.
## On a drawn city with no event in its street, so that the one body is the only one on his way: he is given a
## way again within a bound (`StationWay.REPLAN_EXPANSIONS`) and none past it, so on a generated city
## whether he is depends on how much ground lies as near the door as his own way does.
func _test_a_way_shut_on_the_morning_neighbor_is_laid_again(t: TestRunner) -> void:
	_build_city_on_a_map_in_a_new_run(t, _map_with_a_station())
	var map := _city.map()
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), 5)
	_city.start_day(state, 5, _rng(5, "closures"))
	var director := _director(t)
	_directors.append(director)
	director.start_day(5, _rng(5, "resistance"), 300.0)
	var walker := _new_one("neighbor", [] as Array[EventInstance])
	t.check(walker != null, "a neighbor is sent to work on the drawn city")
	if walker == null:
		_free_the_directors()
		return
	var walks := walker.walks()
	var longest := 1
	for k in range(1, walks.size()):
		if walks[k - 1].distance_to(walks[k]) > walks[longest - 1].distance_to(walks[longest]):
			longest = k
	var middle := map.world_to_tile((walks[longest - 1] + walks[longest]) * 0.5)
	map.obstruct_tiles(901, [middle] as Array[Vector2i])
	var time := 0.0
	var stood := false
	while time < LONGEST_WALK and not walker.is_gone() and not walker.is_on_its_way_out():
		walker.step(0.1)
		time += 0.1
		stood = stood or map.world_to_tile(walker.global_position) == middle
	t.check(not stood, "a body across his way is walked round, never through (stood on it at %s)" % middle)
	t.check(walker.walks() != walks, "on a way laid again from where it stopped him")
	t.check(walker.is_gone() and _is_at_the_station_door(walker.global_position),
			"and he goes in at the door all the same (left standing at %s)"
			% map.world_to_tile(walker.global_position))
	map.release_obstruction(901)
	_free_the_directors()

## **Where no way reaches the door** — the pavement in front of it is shut — he walks as far as the
## way reaches and goes off the ordinary way a route that ran out leaves: leaving, not going in.
func _test_a_station_door_no_way_reaches_has_him_leave_as_a_route_that_ran_out(t: TestRunner) -> void:
	var went_in: Array[int] = []
	var kept_walking: Array[int] = []
	for seed_value in range(1, 4):
		var walker := _morning_neighbor(t, 5, seed_value)
		if walker == null:
			_free_the_directors()
			continue
		_city.map().obstruct_tiles(902, _city.map().rect_tiles(_city.map().power_station_door_tiles()))
		var gone_at := _walk_until_it_is_over(walker)
		if gone_at == Vector2.INF:
			kept_walking.append(seed_value)
		elif walker.is_gone():
			went_in.append(seed_value)
		_city.map().release_obstruction(902)
		_free_the_directors()
	t.check(went_in.is_empty(), "nobody goes in at a door no way reaches (did in %s)" % [went_in])
	t.check(kept_walking.is_empty(), "and the walk ends where the way does, leaving (still walking in %s)"
			% [kept_walking])

## **A carriageway tile costs him `StationWay.ROAD_COST` tiles of any other ground**: he walks one only
## where every way of sidewalks, crossings and open ground to the door costs more than the way he is
## given, and where no such way reaches the door he takes the fewest carriageway tiles the ground
## leaves. Asked of the way he is given at the dawn, on cities with a body on a door tile and without.
func _test_he_keeps_off_the_carriageway_where_a_way_of_sidewalks_reaches_the_door(t: TestRunner) -> void:
	var walked_the_road: Array[int] = []
	var more_than_fewest: Array[int] = []
	var without: Array[int] = []
	for case: Array in ROAD_CASES:
		var walker := _morning_neighbor(t, case[1], case[0])
		if walker == null:
			without.append(case[0])
			_free_the_directors()
			continue
		var on_the_road := _road_tiles_on(walker.walks())
		var mover := EventInstance.mover_for(walker.row())
		var fewest := _fewest_road_tiles(walker.walks()[0], mover)
		var cost := _tiles_on(walker.walks()) + on_the_road * (StationWay.ROAD_COST - 1)
		if fewest == 0 and on_the_road > 0 and _way_round(walker.walks()[0], mover) <= cost:
			walked_the_road.append(case[0])
		if fewest > 0 and on_the_road > fewest:
			more_than_fewest.append(case[0])
		_free_the_directors()
	t.check(without.is_empty(), "a way is laid in every one of the road cases (none in %s)" % [without])
	t.check(walked_the_road.is_empty(), "no carriageway tile is walked where a way without one costs no more (in %s)"
			% [walked_the_road])
	t.check(more_than_fewest.is_empty(), "and where they do not, no more carriageway than the ground needs (in %s)"
			% [more_than_fewest])

## **Where only the carriageway joins** the ground he stands on to the door's — every crossing shut by
## a body before the dawn, so each block's sidewalks are an island — he takes a carriageway tile only
## where a way without it is longer than it costs (`StationWay.ROAD_COST`), so his way costs the least
## the ground leaves, and he still goes in at the door. Traffic treats him as it
## treats every event figure: only the crowd moves round him (the crowd's cars give way to what
## stands in their lane), so a figure on the carriageway holds the traffic behind him, which is what the
## cost keeps to the tiles that have no way round.
func _test_where_only_the_carriageway_joins_his_way_costs_the_least(t: TestRunner) -> void:
	var dearer: Array[int] = []
	var no_road: Array[int] = []
	var not_in: Array[int] = []
	for seed_value in range(1, 4):
		_build_city_in_a_new_run(t, seed_value)
		var crossings := _city.map().tiles_of_type(GameEnums.TileType.CROSSING)
		_free_city()
		var walker := _morning_neighbor(t, 5, seed_value, crossings)
		if walker == null:
			_free_the_directors()
			continue
		var on_the_road := _road_tiles_on(walker.walks())
		var cost := _tiles_on(walker.walks()) + on_the_road * (StationWay.ROAD_COST - 1)
		var least := _least_of(walker.walks()[0], EventInstance.mover_for(walker.row()), StationWay.ROAD_COST, 1)
		if on_the_road == 0:
			no_road.append(seed_value)
		# The draws round her door may shut a tile of a way laid before them, so it may cost less than the least now.
		if cost > least:
			dearer.append(seed_value)
		_walk_until_it_is_over(walker)
		if not walker.is_gone() or not _is_at_the_station_door(walker.global_position):
			not_in.append(seed_value)
		_city.map().release_obstruction(SHUT_OWNER)
		_free_the_directors()
	t.check(no_road.is_empty(), "with every crossing shut his way takes carriageway tiles (not in %s)" % [no_road])
	t.check(dearer.is_empty(), "and his way costs the least the ground leaves (dearer in %s)" % [dearer])
	t.check(not_in.is_empty(), "and he goes in at the door all the same (not in %s)" % [not_in])

## **A hut in the line of his way holds him as it holds a walker** (`EventDoorQueue`, over the crowd's
## own `WalkerDoorHold`): a hut set on the middle of his way, with another body inside it, he
## stops short of it, waits until that one is out, is not drawn while he is inside for the walkers'
## hold, and comes out on the far side and goes in at the station's door where a way to it is left
## (`_ended_as_it_may()`). A real day-9 door on the
## way is held the same: the huts of the day's region plan are handed in as the crowd's are.
func _test_he_waits_his_turn_at_a_checkpoint_hut_as_a_walker_does(t: TestRunner) -> void:
	var never_waited: Array[int] = []
	var went_through: Array[int] = []
	var never_inside: Array[int] = []
	var not_in: Array[int] = []
	for seed_value: int in [1, 2, 4]:
		var walker := _morning_neighbor(t, 9, seed_value)
		if walker == null:
			_free_the_directors()
			continue
		var walks := walker.walks()
		var longest := 1
		for k in range(1, walks.size()):
			if walks[k - 1].distance_to(walks[k]) > walks[longest - 1].distance_to(walks[longest]):
				longest = k
		var hut := WalkerDoorHold.new(Lattices.game())
		hut.stand_at((walks[longest - 1] + walks[longest]) * 0.5)
		var holds: Array[WalkerDoorHold] = [hut]
		RunCity.events(_city).door_holds().use(func() -> Array[WalkerDoorHold]: return holds)
		var ahead := Node2D.new()
		hut.join(ahead)
		hut.admit(ahead)
		var along_the_leg := (walks[longest] - walks[longest - 1]).normalized()
		var still_for := 0.0
		var waited := false
		var hidden := false
		var passed_it := false
		var stood_at := walker.global_position
		var time := 0.0
		while time < LONGEST_WALK and not walker.is_gone() and not walker.is_on_its_way_out():
			var before := walker.global_position
			walker.step(0.1)
			time += 0.1
			stood_at = before if walker.is_on_its_way_out() else walker.global_position
			hidden = hidden or not walker.visible
			still_for = still_for + 0.1 if walker.global_position.distance_to(before) < 0.01 \
					and walker.visible else 0.0
			if ahead != null:
				passed_it = passed_it or (walker.global_position - hut.stands_at()).dot(along_the_leg) > 0.0
				if still_for >= 3.0 and walker.global_position.distance_to(hut.stands_at()) < 80.0:
					waited = true
					hut.release(ahead)
					ahead.free()
					ahead = null
		if not waited:
			never_waited.append(seed_value)
		if passed_it:
			went_through.append(seed_value)
		if not hidden:
			never_inside.append(seed_value)
		if not _ended_as_it_may(walker, stood_at):
			not_in.append(seed_value)
		if ahead != null:
			ahead.free()
		_free_the_directors()
	t.check(never_waited.is_empty(), "he stands short of a hut with a body inside it (never did in %s)" % [never_waited])
	t.check(went_through.is_empty(), "and does not pass it while that body is inside (did in %s)" % [went_through])
	t.check(never_inside.is_empty(), "is let in once it is out, and not drawn while inside (never in %s)" % [never_inside])
	t.check(not_in.is_empty(), "and comes out the far side and goes in at the door while a way to it is left (not in %s)" % [not_in])

## **A real day-9 door holds him only where it holds a walker**: the huts of the day's region plan,
## made as the crowd makes them (a hut for each door body that detains), are handed in, and wherever
## he is hidden for a hold the hut stands in a corridor across his line, as the crowd's walkers' own
## test asks; and he still goes in at the station's door, or leaves where no way to it is left
## (`_ended_as_it_may()`).
func _test_a_real_day_nines_huts_hold_him_only_where_they_hold_a_walker(t: TestRunner) -> void:
	var off_a_corridor: Array[int] = []
	var not_in: Array[int] = []
	var held_at_a_corridor_hut := 0
	for seed_value: int in [15, 19, 25, 28, 30]:
		var walker := _morning_neighbor(t, 9, seed_value)
		if walker == null:
			_free_the_directors()
			continue
		var huts := _the_days_huts()
		RunCity.events(_city).door_holds().use(func() -> Array[WalkerDoorHold]: return huts)
		var time := 0.0
		var was_hidden := false
		var stood := Vector2.INF
		while time < LONGEST_WALK and not walker.is_gone():
			var before := walker.global_position
			walker.step(0.1)
			if walker.is_gone() or walker.is_on_its_way_out():
				stood = before
				break
			time += 0.1
			var hidden := not walker.visible
			if hidden and not was_hidden:
				var heading := walker.facing_now()
				var vertical := absf(heading.y) > absf(heading.x)
				var across := walker.global_position.x if vertical else walker.global_position.y
				var street := Lattices.game().streets(vertical)
				if street.offset_at(street.coordinate_at(across)) < 0:
					off_a_corridor.append(seed_value)
				else:
					held_at_a_corridor_hut += 1
			was_hidden = hidden
		if not _is_at_the_station_door(walker.global_position) \
				and (stood == Vector2.INF or _fewest_road_tiles(stood, EventInstance.mover_for(walker.row())) != -1):
			not_in.append(seed_value)
		_free_the_directors()
	t.check(off_a_corridor.is_empty(), "no hut he is held in stands outside a corridor (held at one in %s)" % [off_a_corridor])
	t.check(held_at_a_corridor_hut > 0, "a hut in a corridor on his way does hold him (held %d times)" % held_at_a_corridor_hut)
	t.check(not_in.is_empty(), "and he goes in at the station's door all the same, while a way to it is left (not in %s)" % [not_in])

## The huts the crowd makes of the day's region plan: one for each door body that detains her.
func _the_days_huts() -> Array[WalkerDoorHold]:
	var huts: Array[WalkerDoorHold] = []
	var plan := _city.streets().region_plan()
	if plan == null:
		return huts
	for body in plan.door_plans():
		if body.detains_her():
			var hold := WalkerDoorHold.new(Lattices.game())
			hold.stand_at(body.placed_at())
			huts.append(hold)
	return huts

## **He steps into the doorway and is gone there**: his route ends at the middle of the door's
## pavement tile, and he is gone half a tile further on, in the doorway toward the building's tile
## beside it (`StationWay.into_the_door()`), never on the pavement where his route ended. A figure
## handed no step is gone within one tick's walk of the route's last corner, which this fails.
func _test_he_steps_into_the_doorway_and_is_gone(t: TestRunner) -> void:
	var blinked: Array[int] = []
	var not_toward_the_building: Array[int] = []
	var not_in: Array[int] = []
	for seed_value in range(1, 4):
		var walker := _morning_neighbor(t, 5, seed_value)
		if walker == null:
			_free_the_directors()
			continue
		var map := _city.map()
		var gone_at := _walk_until_it_is_over(walker)
		var last_corner := walker.walks()[walker.walks().size() - 1]
		if not walker.is_gone() or not _is_at_the_station_door(gone_at):
			not_in.append(seed_value)
		elif gone_at.distance_to(last_corner) < Tuning.TILE_SIZE * 0.5 - 1.0:
			blinked.append(seed_value)
		else:
			var past := map.world_to_tile(last_corner + (gone_at - last_corner).normalized() * Tuning.TILE_SIZE)
			if map.tile_at(past) != GameEnums.TileType.BUILDING:
				not_toward_the_building.append(seed_value)
		_free_the_directors()
	t.check(not_in.is_empty(), "he goes in at the station's door (not in %s)" % [not_in])
	t.check(blinked.is_empty(), "and is gone half a tile past his route's last corner, not on it (gone on it in %s)" % [blinked])
	t.check(not_toward_the_building.is_empty(),
			"in the doorway, toward the building's tile beside the pavement (not so in %s)" % [not_toward_the_building])
