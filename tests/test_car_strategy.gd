extends "res://tests/crowd_street_rig.gd"
## `CarStrategy`, what a crowd car does about the things on its road: it stops short of a zebra
## somebody waits at unless it is too close to stop, in which case it clears the paint (the commit
## rule), it does not brake its front into somebody who comes up from behind it on the road, it brakes for one who does
## so on the sidewalk and turns out onto its crosswalk, and it stops for an event figure in its own lane and not for one
## in the lane beside it, however long the figure is.
##
## A car's strategy is the part of the car that reads its lane, its mover and the map, so each case
## stands one real car on a hand-drawn map of nothing but streets (`tests/fixtures/street_map.gd`; no
## city, so no map seed is searched for or pinned; the crowd's own random numbers are seeded with 1)
## in a bare crowd (`crowd_street_rig.gd`) and steps the crowd as the game does (`Crowd.step()`); what she means to the car's way is told it each tick
## (`WishAt.tells()`), as the crowd's player half tells it, and a figure is a move put on the map's list by hand
## (`WorldMap.list_move()`), which is all the crowd ever reads of an event. The crowd's own rules at
## a box and a horn are `test_crowd_on_streets.gd`'s.

const STEP := 1.0 / 60.0
## The street the cases drive down: the vertical corridor and the first row of the next box's paint
## (the zebra that crosses the carriageway at the box's near edge, found by the case).
const CORRIDOR := 2

func run(t: TestRunner) -> void:
	_test_a_car_too_close_to_stop_clears_the_zebra_she_waits_at(t)
	_test_a_car_with_room_stops_short_of_the_zebra_she_waits_at(t)
	_test_a_car_does_not_brake_into_somebody_who_comes_up_from_behind(t)
	_test_a_car_brakes_for_somebody_who_runs_up_on_the_sidewalk_beside_it(t)
	_test_a_car_that_cannot_get_past_her_keeps_braking(t)
	_test_a_car_off_the_zebra_before_her_drives_on(t)
	_test_a_vehicle_stops_a_car_in_its_own_lane_and_not_in_the_next(t)

## A crowd on a map of streets with one day started and emptied, and its first road lane, driving
## south.
func _a_street_crowd(t: TestRunner, map: CityMap) -> Crowd:
	var crowd := a_crowd(t, map)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	crowd.start_day(1, rng, Vector2.ZERO)
	crowd.clear()
	return crowd

## The first row of a zebra on corridor `CORRIDOR`'s road lane `lane` after row `after`, or -1.
func _first_zebra_row(map: CityMap, lane: int, after: int) -> int:
	var column := CORRIDOR * Lattices.up().period() + lane
	for row in range(after, map.size_in_tiles().y):
		if map.is_crossing(Vector2i(column, row)):
			return row
	return -1

## A car driving south down the lane `room` pixels short of the first zebra after tile row 10, her
## standing on the paint in its lane (`on_the_road`) or at the kerb beside it, for `seconds`. Reports how fast it went at the end and
## whether its centre ended on the paint.
func _drive_at_a_zebra(t: TestRunner, room: float, seconds: float, on_the_road: bool) -> Dictionary:
	var map := StreetMap.full()
	var crowd := _a_street_crowd(t, map)
	var lane := CrowdLanes.road_lane(Lattices.up(), 1.0)
	var row := _first_zebra_row(map, lane, 10)
	var edge := map.grid().rows().start_of(row)
	var her := Vector2(CrowdLanes.lane_centre(Lattices.up(), CORRIDOR, lane if on_the_road else 1), map.grid().rows().start_of(row + 1))
	crowd.use_focus(FakeCrowdFocus.new(her))
	var car := place_on(crowd, map, CrowdAgent.Kind.CAR, CORRIDOR, lane, edge - room, 1.0, true,
			Lattices.up().sidewalk_lanes(), Tuning.CAR_SPEED.x)
	var wish := CrosswalkWish.new(map)
	for frame in int(round(seconds / STEP)):
		WishAt.tells(car, map, wish, her)
		crowd.step(STEP)
	var result := {"row": row, "speed": car.speed(),
			"on_the_paint": map.is_crossing(map.world_to_tile(car.global_position))}
	free_crowd(crowd)
	return result

