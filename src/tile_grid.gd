class_name TileGrid
extends RefCounted
## **Where every tile of a map lies, in px**: the one object that owns the size of a tile. A reader that
## has a place and wants its tile, or has a tile and wants its place, asks the grid its map hands out
## (`WorldMap.grid()`), and no other reader divides by a tile's size or multiplies a tile's number by it
## (`tools/check_tile_arithmetic.py`).
##
## A tile need not be square, and its columns need not all be as wide as its rows are high: the grid is
## two axes (`TileAxis`), the columns along x and the rows along y, each a pattern of sizes that
## repeats. The street lattice makes the city's (`StreetLattice.grid()`); a map with no streets has the
## even one (`even()`).
##
## Numbers and arithmetic only: it names no map and nothing that stands on the ground.

var _columns: TileAxis
var _rows: TileAxis
## The size of every tile where the columns are all one size and so are the rows (`TileAxis.uniform_size()`),
## and zero where they are not: the even grid's answers are worked out here, without a call to an axis.
var _side := Vector2.ZERO

static var _even := TileGrid.new(TileAxis.new([Tuning.TILE_SIZE] as Array[int]),
		TileAxis.new([Tuning.TILE_SIZE] as Array[int]))

## **The even grid of `Tuning.TILE_SIZE` px tiles**, one shared object, for a map with no streets and for a reader
## that knows no map. The streets' grid (`StreetLattice.grid()`) is what a map with streets hands out, and a reader
## with a map asks that (`WorldMap.grid()`).
static func even() -> TileGrid:
	return _even

## A grid of `columns` along x and `rows` along y.
func _init(columns: TileAxis, rows: TileAxis) -> void:
	_columns = columns
	_rows = rows
	if columns.uniform_size() > 0.0 and rows.uniform_size() > 0.0:
		_side = Vector2(columns.uniform_size(), rows.uniform_size())

## The columns of tiles, along x.
func columns() -> TileAxis:
	return _columns

## The rows of tiles, along y.
func rows() -> TileAxis:
	return _rows

## The axis along y where `along_y`, along x where not.
func axis(along_y: bool) -> TileAxis:
	return _rows if along_y else _columns

## The tile a place is in.
func tile_at(place: Vector2) -> Vector2i:
	if _side.x > 0.0:
		return Vector2i(floori(place.x / _side.x), floori(place.y / _side.y))
	return Vector2i(_columns.index_at(place.x), _rows.index_at(place.y))

## Where a tile starts: its low corner, north-west.
func start_of(tile: Vector2i) -> Vector2:
	return Vector2(_columns.start_of(tile.x), _rows.start_of(tile.y))

## How big a tile is, in px.
func size_of(tile: Vector2i) -> Vector2:
	return Vector2(_columns.size_of(tile.x), _rows.size_of(tile.y))

## The middle of a tile.
func middle_of(tile: Vector2i) -> Vector2:
	if _side.x > 0.0:
		return Vector2((float(tile.x) + 0.5) * _side.x, (float(tile.y) + 0.5) * _side.y)
	return Vector2(_columns.middle_of(tile.x), _rows.middle_of(tile.y))

## The ground a rect of tiles covers.
func rect_of(tiles: Rect2i) -> Rect2:
	var low := start_of(tiles.position)
	return Rect2(low, start_of(tiles.end) - low)
