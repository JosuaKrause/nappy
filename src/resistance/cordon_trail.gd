class_name CordonTrail
extends RefCounted
## Where one of day 12's officers stands (`ParkCordon`), while he has stopped short of where his round has come to.
##
## **His round goes on by the clock, and he need not stand where it has come to.** The close is timed over the round,
## so at the last gap it runs on into the gap while he waits beside it and leaves the way out free. What the round
## walks on is kept here, and he comes on along the very same way afterwards, so he goes round what it went round.

## Where he stands, and what of his round he has still to walk to come up with it.
var _stands := Vector2.ZERO
var _ahead := PackedVector2Array()
var _is_stopped := false
var _heading := Vector2.ZERO

func _init(at: Vector2) -> void:
	_stands = at

## His round has come to `at`: he is there too, or, once he has stopped, it is a further piece of his way.
func round_is_at(at: Vector2) -> void:
	if not _is_stopped:
		if at != _stands:
			_heading = (at - _stands).normalized()
		_stands = at
	elif at != (_ahead[_ahead.size() - 1] if not _ahead.is_empty() else _stands):
		_ahead.append(at)

## He stops where he stands.
func stop() -> void:
	_is_stopped = true

func has_stopped() -> bool:
	return _is_stopped

func stands_at() -> Vector2:
	return _stands

## Which way he last walked, or nothing before he has.
func heading() -> Vector2:
	return _heading

## How much of his round he has still to walk to come up with it, in px.
func left() -> float:
	var length := 0.0
	var at := _stands
	for point in _ahead:
		length += at.distance_to(point)
		at = point
	return length

## He comes on by up to `step` px, to `short_of` px from where his round is; come up with it, he goes with it again.
func come_on(step: float, short_of: float) -> void:
	var may := minf(step, left() - short_of)
	while may > 0.0 and not _ahead.is_empty():
		var away := _stands.distance_to(_ahead[0])
		if away > 0.0:
			_heading = (_ahead[0] - _stands) / away
		if away > may:
			_stands += _heading * may
			return
		_stands = _ahead[0]
		_ahead.remove_at(0)
		may -= away
	if _ahead.is_empty() and short_of <= 0.0:
		_is_stopped = false
