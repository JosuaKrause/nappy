extends RefCounted
## Measurement probe for the crane closure (`RoadClosure.Kind.CRANE`): **what each day closes, kind
## and street**, and how often a crane is among them. Not a suite: it prints rather than asserting,
## so it lives here under `tests/probes/`, where the runner never discovers it, and runs only by
## name:
##
##     tools/test.sh probes/closure_kinds.gd
##
## Each day is planned as `placement_cells.gd` plans it (the repaint, the day's tree, its region plan
## and the closures' stream), on `SEEDS` cities from `BASE` in steps of `STEP`. Prints:
##
## - `CK seed day closures`: the day's street closures in the run log's words
##   (`RoadClosure.summary_words()`), in the order the planner accepted them. Run on main and on a
##   branch, a `diff` of these lines is what a change to the kinds did: the crane's own change
##   leaves every street where it was and moves a kind only to "crane";
## - `CS ...`: the cranes a run stands, the share of runs with one in act I, and the share of the
##   closed streets that could take one (`RoadClosure.takes_a_crane()`), which is what
##   `RoadClosure.CRANE_OFFER` is set against;
## - `CW seed day reachable`: how many calm areas can still be walked to from home past every
##   closure the day planned, the invariant `routes_closures_rig.gd`'s
##   `case_every_planned_day_keeps_the_invariant` holds (`ClosurePlanner.MIN_CALM_AREAS_REACHABLE`),
##   and a `CS` count of the days that keep it: the sweep that every day stays winnable.

const SEEDS := 18
const BASE := 90210
const STEP := 31

func run(t: TestRunner) -> void:
	var cranes := 0
	var runs_with_one_in_act_one := 0
	var closed := 0
	var could := 0
	var winnable := 0
	var days := 0
	for i in SEEDS:
		var map := CityGenerator.generate(BASE + i * STEP)
		var crane_in_act_one := false
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			var state := CityState.new()
			state.begin_day(map.plans_by_block(), day)
			map.repaint(state)
			var spec := DaySpec.for_day(day)
			var tree := RouteTree.for_day(map, day, null)
			var region_plan := RegionPlanner.plan_day(Shipped.rows(), map, spec, tree)
			var rng := RandomNumberGenerator.new()
			rng.seed = hash("closure_kinds closures:%d:%d" % [i, day])
			var closures := ClosurePlanner.plan_day(Shipped.rows(), map, spec, rng, tree,
					region_plan)
			var words: Array[String] = []
			for closure in closures:
				if closure is ParkClosure:
					continue
				words.append(closure.summary_words())
				closed += 1
				if RoadClosure.takes_a_crane(map, map.street_network().by_key(closure.street_key())):
					could += 1
				if closure.kind() == RoadClosure.Kind.CRANE:
					cranes += 1
					if Tuning.act_for_day(day) == 1:
						crane_in_act_one = true
			print("CK %d %d %s" % [i, day, ", ".join(words)])
			var shut := {}
			for closure in closures:
				shut[closure.street_key()] = true
			var blocked := map.blocked_segments(shut)
			var home := ClosurePlanner.home_street(map)
			var reachable := 0
			for area in ClosurePlanner.calm_areas(map):
				if map.street_network().route_count(home, area.access, blocked, 1) >= 1:
					reachable += 1
			print("CW %d %d %d" % [i, day, reachable])
			days += 1
			if reachable >= ClosurePlanner.MIN_CALM_AREAS_REACHABLE:
				winnable += 1
		if crane_in_act_one:
			runs_with_one_in_act_one += 1
	print("CS cranes a run %.2f" % (float(cranes) / SEEDS))
	print("CS runs with a crane in act I %d of %d (%.0f%%)"
			% [runs_with_one_in_act_one, SEEDS, 100.0 * runs_with_one_in_act_one / SEEDS])
	print("CS closed streets that could take a crane %d of %d (%.0f%%)"
			% [could, closed, 100.0 * could / maxi(1, closed)])
	print("CS cranes among the closed streets %d of %d (%.0f%%)"
			% [cranes, closed, 100.0 * cranes / maxi(1, closed)])
	print("CS days with at least %d calm areas walkable to from home %d of %d"
			% [ClosurePlanner.MIN_CALM_AREAS_REACHABLE, winnable, days])
	t.check(closed > 0, "the probe planned closures (%d)" % closed)
