class_name ClearGround
extends RefCounted
## The tiles today has put nothing on that stops a crowd body, answered for a whole look-ahead in
## one call: what `LaneMover._look_ahead()` asks of every tile it scans, and what almost every tile of
## almost every street answers the same way for every agent.
##
## **It is the half of `cannot_go_on()` that does not depend on who asks.** A tile is clear to a
## kind when the ground is street, today's closures hold nothing on it, no hold lies on its street
## segment, and the layers that stop that kind (a walker: the soft seals, every body and the sidewalk
## lanes a body leaves her too narrow a strip on; a car: the lanes the bodies shut along its own axis,
## and carriageway a car may drive) hold nothing on it. For such a tile
## `WalkerStrategy.cannot_go_on()` and `CarStrategy.cannot_go_on()` answer false for every agent
## whatever its lane or its door, so a scan that meets one need not ask the kind. A tile that is not
## clear is not answered here: the scan asks the kind, which knows the segment's door, a footway's
## other lane and the spine's tunnel.
##
## **Answered lazily and kept until the day's record moves**, as `CrowdPockets` keeps its flood: a
## tile is worked out the first time anybody asks and stays until `refresh()` finds the day's holds,
## closures or soft seals (`WorldMap.day_record_version()`) or the ground under the bodies
## (`WorldMap.obstruction_version()`) changed, which forgets every tile. `Crowd` refreshes it once a
## tick, beside the pockets, so a body stood down under a crowd that is already walking reaches its
## scans on the next tick, as it reaches the pockets. **Only a write that moves one of the two
## versions is seen**: every writer of the day's records bumps `day_record_version()` (a new day's
## `CityMap.repaint()` included), and the posts, the street kinds, the stretch and the map's size are
## fixed while a crowd steps.

## A walker may be on the tile.
const WALKER := 1
## A car travelling a vertical corridor may be on the tile.
const CAR_VERTICAL := 2
## A car travelling a horizontal corridor may be on the tile.
const CAR_HORIZONTAL := 4
## Set on a tile that has been worked out, so that a tile clear to nobody is told from one not yet asked.
const _KNOWN := 128

## The layers that stop a walker, a car, and both first.
var _closed_today := Mover.of(Mover.CLOSED)
var _walker_today := Mover.of(Mover.CLOSED | Mover.SOFT_SEALS | Mover.BODIES | Mover.WALKER_LANES)
var _car_up_today := Mover.in_a_lane(true, Mover.CLOSED)
var _car_across_today := Mover.in_a_lane(false, Mover.CLOSED)

## The map whose tiles are answered; null before the first `refresh()`.
var _map: CityMap = null
## Per tile, indexed `y * size.x + x`: 0 for a tile not asked since the record last moved, else
## `_KNOWN` with the kinds the tile is clear to.
var _bits := PackedByteArray()
var _size := Vector2i.ZERO
## The two versions the tiles above were worked out from; `-1` is "never", which no version is.
var _built_from_the_day := -1
var _built_from_the_bodies := -1

## Forgets every tile if the day's record or the ground under the bodies has moved since they were
## worked out, and does nothing at all otherwise: two integer comparisons on every tick but a few.
func refresh(map: CityMap) -> void:
	if map == null:
		return
	if map == _map and map.day_record_version() == _built_from_the_day \
			and map.obstruction_version() == _built_from_the_bodies:
		return
	_map = map
	_built_from_the_day = map.day_record_version()
	_built_from_the_bodies = map.obstruction_version()
	_size = map.size_in_tiles()
	_bits.resize(_size.x * _size.y)
	_bits.fill(0)

## How many tiles from `from` along `step`, up to `limit`, are clear to `kind` one after the other,
## `from` itself not counted: the scan's first `run` tiles need no question asked of its kind. Zero
## for no kind (0), for a tile off the map, and before the first `refresh()`.
func clear_run(kind: int, from: Vector2i, step: Vector2i, limit: int) -> int:
	if _map == null:
		return 0
	var at := from
	for i in limit:
		at += step
		if at.x < 0 or at.y < 0 or at.x >= _size.x or at.y >= _size.y:
			return i
		var index := at.y * _size.x + at.x
		var bits := _bits[index]
		if bits == 0:
			bits = _work_out(index, at)
		if bits & kind == 0:
			return i
	return limit

## Works out which kinds a tile is clear to and keeps the answer.
func _work_out(index: int, tile: Vector2i) -> int:
	var bits := _KNOWN
	if _is_street_nothing_lies_on(tile):
		if _map.passable(tile, _walker_today):
			bits |= WALKER
		if _map.passable(tile, _car_up_today) and _map.is_driveable_at(true, tile):
			bits |= CAR_VERTICAL
		if _map.passable(tile, _car_across_today) and _map.is_driveable_at(false, tile):
			bits |= CAR_HORIZONTAL
	_bits[index] = bits
	return bits

## Whether `tile` is street ground on the map, not the void round a stretch, with no closure on it
## and no hold on its street segment: what is asked of a tile before its kind's own layers.
func _is_street_nothing_lies_on(tile: Vector2i) -> bool:
	return _map.in_bounds(tile) and not _map.is_cut_off(tile) and _map.is_street(tile) \
			and _map.passable(tile, _closed_today) and not _map.is_held_at(tile)
