class_name NeighborWay
extends RefCounted
## **The way a walker takes to the power station's front door**, worked out over the ground as it
## stands: a breadth-first search over the tiles the neighbor may stand on today
## (`CityMap.passable()`: closures, seals and bodies shut ground to him as they shut it to her), from
## where he is to the pavement in front of the door (`CityMap.power_station_door_tiles()`).
##
## **Sidewalks and crossings first**: a walker keeps off the carriageway, so the search is made
## over the ground without road tiles, and only where that reaches no tile of the door is it made
## over every tile he may stand on. A city whose door is reached by neither gives the way to the
## tile the search came nearest the door, so a figure sent down it walks as far as the way reaches.
##
## **A way is long straight runs**, not a staircase: it is traced back from the end down the search's
## distances, keeping its heading wherever that is one of the steps nearer the start
## (`_trace()`), and given as the corners of it.
##
## Asked again from where a figure stands (`way_from()`) when ground shuts on the way it was given
## (`EventInstance.go_in_at()`), so it holds nothing about the day but its map and what it walks as.

## The four steps a walk takes from a tile.
const _STEPS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
## A tile the search did not reach.
const _UNREACHED := -1

var _map: CityMap
var _mover: Mover

## A way over `map` for `mover`, what the figure that asks walks as (`EventInstance.mover_for()`).
func _init(map: CityMap, mover: Mover) -> void:
	_map = map
	_mover = mover

## Whether `at` is on the pavement in front of the power station's door: where a walker goes in.
func is_at_the_door(at: Vector2) -> bool:
	return _map.has_power_station() and _map.power_station_door_tiles().has_point(_map.world_to_tile(at))

## **The way from `from` to the power station's door**, its corners from `from` itself on; empty
## where the city has no station or `from` is already at the door's own tile.
func way_from(from: Vector2) -> PackedVector2Array:
	if not _map.has_power_station():
		return PackedVector2Array()
	var start := _map.world_to_tile(from)
	var door := _map.power_station_door_tiles()
	var found := _search(start, door, true)
	if not found.reached():
		found = _search(start, door, false)
	if found.end() == start:
		return PackedVector2Array()
	return _trace(from, start, found)

## What a search found: the tile it ended on, whether that is a tile of the door, and the
## distance of every tile it reached.
class Found:
	extends RefCounted
	var _tile := Vector2i.ZERO
	var _reached := false
	var _distances := PackedInt32Array()

	func _init(start: Vector2i, cells: int, width: int) -> void:
		_tile = start
		_distances.resize(cells)
		_distances.fill(-1)
		_distances[start.y * width + start.x] = 0

	## The tile the search ended on.
	func end() -> Vector2i:
		return _tile

	## Whether it ended on a tile of the door.
	func reached() -> bool:
		return _reached

	## How many tiles of walk `tile` is from the start, or -1 where the search did not reach it.
	func distance_at(tile: Vector2i, width: int) -> int:
		return _distances[tile.y * width + tile.x]

	## Records `tile` as reached `distance` tiles from the start.
	func reach(tile: Vector2i, distance: int, width: int) -> void:
		_distances[tile.y * width + tile.x] = distance

	## Ends the search on `tile`, a tile of the door where `at_the_door`.
	func end_on(tile: Vector2i, at_the_door: bool) -> void:
		_tile = tile
		_reached = at_the_door

## Floods from `start` over the ground the figure may stand on (without the carriageway where
## `off_the_road`), and ends on the first tile of `door` it reaches, or else the tile of the flood
## nearest the door's middle.
func _search(start: Vector2i, door: Rect2i, off_the_road: bool) -> Found:
	var size := _map.size_in_tiles()
	var found := Found.new(start, size.x * size.y, size.x)
	var middle := door.position + door.size / 2
	var nearest := absi(start.x - middle.x) + absi(start.y - middle.y)
	var queue: Array[Vector2i] = [start]
	var head := 0
	while head < queue.size():
		var tile := queue[head]
		head += 1
		if door.has_point(tile):
			found.end_on(tile, true)
			return found
		var here := found.distance_at(tile, size.x)
		for step in _STEPS:
			var next := tile + step
			if not _map.in_bounds(next) or found.distance_at(next, size.x) >= 0:
				continue
			if not _map.passable(next, _mover):
				continue
			if off_the_road and _map.tile_at(next) == GameEnums.TileType.ROAD:
				continue
			found.reach(next, here + 1, size.x)
			queue.append(next)
			var apart := absi(next.x - middle.x) + absi(next.y - middle.y)
			if apart < nearest:
				nearest = apart
				found.end_on(next, false)
	return found

## The corners of the way from `start` (at world point `from`) to where `found` ended: traced back
## from the end, each step to a neighbor one tile nearer the start, keeping the heading it has where
## that is one of them.
func _trace(from: Vector2, start: Vector2i, found: Found) -> PackedVector2Array:
	var width := _map.size_in_tiles().x
	var backwards: Array[Vector2i] = [found.end()]
	var at := found.end()
	var heading := Vector2i.ZERO
	while at != start:
		var here := found.distance_at(at, width)
		var next := Vector2i.ZERO
		if heading != Vector2i.ZERO and _is_nearer(found, at + heading, here, width):
			next = heading
		else:
			for step in _STEPS:
				if _is_nearer(found, at + step, here, width):
					next = step
					break
		if next == Vector2i.ZERO:
			break
		heading = next
		at += next
		backwards.append(at)
	var corners := PackedVector2Array([from])
	for k in range(backwards.size() - 2, -1, -1):
		var tile := backwards[k]
		var turns := k > 0 and (backwards[k - 1] - tile) != (tile - backwards[k + 1])
		if k == 0 or turns:
			corners.append(_map.tile_to_world(tile))
	return corners

func _is_nearer(found: Found, tile: Vector2i, than: int, width: int) -> bool:
	return _map.in_bounds(tile) and found.distance_at(tile, width) == than - 1
