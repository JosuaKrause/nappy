extends RefCounted
## Measurement probe: RouteTree.for_day on ten cities and five days.

func run(t: TestRunner) -> void:
	var total := 0
	var count := 0
	for i in 10:
		var map := CityGenerator.generate(90210 + i * 31, Lattices.game())
		var walks := TutorialWalks.on(map)
		for day: int in [1, 2, 5, 9, 14]:
			var spec := DaySpec.for_day(day)
			var state := CityState.new()
			state.begin_day(map.plans_by_block(), day)
			map.repaint(state)
			var walked := walks.route_for(spec.tutorial_walk())
			var s := Time.get_ticks_usec()
			RouteTree.for_day(map, day, walked)
			total += Time.get_ticks_usec() - s
			count += 1
	print("TIME for_day mean %d us over %d" % [total / count, count])
	t.check(true, "timed")
