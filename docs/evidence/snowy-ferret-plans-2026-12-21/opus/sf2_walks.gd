extends RefCounted
## snowy-ferret, Opus probe 2: how long her walks are in seconds, on the new streets: today's plain px, the rule at
## blocks 320 px deep, and the rule at blocks 256 px deep (the same cities, a block's rows 25.6 px deep, so only the walk
## is measured and not another generator). And how often a search that counts tiles ranks two calm areas wrongly.
const SEEDS := 24
const UP := [40, 40, 44, 40, 44, 40, 40]
const ACROSS := [36, 36, 48, 48, 36, 36]
const BLOCK := 10
const SHARE := 0.643

func _sizes(count: int, bands: Array, block_px: float, share: float) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	for i in count:
		var into := i % (bands.size() + BLOCK)
		out.append((float(bands[into]) if into < bands.size() else block_px) / share)
	return out

## Seconds walked from `from` to every tile, by Dijkstra over whole-px buckets.
func _field(map: CityMap, from: Vector2i, wx: PackedFloat64Array, wy: PackedFloat64Array) -> PackedInt32Array:
	var size := map.size_in_tiles()
	var best := PackedInt32Array()
	best.resize(size.x * size.y)
	best.fill(1 << 30)
	var buckets: Array[PackedInt32Array] = []
	for i in 2048:
		buckets.append(PackedInt32Array())
	best[from.y * size.x + from.x] = 0
	buckets[0].append(from.y * size.x + from.x)
	var at := 0
	var idle := 0
	while idle < 2048:
		var here := buckets[at % 2048]
		if here.is_empty():
			idle += 1
			at += 1
			continue
		idle = 0
		buckets[at % 2048] = PackedInt32Array()
		for index in here:
			if best[index] != at:
				continue
			var x := index % size.x
			var y := index / size.x
			for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var nx := x + step.x
				var ny := y + step.y
				if not map.is_walkable(Vector2i(nx, ny)):
					continue
				var cost := roundi(5.0 * ((wx[x] + wx[nx]) if step.y == 0 else (wy[y] + wy[ny])))
				var next := ny * size.x + nx
				if at + cost < best[next]:
					best[next] = at + cost
					buckets[(at + cost) % 2048].append(next)
		at += 1
	return best

func run(t: TestRunner) -> void:
	var ways := {"plain px, 320": [32.0, 1.0], "the rule, 320": [32.0, SHARE], "the rule, 256": [25.6, SHARE], "plain px, 256": [25.6, 1.0]}
	var nearest := {}
	var second := {}
	var wrong := {}
	var other := {}
	var lost := {}
	var pairs := 0
	for key: String in ways:
		nearest[key] = []
		second[key] = []
		wrong[key] = 0
		other[key] = 0
		lost[key] = []
	for i in SEEDS:
		var map := CityGenerator.generate(4400 + i * 31, Lattices.game())
		var size := map.size_in_tiles()
		var door := map.home_tile()
		var steps := map.walk_field(door)
		var areas := ClosurePlanner.calm_areas(map)
		var tiles: Array[int] = []
		for area in areas:
			var s := 1 << 30
			for tile: Vector2i in map.rect_tiles(map.lot_rect(area.block)):
				var index := tile.y * size.x + tile.x
				if map.is_walkable(tile) and steps[index] >= 0:
					s = mini(s, steps[index])
			tiles.append(s)
		for key: String in ways:
			var wx := _sizes(size.x, UP, 32.0, 1.0)
			var wy := _sizes(size.y, ACROSS, float(ways[key][0]), float(ways[key][1]))
			var px := _field(map, door, wx, wy)
			var secs: Array[float] = []
			for area in areas:
				var p := 1 << 30
				for tile: Vector2i in map.rect_tiles(map.lot_rect(area.block)):
					if map.is_walkable(tile):
						p = mini(p, px[tile.y * size.x + tile.x])
				secs.append(float(p) / 10.0 / 92.0)
			for a in secs.size():
				for b in a:
					if tiles[a] == tiles[b]:
						continue
					if key == "the rule, 320":
						pairs += 1
					if (tiles[a] < tiles[b]) != (secs[a] < secs[b]):
						wrong[key] = int(wrong[key]) + 1
			var by_tiles := 0
			for a in tiles.size():
				if tiles[a] < tiles[by_tiles]:
					by_tiles = a
			var sorted := secs.duplicate()
			sorted.sort()
			if secs[by_tiles] > sorted[0] + 0.01:
				other[key] = int(other[key]) + 1
				(lost[key] as Array).append(secs[by_tiles] - sorted[0])
			(nearest[key] as Array).append(sorted[0])
			(second[key] as Array).append(sorted[1])
	for key: String in ways:
		var n: Array = nearest[key]
		var s: Array = second[key]
		n.sort()
		s.sort()
		var mean := 0.0
		for v: float in n:
			mean += v / n.size()
		print("SF2 %-15s door to the nearest calm area: least %.1f median %.1f mean %.1f most %.1f s; second nearest median %.1f; by tiles another is nearest in %d of %d cities (%s s longer); pairs ranked wrongly by tiles %d of %d"
				% [key, n[0], n[n.size() / 2], mean, n[-1], s[s.size() / 2], other[key], SEEDS, lost[key], wrong[key], pairs])
	t.check(true, "ran")
