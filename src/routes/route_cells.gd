class_name RouteCells
extends RefCounted
## **The cells the route search walks on: the bands of the streets' lattice.** Across a street a cell
## is a sidewalk, the road or the other sidewalk, whole; across a block the cells are two tiles wide.
## A cell is one such band across each axis, so a street running up the screen with a road of three
## tiles has cells two, three and two tiles wide where one with a road of two has three of two, and:
##
## - **no cell straddles a sidewalk and a road, or a street and a block**, so every tile of a cell
##   answers alike which street it is on, which part of it, and which junction's box it stands in;
## - **a junction's box is three by three cells**, whatever the widths of the two streets that cross
##   there.
##
## `RouteTree` rests on both: it takes a street's road out of its graph cell by cell and keeps a box
## whole (`RouteTree._is_off_the_growths_graph()`).
##
## A cell is named by its column and row, counted from the map's corner. Every tile has one, a tile
## outside the map included, so a caller asking about a raw tile checks nothing first.
##
## Arithmetic over a `StreetLattice` and nothing else: it names no map, and what stands on a cell is
## the map's answer (`ReachabilityGrid`). A map makes its own once and hands it out
## (`CityMap.route_cells()`).

## How wide a cell is across a block, in tiles: an alley's width, so an alley that starts on a cell's
## edge is one cell wide (`CityGenerator._alley_rect()`). A block with an odd side has one of three at
## its far end.
const ACROSS_A_BLOCK := Tuning.ALLEY_WIDTH_TILES

## The cells along one axis of the map: the bands of one direction's streets and of the blocks
## between them, the same in every period.
class Axis extends RefCounted:
	var _period: int
	# How many cells a period has.
	var _cells: int
	# The offset in its period each cell starts at, with the period itself last.
	var _starts := PackedInt32Array([0])
	# The cell of its period each offset of a period is in.
	var _cell_at_offset := PackedInt32Array()

	func _init(street: StreetSection, block: int) -> void:
		_period = street.period()
		_add_a_cell(street.road_start())
		_add_a_cell(street.road())
		_add_a_cell(street.width() - street.road_end())
		var cells_of_a_block := maxi(1, block / ACROSS_A_BLOCK)
		for index in cells_of_a_block:
			_add_a_cell(ACROSS_A_BLOCK if index < cells_of_a_block - 1
					else block - ACROSS_A_BLOCK * index)
		_cells = _starts.size() - 1

	func _add_a_cell(tiles: int) -> void:
		var index := _starts.size() - 1
		for _tile in tiles:
			_cell_at_offset.append(index)
		_starts.append(_starts[index] + tiles)

	## The cell `coordinate` is in, floored like the periods it counts.
	func cell_at(coordinate: int) -> int:
		return floori(float(coordinate) / float(_period)) * _cells \
				+ _cell_at_offset[posmod(coordinate, _period)]

	## The first coordinate of cell `index`, which is the end of the cell before it.
	func start_of(index: int) -> int:
		return floori(float(index) / float(_cells)) * _period + _starts[posmod(index, _cells)]

var _columns: Axis
var _rows: Axis
var _count: Vector2i

## The cells of a map of `map_size` tiles laid out on `lattice`: the whole lattice's size unless a map
## drawn smaller says its own.
func _init(lattice: StreetLattice, map_size: Vector2i = lattice.map_tiles()) -> void:
	_columns = Axis.new(lattice.up(), lattice.block())
	_rows = Axis.new(lattice.across(), lattice.block())
	_count = cell_of(map_size - Vector2i.ONE) + Vector2i.ONE

## How many cells the map has each way. The last column and row reach past the edge of a map that
## ends inside a band.
func count() -> Vector2i:
	return _count

## The cell `tile` is in.
func cell_of(tile: Vector2i) -> Vector2i:
	return Vector2i(_columns.cell_at(tile.x), _rows.cell_at(tile.y))

## The tiles of `cell`.
func rect_of(cell: Vector2i) -> Rect2i:
	var from := Vector2i(_columns.start_of(cell.x), _rows.start_of(cell.y))
	var past := Vector2i(_columns.start_of(cell.x + 1), _rows.start_of(cell.y + 1))
	return Rect2i(from, past - from)

## The middle of `cell` on the ground, in px.
func middle_of(cell: Vector2i) -> Vector2:
	var rect := rect_of(cell)
	return (Vector2(rect.position) + Vector2(rect.size) * 0.5) * Tuning.TILE_SIZE
