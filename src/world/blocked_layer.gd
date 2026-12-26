class_name BlockedLayer
extends RefCounted
## **One map's record of what stands on its ground today**, the half of "can this mover stand
## here" that is not the ground's own tile type: a precinct's posts, today's closures, the tiles a
## soft seal shuts to walkers, and the tiles under every stationary solid body with the lanes it
## shuts: of the road to the cars, and of the sidewalk beside it to the crowd's walkers (`ShutLanes`).
## A map owns one (held by `WorldMap`), and every question about walking — a step, a line, a flood, a
## placement — reads it through a `Mover`, which names the layers that stop it
## (`CityMap.passable()`).
##
## **A body is recorded from its pieces** (`StandingPiece.tiles()`), the same pieces that build
## its physics body (`Footprint.body()`), so what stops her and what stops a figure are one solid
## read twice rather than two authored copies. The record counts bodies per tile rather than
## flagging tiles, because two bodies can overlap one tile and the first to go must not open ground
## the second still stands on; each body's tiles are kept under the owner id it was recorded with,
## so it gives exactly its own back.
##
## The ground's tile type is the map's own (`CityMap.tile_at()`), since only the map knows how a
## recipe's exterior or a stretch's void reads; this record holds what is put down on top of it.

## Tile -> true where a precinct's post stands.
var _posts := {}
## Tile -> true for today's closed ground (`CityMap.close_streets()`, the fenced park).
var _closed := {}
## Tile -> true where a soft seal's body shuts the pavement to walkers today.
var _soft_sealed := {}
## Tile -> how many stationary solid bodies stand on it.
var _bodies := {}
## Tile -> how many of them stay when a figure is put down there (`Mover.BODIES_THAT_STAY`).
var _staying := {}
## Lane tile -> how many stationary solid bodies shut that lane there, of the streets running up the
## screen and of those running across it.
var _lanes_up := {}
var _lanes_across := {}
## Tile -> how many stationary solid bodies keep the crowd's walkers off it: those standing on it, and those that shut
## the sidewalk lane it names to walkers (`Mover.WALKER_GROUND`).
var _walker_ground := {}
## Owner id -> true for a body that gives way to a figure put down on it.
var _giving_way: Dictionary[int, bool] = {}
## Owner id -> the lanes it recorded as shut.
var _shut_by: Dictionary[int, ShutLanes] = {}
## Owner id -> the tiles it recorded, so `release()` gives exactly those back.
var _owners := {}
## Bumped whenever a tile enters or leaves `_bodies` or the lanes they shut — a version a reader only compares with the one
## its own answer was built from (the red arrow's sweeps, a figure's walk to her). Not bumped when a
## second body is counted onto a tile already standing.
var _body_version := 0
## The tile of each of those bumps since the bodies were last cleared, in order, and what the version was then
## (`body_tiles_changed_since()`).
var _changes: Array[Vector2i] = []
var _changes_from := 0

## The same record as one of its own, every tile and every body's owner carried, so a tile
## recorded or released on one record is not on the other (`CityMap.copy()`).
func copy() -> BlockedLayer:
	var twin := BlockedLayer.new()
	twin._posts = _posts.duplicate()
	twin._closed = _closed.duplicate()
	twin._soft_sealed = _soft_sealed.duplicate()
	twin._bodies = _bodies.duplicate()
	twin._staying = _staying.duplicate()
	twin._giving_way = _giving_way.duplicate()
	twin._lanes_up = _lanes_up.duplicate()
	twin._lanes_across = _lanes_across.duplicate()
	twin._walker_ground = _walker_ground.duplicate()
	twin._shut_by = _shut_by.duplicate()
	for owner: int in _owners:
		var tiles: Array[Vector2i] = _owners[owner]
		twin._owners[owner] = tiles.duplicate()
	twin._body_version = _body_version
	twin._changes_from = _body_version
	return twin

## Records the precinct's posts afresh: the tiles under `at`, replacing whatever was laid before
## (`CityMap.index_posts()`).
func lay_posts(at: Array[Vector2i]) -> void:
	_posts = {}
	for tile in at:
		_posts[tile] = true

## Today's closed ground as the record itself, tile -> true, not a copy: what a closure writes into
## and a flood reads (`CityMap.closed_tile_set()`).
func todays_closed_tiles() -> Dictionary:
	return _closed

## Lets go of today's closed ground and records `tiles` as the closed ground instead.
func replace_closed_tiles(tiles: Dictionary) -> void:
	_closed = tiles

## Today's soft-sealed pavement as the record itself, tile -> true (`CityMap.soft_sealed_tiles()`).
func todays_soft_sealed_tiles() -> Dictionary:
	return _soft_sealed

## The tiles under today's stationary solid bodies as the record itself, tile -> how many bodies
## stand on it (`CityMap.obstructed_tiles`).
func todays_body_tiles() -> Dictionary:
	return _bodies

## How many times a tile has entered or left the bodies' ground: a version a reader compares with
## the one its own answer was built from (`CityMap.obstruction_version`).
func body_ground_changes() -> int:
	return _body_version

## Whether every change since `version` (a `body_ground_changes()`) is still known by its tile: false for one from before
## the bodies were cleared, whose reader forgets all it holds.
func knows_changes_since(version: int) -> bool:
	return version >= _changes_from

## The tiles where a body, or a lane one shuts, has come or gone since `version`, for a reader that keeps an answer for
## each part of the ground and forgets only those of the parts that changed.
func body_tiles_changed_since(version: int) -> Array[Vector2i]:
	var changed: Array[Vector2i] = []
	changed.assign(_changes.slice(version - _changes_from))
	return changed

