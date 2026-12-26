extends RefCounted
## Measurement probe for a change of where bodies stand: **what a day places and what of the city she still reaches**,
## on `CITIES` cities of `PlacementProbeDay` and the days of `DAYS`, so one file run on two checkouts says what moved.
## Prints, per day summed over the cities:
##
## - `ZD day doors a/b calm tiles a/b sidewalk tiles a/b lessons a/b`: the bodies of the region wall's doors she comes
##   within two tiles of, the tiles of parks and squares and the sidewalk tiles she can stand on, and the lessons of the
##   tutorial's walk that stand (days 1 and 2), each of how many there are;
## - `ZC day under a body a, cut off b`: of the sidewalk tiles she does not reach, those a body keeps her off and those
##   that are free and shut away behind something;
## - `ZR day row count`: how many of each row stand, the seals and the region's wall included.
##
## She is walked from her doorstep as a flood over a grid of `CELL` px that keeps `CLEAR`, her body's half width, from
## every solid piece that stands still (`BodyStance.of_plan()`) and from every tile that is not walkable, the doors
## taken as open. A place is read through the map's own grid, whose tiles are not all of one size. Not a suite: it prints rather than asserts, and runs by name:
##
##     tools/test.sh probes/curly_marmot_days_beside_main.gd

const CITIES := 6
const DAYS: Array[int] = [1, 2, 3, 7, 10, 11, 14]
const CELL := 8
const CLEAR := 14.0

func run(t: TestRunner) -> void:
	for day in DAYS:
		var rows := {}
		var doors := 0
		var doors_reached := 0
		var calm := 0
		var calm_reached := 0
		var sidewalk := 0
		var sidewalk_reached := 0
		var under := 0
		var cut_off := 0
		var lessons := 0
		var taught := 0
		for i in CITIES:
			var the_day := PlacementProbeDay.prepared(day, i, "placement_rows", t, day < 3)
			var map := the_day.map
			var plans := the_day.placements()
			for standing in the_day.standing():
				if not plans.has(standing):
					plans.append(standing)
			var ids := {}
			for plan in plans:
				if plan.is_placed():
					rows[plan.row_id()] = int(rows.get(plan.row_id(), 0)) + 1
					ids[plan.row_id()] = true
			if the_day.tutorial_route() != null:
				for slot in the_day.tutorial_route().lesson_slots():
					lessons += 1
					if ids.has(slot.row_id()):
						taught += 1
					else:
						print("ZL day %d city %d misses %s" % [day, i, slot.row_id()])
			var blocked := _blocked(map, plans)
			var reached := _flood(map, blocked)
			for at in the_day.doors():
				doors += 1
				if _near(map, reached, at, 64.0):
					doors_reached += 1
			var size := Lattices.game().map_tiles()
			for y in size.y:
				for x in size.x:
					var tile := Vector2i(x, y)
					if map.tile_at(tile) in [GameEnums.TileType.PARK, GameEnums.TileType.SQUARE] and map.is_walkable(tile):
						calm += 1
						if _near(map, reached, map.tile_to_world(tile), 8.0):
							calm_reached += 1
					elif map.tile_at(tile) == GameEnums.TileType.SIDEWALK and map.is_walkable(tile):
						sidewalk += 1
						if _near(map, reached, map.tile_to_world(tile), 8.0):
							sidewalk_reached += 1
						elif _near(map, blocked, map.tile_to_world(tile), 8.0, 0):
							cut_off += 1
						else:
							under += 1
			the_day.city.free()
		print("ZD day %d doors %d/%d calm tiles %d/%d sidewalk tiles %d/%d lessons %d/%d" % [day, doors_reached, doors,
				calm_reached, calm, sidewalk_reached, sidewalk, taught, lessons])
		print("ZC day %d under a body %d, cut off %d" % [day, under, cut_off])
		var keys := rows.keys()
		keys.sort()
		for key: String in keys:
			print("ZR %d %s %d" % [day, key, rows[key]])
	t.check(true, "ran")

## How many cells the map is across and down.
func _cells(map: CityMap) -> Vector2i:
	return Vector2i((map.tile_rect_to_world(Rect2i(Vector2i.ZERO, Lattices.game().map_tiles())).end / CELL).ceil())

## Whether a cell that holds `value` lies within `reach` px of `at` either way.
func _near(map: CityMap, cells: PackedByteArray, at: Vector2, reach: float, value := 1) -> bool:
	var size := _cells(map)
	var from := Vector2i(((at - Vector2.ONE * reach) / CELL).floor())
	var to := Vector2i(((at + Vector2.ONE * reach) / CELL).floor())
	for y in range(maxi(0, from.y), mini(size.y - 1, to.y) + 1):
		for x in range(maxi(0, from.x), mini(size.x - 1, to.x) + 1):
			if cells[y * size.x + x] == value:
				return true
	return false

## The cells her middle cannot be on, one byte each, row by row.
func _blocked(map: CityMap, plans: Array[EventPlan]) -> PackedByteArray:
	var tiles := Lattices.game().map_tiles()
	var size := _cells(map)
	var blocked := PackedByteArray()
	blocked.resize(size.x * size.y)
	for ty in tiles.y:
		for tx in tiles.x:
			if map.is_open(Vector2i(tx, ty)) and map.is_walkable(Vector2i(tx, ty)):
				continue
			var shut := map.tile_rect_to_world(Rect2i(tx, ty, 1, 1)).grow(CELL)
			var low := Vector2i((shut.position / CELL).round())
			var high := Vector2i((shut.end / CELL).round())
			for y in range(maxi(0, low.y), mini(size.y, high.y)):
				for x in range(maxi(0, low.x), mini(size.x, high.x)):
					blocked[y * size.x + x] = 1
	for plan in plans:
		if not plan.is_placed() or not plan.row().has_a_body() or plan.row().moves():
			continue
		for piece in BodyStance.of_plan(map, plan).pieces():
			var reach := piece.ground_shape().reach() + CLEAR
			var from := Vector2i(((piece.center() - Vector2.ONE * reach) / CELL).floor())
			var to := Vector2i(((piece.center() + Vector2.ONE * reach) / CELL).floor())
			for y in range(maxi(0, from.y), mini(size.y - 1, to.y) + 1):
				for x in range(maxi(0, from.x), mini(size.x - 1, to.x) + 1):
					if piece.ground_shape().distance_to_spine((Vector2(x + 0.5, y + 0.5) * CELL - piece.center()).rotated(-piece.axis().angle())) \
							- piece.ground_shape().rounding_radius() < CLEAR:
						blocked[y * size.x + x] = 1
	return blocked

## The cells she reaches from her doorstep, one byte each, row by row.
func _flood(map: CityMap, blocked: PackedByteArray) -> PackedByteArray:
	var size := _cells(map)
	var reached := PackedByteArray()
	reached.resize(size.x * size.y)
	var start := Vector2i((map.doorstep_world_position() / CELL).floor())
	var best := Vector2i(-1, -1)
	for r in 12:
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var c := start + Vector2i(dx, dy)
				if best.x < 0 and blocked[c.y * size.x + c.x] == 0:
					best = c
	var queue: Array[Vector2i] = [best]
	reached[best.y * size.x + best.x] = 1
	var head := 0
	while head < queue.size():
		var c := queue[head]
		head += 1
		for step: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var n := c + step
			if n.x < 0 or n.y < 0 or n.x >= size.x or n.y >= size.y:
				continue
			var k := n.y * size.x + n.x
			if blocked[k] == 1 or reached[k] == 1:
				continue
			reached[k] = 1
			queue.append(n)
	return reached
