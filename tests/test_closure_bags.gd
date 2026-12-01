extends RefCounted
## The two bags a day's closures are drawn from (golden-newt): `ClosureCountBag`, which gives each
## day of an act its count, and `ClosureKindBag`, which gives each closed street its kind. Neither
## needs a city: the count is a function of the city's seed number and the day, and the kind bag is
## handed the kinds the day has reached, so this suite builds neither a map nor a plan and the
## planner's own suites (`tests/test_routes_closures_a.gd` and its siblings) hold what the bags
## do inside a real day.

## Seeds the count is asked of: enough for every shuffle of an act of three or four days to show.
const SEEDS := 200

func run(t: TestRunner) -> void:
	_the_count_of_an_act_averages_its_quota(t)
	_a_day_is_at_most_one_off_its_quota_and_never_none(t)
	_the_count_is_one_answer_for_a_seed_and_a_day(t)
	_the_days_of_an_act_are_not_always_in_the_same_order(t)
	_the_kinds_come_out_of_the_bag_without_replacement(t)
	_a_street_without_trees_is_never_offered_a_fallen_tree(t)
	_an_empty_bag_is_filled_again(t)

## The marbles of `kind` the bag holds, read as the weight it draws a street with no trees by.
func _marbles(bag: ClosureKindBag, kind: int) -> int:
	return roundi(bag.weight_of(kind, false))

func _quota_of(act: int) -> int:
	return Tuning.CLOSURES_PER_ACT[clampi(act - 1, 0, Tuning.CLOSURES_PER_ACT.size() - 1)]

## The mean over an act's days is the quota exactly, on every seed: the bag moves a street from one
## day to another and never makes one.
func _the_count_of_an_act_averages_its_quota(t: TestRunner) -> void:
	for seed_number in SEEDS:
		for act in range(1, Tuning.ACT_START_DAYS.size() + 1):
			var span := Tuning.act_days(act)
			var total := 0
			for day in range(span.x, span.y + 1):
				total += ClosureCountBag.count_on(day, seed_number)
			var days := span.y - span.x + 1
			t.check(total == _quota_of(act) * days,
					"seed %d act %d closes %d streets over its %d days, the quota's %d"
					% [seed_number, act, total, days, _quota_of(act) * days])

func _a_day_is_at_most_one_off_its_quota_and_never_none(t: TestRunner) -> void:
	var off_quota := 0
	for seed_number in SEEDS:
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			var quota := _quota_of(Tuning.act_for_day(day))
			var count := ClosureCountBag.count_on(day, seed_number)
			t.check(absi(count - quota) <= 1,
					"seed %d day %d closes %d, more than one off its quota %d"
					% [seed_number, day, count, quota])
			if quota >= 1:
				t.check(count >= 1, "seed %d day %d has a quota and closes none" % [seed_number, day])
			if count != quota:
				off_quota += 1
	t.check(off_quota > 0, "the bag moved a street between days on some seed (%d)" % off_quota)

func _the_count_is_one_answer_for_a_seed_and_a_day(t: TestRunner) -> void:
	for seed_number in range(0, SEEDS, 7):
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			t.check(ClosureCountBag.count_on(day, seed_number)
					== ClosureCountBag.count_on(day, seed_number),
					"seed %d day %d draws one count whenever it is asked" % [seed_number, day])

## A bag that always laid its marbles in one order would be a fixed schedule: some seed puts the
## street fewer on the act's first day and some other seed on its last.
func _the_days_of_an_act_are_not_always_in_the_same_order(t: TestRunner) -> void:
	for act in range(2, Tuning.ACT_START_DAYS.size() + 1):
		var span := Tuning.act_days(act)
		var orders := {}
		for seed_number in SEEDS:
			var order: Array[int] = []
			for day in range(span.x, span.y + 1):
				order.append(ClosureCountBag.count_on(day, seed_number))
			orders[order] = true
		t.check(orders.size() > 1, "act %d lays its counts in more than one order (%d)"
				% [act, orders.size()])

## What a day's kinds are drawn from: each kind its marbles, drawn out one at a time.
func _the_kinds_come_out_of_the_bag_without_replacement(t: TestRunner) -> void:
	var kinds := RoadClosure.kinds_on(Tuning.RUN_LENGTH_DAYS)
	var bag := ClosureKindBag.new(kinds)
	var marbles := 0
	var held := {}
	for kind in kinds:
		held[kind] = _marbles(bag, kind)
		marbles += _marbles(bag, kind)
		t.check(_marbles(bag, kind) > 0, "%s has marbles in the bag" % RoadClosure.display_name(kind))
	var drawn := {}
	for i in marbles:
		var offered := bag.offered(true)
		t.check(not offered.is_empty(), "draw %d of the bag's %d marbles has a kind to offer" % [i, marbles])
		var kind := offered[i % offered.size()]
		t.check(bag.weight_of(kind, true) > 0.0, "a kind offered has weight")
		bag.take(kind)
		drawn[kind] = int(drawn.get(kind, 0)) + 1
		t.check(int(drawn[kind]) <= int(held[kind]),
				"%s is drawn %d times from %d marbles before the bag is filled again"
				% [RoadClosure.display_name(kind), int(drawn[kind]), int(held[kind])])

func _a_street_without_trees_is_never_offered_a_fallen_tree(t: TestRunner) -> void:
	var bag := ClosureKindBag.new(RoadClosure.kinds_on(1))
	var before := _marbles(bag, RoadClosure.Kind.FALLEN_TREE)
	for i in 40:
		var offered := bag.offered(false)
		t.check(not offered.has(RoadClosure.Kind.FALLEN_TREE),
				"a street with no trees is offered no fallen tree")
		t.check(not offered.is_empty(), "and still has something to have happened to it")
		bag.take(offered[i % offered.size()])
	t.check(_marbles(bag, RoadClosure.Kind.FALLEN_TREE) == before,
			"the fallen tree's marbles stay in the bag for a street with trees")
	t.check(bag.weight_of(RoadClosure.Kind.FALLEN_TREE, true)
			> bag.weight_of(RoadClosure.Kind.FALLEN_TREE, false),
			"a street with trees weighs the fallen tree up")

func _an_empty_bag_is_filled_again(t: TestRunner) -> void:
	var kinds := RoadClosure.kinds_on(1)
	var bag := ClosureKindBag.new(kinds)
	var full := {}
	for kind in kinds:
		full[kind] = _marbles(bag, kind)
		for i in _marbles(bag, kind):
			bag.take(kind)
		t.check(_marbles(bag, kind) == 0, "the bag's last marble of a kind is drawn")
	var offered := bag.offered(true)
	t.check(offered.size() == kinds.size(), "an empty bag is filled again before the next draw")
	for kind in kinds:
		t.check(_marbles(bag, kind) == int(full[kind]), "and holds the marbles it first did")
