class_name HintFrame
extends RefCounted
## **What a watcher is asked against, one tick**: where she is, which way she faces, how long the
## tick was, whether she walks herself (steers, `Stroller.steering_direction()`), which a shove from
## a passer-by does not, and whether the game has her by the hand (`Stroller.is_led()`: the walk out
## of her door), which is not play she has control of. Made once a tick by `HintWatch`, so every watcher reads the same moment.

var _position := Vector2.ZERO
var _heading := Vector2.DOWN
var _delta := 0.0
var _walking := false
var _led := false

func _init(her_position: Vector2, her_heading: Vector2, seconds: float, walking := false, led := false) -> void:
	_position = her_position
	_heading = her_heading
	_delta = seconds
	_walking = walking
	_led = led

func position() -> Vector2:
	return _position

func heading() -> Vector2:
	return _heading

func delta() -> float:
	return _delta

## Whether she is steering herself this tick: her own step, never a push.
func is_walking() -> bool:
	return _walking

## Whether the game is leading her this tick.
func is_led() -> bool:
	return _led
