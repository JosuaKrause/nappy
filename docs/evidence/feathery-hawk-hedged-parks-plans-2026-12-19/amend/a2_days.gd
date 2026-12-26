extends RefCounted
## Probe a2 (feathery-hawk, the amended plan): **what a day is on a city of a given size and parks.**
## Over `A_SEEDS` cities (8) of the earlier probes' seeds and days 1 to 14, each day planned as h1
## plans its open city (the route tree, the regions' wall, the closed streets, the roadblocks; she
## settles in the nearest calm area she has not used this act, and what she has used this act is
## spent), it prints:
##
## - what the day's planning takes, in ms: the tree, the wall, the closed streets, the roadblocks;
## - the tree: areas with a branch, areas with a second route, cells of a first route;
## - the calm areas she has not used that she can reach under the day's closed streets, wall and
##   roadblocks, and the days with fewer than two;
## - her walk from her door to the nearest and the second nearest of them, on the day's streets,
##   and how much longer that is than on empty streets;
## - the closed streets and the roadblock bodies a day, and the bodies for every hundred streets;
## - how often the nearest unused calm area is a park of two blocks or more.
##
## The city's size and parks come from the scratch patch (`A_COLS`, `A_ROWS`, `A_PARKS`) and the
## lattice from `H_BLOCK`. Needs `h1_ways_in.gd` beside it. Prints, asserts nothing.
##     H_BLOCK=10 A_COLS=13 A_ROWS=11 A_PARKS=p2 tools/test.sh probes/a2_days.gd

const H1 := preload("res://tests/probes/h1_ways_in.gd")
const A1 := preload("res://tests/probes/a1_city_census.gd")

## `A2_SEEDS` goes before `A_SEEDS`, so that one run can make many cities for a1 and a5 and plan the days of a few.
static var SEEDS := OS.get_environment("A2_SEEDS").to_int() if OS.get_environment("A2_SEEDS") != "" \
		else 8 if OS.get_environment("A_SEEDS") == "" else OS.get_environment("A_SEEDS").to_int()

func run(t: TestRunner) -> void:
	# The city's size and the parks' option are put back, so that the run leaves the game's settings as it found them.
	var blocks_before := Tuning.CITY_BLOCKS
	var parks_before := OS.get_environment("A_PARKS")
	for config in A1.configs():
		A1.use(config)
		_run_one()
	Tuning.CITY_BLOCKS = blocks_before
	OS.set_environment("A_PARKS", parks_before)
	t.check(true, "printed")

