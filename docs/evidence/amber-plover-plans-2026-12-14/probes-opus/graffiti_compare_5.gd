extends RefCounted
## The Opus planner's fifth probe, for the critique: both plans' own rules on the same ten cities and
## the same routes, by the Fable probe's view rule (the sign's box meets the view box at a cell's
## middle), every task done on its day. `fable` = design.md section 2 as written (key hashed from the site's
## own tile); `opus` = plan-opus.md section 2; `mixed` = the Opus list with its three places nearest
## her door moved to the front. Prints CMP lines; asserts nothing.
const CITY_SCENE := preload("res://scenes/world/city.tscn")
const SEEDS := [4242, 90210, 7, 31337, 555, 1234, 98765, 2024, 4248, 90215]
const TILE := 32.0
const SIGN := Vector2(32.0, 30.0)
const PER_TASK := {"fable": 3, "opus": 6, "mixed": 6}

func run(t: TestRunner) -> void:
	var sums := {}
	var near := {}
	for seed_value: int in SEEDS:
		var map := CityGenerator.generate(seed_value)
		var run := RunCity.started_run(seed_value)
		var city: City = RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		RunCity.build(city, run, map)
		var lists := {"fable": _fable(city, map, seed_value), "opus": _opus(city, map, run)}
		lists["mixed"] = _mixed(lists["opus"], map)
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
			for who: String in lists:
				for tasks: int in [1, day - 6]:
					_walk(city, run, map, lists[who], int(PER_TASK[who]), tasks, sums,
							"%-5s day %02d %d tasks" % [who, day, tasks])
					if day == 7:
						break
		city.free()
	for who: String in near:
		var n: Array = near[who]
		var per: int = PER_TASK[who]
		print("CMP %-5s first task's tags stand %.0f tiles from her door, all of them %.0f; within 30 tiles of it %.1f a city; pairs under 12 tiles apart %.1f a city"
				% [who, float(n[0]) / (per * int(n[4])), float(n[1]) / (per * 8 * int(n[4])), float(n[2]) / int(n[4]), float(n[3]) / int(n[4])])
	var keys := sums.keys()
	keys.sort()
	for key: String in keys:
		var s: Array = sums[key]
		print("CMP %s: passes %.2f, none %.0f%%; of the newest task's tags %.2f, none of them %.0f%%; in view %.0f%% of the way, %.0f%% of the half near her door, %.0f%% of the far half; two at once %.1f%%"
				% [key, float(s[1]) / s[0], 100.0 * s[2] / s[0], float(s[3]) / s[0], 100.0 * s[4] / s[0],
				100.0 * (s[6] + s[8]) / (s[5] + s[7]), 100.0 * s[6] / s[5], 100.0 * s[8] / s[7], 100.0 * s[9] / (s[5] + s[7])])
	t.check(true, "measured")

func _steps(tile: Vector2i, map: CityMap) -> int:
	return absi(tile.x - map.home_tile().x) + absi(tile.y - map.home_tile().y)

func _walk(city: City, _run: RunState, map: CityMap, list: Array, per: int, tasks: int, sums: Dictionary, key: String) -> void:
	var boxes: Array[Rect2] = []
	for tile: Vector2i in list.slice(0, per * tasks):
		boxes.append(Rect2(map.tile_rect_to_world(Rect2i(tile + Vector2i.UP, Vector2i.ONE)).position + Vector2(0, -4), SIGN))
	var newest := per * (tasks - 1)
	var s: Array = sums.get(key, [0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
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
			s[0] += 1
			s[1] += seen.size()
			s[2] += 1 if seen.is_empty() else 0
			s[3] += fresh
			s[4] += 1 if fresh == 0 else 0
	sums[key] = s

func _mixed(list: Array, map: CityMap) -> Array:
	var by_steps := list.duplicate()
	by_steps.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return _steps(a, map) < _steps(b, map))
	var out: Array = by_steps.slice(0, 3)
	for tile: Vector2i in list:
		if not out.has(tile):
			out.append(tile)
	return out

func _opus(city: City, map: CityMap, run: RunState) -> Array:
	var cells: Array[Vector2i] = []
	for tile: Vector2i in RunCity.poster_walls(city).fronts():
		var ok := true
		for rect in map.alley_lots():
			if rect.grow(2).has_point(tile):
				ok = false
				break
		if ok:
			cells.append(tile)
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

func _fable(city: City, map: CityMap, seed_value: int) -> Array:
	var keyed: Array = []
	for building in city.buildings():
		var cols := {}
		for rect in building.blank_ground_floor_cells():
			var col := roundi((rect.position.x + building.columns() * TILE * 0.5) / TILE)
			var front := map.world_to_tile(building.global_position + Vector2(rect.get_center().x, TILE * 0.5))
			if map.pavement_inward(front) == Vector2i.UP and map.tile_at(front + Vector2i.UP) == GameEnums.TileType.BUILDING:
				cols[col] = front
		var accepted: Array = []
		var sorted_cols: Array = cols.keys()
		sorted_cols.sort()
		for col: int in sorted_cols:
			if cols.has(col - 1) and cols.has(col + 1) and _clear(map, (cols[col] as Vector2i) + Vector2i.UP):
				accepted.append(cols[col])
		if accepted.is_empty():
			continue
		var first: Vector2i = accepted[0]
		var tile: Vector2i = accepted[posmod(hash("%d:%d:%d:graffiti-cell" % [seed_value, first.x, first.y]), accepted.size())]
		keyed.append([_steps(tile, map) + posmod(hash("%d:%d:%d:graffiti-order" % [seed_value, tile.x, tile.y]), CityMap.period() + 1), tile])
	keyed.sort_custom(func(a: Array, b: Array) -> bool:
		if a[0] != b[0]:
			return a[0] < b[0]
		return a[1].y < b[1].y or (a[1].y == b[1].y and a[1].x < b[1].x))
	var out: Array = []
	for pair: Array in keyed:
		out.append(pair[1])
	return out

func _clear(map: CityMap, cell: Vector2i) -> bool:
	for dx in range(-3, 4):
		for dy in range(-3, 4):
			if map.tile_at(cell + Vector2i(dx, dy)) == GameEnums.TileType.ALLEY:
				return false
	return true
