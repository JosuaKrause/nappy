extends "res://tests/crowd_street_rig.gd"
## `WaitAtTheCurb` and `GapInTheTraffic`: some of the crowd wait at the main road's red light, and the others cross when no
## car would hit them.
##
## **A combined suite, because what the player is promised is the walker's way and not a part of it**: a walker of the crowd
## comes along a street, stands, is passed and goes, which is the mover, its strategy, the curb's places and the cars together,
## in the crowd's own tick. The streets are `StreetMap.full()`'s, the light is handed in (`FakeWalkLight`) and every actor is
## put where the case needs it.

const STEP := 1.0 / 30.0
const STREET := 2
const PACE := 60.0

var _map: CityMap
var _curbs: CurbPlaces

func run(t: TestRunner) -> void:
	_map = StreetMap.full()
	_curbs = CurbPlaces.new(_map, null)
	_test_one_who_heeds_it_waits_for_green(t)
	_test_nobody_waits_with_the_power_out(t)
	_test_one_who_does_not_heed_it_goes_when_no_car_comes(t)
	_test_they_let_a_car_go_by_first(t)
	_test_no_car_ever_meets_one_who_crosses_on_red(t)
	_test_two_stand_apart(t)
	_test_who_walks_along_the_main_road_goes_round_them(t)
	_test_one_pushed_from_behind_stays_off_the_road(t)

## The first seed from `from` on whose walker heeds the light, or does not.
func _a_seed(heeds: bool, from := 1) -> int:
	var seed_value := from
	while WaitAtTheCurb.heeds_the_light(seed_value) != heeds:
		seed_value += 1
	return seed_value

## Where the western curb is, `before` px short of it, on a lane of the northern sidewalk.
func _short_of_the_curb(before: float, file := 0) -> Vector2:
	var street := _map.lattice().streets(true)
	return Vector2(street.middle_px(_map.main_road_corridor()) - street.road_px() * 0.5 - before, _curbs.line(STREET, 0, file))

## A crowd of nobody yet, its box round the corner.
func _crowd(t: TestRunner, lights: FakeWalkLight) -> Crowd:
	var crowd := a_crowd(t, _map, null, lights)
	crowd.use_focus(FakeCrowdFocus.new(_short_of_the_curb(0.0)))
	return crowd

func _walker(crowd: Crowd, heeds: bool, before: float, file := 0, from := 1) -> CrowdAgent:
	return crowd.add_recipe_actor("walker%d" % from, CrowdAgent.Kind.WALKER, _short_of_the_curb(before, file),
			Vector2.RIGHT, PACE, _a_seed(heeds, from)).actor

func _car(crowd: Crowd, before: float) -> CrowdAgent:
	var street := _map.lattice().streets(true)
	var corridor := _map.main_road_corridor()
	var lane := CrowdLanes.road_lane(street, 1.0)
	return crowd.add_recipe_actor("car", CrowdAgent.Kind.CAR,
			Vector2(CrowdLanes.lane_centre(street, corridor, lane), _curbs.line(STREET, 0, 0) - before), Vector2.DOWN, 150.0, 5).actor

func _run_for(crowd: Crowd, seconds: float) -> void:
	for tick in roundi(seconds / STEP):
		crowd.step(STEP)

## How far short of the curb a walker is, less than nothing on the road.
func _short(walker: CrowdAgent) -> float:
	return _short_of_the_curb(0.0).x - walker.position.x

func _test_one_who_heeds_it_waits_for_green(t: TestRunner) -> void:
	var lights := FakeWalkLight.new(_map)
	var crowd := _crowd(t, lights)
	var walker := _walker(crowd, true, 60.0)
	_run_for(crowd, 6.0)
	t.check(_short(walker) > 0.0 and _short(walker) < CurbPlaces.FRONT + WaitAtTheCurb.APART.x + 1.0,
			"they stand at the curb (%.1f px short of it)" % _short(walker))
	t.check(walker.velocity() == Vector2.ZERO, "and do not move")
	var stood := walker.position
	_run_for(crowd, 10.0)
	t.check(walker.position == stood, "for as long as it is red")
	lights.show_people(true)
	_run_for(crowd, 1.0)
	t.check(_short(walker) < -20.0, "and go when it turns green")
	lights.show_people(false)
	_run_for(crowd, 3.0)
	t.check(_short(walker) < -_curbs.road_px(), "and do not stop on the road when it turns red")
	free_crowd(crowd)

func _test_nobody_waits_with_the_power_out(t: TestRunner) -> void:
	var lights := FakeWalkLight.new(_map)
	lights.cut_the_power()
	var crowd := _crowd(t, lights)
	var walker := _walker(crowd, true, 40.0)
	_run_for(crowd, 1.5)
	t.check(_short(walker) < 0.0, "with the lights dark nobody waits for them")
	free_crowd(crowd)

