extends RefCounted
## Measurement probe: the laps of RouteTree.for_day on ten cities and five days.

const BASE := 90210
const STEP := 31
const SEEDS := 10
const DAYS: Array[int] = [1, 2, 5, 9, 14]

func run(t: TestRunner) -> void:
	var count := 0
	var total := 0
	for i in SEEDS:
		var map := CityGenerator.generate(BASE + i * STEP, Lattices.game())
		var walks := TutorialWalks.on(map)
		for day in DAYS:
			var spec := DaySpec.for_day(day)
			var state := CityState.new()
			state.begin_day(map.plans_by_block(), day)
			map.repaint(state)
			var walked := walks.route_for(spec.tutorial_walk())
			var s := Time.get_ticks_usec()
			var tree := RouteTree.for_day(map, day, walked)
			total += Time.get_ticks_usec() - s
			count += 1
			tree.cells()
	print("PROFILE for_day mean %d us over %d" % [total / count, count])
	var names: Array = RouteTree.laps.keys()
	names.sort()
	for n: String in names:
		var d: Array = RouteTree.laps[n]
		print("LAP %-28s %9d us/tree  %8d calls/tree" % [n, int(d[0]) / count, int(d[1]) / count])
	t.check(true, "profile ran")
