class_name GroundHome
extends RefCounted
## **The ground the walk home is worked out over** (`WayHome`), laid out for a sweep and kept up with the day. Shut to it
## is wherever an arrow that says "walk this way" would be wrong:
##
## - **every road tile off a crosswalk**, a junction's middle included, where her next thought would be that she
##   should not walk in the road (`UseZebraWatcher`);
## - the posts, and **every tile where something leaves her no room**, her own width counted: what the walk's reach
##   shuts (`DayReach.leaves_room()`: closures, soft seals and every planned body that blocks the way) and what stands
##   in a park (`ParkFurniture.solids()`);
## - **every row across a street where a barrier shuts it to her** (`ShutStreets.barred_rows()`): the rows the turn-back
##   thought sends her back from, asked of the same object. With the road shut a street with something on each sidewalk
##   has no way through as it is; the rows are what keeps a walk out of one shut by its noise, whose sidewalks are free,
##   and out of one that a body the reach does not know of has shut.
##
## **It is kept up a share at a time** (`catch_up()`, `look_again()`): the reach is told more as the walk's units draw,
## and a street is shut or opened by what comes and goes on it. Whether a walk is still open is asked of the day itself
## (`is_open()`) and not of what is laid, so an answer is never behind.

## How many newly shut tiles, and how many streets, are laid in one share of `catch_up()` or `look_again()`.
const _TILES_A_SHARE := 60
const _STREETS_A_SHARE := 4
## How far from what stands in a park the middle of a tile lies for the walk to go over it, in px: her own radius and
## some, since a park has the room, and she does not walk along the middles of its tiles.
const _CLEAR_IN_A_PARK := Tuning.PLAYER_BODY_RADIUS + 10.0

var _map: CityMap
var _streets: ShutStreets
var _reach: DayReach = null
var _width := 0
## How many of the tiles where the reach leaves her no room are laid.
var _laid := 0
## Every tile `WalkField.UNREACHED`, or `WalkField.BLOCKED` where it is shut; and the same without the barred rows, which
## a row's tiles are given back from when its barrier goes.
var _ground := PackedInt32Array()
var _without_rows := PackedInt32Array()
## The rows laid as shut, by their street's key, for the streets that have any.
var _rows := {}
## The streets still to be laid, and those with rows to look at again, each by a tile of it, by key.
var _to_lay := {}
var _to_look_at := {}
## What the streets' answers were for when the last look was begun.
var _looked_at := Vector2i(-1, -1)
## The tiles found open by `is_open()` and the day's state they were found in: a walk asked again a tile further on is
## read only where it is another.
var _found_open := {}
var _found_at := []

func _init(map: CityMap, streets: ShutStreets) -> void:
	_map = map
	_streets = streets

## Begins again over `reach`, nothing of it laid and every street to be asked, so that `ShutStreets` knows them all
## before she walks.
func begin(reach: DayReach) -> void:
	_reach = reach
	_width = _map.size_in_tiles().x
	_laid = 0
	_without_rows = _map.ground_for(Mover.of(Mover.POSTS))
	for tile in _map.tiles_of_type(GameEnums.TileType.ROAD):
		_without_rows[tile.y * _width + tile.x] = WalkField.BLOCKED
	for block in _map.calm_blocks_now():
		_shut_what_stands_in_the_park(block)
	_ground = _without_rows.duplicate()
	_rows = {}
	_to_lay = {}
	for street in _map.street_segments():
		_to_lay[street.key()] = street.tile_rect().position
	_to_look_at = {}
	_looked_at = _streets.version()
	_found_at = []

func _shut_what_stands_in_the_park(block: Vector2i) -> void:
	var layout := _map.layout_of(block)
	if layout == null or not layout.has_open_ground() \
			or _map.tile_at(layout.open_ground().position) != GameEnums.TileType.PARK:
		return
	for thing in _map.park_furniture(block).solids():
		for tile in ShutGround.rect(thing.foot()).tiles_within(_map.grid(), _CLEAR_IN_A_PARK):
			if _map.in_bounds(tile):
				_without_rows[tile.y * _width + tile.x] = WalkField.BLOCKED

