extends RefCounted
## `CrosswalkWish`, whether she plainly wants to cross a street at its crosswalk: on the paint for as long as she is,
## at the curb for a few seconds out of every few more, walking toward it from beside it, and not for being near. What a
## car does with the answer is `test_car_strategy.gd`'s, `test_crowd_on_streets.gd`'s and `test_police_car.gd`'s.
##
## Asked on the drawn streets of `StreetMap.full()` with no city, at the crosswalk over the third street across the
## screen beside the third street up it, on the block's side.

const STEP := 1.0 / 30.0
const WALK := Tuning.WALK_SPEED

## The px where that street starts, up and down, and the crosswalk's middle, left to right.
var _top := 0.0
var _middle := 0.0
var _low_curb := 0.0
var _high_curb := 0.0

func run(t: TestRunner) -> void:
	var across := Lattices.across()
	_top = across.start_px(2)
	_low_curb = _top + across.sidewalk_px()
	_high_curb = _low_curb + across.road_px()
	_middle = Lattices.up().start_px(2) + Lattices.up().sidewalk_px() * 0.5
	var map := StreetMap.full()
	t.check(map.is_crossing(map.world_to_tile(Vector2(_middle, _low_curb + 10.0))), "the cases stand at a crosswalk")
	_test_standing_at_the_curb_holds_the_traffic_and_lets_it_go_by_turns(t, map)
	_test_being_near_is_not_wanting(t, map)
	_test_walking_toward_the_crosswalk_is(t, map)
	_test_on_the_road_she_is_waited_for_as_long_as_she_is_there(t, map)
	_test_having_crossed_she_is_waited_for_no_more(t, map)
	_test_at_the_curb_of_the_main_road_her_light_tells_her(t, map)
	_test_the_right_to_the_main_road_comes_with_her_green_and_stays_to_the_curb(t, map)
	_test_the_corner_she_cuts_is_hers_as_far_as_she_comes_next(t, map)
	_test_running_along_the_road_to_it_she_has_the_ground_beside_it(t, map)
	_test_a_crosswalk_is_near_her_before_she_is_on_its_street(t, map)

func _wishes(wish: CrosswalkWish) -> bool:
	return WishAt.wants(wish, false)

## For how many of `seconds` she is waited for from now, standing or walking.
func _held(wish: CrosswalkWish, at: Vector2, seconds: float, velocity := Vector2.ZERO) -> float:
	var held := 0.0
	for tick in roundi(seconds / STEP):
		wish.follow(STEP, at, velocity)
		held += STEP if _wishes(wish) else 0.0
	return held

func _test_standing_at_the_curb_holds_the_traffic_and_lets_it_go_by_turns(t: TestRunner, map: CityMap) -> void:
	for y: float in [_low_curb - 10.0, _high_curb + 10.0]:
		var wish := CrosswalkWish.new(map)
		var at := Vector2(_middle, y)
		t.check(is_equal_approx(_held(wish, at, CrosswalkWish.HOLDS_SECONDS - 0.5), CrosswalkWish.HOLDS_SECONDS - 0.5),
				"at the curb she is waited for from the first tick")
		_held(wish, at, 1.0)
		t.check(_held(wish, at, CrosswalkWish.GOES_SECONDS - 1.5) == 0.0, "then the traffic goes on past her")
		_held(wish, at, 1.5)
		t.check(_wishes(wish), "and waits again, however long she has stood there")

func _test_being_near_is_not_wanting(t: TestRunner, map: CityMap) -> void:
	var wish := CrosswalkWish.new(map)
	t.check(_held(wish, Vector2(_middle, _top + 10.0), 2.0) == 0.0, "not against the wall behind the curb")
	var last := Lattices.up().start_px(2)
	for tiles: int in [1, 2, 3, 5]:
		var beside := Vector2(last - (tiles - 0.5) * Tuning.TILE_SIZE, _low_curb - 10.0)
		if tiles == 1:
			beside.x = last - CrosswalkWish.CURB_PAST_THE_PAINT - 1.0
		t.check(_held(wish, beside, 2.0) == 0.0, "not standing %d tiles along the block" % tiles)
		t.check(_held(wish, beside, 0.5, Vector2(-WALK, 0.0)) == 0.0, "nor walking away there")
	t.check(_held(wish, Vector2(_middle, _low_curb - 10.0), 0.5, Vector2(0.0, -WALK)) == 0.0,
			"not at the curb walking away from the road")
	t.check(_held(wish, Vector2(_middle, _low_curb - 60.0), 0.5, Vector2(WALK, 0.0)) == 0.0,
			"nor going past behind the curb")