## A car that cannot stop short of the paint any more drives on across it and leaves it, however
## late she stepped up to the kerb: stopping would park it on the crossing.
func _test_a_car_too_close_to_stop_clears_the_zebra_she_waits_at(t: TestRunner) -> void:
	var late := CarStrategy.braking_distance(Tuning.CAR_SPEED.x) * 0.75
	var ended := _drive_at_a_zebra(t, late, 0.5, false)
	t.check(ended["row"] >= 0, "the street has a zebra for the car to meet")
	t.check(ended["speed"] >= CarStrategy.CRAWLS_AT,
			"a car too close to stop short of the paint does not stand on it (%.0f px/s)" % ended["speed"])

## The same car with room to stop stands short of the paint, so the case above is the commit rule's
## and not a zebra nobody gives way at.
func _test_a_car_with_room_stops_short_of_the_zebra_she_waits_at(t: TestRunner) -> void:
	var ended := _drive_at_a_zebra(t, 140.0, 3.0, true)
	t.check(ended["speed"] < 1.0 and not ended["on_the_paint"],
			"a car with room to stop does, short of the paint (%.0f px/s)" % ended["speed"])

## **She runs up from behind it and into its lane, faster than it drives**: from the road's other half, slantwise toward
## the zebra ahead. It cannot stand before she is beside it, so braking would put its front where she runs; it drives on,
## and at no tick is she where it strikes.
func _test_a_car_does_not_brake_into_somebody_who_comes_up_from_behind(t: TestRunner) -> void:
	t.check(not _she_runs_up_and_is_struck(t, 90.0, Vector2(70.0, -20.0), 165.0, 38.0),
			"a car does not brake its front into somebody who runs up from behind it")

## **She runs along the sidewalk beside it, from behind, and turns slantwise onto the zebra ahead of both.** She is not on
## the road yet as she comes up, so it brakes for the zebra she runs to: a car that drove on instead would be level with
## her as she turns, and strike her where she steps out.
func _test_a_car_brakes_for_somebody_who_runs_up_on_the_sidewalk_beside_it(t: TestRunner) -> void:
	t.check(not _she_runs_up_and_is_struck(t, 60.0, Vector2(-44.0, -40.0), 150.0, -45.0, 10.0),
			"a car brakes for somebody who runs up beside it on the sidewalk and turns out ahead of it")

## **She runs slantwise in from far to its other side, behind it, toward the zebra**, and as she goes on she would come
## before its front: driving on would strike her, so it goes on braking.
func _test_a_car_that_cannot_get_past_her_keeps_braking(t: TestRunner) -> void:
	t.check(not _she_runs_up_and_is_struck(t, 60.0, Vector2(90.0, -30.0), 150.0, 28.0),
			"a car that would not get past somebody who runs across behind it goes on braking")

## **She runs up on the sidewalk beside a car that comes onto the zebra, and turns out onto it behind its front.** It is off
## the zebra before she could be level with its middle, however she runs, so it drives on, as she runs straight and
## as she turns toward it: braking at either would leave its front on the paint before her.
func _test_a_car_off_the_zebra_before_her_drives_on(t: TestRunner) -> void:
	for case: Array in [[60.0, Vector2(-44.0, -60.0), 165.0], [60.0, Vector2(-44.0, -50.0), 165.0], [30.0, Vector2(-44.0, -40.0), 185.0]]:
		var from_it: Vector2 = case[1]
		t.check(not _she_runs_up_and_is_struck(t, case[0], from_it, case[2], -45.0, 10.0),
				"a car at %.0f px/s that is off the zebra before somebody who runs up %.0f px behind it drives on"
				% [case[2], -from_it.y])

