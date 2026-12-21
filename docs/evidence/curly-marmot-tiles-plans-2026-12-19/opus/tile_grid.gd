class_name TileGrid
extends RefCounted
## PROTOTYPE of the tile plan (curly-marmot, the Opus side): where every column and row of tiles of the
## city lies in px. `along_y` false asks the columns (x), true the rows (y). With `TILES_BANDED` unset every
## tile is 32 and the answers are today's. Statics stand in for the object the lattice would hand out.

class Axis extends RefCounted:
	var _tiles: int
	var _px: int
	var _starts := PackedInt32Array([0])
	var _at := PackedInt32Array()

	func _init(sizes: Array) -> void:
		for i in sizes.size():
			for _p in int(sizes[i]):
				_at.append(i)
			_starts.append(_starts[i] + int(sizes[i]))
		_tiles = sizes.size()
		_px = _starts[_tiles]

	func at(place: float) -> int:
		var period := floori(place / float(_px))
		return period * _tiles + _at[clampi(int(place - float(period * _px)), 0, _px - 1)]

	func px(index: int) -> float:
		return float(floori(float(index) / float(_tiles)) * _px + _starts[posmod(index, _tiles)])

static var banded := OS.get_environment("TILES_BANDED") == "1"
static var _x: Axis = Axis.new([40, 40, 44, 40, 44, 40, 40] + _block() if banded else [32])
static var _y: Axis = Axis.new([36, 36, 48, 48, 36, 36] + _block() if banded else [32])
static var _even: Axis = Axis.new([32])

static func _block() -> Array:
	var out := []
	for _i in 10:
		out.append(32)
	return out

static func axis(along_y: bool, city := true) -> Axis:
	return _even if not city else _y if along_y else _x

static func at(along_y: bool, place: float) -> int:
	return (_y if along_y else _x).at(place)

static func px(along_y: bool, index: int) -> float:
	return (_y if along_y else _x).px(index)

static func size(along_y: bool, index: int) -> float:
	return px(along_y, index + 1) - px(along_y, index)

static func mid(along_y: bool, index: int) -> float:
	return (px(along_y, index) + px(along_y, index + 1)) * 0.5

static func tile(place: Vector2) -> Vector2i:
	return Vector2i(_x.at(place.x), _y.at(place.y))

static func corner(tile_at: Vector2i) -> Vector2:
	return Vector2(_x.px(tile_at.x), _y.px(tile_at.y))

static func middle(tile_at: Vector2i) -> Vector2:
	return (corner(tile_at) + corner(tile_at + Vector2i.ONE)) * 0.5

static func rect(tiles: Rect2i) -> Rect2:
	return Rect2(corner(tiles.position), corner(tiles.end) - corner(tiles.position))
