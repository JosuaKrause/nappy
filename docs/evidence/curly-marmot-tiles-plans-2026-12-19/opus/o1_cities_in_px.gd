extends RefCounted
## Cities on blocks of 10 and streets of 7 and 6 tiles, the same cities measured in px with the tiles of a
## band as wide as the player's streets ask: up 40 40 | 44 40 44 | 40 40, across 36 36 | 48 48 | 36 36, block 32.
## SQUARE is the signed plan (every tile 32). Tiles walked against px walked, calm areas, routes, lots.

const SEEDS := 24
const UP := [40, 40, 44, 40, 44, 40, 40]
const ACROSS := [36, 36, 48, 48, 36, 36]
const BLOCK := 10

var _x := PackedInt32Array()
var _y := PackedInt32Array()
var _wx := PackedInt32Array()
var _wy := PackedInt32Array()

func _lay(size: Vector2i, banded: bool) -> void:
	_wx = _sizes(size.x, UP, banded)
	_wy = _sizes(size.y, ACROSS, banded)
	_x = _edges(_wx)
	_y = _edges(_wy)

func _sizes(count: int, bands: Array, banded: bool) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in count:
		var into := i % (bands.size() + BLOCK)
		out.append(int(bands[into]) if banded and into < bands.size() else 32)
	return out

func _edges(sizes: PackedInt32Array) -> PackedInt32Array:
	var out := PackedInt32Array([0])
	for s in sizes:
		out.append(out[-1] + s)
	return out

func _rect_px(r: Rect2i) -> Vector2i:
	return Vector2i(_x[r.end.x] - _x[r.position.x], _y[r.end.y] - _y[r.position.y])

## Px walked from `from` to every tile, steps between tile middles (Dial's buckets, half px doubled).
func _px_field(map: CityMap, from: Vector2i) -> PackedInt32Array:
	var size := map.size_in_tiles()
	var best := PackedInt32Array()
	best.resize(size.x * size.y)
	best.fill(1 << 30)
	var buckets: Array = []
	buckets.resize(200)
	for i in 200:
		buckets[i] = PackedInt32Array()
	best[from.y * size.x + from.x] = 0
	(buckets[0] as PackedInt32Array).append(from.y * size.x + from.x)
	buckets[0] = PackedInt32Array([from.y * size.x + from.x])
	var at := 0
	var idle := 0
	while idle < 200:
		var here: PackedInt32Array = buckets[at % 200]
		if here.is_empty():
			idle += 1
			at += 1
			continue
		idle = 0
		buckets[at % 200] = PackedInt32Array()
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
				var cost := (_wx[x] + _wx[nx]) if step.y == 0 else (_wy[y] + _wy[ny])
				var next := ny * size.x + nx
				if at + cost < best[next]:
					best[next] = at + cost
					var bucket: PackedInt32Array = buckets[(at + cost) % 200]
					bucket.append(next)
					buckets[(at + cost) % 200] = bucket
		at += 1
	return best

func run(t: TestRunner) -> void:
	var lattice := StreetLattice.new(BLOCK, 2, 2, 3)
	var lots := {}
	var calm_px := []
	var calm_sq := []
	var calm_tiles := []
	var order_wrong := 0
	var pairs := 0
	var areas_by_city := []
	var route_px := []
	var route_sq := []
	var route_count := []
	var zones := {}
	var per_tile := []
	var courts := 0
	var squares := 0
	var took := 0
	for i in SEEDS:
		var started := Time.get_ticks_msec()
		var map := CityGenerator.generate(4400 + i * 31, lattice, 4)
		took += Time.get_ticks_msec() - started
		if i == 0:
			_lay(map.size_in_tiles(), true)
			print("O1 map %s tiles, %d by %d px; signed %d by %d px" % [map.size_in_tiles(), _x[-1], _y[-1],
					map.size_in_tiles().x * 32, map.size_in_tiles().y * 32])
		for lot: Rect2i in map.building_lots():
			lots[lot.size.y] = int(lots.get(lot.size.y, 0)) + 1
		courts += map.courtyard_lots().size()
		squares += map.square_lots().size()
		var door := map.home_tile()
		var steps := map.walk_field(door)
		var px := _px_field(map, door)
		var areas := ClosurePlanner.calm_areas(map)
		areas_by_city.append(areas.size())
		var near: Array = []
		for area in areas:
			var s := 1 << 30
			var p := 1 << 30
			for tile: Vector2i in map.rect_tiles(map.lot_rect(area.block)):
				if not map.is_walkable(tile):
					continue
				var index := tile.y * map.size_in_tiles().x + tile.x
				if steps[index] >= 0:
					s = mini(s, steps[index])
				p = mini(p, px[index] / 2)
			near.append([s, p])
			per_tile.append(float(p) / maxf(s, 1))
			var b := map.calm_lot_blocks(area.block)
			var r := map.lot_rect(area.block)
			var key := "%d blocks %s tiles %s px" % [b, r.size, _rect_px(r)]
			zones[key] = int(zones.get(key, 0)) + 1
		for a in near.size():
			for b in a:
				if near[a][0] == near[b][0] or near[a][1] == near[b][1]:
					continue
				pairs += 1
				if (near[a][0] < near[b][0]) != (near[a][1] < near[b][1]):
					order_wrong += 1
		near.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
		calm_px.append(near[0][1])
		calm_tiles.append(near[0][0])
		calm_sq.append(near[0][0] * 32)
		if i < 12:
			var tree := RouteTree.for_the_run(map)
			var n := 0
			for branch in tree.branches():
				for route: Array in branch.routes:
					n += 1
					var length := 0.0
					var square := 0.0
					for c in range(1, route.size()):
						var ra := map.route_cells().rect_of(route[c - 1])
						var rb := map.route_cells().rect_of(route[c])
						var ma := Vector2(_x[ra.position.x] + _x[ra.end.x], _y[ra.position.y] + _y[ra.end.y]) * 0.5
						var mb := Vector2(_x[rb.position.x] + _x[rb.end.x], _y[rb.position.y] + _y[rb.end.y]) * 0.5
						length += ma.distance_to(mb)
						square += (Vector2(ra.position + ra.end) * 16.0).distance_to(Vector2(rb.position + rb.end) * 16.0)
					route_px.append(length)
					route_sq.append(square)
			route_count.append(n)
	print("O1 %d cities, %d ms each to make" % [SEEDS, took / SEEDS])
	print("O1 lots by rows deep: %s; courts %d, plazas %d" % [lots, courts, squares])
	print("O1 calm areas a city: %s" % [areas_by_city])
	for key: String in zones:
		print("O1 calm area: %s x%d" % [key, zones[key]])
	_say("door to the nearest calm area, px", calm_px)
	_say("the same at 32 a tile", calm_sq)
	_say("the same in tiles", calm_tiles)
	_say("px a tile walked, door to each calm area", per_tile)
	print("O1 two calm areas of one city, nearer by tiles but not by px: %d of %d pairs" % [order_wrong, pairs])
	print("O1 routes a city: %s" % [route_count])
	_say("a route, px", route_px)
	_say("the same at 32 a tile", route_sq)
	t.check(true, "ran")

func _say(what: String, values: Array) -> void:
	values.sort()
	print("O1 %s: least %.1f, median %.1f, most %.1f" % [what, values[0], values[values.size() / 2], values[-1]])
