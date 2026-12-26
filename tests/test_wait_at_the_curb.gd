extends "res://tests/crowd_street_rig.gd"
## `WaitAtTheCurb`, `GapInTheTraffic` and `PeopleOnTheRoad`: some of the crowd wait at the main road's red light, the others
## cross when no car would hit them, and at a crosswalk with no light whoever is on foot goes first and each looks at the other.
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
## The curbs of who walks across the screen, over the main road, and of who walks up it.
var _ground: CurbGround
## Whether the walker `_cross()` watched came over the road.
var _is_over := false

func run(t: TestRunner) -> void:
	_map = StreetMap.full()
	_curbs = CurbPlaces.new(_map, null)
	_ground = _curbs.ground(false)
	_test_one_who_heeds_it_waits_for_green(t)
	_test_nobody_waits_with_the_power_out(t)
	_test_one_who_does_not_heed_it_goes_when_no_car_comes(t)
	_test_they_let_a_car_go_by_first(t)
	_test_no_car_ever_meets_one_who_crosses_on_red(t)
	_test_who_crosses_on_red_keeps_his_line(t)
	_test_a_car_that_comes_up_to_a_slow_one_is_not_past(t)
	_test_two_stand_apart(t)
	_test_one_who_waits_makes_room_for_her(t)
	_test_who_walks_along_the_main_road_passes_them_in_his_lane(t)
	_test_one_pushed_from_behind_stays_off_the_road(t)
	_test_one_pushed_before_the_road_looks_again(t)
	_test_one_told_to_make_way_on_the_road_keeps_his_pace(t)
	_test_the_green_gives_the_place_back(t)
	_test_a_turn_gives_the_place_back(t)
	_test_a_recycle_gives_the_place_back(t)
	_test_the_opening_shots_walkers_give_their_places_back(t)
	_test_the_days_end_gives_the_places_back(t)
	_test_setting_out_on_red_gives_the_place_back(t)
	_test_stepping_onto_the_road_gives_the_place_back(t)
	_test_a_crowd_ticks_before_its_setup(t)
	_test_a_car_stops_for_who_is_on_foot(t)
	_test_a_car_too_near_is_let_by(t)
	_test_a_car_that_has_stood_its_time_is_let_go(t)
	_test_nobody_steps_before_a_car_on_the_crosswalk(t)
	_test_who_is_on_the_road_stands_before_a_car_that_stands_there(t)
	_test_nobody_walks_into_the_tail_of_a_car_that_turns(t)
	_test_no_car_is_put_down_among_people(t)
	_test_a_scene_may_stand_somebody_on_a_crosswalk(t)
	_test_no_roll_puts_anybody_on_a_crosswalk(t)
	_test_a_car_taken_off_the_streets_is_looked_at_no_more(t)

## The first seed from `from` on whose walker heeds the light, or does not.
func _a_seed(heeds: bool, from := 1) -> int:
	var seed_value := from
	while WaitAtTheCurb.heeds_the_light(seed_value) != heeds:
		seed_value += 1
	return seed_value

## Where the western curb is, `before` px short of it, on a lane of the northern sidewalk.
func _short_of_the_curb(before: float, file := 0) -> Vector2:
	var street := _map.lattice().streets(true)
	return Vector2(street.middle_px(_map.main_road_corridor()) - street.road_px() * 0.5 - before, _ground.line(STREET, 0, file))

## A crowd of nobody yet, its box round the corner.
func _crowd(t: TestRunner, lights: FakeWalkLight) -> Crowd:
	var crowd := a_crowd(t, _map, null, lights)
	crowd.use_focus(FakeCrowdFocus.new(_short_of_the_curb(0.0)))
	return crowd

func _walker(crowd: Crowd, heeds: bool, before: float, file := 0, from := 1) -> CrowdAgent:
	return crowd.add_recipe_actor("walker%d" % from, CrowdAgent.Kind.WALKER, _short_of_the_curb(before, file),
			Vector2.RIGHT, PACE, _a_seed(heeds, from)).actor

## Somebody come from the other side, 30 px short of the far curb, on a lane of the same sidewalk.
func _across(crowd: Crowd, heeds: bool, file := 0, from := 1) -> CrowdAgent:
	var at := Vector2(_short_of_the_curb(0.0).x + _ground.road_px() + 30.0, _ground.line(STREET, 0, file))
	return crowd.add_recipe_actor("across%d" % from, CrowdAgent.Kind.WALKER, at, Vector2.LEFT, PACE, _a_seed(heeds, from)).actor

