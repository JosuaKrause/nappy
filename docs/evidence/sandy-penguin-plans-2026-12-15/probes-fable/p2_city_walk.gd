extends RefCounted
## Probe 2 (round 2, Fable): how far a day's walk is, in pixels and seconds, on the lattice the
## scratch copy's `Tuning` gives it.  Copied into the scratch export's `tests/probes/` and run there:
##
##     tools/test.sh probes/p2_city_walk.gd
##
## Prints, over SEEDS cities: the map, the period, the lots the generator stands (width and depth in
## tiles), and for each day's route tree every route's length from the calm area to the doorstep
## (the sum of the distances between its cells' centres), at `Tuning.WALK_SPEED`.

const SEEDS := 12
const BASE := 4242
const STEP := 7919
const DAYS: Array[int] = [1, 3, 6, 9, 12]

func run(t: TestRunner) -> void:
	var tile := float(Tuning.TILE_SIZE)
	print("P2 lattice: BLOCK_SIZE %d STREET_WIDTH %d CITY_BLOCKS %s map %s tiles = %s px, period %d tiles = %d px"
			% [Tuning.BLOCK_SIZE, Tuning.STREET_WIDTH, Tuning.CITY_BLOCKS, CityMap.map_tiles(),
			Vector2(CityMap.map_tiles()) * tile, CityMap.period(), CityMap.period() * int(tile)])
	print("P2 walk: a block %.2f s, a block and a street %.2f s at %.0f px/s; the screen is %s px"
			% [Tuning.BLOCK_SIZE * tile / Tuning.WALK_SPEED, CityMap.period() * tile / Tuning.WALK_SPEED,
			Tuning.WALK_SPEED, Tuning.VIEW_HALF_EXTENT * 2.0])
	var widths := {}
	var depths := {}
	var lots := 0
	var alleys := 0
	var all_lengths: Array[float] = []
	var by_day := {}
	var nearest: Array[float] = []
	var made := 0
	for i in SEEDS:
		var seed_value := BASE + i * STEP
		var map := CityGenerator.generate(seed_value)
		if map == null:
			print("P2 seed %d: no city" % seed_value)
			continue
		made += 1
		for lot: Rect2i in map.building_lots():
			widths[lot.size.x] = int(widths.get(lot.size.x, 0)) + 1
			depths[lot.size.y] = int(depths.get(lot.size.y, 0)) + 1
			lots += 1
		alleys += map.alley_lots().size()
		for day: int in DAYS:
			var state := CityState.new()
			state.begin_day(map.plans_by_block(), day)
			map.repaint(state)
			var tree := RouteTree.for_day(map, day, null)
			var shortest := INF
			for branch: RouteTree.Branch in tree.branches():
				for route: Array in branch.routes:
					var length := 0.0
					for index in range(1, route.size()):
						var a: Vector2i = route[index - 1]
						var b: Vector2i = route[index]
						length += tree.cell_centre(a).distance_to(tree.cell_centre(b))
					all_lengths.append(length)
					if not by_day.has(day):
						by_day[day] = []
					(by_day[day] as Array).append(length)
					shortest = minf(shortest, length)
			if day == DAYS[0] and shortest < INF:
				nearest.append(shortest)
			print("P2 seed %d day %d: %d branches, %d junctions on the tree, shortest route %.0f px (%.1f s)"
					% [seed_value, day, tree.branches().size(), tree.junctions().size(), shortest,
					shortest / Tuning.WALK_SPEED])
	print("P2 cities made: %d of %d" % [made, SEEDS])
	print("P2 lots: %d over the cities, %d alleys; widths (tiles: count) %s; depths %s"
			% [lots, alleys, _sorted(widths), _sorted(depths)])
	for day: int in DAYS:
		if by_day.has(day):
			print("P2 day %d routes: %s" % [day, _summary(by_day[day])])
	print("P2 all routes: %s" % _summary(all_lengths))
	print("P2 the nearest calm area on day %d: %s" % [DAYS[0], _summary(nearest)])
	t.check(true, "p2 ran")

func _sorted(counts: Dictionary) -> String:
	var keys := counts.keys()
	keys.sort()
	var parts: Array[String] = []
	for key: int in keys:
		parts.append("%d: %d" % [key, counts[key]])
	return ", ".join(parts)

func _summary(values: Array) -> String:
	if values.is_empty():
		return "none"
	var sorted := values.duplicate()
	sorted.sort()
	var total := 0.0
	for value: float in sorted:
		total += value
	var mean := total / sorted.size()
	var median: float = sorted[sorted.size() / 2]
	return "n %d, least %.0f px (%.1f s), median %.0f px (%.1f s), mean %.0f px (%.1f s), most %.0f px (%.1f s)" % [
			sorted.size(), sorted[0], sorted[0] / Tuning.WALK_SPEED, median, median / Tuning.WALK_SPEED,
			mean, mean / Tuning.WALK_SPEED, sorted[-1], sorted[-1] / Tuning.WALK_SPEED]
