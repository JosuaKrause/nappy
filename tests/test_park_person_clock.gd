extends RefCounted
## `ParkPersonClock`: when one of a park's people blinks, breathes, turns their head and changes how they
## sit, stand or play. The clock alone, told the time; what is drawn of it is
## `tests/test_park_person_look.gd`'s and when it is drawn `tests/test_park_figure.gd`'s.

## How long each clock is read, how finely, and how many of a kind.
const WATCHED := 60.0
const STEP := 1.0 / 60.0
const PEOPLE := 12
## Nobody is without motion for longer than this: the longest wait between two blinks.
const LONGEST_STILL := 5.5
## Two changes this close together look like one.
const TOGETHER := 0.05

## A change of one clock: when, and how the person is from then on.
class Change extends RefCounted:
	var at: float
	var how: String

	func _init(when: float, so: String) -> void:
		at = when
		how = so

func run(t: TestRunner) -> void:
	_test_nobody_is_still_for_long(t)
	_test_no_two_of_a_kind_move_in_step(t)
	_test_the_same_roll_is_the_same_clock_however_often_it_is_asked(t)
	_test_a_blink_is_short_and_never_soon_after_another(t)
	_test_who_sits_and_who_stands_breathes(t)
	_test_one_way_of_sitting_becomes_another_through_the_pictures_between(t)
	_test_the_hands_are_at_the_back_whenever_the_seat_comes_to_them(t)
	_test_once_they_are_up_only_a_swing_goes_on(t)
	_test_who_swings_gets_up_where_the_seat_hangs_straight(t)

## The clock of somebody of `kind`; those at the swings are each in a park of their own.
func _clock(kind: ParkPeople.Pose, number: int) -> ParkPersonClock:
	return ParkPersonClock.new(kind, hash("somebody %d" % number),
			ParkPersonClock.PLAYS[number % ParkPersonClock.PLAYS.size()], hash("park %d" % number))

func _how(clock: ParkPersonClock) -> String:
	return "%s %s %s" % [clock.pose(), clock.breathes_in(), clock.look()]

func _changes(clock: ParkPersonClock) -> Array[Change]:
	var found: Array[Change] = []
	for frame in int(WATCHED / STEP):
		if clock.run_to(frame * STEP):
			found.append(Change.new(frame * STEP, _how(clock)))
	return found

## **Everybody moves** (inbox #2418 in speckled-marmot: "all of them should have some motion or
## animation. even if it's just a blink or something"): whoever it is, something of them changes again
## before the longest wait between two blinks is over.
func _test_nobody_is_still_for_long(t: TestRunner) -> void:
	for kind: ParkPeople.Pose in ParkPeople.Pose.values():
		var longest := 0.0
		for number in PEOPLE:
			var last := 0.0
			for change in _changes(_clock(kind, number)):
				longest = maxf(longest, change.at - last)
				last = change.at
			longest = maxf(longest, WATCHED - last)
		t.check(longest <= LONGEST_STILL + STEP, "nobody %s is still for longer than %.1fs (%.2fs)"
				% [ParkPeople.Pose.find_key(kind), LONGEST_STILL, longest])

## **No two of a kind are in step**: of any two, most changes of the one fall where the other has none. Two parks' swings are the
## same pendulum but for their pace, so they may pass through the same moments for a few swings, and part again.
func _test_no_two_of_a_kind_move_in_step(t: TestRunner) -> void:
	for kind: ParkPeople.Pose in ParkPeople.Pose.values():
		var everyone: Array[Array] = []
		for number in PEOPLE:
			everyone.append(_changes(_clock(kind, number)))
		var most := 0.0
		for one in PEOPLE:
			for other in range(one + 1, PEOPLE):
				var first: Array[Change] = everyone[one]
				var second: Array[Change] = everyone[other]
				most = maxf(most, float(_shared(first, second)) / float(first.size()))
		var is_at_the_swings := kind in [ParkPeople.Pose.CHILD_SWINGING, ParkPeople.Pose.CHILD_PUSHING]
		t.check(most < (0.5 if is_at_the_swings else 0.25), "no two of %s move in step (at most %.0f%% of one's changes are the other's)"
				% [ParkPeople.Pose.find_key(kind), most * 100.0])

## How many of the changes of `first` `second` makes as well, at the same moment.
func _shared(first: Array[Change], second: Array[Change]) -> int:
	var shared := 0
	for change in first:
		for theirs in second:
			if theirs.how == change.how and absf(theirs.at - change.at) <= TOGETHER:
				shared += 1
				break
	return shared