func _run_one() -> void:
	var lattice := H1.lattice()
	var n := {}
	var made := 0
	var days := 0
	var under_two := 0
	var big_nearest := 0
	var by_act := {}
	for i in SEEDS:
		var seed_value := 4400 + i * 31
		var map := CityGenerator.generate(seed_value, lattice)
		if map == null:
			continue
		made += 1
		var walks := TutorialWalks.on(map)
		var home := map.world_to_tile(map.doorstep_world_position())
		var streets := map.street_segments().size()
		var settled := {}
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			var act := Tuning.act_for_day(day)
			var start: int = Tuning.ACT_START_DAYS[act - 1]
			var used: Array[Vector2i] = []
			for past in range(day - 1, start - 1, -1):
				if settled.has(past):
					used.append(settled[past])
			var state := CityState.new()
			state.begin_day(map.plans_by_block(), day)
			map.set_spent_calm(used)
			map.repaint(state)
			var spec := DaySpec.for_day(day)
			var walked := walks.route_for(spec.tutorial_walk())
			var t0 := Time.get_ticks_usec()
			var tree := RouteTree.for_day(map, day, walked)
			var t1 := Time.get_ticks_usec()
			var regions := RegionPlanner.plan_day(Shipped.rows(), map, spec, tree)
			var t2 := Time.get_ticks_usec()
			var closing := RandomNumberGenerator.new()
			closing.seed = hash("a2:%d:%d" % [seed_value, day])
			var closures := ClosurePlanner.plan_day(Shipped.rows(), map, spec, closing, tree, regions)
			var t3 := Time.get_ticks_usec()
			map.close_streets(closures)
			var skip := {}
			for segment in regions.wall_segments(): skip[segment.key()] = true
			for segment in regions.door_segments(): skip[segment.key()] = true
			for rect in regions.walled_alleys(): skip[rect.position] = true
			for rect in regions.door_alleys(): skip[rect.position] = true
			for closure in closures: skip[closure.street_key()] = true
			var sealing := RandomNumberGenerator.new()
			sealing.seed = hash("a2 seals:%d:%d" % [seed_value, day])
			var t4 := Time.get_ticks_usec()
			var seals := SealPlanner.plan_day(Shipped.rows(), map, spec, tree, sealing, skip, null, walked)
			var t5 := Time.get_ticks_usec()
			A1._add(n, "planning, the route tree, ms", (t1 - t0) / 1000)
			A1._add(n, "planning, the regions' wall, ms", (t2 - t1) / 1000)
			A1._add(n, "planning, the closed streets, ms", (t3 - t2) / 1000)
			A1._add(n, "planning, the roadblocks, ms", (t5 - t4) / 1000)
			A1._add(n, "planning, all four, ms", (t3 - t0 + t5 - t4) / 1000)
			var growable := RouteTree._growable_areas(map)
			var with_branch := 0
			var second := 0
			for branch in tree.branches():
				with_branch += 1
				if branch.routes.size() > 1:
					second += 1
				A1._add(n, "tree, cells of an area's first route", (branch.routes[0] as Array).size())
			A1._add(n, "tree, areas it may grow to", growable.size())
			A1._add(n, "tree, areas with a branch", with_branch)
			A1._add(n, "tree, areas with a second route", second)
			A1._add(n, "closed streets a day", closures.size())
			A1._add(n, "roadblock bodies a day", seals.size())
			A1._add(n, "roadblock bodies for every hundred streets", seals.size() * 100 / streets)
			A1._add(n, "wall segments a day", regions.wall_segments().size())
			var blocked := EventScheduler.blocked_by(map, seals)
			for segment in regions.wall_segments():
				for tile in map.rect_tiles(segment.mouth_rect(true)): blocked[tile] = true
			var field := map.walk_field(home, blocked)
			var empty := map.walk_field(home)
			var reached: Array[Array] = []
			for area in ClosurePlanner.calm_areas(map):
				if used.has(area.block):
					continue
				var d := H1._nearest(map, field, area.rect)
				if d < 0:
					continue
				reached.append([d, area.block, H1._nearest(map, empty, area.rect)])
			reached.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
			days += 1
			if reached.size() < 2:
				under_two += 1
			A1._add(n, "unused calm areas she can reach a day", reached.size())
			A1._add(by_act, "act %d, unused calm areas she can reach a day" % act, reached.size())
			if reached.size() > 0:
				settled[day] = reached[0][1]
				A1._add(n, "her door to the nearest unused calm area, the day's streets, tiles", int(reached[0][0]))
				A1._add(by_act, "act %d, her door to the nearest unused calm area, the day's streets, tiles" % act, int(reached[0][0]))
				A1._add(n, "the same, longer than on empty streets, tiles", int(reached[0][0]) - int(reached[0][2]))
				var lot := map.lot_blocks(reached[0][1]).size
				if lot.x * lot.y > 1 and map.starting_purpose(reached[0][1]) == GameEnums.BlockPurpose.PARK:
					big_nearest += 1
			if reached.size() > 1:
				A1._add(n, "her door to the second nearest unused calm area, the day's streets, tiles", int(reached[1][0]))
	print("A2 block %d, city %s blocks, parks option '%s', %d cities, %d days" % [lattice.block(),
			Tuning.CITY_BLOCKS, OS.get_environment("A_PARKS"), made, days])
	var keys := n.keys()
	keys.sort()
	for key: String in keys:
		print("A2 %s: %s" % [key, H1._stats(n[key])])
	keys = by_act.keys()
	keys.sort()
	for key: String in keys:
		print("A2 %s: %s" % [key, H1._stats(by_act[key])])
	print("A2 days with fewer than two unused calm areas in reach: %d of %d" % [under_two, days])
	print("A2 days the nearest unused calm area is a park of two blocks or more: %d of %d" % [big_nearest, days])
	print("A2 ==")
