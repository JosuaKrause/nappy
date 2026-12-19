class_name ShutLanes
extends RefCounted
## **The lanes of the road something standing in a street shuts to the cars**, each as the tile that names
## it (`StreetLane.tile()`) in the row along the street it is shut at, so that a car asks only its own
## lane's tile (`CarStrategy.cannot_go_on()`) however wide the road is.
##
## **A body shuts a lane where it covers the lane's line, or where its own middle stands in the lane's
## band**, asked of the middle of each row of tiles along the street. A car drives down its lane's line, so
## a lane whose line is clear is one it drives past the body on, though the body reaches some way into it;
## and a body is on the ground underneath it, so a small one that covers no line still shuts the lane it
## stands in.
##
## The two directions of street are kept apart: a tile of a junction box is in a lane of each, and a body
## can cover the one's line there and not the other's.

var _lattice: StreetLattice
var _up: Array[Vector2i] = []
var _across: Array[Vector2i] = []

## Nothing shut yet, on `lattice`'s streets, or on none where a map has no lattice.
func _init(lattice: StreetLattice) -> void:
	_lattice = lattice

## The lanes a body given only as the `tiles` it stands on shuts: the ones those tiles name.
static func under(lattice: StreetLattice, tiles: Array[Vector2i]) -> ShutLanes:
	var lanes := ShutLanes.new(lattice)
	if lattice == null:
		return lanes
	for tile in tiles:
		if lattice.up().offset_at(tile.x) in lattice.up().road_lanes():
			lanes._shut(true, tile)
		if lattice.across().offset_at(tile.y) in lattice.across().road_lanes():
			lanes._shut(false, tile)
	return lanes

## Shuts what the body `shape` shuts where it stands at `at`, lying along `axis`.
func shut_by(shape: GroundShape, at: Vector2, axis: Vector2) -> void:
	if _lattice == null:
		return
	for vertical: bool in [true, false]:
		_shut_by_along(vertical, shape, at, axis)

## `shut_by()` of the streets of one direction. Every row the body's middle or a line it covers can lie in
## is inside its reach.
func _shut_by_along(vertical: bool, shape: GroundShape, at: Vector2, axis: Vector2) -> void:
	var street := _lattice.streets(vertical)
	var across := at.x if vertical else at.y
	var along := at.y if vertical else at.x
	var reach := shape.reach()
	var own_row := floori(along / Tuning.TILE_SIZE)
	for index in range(street.index_at_px(across - reach), street.index_at_px(across + reach) + 1):
		for offset in street.road_lanes():
			var lane := street.lane(offset)
			var line := street.start_px(index) + lane.line()
			for row in range(floori((along - reach) / Tuning.TILE_SIZE), floori((along + reach) / Tuning.TILE_SIZE) + 1):
				var middle := (row + 0.5) * Tuning.TILE_SIZE
				if (row == own_row and lane.holds(across - street.start_px(index))) \
						or shape.covers(Vector2(line, middle) if vertical else Vector2(middle, line), at, axis):
					var named := street.start_of(index) + offset
					_shut(vertical, Vector2i(named, row) if vertical else Vector2i(row, named))

## The shut tiles of the lanes of the streets running up the screen.
func up() -> Array[Vector2i]:
	return _up

## The shut tiles of the lanes of the streets running across the screen.
func across() -> Array[Vector2i]:
	return _across

## Shuts the lane `tile` names, once however many pieces of a body shut it: the record counts bodies.
func _shut(vertical: bool, tile: Vector2i) -> void:
	var tiles := _up if vertical else _across
	if not tiles.has(tile):
		tiles.append(tile)