func _test_walking_toward_the_crosswalk_is(t: TestRunner, map: CityMap) -> void:
	var wish := CrosswalkWish.new(map)
	t.check(_held(wish, Vector2(_middle, _top + 10.0), 0.2, Vector2(0.0, WALK)) > 0.19, "from the wall, to the road")
	t.check(_held(wish, Vector2(Lattices.up().start_px(2) - 40.0, _low_curb - 10.0), 0.2, Vector2(WALK, 0.0)) > 0.19,
			"along the curb, toward the paint")
	var at := Vector2(_middle, _low_curb - 10.0)
	_held(wish, at, CrosswalkWish.HOLDS_SECONDS + 1.0)
	t.check(not _wishes(wish), "while the traffic goes on past her")
	t.check(_held(wish, at, 0.2, Vector2(0.0, WALK)) > 0.19, "she is waited for as soon as she walks to the road")

func _test_on_the_road_she_is_waited_for_as_long_as_she_is_there(t: TestRunner, map: CityMap) -> void:
	var wish := CrosswalkWish.new(map)
	var long := (CrosswalkWish.HOLDS_SECONDS + CrosswalkWish.GOES_SECONDS) * 2.0
	t.check(is_equal_approx(_held(wish, Vector2(_middle, (_low_curb + _high_curb) * 0.5), long), long),
			"on the paint a car never sets off at her")
	wish.forget()
	t.check(not _wishes(wish), "and nobody is waited for once she is gone")

func _test_having_crossed_she_is_waited_for_no_more(t: TestRunner, map: CityMap) -> void:
	for back: bool in [false, true]:
		var wish := CrosswalkWish.new(map)
		_held(wish, Vector2(_middle, _low_curb - 10.0), 1.0)
		_held(wish, Vector2(_middle, _low_curb + 20.0), 1.0)
		var off := Vector2(_middle, _low_curb - 10.0 if back else _high_curb + 10.0)
		var held := _held(wish, off, 2.0)
		t.check(held > 1.9 if back else held == 0.0,
				"stepping back to the curb she came from, she still wants to cross" if back
				else "having crossed, she is not waited for at the far curb")
		_held(wish, off, CrosswalkWish.GOES_SECONDS - 1.5)
		t.check(_wishes(wish) != back, "until she has stood there a while" if not back else "for as long as at any curb")

## At the main road's curb she stands because her light is red, so standing there is no wish; walking to the road and being
## on it are.
func _test_at_the_curb_of_the_main_road_her_light_tells_her(t: TestRunner, map: CityMap) -> void:
	var up := Lattices.up()
	var curb := up.start_px(map.main_road_corridor()) + up.sidewalk_px()
	var beside := Lattices.across().start_px(2) + Lattices.across().sidewalk_px() * 0.5
	t.check(map.is_crossing(map.world_to_tile(Vector2(curb + 10.0, beside))), "she is at a crosswalk over the main road")
	var wish := CrosswalkWish.new(map)
	for case: Array in [[curb - 10.0, 0.0, false], [curb - 10.0, WALK, true], [curb + 10.0, 0.0, true]]:
		var at := Vector2(case[0], beside)
		wish.follow(STEP, at, Vector2(case[1], 0.0))
		t.check(WishAt.wants(wish, true) == case[2] and WishAt.is_level(wish, true, at),
				"%.0f px from the main road's curb, walking at %.0f px/s, she %s waited for" % [case[0] - curb, case[1],
				"is" if case[2] else "is not"])

## The seconds until the crosswalk over the main road is hers against a car that drives along it.
func _hers_in(wish: CrosswalkWish) -> float:
	for one in wish.crossings():
		if one.runs_up():
			return one.seconds_until_hers(false)
	return -1.0

## Over the main road she has the right from her green, keeps it through the red until she is at a curb, and has none
## against the traffic along it with the power out; over an ordinary street always.
func _test_the_right_to_the_main_road_comes_with_her_green_and_stays_to_the_curb(t: TestRunner, map: CityMap) -> void:
	var up := Lattices.up()
	var curb := up.start_px(map.main_road_corridor()) + up.sidewalk_px()
	var beside := Lattices.across().start_px(2) + Lattices.across().sidewalk_px() * 0.5
	var box := Vector2i(map.main_road_corridor(), 2)
	var signals := TrafficSignals.new(map)
	var wish := CrosswalkWish.new(map, signals)
	var at_the_curb := Vector2(curb - 10.0, beside)
	var on_the_road := Vector2(curb + 20.0, beside)
	while not signals.green_for(box, true):
		signals.advance(STEP)
	wish.follow(STEP, at_the_curb, Vector2.ZERO)
	var waits := _hers_in(wish)
	t.check(waits > 0.0 and is_equal_approx(waits, signals.seconds_until_green(box, false)), "on red it is hers in %.1f s" % waits)
	wish.follow(STEP, on_the_road, Vector2.ZERO)
	t.check(_hers_in(wish) > 0.0, "stepping out on red does not make it hers")
	wish.follow(STEP, at_the_curb, Vector2.ZERO)
	while not signals.green_for(box, false):
		signals.advance(STEP)
	wish.follow(STEP, on_the_road, Vector2.ZERO)
	t.check(_hers_in(wish) == 0.0, "on her green it is hers")
	while not signals.green_for(box, true):
		signals.advance(STEP)
	wish.follow(STEP, on_the_road, Vector2.ZERO)
	t.check(_hers_in(wish) == 0.0, "and still when it has turned red with her half way")
	wish.follow(STEP, at_the_curb, Vector2.ZERO)
	t.check(_hers_in(wish) > 0.0, "but no longer once she is at a curb")
	signals.use_power(false)
	wish.follow(STEP, on_the_road, Vector2.ZERO)
	t.check(_hers_in(wish) == INF, "with the power out it is never hers against what drives along it")
	wish.follow(STEP, Vector2(_middle, _low_curb + 20.0), Vector2.ZERO)
	t.check(wish.crossings().any(func(one: HerCrossing) -> bool: return not one.runs_up() and one.seconds_until_hers(false) == 0.0),
			"and an ordinary street's always is")

