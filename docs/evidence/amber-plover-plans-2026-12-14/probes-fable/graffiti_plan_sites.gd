extends RefCounted
## Planning probe (the Fable planner's, resistance graffiti): how many wall cells could take a tag,
## and how many tags a route passes in view under several ways of ordering the sites.
##
## A measurement, not a test. Run from a detached checkout:
##   cp <this file> tests/probes/ && tools/test.sh probes/graffiti_plan_sites.gd
## Prints GRAFFITI lines.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const SEEDS := [4242, 90210, 7, 31337, 555, 1234, 98765, 2024, 4248, 90215]
const FIRST_DAY := 7
const TILE := 32.0

## One accepted wall: {"tiles": Array[Vector2i] (accepted cells' front tiles), "ring": int, "block": Vector2i,
## "key": float (hash order), "at": Array[Vector2] (world centre of each cell)}
var _stats := {}

func run(t: TestRunner) -> void:
	var per_day := {}
	for seed_value: int in SEEDS:
		var map := CityGenerator.generate(seed_value)
		var run := RunCity.started_run(seed_value)
		var city: City = RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		RunCity.build(city, run, map)
		var walls := _walls_of(city, map, seed_value)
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
			var corridor := Corridor.of(tree)
			var routes: Array = []
			for branch in tree.branches():
				for route in branch.routes:
					var seen := {}
					for cell: Vector2i in route:
						var origin: Vector2i = cell * ReachabilityGrid.CELL
						var at := map.tile_to_world(origin + Vector2i.ONE)
						for w in walls.size():
							if seen.has(w):
								continue
							for p: Vector2 in walls[w]["at"]:
								var d := (p - at).abs()
								if d.x <= Tuning.VIEW_HALF_EXTENT.x and d.y <= Tuning.VIEW_HALF_EXTENT.y:
									seen[w] = true
									break
					routes.append(seen)
			var on_corridor := {}
			for w in walls.size():
				if corridor.carries_a_route(walls[w]["tiles"][0]):
					on_corridor[w] = true
			if not per_day.has(day):
				per_day[day] = []
			(per_day[day] as Array).append({"seed": seed_value, "walls": walls, "routes": routes,
					"corridor": on_corridor})
		city.free()
	_report(per_day)
	t.check(per_day.size() > 0, "measured")

func _walls_of(city: City, map: CityMap, seed_value: int) -> Array:
	var home := map.home_block_coordinate()
	var all_blank := 0
	var inner := 0
	var inner_clear2 := 0
	var inner_clear3 := 0
	var fronts_with_blank := 0
	var walls: Array = []
	var by_ring := {}
	for building in city.buildings():
		var cols := {}
		for rect in building.blank_ground_floor_cells():
			var col := roundi((rect.position.x + building.columns() * TILE * 0.5) / TILE)
			var front := map.world_to_tile(building.global_position
					+ Vector2(rect.get_center().x, TILE * 0.5))
			if map.pavement_inward(front) != Vector2i.UP \
					or map.tile_at(front + Vector2i.UP) != GameEnums.TileType.BUILDING:
				continue
			cols[col] = front
		if cols.is_empty():
			continue
		fronts_with_blank += 1
		all_blank += cols.size()
		var tiles: Array[Vector2i] = []
		var at: Array[Vector2] = []
		for col: int in cols:
			if not (cols.has(col - 1) and cols.has(col + 1)):
				continue
			inner += 1
			var front: Vector2i = cols[col]
			var clear2 := _clear_of_alleys(map, front + Vector2i.UP, 2)
			var clear3 := _clear_of_alleys(map, front + Vector2i.UP, 3)
			inner_clear2 += 1 if clear2 else 0
			inner_clear3 += 1 if clear3 else 0
			if not clear3:
				continue
			tiles.append(front)
			at.append(map.tile_to_world(front) + Vector2(0, -TILE * 0.5))
		if tiles.is_empty():
			continue
		var block := City.block_of(building.lot_rect())
		var ring := maxi(absi(block.x - home.x), absi(block.y - home.y))
		by_ring[ring] = int(by_ring.get(ring, 0)) + 1
		var u := float(posmod(hash("%d:graffiti:%d:%d" % [seed_value, tiles[0].x, tiles[0].y]), 1000003)) / 1000003.0
		walls.append({"tiles": tiles, "at": at, "ring": ring, "block": block, "u": u})
	var rings := ""
	for ring in range(0, 7):
		rings += " r%d=%d" % [ring, int(by_ring.get(ring, 0))]
	print("GRAFFITI_CITY seed %6d  fronts with a blank cell %4d  blank cells %5d  inner cells %5d  clear of alleys by 2: %5d by 3: %5d  walls accepted %4d %s"
			% [seed_value, fronts_with_blank, all_blank, inner, inner_clear2, inner_clear3, walls.size(), rings])
	return walls