## Whether a car driving south at `speed` strikes her within two seconds, its middle `before` px short of a zebra as they
## begin: she is `from_it` from its middle and runs, turned by `slants` degrees
## from the way it drives; from the start, or, with `turns_at` given, once she is so many px past the zebra's edge,
## straight along the street until then.
func _she_runs_up_and_is_struck(t: TestRunner, before: float, from_it: Vector2, speed: float, slants: float,
		turns_at := INF) -> bool:
	var map := StreetMap.full()
	var crowd := _a_street_crowd(t, map)
	var lane := CrowdLanes.road_lane(Lattices.up(), 1.0)
	var paint := map.grid().rows().start_of(_first_zebra_row(map, lane, 10))
	var her := Vector2(CrowdLanes.lane_centre(Lattices.up(), CORRIDOR, lane), paint - before) + from_it
	var slantwise := Vector2.DOWN.rotated(deg_to_rad(slants))
	var going := (slantwise if turns_at == INF else Vector2.DOWN) * Tuning.RUN_SPEED
	crowd.use_focus(FakeCrowdFocus.new(her))
	var car := place_on(crowd, map, CrowdAgent.Kind.CAR, CORRIDOR, lane, paint - before, 1.0, true,
			Lattices.up().sidewalk_lanes(), speed)
	var wish := CrosswalkWish.new(map)
	var was_struck := false
	for frame in int(round(2.0 / STEP)):
		if her.y >= paint + turns_at:
			going = Stroller.eased(map.ground_rule().travel(), going, slantwise, Tuning.RUN_SPEED, STEP)
		wish.follow(STEP, her, going)
		var strategy := car.lane().strategy()
		strategy.be_told_of_her(strategy.way_past(HerOnTheStreet.new(HerGround.new(her), going, wish.crossings(),
				Tuning.car_horn_time(map.road_px_at(map.world_to_tile(her))))))
		her += going * STEP
		crowd.step(STEP)
		was_struck = was_struck or CarStrike.hits(car.global_position, car.heading(), car.speed(), her)
	free_crowd(crowd)
	return was_struck

## The slowest speed of one car driving down its lane, of a street running up the screen where `vertical` or across it,
## past a vehicle whose middle stands on the line of the street's lane that drives `faces` (1.0: the car's own). The
## vehicle is a figure of `reach`, the circle round the whole of its body, which is its length across the lane too.
func _slowest_driving_past(t: TestRunner, vertical: bool, faces: float, reach: float) -> float:
	var map := StreetMap.full()
	var crowd := _a_street_crowd(t, map)
	var street := Lattices.game().streets(vertical)
	var lane := CrowdLanes.road_lane(street, 1.0)
	# A few px past the crossing street, with the whole block in front of it.
	var from := Lattices.game().cross_streets(vertical).end_px(CORRIDOR) + 20.0
	crowd.use_focus(FakeCrowdFocus.new(CarTurn.world(vertical, from, CrowdLanes.lane_centre(street, CORRIDOR, lane))))
	var car := place_on(crowd, map, CrowdAgent.Kind.CAR, CORRIDOR, lane, from, 1.0, vertical,
			street.sidewalk_lanes(), Tuning.CAR_SPEED.x)
	var move := MoveProposal.new()
	move.use_body_radius(reach)
	move.be_walked_round(true)
	# Stepped into place from beside the lane on the second frame, as a figure that has moved: the
	# crowd gives way to a figure that moved and not to one that was only put there.
	var at := CarTurn.world(vertical, from + 160.0,
			CrowdLanes.lane_centre(street, CORRIDOR, CrowdLanes.road_lane(street, faces)))
	map.list_move(move, at + Vector2(6.0, 0.0))
	var slowest := INF
	for frame in 90:
		if frame == 2:
			move.place(at)
		crowd.step(STEP)
		slowest = minf(slowest, car.speed())
	map.unlist_move(move)
	free_crowd(crowd)
	return slowest

## **A vehicle on the line of the next lane is no obstacle, however long it is, and one in the car's own is.** The next
## lane is 64 px off on a street running up the screen and 48 on one across. A car counts at most its own half width of a
## figure across its lane (`CarStrategy.road_before_a_figure()`), 23.2 px and 14.9, so what a vehicle's whole length
## reaches over the middle line stops nobody: for the patrol, and for a truck as long as a real one, whose circle of 61
## lies over the car's own line.
func _test_a_vehicle_stops_a_car_in_its_own_lane_and_not_in_the_next(t: TestRunner) -> void:
	for vertical: bool in [true, false]:
		for row: Array in [["the patrol", Shipped.rows().by_id("police_patrol").ground_shape().reach()],
				["a truck", GroundShape.rect(Vector2(55.0, 26.6)).reach()]]:
			var reach: float = row[1]
			var what := "%s on a street running %s" % [row[0], "up" if vertical else "across"]
			var beside := _slowest_driving_past(t, vertical, -1.0, reach)
			t.check(beside > Tuning.CAR_SPEED.x * 0.95,
					"a car does not slow for %s in the next lane (slowest %.0f px/s)" % [what, beside])
			var ahead := _slowest_driving_past(t, vertical, 1.0, reach)
			t.check(ahead < Tuning.CAR_SPEED.x * 0.5,
					"and it does for %s in its own (slowest %.0f px/s)" % [what, ahead])
