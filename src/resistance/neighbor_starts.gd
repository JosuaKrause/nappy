class_name NeighborStarts
extends RefCounted
## **The starts day 10's neighbor may be drawn from**: the sidewalk tiles whose walk home is within
## a band of the walk asked for (`field`, `CityMap.walk_field()`), off her screen and on ground a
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

## How far either side of `clear_of_her` a tile's centre may lie for its distance to be decided by
## squares: a pixel, far more than the rounding of a distance in single precision at the size of a map.
const _EDGE := 1.0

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
## Every sidewalk tile, in `CityMap.tiles_of_type()`'s order (the map's own list, kept for as long as the map
## keeps it), and the flat index of each (`y * width + x`): what `offered()` finds the band over
## without making a tile of the ones it leaves out, and the centre of each, so the distance from her
## of most tiles is decided without a call.
var _sidewalk_tiles: Array[Vector2i] = []
var _sidewalk_cells := PackedInt32Array()
## The world point of the centre of each of `_sidewalk_tiles`.
var _sidewalk_centres := PackedVector2Array()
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
## walk. `ground` is `SpawnSiting.ask_of_ground()`. It lists the sidewalk the start is offered over
## (`offered()`) as well. Places nothing and rolls nothing.
func prime(field: PackedInt32Array, wanted: int, ground: SpawnSiting.Ask) -> void:
	_list_the_sidewalk()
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
## (`Vector2.INF` for no one) and on ground a contact may stand on (`ground`).
func offered(field: PackedInt32Array, wanted: int, ground: SpawnSiting.Ask,
		her: Vector2) -> Array[Vector2i]:
	_list_the_sidewalk()
	var nearest := wanted - _band
	var farthest := wanted + _band
	var kept := _keeps_answers()
	var anywhere := her == Vector2.INF
	var within := maxf(_clear_of_her - _EDGE, 0.0)
	var beyond := _clear_of_her + _EDGE
	var within_squared := within * within
	var beyond_squared := beyond * beyond
	var standing: Array[Vector2i] = []
	for index in _sidewalk_cells.size():
		var cell := _sidewalk_cells[index]
		var walk := field[cell]
		if walk < 0 or walk < nearest or walk > farthest:
			continue
		# A centre well inside or outside the distance is decided by its square; one within `_EDGE`
		# of it is asked as `_is_clear_of()` asks, so the answer is the one that gives.
		if not anywhere:
			var squared := _sidewalk_centres[index].distance_squared_to(her)
			if squared < within_squared:
				continue
			if squared < beyond_squared and not _is_clear_of(_sidewalk_tiles[index], her):
				continue
		var legal := _legal[cell] if kept else _UNKNOWN
		if legal == _NOT_LEGAL or (legal == _UNKNOWN \
				and not _is_legal_under(kept, _sidewalk_tiles[index], ground)):
			continue
		standing.append(_sidewalk_tiles[index])
	return _siting.open_where_legal(ground, standing)

## Whether `tile` is one `offered()` lists.
func is_offered(field: PackedInt32Array, wanted: int, tile: Vector2i, ground: SpawnSiting.Ask,
		her: Vector2) -> bool:
	var walk := _map.distance_at(field, tile)
	if walk < 0 or absi(walk - wanted) > _band:
		return false
	return _is_clear_of(tile, her) and _stands_on(tile, ground)

func _is_clear_of(tile: Vector2i, her: Vector2) -> bool:
	return her == Vector2.INF or _map.tile_to_world(tile).distance_to(her) >= _clear_of_her

## `SpawnSiting.CONTACT_GROUND`: legal ground, then open to the mover.
func _stands_on(tile: Vector2i, ground: SpawnSiting.Ask) -> bool:
	return _is_legal(tile, ground) and _siting.is_open_where_legal(ground, tile)

## Starts keeping answers under the day record as it stands, none asked yet.
func _keep_afresh() -> void:
	_primed_under = _map.day_record_version()
	_legal = PackedByteArray()
	_legal.resize(_width * _map.size_in_tiles().y)

func _is_legal(tile: Vector2i, ground: SpawnSiting.Ask) -> bool:
	return _is_legal_under(_keeps_answers(), tile, ground)

## Lists the map's sidewalk tiles and their flat indices, unless that is done for the list the map
## holds now (a repaint makes the map's list again).
func _list_the_sidewalk() -> void:
	var sidewalk := _map.tiles_of_type(GameEnums.TileType.SIDEWALK)
	if is_same(sidewalk, _sidewalk_tiles):
		return
	_sidewalk_tiles = sidewalk
	_sidewalk_cells.resize(_sidewalk_tiles.size())
	_sidewalk_centres.resize(_sidewalk_tiles.size())
	for index in _sidewalk_tiles.size():
		var tile := _sidewalk_tiles[index]
		_sidewalk_cells[index] = tile.y * _width + tile.x
		_sidewalk_centres[index] = _map.tile_to_world(tile)

## **Whether answers are kept** (`prime()` asked, and `forget()` has not ended it), under the day
## record as it stands: a record written since `prime()` has the kept answers dropped first, so a
## caller that asks of many tiles asks this once.
func _keeps_answers() -> bool:
	if _primed_under < 0:
		return false
	if _primed_under != _map.day_record_version():
		_keep_afresh()
	return true

## `LEGAL_GROUND` of `tile`: the kept answer where `kept` (`_keeps_answers()`), asked afresh where not.
func _is_legal_under(kept: bool, tile: Vector2i, ground: SpawnSiting.Ask) -> bool:
	if not kept:
		return _siting.allows(SpawnSiting.Rule.LEGAL_GROUND, ground, _map.tile_to_world(tile))
	var at := tile.y * _width + tile.x
	if _legal[at] == _UNKNOWN:
		_legal[at] = _LEGAL if _siting.allows(SpawnSiting.Rule.LEGAL_GROUND, ground,
				_map.tile_to_world(tile)) else _NOT_LEGAL
	return _legal[at] == _LEGAL
