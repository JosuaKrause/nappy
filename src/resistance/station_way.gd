class_name StationWay
extends WayIn
## **The walkers' way to the power station's front door** (`CityMap.power_station_door_tiles()`),
## over the ground as it stands: the tiles a figure on foot may stand on today (`CityMap.passable()`:
## closures, seals and bodies shut ground to it as they shut it to her, blocks are never walked),
## weighted so that **the carriageway costs `ROAD_COST` a tile and every other walkable tile one**.
## A way keeps to sidewalks, crossings and open ground and takes a carriageway tile only where no
## way round it costs less than that, so a street with no crossing is crossed at its fewest tiles
## rather than walked down. A figure on the carriageway is a figure the crowd's cars give way to
## (between the crowd and an event figure only the crowd moves: **crowd-traffic**), so the cost is
## also what keeps him from holding traffic.
##
## **Two kinds of search, because two things are asked.**
## - **The dawn's field** (`lay_the_way()`): one weighted flood from the door's ground over the whole
##   map, a bucket queue (Dial's), made when the day is laid out, before the clock runs. It gives the
##   first way and, kept, **what every re-plan is guided by**.
## - **A re-plan** (`way_from()`): an A* from where the figure stands to the door, guided by that
##   field (`_cost_to_go()`, a lower bound while ground is only ever shut), so it spends its search
##   round the piece that shut and little elsewhere, and **at most `REPLAN_EXPANSIONS` tiles**
##   whatever the ground: where it does not find a way in that many, it gives none, and the figure
##   ends its route as a route cut short does. No ask floods the map mid-play.
##
## A way is long straight runs, not a staircase: it is traced down the field keeping its heading
## wherever that is a step nearer the door (`_descend()`), and given as the corners of it.
##
## **Where no way reaches the door** the first way ends on the tile the flood from the figure came
## nearest the door's middle (`reaches_the_door()` is then false), so it walks as far as the ground
## goes.

## What a carriageway tile costs to walk, against one for any other walkable tile.
const ROAD_COST := 24
## The most tiles one re-plan may take off the queue: more than the longest detour round a street that shut takes
## on the cities `tests/test_resistance_neighbor_walks.gd` walks, bounded so a ground with no way out never costs
## a frame more than this. A longer way round can still be missed (`tests/probes/leafy_osprey_neighbor_gives_up.gd`).
const REPLAN_EXPANSIONS := 600

const _STEPS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
const _UNREACHED := -1
## How a tile's passability is kept while a flood asks it more than once.
const _UNKNOWN := 0
const _OPEN := 1
const _SHUT := 2

var _map: CityMap
var _mover: Mover
var _width := 0
## The dawn's field: the cost of walking from each tile to the door's ground, entering each tile on
## the way at its cost (`_cost_of()`), or `_UNREACHED`. Empty before `lay_the_way()`.
var _field := PackedInt32Array()
var _reaches := false

## A way over `map` for `mover`, what the figure that asks walks as (`EventInstance.mover_for()`).
func _init(map: CityMap, mover: Mover) -> void:
	_map = map
	_mover = mover
	_width = map.size_in_tiles().x

## **Makes the dawn's field and lays the first way from `from`**: the corners of it from `from` on,
## to the door, or as far toward it as the ground goes. Empty where the city has no station or `from`
## is already on the door's ground.
func lay_the_way(from: Vector2) -> PackedVector2Array:
	_reaches = false
	if not _map.has_power_station():
		return PackedVector2Array()
	var door := _map.power_station_door_tiles()
	var start := _map.world_to_tile(from)
	_field = _flood(_map.rect_tiles(door))
	if door.has_point(start):
		_reaches = true
		return PackedVector2Array()
	var tiles: Array[Vector2i] = []
	if _field[_index(start)] != _UNREACHED:
		_reaches = true
		tiles = _descend(_field, start)
	else:
		tiles = _toward_the_door(start, door)
	return _corners(from, tiles)

## Whether the way `lay_the_way()` laid reaches the door's ground.
func reaches_the_door() -> bool:
	return _reaches

## Overrides WayIn.is_at_the_door.
func is_at_the_door(at: Vector2) -> bool:
	return _map.has_power_station() and _map.power_station_door_tiles().has_point(_map.world_to_tile(at))

