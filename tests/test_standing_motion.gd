extends RefCounted
## `StandingMotion`: when somebody who stands, of the crowd or at a barrier, breathes, shifts their weight and turns their
## head. The motion alone, told the time; which picture each is, `tests/test_walker_figure.gd` holds, and
## that a stop begins it, `tests/test_walker_views.gd`.

## How long each is watched, how finely (the crowd's own tick), and how many people.
const WATCHED := 60.0
const STEP := 1.0 / 30.0
const PEOPLE := 12
## Two changes this close together look like one.
const TOGETHER := 0.05

## What of somebody changed, and when.
class Change extends RefCounted:
	var at: float
	var how: String

	func _init(when: float, so: String) -> void:
		at = when
		how = so

func run(t: TestRunner) -> void:
	_test_it_begins_in_the_pose_a_walk_stops_in(t)
	_test_nobody_is_still_for_longer_than_a_breath(t)
	_test_no_two_move_in_step(t)
	_test_the_weight_goes_over_both_legs(t)
	_test_the_head_turns_to_either_side_and_never_as_she_goes_by(t)
	_test_the_same_number_is_the_same_motion(t)
	_test_followed_now_and_then_it_is_the_same_motion(t)
	_test_a_head_kept_still_looks_ahead(t)

func _somebody(number: int) -> StandingMotion:
	var motion := StandingMotion.new()
	motion.take_seed(hash("somebody %d" % number))
	return motion

func _how(motion: StandingMotion) -> String:
	return "%d %s %d" % [motion.weight(), motion.breathes_out(), motion.look()]

func _changes(motion: StandingMotion) -> Array[Change]:
	var found: Array[Change] = []
	var was := _how(motion)
	for tick in range(1, int(WATCHED / STEP)):
		motion.run_on(STEP)
		var now := _how(motion)
		if now != was:
			found.append(Change.new(tick * STEP, now))
			was = now
	return found

## Every stop, the first and one that ends a minute of standing, begins with the weight on both legs, the
## chest up and the head ahead, so that nothing jumps from the walk into the stand.
func _test_it_begins_in_the_pose_a_walk_stops_in(t: TestRunner) -> void:
	var astray := 0
	for number in PEOPLE:
		var motion := _somebody(number)
		for stop in 3:
			astray += int(motion.weight() != StandingMotion.Weight.ON_BOTH or motion.breathes_out()
					or motion.look() != StandingMotion.Look.AHEAD)
			motion.run_on(WATCHED + number)
			motion.begin()
	t.check(astray == 0, "every stop begins in the pose a walk stops in (%d do not)" % astray)

## **Nobody is a statue** (inbox #2418 in speckled-marmot: "it looks weird if there is no motion at all"):
## something of whoever stands changes again before a breath is over.
func _test_nobody_is_still_for_longer_than_a_breath(t: TestRunner) -> void:
	var longest := 0.0
	for number in PEOPLE:
		var last := 0.0
		for change in _changes(_somebody(number)):
			longest = maxf(longest, change.at - last)
			last = change.at
		longest = maxf(longest, WATCHED - last)
	t.check(longest < ParkPersonClock.BREATH.y, "nobody is still for as long as a slow breath (%.2fs)" % longest)

## **People who wait side by side are not in step**, though they stopped at one moment: of any two, most
## changes of the one fall where the other has none.
func _test_no_two_move_in_step(t: TestRunner) -> void:
	var everyone: Array[Array] = []
	for number in PEOPLE:
		everyone.append(_changes(_somebody(number)))
	var most := 0.0
	for one in PEOPLE:
		for other in range(one + 1, PEOPLE):
			var first: Array[Change] = everyone[one]
			var second: Array[Change] = everyone[other]
			most = maxf(most, float(_shared(first, second)) / float(first.size()))
	t.check(most < 0.25, "no two move in step (at most %.0f%% of one's changes are the other's)" % (most * 100.0))