func _clear_of_alleys(map: CityMap, cell: Vector2i, reach: int) -> bool:
	for dx in range(-reach, reach + 1):
		for dy in range(-reach, reach + 1):
			if map.tile_at(cell + Vector2i(dx, dy)) == GameEnums.TileType.ALLEY:
				return false
	return true

# ---------------------------------------------------------------- schemes ---

## Wall indices in the order a scheme tags them, for one city.
func _order(walls: Array, scheme: String) -> Array:
	var keyed: Array = []
	for w in walls.size():
		var u: float = walls[w]["u"]
		var ring: int = walls[w]["ring"]
		var key := 0.0
		match scheme:
			"city":
				key = u
			"ring":
				key = float(ring) + u
			"weighted":
				var weight := 1.0
				if ring <= 1:
					weight = 12.0
				elif ring == 2:
					weight = 5.0
				elif ring == 3:
					weight = 2.0
				key = -log(maxf(u, 1e-9)) / weight
			"near2":
				key = (0.0 if ring <= 2 else float(ring)) + u
			"near3":
				key = (0.0 if ring <= 3 else float(ring)) + u
		keyed.append([key, w])
	keyed.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var order: Array = []
	for pair: Array in keyed:
		order.append(pair[1])
	return order

func _report(per_day: Dictionary) -> void:
	# How many accepted walls a route has in view, and how many are on the day's corridor.
	for day: int in per_day:
		var in_view := 0.0
		var routes := 0
		var least := 1 << 30
		var corridor := 0.0
		for entry: Dictionary in per_day[day]:
			corridor += (entry["corridor"] as Dictionary).size()
			for seen: Dictionary in entry["routes"]:
				in_view += seen.size()
				routes += 1
				least = mini(least, seen.size())
		print("GRAFFITI_GROUND day %2d  routes %3d  accepted walls in view per route: mean %5.1f least %3d  on the corridor per city %5.1f"
				% [day, routes, in_view / maxi(1, routes), least, corridor / (per_day[day] as Array).size()])
	var tables := {
		"2 a task": [0, 2, 4, 6, 8, 10, 12, 14, 16],
		"3 a task": [0, 3, 6, 9, 12, 15, 18, 21, 24],
		"4 a task": [0, 4, 8, 12, 16, 20, 24, 28, 32],
		"front 3,3,2..": [0, 3, 6, 8, 10, 12, 14, 16, 18],
	}
	for scheme: String in ["city", "ring", "weighted", "near2", "near3"]:
		for name: String in tables:
			var table: Array = tables[name]
			for day: int in per_day:
				var tasks := clampi(day - 6, 0, 8)
				_score(per_day[day], scheme, name, day, int(table[tasks]), int(table[tasks - 1]))
	# The stored kind: each dawn's new tags go on that dawn's corridor. Simulated per city over the days.
	for name: String in tables:
		_score_corridor(per_day, name, tables[name])
	# One task only, done on day 6: what days 7 to 14 then show (the ring and near schemes).
	for scheme: String in ["ring", "weighted", "near2"]:
		for count: int in [2, 3, 4]:
			var zero := 0
			var routes := 0
			var total := 0.0
			for day: int in per_day:
				for entry: Dictionary in per_day[day]:
					var order := _order(entry["walls"], scheme)
					var tagged := {}
					for i in mini(count, order.size()):
						tagged[order[i]] = true
					for seen: Dictionary in entry["routes"]:
						var n := 0
						for w: int in tagged:
							n += 1 if seen.has(w) else 0
						total += n
						routes += 1
						zero += 1 if n == 0 else 0
			print("GRAFFITI_ONE_TASK %-9s %d tags  seen per route %4.2f  routes with none %5.1f%%"
					% [scheme, count, total / maxi(1, routes), 100.0 * zero / maxi(1, routes)])