## Overrides WayIn.into_the_door.
##
## The doorway is the edge of the building's tile beside the door's pavement: the door is in the
## building's front, so a figure on the pavement steps half of its tile, along the way the building lies, toward it.
func into_the_door(at: Vector2) -> Vector2:
	var tile := _map.world_to_tile(at)
	for step in _STEPS:
		if _map.in_bounds(tile + step) and _map.tile_at(tile + step) == GameEnums.TileType.BUILDING:
			return _map.tile_to_world(tile) + Vector2(step) * _map.grid().size_of(tile) * 0.5
	return Vector2.INF

## Overrides WayIn.way_from.
##
## An A* from the tile `from` stands on, over the ground as it is now, to a tile of the door's
## ground, guided by the dawn's field; at most `REPLAN_EXPANSIONS` tiles are taken off its queue.
func way_from(from: Vector2) -> PackedVector2Array:
	if _field.is_empty() or not _map.has_power_station():
		return PackedVector2Array()
	var door := _map.power_station_door_tiles()
	var start := _map.world_to_tile(from)
	if door.has_point(start) or _field[_index(start)] == _UNREACHED:
		return PackedVector2Array()
	var cost: Dictionary[int, int] = {_index(start): 0}
	var came: Dictionary[int, int] = {}
	var heap := _Heap.new()
	heap.push(_cost_to_go(start), _index(start))
	var expanded := 0
	while not heap.is_empty() and expanded < REPLAN_EXPANSIONS:
		var at := heap.pop()
		var tile := _tile_of(at)
		if door.has_point(tile):
			return _corners(from, _chain(came, at, _index(start)))
		expanded += 1
		for step in _STEPS:
			var next := tile + step
			if not _map.in_bounds(next) or _field[_index(next)] == _UNREACHED:
				continue
			if not _map.passable(next, _mover):
				continue
			var through := cost[at] + _cost_of(next)
			var known: int = cost.get(_index(next), -1)
			if known != -1 and known <= through:
				continue
			cost[_index(next)] = through
			came[_index(next)] = at
			heap.push(through + _cost_to_go(next), _index(next))
	return PackedVector2Array()

## What it costs to walk from `tile` to the door's ground over the ground the dawn saw, which only
## ever loses ground: a lower bound on what it costs now.
func _cost_to_go(tile: Vector2i) -> int:
	return maxi(0, _field[_index(tile)] - _cost_of(tile))

func _cost_of(tile: Vector2i) -> int:
	return ROAD_COST if _map.tile_at(tile) == GameEnums.TileType.ROAD else 1

func _index(tile: Vector2i) -> int:
	return tile.y * _width + tile.x

func _tile_of(index: int) -> Vector2i:
	return Vector2i(index % _width, floori(float(index) / float(_width)))

## **A weighted flood from `sources`** (Dial's: a ring of buckets, one a distance, since no step costs
## more than `ROAD_COST`) over the tiles the figure may stand on: the cost of walking from each to
## a source, entering every tile on the way at its cost.
func _flood(sources: Array[Vector2i]) -> PackedInt32Array:
	var size := _map.size_in_tiles()
	var field := PackedInt32Array()
	field.resize(size.x * size.y)
	field.fill(_UNREACHED)
	var open := PackedByteArray()
	open.resize(size.x * size.y)
	var done := PackedByteArray()
	done.resize(size.x * size.y)
	var buckets: Array[PackedInt32Array] = []
	for k in ROAD_COST + 1:
		buckets.append(PackedInt32Array())
	var pending := 0
	for tile in sources:
		if _map.in_bounds(tile) and _map.passable(tile, _mover):
			field[_index(tile)] = 0
			buckets[0].append(_index(tile))
			pending += 1
	var distance := 0
	while pending > 0:
		var bucket := buckets[distance % buckets.size()]
		buckets[distance % buckets.size()] = PackedInt32Array()
		for at in bucket:
			pending -= 1
			if done[at] == 1 or field[at] != distance:
				continue
			done[at] = 1
			var tile := _tile_of(at)
			for step in _STEPS:
				var next := tile + step
				if not _map.in_bounds(next):
					continue
				var index := _index(next)
				if done[index] == 1:
					continue
				if open[index] == _UNKNOWN:
					open[index] = _OPEN if _map.passable(next, _mover) else _SHUT
				if open[index] == _SHUT:
					continue
				var through := distance + _cost_of(next)
				if field[index] == _UNREACHED or through < field[index]:
					field[index] = through
					buckets[through % buckets.size()].append(index)
					pending += 1
		distance += 1
	return field