## Which state of the day the answers of this ground are for: they are what they were while this is.
func version() -> Array:
	return [_reach, _reach.tight_count(), _streets.version()]

## The ground as it is laid, for a sweep to run over.
func laid_out() -> PackedInt32Array:
	return _ground

## Whether every tile of `walk` is open as the day stands now. A row it crosses that is not laid yet is laid by the next
## `catch_up()`.
func is_open(walk: Array[Vector2i]) -> bool:
	var now := version()
	if now != _found_at:
		_found_at = now
		_found_open = {}
	var street_ground := Rect2i()
	var barred: Array[Rect2i] = []
	for tile in walk:
		if _found_open.has(tile):
			continue
		if not _map.in_bounds(tile) or _without_rows[tile.y * _width + tile.x] == WalkField.BLOCKED \
				or not _reach.leaves_room(tile):
			return false
		if not street_ground.has_point(tile):
			var street := _map.street_network().segment_containing(tile)
			street_ground = street.tile_rect() if street != null else Rect2i(tile, Vector2i.ONE)
			barred = _streets.barred_rows(tile)
		for row in barred:
			if row.has_point(tile):
				_note(tile)
				return false
		_found_open[tile] = true
	return true

## Whether `tile` is in a row where a barrier shuts its street now.
func is_barred(tile: Vector2i) -> bool:
	return _streets.barred_rows(tile).any(func(row: Rect2i) -> bool: return row.has_point(tile))

## Whether the reach has shut more than is laid, or a street is known to need laying.
func is_behind() -> bool:
	return _laid < _reach.tight_count() or not _to_lay.is_empty()

## Lays a share of what is shut and not laid yet, the streets it stands on after it.
func catch_up() -> void:
	if _laid < _reach.tight_count():
		var more := _reach.tight_after(_laid, _TILES_A_SHARE)
		_laid += more.size()
		var noted := Rect2i()
		for tile in more:
			if not _map.in_bounds(tile):
				continue
			_without_rows[tile.y * _width + tile.x] = WalkField.BLOCKED
			_ground[tile.y * _width + tile.x] = WalkField.BLOCKED
			if not noted.has_point(tile):
				noted = _note(tile)
		return
	_lay_a_share_of(_to_lay)

## Looks again at a share of the streets with rows laid, where anything has come or gone since the last look; true where
## one of them is open now that was shut.
func look_again() -> bool:
	if _to_look_at.is_empty():
		if _looked_at == _streets.version():
			return false
		_looked_at = _streets.version()
		for key: Vector3i in _rows:
			var row: Rect2i = (_rows[key] as Array[Rect2i])[0]
			_to_look_at[key] = row.position
	return _lay_a_share_of(_to_look_at)

## Has the street `tile` is on laid by the next shares; answers its ground, none off a street.
func _note(tile: Vector2i) -> Rect2i:
	var street := _map.street_network().segment_containing(tile)
	if street == null:
		return Rect2i()
	_to_lay[street.key()] = tile
	return street.tile_rect()

## Lays the rows of a share of `streets` as they are now and takes those off it; true where a row laid before is open.
func _lay_a_share_of(streets: Dictionary) -> bool:
	var has_opened := false
	for key: Vector3i in streets.keys().slice(0, _STREETS_A_SHARE):
		var now := _streets.barred_rows(streets[key] as Vector2i)
		streets.erase(key)
		var before: Array[Rect2i] = _rows[key] if _rows.has(key) else ([] as Array[Rect2i])
		if now == before:
			continue
		for row in before:
			if not now.has(row):
				has_opened = true
			for tile in _map.rect_tiles(row):
				_ground[tile.y * _width + tile.x] = _without_rows[tile.y * _width + tile.x]
		for row in now:
			for tile in _map.rect_tiles(row):
				_ground[tile.y * _width + tile.x] = WalkField.BLOCKED
		if now.is_empty():
			_rows.erase(key)
		else:
			_rows[key] = now
	return has_opened