func _test_one_who_does_not_heed_it_goes_when_no_car_comes(t: TestRunner) -> void:
	var crowd := _crowd(t, FakeWalkLight.new(_map))
	var walker := _walker(crowd, false, 40.0)
	_run_for(crowd, 2.0)
	t.check(_short(walker) < 0.0, "on an empty road they go over on red")
	free_crowd(crowd)

func _test_they_let_a_car_go_by_first(t: TestRunner) -> void:
	var crowd := _crowd(t, FakeWalkLight.new(_map))
	var walker := _walker(crowd, false, 12.0)
	var car := _car(crowd, 150.0)
	var stood := false
	for tick in 150:
		crowd.step(STEP)
		if car.position.y < walker.position.y and walker.position.y - car.position.y < 200.0:
			stood = stood or walker.velocity() == Vector2.ZERO
			t.check(_short(walker) > 0.0, "nobody steps out in front of a car that comes")
	t.check(stood, "they stand while it comes")
	t.check(_short(walker) < 0.0, "and go once it is by")
	free_crowd(crowd)

func _test_no_car_ever_meets_one_who_crosses_on_red(t: TestRunner) -> void:
	for before in range(60, 700, 80):
		var crowd := _crowd(t, FakeWalkLight.new(_map))
		var walker := _walker(crowd, false, 30.0)
		var car := _car(crowd, float(before))
		var nearest := INF
		for tick in 180:
			crowd.step(STEP)
			var off := walker.position - car.position
			if absf(off.x) < 18.0:
				nearest = minf(nearest, absf(off.y))
		t.check(nearest > car.lane().shape().reach(), "a car %d px off does not meet them (%.0f px at the nearest)" % [before, nearest])
		free_crowd(crowd)

func _test_two_stand_apart(t: TestRunner) -> void:
	var crowd := _crowd(t, FakeWalkLight.new(_map))
	var one := _walker(crowd, true, 30.0, 0, 1)
	var other := _walker(crowd, true, 62.0, 0, 50)
	_run_for(crowd, 4.0)
	t.check(one.velocity() == Vector2.ZERO and other.velocity() == Vector2.ZERO, "two of one lane both stand")
	t.check(one.steering_added_to(Vector2.ZERO) == Vector2.ZERO and other.steering_added_to(Vector2.ZERO) == Vector2.ZERO,
			"and have come to their places, so nobody is drawn stepping to a side")
	t.check(absf(one.position.y - other.position.y) > 28.0, "the second beside the first (%s, %s)" % [one.position, other.position])
	t.check(absf(one.position.x - other.position.x) <= WaitAtTheCurb.APART.x, "and as near the curb")
	free_crowd(crowd)

func _test_who_walks_along_the_main_road_goes_round_them(t: TestRunner) -> void:
	var crowd := _crowd(t, FakeWalkLight.new(_map))
	var waits := _walker(crowd, true, 30.0)
	_run_for(crowd, 1.0)
	var street := _map.lattice().streets(true)
	var corridor := _map.main_road_corridor()
	var x := CrowdLanes.walker_lane_centre(street, corridor, street.curb_lanes()[0], street.sidewalk_lanes())
	var passes: CrowdAgent = crowd.add_recipe_actor("passes", CrowdAgent.Kind.WALKER, Vector2(x, waits.position.y - 200.0),
			Vector2.DOWN, PACE, 9).actor
	var nearest := INF
	for tick in 150:
		crowd.step(STEP)
		if passes.travelling_vertically():
			nearest = minf(nearest, passes.position.distance_to(waits.position))
	t.check(passes.position.y > waits.position.y or not passes.travelling_vertically(), "somebody walks past the corner")
	t.check(nearest > 14.0, "behind the one who stands and not through them (%.0f px)" % nearest)
	free_crowd(crowd)

func _test_one_pushed_from_behind_stays_off_the_road(t: TestRunner) -> void:
	var crowd := _crowd(t, FakeWalkLight.new(_map))
	var walker := _walker(crowd, true, 30.0)
	_run_for(crowd, 2.0)
	var stood := walker.position
	walker.step_aside(Vector2.RIGHT, Tuning.BUMP_STEP_ASIDE, Tuning.BUMP_STEP_ASIDE_TIME)
	_run_for(crowd, 0.5)
	t.check(is_equal_approx(walker.position.x, stood.x) and absf(walker.position.y - stood.y) > 14.0,
			"told to get out of the way they step to the side")
	_run_for(crowd, Tuning.BUMP_STEP_ASIDE_TIME + 1.0)
	t.check(walker.position.is_equal_approx(stood) and walker.velocity() == Vector2.ZERO, "and come back and wait on")
	free_crowd(crowd)