## Walking over a crosswalk aslant, she has the ground beside its paint as far as she is and comes to next, so a car beside
## her is in her way before she is level with it; standing there, no further than she is.
func _test_the_corner_she_cuts_is_hers_as_far_as_she_comes_next(t: TestRunner, map: CityMap) -> void:
	var wish := CrosswalkWish.new(map)
	var at := Vector2(_middle, _low_curb + 20.0)
	while map.is_crossing(map.world_to_tile(at)):
		at.x += 1.0
	wish.follow(STEP, at, Vector2.ZERO)
	var ahead := at + Vector2(10.0, 0.0)
	var is_hers := func() -> bool: return wish.crossings().any(func(one: HerCrossing) -> bool:
		return not one.runs_up() and one.ground().has_point(ahead))
	t.check(not is_hers.call(), "standing at the paint's side, 10 px further is not hers")
	wish.follow(STEP, at, Vector2(WALK, WALK))
	t.check(is_hers.call(), "walking on that way, it is")
	var before_the_curb := Vector2(ahead.x - 12.0, _low_curb - 4.0)
	wish.follow(STEP, before_the_curb, Vector2(0.0, WALK))
	t.check(not is_hers.call(), "walking straight to the road at the paint, the ground beside it is not hers")
	wish.follow(STEP, before_the_curb, Vector2(WALK, WALK))
	t.check(is_hers.call(), "walking to it aslant, it is before she is off the curb")

## She runs along the road from the middle of the block: the ground beside the paint is hers as she comes to it, before she
## is near enough to stand at it, and no crosswalk is hers there for only standing, going the other way or being far off. Nobody
## waits before a junction for it.
func _test_running_along_the_road_to_it_she_has_the_ground_beside_it(t: TestRunner, map: CityMap) -> void:
	var at := Vector2(_middle, _low_curb + 20.0)
	while map.is_crossing(map.world_to_tile(at)):
		at.x += 1.0
	var beside_it := at + Vector2(30.0, 0.0)
	var is_hers := func(from: float, runs: float) -> bool:
		var wish := CrosswalkWish.new(map)
		wish.follow(STEP, at + Vector2(from, 0.0), Vector2(runs, 0.0))
		return wish.crossings().any(func(one: HerCrossing) -> bool:
			return not one.runs_up() and one.ground().has_point(beside_it) and not one.steps_out())
	var off := GiveWay.CAR_ZEBRA_WAIT_RADIUS + 30.0
	t.check(is_hers.call(off, -Tuning.RUN_SPEED), "running to it along the road, the ground beside the paint is hers")
	t.check(not is_hers.call(off, 0.0) and not is_hers.call(off, Tuning.RUN_SPEED), "standing there or running away from it, it is not")
	t.check(not is_hers.call(off + Tuning.RUN_SPEED * VehicleTouch.SEES_HER_COME, -Tuning.RUN_SPEED), "nor from farther off")

## Along the other street's sidewalk she is a corner's width from this one's curb at a run before a car could stand, so the
## crosswalk counts as near her from as far off as she runs meanwhile, on either side of the street, and nobody waits.
func _test_a_crosswalk_is_near_her_before_she_is_on_its_street(t: TestRunner, map: CityMap) -> void:
	var stands_in := WayPastHer.NOTICES_WITHIN + (Tuning.CAR_SPEED.y - CarStrategy.CRAWLS_AT) / Tuning.CAR_BRAKE
	var end := _high_curb + Lattices.across().sidewalk_px()
	var is_near := func(at: Vector2) -> bool:
		var wish := CrosswalkWish.new(map)
		wish.follow(STEP, at, Vector2.ZERO)
		return wish.crossings().any(func(one: HerCrossing) -> bool: return not one.runs_up() and not one.wants_to_cross() \
				and one.ground().position.y == _low_curb)
	for off: float in [1.0, Tuning.RUN_SPEED * stands_in]:
		t.check(is_near.call(Vector2(_middle, _top - off)) and is_near.call(Vector2(_middle, end + off)),
				"%.0f px off the street its crosswalk is near her, and nobody waits for her" % off)
	t.check(not is_near.call(Vector2(_middle, _top - CrosswalkWish.COMES_TO_IT - 1.0)), "farther off it is not")