func _score(entries: Array, scheme: String, name: String, day: int, count: int, before: int) -> void:
	var total := 0.0
	var fresh := 0.0
	var zero := 0
	var zero_fresh := 0
	var most := 0
	var routes := 0
	for entry: Dictionary in entries:
		var order := _order(entry["walls"], scheme)
		for seen: Dictionary in entry["routes"]:
			var n := 0
			var n_fresh := 0
			for i in mini(count, order.size()):
				if seen.has(order[i]):
					n += 1
					if i >= before:
						n_fresh += 1
			total += n
			fresh += n_fresh
			zero += 1 if n == 0 else 0
			zero_fresh += 1 if n_fresh == 0 else 0
			most = maxi(most, n)
			routes += 1
	print("GRAFFITI %-9s %-14s day %2d  tags %2d  seen per route %5.2f  most %2d  none %5.1f%%  new seen %4.2f  no new one %5.1f%%"
			% [scheme, name, day, count, total / maxi(1, routes), most, 100.0 * zero / maxi(1, routes),
			fresh / maxi(1, routes), 100.0 * zero_fresh / maxi(1, routes)])

func _score_corridor(per_day: Dictionary, name: String, table: Array) -> void:
	var tagged_by_seed := {}
	var days: Array = per_day.keys()
	days.sort()
	for day: int in days:
		var tasks := clampi(day - 6, 0, 8)
		var count := int(table[tasks])
		var total := 0.0
		var fresh := 0.0
		var zero := 0
		var zero_fresh := 0
		var most := 0
		var routes := 0
		var short := 0
		for entry: Dictionary in per_day[day]:
			var seed_value: int = entry["seed"]
			if not tagged_by_seed.has(seed_value):
				tagged_by_seed[seed_value] = []
			var tagged: Array = tagged_by_seed[seed_value]
			var walls: Array = entry["walls"]
			# New ones: the corridor's walls not yet tagged, in hash order of the day.
			var keyed: Array = []
			for w: int in entry["corridor"]:
				if tagged.has(w):
					continue
				var u := float(posmod(hash("%d:%d:%d" % [seed_value, day, w]), 1000003)) / 1000003.0
				keyed.append([u, w])
			keyed.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
			var new_ones := {}
			for pair: Array in keyed:
				if tagged.size() >= count:
					break
				tagged.append(pair[1])
				new_ones[pair[1]] = true
			if tagged.size() < count:
				short += 1
			for seen: Dictionary in entry["routes"]:
				var n := 0
				var n_fresh := 0
				for w: int in tagged:
					if seen.has(w):
						n += 1
						if new_ones.has(w):
							n_fresh += 1
				total += n
				fresh += n_fresh
				zero += 1 if n == 0 else 0
				zero_fresh += 1 if n_fresh == 0 else 0
				most = maxi(most, n)
				routes += 1
			var _unused := walls
		print("GRAFFITI %-9s %-14s day %2d  tags %2d  seen per route %5.2f  most %2d  none %5.1f%%  new seen %4.2f  no new one %5.1f%%  cities short of the count %d"
				% ["corridor", name, day, count, total / maxi(1, routes), most, 100.0 * zero / maxi(1, routes),
				fresh / maxi(1, routes), 100.0 * zero_fresh / maxi(1, routes), short])
