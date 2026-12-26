extends RefCounted
## `VehicleTouch`, a vehicle at one place of it (`VehicleThere`) and the ground they are asked of (`HerGround`): how soon she
## could be where a vehicle goes past her, when it is past, and when she stays clear of all it could drive over. The least time is held against her walking there herself, starting and turning as she does.

const TICK := 1.0 / 60.0
## A vehicle's middle to its side and to its bumper.
const SIDE := 15.0
const HALF := 26.0
const HER := Vector2(1000.0, 1000.0)

func run(t: TestRunner) -> void:
	_test_no_way_of_hers_is_quicker_than_the_least_time(t)
	_test_her_stroller_turned_away_gives_the_car_longer(t)
	_test_behind_it_she_needs_longer_to_its_front_than_to_its_rear(t)
	_test_it_is_past_her_with_its_tail(t)
	_test_clear_of_its_band_is_on_one_side_of_it_all_along(t)

func _a_car() -> GroundShape:
	return GroundShape.segment(HALF - SIDE, SIDE)

func _facing(way: Vector2) -> HerGround:
	return HerGround.new(HER, HER + way * Tuning.PLAYER_BODY_RADIUS, Stroller.PRAM_BODY_RADIUS)

## She runs for a line `way` px off from every facing, from a stand and from a walk along it: she is not there before the
## time that was said, less the tick the walk is counted in, and running straight at it no more than two later.
func _test_no_way_of_hers_is_quicker_than_the_least_time(t: TestRunner) -> void:
	var early: Array[String] = []
	var late: Array[String] = []
	for way: float in [24.0, 30.0, 45.0, 90.0]:
		for faces in 8:
			for going: Vector2 in [Vector2.ZERO, Vector2(0.0, Tuning.WALK_SPEED), Vector2(Tuning.WALK_SPEED, 0.0)]:
				var facing := Vector2.from_angle(TAU * faces / 8.0)
				var least := _facing(facing).seconds_to_reach(way, Vector2.RIGHT, going)
				var soonest := INF
				for turned: float in [-60.0, -30.0, 0.0, 30.0, 60.0]:
					soonest = minf(soonest, _she_gets_there_in(way, facing, going, Vector2.from_angle(deg_to_rad(turned))))
				var case := "%.0f px, facing %s, going %s: %.3f said, %.3f walked" % [way, facing, going, least, soonest]
				if soonest < least - TICK:
					early.append(case)
				if soonest > least + 2.5 * TICK:
					late.append(case)
	t.check(early.is_empty(), "she is nowhere sooner than the least time (%s)" % "; ".join(early.slice(0, 4)))
	t.check(late.is_empty(), "and the least time is no shorter than she can do (%s)" % "; ".join(late.slice(0, 4)))

func _she_gets_there_in(way: float, facing: Vector2, going: Vector2, heading: Vector2) -> float:
	var at := HER
	for tick in 200:
		var most := at.x + Tuning.PLAYER_BODY_RADIUS
		most = maxf(most, at.x + facing.x * Tuning.PLAYER_BODY_RADIUS + Stroller.PRAM_BODY_RADIUS)
		if most >= HER.x + way:
			return tick * TICK
		going = Stroller.eased(GroundRule.shipped().travel(), going, heading, Tuning.RUN_SPEED, TICK)
		at += going * TICK
		facing = facing.rotated(clampf(facing.angle_to(heading), -HerGround.TURNS_AT * TICK, HerGround.TURNS_AT * TICK))
	return INF

func _test_her_stroller_turned_away_gives_the_car_longer(t: TestRunner) -> void:
	var touch := VehicleTouch.new(VehicleFootprint.drawn_at(_a_car()))
	# It points up the screen, its side 26 px from her middle.
	var at := HER + Vector2(26.0 + SIDE, 0.0)
	t.check(touch.there(at, Vector2.UP).seconds_until_touched(_facing(Vector2.UP))
			> touch.there(at, Vector2.UP).seconds_until_touched(_facing(Vector2.RIGHT)),
			"standing along the road she needs longer to its side than standing turned to it")

func _test_behind_it_she_needs_longer_to_its_front_than_to_its_rear(t: TestRunner) -> void:
	var touch := VehicleTouch.new(VehicleFootprint.drawn_at(_a_car()))
	var her := _facing(Vector2.UP)
	var going := Vector2.UP * Tuning.RUN_SPEED
	var ahead_of_her := HER + Vector2(30.0, -HALF - 20.0)
	t.check(touch.there(ahead_of_her, Vector2.UP).seconds_until_in_front(her, going)
			> touch.there(ahead_of_her, Vector2.UP).seconds_until_touched(her, going),
			"behind it she is at its rear end sooner than in front of its middle")
	var behind_her := HER + Vector2(30.0, HALF + 20.0)
	t.check(is_equal_approx(touch.there(behind_her, Vector2.UP).seconds_until_in_front(her, going),
			touch.there(behind_her, Vector2.UP).seconds_until_touched(her, going)), "in front of it the two are one")

func _test_it_is_past_her_with_its_tail(t: TestRunner) -> void:
	var touch := VehicleTouch.new(VehicleFootprint.drawn_at(_a_car()))
	var beside := HER + Vector2(60.0, 0.0)
	var along := _facing(Vector2.DOWN)
	t.check(not touch.there(beside, Vector2.UP).is_past(along), "level with her it is not past")
	t.check(not touch.there(beside + Vector2.UP * (HALF + 1.0), Vector2.UP).is_past(_facing(Vector2.UP)),
			"nor with its tail past her middle and her stroller still beside it")
	t.check(touch.there(beside + Vector2.UP * (HALF + 1.0), Vector2.UP).is_past(along), "with its tail past all of her it is")

## Its sides sweep a band 30 px wide; her body and what counts as touching are 15 more, her stroller out toward it 8 more.
func _test_clear_of_its_band_is_on_one_side_of_it_all_along(t: TestRunner) -> void:
	var there := VehicleTouch.new(VehicleFootprint.drawn_at(_a_car())).there(HER, Vector2.UP)
	var through := Vector2.LEFT * 2.0 * 40.0 / VehicleTouch.SEES_HER_COME
	for case: Array in [
			["along it", 40.0, Vector2.UP * Tuning.RUN_SPEED, true], ["standing", 40.0, Vector2.ZERO, true],
			["away from it", 40.0, Vector2.RIGHT * Tuning.WALK_SPEED, true], ["into it", 40.0, Vector2.LEFT * Tuning.WALK_SPEED, false],
			["all the way through it", 40.0, through, false], ["with her body over its edge", 29.0, Vector2.ZERO, false]]:
		var beside: float = case[1]
		var going: Vector2 = case[2]
		var her := HerGround.new(HER + Vector2(beside, 200.0), HER + Vector2(beside, 200.0 - Tuning.PLAYER_BODY_RADIUS), Stroller.PRAM_BODY_RADIUS)
		t.check(there.stays_clear_of_its_band(her, going) == case[3], "%s she is %s of its band" % [case[0], "clear" if case[3] else "not clear"])
	var out_at := HerGround.new(HER + Vector2(34.0, 0.0), HER + Vector2(34.0 - Tuning.PLAYER_BODY_RADIUS, 0.0), Stroller.PRAM_BODY_RADIUS)
	t.check(not there.stays_clear_of_its_band(out_at, Vector2.ZERO), "nor with her stroller over its edge and her body clear")
