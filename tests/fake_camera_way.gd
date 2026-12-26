class_name FakeCameraWay
extends CameraWay
## A camera's way for a suite: down a line at one speed for so many seconds, its clock turned by hand; the shot has room
## for every car until it is told otherwise. It counts what it is asked. A helper, not a suite: the runner loads only
## `test_*.gd`.

var _from: Vector2
var _velocity: Vector2
var _seconds: float
var _now := 0.0
var _has_room := true
var _asks := 0

func _init(from: Vector2, velocity: Vector2, seconds: float) -> void:
	_from = from
	_velocity = velocity
	_seconds = seconds

func turn_the_clock_to(moment: float) -> void:
	_now = moment

func have_no_room() -> void:
	_has_room = false

## How often any of its questions has been asked.
func asks() -> int:
	return _asks

## Overrides CameraWay.now.
func now() -> float:
	_asks += 1
	return _now

## Overrides CameraWay.ends_at.
func ends_at() -> float:
	_asks += 1
	return _seconds

## Overrides CameraWay.point_at.
func point_at(moment: float) -> Vector2:
	_asks += 1
	return _from + _velocity * clampf(moment, 0.0, _seconds)

## Overrides CameraWay.lets_a_car_drive.
func lets_a_car_drive(_at: Vector2, _drives: Vector2, _since: float, _until: float) -> bool:
	_asks += 1
	return _has_room
