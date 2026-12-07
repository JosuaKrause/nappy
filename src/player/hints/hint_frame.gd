class_name HintFrame
extends RefCounted
## **What a watcher is asked against, one tick**: where she is, which way she faces, how long the
## tick was and whether she walks herself (steers, `Stroller.steering_direction()`), which a shove from
## a passer-by does not. Made once a tick by `HintWatch`, so every watcher reads the same moment.

var _position := Vector2.ZERO
var _heading := Vector2.DOWN
var _delta := 0.0
var _walking := false

func _init(her_position: Vector2, her_heading: Vector2, seconds: float, walking := false) -> void:
	_position = her_position
	_heading = her_heading
	_delta = seconds
	_walking = walking

func position() -> Vector2:
	return _position

func heading() -> Vector2:
	return _heading

func delta() -> float:
	return _delta

## Whether she is steering herself this tick: her own step, never a push.
func is_walking() -> bool:
	return _walking
