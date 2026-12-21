extends RefCounted
## Planner's second probe: one site a front, the tags of the n-th completed task on day 6 + n, wall
## and poster slots turn about, and the delivery vans of a day. Prints GRAF2 lines; asserts nothing.
const CITY_SCENE := preload("res://scenes/world/city.tscn")
const SEEDS := [4242, 90210, 7, 31337, 555, 1234, 98765, 2024]
const SPACING := 12
const PER_TASK := [4, 5, 6, 8]
const NEAR := [0, 28]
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
		var walls := RunCity.poster_walls(city)
		var fronts := walls.fronts()
		var sites: Array[Array] = []
		for building in city.buildings():
			var cells: Array[Vector2i] = []
			for rect in building.blank_ground_floor_cells():
				var tile := map.world_to_tile(building.global_position + Vector2(rect.get_center().x, 16.0))
				if fronts.has(tile) and not _near_an_alley(map, tile):
					cells.append(tile)
			if not cells.is_empty():
				sites.append(cells)
		var rng := run.run_rng("graffiti")
		_shuffle(sites, rng)
		for cells in sites:
			_shuffle(cells, rng)
		var taken: Array[Array] = []
		for cells in sites:
			var ok := true
			for other in taken:
				if _apart(cells, other) < SPACING:
					ok = false
					break
			if ok:
				taken.append(cells)
		var home := map.home_tile_rect().position
		var near := 0
		for cells in taken:
			var d := ((cells[0] as Vector2i) - home).abs()
			near += 1 if maxi(d.x, d.y) <= 28 else 0
		print("GRAF2_CITY seed %d fronts with a cell %d, sites %d, within 28 tiles of home %d" % [seed_value, sites.size(), taken.size(), near])
		var state := CityState.new()
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			state.begin_day(map.plans_by_block(), day)
			run.posters().photograph()
			city.start_day(state, day, run.calendar().day_rng(day, "closures"))
			if day < 7:
				continue
			var cells_all := 0
			var papered := 0
			var with_bare := 0
			for cells in taken:
				var bare := false
				for tile: Vector2i in cells:
					cells_all += 1
					if run.posters().has_sheet(tile):
						papered += 1
					else:
						bare = true
				with_bare += 1 if bare else 0
			_add(sums, "cover/%02d" % day, [cells_all, papered, taken.size(), with_bare])
			for radius: int in NEAR:
				for per: int in PER_TASK:
					var order := _ordered(taken, home, radius, per)
					var chosen: Array[Vector2i] = []
					var on_paper: Array[bool] = []
					for i in mini(per * (day - 6), order.size()):
						var want_paper := i % 2 == 1
						var pick: Vector2i = order[i][0]
						for tile: Vector2i in order[i]:
							if run.posters().has_sheet(tile) == want_paper:
								pick = tile
								break
						chosen.append(pick)
						on_paper.append(run.posters().has_sheet(pick))
					_walk(city, map, chosen, on_paper, sums, "near%02d per%d day%02d" % [radius, per, day])
			if SEEDS.find(seed_value) < 6:
				_count_vans(map, day, vans)
		city.free()
	for key: String in sums:
		var s: Array = sums[key]
		if key.begins_with("cover"):
			print("GRAF2 %s: %.0f%% of cells papered, %.0f%% of sites have a bare cell" % [key, 100.0 * s[1] / s[0], 100.0 * s[3] / s[2]])
		else:
			print("GRAF2 %s: a route passes %.2f (%.2f on paper), none on %.0f%%, most %d, in view %.1f%% of the way, two at once %.2f%%"
					% [key, float(s[1]) / s[0], float(s[2]) / s[0], 100.0 * s[3] / s[0], s[7], 100.0 * s[5] / s[4], 100.0 * s[6] / s[4]])
	for day: int in vans:
		var v: Array = vans[day]
		print("GRAF2_VANS day %d: city %.1f, before shops %.1f; a route has in view %.2f, before shops %.2f, none before shops on %.0f%%"
				% [day, float(v[0]) / v[6], float(v[1]) / v[6], float(v[3]) / v[2], float(v[4]) / v[2], 100.0 * v[5] / v[2]])
	t.check(true, "measured")

func _add(sums: Dictionary, key: String, values: Array) -> void:
	if not sums.has(key):
		sums[key] = values
		return
	for i in values.size():
		sums[key][i] += values[i]

func _ordered(taken: Array[Array], home: Vector2i, radius: int, per: int) -> Array[Array]:
	if radius == 0:
		return taken
	var near: Array[Array] = []
	var far: Array[Array] = []
	for cells in taken:
		var d := ((cells[0] as Vector2i) - home).abs()
		(near if maxi(d.x, d.y) <= radius else far).append(cells)
	var order: Array[Array] = []
	while not near.is_empty() or not far.is_empty():
		var first := order.size() % per == 0
		var from := near if (first and not near.is_empty()) or far.is_empty() else far
		order.append(from.pop_front())
	return order

func _shuffle(items: Array, rng: RandomNumberGenerator) -> void:
	for i in range(items.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var held: Variant = items[i]
		items[i] = items[j]
		items[j] = held

func _apart(a: Array, b: Array) -> int:
	var least := 1 << 30
	for one: Vector2i in a:
		for two: Vector2i in b:
			var d := (one - two).abs()
			least = mini(least, maxi(d.x, d.y))
	return least

func _near_an_alley(map: CityMap, tile: Vector2i) -> bool:
	for rect in map.alley_lots():
		if rect.grow(2).has_point(tile):
			return true
	return false

func _walk(city: City, map: CityMap, tags: Array[Vector2i], on_paper: Array[bool], sums: Dictionary, key: String) -> void:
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
				paper += 1 if on_paper[i] else 0
			var most := seen.size()
			if sums.has(key):
				most = maxi(most, sums[key][7])
				sums[key][7] = 0
			_add(sums, key, [1, seen.size(), paper, 1 if seen.is_empty() else 0, route.size(), with, two, most])

func _count_vans(map: CityMap, day: int, vans: Dictionary) -> void:
	var tree := RouteTree.for_day(map, day, null)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("olive-badger:plan:%d:%d" % [map.city_seed(), day])
	var at_van: Array[Vector2] = []
	var shops: Array[bool] = []
	for plan: EventPlan in GameDawn.of(DaySpec.for_day(day), rng, map).on(tree).plan().placements():
		if plan.row_id() != "delivery_van":
			continue
		var tile := map.world_to_tile(plan.placed_at())
		var block := map.block_at(map.tile_to_world(tile + map.pavement_inward(tile) * 4))
		at_van.append(plan.placed_at())
		shops.append(map.starting_purpose(map.anchor_of(block)) == GameEnums.BlockPurpose.COMMERCIAL)
	var found := [at_van.size(), shops.count(true), 0, 0, 0, 0, 1]
	for branch in tree.branches():
		for route in branch.routes:
			var seen := {}
			for cell: Vector2i in route:
				var at := map.tile_to_world(cell * ReachabilityGrid.CELL + Vector2i.ONE)
				for i in at_van.size():
					var d := (at_van[i] - at).abs()
					if d.x <= HALF.x and d.y <= HALF.y:
						seen[i] = true
			var boxy := 0
			for i: int in seen:
				boxy += 1 if shops[i] else 0
			found[2] += 1
			found[3] += seen.size()
			found[4] += boxy
			found[5] += 1 if boxy == 0 else 0
	if not vans.has(day):
		vans[day] = found
	else:
		for i in found.size():
			vans[day][i] += found[i]
