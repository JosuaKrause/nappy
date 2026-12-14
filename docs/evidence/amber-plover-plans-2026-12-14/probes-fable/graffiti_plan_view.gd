extends RefCounted
## Planning probe two (the Fable planner's, resistance graffiti): one tag per accepted wall, on one
## hash-picked cell of it; four ways of ordering the walls by nearness to her door; what a route
## then has in view, day by day, for a player who does every task, one who did only the first and
## one who stops at five.
##
## A measurement, not a test.
##   cp <this file> tests/probes/ && tools/test.sh probes/graffiti_plan_view.gd
## Prints VIEW lines.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const SEEDS := [4242, 90210, 7, 31337, 555, 1234, 98765, 2024, 4248, 90215]
const FIRST_DAY := 7
const TILE := 32.0
const SCHEMES := ["ring", "ringdist", "dist", "near"]
const SIGN := Vector2(32.0, 30.0)

func run(t: TestRunner) -> void:
	var per_day := {}
	for seed_value: int in SEEDS:
		var map := CityGenerator.generate(seed_value)
		var run := RunCity.started_run(seed_value)
		var city: City = RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		RunCity.build(city, run, map)
		var walls := _walls_of(city, map, seed_value)
		var orders := {}
		for scheme: String in SCHEMES:
			orders[scheme] = _order(walls, scheme)
		var state := CityState.new()
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			state.begin_day(map.plans_by_block(), day)
			run.posters().photograph()
			city.start_day(state, day, run.calendar().day_rng(day, "closures"))
			if day < FIRST_DAY:
				continue
			var tree := city.streets().route_tree()
			if tree == null:
				continue
			var routes: Array = []
			for branch in tree.branches():
				for route in branch.routes:
					# Per route: for each cell, the walls whose tag would be in view there.
					var cells: Array = []
					for cell: Vector2i in route:
						var origin: Vector2i = cell * ReachabilityGrid.CELL
						var at := map.tile_to_world(origin + Vector2i.ONE)
						var view := Rect2(at - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0)
						var here: Array[int] = []
						for w in walls.size():
							if view.intersects(Rect2(walls[w]["corner"], SIGN)):
								here.append(w)
						cells.append(here)
					routes.append(cells)
			var papered := {}
			for w in walls.size():
				if run.posters().has_intact_sheet(walls[w]["tile"]):
					papered[w] = true
			if not per_day.has(day):
				per_day[day] = []
			(per_day[day] as Array).append({"orders": orders, "routes": routes, "papered": papered,
					"burnt": _burnt(city, walls)})
		city.free()
	for scheme: String in SCHEMES:
		for per_task: int in [2, 3]:
			for day: int in per_day:
				_score(per_day[day], scheme, "every task, %d a task" % per_task, day,
						per_task * clampi(day - 6, 0, 8))
		for day: int in per_day:
			_score(per_day[day], scheme, "one task, 3 a task", day, 3)
		for day: int in per_day:
			_score(per_day[day], scheme, "five tasks from day 11, 3 a task", day,
					3 * clampi(day - 6, 0, 5))
	t.check(per_day.size() > 0, "measured")

func _burnt(city: City, walls: Array) -> Dictionary:
	var out := {}
	var buildings := city.buildings()
	for w in walls.size():
		if buildings[walls[w]["building"]].is_burnt():
			out[w] = true
	return out

