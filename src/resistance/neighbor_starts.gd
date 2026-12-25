class_name NeighborStarts
extends RefCounted
## **The starts day 10's neighbor may be drawn from**: the sidewalk tiles whose walk home is within
## a band of the walk asked for (`field`, `CityMap.walk_field()`), off her screen
## (`SpawnSiting.Rule.DRAWING_OFF_THE_VIEW`, over all that is drawn of the neighbor) and on ground a
## contact may stand on (`SpawnSiting.CONTACT_GROUND`). The draw takes the n-th tile offered, so the
## tiles are listed in `CityMap.tiles_of_type()`'s order and the same day offers the same tiles.
##
## **The ground is asked in its two halves.** `LEGAL_GROUND` (on the map, passable to the city as
## built with its posts and closures, off held streets, off the home block, off a walled alley) is
## fixed at the dawn, so `prime()` asks it of the band the dawn's field offers and keeps each answer
## for the day (`forget()` ends it); the tick that reads the mark then asks it of a tile only where
## the day's draws moved the band. **The kept answers stand while the map's day record is the one
## they were asked under** (`WorldMap.day_record_version()`: a closure or a held street added during
## the walk changes it), and a start asked after it changed is asked of the rules afresh. `OPEN_TO_IT` (no body or soft seal stands on the tile, asked as `SpawnSiting.is_open_where_legal()` asks it of a tile that is legal ground) is the
## day's draws' to change, so it is asked of every tile in the band at the start's own tick.
##
## **The band is tested over the field's own array**, one read a sidewalk tile, and everything else
## is asked only of the tiles that pass it.

## What a tile's kept answer of `LEGAL_GROUND` is.
const _UNKNOWN := 0
const _LEGAL := 1
const _NOT_LEGAL := 2

var _map: CityMap
var _siting: SpawnSiting
## How far either side of the walk asked for a start's own walk may be, in tiles.
var _band: int
## How far from her a start has to be, in px.
var _clear_of_her: float
var _width: int
## A tile's flat index (`y * width + x`) -> whether `LEGAL_GROUND` holds there, once `prime()` has
## asked; empty before, when every tile is asked afresh.
var _legal := PackedByteArray()
## The map's `day_record_version()` the kept answers were asked under, or -1 before `prime()` and
## after `forget()`, when nothing is kept.
var _primed_under := -1

## `map` is the city, `siting` the rules a start is held to, `band` the tiles of walk either side of
## the walk asked for a start may be, `clear_of_her` how far from her it has to be.
func _init(map: CityMap, siting: SpawnSiting, band: int, clear_of_her: float) -> void:
	_map = map
	_siting = siting
	_band = band
	_clear_of_her = clear_of_her
	_width = map.size_in_tiles().x

## **Asks the day-fixed half of the ground of every tile the band of `field` offers**, ahead of the
## tick that draws the start: at the dawn, where the work is part of a load and not a frame of the
## walk. `ground` is `SpawnSiting.ask_of_ground()`. Places nothing and rolls nothing.
func prime(field: PackedInt32Array, wanted: int, ground: SpawnSiting.Ask) -> void:
	_keep_afresh()
	for tile: Vector2i in _map.tiles_of_type(GameEnums.TileType.SIDEWALK):
		var walk := field[tile.y * _width + tile.x]
		if walk >= 0 and absi(walk - wanted) <= _band:
			_is_legal(tile, ground)

## Drops what `prime()` kept: the next day's ground is its own.
func forget() -> void:
	_legal = PackedByteArray()
	_primed_under = -1

## **Every tile the draw chooses among**, in `CityMap.tiles_of_type()`'s order: a sidewalk tile
## whose walk over `field` is within the band of `wanted`, at least `clear_of_her` px from `her`
## (`Vector2.INF` for no one) with nothing drawn there in her view, and on ground a contact may stand on
## (`ground`, `SpawnSiting.ask_of_ground()` of what the neighbor draws).
func offered(field: PackedInt32Array, wanted: int, ground: SpawnSiting.Ask,
		her: Vector2) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for tile: Vector2i in _map.tiles_of_type(GameEnums.TileType.SIDEWALK):
		var walk := field[tile.y * _width + tile.x]
		if walk < 0 or absi(walk - wanted) > _band:
			continue
		if _is_clear_of(tile, her, ground) and _stands_on(tile, ground):
			found.append(tile)
	return found

## Whether `tile` is one `offered()` lists.
func is_offered(field: PackedInt32Array, wanted: int, tile: Vector2i, ground: SpawnSiting.Ask,
		her: Vector2) -> bool:
	var walk := _map.distance_at(field, tile)
	if walk < 0 or absi(walk - wanted) > _band:
		return false
	return _is_clear_of(tile, her, ground) and _stands_on(tile, ground)

func _is_clear_of(tile: Vector2i, her: Vector2, ground: SpawnSiting.Ask) -> bool:
	if her == Vector2.INF:
		return true
	var at := _map.tile_to_world(tile)
	return at.distance_to(her) >= _clear_of_her \
			and _siting.allows(SpawnSiting.Rule.DRAWING_OFF_THE_VIEW, ground, at)

## `SpawnSiting.CONTACT_GROUND`: legal ground, then open to the mover.
func _stands_on(tile: Vector2i, ground: SpawnSiting.Ask) -> bool:
	return _is_legal(tile, ground) and _siting.is_open_where_legal(ground, tile)

## Starts keeping answers under the day record as it stands, none asked yet.
func _keep_afresh() -> void:
	_primed_under = _map.day_record_version()
	_legal = PackedByteArray()
	_legal.resize(_width * _map.size_in_tiles().y)

func _is_legal(tile: Vector2i, ground: SpawnSiting.Ask) -> bool:
	if _primed_under < 0:
		return _siting.allows(SpawnSiting.Rule.LEGAL_GROUND, ground, _map.tile_to_world(tile))
	if _primed_under != _map.day_record_version():
		_keep_afresh()
	var at := tile.y * _width + tile.x
	if _legal[at] == _UNKNOWN:
		_legal[at] = _LEGAL if _siting.allows(SpawnSiting.Rule.LEGAL_GROUND, ground,
				_map.tile_to_world(tile)) else _NOT_LEGAL
	return _legal[at] == _LEGAL