## The tiles from `from` (not included) down `field` to its source, each step to a neighbor that
## is the one it was reached from, keeping its heading where that is one.
func _descend(field: PackedInt32Array, from: Vector2i) -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	var at := from
	var heading := Vector2i.ZERO
	while field[_index(at)] > 0:
		var wanted := field[_index(at)] - _cost_of(at)
		var next := Vector2i.ZERO
		if heading != Vector2i.ZERO and _is_at(field, at + heading, wanted):
			next = heading
		else:
			for step in _STEPS:
				if _is_at(field, at + step, wanted):
					next = step
					break
		if next == Vector2i.ZERO:
			break
		heading = next
		at += next
		tiles.append(at)
	return tiles

func _is_at(field: PackedInt32Array, tile: Vector2i, cost: int) -> bool:
	return _map.in_bounds(tile) and field[_index(tile)] == cost

## The way as far toward the door as the ground goes, for a door the flood from it does not reach: a
## flood from `start`, ending on the tile nearest the door's middle, walked back to `start`.
func _toward_the_door(start: Vector2i, door: Rect2i) -> Array[Vector2i]:
	var forward := _flood([start])
	var middle := door.position + door.size / 2
	var best := start
	var nearest := absi(start.x - middle.x) + absi(start.y - middle.y)
	for index in forward.size():
		if forward[index] == _UNREACHED:
			continue
		var tile := _tile_of(index)
		var apart := absi(tile.x - middle.x) + absi(tile.y - middle.y)
		if apart < nearest or (apart == nearest and forward[index] < forward[_index(best)]):
			nearest = apart
			best = tile
	var backwards := _descend(forward, best)
	var tiles: Array[Vector2i] = []
	if best != start:
		tiles.append(best)
	for k in backwards.size():
		tiles.append(backwards[k])
	tiles.reverse()
	if not tiles.is_empty() and tiles[0] == start:
		tiles.remove_at(0)
	return tiles

## The tiles from after `start` to `end`, read back down `came`.
func _chain(came: Dictionary[int, int], end: int, start: int) -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	var at := end
	while at != start:
		tiles.append(_tile_of(at))
		at = came[at]
	tiles.reverse()
	return tiles

## `from` and the corners of the way through `tiles` (the tiles after the one `from` stands on):
## a point where the way turns and where it ends.
func _corners(from: Vector2, tiles: Array[Vector2i]) -> PackedVector2Array:
	var corners := PackedVector2Array([from])
	var before := _map.world_to_tile(from)
	for k in tiles.size():
		var tile := tiles[k]
		var heading := tile - (tiles[k - 1] if k > 0 else before)
		var turns := k + 1 < tiles.size() and tiles[k + 1] - tile != heading
		if k + 1 == tiles.size() or turns:
			corners.append(_map.tile_to_world(tile))
	return corners

## A binary min-heap of tile indices by priority, for `way_from()`.
class _Heap:
	extends RefCounted
	var _priorities := PackedInt32Array()
	var _items := PackedInt32Array()

	func is_empty() -> bool:
		return _items.is_empty()

	func push(priority: int, item: int) -> void:
		_priorities.append(priority)
		_items.append(item)
		var at := _items.size() - 1
		while at > 0:
			var parent := (at - 1) >> 1
			if _priorities[parent] <= _priorities[at]:
				break
			_swap(at, parent)
			at = parent

	func pop() -> int:
		var top := _items[0]
		var last := _items.size() - 1
		_priorities[0] = _priorities[last]
		_items[0] = _items[last]
		_priorities.resize(last)
		_items.resize(last)
		var at := 0
		while true:
			var left := at * 2 + 1
			var smallest := at
			if left < last and _priorities[left] < _priorities[smallest]:
				smallest = left
			if left + 1 < last and _priorities[left + 1] < _priorities[smallest]:
				smallest = left + 1
			if smallest == at:
				break
			_swap(at, smallest)
			at = smallest
		return top

	func _swap(a: int, b: int) -> void:
		var priority := _priorities[a]
		_priorities[a] = _priorities[b]
		_priorities[b] = priority
		var item := _items[a]
		_items[a] = _items[b]
		_items[b] = item
