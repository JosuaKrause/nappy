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
## The smaller side of the smallest tile, in px.
var _least: float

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
	_least = minf(columns.least_size(), rows.least_size())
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

## The size of every tile where the columns are all one size and so are the rows, and zero where they are not.
func even_side() -> Vector2:
	return _side

## The least a tile measures either way, in px: what a gap one tile wide is at its narrowest.
func least_tile() -> float:
	return _least

## **The most tiles `length` px reach out over from the middle of one**, either way: how many tiles round a place a
## search looks at so that none within `length` of it is left out, however small the tiles there are.
func most_tiles_in(length: float) -> int:
	return ceili(length / _least)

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

## **How far `count` tiles on is, in px**, along y where `along_y` and along x where not, from the start of the tile
## `place` lies in to the start of the one `count` tiles beyond it (before it where `count` is negative): a length
## counted in tiles of this grid, which a street's tiles may make more or less than `count` times 32.
func span_from(place: Vector2, along_y: bool, count: int) -> float:
	var along := axis(along_y)
	var index := along.index_at(place.y if along_y else place.x)
	return along.start_of(index + count) - along.start_of(index)

## **How far across the first tile beyond `tiles` is, in px**, on the side `outward` faces (one of the four unit steps,
## `Vector2i.UP`, `RIGHT`, `DOWN` or `LEFT`): the tile just outside the rect, which a step out from its edge crosses. It is
## the size of the tile outside on every side, the north and west one before the rect's first row and column and the
## south and east one after its last, and not the size of the tile a point stands in.
func size_beyond(tiles: Rect2i, outward: Vector2i) -> float:
	var along_y := outward.y != 0
	var towards_the_end := outward.x + outward.y > 0
	var first := tiles.position.y if along_y else tiles.position.x
	var end := tiles.end.y if along_y else tiles.end.x
	return axis(along_y).size_of(end if towards_the_end else first - 1)

## The ground a rect of tiles covers.
func rect_of(tiles: Rect2i) -> Rect2:
	var low := start_of(tiles.position)
	return Rect2(low, start_of(tiles.end) - low)
