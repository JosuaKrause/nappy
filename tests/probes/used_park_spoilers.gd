extends RefCounted
## Measurement probe for what the way-across rule does to a used park's spoilers (`WayAcrossRule`, inbox #2139 in
## curly-bison): **the events standing in the calm areas she used, cell by cell of the spoil grid**, on generated
## cities with yesterday's area used, and the dawn's time with and without the rule. Not a suite: it prints, so
## it lives under `tests/probes/` and runs only by name:
##
##     UP_BASE=61003 UP_STEP=41 UP_N=24 UP_DAYS=2:14 tools/test.sh probes/used_park_spoilers.gd
##
## Each day of each city is planned twice on the same map, as main plans it (the scratch switch `ZZ_NO_WAY`, which
## no committed code carries, leaves out the way-across rule and the line questions of the spoilers and scars) and
## with the rule. The used area is one calm block, the day before's in an order rolled from the city's seed
## (`hash("spent:seed")`), the way `tests/test_spent_park.gd` rolls its areas. Prints `UP mode key value`, summed
## over the cities and days: used areas, events standing in them, areas with no event, areas with no spoiler, the
## grid's cells offered (`DawnSpoilers._spoiling_grid()`) and the spoilers standing, and the dawn's time; and a
## `UPAREA mode seed day block cells N spoilers N events N` line for each used area, to compare area by area.
## Environment: UP_BASE, UP_STEP, UP_N, UP_DAYS "2:14", UP_SEEDS (a comma list that replaces the first three).

var _counts := {}

func run(t: TestRunner) -> void:
	var span := _env("UP_DAYS", "2:14").split(":")
	var seeds: Array[int] = []
	if _env("UP_SEEDS", "") != "":
		for word in _env("UP_SEEDS", "").split(","):
			seeds.append(int(word))
	else:
		for i in int(_env("UP_N", "24")):
			seeds.append(int(_env("UP_BASE", "61003")) + i * int(_env("UP_STEP", "41")))
	for seed_value in seeds:
		for day in range(int(span[0]), int(span[1]) + 1):
			_one(seed_value, day)
	var keys := _counts.keys()
	keys.sort()
	for key: String in keys:
		print("UP %s %s" % [key, _counts[key]])
	t.check(true, "a probe asserts nothing")

func _env(name: String, otherwise: String) -> String:
	var value := OS.get_environment(name)
	return value if value != "" else otherwise

func _add(key: String, by: float = 1.0) -> void:
	_counts[key] = float(_counts.get(key, 0.0)) + by

func _one(seed_value: int, day: int) -> void:
	var scheduler_case := _env("UP_SCHEDULER", "") != ""
	var map := CityGenerator.generate(seed_value, Lattices.game())
	var sites := MastSites.compute(Shipped.rows(), map)
	if not scheduler_case:
		var state := CityState.new()
		state.begin_day(map.plans_by_block(), day)
		map.repaint(state)
	var order: Array[Vector2i] = map.calm_blocks_now().duplicate()
	if order.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("spent:%d" % seed_value)
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var held := order[i]
		order[i] = order[j]
		order[j] = held
	var used: Array[Vector2i] = [order[(day - 2) % order.size()]]
	var closure_rng := RandomNumberGenerator.new()
	closure_rng.seed = hash("closures:%d:%d" % [seed_value, day])
	var tree: RouteTree = null
	if scheduler_case:
		# `tests/test_events_scheduler.gd`'s park: the city as generated and not repainted, its first calm block used,
		# no closures, the day's own stream.
		used = [map.calm_blocks_now()[0]]
		if _env("UP_USED", "") != "":
			used = [Vector2i(int(_env("UP_USED", "").split(",")[0]), int(_env("UP_USED", "").split(",")[1]))]
	else:
		var again := CityState.new()
		again.begin_day(map.plans_by_block(), day)
		map.set_spent_calm(used)
		map.set_fenced_park_state(Vector2i(-1, -1), 0, Tuning.act_for_day(day))
		map.repaint(again)
		tree = RouteTree.for_day(map, day, null)
		map.close_streets(ClosurePlanner.plan_day(Shipped.rows(), map, DaySpec.for_day(day), closure_rng, tree))
	for mode: String in ["main", "rule"]:
		OS.set_environment("ZZ_NO_WAY", "1" if mode == "main" else "0")
		var plan_rng := RandomNumberGenerator.new()
		plan_rng.seed = hash("%d:%d" % [seed_value, day]) if scheduler_case else hash("events:%d:%d" % [seed_value, day])
		var no_one_shots: Array[String] = []
		var no_scars: Array[Dictionary] = []
		var calm := CalmAreas.of(map, used)
		var started := Time.get_ticks_usec()
		var dawn := GameDawn.of(DaySpec.for_day(day), plan_rng, map).masts(sites).calm(calm) \
				.spent(no_one_shots).scars(no_scars)
		var events := (dawn.on(tree) if tree != null else dawn).plan()
		_add("%s dawn-usec" % mode, Time.get_ticks_usec() - started)
		_add("%s dawns" % mode)
		for block in calm.used():
			if block.x < 0 or not block in calm.blocks():
				continue
			var lot := calm.ground_of(block)
			var in_it := 0
			for plan in events.placements():
				if plan.is_placed() and lot.has_point(plan.placed_at()):
					in_it += 1
			var ground := calm.ground_of(block)
			var pool := DawnSpoilers._things_to_put_in_a_park(Shipped.rows(), day, ground, 0)
			var cells := DawnSpoilers._spoiling_grid(ground, pool).size() if not pool.is_empty() else 0
			var spoilers := events.spoilers_of(block).size()
			_add("%s used-areas" % mode)
			_add("%s events-standing-in-them" % mode, in_it)
			_add("%s areas-with-no-event" % mode, 1 if in_it == 0 else 0)
			_add("%s areas-with-no-spoiler" % mode, 1 if spoilers == 0 else 0)
			_add("%s grid-cells-offered" % mode, cells)
			_add("%s spoilers-standing" % mode, spoilers)
			print("UPAREA %s %d %d %s cells %d spoilers %d events %d" % [mode, seed_value, day, block, cells, spoilers, in_it])
	OS.unset_environment("ZZ_NO_WAY")
