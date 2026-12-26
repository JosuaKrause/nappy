extends RefCounted
## Probe of the Fable planner for the queue entry curly-marmot (the streets' tiles). Not a suite: it prints.
##
##     tools/test.sh probes/tiles_fable_cities.gd
##
## Run on the head of the pull request #2421 (the generator takes a lattice and the least rows of a building).
## Over 40 seeds (4400 and every 31st after it, the seeds of the plans before) it lays whole cities on three
## lattices and prints, for each: how many seeds make a city, the map in tiles and px, the building lots by depth,
## the calm areas, and her walk from her doorstep to the nearest calm area and to the second nearest, along tile
## middles over walkable ground, in tile steps, px and seconds at her walking speed.
##
## - `today`: blocks of 8, every street 2, 2 and 2 tiles, every tile 32 px.
## - `signed`: blocks of 10, a road of 3 tiles on a street running up, every tile 32 px (the signed plans).
## - `banded`: blocks of 10, every street 2, 2 and 2 tiles; a tile in a block is 32 px and a tile in a street takes
##   its band's width: 40 and 64 px across a street running up (80 and 128), 36 and 48 across one running across
##   (72 and 96).

const SEEDS := 40
const WALK := 92.0

func run(t: TestRunner) -> void:
	var cases: Array = [
		["today", StreetLattice.new(8, 2, 2, 2), 2, 32.0, 32.0, 32.0, 32.0],
		["signed", StreetLattice.new(10, 2, 2, 3), 4, 32.0, 32.0, 32.0, 32.0],
		["banded", StreetLattice.new(10, 2, 2, 2), 4, 40.0, 64.0, 36.0, 48.0],
	]
	for case: Array in cases:
		_a_lattice(case[0], case[1], case[2], case[3], case[4], case[5], case[6])
	t.check(true, "printed")

func _a_lattice(name: String, lattice: StreetLattice, least: int, walk_up: float, road_up: float,
		walk_across: float, road_across: float) -> void:
	var size := lattice.map_tiles()
	var xs := _middles(lattice.up(), size.x, walk_up, road_up)
	var ys := _middles(lattice.across(), size.y, walk_across, road_across)
	var plain_x := _middles(lattice.up(), size.x, 32.0, 32.0)
	var plain_y := _middles(lattice.across(), size.y, 32.0, 32.0)
	print("TF %s: block %d, street up %d tiles, across %d; map %s tiles, %d by %d px; period %d px across the map, %d px down it"
			% [name, lattice.block(), lattice.up().width(), lattice.across().width(), size,
			roundi(_end(xs, lattice.up(), size.x, walk_up, road_up)),
			roundi(_end(ys, lattice.across(), size.y, walk_across, road_across)),
			roundi(xs[lattice.up().period()] - xs[0]), roundi(ys[lattice.across().period()] - ys[0])])
	var made := 0
	var lots := 0
	var depths := {}
	var areas: Array[int] = []
	var steps_1: Array[float] = []
	var steps_2: Array[float] = []
	var px_1: Array[float] = []
	var px_2: Array[float] = []
	var started := Time.get_ticks_msec()
	for i in SEEDS:
		var map := CityGenerator.generate(4400 + i * 31, lattice, least)
		if map == null:
			continue
		made += 1
		for rect: Rect2i in map.building_lots():
			lots += 1
			depths[rect.size.y] = int(depths.get(rect.size.y, 0)) + 1
		var door := map.world_to_tile(map.doorstep_world_position())
		var calm := _calm_areas(map, size)
		areas.append(int(calm["count"]))
		var in_steps := _nearest_two(_walk(map, size, door, plain_x, plain_y), calm, size)
		var in_px := _nearest_two(_walk(map, size, door, xs, ys), calm, size)
		steps_1.append(in_steps[0] / 32.0)
		steps_2.append(in_steps[1] / 32.0)
		px_1.append(in_px[0])
		px_2.append(in_px[1])
	print("TF %s: %d of %d seeds make a city (%d ms a city); %d building lots, by rows deep %s; calm areas a city: least %d, median %d, most %d"
			% [name, made, SEEDS, (Time.get_ticks_msec() - started) / maxi(made, 1), lots, _sorted(depths),
			_least(areas), _median_int(areas), _most(areas)])
	print("TF %s: door to the nearest calm area: median %.0f steps, %.0f px, %.1f s (mean %.0f px, ninth decile %.0f px); %.1f px a step"
			% [name, _median(steps_1), _median(px_1), _median(px_1) / WALK, _mean(px_1), _decile(px_1),
			_mean(px_1) / maxf(_mean(steps_1), 1.0)])
	print("TF %s: door to the second nearest: median %.0f steps, %.0f px, %.1f s (mean %.0f px, ninth decile %.0f px)"
			% [name, _median(steps_2), _median(px_2), _median(px_2) / WALK, _mean(px_2), _decile(px_2)])

## The middle of every tile along one axis, in px: a tile in a block is 32, a tile in a street its band's.
func _middles(section: StreetSection, count: int, walk_px: float, road_px: float) -> PackedFloat32Array:
	var middles := PackedFloat32Array()
	var at := 0.0
	for coordinate in count + 1:
		var offset := section.offset_at(coordinate)
		var tile := 32.0 if offset < 0 else (road_px if section.is_road(offset) else walk_px)
		middles.append(at + tile * 0.5)
		at += tile
	return middles

