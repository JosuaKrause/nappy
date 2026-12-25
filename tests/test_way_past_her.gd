extends RefCounted
## `WayPastHer`, what she means to a vehicle on the way it will drive: how fast it may go, whether it holds before the
## junction, and whether one that stands sets off. Asked in plain values of a straight way and of one round a corner, with
## one crosswalk of hers; whose way it is and where her crosswalks are is `test_crosswalk_step_out.gd`'s and
## `test_crosswalk_wish.gd`'s.

const HER := Vector2(0.0, 0.0)
const CRAWL := 30.0

func run(t: TestRunner) -> void:
	_test_a_way_over_none_of_her_ground_is_free(t)
	_test_the_pace_falls_as_she_can_be_there_sooner(t)
	_test_it_goes_past_somebody_who_stands_clear_of_it(t)
	_test_it_is_not_free_before_her_stroller_is_past(t)
	_test_it_counts_her_as_catching_up_from_behind_it(t)
	_test_before_she_has_the_right_only_the_seconds_to_it_count(t)
	_test_on_the_road_means_hold(t)
	_test_one_that_stands_does_not_set_off_at_her_whoever_has_the_right(t)

func _touch() -> VehicleTouch:
	return VehicleTouch.new(VehicleFootprint.drawn_at(GroundShape.segment(11.0, 15.0)))

func _brakes() -> WayPastHer.Brakes:
	return WayPastHer.Brakes.new(320.0, 90.0, CRAWL)

## A way straight up the screen, `beside` px beside her and beginning `before` px short of her.
func _way(beside: float, before: float) -> DrivenWay:
	var way := DrivenWay.new()
	way.goes_straight(HER + Vector2(beside, before), Vector2.UP, 300.0)
	return way

## A crosswalk over the way's road, from her feet on, hers in `hers_in` seconds.
func _crossing(hers_in: float, steps_out: bool) -> HerCrossing:
	return HerCrossing.new(Rect2(HER + Vector2(5.0, -36.0), Vector2(120.0, 72.0)), true, hers_in, steps_out, steps_out)

func _asked(way: DrivenWay, crossing: HerCrossing) -> WayPastHer:
	return WayPastHer.of(way, _touch(), _brakes(), HerGround.new(HER), Vector2.ZERO, [crossing] as Array[HerCrossing])

func _test_a_way_over_none_of_her_ground_is_free(t: TestRunner) -> void:
	var free := _asked(_way(-60.0, 150.0), _crossing(0.0, true))
	t.check(free.pace() == INF and not free.holds_before_the_junction() and free.room() == INF,
			"beside her crosswalk it is free, though she steps out")

func _test_the_pace_falls_as_she_can_be_there_sooner(t: TestRunner) -> void:
	var near := _asked(_way(50.0, 40.0), _crossing(0.0, false)).pace()
	var far := _asked(_way(110.0, 40.0), _crossing(0.0, false)).pace()
	t.check(near >= CRAWL and near < far, "the lane beside her goes by slower than the far one (%.0f, %.0f px/s)" % [near, far])
	t.check(_asked(_way(26.0, 0.0), _crossing(0.0, false)).pace() == 0.0, "with her a hair from its side it has no pace")
	t.check(_asked(_way(50.0, -120.0), _crossing(0.0, false)).pace() == INF, "and past her it is free")

## Two px from its side she could step into it before it stood.
func _test_it_goes_past_somebody_who_stands_clear_of_it(t: TestRunner) -> void:
	var waits := _asked(_way(31.0, 40.0), _crossing(0.0, false))
	t.check(waits.pace() >= CRAWL and not waits.holds_before_the_junction(), "it goes past somebody who stands two px beside its way (%.0f px/s)" % waits.pace())
	var steps := _asked(_way(31.0, 0.0), _crossing(0.0, true))
	t.check(steps.pace() == 0.0 and steps.holds_before_the_junction(), "and stands for her there once she steps out (%.0f px/s)" % steps.pace())

## Its rear end has left the crosswalk, and her stroller stands out beside it over the crosswalk's end.
func _test_it_is_not_free_before_her_stroller_is_past(t: TestRunner) -> void:
	var way := _way(33.0, -62.0)
	var her := HerGround.new(HER + Vector2(0.0, -34.0), HER + Vector2(0.0, -48.0), 8.0)
	var answer := WayPastHer.of(way, _touch(), _brakes(), her, Vector2.ZERO, [_crossing(0.0, true)] as Array[HerCrossing])
	t.check(answer.pace() < INF, "it goes no faster until her stroller is past its rear end too (%.0f px/s)" % answer.pace())

