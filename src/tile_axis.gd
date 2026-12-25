class_name TileAxis
extends RefCounted
## **One axis of the tile grid**: where each column (or row) of tiles starts, in px, and which one a place
## lies in. The sizes given are one period's, and the pattern repeats along the whole axis in both directions,
## so a place past the map's edge is in a tile too (`TileGrid` joins the two axes).
##
## Numbers only: it names no map and no street. A street's tiles are not all as wide as a block's, which is
## why a tile's start is a sum of sizes and never a multiple of one. **Tiles that are all one size are one tile
## of a period** (`uniform_size()`), so the even city's answers are a multiple and a division: every question
## here is asked of every body of the crowd every tick.

var _tiles: int
var _px: int
var _px_float: float
var _tiles_float: float
var _starts := PackedInt32Array([0])
## The tile of the period each whole px of it lies in.
var _of_px := PackedInt32Array()

## `sizes` in px: the tiles of one period, first to last. Every size is at least 1.
func _init(sizes: Array[int]) -> void:
	var tiles := sizes
	if sizes.count(sizes[0]) == sizes.size():
		tiles = [sizes[0]] as Array[int]
	for tile in tiles.size():
		for _px_of_tile in tiles[tile]:
			_of_px.append(tile)
		_starts.append(_starts[tile] + tiles[tile])
	_tiles = tiles.size()
	_px = _starts[_tiles]
	_px_float = float(_px)
	_tiles_float = float(_tiles)

## How big every tile is, in px, where they are all one size, and `0.0` where they are not.
func uniform_size() -> float:
	return _px_float if _tiles == 1 else 0.0

## How big the smallest tile is, in px.
func least_size() -> float:
	var least := _px
	for index in _tiles:
		least = mini(least, _starts[index + 1] - _starts[index])
	return float(least)

## The tile `place` lies in: the one that starts at or before it and ends after it.
func index_at(place: float) -> int:
	var period := floori(place / _px_float)
	if _tiles == 1:
		return period
	# A place a hair below a period's start rounds to the period's own length, one past its last px.
	return period * _tiles + _of_px[clampi(int(place - float(period) * _px_float), 0, _px - 1)]

## Where the first `count` tiles start and the next one after them does, in px: `count + 1` lines, held by a reader that
## walks across many of them.
func starts_to(count: int) -> PackedFloat64Array:
	var lines := PackedFloat64Array()
	lines.resize(count + 1)
	for index in count + 1:
		lines[index] = start_of(index)
	return lines

## Where tile `index` starts, in px.
func start_of(index: int) -> float:
	if _tiles == 1:
		return float(index * _px)
	return float(floori(float(index) / _tiles_float) * _px + _starts[posmod(index, _tiles)])

## The middle of tile `index`, in px.
func middle_of(index: int) -> float:
	if _tiles == 1:
		return (float(index) + 0.5) * _px_float
	var period := floori(float(index) / _tiles_float)
	var within := index - period * _tiles
	return float(period * _px + _starts[within]) + float(_starts[within + 1] - _starts[within]) * 0.5

## How big tile `index` is, in px.
func size_of(index: int) -> float:
	if _tiles == 1:
		return _px_float
	var within := posmod(index, _tiles)
	return float(_starts[within + 1] - _starts[within])
