extends RefCounted
## What a day's closures are drawn from (golden-newt): `ClosureDraw.count_on()`, the number of streets a
## day plans, and `ClosureDraw.kinds_for()`, the kinds of its hand. Neither needs a city, the count being a
## function of the city's seed number and the day, so this suite builds no map and no plan; the
## planner's own suites (`tests/test_routes_closures_a.gd` and its siblings) hold what the draw does
## inside a real day, and that the planner closes by it.

## Seeds the draw is asked of: enough for every shuffle of an act of three or four days to show.
const SEEDS := 200

func run(t: TestRunner) -> void:
	_an_act_plans_exactly_its_quota_in_every_city(t)
	_a_day_is_at_most_one_off_what_it_plans_and_never_none(t)
	_the_days_of_an_act_are_not_always_in_the_same_order(t)
	_the_hands_of_an_act_take_marbles_without_replacement(t)
	_a_hand_is_one_answer_for_a_seed_and_a_day(t)
	_a_gatehouse_day_closes_fewer_than_a_day_before_the_wall(t)
	_a_kinds_weight_is_a_whole_number_of_marbles(t)
	_no_hand_holds_a_kind_its_street_offers(t)

## What a day plans before the bag: the quota, and half of it from the day the wall stands.
func _planned(day: int) -> int:
	var quota := Tuning.closures_for_day(day)
	if DaySpec.for_day(day).region_wall_stands():
		return roundi(quota * ClosureDraw.GATEHOUSE_DAY_CLOSURE_SHARE)
	return quota

func _an_act_plans_exactly_its_quota_in_every_city(t: TestRunner) -> void:
	for seed_number in SEEDS:
		for act in range(1, Tuning.ACT_START_DAYS.size() + 1):
			var span := Tuning.act_days(act)
			var total := 0
			var owed := 0
			for day in range(span.x, span.y + 1):
				total += ClosureDraw.count_on(day, seed_number)
				owed += _planned(day)
			t.check(total == owed, "seed %d act %d plans %d streets, its quota's share is %d"
					% [seed_number, act, total, owed])

func _a_day_is_at_most_one_off_what_it_plans_and_never_none(t: TestRunner) -> void:
	var off := 0
	for seed_number in SEEDS:
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			var planned := _planned(day)
			var count := ClosureDraw.count_on(day, seed_number)
			t.check(absi(count - planned) <= 1,
					"seed %d day %d closes %d, more than one off the %d it plans"
					% [seed_number, day, count, planned])
			if planned >= 1:
				t.check(count >= 1, "seed %d day %d plans a street and closes none" % [seed_number, day])
			if count != planned:
				off += 1
	t.check(off > 0, "the bag moved a street between days on some seed (%d)" % off)

## A bag that always laid its marbles in one order would be a fixed schedule. Act III is left out: its
## gatehouse days plan two against a quota of three and may not close three (fewer than a day before the
## wall), so they have no street to trade and its counts are the same on every seed.
func _the_days_of_an_act_are_not_always_in_the_same_order(t: TestRunner) -> void:
	var acts: Array[int] = [2, 4]
	for act in acts:
		var span := Tuning.act_days(act)
		var orders := {}
		for seed_number in SEEDS:
			var order: Array[int] = []
			for day in range(span.x, span.y + 1):
				order.append(ClosureDraw.count_on(day, seed_number))
			orders[order] = true
		t.check(orders.size() > 1, "act %d lays its counts in more than one order (%d)"
				% [act, orders.size()])

## Over an act's days the hands are one bag drawn in order, so a kind is not dealt more often than the
## bag holds it while the bag has not run out.
func _the_hands_of_an_act_take_marbles_without_replacement(t: TestRunner) -> void:
	for act in range(1, Tuning.ACT_START_DAYS.size() + 1):
		var span := Tuning.act_days(act)
		var weights := {}
		for kind: int in RoadClosure.kinds_on(span.x):
			if not RoadClosure.offered_by_street(kind):
				weights[kind] = float(RoadClosure.KINDS[kind]["weight"])
		var held := MarbleBag.in_proportion(weights, ClosureDraw.MARBLES_PER_WEIGHT)
		for seed_number in range(0, SEEDS, 4):
			var dealt: Array[int] = []
			for day in range(span.x, span.y + 1):
				dealt.append_array(ClosureDraw.kinds_for(day, seed_number))
			t.check(dealt.size() <= held.size(), "act %d deals more marbles than its bag holds" % act)
			for kind: int in weights:
				t.check(dealt.count(kind) <= held.count(kind),
						"seed %d act %d deals %s %d times from %d marbles"
						% [seed_number, act, RoadClosure.display_name(kind), dealt.count(kind),
						held.count(kind)])

## *(azure-puffin, point 4: "fewer of all three".)* Whatever the bag draws, a day of the region wall closes
## fewer than the act's quota, so fewer than a day of its act before the wall.
func _a_gatehouse_day_closes_fewer_than_a_day_before_the_wall(t: TestRunner) -> void:
	for seed_number in SEEDS:
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			if DaySpec.for_day(day).region_wall_stands():
				var count := ClosureDraw.count_on(day, seed_number)
				t.check(count < Tuning.closures_for_day(day),
						"seed %d day %d, with the region wall, closes %d, not fewer than the act's %d"
						% [seed_number, day, count, Tuning.closures_for_day(day)])

func _a_hand_is_one_answer_for_a_seed_and_a_day(t: TestRunner) -> void:
	for seed_number in range(0, SEEDS, 7):
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			var hand := ClosureDraw.kinds_for(day, seed_number)
			t.check(hand == ClosureDraw.kinds_for(day, seed_number),
					"seed %d day %d deals one hand whenever it is asked" % [seed_number, day])
			t.check(hand.size() == ClosureDraw.count_on(day, seed_number),
					"seed %d day %d's hand holds a kind for each street it plans" % [seed_number, day])

## The kinds a street offers (the fallen tree, the crane) are no marbles. `MarbleBag.in_proportion()` rounds a weight's marbles, so a weight that is not a whole number of
## marbles would be drawn at a share other than its weight's.
func _a_kinds_weight_is_a_whole_number_of_marbles(t: TestRunner) -> void:
	for kind: int in RoadClosure.KINDS:
		if kind == RoadClosure.Kind.PARK or RoadClosure.offered_by_street(kind):
			continue
		var marbles := float(RoadClosure.KINDS[kind]["weight"]) * ClosureDraw.MARBLES_PER_WEIGHT
		t.check(is_equal_approx(marbles, roundf(marbles)),
				"%s's weight is %f marbles, not a whole number" % [RoadClosure.display_name(kind), marbles])

## **A kind its street offers is no marble** (`RoadClosure.offered_by_street()`): the fallen tree and
## the crane each fit only some streets and take a street the planner has accepted at odds of their
## own, so no day's hand deals either. A crane in the bag would also take a marble from every other
## kind of its act, moving which kinds the days deal.
func _no_hand_holds_a_kind_its_street_offers(t: TestRunner) -> void:
	var dealt := 0
	for seed_number in range(0, SEEDS, 5):
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			for kind in ClosureDraw.kinds_for(day, seed_number):
				dealt += 1
				t.check(not RoadClosure.offered_by_street(kind),
						"seed %d day %d deals %s, which its street offers"
						% [seed_number, day, RoadClosure.display_name(kind)])
	t.check(dealt > 0, "the hands dealt kinds to look at (%d)" % dealt)