## **The same roll is the same clock**, asked every frame or once after a minute, so a person who was off
## the screen is where they would have been.
func _test_the_same_roll_is_the_same_clock_however_often_it_is_asked(t: TestRunner) -> void:
	var unlike: Array[String] = []
	for kind: ParkPeople.Pose in ParkPeople.Pose.values():
		for number in PEOPLE:
			var asked_often := _clock(kind, number)
			for moment in range(5, int(WATCHED), 5):
				for frame in int(5.0 / STEP):
					asked_often.run_to(moment - 5.0 + frame * STEP)
				asked_often.run_to(moment)
				var asked_once := _clock(kind, number)
				asked_once.run_to(moment)
				if _how(asked_once) != _how(asked_often) \
						or not is_equal_approx(asked_once.next_change(), asked_often.next_change()):
					unlike.append("%s %d at %ds" % [ParkPeople.Pose.find_key(kind), number, moment])
	t.check(unlike.is_empty(), "asked once or at every frame, each is the same (not %s)" % [unlike])

## **A blink, never a flicker**: the eyes are shut for a fraction of a second, and open for seconds before
## they shut again.
func _test_a_blink_is_short_and_never_soon_after_another(t: TestRunner) -> void:
	var blinks := 0
	var longest := 0.0
	var soonest := INF
	for number in PEOPLE:
		var clock := _clock(ParkPeople.Pose.STANDING, number)
		var shut_at := -INF
		var was_shut := false
		for frame in int(WATCHED / STEP):
			clock.run_to(frame * STEP)
			var is_shut := clock.look() == ParkPersonClock.EYES_SHUT
			if is_shut and not was_shut:
				blinks += 1
				soonest = minf(soonest, frame * STEP - shut_at)
				shut_at = frame * STEP
			elif was_shut and not is_shut:
				longest = maxf(longest, frame * STEP - shut_at)
			was_shut = is_shut
	t.check(blinks > PEOPLE and longest < 0.25, "eyes are shut %.2fs at the longest (%d blinks)"
			% [longest, blinks])
	t.check(soonest > 1.0, "and not again for a second or more (%.2fs)" % soonest)

## **Who sits and who stands breathes**: the chest goes up and comes down again and again, a breath every few
## seconds. A child's does not, whose work is motion enough and who has no picture of it.
func _test_who_sits_and_who_stands_breathes(t: TestRunner) -> void:
	for kind: ParkPeople.Pose in ParkPeople.Pose.values():
		var fewest := INF
		var most := 0.0
		for number in PEOPLE:
			var clock := _clock(kind, number)
			var breaths := 0
			var was_up := clock.breathes_in()
			for frame in int(WATCHED / STEP):
				clock.run_to(frame * STEP)
				if clock.breathes_in() and not was_up:
					breaths += 1
				was_up = clock.breathes_in()
			fewest = minf(fewest, breaths)
			most = maxf(most, breaths)
		var named: String = ParkPeople.Pose.find_key(kind)
		if kind not in [ParkPeople.Pose.SITTING, ParkPeople.Pose.STANDING]:
			t.check(most == 0.0, "a child has no breath drawn")
		else:
			t.check(fewest >= 10.0 and most <= 30.0,
					"%s breathes every few seconds (%.0f to %.0f breaths in %.0fs)" % [named, fewest, most, WATCHED])

## **Nobody jumps from one way of sitting to another**: between two of the three ways there are always the
## pictures on the way, in order, and all three ways are sat in.
func _test_one_way_of_sitting_becomes_another_through_the_pictures_between(t: TestRunner) -> void:
	var jumps: Array[String] = []
	var sat_in := {}
	var rests := String(ParkPersonClock.RESTS)
	var follows := {
		rests: ["to_lean_1", "to_cross_1"],
		"to_lean_1": ["to_lean_2", rests], "to_lean_2": ["to_lean_3", "to_lean_1"],
		"to_lean_3": [String(ParkPersonClock.LEANS), "to_lean_2"],
		String(ParkPersonClock.LEANS): ["to_lean_3"],
		"to_cross_1": ["to_cross_2", rests], "to_cross_2": ["to_cross_3", "to_cross_1"],
		"to_cross_3": [String(ParkPersonClock.CROSSES), "to_cross_2"],
		String(ParkPersonClock.CROSSES): ["to_cross_3"],
	}
	for number in PEOPLE:
		var clock := _clock(ParkPeople.Pose.SITTING, number)
		var before := String(clock.pose())
		for frame in int(WATCHED / STEP):
			clock.run_to(frame * STEP)
			var now := String(clock.pose())
			var may: Array = follows[before]
			if now != before and not may.has(now):
				jumps.append("%s to %s" % [before, now])
			if not ParkPersonClock.is_on_the_way(clock.pose()):
				sat_in[now] = true
			before = now
	t.check(jumps.is_empty(), "every change of seat goes through the pictures between (not %s)" % [jumps])
	t.check(sat_in.size() == 3, "and all three ways are sat in (%s)" % [sat_in.keys()])