## **She runs up behind it along the curb and is not level with its rear end yet**, its nose over her crosswalk: she runs
## faster than any car drives, so it comes down before she is beside it, the further the nearer she is, and stands before
## she could be in front of it. Nobody holds it back who stands there or walks after it, nor one that stands on the tick it needs to.
func _test_it_counts_her_as_catching_up_from_behind_it(t: TestRunner) -> void:
	var runs := Vector2.UP * Tuning.RUN_SPEED
	var near := _behind_it(40.0, runs, _brakes()).pace()
	var further := _behind_it(55.0, runs, _brakes()).pace()
	t.check(near > CRAWL and near < further and further < Tuning.CAR_SPEED.y,
			"it slows for somebody who runs up behind it, more for the nearer (%.0f, %.0f px/s)" % [near, further])
	t.check(not _behind_it(40.0, runs, _brakes()).holds_before_the_junction() and _behind_it(40.0, runs, _brakes()).room() == INF,
			"and neither holds before the junction for her nor stands short of anything")
	t.check(_behind_it(150.0, runs, _brakes()).pace() == INF, "far enough behind it she does not count")
	t.check(_behind_it(55.0, Vector2.ZERO, _brakes()).pace() > further, "and standing there less than running")
	t.check(_behind_it(40.0, runs, WayPastHer.StandsAtOnce.new(5.0)).pace() == INF,
			"one that stands at once from any speed does not slow for her behind it")

## The answer of one coming down by `brakes`, its way straight up the screen beside her, its middle `ahead` px ahead of her
## and its nose over her crosswalk, she `going` so.
func _behind_it(ahead: float, going: Vector2, brakes: WayPastHer.Brakes) -> WayPastHer:
	var road := Rect2(HER + Vector2(12.0, -ahead - 60.0), Vector2(120.0, 72.0))
	var crossing := HerCrossing.new(road, true, 0.0, false, false)
	return WayPastHer.of(_way(32.0, -ahead), _touch(), brakes, HerGround.new(HER), going, [crossing] as Array[HerCrossing])

func _test_before_she_has_the_right_only_the_seconds_to_it_count(t: TestRunner) -> void:
	var never := _asked(_way(50.0, 40.0), _crossing(INF, true))
	t.check(never.pace() == INF and not never.holds_before_the_junction(), "with no right to it she holds nothing")
	var soon := _asked(_way(50.0, 40.0), _crossing(0.4, false))
	var hers := _asked(_way(50.0, 40.0), _crossing(0.0, false))
	t.check(soon.pace() > hers.pace() and soon.pace() < INF, "shortly before her green it is slowing already (%.0f, %.0f px/s)"
			% [soon.pace(), hers.pace()])
	var turns := _way(50.0, 40.0)
	turns.turns_onto(true)
	t.check(is_equal_approx(_asked(turns, _crossing(INF, false)).pace(), hers.pace()),
			"against one that turns onto that street she has the right at once")

func _test_on_the_road_means_hold(t: TestRunner) -> void:
	t.check(_asked(_way(50.0, 150.0), _crossing(0.0, true)).holds_before_the_junction(), "she steps out, so it holds")
	t.check(not _asked(_way(50.0, 150.0), _crossing(0.0, false)).holds_before_the_junction(), "she wants nothing, so it does not")

## Her in its lane, beside it and walking into its way, with no crosswalk and no right anywhere.
func _test_one_that_stands_does_not_set_off_at_her_whoever_has_the_right(t: TestRunner) -> void:
	var walk := Vector2(Tuning.WALK_SPEED, 0.0)
	for case: Array in [
			["in front of it", 0.0, 80.0, Vector2.ZERO, false], ["further than it looks", 0.0, 280.0, Vector2.ZERO, true],
			["beside its way", 60.0, 80.0, Vector2.ZERO, true], ["walking into its way", 60.0, 80.0, walk, false],
			["walking away from it", 60.0, 80.0, -walk, true], ["walking into its side", 60.0, 0.0, walk, false],
			["behind it", 0.0, -60.0, Vector2.ZERO, true]]:
		var answer := WayPastHer.new()
		answer.ask_to_set_off(_way(case[1], case[2]), _touch(), HerGround.new(HER), case[3], 200.0)
		t.check(answer.may_set_off() == case[4], "%s: it %s" % [case[0], "sets off" if case[4] else "stays"])
	var corner := DrivenWay.new()
	corner.goes_straight(HER + Vector2(-80.0, 60.0), Vector2.UP, 60.0)
	corner.goes_straight(HER + Vector2(-80.0, 0.0), Vector2.RIGHT, 200.0)
	var round_it := WayPastHer.new()
	round_it.ask_to_set_off(corner, _touch(), HerGround.new(HER), Vector2.ZERO, 200.0)
	t.check(not round_it.may_set_off(), "nor round a corner at her")
