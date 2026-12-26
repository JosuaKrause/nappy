class_name GroundHome
extends RefCounted
## **The ground the walk home is worked out over** (`WayHome`), laid out for a sweep and kept up with the day: what the
## walk's reach says is shut (`DayReach`: closures, soft seals and every planned body that blocks the way) and the
## posts, and on top of it, for a walk that keeps out of them, **every row across a street where a barrier shuts it to
## her** (`ShutStreets.barred_rows()`), the road beside the barrier included. Those rows are the ones the turn-back
## thought sends her back from, asked of the same object, so that a walk round them never leads where that thought
## says to turn round.
##
## **It is kept up a share at a time** (`catch_up()`, `look_again()`): the reach is told more as the walk's units draw,
## and a street is shut or opened by what comes and goes on it. Whether a walk is still open is asked of the day itself
## (`is_open()`) and not of what is laid, so an answer is never behind.

## How many newly shut tiles, and how many streets, are laid in one share of `catch_up()` or `look_again()`.
const _TILES_A_SHARE := 60
const _STREETS_A_SHARE := 4

var _map: CityMap
var _streets: ShutStreets
var _reach: DayReach = null
var _width := 0
## How many of the reach's shut tiles are laid.
var _laid := 0
## Every tile `WalkField.UNREACHED`, or `WalkField.BLOCKED` where it is shut; and the same with the barred rows shut too.
var _open := PackedInt32Array()
var _round := PackedInt32Array()
## The rows laid as shut, by their street's key, for the streets that have any.
var _rows := {}
## The streets still to be laid, and those with rows to look at again, each by a tile of it, by key.
var _to_lay := {}
var _to_look_at := {}
## What the streets' answers were for when the last look was begun.
var _looked_at := Vector2i(-1, -1)
## The tiles found open by `is_open()`, to a walk that keeps out of the barred rows and to one that does not, and the
## day's state they were found in: a walk asked again a tile further on is read only where it is another.
var _found_open: Array[Dictionary] = [{}, {}]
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
	_open = _map.ground_for(Mover.of(Mover.POSTS))
	_round = _open.duplicate()
	_rows = {}
	_to_lay = {}
	for street in _map.street_segments():
		_to_lay[street.key()] = street.tile_rect().position
	_to_look_at = {}
	_looked_at = _streets.version()
	_found_at = []

## Which state of the day the answers of this ground are for: they are what they were while this is.
func version() -> Array:
	return [_reach, _reach.shut_count(), _streets.version()]

## The ground open over what the day shuts.
func over_what_is_open() -> PackedInt32Array:
	return _open

## The same less every barred row.
func round_the_barriers() -> PackedInt32Array:
	return _round

## The barred rows as they are laid, all streets' together.
func rows() -> Array[Rect2i]:
	var all: Array[Rect2i] = []
	for key: Vector3i in _rows:
		all.append_array(_rows[key] as Array[Rect2i])
	return all

## Whether `tile` is shut as laid, the barred rows left out of it.
func is_shut(tile: Vector2i) -> bool:
	return not _map.in_bounds(tile) or _open[tile.y * _width + tile.x] == WalkField.BLOCKED

## Whether `walk` is open as the day stands now, the barred rows shut to it where `keeps_out`. A row it crosses that is
## not laid yet is laid by the next `catch_up()`.
func is_open(walk: Array[Vector2i], keeps_out: bool) -> bool:
	var now := version()
	if now != _found_at:
		_found_at = now
		_found_open = [{}, {}]
	var found := _found_open[1 if keeps_out else 0]
	var ground := Rect2i()
	var barred: Array[Rect2i] = []
	for tile in walk:
		if found.has(tile):
			continue
		if _reach.is_shut(tile):
			return false
		if not keeps_out:
			found[tile] = true
			continue
		if not ground.has_point(tile):
			var street := _map.street_network().segment_containing(tile)
			ground = street.tile_rect() if street != null else Rect2i(tile, Vector2i.ONE)
			barred = _streets.barred_rows(tile)
		for row in barred:
			if row.has_point(tile):
				_note(tile)
				return false
		found[tile] = true
	return true

## Whether the reach has been shut more than is laid, or a street is known to need laying.
func is_behind() -> bool:
	return _laid < _reach.shut_count() or not _to_lay.is_empty()

## Lays a share of what is shut and not laid yet, the streets it stands on after it.
func catch_up() -> void:
	if _laid < _reach.shut_count():
		var more := _reach.shut_after(_laid, _TILES_A_SHARE)
		_laid += more.size()
		var noted := Rect2i()
		for tile in more:
			if not _map.in_bounds(tile):
				continue
			_open[tile.y * _width + tile.x] = WalkField.BLOCKED
			_round[tile.y * _width + tile.x] = WalkField.BLOCKED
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
				_round[tile.y * _width + tile.x] = _open[tile.y * _width + tile.x]
		for row in now:
			for tile in _map.rect_tiles(row):
				_round[tile.y * _width + tile.x] = WalkField.BLOCKED
		if now.is_empty():
			_rows.erase(key)
		else:
			_rows[key] = now
	return has_opened