func _walls_of(city: City, map: CityMap, seed_value: int) -> Array:
	var home_block := map.home_block_coordinate()
	var home := map.home_tile()
	var walls: Array = []
	var buildings := city.buildings()
	for b in buildings.size():
		var building := buildings[b]
		var cols := {}
		for rect in building.blank_ground_floor_cells():
			var col := roundi((rect.position.x + building.columns() * TILE * 0.5) / TILE)
			var front := map.world_to_tile(building.global_position
					+ Vector2(rect.get_center().x, TILE * 0.5))
			if map.pavement_inward(front) != Vector2i.UP \
					or map.tile_at(front + Vector2i.UP) != GameEnums.TileType.BUILDING:
				continue
			cols[col] = [front, building.global_position + rect.position]
		var accepted: Array = []
		var sorted_cols: Array = cols.keys()
		sorted_cols.sort()
		for col: int in sorted_cols:
			if not (cols.has(col - 1) and cols.has(col + 1)):
				continue
			if not _clear_of_alleys(map, (cols[col][0] as Vector2i) + Vector2i.UP, 3):
				continue
			accepted.append(cols[col])
		if accepted.is_empty():
			continue
		var first: Vector2i = accepted[0][0]
		var pick: Array = accepted[posmod(hash("%d:%d:%d:graffiti-cell" % [seed_value, first.x, first.y]), accepted.size())]
		var tile: Vector2i = pick[0]
		var block := City.block_of(building.lot_rect())
		var u := float(posmod(hash("%d:%d:%d:graffiti" % [seed_value, first.x, first.y]), 1000003)) / 1000003.0
		walls.append({"tile": tile, "corner": (pick[1] as Vector2) + Vector2(0.0, -4.0), "building": b,
				"ring": maxi(absi(block.x - home_block.x), absi(block.y - home_block.y)),
				"steps": absi(tile.x - home.x) + absi(tile.y - home.y), "u": u})
	return walls

func _clear_of_alleys(map: CityMap, cell: Vector2i, reach: int) -> bool:
	for dx in range(-reach, reach + 1):
		for dy in range(-reach, reach + 1):
			if map.tile_at(cell + Vector2i(dx, dy)) == GameEnums.TileType.ALLEY:
				return false
	return true

func _order(walls: Array, scheme: String) -> Array:
	var keyed: Array = []
	for w in walls.size():
		var u: float = walls[w]["u"]
		var ring: int = walls[w]["ring"]
		var steps: int = walls[w]["steps"]
		var key := 0.0
		match scheme:
			"ring":
				key = float(ring) + u
			"ringdist":
				key = float(ring) * 1000.0 + float(steps) + u
			"dist":
				key = float(steps) + 14.0 * u
			"near":
				key = float(steps) + u
		keyed.append([key, w])
	keyed.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var order: Array = []
	for pair: Array in keyed:
		order.append(pair[1])
	return order

func _score(entries: Array, scheme: String, name: String, day: int, count: int) -> void:
	var routes := 0
	var seen_sum := 0
	var none := 0
	var most_route := 0
	var most_at_once := 0
	var cells := 0
	var cells_with := 0
	var at_once_sum := 0
	var on_paper := 0
	var burnt := 0
	var standing := 0
	for entry: Dictionary in entries:
		var order: Array = entry["orders"][scheme]
		var tagged := {}
		for i in mini(count, order.size()):
			tagged[order[i]] = true
			standing += 1
			if (entry["papered"] as Dictionary).has(order[i]):
				on_paper += 1
			if (entry["burnt"] as Dictionary).has(order[i]):
				burnt += 1
		for route: Array in entry["routes"]:
			var seen := {}
			for here: Array in route:
				var n := 0
				for w: int in here:
					if tagged.has(w):
						n += 1
						seen[w] = true
				cells += 1
				cells_with += 1 if n > 0 else 0
				at_once_sum += n
				most_at_once = maxi(most_at_once, n)
			routes += 1
			seen_sum += seen.size()
			none += 1 if seen.is_empty() else 0
			most_route = maxi(most_route, seen.size())
	print("VIEW %-8s %-32s day %2d  tags %2d  per route %4.2f (most %2d, none on %5.1f%% of routes)  in view %4.1f%% of the way, most at once %d  on a poster %4.1f%%  on a burnt front %4.2f%%"
			% [scheme, name, day, count, float(seen_sum) / maxi(1, routes), most_route,
			100.0 * none / maxi(1, routes), 100.0 * cells_with / maxi(1, cells), most_at_once,
			100.0 * on_paper / maxi(1, standing), 100.0 * burnt / maxi(1, standing)])
