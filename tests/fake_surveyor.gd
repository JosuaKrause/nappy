class_name FakeSurveyor
extends LaneMover
## A surveyor for a suite (`LaneMover.take_a_survey()`): every tile of every lane is open but the ones it is told of, a
## picture wants `ROOM` px, and it counts what it is asked. A helper, not a suite: the runner loads only `test_*.gd`.

const ROOM := 40.0

var _closed: Array[int] = []
var _length: float
var _asked := 0

## On streets `length` px long, the tiles `closed` along every lane of them shut.
func _init(length: float, closed: Array[int] = []) -> void:
	super()
	_length = length
	_closed = closed

## Shuts these tiles along every lane, and no others.
func shut(tiles: Array[int]) -> void:
	_closed = tiles

func asked() -> int:
	return _asked

## Overrides LaneMover.may_be_put_down_on.
func may_be_put_down_on(_on: LaneRun, along_tile: int) -> bool:
	_asked += 1
	return not _closed.has(along_tile)

## Overrides LaneMover.room_for_its_picture.
func room_for_its_picture(_up: bool) -> Vector2:
	return Vector2(ROOM, _length - ROOM)