## Whether anything on this record of `layers` (a `Mover`'s `layers_blocked()`, or part of it)
## stands on `tile`. The ground's own type is the map's question (`CityMap.passable()`).
func blocks(tile: Vector2i, layers: int) -> bool:
	return (layers & Mover.POSTS != 0 and _posts.has(tile)) \
			or (layers & Mover.CLOSED != 0 and _closed.has(tile)) \
			or (layers & Mover.SOFT_SEALS != 0 and _soft_sealed.has(tile)) \
			or (layers & Mover.BODIES != 0 and _bodies.has(tile)) \
			or (layers & Mover.LANES_UP != 0 and _lanes_up.has(tile)) \
			or (layers & Mover.LANES_ACROSS != 0 and _lanes_across.has(tile)) \
			or (layers & Mover.WALKER_GROUND != 0 and _walker_ground.has(tile)) \
			or (layers & Mover.BODIES_THAT_STAY != 0 and _staying.has(tile))

## Writes `value` into `ground` (a flat grid `width` wide and `height` deep, indexed
## `y * width + x`) at every tile this record holds in `layers`: how a flood lays the record out once
## rather than asking it per neighbour.
func lay_out(ground: PackedInt32Array, width: int, height: int, layers: int,
		value: int) -> void:
	var records: Array[Dictionary] = []
	if layers & Mover.POSTS != 0:
		records.append(_posts)
	if layers & Mover.CLOSED != 0:
		records.append(_closed)
	if layers & Mover.SOFT_SEALS != 0:
		records.append(_soft_sealed)
	if layers & Mover.BODIES != 0:
		records.append(_bodies)
	if layers & Mover.BODIES_THAT_STAY != 0:
		records.append(_staying)
	for layer in records:
		for tile: Vector2i in layer:
			if tile.x >= 0 and tile.y >= 0 and tile.x < width and tile.y < height:
				ground[tile.y * width + tile.x] = value

## Every tile this record holds in `layers`, as one set: what a flood over another grid
## (`ReachabilityGrid`) is handed as its blocked tiles.
func tiles_of(layers: int) -> Dictionary:
	var found := {}
	if layers & Mover.POSTS != 0:
		found.merge(_posts)
	if layers & Mover.CLOSED != 0:
		found.merge(_closed)
	if layers & Mover.SOFT_SEALS != 0:
		found.merge(_soft_sealed)
	if layers & Mover.BODIES != 0:
		for tile: Vector2i in _bodies:
			found[tile] = true
	if layers & Mover.BODIES_THAT_STAY != 0:
		for tile: Vector2i in _staying:
			found[tile] = true
	return found

# --------------------------------------------------------------------- bodies ---

## Records one body's tiles, and the lanes it shuts, under `owner`, an `Object.get_instance_id()` the
## caller hands back later. Re-recording the same owner replaces its old tiles, so a body that moved or a
## plan recorded again on a second day cannot leave tiles behind. One that `gives_way` goes from under a figure put down on
## it, so whoever chooses the figure's place overlooks it (`Mover.put_down()`).
func obstruct(owner: int, tiles: Array[Vector2i], shut: ShutLanes, gives_way := false) -> void:
	release(owner)
	if tiles.is_empty():
		return
	_count_in(_bodies, tiles)
	if gives_way:
		_giving_way[owner] = true
	else:
		_count_in(_staying, tiles)
	_count_in(_lanes_up, shut.up())
	_count_in(_lanes_across, shut.across())
	_count_in(_walker_ground, tiles)
	_count_in(_walker_ground, shut.walkers())
	_owners[owner] = tiles
	_shut_by[owner] = shut

## Counts one more body on each of `tiles` of `layer`.
func _count_in(layer: Dictionary, tiles: Array[Vector2i]) -> void:
	for tile in tiles:
		if not layer.has(tile):
			_body_version += 1
			_changes.append(tile)
		layer[tile] = int(layer.get(tile, 0)) + 1

## Counts one body fewer on each of `tiles` of `layer`.
func _count_out(layer: Dictionary, tiles: Array[Vector2i]) -> void:
	for tile in tiles:
		var left := int(layer.get(tile, 0)) - 1
		if left > 0:
			layer[tile] = left
		else:
			layer.erase(tile)
			_body_version += 1
			_changes.append(tile)

## Gives one body's tiles back. An unknown owner is a no-op, so every way a body can stop existing
## may call this without checking first.
func release(owner: int) -> void:
	if not _owners.has(owner):
		return
	var tiles: Array[Vector2i] = _owners[owner]
	_count_out(_bodies, tiles)
	if not _giving_way.erase(owner):
		_count_out(_staying, tiles)
	_count_out(_lanes_up, _shut_by[owner].up())
	_count_out(_lanes_across, _shut_by[owner].across())
	_count_out(_walker_ground, tiles)
	_count_out(_walker_ground, _shut_by[owner].walkers())
	_owners.erase(owner)
	_shut_by.erase(owner)

## Clears every body, at the start of a day.
func clear_bodies() -> void:
	_bodies.clear()
	_staying.clear()
	_giving_way.clear()
	_lanes_up.clear()
	_lanes_across.clear()
	_walker_ground.clear()
	_owners.clear()
	_shut_by.clear()
	_body_version += 1
	_changes.clear()
	_changes_from = _body_version