func _end(middles: PackedFloat32Array, section: StreetSection, count: int, walk_px: float, road_px: float) -> float:
	var offset := section.offset_at(count - 1)
	var tile := 32.0 if offset < 0 else (road_px if section.is_road(offset) else walk_px)
	return middles[count - 1] + tile * 0.5

## Every calm tile's area, numbered from 0 (tiles that touch are one area), and how many there are.
func _calm_areas(map: CityMap, size: Vector2i) -> Dictionary:
	var area := PackedInt32Array()
	area.resize(size.x * size.y)
	area.fill(-1)
	var count := 0
	for y in size.y:
		for x in size.x:
			if area[y * size.x + x] >= 0 or not Tile.is_calm(map.tile_at(Vector2i(x, y))):
				continue
			var open: Array[Vector2i] = [Vector2i(x, y)]
			area[y * size.x + x] = count
			while not open.is_empty():
				var here: Vector2i = open.pop_back()
				for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var next := here + step
					if next.x < 0 or next.y < 0 or next.x >= size.x or next.y >= size.y:
						continue
					if area[next.y * size.x + next.x] >= 0 or not Tile.is_calm(map.tile_at(next)):
						continue
					area[next.y * size.x + next.x] = count
					open.append(next)
			count += 1
	return {"area": area, "count": count}

## The shortest way from `door` to every walkable tile, along tile middles, in px.
func _walk(map: CityMap, size: Vector2i, door: Vector2i, xs: PackedFloat32Array,
		ys: PackedFloat32Array) -> PackedFloat32Array:
	var far := PackedFloat32Array()
	far.resize(size.x * size.y)
	far.fill(INF)
	var heap_cost := PackedFloat32Array()
	var heap_tile := PackedInt32Array()
	far[door.y * size.x + door.x] = 0.0
	_push(heap_cost, heap_tile, 0.0, door.y * size.x + door.x)
	while not heap_cost.is_empty():
		var cost := heap_cost[0]
		var index := heap_tile[0]
		_pop(heap_cost, heap_tile)
		if cost > far[index]:
			continue
		var x := index % size.x
		var y := index / size.x
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var nx := x + step.x
			var ny := y + step.y
			if nx < 0 or ny < 0 or nx >= size.x or ny >= size.y:
				continue
			if not map.is_walkable(Vector2i(nx, ny)):
				continue
			var next := cost + absf(xs[nx] - xs[x]) + absf(ys[ny] - ys[y])
			var to := ny * size.x + nx
			if next < far[to]:
				far[to] = next
				_push(heap_cost, heap_tile, next, to)
	return far

func _nearest_two(far: PackedFloat32Array, calm: Dictionary, _size: Vector2i) -> Array[float]:
	var area: PackedInt32Array = calm["area"]
	var best: Array[float] = []
	best.resize(int(calm["count"]))
	best.fill(INF)
	for index in area.size():
		if area[index] >= 0 and far[index] < best[area[index]]:
			best[area[index]] = far[index]
	best.sort()
	return [best[0] if best.size() > 0 else INF, best[1] if best.size() > 1 else INF]

func _push(cost: PackedFloat32Array, tile: PackedInt32Array, value: float, index: int) -> void:
	cost.append(value)
	tile.append(index)
	var at := cost.size() - 1
	while at > 0:
		var parent := (at - 1) / 2
		if cost[parent] <= cost[at]:
			break
		_swap(cost, tile, at, parent)
		at = parent

func _pop(cost: PackedFloat32Array, tile: PackedInt32Array) -> void:
	var last := cost.size() - 1
	_swap(cost, tile, 0, last)
	cost.remove_at(last)
	tile.remove_at(last)
	var at := 0
	while true:
		var low := at
		for child: int in [2 * at + 1, 2 * at + 2]:
			if child < cost.size() and cost[child] < cost[low]:
				low = child
		if low == at:
			break
		_swap(cost, tile, at, low)
		at = low

func _swap(cost: PackedFloat32Array, tile: PackedInt32Array, a: int, b: int) -> void:
	var held_cost := cost[a]
	var held_tile := tile[a]
	cost[a] = cost[b]
	tile[a] = tile[b]
	cost[b] = held_cost
	tile[b] = held_tile

func _sorted(counts: Dictionary) -> String:
	var keys := counts.keys()
	keys.sort()
	var parts: Array[String] = []
	for key: int in keys:
		parts.append("%d: %d" % [key, counts[key]])
	return ", ".join(parts)

func _finite(values: Array[float]) -> Array[float]:
	var kept: Array[float] = []
	for value in values:
		if value < INF:
			kept.append(value)
	kept.sort()
	return kept

func _median(values: Array[float]) -> float:
	var kept := _finite(values)
	return kept[kept.size() / 2] if not kept.is_empty() else 0.0

func _decile(values: Array[float]) -> float:
	var kept := _finite(values)
	return kept[mini(kept.size() - 1, kept.size() * 9 / 10)] if not kept.is_empty() else 0.0

func _mean(values: Array[float]) -> float:
	var kept := _finite(values)
	var sum := 0.0
	for value in kept:
		sum += value
	return sum / maxf(float(kept.size()), 1.0)

func _least(values: Array[int]) -> int:
	return values.min() if not values.is_empty() else 0

func _most(values: Array[int]) -> int:
	return values.max() if not values.is_empty() else 0

func _median_int(values: Array[int]) -> int:
	var kept := values.duplicate()
	kept.sort()
	return kept[kept.size() / 2] if not kept.is_empty() else 0