func _car(crowd: Crowd, before: float) -> CrowdAgent:
	var street := _map.lattice().streets(true)
	var corridor := _map.main_road_corridor()
	var lane := CrowdLanes.road_lane(street, 1.0)
	return crowd.add_recipe_actor("car%d" % roundi(before), CrowdAgent.Kind.CAR,
			Vector2(CrowdLanes.lane_centre(street, corridor, lane), _ground.line(STREET, 0, 0) - before), Vector2.DOWN, 150.0, 5).actor

func _run_for(crowd: Crowd, seconds: float) -> void:
	for tick in roundi(seconds / STEP):
		crowd.step(STEP)

## How far short of the curb a walker is, less than nothing on the road.
func _short(walker: CrowdAgent) -> float:
	return _ground.distance_to_the_curb(_map.main_road_corridor(), walker.position.x, walker.lane().direction())

func _test_one_who_heeds_it_waits_for_green(t: TestRunner) -> void:
	var lights := FakeWalkLight.new(_map)
	var crowd := _crowd(t, lights)
	var walker := _walker(crowd, true, 60.0)
	_run_for(crowd, 6.0)
	t.check(absf(_short(walker) - _curbs.stop_before_the_curb(_ground, 0)) <= WaitAtTheCurb.THERE,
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
	t.check(_short(walker) < -_ground.road_px(), "and do not stop on the road when it turns red")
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
			if absf(off.x) < TheCar.half_width(Vector2.DOWN) + 4.0:
				nearest = minf(nearest, absf(off.y))
		t.check(nearest > TheCar.half_length(Vector2.DOWN), "a car %d px off does not meet them (%.0f px at the nearest)" % [before, nearest])
		free_crowd(crowd)

## Lets the crowd go on until `walker` is over the road: how much room `car` left him along its lane, and how far he left the line
## he set out on. `slow` is a car that something ahead of it holds.
func _cross(crowd: Crowd, walker: CrowdAgent, car: CrowdAgent, slow: CrowdAgent = null) -> Vector2:
	var nearest := INF
	var off_line := 0.0
	var line := INF
	for tick in 300:
		if slow != null:
			slow.lane().limit_speed_to(0.0)
		crowd.step(STEP)
		if _short(walker) > 0.0 or _short(walker) < -_ground.road_px():
			continue
		line = walker.position.y if line == INF else line
		off_line = maxf(off_line, absf(walker.position.y - line))
		var off := walker.position - car.position
		if absf(off.x) < TheCar.half_width(Vector2.DOWN) + 4.0:
			nearest = minf(nearest, absf(off.y))
	_is_over = _short(walker) < -_ground.road_px()
	return Vector2(nearest - TheCar.half_length(Vector2.DOWN), off_line)

func _test_who_crosses_on_red_keeps_his_line(t: TestRunner) -> void:
	for before in range(-80, 400, 60):
		# Somebody stands in his lane at the far curb.
		var crowd := _crowd(t, FakeWalkLight.new(_map))
		_across(crowd, true)
		_run_for(crowd, 1.0)
		var walker := _walker(crowd, false, 30.0)
		var found := _cross(crowd, walker, _car(crowd, float(before)))
		t.check(_is_over and found.y < 1.0, "he goes straight over to somebody who stands in his lane (%.1f px off his line)" % found.y)
		t.check(found.x > 0.0, "a car %d px off does not meet him (%.0f px free)" % [before, found.x])
		free_crowd(crowd)
		# Somebody has the place in his lane at this curb, and he the one beside it.
		crowd = _crowd(t, FakeWalkLight.new(_map))
		_walker(crowd, true, 25.0)
		_run_for(crowd, 1.0)
		walker = _walker(crowd, false, 70.0, 0, 50)
		found = _cross(crowd, walker, _car(crowd, float(before) + 100.0))
		t.check(_is_over and found.y < 1.0, "nor does he go back to his lane on the road (%.1f px off his line)" % found.y)
		t.check(found.x > 0.0, "and a car %d px off does not meet him (%.0f px free)" % [before + 100, found.x])
		free_crowd(crowd)

func _test_a_car_that_comes_up_to_a_slow_one_is_not_past(t: TestRunner) -> void:
	# The southern crosswalk, which a car that drives down comes to out of the box: nothing holds it before that.
	var line := _ground.line(STREET, 1, 0)
	var over_the_box := line - _ground.line(STREET, 0, 0)
	for before in range(40, 90, 5):
		var crowd := _crowd(t, FakeWalkLight.new(_map))
		# The car drives in the lane he comes to last, so it is past before he does unless something slows it.
		var at := Vector2(_short_of_the_curb(0.0).x + _ground.road_px() + 22.0, line)
		var walker: CrowdAgent = crowd.add_recipe_actor("walker", CrowdAgent.Kind.WALKER, at, Vector2.LEFT, 72.0, _a_seed(false)).actor
		var slow := _car(crowd, before - 165.0 - over_the_box)
		var found := _cross(crowd, walker, _car(crowd, before - over_the_box), slow)
		t.check(found.x > CarOverALine.ROOM * 0.5, "a car %d px off that brakes for the one ahead leaves him room (%.0f px)" % [before, found.x])
		free_crowd(crowd)

func _test_one_who_waits_makes_room_for_her(t: TestRunner) -> void:
	for off: float in [12.0, 16.0, 40.0, 66.0]:
		var crowd := _crowd(t, FakeWalkLight.new(_map))
		var waits: Array[CrowdAgent] = [_walker(crowd, true, 25.0, 0, 1), _walker(crowd, true, 55.0, 1, 50), _walker(crowd, true, 75.0, 0, 90)]
		_run_for(crowd, 3.0)
		var stood := waits.map(func(walker: CrowdAgent) -> Vector2: return walker.position)
		var her := Vector2(_short_of_the_curb(off).x, waits[0].position.y - 150.0)
		var nearest := INF
		for tick in 100:
			her.y += Tuning.WALK_SPEED * STEP
			for walker in waits:
				walker.lane().strategy().make_way_for(her, Vector2.DOWN * Tuning.WALK_SPEED)
				nearest = minf(nearest, walker.position.distance_to(her))
				t.check(_short(walker) > 0.0, "nobody makes room for her on the road")
			crowd.step(STEP)
		t.check(nearest > Crowd.BUMP_RADIUS, "she walks past them %.0f px from the curb and touches nobody (%.0f px)" % [off, nearest])
		_run_for(crowd, 2.0)
		for who in waits.size():
			var is_back := waits[who].position.distance_to(stood[who] as Vector2) < 1.0
			t.check(is_back and waits[who].velocity() == Vector2.ZERO, "and they stand where they stood")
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
	t.check(absf(one.position.x - other.position.x) <= 2.0 * WaitAtTheCurb.THERE, "and as near the curb")
	free_crowd(crowd)

func _test_who_walks_along_the_main_road_passes_them_in_his_lane(t: TestRunner) -> void:
	var crowd := _crowd(t, FakeWalkLight.new(_map))
	var waits := _walker(crowd, true, 30.0)
	_run_for(crowd, 1.0)
	var street := _map.lattice().streets(true)
	var corridor := _map.main_road_corridor()
	var x := CrowdLanes.walker_lane_centre(street, corridor, street.curb_lanes()[0], street.sidewalk_lanes())
	var passes: CrowdAgent = crowd.add_recipe_actor("passes", CrowdAgent.Kind.WALKER, Vector2(x, waits.position.y - 100.0),
			Vector2.DOWN, PACE, 9).actor
	var nearest := INF
	var off_lane := 0.0
	for tick in 60:
		crowd.step(STEP)
		if passes.travelling_vertically():
			nearest = minf(nearest, passes.position.distance_to(waits.position))
			off_lane = maxf(off_lane, absf(passes.position.x - x))
	t.check(nearest < 40.0, "somebody walks past the corner (%.0f px)" % nearest)
	t.check(nearest >= Crowd.BUMP_RADIUS and off_lane < 1.0, "in his lane, and not through the one who stands (%.0f px)" % nearest)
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

## The gap was asked for one place and one time. Pushed before the road he asks again, so a car that has come since he set
## out does not meet him.
func _test_one_pushed_before_the_road_looks_again(t: TestRunner) -> void:
	for before in range(150, 800, 50):
		var crowd := _crowd(t, FakeWalkLight.new(_map))
		var walker := _walker(crowd, false, 30.0)
		for tick in 90:
			if _short(walker) < _curbs.stop_before_the_curb(_ground, 0) - 2.0:
				break
			crowd.step(STEP)
		t.check(_short(walker) > 0.0 and walker.velocity().x > 0.0, "he has set out and is not at the road yet")
		var car := _car(crowd, float(before))
		walker.step_aside(Vector2.LEFT, Tuning.BUMP_STEP_ASIDE, Tuning.BUMP_STEP_ASIDE_TIME)
		var found := _cross(crowd, walker, car)
		t.check(_is_over and found.x > 0.0, "pushed, a car %d px off does not meet him (%.0f px free)" % [before, found.x])
		free_crowd(crowd)

func _test_one_told_to_make_way_on_the_road_keeps_his_pace(t: TestRunner) -> void:
	for way: Vector2 in [Vector2.LEFT, Vector2.RIGHT]:
		var crowd := _crowd(t, FakeWalkLight.new(_map))
		var walker := _walker(crowd, false, 30.0)
		for tick in 120:
			if _short(walker) < -20.0:
				break
			crowd.step(STEP)
		walker.step_aside(way, Tuning.BUMP_STEP_ASIDE, Tuning.BUMP_STEP_ASIDE_TIME)
		var slowest := INF
		var fastest := 0.0
		for tick in 30:
			crowd.step(STEP)
			slowest = minf(slowest, walker.velocity().x)
			fastest = maxf(fastest, walker.velocity().x)
		t.check(_short(walker) < 0.0 and _short(walker) > -_ground.road_px(), "he is on the road all the while")
		t.check(is_equal_approx(slowest, PACE) and is_equal_approx(fastest, PACE),
				"told to make way %s there, he keeps his pace (%.0f to %.0f px/s)" % [way, slowest, fastest])
		free_crowd(crowd)

## Places of the case's own for `walker`, handed to him as the crowd hands him its own, so that the case can ask whether
## he holds one. The crowd reads only its own lights each tick, so `_run_with()` reads these.
func _with_places(walker: CrowdAgent, lights: FakeWalkLight, cars: Array[CrowdAgent] = []) -> CurbPlaces:
	var places := CurbPlaces.new(_map, lights)
	walker.lane().strategy().use_curbs(places, GapInTheTraffic.new(cars, lights, RoadShare.new()), PeopleOnTheRoad.new())
	return places

func _run_with(crowd: Crowd, places: CurbPlaces, seconds: float) -> void:
	for tick in roundi(seconds / STEP):
		places.refresh()
		crowd.step(STEP)

## Whether somebody who came from the west on the northern sidewalk holds a place in the lane `_walker()` puts him in.
func _is_held(places: CurbPlaces) -> bool:
	return places.has_somebody_in(CurbPlaces.curb_of(false, _map.main_road_corridor(), STREET, 1.0, _ground.first_lane(0)), 0)

func _test_the_green_gives_the_place_back(t: TestRunner) -> void:
	var lights := FakeWalkLight.new(_map)
	var crowd := _crowd(t, lights)
	var walker := _walker(crowd, true, 30.0)
	var places := _with_places(walker, lights)
	_run_with(crowd, places, 3.0)
	t.check(_is_held(places), "he holds a place while it is red")
	lights.show_people(true)
	_run_with(crowd, places, STEP * WaitAtTheCurb.LOOKS_EVERY)
	t.check(_short(walker) > 0.0 and not _is_held(places), "and gives it back as it turns green, still short of the curb")
	free_crowd(crowd)

## A body put across the crosswalk ahead of him, so that he rounds the corner instead, as anybody does before a way that
## is shut.
func _test_a_turn_gives_the_place_back(t: TestRunner) -> void:
	var ahead: Array[Vector2i] = []
	for file in 2:
		ahead.append(_map.world_to_tile(_short_of_the_curb(-1.0, file)))
	_map.obstruct_tiles(1, ahead)
	var lights := FakeWalkLight.new(_map)
	var crowd := _crowd(t, lights)
	var walker := _walker(crowd, true, 60.0)
	var places := _with_places(walker, lights)
	var was_held := false
	for tick in 90:
		_run_with(crowd, places, STEP)
		was_held = was_held or _is_held(places)
		if walker.travelling_vertically():
			break
	_run_with(crowd, places, STEP)
	t.check(was_held and walker.travelling_vertically(), "one who holds a place turns the corner before a crosswalk that is shut")
	t.check(not _is_held(places), "and gives it back")
	free_crowd(crowd)
	_map.clear_day_obstructions()

func _test_a_recycle_gives_the_place_back(t: TestRunner) -> void:
	var lights := FakeWalkLight.new(_map)
	var crowd := _crowd(t, lights)
	var focus := FakeCrowdFocus.new(_short_of_the_curb(0.0))
	crowd.use_focus(focus)
	var walker := _walker(crowd, true, 30.0)
	var places := _with_places(walker, lights)
	_run_with(crowd, places, 3.0)
	var stood := walker.position
	focus.move_to(stood + Vector2(0.0, 3000.0))
	_run_with(crowd, places, STEP * 3.0)
	t.check(walker.position.distance_to(stood) > 1000.0, "with the crowd's box gone elsewhere he comes back in there")
	t.check(not _is_held(places), "and his place is given back at once")
	free_crowd(crowd)

func _test_the_opening_shots_walkers_give_their_places_back(t: TestRunner) -> void:
	var lights := FakeWalkLight.new(_map)
	var crowd := _crowd(t, lights)
	# Seated over the day's count of nobody, so he is the one taken away again.
	crowd.seat_walkers_for_the_shot(RandomNumberGenerator.new())
	var focus := FakeCrowdFocus.new(_short_of_the_curb(0.0))
	crowd.use_focus(focus)
	var walker := _walker(crowd, true, 30.0)
	var places := _with_places(walker, lights)
	_run_with(crowd, places, 3.0)
	# The shot's camera moves on, so that he is out of sight and may go.
	focus.move_to(walker.position + Vector2(0.0, 3000.0))
	_run_with(crowd, places, STEP)
	t.check(_is_held(places), "a walker of the opening shot holds a place")
	crowd.let_go_of_the_shot_walkers()
	t.check(crowd.agent_count() == 0 and not _is_held(places), "and gives it back as he is taken away")
	free_crowd(crowd)

## The crowd's own places here: the day's end is the crowd's, so the next one to come shows that the place is free.
func _test_the_days_end_gives_the_places_back(t: TestRunner) -> void:
	var crowd := _crowd(t, FakeWalkLight.new(_map))
	var yesterdays := _walker(crowd, true, 30.0)
	_run_for(crowd, 3.0)
	t.check(absf(_short(yesterdays) - _curbs.stop_before_the_curb(_ground, 0)) <= WaitAtTheCurb.THERE, "one stands in the first place")
	crowd.clear()
	var walker := _walker(crowd, true, 60.0, 0, 500)
	_run_for(crowd, 3.0)
	var off_line := absf(walker.position.y - _ground.line(STREET, 0, 0))
	t.check(off_line <= WaitAtTheCurb.APART and absf(_short(walker) - _curbs.stop_before_the_curb(_ground, 0)) <= WaitAtTheCurb.THERE,
			"with the day over, the next one gets it (%.0f px short, %.0f px off his line)" % [_short(walker), off_line])
	free_crowd(crowd)

func _test_setting_out_on_red_gives_the_place_back(t: TestRunner) -> void:
	var lights := FakeWalkLight.new(_map)
	var crowd := _crowd(t, lights)
	var walker := _walker(crowd, false, 30.0)
	# One car that comes, so that he has to stand for it first.
	var places := _with_places(walker, lights, [_car(crowd, 60.0)])
	var was_held := false
	for tick in 90:
		if _short(walker) < _curbs.stop_before_the_curb(_ground, 0) - 2.0:
			break
		_run_with(crowd, places, STEP)
		was_held = was_held or _is_held(places)
	t.check(was_held and _short(walker) > 0.0, "he held a place and has set out, still short of the curb")
	t.check(not _is_held(places), "and holds none from then on")
	free_crowd(crowd)

func _test_stepping_onto_the_road_gives_the_place_back(t: TestRunner) -> void:
	var lights := FakeWalkLight.new(_map)
	var crowd := _crowd(t, lights)
	var walker := _walker(crowd, true, 30.0)
	var places := _with_places(walker, lights)
	_run_with(crowd, places, 3.0)
	t.check(_is_held(places), "he holds a place")
	# Pushed over the curb, as by somebody who comes up behind him: moved, and told to get out of the way with it.
	walker.lane().be_placed_at(walker.position + Vector2(_short(walker) + 20.0, 0.0))
	walker.step_aside(Vector2.RIGHT, Tuning.BUMP_STEP_ASIDE, Tuning.BUMP_STEP_ASIDE_TIME)
	_run_with(crowd, places, STEP)
	t.check(_short(walker) < 0.0 and not _is_held(places), "on the road he holds none")
	free_crowd(crowd)

## A crowd that has had no `setup()` has no curbs and no gap, and its tick asks neither: an error here fails the run.
func _test_a_crowd_ticks_before_its_setup(t: TestRunner) -> void:
	var crowd := Crowd.new()
	crowd.step(STEP)
	t.check(crowd.agent_count() == 0, "a crowd with no setup ticks, with nobody in it")
	crowd.free()

# ---------------------------------------------------------------- a crosswalk with no light ---

## The street running up the screen whose crosswalks no light decides.
const SIDE := 3

## How often a car of the shot is asked for until one lands where the case needs it.

func _side_curb() -> float:
	return _ground.distance_to_the_curb(SIDE, 0.0, 1.0)

## Somebody who comes to that street's western curb, `before` px short of it, on a lane of the northern sidewalk or the southern.
func _at_the_side(crowd: Crowd, before: float, sidewalk := 0, from := 1) -> CrowdAgent:
	return crowd.add_recipe_actor("side%d" % from, CrowdAgent.Kind.WALKER, Vector2(_side_curb() - before, _ground.line(STREET, sidewalk, 0)),
			Vector2.RIGHT, PACE, from).actor

## A car that drives down that street, its middle `before` px above the northern crosswalk's first line.
func _side_car(crowd: Crowd, before: float, seed_value := 5) -> CrowdAgent:
	var street := _map.lattice().streets(true)
	return crowd.add_recipe_actor("sidecar%d" % roundi(before), CrowdAgent.Kind.CAR,
			Vector2(CrowdLanes.lane_centre(street, SIDE, CrowdLanes.road_lane(street, 1.0)), _ground.line(STREET, 0, 0) - before),
			Vector2.DOWN, 150.0, seed_value).actor

func _side_crowd(t: TestRunner) -> Crowd:
	var crowd := a_crowd(t, _map, null, FakeWalkLight.new(_map))
	crowd.use_focus(FakeCrowdFocus.new(Vector2(_side_curb(), _ground.line(STREET, 0, 0))))
	return crowd

func _short_of_the_side(walker: CrowdAgent) -> float:
	return _side_curb() - walker.position.x

## Whether the middle of `walker` is on the ground `car` stands on.
func _is_under(walker: CrowdAgent, car: CrowdAgent) -> bool:
	var off := walker.position - car.position
	var heading := car.heading()
	return absf(off.dot(heading)) < TheCar.half_length(heading) and absf(off.dot(heading.orthogonal())) < TheCar.half_width(heading)

func _test_a_car_stops_for_who_is_on_foot(t: TestRunner) -> void:
	for sidewalk: int in [0, 1]:
		var crowd := _side_crowd(t)
		var walker := _at_the_side(crowd, 40.0, sidewalk)
		# Far enough off to stop calmly, near enough that it would come while he is on the road.
		var car := _side_car(crowd, 230.0)
		var slowest := INF
		var stood := false
		for tick in 240:
			crowd.step(STEP)
			t.check(not _is_under(walker, car), "nobody is driven through")
			if _short_of_the_side(walker) > 0.0:
				stood = stood or walker.velocity() == Vector2.ZERO
			elif _short_of_the_side(walker) > -_ground.road_px():
				slowest = minf(slowest, car.speed())
		t.check(not stood, "with a car that can stop he goes over without a stop")
		# Beyond the junction he is out of its lane before it comes.
		t.check(sidewalk == 1 or slowest < 60.0, "the car brakes for him on the crosswalk (%.0f px/s)" % slowest)
		t.check(_short_of_the_side(walker) < -_ground.road_px() and car.position.y > _ground.line(STREET, 1, 1), "and both are over")
		free_crowd(crowd)

func _test_a_car_too_near_is_let_by(t: TestRunner) -> void:
	for before in range(0, 160, 20):
		var crowd := _side_crowd(t)
		var walker := _at_the_side(crowd, 30.0)
		var car := _side_car(crowd, float(before))
		for tick in 150:
			crowd.step(STEP)
			t.check(not _is_under(walker, car), "a car %d px off that cannot stop calmly is let by" % before)
		t.check(_short_of_the_side(walker) < 0.0, "and he goes once it is")
		free_crowd(crowd)

func _test_a_car_that_has_stood_its_time_is_let_go(t: TestRunner) -> void:
	var crowd := _side_crowd(t)
	var car := _side_car(crowd, 230.0)
	var stood := 0.0
	for tick in roundi(20.0 / STEP):
		# Somebody comes every second, for as long as it takes.
		if tick % 30 == 0:
			_at_the_side(crowd, 60.0, 0, 100 + tick)
		crowd.step(STEP)
		if car.position.y > _ground.line(STREET, 0, 1):
			break
		stood += STEP if car.speed() < 1.0 else 0.0
	t.check(stood >= CarStrategy.STANDS_FOR_PEOPLE, "a car stands while people go over (%.1f s)" % stood)
	t.check(stood < CarStrategy.STANDS_FOR_PEOPLE + 5.0, "and the next ones let it go, however many come (%.1f s)" % stood)
	free_crowd(crowd)

## A car that stands in the far lane, `off` px down the street from the northern crosswalk's first line.
func _car_in_the_far_lane(crowd: Crowd, off := 0.0) -> CrowdAgent:
	var street := _map.lattice().streets(true)
	return crowd.add_recipe_actor("farcar", CrowdAgent.Kind.CAR,
			Vector2(CrowdLanes.lane_centre(street, SIDE, CrowdLanes.road_lane(street, -1.0)), _ground.line(STREET, 0, 0) + off),
			Vector2.UP, 150.0, 5).actor

## Runs the crowd for `seconds` with `car` held where it stands.
func _hold(crowd: Crowd, car: CrowdAgent, seconds: float) -> void:
	for tick in roundi(seconds / STEP):
		car.lane().limit_speed_to(0.0)
		crowd.step(STEP)

## He does not set out at all, though the lane at his curb is free: the look before the first step, and not the car telling
## him on the road (`WalkOver.stand_before_a_car()`), which would leave him standing between the two lanes.
func _test_nobody_steps_before_a_car_on_the_crosswalk(t: TestRunner) -> void:
	var crowd := _side_crowd(t)
	var walker := _at_the_side(crowd, 30.0)
	var car := _car_in_the_far_lane(crowd)
	_hold(crowd, car, 3.0)
	t.check(_is_over_his_line(car, walker) and _short_of_the_side(walker) > 0.0,
			"he stays at the curb for a car that stands on the crosswalk in the far lane (%.0f px short)" % _short_of_the_side(walker))
	free_crowd(crowd)

## The other half: he is on the road already, so no look holds him.
func _test_who_is_on_the_road_stands_before_a_car_that_stands_there(t: TestRunner) -> void:
	var crowd := _side_crowd(t)
	var walker := _at_the_side(crowd, -10.0)
	var car := _car_in_the_far_lane(crowd)
	var was_met := false
	for tick in 90:
		_hold(crowd, car, STEP)
		was_met = was_met or _is_under(walker, car)
	t.check(not was_met and walker.velocity() == Vector2.ZERO and _short_of_the_side(walker) < -10.0 and _short_of_the_side(walker) > -_ground.road_px(),
			"on the road he goes up to a car that stands on the crosswalk and stands before it (%.0f px on)" % -_short_of_the_side(walker))
	free_crowd(crowd)

## The streets with every arm of the junction shut to cars but the northern one and the one to `out`, so that the car that comes
## down turns that way.
func _turned_to(out: Vector2) -> CityMap:
	var map := StreetMap.full()
	map.hold_segment(Vector3i(SIDE, STREET, 1), HeldStreets.Why.SEAL)
	map.hold_segment(Vector3i(SIDE if out == Vector2.LEFT else SIDE - 1, STREET, 0), HeldStreets.Why.SEAL)
	return map

## Steps the crowd until the car is `off` px before the junction, less than nothing in it, and puts somebody down at `at` then.
## Whether the car is ever on him in the eight seconds after it.
func _turn_and_meet(t: TestRunner, out: Vector2, off: float, at: Vector2, way: Vector2) -> bool:
	var streets := _map
	_map = _turned_to(out)
	var crowd := _side_crowd(t)
	var car := _side_car(crowd, 230.0)
	while car.distance_to_junction() > off and not car.lane().is_in_the_arc():
		crowd.step(STEP)
	var placed := crowd.add_recipe_actor("crosses", CrowdAgent.Kind.WALKER, at, way, PACE, 3)
	t.check(placed["error"] == "", "somebody is on the crosswalk (%s)" % placed["error"])
	var walker: CrowdAgent = placed.actor
	var was_met := false
	var turned := false
	for tick in 240:
		crowd.step(STEP)
		was_met = was_met or _is_under(walker, car)
		turned = turned or car.heading().is_equal_approx(out)
	t.check(turned, "the car turns %s" % out)
	free_crowd(crowd)
	_map = streets
	return was_met

## He comes to the car's lane as it is over the crosswalk and swings away: its tail is there still.
func _test_nobody_walks_into_the_tail_of_a_car_that_turns(t: TestRunner) -> void:
	for out: Vector2 in [Vector2.LEFT, Vector2.RIGHT]:
		for off: float in [-40.0, -60.0, -80.0, -100.0, -120.0]:
			for on: float in [70.0, 85.0]:
				var at := Vector2(_side_curb() + on, _ground.line(STREET, 0, 1))
				t.check(not _turn_and_meet(t, out, off, at, Vector2.LEFT), "nobody %.0f px on walks into a car that turns %s, %.0f px in the junction" % [on, out, -off])

func _is_over_his_line(car: CrowdAgent, walker: CrowdAgent) -> bool:
	return absf(car.position.y - walker.position.y) < TheCar.half_length(Vector2.DOWN)

func _test_no_car_is_put_down_among_people(t: TestRunner) -> void:
	var crowd := _side_crowd(t)
	var walker := _at_the_side(crowd, 20.0)
	while _short_of_the_side(walker) > -20.0:
		crowd.step(STEP)
	var car := _side_car(crowd, 10.0)
	t.check(not car.lane().strategy().is_clear_of_crossing_traffic(), "in a junction with somebody on the road no car is put down")
	free_crowd(crowd)

## A scene puts people where its picture has them, and a car that comes lets them over.
func _test_a_scene_may_stand_somebody_on_a_crosswalk(t: TestRunner) -> void:
	for on in range(10, roundi(_ground.road_px()), 20):
		var crowd := _side_crowd(t)
		var placed := crowd.add_recipe_actor("stands", CrowdAgent.Kind.WALKER,
				Vector2(_side_curb() + on, _ground.line(STREET, 0, 0)), Vector2.RIGHT, PACE, 3)
		t.check(placed["error"] == "", "somebody is put down %d px over the curb (%s)" % [on, placed["error"]])
		var walker: CrowdAgent = placed.actor
		var car := _side_car(crowd, 230.0)
		var was_met := false
		var paused := false
		for tick in 90:
			crowd.step(STEP)
			was_met = was_met or _is_under(walker, car)
			paused = paused or _short_of_the_side(walker) > -_ground.road_px() and walker.velocity().x <= 0.0
		t.check(not was_met and not paused and _short_of_the_side(walker) < -_ground.road_px(), "and goes over from there, and the car lets him")
		free_crowd(crowd)

func _test_no_roll_puts_anybody_on_a_crosswalk(t: TestRunner) -> void:
	var walkers := 0
	var on_a_road := 0
	for seed_value in 4:
		var crowd := _side_crowd(t)
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		crowd.start_day(1, rng, _map.world_size() * 0.5)
		for agent in crowd.agents():
			if not agent.is_car():
				walkers += 1
				on_a_road += int(Tile.is_road(_map.tile_at(_map.world_to_tile(agent.position))))
		free_crowd(crowd)
	t.check(walkers > 100 and on_a_road == 0, "of %d people a morning puts down %d stand on a road" % [walkers, on_a_road])

## A camera standing over a piece of ground, whose shot has room for one car alone, which drives down the screen from there.
class OneCarsWay extends FakeCameraWay:
	var _on: Rect2
	var _has_one := false

	func _init(on: Rect2) -> void:
		super(on.get_center(), Vector2.ZERO, 1.0)
		_on = on

	## Overrides FakeCameraWay.lets_a_car_drive.
	func lets_a_car_drive(at: Vector2, drives: Vector2, _since: float, _until: float) -> bool:
		if _has_one or drives.y <= 0.0 or not _on.has_point(at):
			return false
		_has_one = true
		return true

## The walkers' look at the traffic is kept for a few ticks (`GapInTheTraffic.GATHERS_EVERY`), and the opening shot frees its
## cars whenever it likes: a freed car read there is an engine error, which fails the run. A car that stands on the crosswalk keeps
## four people looking, and one of the shot's comes to the same junction.
func _test_a_car_taken_off_the_streets_is_looked_at_no_more(t: TestRunner) -> void:
	for after in 6:
		var crowd := _side_crowd(t)
		var at := Vector2(_side_curb(), _ground.line(STREET, 0, 0))
		var near := Rect2(at - Vector2(0.0, 400.0), Vector2(_ground.road_px(), 300.0))
		var rng := RandomNumberGenerator.new()
		rng.seed = 3
		crowd.seat_cars_for_the_shot(OneCarsWay.new(near), rng)
		t.check(crowd.agent_count() == 1, "a car of the shot is seated before the junction")
		var car: CrowdAgent = crowd.agents()[0]
		# Over both lines of the crosswalk.
		var stands := _car_in_the_far_lane(crowd, (_ground.line(STREET, 0, 1) - _ground.line(STREET, 0, 0)) * 0.5)
		var walkers: Array[CrowdAgent] = []
		for which in 4:
			# Two from either side, one in each lane, each a tick's walk behind the one before, so that they look on different ticks.
			var way := 1.0 if which < 2 else -1.0
			walkers.append(crowd.add_recipe_actor("looks%d" % which, CrowdAgent.Kind.WALKER,
					Vector2(_side_curb() + _ground.road_px() * float(which >= 2) - (20.0 + PACE * STEP * which) * way, _ground.line(STREET, 0, which % 2)),
					Vector2(way, 0.0), PACE, 1 + which).actor)
		for tick in 30 + after:
			car.lane().limit_speed_to(0.0)
			stands.lane().limit_speed_to(0.0)
			crowd.step(STEP)
		crowd.let_go_of_the_shot_cars()
		t.check(not is_instance_valid(car), "and is gone")
		_hold(crowd, stands, 0.2)
		t.check(walkers.all(func(walker: CrowdAgent) -> bool: return not Tile.is_road(_map.tile_at(_map.world_to_tile(walker.position)))),
				"the ones at the curbs look on")
		free_crowd(crowd)
