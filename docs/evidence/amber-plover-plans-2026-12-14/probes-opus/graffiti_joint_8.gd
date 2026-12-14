extends RefCounted
## The Opus planner's eighth probe, for round 1, `graffiti_mix_7.gd`'s rules with the order proposed
## (`joint`: ALL of the first task's tags are the nearest, then one nearest a task) and the trucks: the joint proposal's places (blank wall on both sides,
## no alley ground within 3 tiles, 12 tiles apart, one seeded shuffle) in three orders, at 3 to 6 tags a
## task, on the ten cities and by the view rule of `graffiti_compare_5.gd`. `first3` = the three places
## nearest her door moved to the front; `lead` = the first task takes the three nearest, and every later task
## the nearest one left, before its others come from the shuffle; `near9` = the nine nearest first. Every second
## place is kept free of the dawn's first sheet. Prints CMP lines; asserts nothing.
const CITY_SCENE := preload("res://scenes/world/city.tscn")
const SEEDS := [4242, 90210, 7, 31337, 555, 1234, 98765, 2024, 4248, 90215]
const TILE := 32.0
const SIGN := Vector2(32.0, 30.0)
const PER_TASK := {"joint x4": 4, "joint x5": 5}

func run(t: TestRunner) -> void:
	var sums := {}
	var near := {}
	var vans := {}
	for seed_value: int in SEEDS:
		var map := CityGenerator.generate(seed_value)
		var run := RunCity.started_run(seed_value)
		var city: City = RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		RunCity.build(city, run, map)
		var sites := _places(city, map, run)
		print("CMP_CITY seed %d: %d places" % [seed_value, sites.size()])
		var lists := {}
		for who: String in PER_TASK:
			lists[who] = _order(sites, map, who.get_slice(" ", 0), int(PER_TASK[who]))
		for who: String in lists:
			var list: Array = lists[who]
			var n: Array = near.get(who, [0, 0, 0, 0, 0])
			var first: Array = list.slice(0, int(PER_TASK[who]))
			var all: Array = list.slice(0, int(PER_TASK[who]) * 8)
			for tile: Vector2i in first:
				n[0] += _steps(tile, map)
			for tile: Vector2i in all:
				n[1] += _steps(tile, map)
				n[2] += 1 if _steps(tile, map) <= 30 else 0
			for i in all.size():
				for j in i:
					var d: Vector2i = ((all[i] as Vector2i) - (all[j] as Vector2i)).abs()
					n[3] += 1 if maxi(d.x, d.y) < 12 else 0
			n[4] += 1
			near[who] = n
		var state := CityState.new()
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			state.begin_day(map.plans_by_block(), day)
			run.posters().photograph()
			city.start_day(state, day, run.calendar().day_rng(day, "closures"))
			if day < 7:
				continue
			_count_vans(city, run, map, day, seed_value, vans)
			for who: String in lists:
				for tasks: int in [1, day - 6]:
					_walk(city, run, map, lists[who], int(PER_TASK[who]), tasks, sums,
							"%-9s day %02d %d tasks" % [who, day, tasks])
					if day == 7:
						break
		city.free()
	for who: String in near:
		var n: Array = near[who]
		var per: int = PER_TASK[who]
		print("CMP %-9s first task's tags stand %.0f tiles from her door, all of them %.0f; within 30 tiles of it %.1f a city; pairs under 12 tiles apart %.1f a city"
				% [who, float(n[0]) / (per * int(n[4])), float(n[1]) / (per * 8 * int(n[4])), float(n[2]) / int(n[4]), float(n[3]) / int(n[4])])
	var keys := sums.keys()
	keys.sort()
	for key: String in keys:
		var s: Array = sums[key]
		print("CMP %s: passes %.2f, none %.0f%%; of the newest task's tags %.2f, none of them %.0f%%; in view %.0f%% of the way, %.0f%% of the half near her door, %.0f%% of the far half; two at once %.1f%%; on paper %.2f a route; most on a route %d"
				% [key, float(s[1]) / s[0], 100.0 * s[2] / s[0], float(s[3]) / s[0], 100.0 * s[4] / s[0],
				100.0 * (s[6] + s[8]) / (s[5] + s[7]), 100.0 * s[6] / s[5], 100.0 * s[8] / s[7], 100.0 * s[9] / (s[5] + s[7]), float(s[10]) / s[0], s[11]])
	for day: int in vans:
		var v: Dictionary = vans[day]
		var n := float(v["routes"])
		print("VANS day %d: %.1f a city, %.2f on a route; boxy at every second place and before shops: %.2f on a route, sprayed at (tasks-1) tenths %.2f (routes with one %.0f%%), at tasks tenths from the second %.2f (%.0f%%); boxy before shops only: %.2f, sprayed at tasks tenths from the second %.3f (%.0f%%)"
				% [day, float(v["all"]) / SEEDS.size(), v["van"] / n, v["half"] / n, v["half_low"] / n, 100.0 * v["half_low_r"] / n,
				v["half_high"] / n, 100.0 * v["half_high_r"] / n, v["shop"] / n, v["shop_high"] / n, 100.0 * v["shop_high_r"] / n])
	t.check(true, "measured")