func _shared(first: Array[Change], second: Array[Change]) -> int:
	var shared := 0
	for change in first:
		for theirs in second:
			if theirs.how == change.how and absf(theirs.at - change.at) <= TOGETHER:
				shared += 1
				break
	return shared

## From one leg to the other they stand on both, or the hips would jump; and both legs have their turn.
func _test_the_weight_goes_over_both_legs(t: TestRunner) -> void:
	var jumps := 0
	var one_sided := 0
	for number in PEOPLE:
		var motion := _somebody(number)
		var was := motion.weight()
		var seen := {}
		for tick in int(WATCHED / STEP):
			motion.run_on(STEP)
			var now := motion.weight()
			seen[now] = true
			jumps += int(now != was and now != StandingMotion.Weight.ON_BOTH and was != StandingMotion.Weight.ON_BOTH)
			was = now
		one_sided += int(seen.size() < 3)
	t.check(jumps == 0, "nobody goes from one leg to the other at once (%d)" % jumps)
	t.check(one_sided == 0, "and everybody stands on either (%d do not)" % one_sided)

## The head turns to both sides, and not within the time somebody stops to let her by, which would be a look
## after her.
func _test_the_head_turns_to_either_side_and_never_as_she_goes_by(t: TestRunner) -> void:
	var soonest := INF
	var one_sided := 0
	for number in PEOPLE * 4:
		var motion := _somebody(number)
		var seen := {}
		for tick in range(1, int(WATCHED / STEP)):
			motion.run_on(STEP)
			if motion.look() != StandingMotion.Look.AHEAD:
				soonest = minf(soonest, tick * STEP)
				seen[motion.look()] = true
		one_sided += int(seen.size() < 2)
	t.check(soonest >= Tuning.BUMP_STEP_ASIDE_TIME, "no head turns in the time somebody stops for her (%.2fs)" % soonest)
	t.check(one_sided == 0, "and every head turns to both sides (%d do not)" % one_sided)

func _test_the_same_number_is_the_same_motion(t: TestRunner) -> void:
	var unlike := 0
	for number in PEOPLE:
		var one := _changes(_somebody(number))
		var again := _changes(_somebody(number))
		unlike += int(one.size() != again.size())
		for n in mini(one.size(), again.size()):
			unlike += int(one[n].how != again[n].how or one[n].at != again[n].at)
	t.check(unlike == 0, "the same number moves the same way (%d unlike)" % unlike)

## Somebody looked at now and then, by a clock of their own, is where every tick would have had them; one who did something
## else in between stands anew.
func _test_followed_now_and_then_it_is_the_same_motion(t: TestRunner) -> void:
	var astray := 0
	var anew := 0
	for number in PEOPLE:
		var told := _somebody(number)
		var followed := _somebody(number)
		told.begin()
		followed.follow(true, 100.0)
		for look_in in 40:
			told.run_on(1.5)
			followed.follow(true, 100.0 + 1.5 * (look_in + 1))
			followed.follow(true, 100.0 + 1.5 * (look_in + 1))
			astray += int(_how(told) != _how(followed))
		followed.follow(false, 161.0)
		followed.follow(true, 170.0)
		anew += int(_how(followed) == "%d false %d" % [StandingMotion.Weight.ON_BOTH, StandingMotion.Look.AHEAD])
	t.check(astray == 0, "asked now and then it is the motion of every tick (%d times it is not)" % astray)
	t.check(anew == PEOPLE, "and after something else the stand begins anew (%d of %d)" % [anew, PEOPLE])

func _test_a_head_kept_still_looks_ahead(t: TestRunner) -> void:
	var motion := _somebody(1)
	motion.keep_the_head_still(true)
	var aside := 0
	for tick in int(WATCHED / STEP):
		motion.run_on(STEP)
		aside += int(motion.look() != StandingMotion.Look.AHEAD)
	t.check(aside == 0, "a head that is kept still looks ahead (%d ticks aside)" % aside)