## **Who swings and who pushes are one movement**: whenever the seat is the farthest back the hands are up at it, and while it
## comes back from the farthest ahead they hang, in every swing of a minute, in any park, whatever their own rolls are.
func _test_the_hands_are_at_the_back_whenever_the_seat_comes_to_them(t: TestRunner) -> void:
	var late: Array[String] = []
	var pushes := 0
	for park in PEOPLE:
		var swings := ParkPersonClock.new(ParkPeople.Pose.CHILD_SWINGING, park, ParkPersonClock.PLAYS[0], hash(park))
		var hands := ParkPersonClock.new(ParkPeople.Pose.CHILD_PUSHING, park + 100, ParkPersonClock.PLAYS[0], hash(park))
		for frame in int(WATCHED / STEP):
			swings.run_to(frame * STEP)
			hands.run_to(frame * STEP)
			if swings.pose() == &"swings_0":
				pushes += 1
				if hands.pose() not in [&"pushes_3", &"pushes_4"]:
					late.append("park %d at %.2fs: %s" % [park, frame * STEP, hands.pose()])
			elif swings.pose() == &"swings_%d" % (ParkSwing.PICTURES / 2) and hands.pose() != &"pushes_0":
				late.append("park %d at %.2fs: %s" % [park, frame * STEP, hands.pose()])
	t.check(pushes > PEOPLE and late.is_empty(), "the hands meet the back every time (not %s)" % [late.slice(0, 5)])

## **Once somebody has got up nothing of them changes any more**, but that the seat of a swing swings out and then hangs still.
func _test_once_they_are_up_only_a_swing_goes_on(t: TestRunner) -> void:
	for kind: ParkPeople.Pose in ParkPeople.Pose.values():
		var named: String = ParkPeople.Pose.find_key(kind)
		var clock := _clock(kind, 1)
		clock.run_to(WATCHED)
		clock.get_up()
		if kind == ParkPeople.Pose.CHILD_SWINGING:
			t.check(clock.next_change() < INF, "the seat somebody has left swings on")
			clock.run_to(WATCHED * 2.0)
		t.check(clock.next_change() == INF and not clock.run_to(WATCHED * 3.0), "nothing of %s changes any more" % named)

## **Who swings gets up only where the seat hangs straight down**, where they step off it rather than drop: asked for any moment
## of a minute, the answer is that moment or one less than half a swing later, and there the seat hangs straight. Everybody else
## gets up at the moment asked for.
func _test_who_swings_gets_up_where_the_seat_hangs_straight(t: TestRunner) -> void:
	var straight := ParkSwing.seat(&"swings_%d" % (ParkSwing.PICTURES / 4))
	var longest := ParkSwing.THERE_AND_BACK * ParkSwing.PACE.y / 2.0
	var wrong: Array[String] = []
	for park in PEOPLE:
		for moment in 40:
			var from := moment * 1.45
			var clock := ParkPersonClock.new(ParkPeople.Pose.CHILD_SWINGING, park, ParkPersonClock.PLAYS[0], hash(park))
			clock.run_to(from * 0.5)
			var at := clock.gets_up_at(from)
			clock.run_to(at + 0.001)
			if at < from or at - from > longest or ParkSwing.seat(clock.pose()) != straight:
				wrong.append("park %d asked %.2fs, told %.2fs: %s" % [park, from, at, clock.pose()])
	t.check(wrong.is_empty(), "the child gets up with the seat hanging straight (not %s)" % [wrong.slice(0, 5)])
	for kind: ParkPeople.Pose in ParkPeople.Pose.values():
		if kind != ParkPeople.Pose.CHILD_SWINGING:
			t.check(_clock(kind, 2).gets_up_at(7.3) == 7.3, "%s gets up when asked" % ParkPeople.Pose.find_key(kind))
