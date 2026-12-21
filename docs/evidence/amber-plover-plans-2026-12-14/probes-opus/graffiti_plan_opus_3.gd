extends RefCounted
## Planner's third probe: the design's own scheme (one cell a site, sites 12 tiles apart, every
## second site's cell kept free of sheets) and every delivery van of a day, the seals' pairs included,
## by the purpose of the block it stands before. Prints GRAF3 lines; asserts nothing.
const CITY_SCENE := preload("res://scenes/world/city.tscn")
const SEEDS := [4242, 90210, 7, 31337, 555, 1234, 98765, 2024]
const SPACING := 12
## Name -> the standing tags after 0..8 tasks.
const PLANS := {
	"5 a task": [0, 5, 10, 15, 20, 25, 30, 35, 40],
	"6 a task": [0, 6, 12, 18, 24, 30, 36, 42, 48],
	"8 then 5": [0, 8, 13, 18, 23, 28, 33, 38, 43],
	"8 then 6": [0, 8, 14, 20, 26, 32, 38, 44, 50],
}
const HALF := Vector2(320.0, 180.0)

func run(t: TestRunner) -> void:
	var sums := {}
	var vans := {}
	for seed_value: int in SEEDS:
		var map := CityGenerator.generate(seed_value)
		var run := RunCity.started_run(seed_value)
		var city: City = RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		RunCity.build(city, run, map)
		var cells: Array[Vector2i] = []
		for tile: Vector2i in RunCity.poster_walls(city).fronts():
			if not _near_an_alley(map, tile):
				cells.append(tile)
		var rng := run.run_rng("graffiti")
		for i in range(cells.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var held := cells[i]
			cells[i] = cells[j]
			cells[j] = held
		var sites: Array[Vector2i] = []
		for tile in cells:
			var ok := true
			for other in sites:
				var d := (tile - other).abs()
				if maxi(d.x, d.y) < SPACING:
					ok = false
					break
			if ok:
				sites.append(tile)
		var purposes := {}
		for block: Vector2i in map.blocks_with_plans():
			var what: String = GameEnums.BlockPurpose.keys()[map.starting_purpose(block)]
			purposes[what] = int(purposes.get(what, 0)) + 1
		print("GRAF3_CITY seed %d sites %d, blocks %s" % [seed_value, sites.size(), purposes])
		var state := CityState.new()
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			state.begin_day(map.plans_by_block(), day)
			run.posters().photograph()
			city.start_day(state, day, run.calendar().day_rng(day, "closures"))
			if day < 7:
				continue
			for plan_name: String in PLANS:
				for tasks: int in ([1, 3, 5, 8] if day == 14 else [day - 6]):
					var tags := sites.slice(0, int(PLANS[plan_name][tasks]))
					_walk(city, run, map, tags, sums, "%s, day %02d, %d tasks (%d tags)" % [plan_name, day, tasks, tags.size()])
			_count_vans(city, run, map, day, vans)
		city.free()
	for key: String in sums:
		var s: Array = sums[key]
		print("GRAF3 %s: a route passes %.2f (%.2f on paper), none on %.0f%%, most %d, in view %.1f%% of the way, two at once %.2f%%"
				% [key, float(s[1]) / s[0], float(s[2]) / s[0], 100.0 * s[3] / s[0], s[7], 100.0 * s[5] / s[4], 100.0 * s[6] / s[4]])
	for day: int in vans:
		var v: Dictionary = vans[day]
		print("GRAF3_VANS day %d: city a day %.1f, of them seals %.1f; a route has in view %.2f, none on %.0f%%; by block, seen a route: %s"
				% [day, float(v["all"]) / SEEDS.size(), float(v["seals"]) / SEEDS.size(), float(v["seen"]) / v["routes"],
				100.0 * v["none"] / v["routes"], _shares(v["by"], v["routes"])])
	t.check(true, "measured")

func _shares(by: Dictionary, routes: int) -> String:
	var said := ""
	for what: String in by:
		said += "%s %.2f  " % [what, float(by[what]) / routes]
	return said

func _near_an_alley(map: CityMap, tile: Vector2i) -> bool:
	for rect in map.alley_lots():
		if rect.grow(2).has_point(tile):
			return true
	return false

func _walk(city: City, run: RunState, map: CityMap, tags: Array[Vector2i], sums: Dictionary, key: String) -> void:
	for branch in city.streets().route_tree().branches():
		for route in branch.routes:
			var seen := {}
			var with := 0
			var two := 0
			for cell: Vector2i in route:
				var at := map.tile_to_world(cell * ReachabilityGrid.CELL + Vector2i.ONE)
				var here := 0
				for i in tags.size():
					var d := (map.tile_to_world(tags[i]) + Vector2(0, -32) - at).abs()
					if d.x <= HALF.x and d.y <= HALF.y:
						here += 1
						seen[i] = true
				with += 1 if here > 0 else 0
				two += 1 if here > 1 else 0
			var paper := 0
			for i: int in seen:
				paper += 1 if i % 2 == 1 and run.posters().has_sheet(tags[i]) else 0
			var row := [1, seen.size(), paper, 1 if seen.is_empty() else 0, route.size(), with, two, seen.size()]
			if sums.has(key):
				for i in 7:
					sums[key][i] += row[i]
				sums[key][7] = maxi(sums[key][7], seen.size())
			else:
				sums[key] = row

func _count_vans(city: City, run: RunState, map: CityMap, day: int, vans: Dictionary) -> void:
	var spec := DaySpec.for_day(day)
	var tree := city.streets().route_tree()
	var region := city.streets().region_plan()
	var boundary := {}
	for segment in region.wall_segments():
		boundary[segment.key()] = true
	for segment in region.door_segments():
		boundary[segment.key()] = true
	var seals := SealPlanner.plan_day(Shipped.rows(), map, spec, tree,
			run.calendar().day_rng(day, "seals"), boundary, map.held_streets(), null, region.door_plans())
	var plans: Array[EventPlan] = []
	plans.append_array(GameDawn.of(spec, run.calendar().day_rng(day, "events"), map).on(tree).plan().placements())
	if not vans.has(day):
		vans[day] = {"all": 0, "seals": 0, "seen": 0, "routes": 0, "none": 0, "by": {}}
	var v: Dictionary = vans[day]
	for seal in seals:
		v["seals"] += 1 if seal.row_id() == "delivery_van" else 0
	plans.append_array(seals)
	var at_van: Array[Vector2] = []
	var before: Array[String] = []
	for plan in plans:
		if plan.row_id() != "delivery_van":
			continue
		var tile := map.world_to_tile(plan.placed_at())
		var block := map.block_at(map.tile_to_world(tile + map.pavement_inward(tile) * 4))
		at_van.append(plan.placed_at())
		before.append(GameEnums.BlockPurpose.keys()[map.starting_purpose(map.anchor_of(block))])
	v["all"] += at_van.size()
	for branch in tree.branches():
		for route in branch.routes:
			var seen := {}
			for cell: Vector2i in route:
				var at := map.tile_to_world(cell * ReachabilityGrid.CELL + Vector2i.ONE)
				for i in at_van.size():
					var d := (at_van[i] - at).abs()
					if d.x <= HALF.x and d.y <= HALF.y:
						seen[i] = true
			v["routes"] += 1
			v["seen"] += seen.size()
			v["none"] += 1 if seen.is_empty() else 0
			for i: int in seen:
				var by: Dictionary = v["by"]
				by[before[i]] = int(by.get(before[i], 0)) + 1
