class_name StandingPiece
extends RefCounted
## **One solid piece of a body where it stands on the map**: its middle in world space, its ground
## shape (a disc, a capsule or a rectangle) and the axis its spine lies along. What
## `BodyStance.pieces()` and `BodyStance.pieces_at()` answer, so the walk's ground, the
## map's record of standing bodies, the route rig and a live body's footprint all read one layout of
## a body's pieces. Pure data, holding nothing it was not built with.

var _center := Vector2.ZERO
var _shape: GroundShape
var _axis := Vector2.RIGHT
var _grid: TileGrid
## Whether it stands at the edge of a lane the cars go on driving past it in (`leaves_its_lane_open()`).
var _lane_stays_open := false

## `tile_grid` is where the tiles lie on the map the piece stands on (`WorldMap.grid()`).
func _init(at: Vector2, piece_shape: GroundShape, along: Vector2, tile_grid: TileGrid) -> void:
	_center = at
	_shape = piece_shape
	_axis = along
	_grid = tile_grid

## The same piece at the edge of a road whose lane the cars go on driving in: it stops her, takes no tile of the road
## and shuts no lane. A row of cones is a few px deep where a car's side passes further out.
func leaves_its_lane_open() -> StandingPiece:
	_lane_stays_open = true
	return self

## Where the piece's middle stands, in world space.
func center() -> Vector2:
	return _center

## The piece's shape: a disc, a capsule or a rectangle.
func ground_shape() -> GroundShape:
	return _shape

## The way the piece's spine lies on the ground (`BodyStance.spine_along()`'s answer, a unit
## vector).
func axis() -> Vector2:
	return _axis

## The tiles whose middle the piece covers (`GroundShape.tiles_under()`, which says why the middle
## is the rule), the tile its own middle stands on first; none for one that leaves its lane open.
func tiles() -> Array[Vector2i]:
	if _lane_stays_open:
		var none: Array[Vector2i] = []
		return none
	return _shape.tiles_under(_grid, _center, _axis)

## Adds the lanes of the road the piece shuts to the cars to `shut` (`ShutLanes.shut_by()`).
func shut_lanes(shut: ShutLanes) -> void:
	if not _lane_stays_open:
		shut.shut_by(_shape, _center, _axis)
