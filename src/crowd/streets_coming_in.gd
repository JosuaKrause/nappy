class_name StreetsComingIn
extends RefCounted
## **The walkers the crowd's box owes the streets it comes to when it travels faster than anybody walks**:
## day 1's opening shot (`OpeningShot`), whose camera crosses the city in seconds. In play the box keeps
## pace with her, so a walker who leaves it re-enters at its edge and walks into the picture; a box that
## outruns its walkers would leave all of them on its edges, the streets in the picture empty as it travels
## and full of everybody at once where it stops.
##
## So while the shot runs the walkers belong to the ground: each piece of street gets its people the
## moment the box first covers it, which is far outside the view (`Tuning.CROWD_FIELD_RADIUS`), as many as
## a morning puts on a piece that long (`Crowd.start_day()`: half the crowd on each axis, a street's share
## by how busy it is, evenly along the part of it that is street and not a park's) with the box round that
## piece, as it will be when the view is there; and it keeps them until the box has left it. Asked once a tick, after
## the box has moved (`owed()`); the crowd seats a walker on each stretch it answers.

## A piece of one street one walker is owed on: the corridor's axis and index, and the px along it.
class Stretch extends RefCounted:
	var _vertical: bool
	var _corridor: int
	var _along: Vector2

	func _init(vertical: bool, corridor: int, along: Vector2) -> void:
		_vertical = vertical
		_corridor = corridor
		_along = along

	func is_vertical() -> bool:
		return _vertical

	func corridor() -> int:
		return _corridor

	func along() -> Vector2:
		return _along

var _map: CityMap
var _field: CrowdField
var _walkers: int
var _rng: RandomNumberGenerator
## The corridors and the px along them the box covered when it was last asked about, by axis
## (`int(vertical)`).
var _corridors: Array[Vector2i] = [Vector2i.ZERO, Vector2i.ZERO]
var _bounds: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
## How busy each corridor is to walkers, worked out once: `Vector2i(int(vertical), corridor)` to weight.
var _weights: Dictionary[Vector2i, float] = {}
## How many tiles of each corridor are open street before each tile along it, keyed as `_weights`.
var _open: Dictionary[Vector2i, PackedInt32Array] = {}

## The streets that come into `field`'s box from where it stands now, for a crowd of `walkers`.
func _init(map: CityMap, field: CrowdField, walkers: int, rng: RandomNumberGenerator) -> void:
	_map = map
	_field = field
	_walkers = walkers
	_rng = rng
	for vertical: bool in [false, true]:
		_corridors[int(vertical)] = _field.corridor_range(vertical)
		_bounds[int(vertical)] = _field.along_bounds(vertical)

## One stretch for each walker owed to the ground the box has come to since the last ask.
func owed() -> Array[Stretch]:
	var found: Array[Stretch] = []
	for vertical: bool in [false, true]:
		var axis := int(vertical)
		var had := _corridors[axis]
		var covered := _bounds[axis]
		var corridors := _field.corridor_range(vertical)
		var bounds := _field.along_bounds(vertical)
		_corridors[axis] = corridors
		_bounds[axis] = bounds
		if bounds.y <= bounds.x:
			continue
		for corridor in range(corridors.x, corridors.y + 1):
			if corridor < had.x or corridor > had.y:
				_owe(found, vertical, corridor, bounds)
				continue
			_owe(found, vertical, corridor, Vector2(bounds.x, minf(bounds.y, covered.x)))
			_owe(found, vertical, corridor, Vector2(maxf(bounds.x, covered.y), bounds.y))
	return found

## The seed of a walker made for one of them.
func roll_a_seed() -> int:
	return _rng.randi()

## The walkers of one new piece of street: the whole ones, and one more as often as the rest of the sum says.
func _owe(found: Array[Stretch], vertical: bool, corridor: int, along: Vector2) -> void:
	if along.y <= along.x:
		return
	var count := _walkers_a_tile(vertical, corridor, (along.x + along.y) * 0.5) \
			* _open_tiles(vertical, corridor, along)
	for _walker in floori(count) + int(_rng.randf() < fmod(count, 1.0)):
		found.append(Stretch.new(vertical, corridor, along))

## How many walkers a morning puts on each open tile of a corridor with the box centred on it at `around`.
func _walkers_a_tile(vertical: bool, corridor: int, around: float) -> float:
	var reach := Vector2(-1.0, 1.0) * _field.half_extent()
	var open := _open_tiles(vertical, corridor, reach + Vector2.ONE * around)
	if open <= 0.0:
		return 0.0
	var across := reach + Vector2.ONE * _map.lattice().streets(vertical).middle_px(corridor)
	var streets := _field.streets_between(vertical, across.x, across.y)
	var busy := 0.0
	for other in range(streets.x, streets.y + 1):
		busy += _busyness(vertical, other)
	return 0.5 * float(_walkers) * _busyness(vertical, corridor) / busy / open

## How many tiles of a corridor between two px along it have ground a walker may be placed on across them
## (`WalkerStrategy.may_be_placed_on()`: a sidewalk or a precinct's paving, no road and no park), the ends'
## tiles by the part of each.
func _open_tiles(vertical: bool, corridor: int, along: Vector2) -> float:
	var key := Vector2i(int(vertical), corridor)
	if not _open.has(key):
		_open[key] = _count_the_open_tiles(vertical, corridor)
	return _open_before(_open[key], vertical, along.y) - _open_before(_open[key], vertical, along.x)

func _open_before(open: PackedInt32Array, vertical: bool, along: float) -> float:
	var crossing := _map.lattice().cross_streets(vertical)
	var tile := clampi(crossing.coordinate_at(along), 0, open.size() - 2)
	var from := crossing.px_of(tile)
	var part := clampf((along - from) / (crossing.px_of(tile + 1) - from), 0.0, 1.0)
	return float(open[tile]) + part * float(open[tile + 1] - open[tile])

func _count_the_open_tiles(vertical: bool, corridor: int) -> PackedInt32Array:
	var open := PackedInt32Array([0])
	var from := _map.lattice().streets(vertical).start_of(corridor)
	var size := _map.size_in_tiles()
	for tile in (size.y if vertical else size.x):
		var street := false
		for lane in CrowdLanes.walkable_offsets(_map, vertical, corridor, tile):
			var at := Vector2i(from + lane, tile) if vertical else Vector2i(tile, from + lane)
			street = street or (_map.is_street(at) and _map.tile_at(at) != GameEnums.TileType.ROAD)
		open.append(open[tile] + int(street))
	return open

func _busyness(vertical: bool, corridor: int) -> float:
	var key := Vector2i(int(vertical), corridor)
	if not _weights.has(key):
		_weights[key] = CrowdLanes.busyness_for(_map, vertical, corridor, false)
	return _weights[key]
