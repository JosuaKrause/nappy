extends RefCounted
## snowy-ferret, the Fable planner's probe 2: **how much longer her walks get when she goes up and down the
## screen at a share of her speed, and when a block is deeper**, on generated cities of the new streets: the
## quickest walk from her door to every calm area, in seconds, for a speed share of 1 (today's rule: a px costs
## the same both ways), 0.8 and 0.643, each with blocks 320 px deep (as generated) and with the rows inside a
## block counted 1.15 and 1.3 as deep (368 and 416 px: the same city with deeper blocks, an estimate, since a
## city of deeper blocks would be laid out anew). Not a suite; run by name in a scratch checkout:
##
##     tools/test.sh probes/snowy_ferret_walks.gd

const K := UnshortenedGround.UP_THE_SCREEN
const SEEDS := 24
## Thousandths of a second: one step between two tile middles is under a second.
const RING := 1024

## The quickest walk from `from` to every tile, in thousandths of a second, with the px it goes across and up:
## `[time, across, up]`. A step across costs its px over `pace_x`, a step up its px over `pace_y`.
func _field(map: CityMap, from: Vector2i, wx: PackedFloat32Array, wy: PackedFloat32Array, pace_x: float,
		pace_y: float) -> Array:
	var size := map.size_in_tiles()
	var best := PackedInt32Array()
	best.resize(size.x * size.y)
	best.fill(1 << 30)
	var gone_x := PackedFloat32Array()
	gone_x.resize(size.x * size.y)
	var gone_y := PackedFloat32Array()
	gone_y.resize(size.x * size.y)
	var buckets: Array = []
	buckets.resize(RING)
	for i in RING:
		buckets[i] = PackedInt32Array()
	var start := from.y * size.x + from.x
	best[start] = 0
	buckets[0] = PackedInt32Array([start])
	var at := 0
	var idle := 0
	while idle < RING:
		var here: PackedInt32Array = buckets[at % RING]
		if here.is_empty():
			idle += 1
			at += 1
			continue
		idle = 0
		buckets[at % RING] = PackedInt32Array()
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
				var px := (wx[x] + wx[nx]) * 0.5 if step.y == 0 else (wy[y] + wy[ny]) * 0.5
				var cost := maxi(1, roundi(1000.0 * px / (pace_x if step.y == 0 else pace_y)))
				var next := ny * size.x + nx
				if at + cost < best[next]:
					best[next] = at + cost
					gone_x[next] = gone_x[index] + (px if step.y == 0 else 0.0)
					gone_y[next] = gone_y[index] + (px if step.y != 0 else 0.0)
					var bucket: PackedInt32Array = buckets[(at + cost) % RING]
					bucket.append(next)
					buckets[(at + cost) % RING] = bucket
		at += 1
	return [best, gone_x, gone_y]

func run(t: TestRunner) -> void:
	var lattice := StreetLattice.of_the_game()
	var walk := Tuning.WALK_SPEED
	var shares := [1.0, 0.8, K]
	var deep := [1.0, 1.15, 1.3]
	var names: Array[String] = []
	for share: float in shares:
		for depth: float in deep:
			names.append("speed share %.3f, blocks %.0f deep" % [share, 320.0 * depth])
	var nearest: Array = []
	var every: Array = []
	var share_up: Array = []
	var other_nearest: Array[int] = []
	for v in names.size():
		nearest.append([])
		every.append([])
		share_up.append([])
		other_nearest.append(0)
	for i in SEEDS:
		var map := CityGenerator.generate(4400 + i * 31, lattice)
		var size := map.size_in_tiles()
		var grid := map.grid()
		var door := map.home_tile()
		var areas := ClosurePlanner.calm_areas(map)
		var first_nearest := -1
		for v in names.size():
			var share: float = shares[v / deep.size()]
			var depth: float = deep[v % deep.size()]
			var wx := PackedFloat32Array()
			var wy := PackedFloat32Array()
			for x in size.x:
				wx.append(grid.columns().size_of(x))
			for y in size.y:
				var rows := grid.rows().size_of(y)
				wy.append(rows * depth if lattice.across().offset_at(y) < 0 else rows)
			var field := _field(map, door, wx, wy, walk, walk * share)
			var best: PackedInt32Array = field[0]
			var least_of_all := 1 << 30
			var least_area := -1
			var least_index := -1
			for a in areas.size():
				var least := 1 << 30
				var least_at := -1
				for tile: Vector2i in map.rect_tiles(map.lot_rect(areas[a].block)):
					if not map.is_walkable(tile):
						continue
					var index := tile.y * size.x + tile.x
					if best[index] < least:
						least = best[index]
						least_at = index
				(every[v] as Array).append(least / 1000.0)
				if least < least_of_all:
					least_of_all = least
					least_area = a
					least_index = least_at
			(nearest[v] as Array).append(least_of_all / 1000.0)
			var gx: PackedFloat32Array = field[1]
			var gy: PackedFloat32Array = field[2]
			(share_up[v] as Array).append(gy[least_index] / maxf(gx[least_index] + gy[least_index], 1.0))
			if v == 0:
				first_nearest = least_area
			elif least_area != first_nearest:
				other_nearest[v] += 1
	print("\nW1 %d cities of the new streets (%s tiles)" % [SEEDS, lattice.map_tiles()])
	for v in names.size():
		_say("her door to the nearest calm area, s, %s" % names[v], nearest[v])
	for v in names.size():
		_say("her door to every calm area, s, %s" % names[v], every[v])
	for v in names.size():
		_say("share of the quickest walk to the nearest calm area that runs up or down, in px, %s" % names[v], share_up[v])
		print("W1 cities whose nearest calm area is another one than at share 1 and 320 deep, %s: %d of %d"
				% [names[v], other_nearest[v], SEEDS])
	t.check(true, "ran")

func _say(what: String, values: Array) -> void:
	values.sort()
	var sum := 0.0
	for value: float in values:
		sum += value
	print("W1 %s: least %.2f, median %.2f, mean %.2f, most %.2f" % [what, values[0], values[values.size() / 2],
			sum / values.size(), values[-1]])
