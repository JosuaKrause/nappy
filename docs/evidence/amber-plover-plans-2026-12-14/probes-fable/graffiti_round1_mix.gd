extends RefCounted
## Round 1 of the debate (the Fable planner's): the mixed order the Opus critique proposes, on the
## candidates the two critiques agree on, at three to six tags a task.
##
## Candidates: a blank front cell with blank wall on both sides (the Fable rule) and no alley ground
## within three tiles (by tile type, so a courtyard's passage counts). One list for the run: the
## candidates sorted by y then x, shuffled with `run.run_rng("graffiti")`, kept only if 12 tiles or
## more (the larger of across and down) from every one kept (the Opus rule). Then the FRONT places
## nearest her door, by steps, are moved to the front of the list.
##
## Printed per rule (tags a task / how many nearest are moved to the front), every task done on its
## day and one task only: what a route passes, routes with none, the newest task's tags, the share
## of the way with a tag in view, split into the half of the route near her door and the far half,
## and two in view at once. The view rule is the Fable probes': the sign's box meets the view box
## at a cell's middle. A measurement, not a test.
##   cp <this file> tests/probes/ && tools/test.sh probes/graffiti_round1_mix.gd
const CITY_SCENE := preload("res://scenes/world/city.tscn")
const SEEDS := [4242, 90210, 7, 31337, 555, 1234, 98765, 2024, 4248, 90215]
const TILE := 32.0
const SIGN := Vector2(32.0, 30.0)
## Name -> [tags a task, places nearest her door moved to the front].
const RULES := {
	"3 a task, 3 near": [3, 3],
	"4 a task, 3 near": [4, 3],
	"4 a task, 4 near": [4, 4],
	"5 a task, 3 near": [5, 3],
	"6 a task, 3 near": [6, 3],
	"4 a task, 0 near": [4, 0],
}

func run(t: TestRunner) -> void:
	var sums := {}
	for seed_value: int in SEEDS:
		var map := CityGenerator.generate(seed_value)
		var run := RunCity.started_run(seed_value)
		var city: City = RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		RunCity.build(city, run, map)
		var cells := _candidates(city, map)
		var said := "MIX_CITY seed %6d  candidates %4d  places" % [seed_value, cells.size()]
		for spacing: int in [8, 10, 12, 14]:
			said += "  %d apart: %d" % [spacing, _spaced(cells, run, spacing).size()]
		print(said)
		var spaced := _spaced(cells, run, 12)
		var lists := {}
		for rule: String in RULES:
			lists[rule] = _near_first(spaced, map, int(RULES[rule][1]))
		var state := CityState.new()
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			state.begin_day(map.plans_by_block(), day)
			run.posters().photograph()
			city.start_day(state, day, run.calendar().day_rng(day, "closures"))
			if day < 7:
				continue
			for rule: String in RULES:
				var per: int = RULES[rule][0]
				for tasks: int in [1, day - 6]:
					_walk(city, map, lists[rule], per, tasks, sums, "%s  day %02d  %d tasks" % [rule, day, tasks])
					if day == 7:
						break
		city.free()
	var keys := sums.keys()
	keys.sort()
	for key: String in keys:
		var s: Array = sums[key]
		print("MIX %s (%2d tags): passes %.2f, none %2.0f%%; newest task's %.2f, none of them %2.0f%%; in view %2.0f%% of the way, %2.0f%% near her door, %2.0f%% far; two at once %.1f%%, most on a route %d"
				% [key, int(s[11]), float(s[1]) / s[0], 100.0 * s[2] / s[0], float(s[3]) / s[0], 100.0 * s[4] / s[0],
				100.0 * (s[6] + s[8]) / (s[5] + s[7]), 100.0 * s[6] / s[5], 100.0 * s[8] / s[7],
				100.0 * s[9] / (s[5] + s[7]), int(s[10])])
	t.check(true, "measured")

func _steps(tile: Vector2i, map: CityMap) -> int:
	return absi(tile.x - map.home_tile().x) + absi(tile.y - map.home_tile().y)

func _candidates(city: City, map: CityMap) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for building in city.buildings():
		var cols := {}
		for rect in building.blank_ground_floor_cells():
			var col := roundi((rect.position.x + building.columns() * TILE * 0.5) / TILE)
			var front := map.world_to_tile(building.global_position + Vector2(rect.get_center().x, TILE * 0.5))
			if map.pavement_inward(front) != Vector2i.UP \
					or map.tile_at(front + Vector2i.UP) != GameEnums.TileType.BUILDING:
				continue
			cols[col] = front
		for col: int in cols:
			if not (cols.has(col - 1) and cols.has(col + 1)):
				continue
			var cell: Vector2i = (cols[col] as Vector2i) + Vector2i.UP
			var clear := true
			for dx in range(-3, 4):
				for dy in range(-3, 4):
					if map.tile_at(cell + Vector2i(dx, dy)) == GameEnums.TileType.ALLEY:
						clear = false
			if clear:
				cells.append(cols[col])
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	return cells

func _spaced(sorted_cells: Array[Vector2i], run: RunState, spacing: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	cells.assign(sorted_cells)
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
			if maxi(d.x, d.y) < spacing:
				ok = false
				break
		if ok:
			sites.append(tile)
	return sites

func _near_first(list: Array[Vector2i], map: CityMap, front: int) -> Array[Vector2i]:
	var by_steps: Array[Vector2i] = []
	by_steps.assign(list)
	by_steps.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var sa := _steps(a, map)
		var sb := _steps(b, map)
		return sa < sb or (sa == sb and (a.y < b.y or (a.y == b.y and a.x < b.x))))
	var out: Array[Vector2i] = []
	out.assign(by_steps.slice(0, front))
	for tile in list:
		if not out.has(tile):
			out.append(tile)
	return out

func _walk(city: City, map: CityMap, list: Array[Vector2i], per: int, tasks: int, sums: Dictionary, key: String) -> void:
	var boxes: Array[Rect2] = []
	for tile: Vector2i in list.slice(0, per * tasks):
		boxes.append(Rect2(map.tile_rect_to_world(Rect2i(tile + Vector2i.UP, Vector2i.ONE)).position + Vector2(0, -4), SIGN))
	var newest := per * (tasks - 1)
	var s: Array = sums.get(key, [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
	s[11] = maxi(int(s[11]), boxes.size())
	for branch in city.streets().route_tree().branches():
		for route in branch.routes:
			var seen := {}
			var reach := 1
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
			s[10] = maxi(int(s[10]), seen.size())
	sums[key] = s