func _steps(tile: Vector2i, map: CityMap) -> int:
	return absi(tile.x - map.home_tile().x) + absi(tile.y - map.home_tile().y)

func _walk(city: City, run: RunState, map: CityMap, list: Array, per: int, tasks: int, sums: Dictionary, key: String) -> void:
	var boxes: Array[Rect2] = []
	for tile: Vector2i in list.slice(0, per * tasks):
		boxes.append(Rect2(map.tile_rect_to_world(Rect2i(tile + Vector2i.UP, Vector2i.ONE)).position + Vector2(0, -4), SIGN))
	var newest := per * (tasks - 1)
	var s: Array = sums.get(key, [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
	var reach := 0
	for branch in city.streets().route_tree().branches():
		for route in branch.routes:
			var seen := {}
			reach = 1
			for cell: Vector2i in route:
				reach = maxi(reach, _steps(cell * ReachabilityGrid.CELL, map))
			for cell: Vector2i in route:
				var at := map.tile_to_world(cell * ReachabilityGrid.CELL + Vector2i.ONE)
				var view := Rect2(at - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0)
				var here := 0
				for i in boxes.size():
					if view.intersects(boxes[i]):
						here += 1
						seen[i] = true
				var far := _steps(cell * ReachabilityGrid.CELL, map) * 2 > reach
				s[7 if far else 5] += 1
				s[8 if far else 6] += 1 if here > 0 else 0
				s[9] += 1 if here > 1 else 0
			var fresh := 0
			for i: int in seen:
				fresh += 1 if i >= newest else 0
				s[10] += 1 if i % 2 == 1 and run.posters().has_sheet(list[i]) else 0
			s[11] = maxi(int(s[11]), seen.size())
			s[0] += 1
			s[1] += seen.size()
			s[2] += 1 if seen.is_empty() else 0
			s[3] += fresh
			s[4] += 1 if fresh == 0 else 0
	sums[key] = s

func _order(sites: Array, map: CityMap, kind: String, per: int) -> Array:
	var by_steps := sites.duplicate()
	by_steps.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return _steps(a, map) < _steps(b, map))
	var out: Array = by_steps.slice(0, per)
	var rest: Array = []
	for tile: Vector2i in sites:
		if not out.has(tile):
			rest.append(tile)
	if kind != "joint":
		return out + rest
	while not rest.is_empty():
		if out.size() >= per and out.size() % per == 0:
			for tile: Vector2i in by_steps:
				if rest.has(tile):
					out.append(tile)
					rest.erase(tile)
					break
		else:
			out.append(rest.pop_front())
	return out

func _places(city: City, map: CityMap, run: RunState) -> Array:
	var cells: Array[Vector2i] = []
	for building in city.buildings():
		var cols := {}
		for rect in building.blank_ground_floor_cells():
			var col := roundi((rect.position.x + building.columns() * TILE * 0.5) / TILE)
			var front := map.world_to_tile(building.global_position + Vector2(rect.get_center().x, TILE * 0.5))
			if map.pavement_inward(front) == Vector2i.UP and map.tile_at(front + Vector2i.UP) == GameEnums.TileType.BUILDING:
				cols[col] = front
		for col: int in cols:
			if cols.has(col - 1) and cols.has(col + 1) and _clear(map, (cols[col] as Vector2i) + Vector2i.UP):
				cells.append(cols[col])
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	var rng := run.run_rng("graffiti")
	for i in range(cells.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var held := cells[i]
		cells[i] = cells[j]
		cells[j] = held
	var sites: Array = []
	for tile in cells:
		var ok := true
		for other: Vector2i in sites:
			var d := (tile - other).abs()
			if maxi(d.x, d.y) < 12:
				ok = false
				break
		if ok:
			sites.append(tile)
	return sites

func _clear(map: CityMap, cell: Vector2i) -> bool:
	for dx in range(-3, 4):
		for dy in range(-3, 4):
			if map.tile_at(cell + Vector2i(dx, dy)) == GameEnums.TileType.ALLEY:
				return false
	return true

func _count_vans(city: City, run: RunState, map: CityMap, day: int, seed_value: int, vans: Dictionary) -> void:
	var spec := DaySpec.for_day(day)
	var tree := city.streets().route_tree()
	var region := city.streets().region_plan()
	var boundary := {}
	for segment in region.wall_segments():
		boundary[segment.key()] = true
	for segment in region.door_segments():
		boundary[segment.key()] = true
	var plans: Array[EventPlan] = []
	plans.append_array(GameDawn.of(spec, run.calendar().day_rng(day, "events"), map).on(tree).plan().placements())
	plans.append_array(SealPlanner.plan_day(Shipped.rows(), map, spec, tree,
			run.calendar().day_rng(day, "seals"), boundary, map.held_streets(), null, region.door_plans()))
	var tally: Dictionary = vans.get(day, {"all": 0, "routes": 0, "van": 0, "half": 0, "half_low": 0, "half_low_r": 0,
			"half_high": 0, "half_high_r": 0, "shop": 0, "shop_high": 0, "shop_high_r": 0})
	var tasks := day - 6
	var stand: Array = []
	for plan in plans:
		if plan.row_id() != "delivery_van":
			continue
		var tile := map.world_to_tile(plan.placed_at())
		var block := map.block_at(map.tile_to_world(tile + map.pavement_inward(tile) * 4))
		var shop := map.starting_purpose(map.anchor_of(block)) == GameEnums.BlockPurpose.COMMERCIAL
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("%d:%d:%d:graffiti-truck" % [seed_value, tile.x, tile.y])
		var body := RandomNumberGenerator.new()
		body.seed = hash("%d:%d:body" % [tile.x, tile.y])
		var roll := rng.randf()
		stand.append({"at": plan.placed_at(), "shop": shop, "half": shop or body.randf() < 0.5,
				"low": roll < (tasks - 1) * 0.1, "high": tasks > 1 and roll < tasks * 0.1})
	tally["all"] += stand.size()
	for branch in tree.branches():
		for route in branch.routes:
			var seen := {}
			for cell: Vector2i in route:
				var at := map.tile_to_world(cell * ReachabilityGrid.CELL + Vector2i.ONE)
				for i in stand.size():
					var d := ((stand[i]["at"] as Vector2) - at).abs()
					if d.x <= 320.0 and d.y <= 180.0:
						seen[i] = true
			var here := {"half_low": 0, "half_high": 0, "shop_high": 0}
			for i: int in seen:
				var van: Dictionary = stand[i]
				tally["van"] += 1
				if van["half"]:
					tally["half"] += 1
					here["half_low"] += 1 if van["low"] else 0
					here["half_high"] += 1 if van["high"] else 0
				if van["shop"]:
					tally["shop"] += 1
					here["shop_high"] += 1 if van["high"] else 0
			for key: String in here:
				tally[key] += here[key]
				tally[key + "_r"] += 1 if int(here[key]) > 0 else 0
			tally["routes"] += 1
	vans[day] = tally
